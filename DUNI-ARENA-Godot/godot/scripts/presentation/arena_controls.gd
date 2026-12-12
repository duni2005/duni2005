class_name ArenaControls
extends RefCounted
## ArenaUI looks for the stock controls Godot would otherwise draw itself: switches, sliders,
## text fields, popup menus and option-button arrows. Icons are drawn once at start-up.

const ON := Color("ffa24a")
const TRACK := Color("0d1322")

static func apply(theme: Theme) -> void:
	# Switch (CheckButton): a pill track with a round knob.
	theme.set_icon("checked", "CheckButton", _switch(true, false))
	theme.set_icon("unchecked", "CheckButton", _switch(false, false))
	theme.set_icon("checked_disabled", "CheckButton", _switch(true, true))
	theme.set_icon("unchecked_disabled", "CheckButton", _switch(false, true))
	for name in ["checked", "unchecked", "checked_disabled", "unchecked_disabled"]:theme.set_icon(name + "_mirrored", "CheckButton", theme.get_icon(name, "CheckButton"))
	for name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:theme.set_color(name, "CheckButton", ArenaUI.TEXT)
	theme.set_stylebox("focus", "CheckButton", StyleBoxEmpty.new())
	# CheckBox and radio items (also inside popup menus).
	theme.set_icon("checked", "CheckBox", _tick(true));theme.set_icon("unchecked", "CheckBox", _tick(false))
	theme.set_icon("radio_checked", "CheckBox", _dot(true));theme.set_icon("radio_unchecked", "CheckBox", _dot(false))
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:theme.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	# Slider: a dark rounded track, an orange fill, a light knob.
	var track := ArenaUI.box(TRACK, Color("070b12", .8));track.set_corner_radius_all(4);track.content_margin_top = 3;track.content_margin_bottom = 3
	var fill := ArenaUI.box(ON, Color.TRANSPARENT);fill.set_corner_radius_all(4);fill.content_margin_top = 3;fill.content_margin_bottom = 3
	theme.set_stylebox("slider", "HSlider", track);theme.set_stylebox("grabber_area", "HSlider", fill);theme.set_stylebox("grabber_area_highlight", "HSlider", fill)
	theme.set_icon("grabber", "HSlider", _knob(Color("f2f4fa")));theme.set_icon("grabber_highlight", "HSlider", _knob(Color.WHITE.lerp(ON, .25)));theme.set_icon("grabber_disabled", "HSlider", _knob(ArenaUI.DISABLED))
	theme.set_icon("tick", "HSlider", ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8)))
	theme.set_stylebox("focus", "HSlider", StyleBoxEmpty.new())
	# Text field: a sunken dark well, a lit rim when focused.
	var well := ArenaUI.box(Color("0d1322"), ArenaUI.BORDER);well.set_corner_radius_all(ArenaUI.RADIUS_BUTTON);well.content_margin_left = 12;well.content_margin_right = 12;well.content_margin_top = 8;well.content_margin_bottom = 8
	var lit: StyleBoxFlat = well.duplicate();lit.border_color = Color("9cc4ff");lit.set_border_width_all(2)
	var read: StyleBoxFlat = well.duplicate();read.bg_color = Color("161d2d")
	theme.set_stylebox("normal", "LineEdit", well);theme.set_stylebox("focus", "LineEdit", lit);theme.set_stylebox("read_only", "LineEdit", read)
	theme.set_color("font_color", "LineEdit", ArenaUI.TEXT);theme.set_color("font_placeholder_color", "LineEdit", Color(ArenaUI.MUTED, .7))
	theme.set_color("caret_color", "LineEdit", ON);theme.set_color("selection_color", "LineEdit", Color(ON, .35));theme.set_color("font_selected_color", "LineEdit", ArenaUI.TEXT)
	# Popup menus (option lists, context menus): a framed window, a soft row highlight.
	var menu := ArenaUI.window_style();menu.shadow_size = 10;menu.shadow_offset = Vector2(0, 4)
	for side in ["left", "right", "top", "bottom"]:menu.set("content_margin_" + side, 6)
	var row := ArenaUI.box(Color(1, 1, 1, .07), Color.TRANSPARENT);row.set_corner_radius_all(8)
	theme.set_stylebox("panel", "PopupMenu", menu);theme.set_stylebox("hover", "PopupMenu", row)
	var rule := StyleBoxLine.new();rule.color = Color("070b12", .55);theme.set_stylebox("separator", "PopupMenu", rule)
	theme.set_color("font_color", "PopupMenu", ArenaUI.TEXT);theme.set_color("font_hover_color", "PopupMenu", Color.WHITE.lerp(ArenaUI.TEXT, .5));theme.set_color("font_disabled_color", "PopupMenu", Color(ArenaUI.MUTED, .55))
	theme.set_constant("v_separation", "PopupMenu", 12);theme.set_constant("item_start_padding", "PopupMenu", 8);theme.set_constant("item_end_padding", "PopupMenu", 8)
	theme.set_icon("radio_checked", "PopupMenu", _dot(true));theme.set_icon("radio_unchecked", "PopupMenu", _dot(false))
	theme.set_icon("checked", "PopupMenu", _tick(true));theme.set_icon("unchecked", "PopupMenu", _tick(false))
	theme.set_icon("arrow", "OptionButton", _chevron())
	theme.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	# Rich text follows the label colours.
	theme.set_color("default_color", "RichTextLabel", ArenaUI.TEXT)
	theme.set_stylebox("normal", "RichTextLabel", StyleBoxEmpty.new());theme.set_stylebox("focus", "RichTextLabel", StyleBoxEmpty.new())

