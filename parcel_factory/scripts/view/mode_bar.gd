extends Control
## 모드 버튼 4개 [일반][공격][이동][철거]: 상호작용 버튼 둘레에 부채꼴로 (늘 하나만 선택, 선택된 버튼은 모드 색).
## 상호작용 버튼처럼 둥근 도트 버튼(지름 104, 2px 테두리, 눌리면 2px 아래로): 부채꼴에서 서로 12px 넘게 떨어져요.
## 이 Control은 화면 전체를 덮지만 입력은 버튼만 받아요. 상태는 PlayMode 하나에만 있고 set_mode()만 불러요.
## center: 상호작용 버튼 가운데 (오른쪽 아래 모서리 기준 오프셋, hud가 정해요).

const BTN := 104.0                        # 지름 (폰에서 1cm 안팎)
const RADIUS := 164.0                     # 상호작용 버튼 가운데 → 모드 버튼 가운데 (상호작용 반지름 88 + 52 + 간격 12 이상, 바짝 붙여요)
const ANGLES := [170.0, 213.0, 256.0, 299.0]   # 도 (화면 좌표: 180 = 왼쪽, 270 = 위). 43° 간격 = 이웃과 12px 이상
const ORDER := [PlayMode.Mode.NORMAL, PlayMode.Mode.ATTACK, PlayMode.Mode.MOVE, PlayMode.Mode.DECONSTRUCT]
const COLOR := {PlayMode.Mode.NORMAL: Palette.G4, PlayMode.Mode.ATTACK: Palette.ORANGE, PlayMode.Mode.MOVE: Palette.BLUE, PlayMode.Mode.DECONSTRUCT: Palette.RED}
const OFF_COLOR := Palette.G2
const TouchButton := preload("res://scripts/view/touch_button.gd")   # 조이스틱을 잡은 채로도 눌려요

var play_mode: PlayMode = null
var center := Vector2(-80, -80)
var buttons := {}                         # 모드 -> Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for i in ORDER.size():
		var m: int = ORDER[i]
		var b := TouchButton.new()
		b.text = PlayMode.NAMES[m]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(BTN, BTN)
		b.pressed.connect(play_mode.set_mode.bind(m))
		add_child(b)
		buttons[m] = b
	play_mode.changed.connect(func(_m) -> void: refresh())
	place()
	refresh()


func place() -> void:
	for i in ORDER.size():
		var a := deg_to_rad(ANGLES[i])
		var c := center + Vector2(cos(a), sin(a)) * RADIUS
		var b: Button = buttons[ORDER[i]]
		b.anchor_left = 1.0
		b.anchor_right = 1.0
		b.anchor_top = 1.0
		b.anchor_bottom = 1.0
		b.offset_left = c.x - BTN * 0.5
		b.offset_right = c.x + BTN * 0.5
		b.offset_top = c.y - BTN * 0.5
		b.offset_bottom = c.y + BTN * 0.5


func refresh() -> void:
	for m in buttons:
		var b: Button = buttons[m]
		var face: int = COLOR[m] if m == play_mode.mode else OFF_COLOR
		for st in ["normal", "hover", "focus"]:
			b.add_theme_stylebox_override(st, _circle(face, false))
		for st in ["pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, _circle(face, true))


static func _circle(face: int, pressed: bool) -> StyleBoxFlat:
	## 도트 원: 안티앨리어싱 없이, 2px 검은 테두리 + 아래 턱. 눌리면 원 전체가 2px 내려가요
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.c(face)
	sb.border_color = Palette.c(Palette.INK)
	sb.set_border_width_all(2)
	sb.border_width_bottom = 2 if pressed else 5
	sb.set_corner_radius_all(int(BTN * 0.5))
	sb.anti_aliasing = false
	if pressed:
		sb.expand_margin_top = -2.0
		sb.expand_margin_bottom = 2.0
	return sb


func hit(p: Vector2) -> bool:
	## 화면 좌표 p가 모드 버튼 위인지 (UI 위 판정용)
	for m in buttons:
		if visible and buttons[m].get_global_rect().has_point(p):
			return true
	return false
