extends Control
## 게임 속 컴퓨터 화면 (작업 컴퓨터를 탭·상호작용하면 설비 정보창 대신 전체 화면으로).
##   바탕화면: 백룸 사무실 누런 벽지 + 앱 아이콘 격자(96px + 이름, data/apps.json 순서).
##            활성 앱은 컬러, 비활성은 흑백 + 자물쇠(준비 중)/달(밤에만) 표시. 비활성 앱을 누르면 이유 말풍선.
##   작업표시줄: 시작 버튼 · 열린 앱 탭 · 돈 · 날짜·시계 · 전원(닫기). 알림 배지: 정산 '!'(밤) · 배달 요청 새 요청 수(17단계).
##   앱 창: AppBase 씬(scenes/computer/app_base.tscn) — 모바일 기준 작업표시줄 위를 꽉 채워요. 여러 개 열면 탭으로 바꿔요.
## 열려 있어도 게임 시간은 흘러요(작업표시줄 시계가 움직여요). 닫기: 전원 버튼 · Esc · 안드로이드 뒤로 가기(main.cancel).
## 앱 활성 조건: open = always(낮·밤) · night(밤에만) · night_unsettled(밤에만, 정산 전) · never(준비 중).

signal closed

const AppScene := preload("res://scenes/computer/app_base.tscn")
const MoneyPanel := preload("res://scripts/view/money_panel.gd")
const TASKBAR_H := 104.0
const BTN := 88.0
const ICON := 96.0               # 32×32 아이콘 3배
const CELL := Vector2(168, 176)  # 아이콘 + 이름 칸
const MARGIN := 48.0
const BUBBLE_SEC := 1.8
const REFRESH_SEC := 0.25
const GREY_SHADER := "shader_type canvas_item;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tfloat g = dot(c.rgb, vec3(0.3, 0.59, 0.11));\n\tCOLOR = vec4(vec3(g * 0.9), c.a);\n}\n"

var main = null
var windows := {}                # 앱 id -> AppBase
var active := ""                 # 지금 보이는 앱 ("" = 바탕화면)
var desktop: Control
var window_area: Control
var _icons := {}                 # 앱 id -> AppIcon
var _tabs: HBoxContainer
var _tab_btns := {}              # 앱 id -> Button
var _money: Label
var _clock: Label
var _bubble: PanelContainer
var _bubble_label: Label
var _bubble_t := 0.0
var _t := 0.0
var _grey: ShaderMaterial


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # 뒤의 월드·HUD는 못 눌러요
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_grey = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = GREY_SHADER
	_grey.shader = sh
	desktop = Wallpaper.new()
	desktop.set_anchors_preset(Control.PRESET_FULL_RECT)
	desktop.offset_bottom = -TASKBAR_H
	add_child(desktop)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 16)
	grid.position = Vector2(MARGIN, MARGIN)
	desktop.add_child(grid)
	for a in DB.apps:
		var ic := AppIcon.new()
		ic.app = a
		ic.custom_minimum_size = CELL
		ic.grey = _grey
		ic.pressed.connect(open_app.bind(a["id"]))
		grid.add_child(ic)
		_icons[a["id"]] = ic
	window_area = Control.new()
	window_area.set_anchors_preset(Control.PRESET_FULL_RECT)
	window_area.offset_bottom = -TASKBAR_H
	window_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(window_area)
	add_child(_taskbar())
	_bubble = PanelContainer.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_label = Label.new()
	_bubble.add_child(_bubble_label)
	_bubble.visible = false
	add_child(_bubble)
	visible = false


# ---------- 열기 · 닫기 ----------

func open() -> void:
	visible = true
	_refresh()


func close() -> void:
	## 컴퓨터 끄기 (열린 앱 창은 닫아요)
	for id in windows.keys():
		close_app(id)
	visible = false
	closed.emit()


func open_app(id: String) -> void:
	var a := app_def(id)
	var why := reason(a)
	if why != "":
		_say(id, why)
		return
	if not windows.has(id):
		var w = (load(a["scene"]) as PackedScene).instantiate() if a.has("scene") else AppScene.instantiate()
		w.setup(a, main)
		w.closed.connect(close_app)
		window_area.add_child(w)
		windows[id] = w
		var tab := Button.new()
		tab.text = a["name"]
		tab.focus_mode = Control.FOCUS_NONE
		tab.custom_minimum_size = Vector2(BTN * 1.6, BTN)
		tab.pressed.connect(_on_tab.bind(id))
		_tabs.add_child(tab)
		_tab_btns[id] = tab
	_show(id)