## An anti-aliased shape from a signed distance per pixel (negative inside).
static func _paint(w: int, h: int, colour: Callable) -> ImageTexture:
	var image := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:image.set_pixel(x, y, colour.call(Vector2(x + .5, y + .5)))
	return ImageTexture.create_from_image(image)

static func _over(below: Color, above: Color) -> Color:
	var a: float = above.a + below.a * (1 - above.a)
	if a <= 0:return Color(0, 0, 0, 0)
	return Color((above.r * above.a + below.r * below.a * (1 - above.a)) / a, (above.g * above.a + below.g * below.a * (1 - above.a)) / a, (above.b * above.a + below.b * below.a * (1 - above.a)) / a, a)

static func _cover(d: float) -> float:return clampf(.5 - d, 0, 1)

static func _pill(p: Vector2, a: Vector2, b: Vector2, r: float) -> float:
	return Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) - r

static func _switch(on: bool, disabled: bool) -> ImageTexture:
	var track: Color = (ON if on else Color("2a3450")).darkened(.45 if disabled else 0)
	var knob: Color = Color("f2f4fa") if not disabled else Color("8a93a8")
	return _paint(48, 28, func(p: Vector2) -> Color:
		var c := Color(0, 0, 0, 0)
		var d: float = _pill(p, Vector2(14, 14), Vector2(34, 14), 12)
		c = _over(c, Color(Color("070b12"), _cover(d - 1) * .9))
		c = _over(c, Color(track, _cover(d)))
		var k: float = p.distance_to(Vector2(34 if on else 14, 14)) - 9
		c = _over(c, Color(knob, _cover(k)))
		return c)

static func _knob(fill: Color) -> ImageTexture:
	return _paint(24, 24, func(p: Vector2) -> Color:
		var d: float = p.distance_to(Vector2(12, 12)) - 10
		return _over(Color(Color("070b12"), _cover(d - 1) * .9), Color(fill, _cover(d))))

static func _dot(on: bool) -> ImageTexture:
	return _paint(20, 20, func(p: Vector2) -> Color:
		var d: float = p.distance_to(Vector2(10, 10))
		var c := Color(ArenaUI.MUTED, _cover(absf(d - 7.5) - .75))
		if on:c = _over(Color(ON, _cover(d - 8.25)), Color(Color("fff1df"), _cover(d - 3.2)))
		return c)

static func _tick(on: bool) -> ImageTexture:
	return _paint(20, 20, func(p: Vector2) -> Color:
		var box_d: float = maxf(absf(p.x - 10), absf(p.y - 10)) - 7.5
		if not on:return Color(ArenaUI.MUTED, _cover(absf(box_d) - .75))
		var c := Color(ON, _cover(box_d))
		var t: float = minf(_pill(p, Vector2(6, 10.5), Vector2(9, 13.5), 1.3), _pill(p, Vector2(9, 13.5), Vector2(14.5, 7), 1.3))
		return _over(c, Color(Color("2a1405"), _cover(t))))

static func _chevron() -> ImageTexture:
	return _paint(16, 16, func(p: Vector2) -> Color:
		var d: float = minf(_pill(p, Vector2(4, 6), Vector2(8, 10), 1.1), _pill(p, Vector2(8, 10), Vector2(12, 6), 1.1))
		return Color(ArenaUI.TEXT, _cover(d) * .8))
