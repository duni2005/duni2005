extends PanelContainer
## 게임 속 컴퓨터의 앱 창 바탕 (AppBase). 모든 앱이 이 씬(scenes/computer/app_base.tscn)을 상속해요.
##   위: '브라우저 창' 틀 — 새로고침 · 가상 주소창(http://택배요청함.넷 같은 가상 주소) · 닫기
##   그 아래: 사이트마다 다른 머리(로고·색·한 줄 소개, 실제 사이트 이름·로고는 쓰지 않아요)
##   안: 세로 스크롤 카드 목록 (cards). 카드 최소 높이 96, 버튼 88(72 이상).
## 앱 내용(17·19·20·24단계)은 상속한 쪽이 build_content()·refresh()를 덮어써요.
## refresh()는 REFRESH_SEC마다, 또는 신호가 왔을 때 불러요. 시뮬레이션을 바꿀 때는 main·factory 함수만.

signal closed(app_id: String)

const DragScroll := preload("res://scripts/view/drag_scroll.gd")
const REFRESH_SEC := 0.5
const BTN := 88.0
const CARD_MIN_H := 96.0
const LOGO := 48.0               # 32×32 앱 아이콘 1.5배 (머리를 한 줄로 얇게: 목록이 넓어지게)
const GRID_2COL_W := 1300.0      # 목록 폭이 이보다 넓으면 카드를 두 줄(2열)로

var app: Dictionary = {}         # data/apps.json 한 줄
var main = null
var title := ""
var url := ""
var color := Palette.BLUE        # 사이트 테마 색 (팔레트 번호)
var accent := Palette.CYAN
var cards: VBoxContainer         # 내용 카드 목록 (세로 스크롤)
var top: VBoxContainer           # 사이트 머리와 목록 사이 고정 줄 (요약·버튼·탭: 상속한 앱이 채워요)
var header_right: HBoxContainer  # 사이트 머리 오른쪽 (요약 숫자 등)
var url_label: Label
var _t := 0.0


func setup(p_app: Dictionary, p_main) -> void:
	app = p_app
	main = p_main
	title = app.get("site", app.get("name", ""))
	url = app.get("url", "http://")
	color = _pal(app.get("color", "BLUE"))
	accent = _pal(app.get("accent", "CYAN"))


static func _pal(n: String) -> int:
	## 팔레트 이름(apps.json) → 번호
	var names := ["CLEAR", "INK", "BROWN_D", "BROWN", "CARD", "ORANGE", "ORANGE_L", "CREAM", "PAPER", "WALL", "WALL_D", "FLOOR", "FLOOR_D", "LIGHT",
		"G1", "G2", "G3", "G4", "G5", "RED", "RED_D", "PINK", "GREEN", "GREEN_D", "LIME", "BLUE", "BLUE_D", "CYAN", "PURPLE", "YELLOW", "SKIN", "TEAL"]
	var i := names.find(n)
	return i if i >= 0 else Palette.G3