func close_app(id: String) -> void:
	if not windows.has(id):
		return
	windows[id].queue_free()
	windows.erase(id)
	_tab_btns[id].queue_free()
	_tab_btns.erase(id)
	_show(windows.keys()[-1] if not windows.is_empty() else "")


func _on_tab(id: String) -> void:
	## 탭: 그 앱으로 / 이미 보이는 앱이면 바탕화면으로
	_show("" if active == id else id)


func _show(id: String) -> void:
	active = id
	for k in windows:
		windows[k].visible = k == id
	for k in _tab_btns:
		_tab_btns[k].theme_type_variation = "ModeOn" if k == id else ""


# ---------- 앱 상태 ----------

func app_def(id: String) -> Dictionary:
	for a in DB.apps:
		if a["id"] == id:
			return a
	return {}


func reason(a: Dictionary) -> String:
	## 열 수 없는 이유 ("" = 열려요)
	var f = main.factory
	match a.get("open", "never"):
		"always":
			return ""
		"night":
			return "" if f.is_night() else "밤에 열려요"
		"night_unsettled":
			if not f.is_night():
				return "밤에 열려요"
			return "오늘 정산을 마쳤어요" if f.day_cycle.settled else ""
	return "준비 중"


func badge(a: Dictionary) -> String:
	## 아이콘 오른쪽 위 알림: 정산 '!'(밤, 정산 전) · 배달 요청 새 요청 수(17단계에서 붙어요)
	match a.get("badge", ""):
		"settle":
			return "!" if reason(a) == "" else ""
		"requests":
			var n := new_requests()
			return str(n) if n > 0 else ""
		"wages":
			# 밤: 아직 수당을 못 준 직원 수
			var w := 0
			for e in main.factory.staff.staff:
				if main.factory.staff.owes(e):
					w += 1
			return str(w) if w > 0 else ""
	return ""


func new_requests() -> int:
	## 배달 요청 앱의 새 요청 수 = 아직 출력 안 한 요청
	return main.factory.requests.new_count()


# ---------- 매 프레임 ----------

func _process(dt: float) -> void:
	if not visible:
		return
	if _bubble_t > 0.0:
		_bubble_t -= dt
		_bubble.visible = _bubble_t > 0.0
	_t -= dt
	if _t <= 0.0:
		_t = REFRESH_SEC
		_refresh()


func _refresh() -> void:
	var f = main.factory
	_money.text = MoneyPanel.text_of(f.wallet.money)
	_clock.text = "D-%d · %s" % [f.day, "밤" if f.is_night() else GameClock.text(f.sim_time)]
	for id in _icons:
		var a := app_def(id)
		var ic = _icons[id]
		var why := reason(a)
		ic.set_state(why == "", a.get("open", "") == "never", badge(a))


func _say(id: String, text: String) -> void:
	## 비활성 앱을 누르면 그 아이콘 위에 이유 말풍선
	var ic: Control = _icons[id]
	_bubble_label.text = text
	_bubble.reset_size()
	var r := ic.get_global_rect()
	var inv := get_global_transform().affine_inverse()
	var p: Vector2 = inv * Vector2(r.get_center().x, r.position.y)
	_bubble.position = p - Vector2(_bubble.get_combined_minimum_size().x * 0.5, _bubble.get_combined_minimum_size().y - 8.0)
	_bubble.visible = true
	_bubble_t = BUBBLE_SEC


# ---------- 작업표시줄 ----------

func _taskbar() -> Control:
	var bar := PanelContainer.new()
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_top = -TASKBAR_H
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.c(Palette.G1)
	sb.border_color = Palette.c(Palette.G3)
	sb.border_width_top = 4
	sb.anti_aliasing = false
	sb.content_margin_left = MARGIN * 0.5
	sb.content_margin_right = MARGIN * 0.5
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	bar.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	bar.add_child(h)
	var start := Button.new()
	start.text = "시작"
	start.focus_mode = Control.FOCUS_NONE
	start.custom_minimum_size = Vector2(BTN * 1.6, BTN)
	start.icon = MoneyPanel.icon16("start")
	start.expand_icon = true
	start.add_theme_constant_override("icon_max_width", 32)   # 16×16 도트 2배
	start.pressed.connect(func() -> void: _show(""))   # 바탕화면으로
	h.add_child(start)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 12)
	h.add_child(_tabs)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	var coin := TextureRect.new()
	coin.texture = MoneyPanel.icon16("coin")
	coin.custom_minimum_size = Vector2(32, 32)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(coin)
	_money = Label.new()
	_money.theme_type_variation = "Number"
	_money.add_theme_color_override("font_color", Palette.c(Palette.YELLOW))
	_money.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_money)
	_clock = Label.new()
	_clock.theme_type_variation = "Number"
	_clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_clock)
	var power := Button.new()
	power.focus_mode = Control.FOCUS_NONE
	power.custom_minimum_size = Vector2(BTN, BTN)
	power.icon = MoneyPanel.icon16("power")
	power.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	power.expand_icon = true
	power.add_theme_constant_override("icon_max_width", 48)   # 16×16 도트 3배
	power.pressed.connect(close)
	h.add_child(power)
	return bar


