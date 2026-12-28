class_name ArenaFrame
extends StyleBox
## The ArenaUI v2 surface: a flat `face` (its own shadow included) with a 2px outline round it in a
## dark shade of the face's colour,
## a faint top-lit gradient in the face's own hue (no light lines), and a coloured rim that fades
## down into a darker partner of its hue. The face stays a plain
## StyleBoxFlat; the content margins are copied from it when wrapped.

var face: StyleBoxFlat
var outline: StyleBoxFlat
var sheen: StyleBoxFlat
var shade: StyleBoxFlat
var lit: float = 1.0
## Extra outline under a flat surface (a window, a card or chip without a lip): its bottom edge
## reads 2px thicker than the sides, a quiet hint of depth.
const BASE: float = 2.0

static func wrap(flat: StyleBoxFlat, strength: float = 1.0) -> ArenaFrame:
	var f := ArenaFrame.new();f.face = flat;f.lit = strength
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:f.set_content_margin(side, flat.get_margin(side))
	# A button's lip now sits inside the box: the content centres on the face above it.
	# A flat surface (no lip) has a thicker outline along its bottom instead: the same centring.
	var lip: float = f._lip() if f._lip() > 0 else BASE
	if lip > 0:f.set_content_margin(SIDE_TOP, flat.get_margin(SIDE_TOP) - lip * .5);f.set_content_margin(SIDE_BOTTOM, flat.get_margin(SIDE_BOTTOM) + lip * .5)
	f.outline = StyleBoxFlat.new();f.outline.draw_center = false;f.outline.border_color = Color("070b12", .9);f.outline.set_border_width_all(2)
	f.sheen = StyleBoxFlat.new();f.sheen.draw_center = false;f.sheen.border_blend = true
	f.shade = StyleBoxFlat.new();f.shade.draw_center = false;f.shade.border_blend = true
	return f

## A button's lip (a short hard shadow straight down); a window's soft drop shadow is not one.
func _lip() -> float:
	# A sunk (pressed) face keeps the same total: what its lip loses its expand margin moves it down by.
	return face.shadow_offset.y + face.shadow_size + maxf(0, face.expand_margin_bottom) if face.shadow_size <= 2 and face.shadow_offset.y <= ArenaUI.LIP and face.shadow_color.a > 0 else 0.0

func _draw(item: RID, rect: Rect2) -> void:
	# Whole pixels: a card sized by a container can end on a half pixel, which made its outline
	# thin on one side and thick on the other.
	var end: Vector2 = rect.end.round();rect.position = rect.position.round();rect.size = end - rect.position
	# Everything stays inside the box: the 2px outline on its edge, the face (and a button's lip)
	# inside that, so the outline is the same 2px on every side and never merges with a
	# neighbour's or gets cut off by a clipping parent.
	var lip: float = _lip()
	var flat: bool = lip <= 0
	var outer: Rect2 = rect
	var inner: Rect2 = rect.grow(-2);inner.size.y -= lip + (BASE if flat else 0.0)
	var r: Rect2 = inner.grow_individual(face.expand_margin_left, face.expand_margin_top, face.expand_margin_right, face.expand_margin_bottom)
	var radius: int = face.corner_radius_top_left
	# The outline: the face's own hue, deeper and darker (dark orange round an orange button,
	# deep navy round a navy card), never plain black.
	var bg: Color = face.bg_color
	var ink: Color = Color.from_hsv(bg.h, minf(1, bg.s * 1.25 + .12), clampf(bg.v * .55, .07, .45), .95) if bg.a > .5 else Color("0b1220", .9)
	# A coloured border is itself the outline: the same 2px on the edge, no dark ring outside it.
	var bw: int = face.border_width_top
	var coloured: bool = bw > 0 and face.border_color.a > .3 and face.border_color.s > .08
	if coloured:
		var body: Rect2 = rect;body.size.y -= lip
		if flat:
			# The coloured rim's darker partner shows under the face as the thicker bottom edge.
			outline.draw_center = true;outline.bg_color = _flat_rim(face.border_color);outline.border_color = outline.bg_color;outline.set_corner_radius_all(radius);outline.set_border_width_all(0)
			outline.draw(item, rect);outline.set_border_width_all(2);body.size.y -= BASE
		face.draw(item, body)
		var edge: Array = ArenaUI.rim_line(body.grow_individual(face.expand_margin_left, face.expand_margin_top, face.expand_margin_right, face.expand_margin_bottom), radius, bw, face.border_color, _flat_rim(face.border_color) if flat else Color(0, 0, 0, 0))
		RenderingServer.canvas_item_add_polyline(item, edge[0], edge[1], bw, true)
		r = body.grow_individual(face.expand_margin_left, face.expand_margin_top, face.expand_margin_right, face.expand_margin_bottom).grow(-bw)
		if flat:_shade(item, r, maxi(0, radius - bw))
		_sheen(item, r, maxi(0, radius - bw));return
	# An opaque face sits on a filled shape of the outline colour, so the outline meets the face
	# and its lip with no seam; a see-through face gets a ring.
	var solid: bool = face.bg_color.a > .9
	if inner.size.x < 4 or inner.size.y < 4:
		face.draw(item, rect);return
	outline.draw_center = solid;outline.bg_color = ink;outline.border_color = ink
	outline.set_corner_radius_all(radius + 2);outline.border_width_bottom = 2 + int(BASE) if flat else 2
	if solid:outline.draw(item, outer)
	face.draw(item, inner)
	if not solid:outline.draw(item, outer)
	if flat:_shade(item, r, radius)
	_sheen(item, r, radius)

## A flat surface's rim keeps its own hue down to the bottom, only darker (a button's turns).
func _flat_rim(c: Color) -> Color:return Color(c.darkened(.32), c.a)
## A flat surface (a window, card or panel; not a button) darkens softly towards its bottom.
func _shade(item: RID, r: Rect2, radius: int) -> void:
	if lit <= 0 or face.bg_color.a < .5 or r.size.y < 16:return
	shade.set_corner_radius_all(maxi(0, radius));shade.border_width_bottom = int(r.size.y * .6)
	shade.border_color = Color(0, 0, 0, .24 * minf(1, lit));shade.bg_color = Color(0, 0, 0, 0);shade.draw(item, r)

## Top half: a light band fading down into the face.
func _sheen(item: RID, r: Rect2, radius: int) -> void:
	if lit <= 0 or face.bg_color.a < .3:return
	var band: Rect2 = r.grow(-1)
	sheen.set_corner_radius_all(maxi(0, radius - 1));sheen.border_width_top = int(band.size.y * .5)
	# Light in the face's own hue, not white.
	var glow: Color = face.bg_color.lightened(.45)
	sheen.border_color = Color(glow, .07 * lit);sheen.bg_color = Color(glow, 0);sheen.draw(item, band)
