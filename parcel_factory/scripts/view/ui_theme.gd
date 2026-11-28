extends RefCounted
## 픽셀 UI 테마 (assets/ui/pixel_theme.tres). tools/gen_assets가 구워 두고, 없으면 코드로 바로 만들어요.
##   패널·버튼: 2px 테두리 9-slice 도트(StyleBoxTexture, 그림은 SpriteGen.ui_frames). 버튼은 기본/눌림/비활성,
##             눌리면 글자도 2px 아래로 내려가요.
##   글꼴: assets/fonts/Galmuri11.ttf(본문) · Galmuri9.ttf(작은 글씨). 없으면 기본 글꼴 (README에 받는 곳).
##         도트 글꼴은 안티앨리어싱을 끄고 정수 배율로만: Galmuri11은 12px 격자 → 24(2배)·36(3배),
##         Galmuri9은 10px 격자 → 20(2배).
## 크기 기준(기준 해상도 1600×900): 본문 24 · 작은 글씨 20 · 제목 36(32 이상, 3배) · 숫자는 굵게(외곽선).

const THEME_PATH := "res://assets/ui/pixel_theme.tres"
const FONT_BODY := "res://assets/fonts/Galmuri11.ttf"
const FONT_SMALL := "res://assets/fonts/Galmuri9.ttf"
const BODY := 24
const SMALL := 20
const TITLE := 36
const NUMBER_OUTLINE := 4       # 굵은 숫자 (외곽선으로 두껍게)
const FRAME_MARGIN := 6         # 9-slice 가장자리 (2px 테두리 + 턱)
## 버튼 모양 이름 → 바탕 칸 (SpriteGen.UI_FRAMES)
const VARIATIONS := {"ModeOn": "btn_on", "ModeOrange": "btn_on_orange", "ModeBlue": "btn_on_blue", "ModeRed": "btn_on_red"}


static func load_theme() -> Theme:
	var t: Theme = null
	if ResourceLoader.exists(THEME_PATH):
		t = (load(THEME_PATH) as Theme).duplicate()
	if t == null:
		t = build()
	t.default_font = font(false)
	t.default_font_size = BODY
	return t


static func build() -> Theme:
	var t := Theme.new()
	t.default_font_size = BODY
	var paper := Palette.c(Palette.PAPER)
	var ink := Palette.c(Palette.INK)
	# 버튼
	t.set_stylebox("normal", "Button", _btn("btn", false))
	t.set_stylebox("hover", "Button", _btn("btn", false))
	t.set_stylebox("pressed", "Button", _btn("btn_pressed", true))
	t.set_stylebox("hover_pressed", "Button", _btn("btn_pressed", true))
	t.set_stylebox("disabled", "Button", _btn("btn_disabled", false))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(k, "Button", paper)
	t.set_color("font_disabled_color", "Button", Palette.c(Palette.G3))
	t.set_color("font_outline_color", "Button", ink)
	t.set_constant("outline_size", "Button", 2)
	for v in VARIATIONS:
		t.set_type_variation(v, "Button")
		t.set_stylebox("normal", v, _btn(VARIATIONS[v], false))
		t.set_stylebox("hover", v, _btn(VARIATIONS[v], false))
		t.set_stylebox("pressed", v, _btn("btn_pressed", true))
	# 패널: 반투명 어두운 판 (글자 뒤에 깔아 어떤 바닥 위에서도 읽히게)
	t.set_stylebox("panel", "PanelContainer", _frame("panel", 4, Vector4(14, 8, 14, 8)))
	t.set_type_variation("Pill", "PanelContainer")
	t.set_stylebox("panel", "Pill", _frame("pill", FRAME_MARGIN, Vector4(20, 6, 20, 6)))
	# 글자
	t.set_color("font_color", "Label", paper)
	t.set_color("font_outline_color", "Label", ink)
	t.set_type_variation("Number", "Label")
	t.set_constant("outline_size", "Number", NUMBER_OUTLINE)
	return t


static func font(small: bool) -> Font:
	## 도트 글꼴(있으면): 안티앨리어싱·힌팅 끄기. 없으면 기본 글꼴
	var path := FONT_SMALL if small else FONT_BODY
	if not ResourceLoader.exists(path):
		if small and ResourceLoader.exists(FONT_BODY):
			path = FONT_BODY
		else:
			return ThemeDB.fallback_font
	var f := load(path) as FontFile
	if f == null:
		return ThemeDB.fallback_font
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.multichannel_signed_distance_field = false
	return f


static func has_pixel_font() -> bool:
	return ResourceLoader.exists(FONT_BODY)


static func _region(name: String) -> Rect2:
	var i := SpriteGen.UI_FRAMES.find(name)
	return Rect2(i * SpriteGen.UI_FRAME, 0, SpriteGen.UI_FRAME, SpriteGen.UI_FRAME)


static func _frame(name: String, margin: int, content: Vector4) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = Art.tex("ui_frames")
	sb.region_rect = _region(name)
	sb.texture_margin_left = margin
	sb.texture_margin_top = margin
	sb.texture_margin_right = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = content.x
	sb.content_margin_top = content.y
	sb.content_margin_right = content.z
	sb.content_margin_bottom = content.w
	return sb


static func _btn(name: String, pressed: bool) -> StyleBoxTexture:
	## 눌림은 글자가 2px 아래로 (위 여백 +2, 아래 여백 −2)
	return _frame(name, FRAME_MARGIN, Vector4(14, 10 if pressed else 8, 14, 8 if pressed else 10))