func _ready() -> void:
	add_theme_stylebox_override("panel", _flat(Palette.G1, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	add_child(v)
	v.add_child(_chrome())
	v.add_child(_header())
	top = VBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	var top_pad := MarginContainer.new()
	for side in ["left", "right", "top"]:
		top_pad.add_theme_constant_override("margin_" + side, 12)
	top_pad.add_child(top)
	v.add_child(top_pad)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	DragScroll.attach(scroll)
	v.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 12)
	scroll.add_child(pad)
	cards = VBoxContainer.new()
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation", 12)
	pad.add_child(cards)
	build_content()
	refresh()


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += dt
	if _t >= REFRESH_SEC:
		_t = 0.0
		refresh()


# ---------- 상속한 앱이 덮어써요 ----------

func build_content() -> void:
	## 기본: 아직 내용이 없는 앱 (몇 단계에서 열리는지)
	var step := int(app.get("step", 0))
	add_card("이 사이트는 아직 공사 중이에요", ("%d단계에서 문을 열어요" % step) if step > 0 else "준비 중")


func refresh() -> void:
	pass


# ---------- 도우미 ----------

func add_card(head: String, body := "") -> PanelContainer:
	## 카드 한 장 (최소 높이 96): 굵은 제목 + 작은 설명
	var c := PanelContainer.new()
	c.custom_minimum_size = Vector2(0, CARD_MIN_H)
	c.add_theme_stylebox_override("panel", _flat(Palette.PAPER, 2, accent))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(v)
	var h := Label.new()
	h.text = head
	h.add_theme_color_override("font_color", Palette.c(Palette.INK))
	v.add_child(h)
	if body != "":
		var b := Label.new()
		b.text = body
		b.add_theme_font_size_override("font_size", 20)
		b.add_theme_color_override("font_color", Palette.c(Palette.G2))
		v.add_child(b)
	cards.add_child(c)
	return c


func _chrome() -> Control:
	## 브라우저 틀: [새로고침] [주소창] [닫기]
	var bar := PanelContainer.new()
	var bsb := _flat(Palette.G2, 0)
	bsb.set_content_margin_all(6)
	bar.add_theme_stylebox_override("panel", bsb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	bar.add_child(h)
	h.add_child(_icon_btn("refresh", func() -> void: refresh()))
	var addr := PanelContainer.new()
	addr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	addr.add_theme_stylebox_override("panel", _flat(Palette.PAPER, 2, Palette.INK))
	url_label = Label.new()
	url_label.text = url
	url_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	url_label.add_theme_color_override("font_color", Palette.c(Palette.G1))
	addr.add_child(url_label)
	h.add_child(addr)
	h.add_child(_icon_btn("close", func() -> void: closed.emit(app.get("id", ""))))
	return bar


func _header() -> Control:
	## 사이트 머리: 테마 색 띠 한 줄 = 로고(앱 아이콘) + 사이트 이름 + 짧은 소개 + 오른쪽 요약 (얇게)
	var head := PanelContainer.new()
	var hsb := _flat(color, 0)
	hsb.content_margin_top = 6
	hsb.content_margin_bottom = 6
	head.add_theme_stylebox_override("panel", hsb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	head.add_child(h)
	var logo := TextureRect.new()
	var a := AtlasTexture.new()
	a.atlas = Art.tex("app_icons")
	a.region = Rect2(SpriteGen.APP_ICONS.find(app.get("icon", "")) * 32, 0, 32, 32)
	logo.texture = a
	logo.custom_minimum_size = Vector2(LOGO, LOGO)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	h.add_child(logo)
	var v := HBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var dark: bool = Palette.c(color).get_luminance() > 0.55   # 밝은 띠엔 검은 글씨
	var t := Label.new()
	t.text = title
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.add_theme_font_size_override("font_size", 32)
	t.add_theme_color_override("font_color", Palette.c(Palette.INK) if dark else Palette.c(Palette.PAPER))
	v.add_child(t)
	var s := Label.new()
	s.text = app.get("tagline", "")
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.add_theme_font_size_override("font_size", 20)
	s.add_theme_color_override("font_color", Palette.c(Palette.G1) if dark else Palette.c(accent))
	v.add_child(s)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	header_right = HBoxContainer.new()
	header_right.add_theme_constant_override("separation", 16)
	h.add_child(header_right)
	return head


func make_grid() -> GridContainer:
	## 카드 격자: 목록 폭이 넓으면(폰 가로·PC) 2열, 좁으면 1열. cards 안에 넣어 쓰고, 카드는 가로로 꽉 채워요
	var g := GridContainer.new()
	var w := cards.size.x if cards.size.x > 0.0 else size.x - 40.0   # 처음 그릴 땐 목록 폭이 아직 0이라 창 폭으로
	g.columns = 2 if w >= GRID_2COL_W else 1
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_child(g)
	return g


func _icon_btn(icon: String, cb: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(BTN, BTN)
	var a := AtlasTexture.new()
	a.atlas = Art.tex("ui16")
	a.region = Rect2(SpriteGen.UI16.find(icon) * 16, 0, 16, 16)
	b.icon = a
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", 48)   # 16×16 도트 3배
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.pressed.connect(cb)
	return b


static func _flat(bg: int, border: int, border_col: int = Palette.INK) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.c(bg)
	sb.border_color = Palette.c(border_col)
	sb.set_border_width_all(border)
	sb.anti_aliasing = false
	sb.set_content_margin_all(12)
	return sb
