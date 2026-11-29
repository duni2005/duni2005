extends Control
## 화면 왼쪽 위 직원 아이콘 줄: 직원 명부(factory.staff)의 직원마다 32×32 얼굴 도트(2배 = 64px) + 오른쪽 아래 상태 배지(16×16 도트 2배).
##   출근해 있으면 그 몸(Worker)의 배지, 결근이면 회색 얼굴 + ✕, 퇴근(밤)이면 달, 정문에서 들어오는 중이면 발.
##   배지 = Worker.Badge (대기 Zz · 이동 중 발 · 배달 나감 박스+남은 초 · 수리 중 렌치 · 불 끄는 중 소화기 ·
##          물건 가지러 감 상자 · 막힘 ! · 결근 회색+✕ · 퇴근 달). 막힘(!)이면 칸이 깜빡여요.
##   한 줄 최대 MAX개, 나머지는 '+5'. 탭하면 picked(직원) (hud가 카메라를 옮기고 작은 카드를 열어요).
## 직원 상태는 읽기만 해요.

signal picked(worker)

const TILE := 88.0              # 칸 (버튼 최소 크기)
const GAP := 12.0
const MAX := 8
const FACE := 64.0              # 32×32 얼굴 2배
const BADGE := 32.0             # 16×16 배지 2배
const BLINK_HZ := 3.0

var manager = null              # worker_manager.gd (명부는 manager.roster)
const Worker := preload("res://scripts/workers/worker.gd")
var suppressed := false         # 정보창이 열린 동안 숨겨요 (hud)
var _t := 0.0
var _press_x := -1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _staff() -> Array:
	return manager.roster.staff if manager.roster != null else []


func _shown() -> int:
	return mini(MAX, _staff().size())


func _badge_of(e: Dictionary, w) -> int:
	if w != null:
		return w.badge()
	match str(e["status"]):
		"absent":
			return Worker.Badge.ABSENT
		"work":
			return Worker.Badge.WALK   # 정문에서 들어오는 중
	return Worker.Badge.OFF


func _process(dt: float) -> void:
	_t += dt
	var n: int = _shown() + (1 if _staff().size() > MAX else 0)
	var want := Vector2(maxf(0.0, n * (TILE + GAP) - GAP), TILE if n > 0 else 0.0)
	if custom_minimum_size != want:
		custom_minimum_size = want
		size = want
	visible = n > 0 and not suppressed
	if visible:
		queue_redraw()


func _gui_input(e: InputEvent) -> void:
	var down := -1
	var x := 0.0
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		down = 1 if e.pressed else 0
		x = (e as InputEventMouseButton).position.x
	elif e is InputEventScreenTouch:
		down = 1 if e.pressed else 0
		x = (e as InputEventScreenTouch).position.x
	if down == 1:
		_press_x = x
		accept_event()
	elif down == 0 and _press_x >= 0.0:
		var i := int(_press_x / (TILE + GAP))
		_press_x = -1.0
		if i >= 0 and i < _shown():
			var w = manager.worker_of(int(_staff()[i]["id"]))
			if w != null:
				picked.emit(w)
		accept_event()


func _draw() -> void:
	var panel := get_theme_stylebox("panel", "PanelContainer")
	var faces := Art.tex("worker_faces")
	var ui := Art.tex("ui16")
	var font := get_theme_default_font()
	var ink := Palette.c(Palette.INK)
	for i in _shown():
		var e: Dictionary = _staff()[i]
		var w = manager.worker_of(int(e["id"]))
		var r := Rect2(Vector2(i * (TILE + GAP), 0), Vector2(TILE, TILE))
		var b: int = _badge_of(e, w)
		panel.draw(get_canvas_item(), r)
		var grey: bool = b == Worker.Badge.ABSENT
		var face := Rect2(r.position + Vector2(TILE - FACE, TILE - FACE) * 0.5, Vector2(FACE, FACE))
		var col: int = SpriteGen.face_col(str(DB.workers[e["kind"]]["job"]), int(e["face"]))
		draw_texture_rect_region(faces, face, Rect2(col * 32, 0, 32, 32), Color(0.45, 0.45, 0.45) if grey else Color.WHITE)
		# 막힘(!): 칸 테두리가 노랗게 깜빡
		if b == Worker.Badge.PROBLEM and int(_t * BLINK_HZ * 2.0) % 2 == 0:
			draw_rect(r.grow(-1), Palette.c(Palette.YELLOW), false, 4.0)
		var icon: String = Worker.BADGE_ICON.get(b, "")
		var si := SpriteGen.UI16.find(icon)
		if si >= 0:
			var br := Rect2(r.end - Vector2(BADGE, BADGE) + Vector2(6, 6), Vector2(BADGE, BADGE))
			draw_rect(br.grow(2), Color(ink, 0.85))
			draw_texture_rect_region(ui, br, Rect2(si * 16, 0, 16, 16))
		var sec: int = w.badge_seconds() if w != null else -1
		if sec >= 0:
			var p := r.position + Vector2(4, 24)
			draw_string_outline(font, p, str(sec), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, ink)
			draw_string(font, p, str(sec), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Palette.c(Palette.PAPER))
	var more: int = _staff().size() - MAX
	if more > 0:
		var r := Rect2(Vector2(MAX * (TILE + GAP), 0), Vector2(TILE, TILE))
		panel.draw(get_canvas_item(), r)
		var t := "+%d" % more
		var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string_outline(font, r.get_center() + Vector2(-tw * 0.5, 9), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 5, ink)
		draw_string(font, r.get_center() + Vector2(-tw * 0.5, 9), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Palette.c(Palette.PAPER))