# ---------- 바탕화면 ----------

class Wallpaper extends Control:
	## 누런 벽지(32×32 도트를 3배로 이어 붙여요) + 아주 옅은 모니터 줄무늬 + 가장자리 어둡게
	const K := 3.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(K, K))
		draw_texture_rect(Art.tex("wallpaper"), Rect2(Vector2.ZERO, size / K), true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var line := Color(0, 0, 0, 0.05)
		for y in range(0, int(size.y), 6):
			draw_rect(Rect2(0, y, size.x, 2), line)
		var edge := Color(0, 0, 0, 0.18)
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 24)), edge)
		draw_rect(Rect2(Vector2(0, size.y - 24), Vector2(size.x, 24)), edge)


class AppIcon extends Control:
	## 바탕화면 아이콘 하나: 96px 그림 + 이름. 비활성 = 흑백 + 작은 자물쇠(준비 중)/달(밤에만). 알림 배지.
	signal pressed

	var app: Dictionary = {}
	var grey: ShaderMaterial = null
	var on := true
	var soon := false
	var note := ""
	var _tex: AtlasTexture
	var _icon: TextureRect
	var _press := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_tex = AtlasTexture.new()
		_tex.atlas = Art.tex("app_icons")
		_tex.region = Rect2(SpriteGen.APP_ICONS.find(app.get("icon", "")) * 32, 0, 32, 32)
		_icon = TextureRect.new()
		_icon.texture = _tex
		_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon.size = Vector2(96, 96)
		_icon.show_behind_parent = true   # 자물쇠·달·배지가 그림 위에 보이게
		add_child(_icon)

	func set_state(p_on: bool, p_soon: bool, p_note: String) -> void:
		if p_on == on and p_soon == soon and p_note == note:
			return
		on = p_on
		soon = p_soon
		note = p_note
		_icon.material = null if on else grey   # 비활성: 채도 0
		queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		var down := -1
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			down = 1 if e.pressed else 0
		elif e is InputEventScreenTouch:
			down = 1 if e.pressed else 0
		if down == 1:
			_press = true
			accept_event()
		elif down == 0 and _press:
			_press = false
			pressed.emit()
			accept_event()

	func _draw() -> void:
		_icon.position = Vector2((size.x - 96.0) * 0.5, 4)
		var font := get_theme_default_font()
		var ink := Palette.c(Palette.INK)
		var ir := Rect2(_icon.position, Vector2(96, 96))
		# 비활성 작은 표시: 준비 중 = 자물쇠, 밤에만 = 달 (오른쪽 아래)
		if not on:
			var mark := "lock" if soon else "moon"
			var mr := Rect2(ir.end - Vector2(36, 36), Vector2(32, 32))
			draw_rect(mr.grow(3), Color(ink, 0.85))
			draw_texture_rect_region(Art.tex("ui16"), mr, Rect2(SpriteGen.UI16.find(mark) * 16, 0, 16, 16))
		# 알림 배지 (오른쪽 위)
		if note != "":
			var c := Vector2(ir.end.x - 4, ir.position.y + 6)
			draw_circle(c, 18.0, ink)
			draw_circle(c, 15.0, Palette.c(Palette.RED))
			var tw := font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			draw_string(font, c + Vector2(-tw * 0.5, 9), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Palette.c(Palette.PAPER))
		# 이름 (어두운 판 위)
		var name_: String = app.get("name", "")
		var nw := font.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var np := Vector2((size.x - nw) * 0.5, ir.end.y + 34)
		draw_rect(Rect2(np - Vector2(8, 26), Vector2(nw + 16, 34)), Color(ink, 0.7 if on else 0.5))
		draw_string(font, np, name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Palette.c(Palette.PAPER) if on else Palette.c(Palette.G4))
