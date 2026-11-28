extends PanelContainer
## 화면 왼쪽 위 보유 돈: 동전 아이콘 + '₩ 123,450' (굵은 숫자).
## 바뀌면 숫자가 ROLL_SEC 동안 굴러가며 바뀌고, 굴러가는 중에 또 바뀌면 지금 보이는 값에서 새 값으로 이어서 굴러가요.
## 동전이 빨려 들어오면(pop) 칸이 살짝 튀어요. Wallet은 읽기만 해요 (hud가 money_changed를 받아 changed()를 불러요).

const ROLL_SEC := 0.5
const POP_SEC := 0.25
const ICON := 32.0              # 16×16 동전 도트 2배

var wallet: Wallet = null
var _icon: TextureRect
var _label: Label
var _shown := 0.0
var _from := 0.0
var _to := 0
var _t := ROLL_SEC
var _pop := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	add_child(h)
	_icon = TextureRect.new()
	_icon.texture = icon16("coin")
	_icon.custom_minimum_size = Vector2(ICON, ICON)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_icon)
	_label = Label.new()
	_label.theme_type_variation = "Number"
	_label.add_theme_color_override("font_color", Palette.c(Palette.YELLOW))
	h.add_child(_label)
	_shown = wallet.money
	_to = wallet.money
	_label.text = text_of(_to)


static func icon16(icon_name: String) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = Art.tex("ui16")
	a.region = Rect2(SpriteGen.UI16.find(icon_name) * 16, 0, 16, 16)
	return a


static func text_of(n: int) -> String:
	## 123450 → '₩ 123,450'
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + "₩ " + s + out


func changed() -> void:
	_from = _shown
	_to = wallet.money
	_t = 0.0


func pop() -> void:
	_pop = POP_SEC


func coin_center() -> Vector2:
	## 동전이 빨려 들어갈 곳 (전역 좌표)
	return _icon.get_global_rect().get_center()


func _process(dt: float) -> void:
	if _t < ROLL_SEC:
		_t += dt
		var k := ease(clampf(_t / ROLL_SEC, 0.0, 1.0), 0.4)
		_shown = lerpf(_from, float(_to), k)
	elif int(_shown) != wallet.money:
		# 불러오기·새 게임처럼 신호 없이 바뀐 값은 바로
		_shown = wallet.money
		_to = wallet.money
	var txt := text_of(int(round(_shown)))
	if _label.text != txt:
		_label.text = txt
	if _pop > 0.0:
		_pop = maxf(0.0, _pop - dt)
		pivot_offset = size * 0.5
		scale = Vector2.ONE * (1.0 + 0.12 * sin(PI * (1.0 - _pop / POP_SEC)))
	elif scale != Vector2.ONE:
		scale = Vector2.ONE
