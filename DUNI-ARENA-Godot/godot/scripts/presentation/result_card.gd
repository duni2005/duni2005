class_name ResultCard
extends Control
## Finished-room result page: ray fan and medallion with the outcome icon, title, detail line,
## optional unit icons (e.g. the predicted team) and reward chips. Fills the room panel.
var icon: String = "star"
var title: String = ""
var detail: String = ""
var accent: Color = ArenaUI.GOLD
var types: Array[int] = []
var types_caption: String = ""
var chips: Array[String] = []
var age: float = 0
## The result picture's key (see ResultArt); without it the icon stands in.
var art: String = ""
## The page background for a result picture key (ResultMood), drawn by the window round the card.
static func mood_of(art_key: String) -> String:return "gold" if art_key == "prediction_success" else "red" if art_key == "prediction_failure" else ""
## Laid out like the battle result: big title at the top, a grey line, the picture taking the
## height that is left, the units, then the numbers one a line in a box.
func _fixed() -> float:
	var h: float = 16 + 52
	if not detail.is_empty():h += 22 * (1 + detail.count("\n"))
	if not types.is_empty():h += 58 + (14 if not types_caption.is_empty() else 0)
	if not chips.is_empty():h += maxf(76, 28 * chips.size() + 24) + 8
	return h + 16

func _ready() -> void:
	# Tall enough for what it shows with a small picture; a taller room gives the picture more.
	mouse_filter = Control.MOUSE_FILTER_IGNORE;custom_minimum_size.y = _fixed() + 90;size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not UiMotion.enabled:age = 10
	set_process(UiMotion.enabled)

func _process(dt: float) -> void:
	age += dt;queue_redraw()

func _draw() -> void:
	var font: Font = ArenaUI.heading_font();var text_font: Font = get_theme_default_font()
	var show: float = clampf((age - .1) / .35, 0, 1)
	var y: float = 16 + 40
	draw_string(font, Vector2(0, y), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 44, Color(accent.lightened(.2), show))
	y += 12
	if not detail.is_empty():
		draw_multiline_string(text_font, Vector2(24, y + 14), detail, HORIZONTAL_ALIGNMENT_CENTER, size.x - 48, 14, -1, Color(.7, .75, .88, show))
		y += 22 * (1 + detail.count("\n"))
	var art_h: float = clampf(size.y - _fixed(), 60, minf(210, size.x * .5))
	ResultArt.paint(self, Rect2(Vector2(size.x * .5 - art_h * .55, y + 4), Vector2(art_h * 1.1, art_h)), art, icon, accent, age)
	y += art_h + 12
	if not types.is_empty():
		if not types_caption.is_empty():
			draw_string(text_font, Vector2(0, y + 10), types_caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(.6, .65, .8, show));y += 14
		var step: float = 46;var x: float = size.x * .5 - step * (types.size() - 1) * .5
		for t in types:
			var at := Vector2(x, y + 22);draw_circle(at, 20, Color("0c1220"));UnitIcon.draw(self, Rect2(at - Vector2(17, 17), Vector2(34, 34)), t)
			draw_arc(at, 20, 0, TAU, 32, Color(accent, .7 * show), 1.5, true);x += step
		y += 58
	if chips.is_empty():return
	# The numbers one a line, each with its icon and colour, in one box (as in the battle result).
	var a: float = clampf((age - .35) / .35, 0, 1);var widest: float = 0
	for chip in chips:widest = maxf(widest, font.get_string_size(chip, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + (28 if ResultLines.style(chip)[0] != "" else 0))
	var box_w: float = minf(size.x - 32, maxf(300, widest + 48))
	# Roomy (it can hold several numbers): at least 76 high, the lines centred in it.
	var box_h: float = maxf(76, 28 * chips.size() + 24);var rect := Rect2(Vector2((size.x - box_w) * .5, y), Vector2(box_w, box_h))
	draw_style_box(ArenaUI.card_style(), rect)
	for i in range(chips.size()):
		var st: Array = ResultLines.style(chips[i]);var col: Color = accent.lightened(.35) if st[0] == "" else st[1]
		var w: float = font.get_string_size(chips[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + (28 if st[0] != "" else 0)
		var x0: float = size.x * .5 - w * .5;var ly: float = rect.position.y + (box_h - 28 * chips.size()) * .5 + i * 28 + 8 * (1 - a)
		if st[0] != "":
			var tex: Texture2D = ArenaIcon.texture(st[0])
			if tex != null:draw_texture_rect(tex, Rect2(x0, ly + 2, 20, 20), false, Color(1, 1, 1, a))
			x0 += 28
		draw_string(font, Vector2(x0, ly + 19), chips[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(col, a))
