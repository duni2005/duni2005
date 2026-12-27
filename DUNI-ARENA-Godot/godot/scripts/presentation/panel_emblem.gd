class_name PanelEmblem
extends Control
## Quiet watermark behind a page panel so its empty space reads as designed. "room" puts a faint
## room emblem with ornament lines low in the panel; "result" turns a slow ray fan behind the title.
var icon: String = "battle"
var caption: String = ""
var tint: Color = Color("c9b27a")
var mode: String = "room"
## Result background mood ("gold" / "red", see ResultMood).
var mood: String = ""
var age: float = 0
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE;set_process(UiMotion.enabled)
func _process(dt: float) -> void:
	age += dt;queue_redraw()
func _draw() -> void:
	if mode == "result":_draw_result();return
	if size.y < 300:return
	var r: float = minf(size.x, size.y) * .19;var c := Vector2(size.x * .5, size.y - r * 1.9)
	VfxArt.glow(self, c, r * 2.4, tint, .05 + .02 * sin(age * .8))
	draw_arc(c, r * 1.12, 0, TAU, 72, Color(tint, .08), 1.5, true)
	draw_arc(c, r * 1.3, age * .06, age * .06 + TAU * .78, 72, Color(tint, .05), 1, true)
	ArenaIcon.draw(self, c, icon, r * 1.25, Color(1, 1, 1, .08))
	for side in [-1, 1]:
		var inner := Vector2(c.x + side * r * 1.5, c.y);var outer := Vector2(c.x + side * (size.x * .5 - 22), c.y)
		draw_line(inner, outer, Color(tint, .09), 1)
		draw_colored_polygon(PackedVector2Array([outer + Vector2(0, -3), outer + Vector2(3 * side, 0), outer + Vector2(0, 3), outer - Vector2(3 * side, 0)]), Color(tint, .14))
	if not caption.is_empty():
		draw_string(get_theme_default_font(), Vector2(0, c.y + r * 1.75), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(tint, .22))
func _draw_result() -> void:
	# Out to the frame's inner edge (back over the panel's content margins, inside its 2px outline
	# and thicker bottom edge), with the frame's own corner radius.
	var back: Rect2 = Rect2(Vector2.ZERO, size).grow(14);var radius: float = ArenaUI.RADIUS_WINDOW - 2
	var panel := get_parent() as PanelContainer
	if panel != null:
		var sb: StyleBox = panel.get_theme_stylebox("panel")
		back = Rect2(Vector2.ZERO, size).grow_individual(sb.get_margin(SIDE_LEFT) - 2, sb.get_margin(SIDE_TOP) - 2, sb.get_margin(SIDE_RIGHT) - 2, sb.get_margin(SIDE_BOTTOM) - 2 - ArenaFrame.BASE)
		if sb is ArenaFrame:radius = maxf(0, (sb as ArenaFrame).face.corner_radius_top_left - 2)
	ResultMood.paint(self, back, mood, age, radius)
	var c := Vector2(size.x * .5, size.y * .36);var reach: float = maxf(size.x, size.y) * .7
	VfxArt.glow(self, c, minf(size.x, size.y) * .55, tint, .1 + .03 * sin(age * 1.2))
	for i in range(14):
		var a: float = i * TAU / 14 + age * .05
		draw_primitive(PackedVector2Array([c, c + Vector2.from_angle(a) * reach, c + Vector2.from_angle(a + .07) * reach]),PackedColorArray([ Color(tint, .025)]),PackedVector2Array())
	draw_arc(c, 92, 0, TAU, 72, Color(tint, .1), 1.5, true)
