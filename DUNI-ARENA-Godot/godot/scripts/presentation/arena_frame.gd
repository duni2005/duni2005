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
var lit: float = 1.0

static func wrap(flat: StyleBoxFlat, strength: float = 1.0) -> ArenaFrame:
	var f := ArenaFrame.new();f.face = flat;f.lit = strength
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:f.set_content_margin(side, flat.get_margin(side))
	f.outline = StyleBoxFlat.new();f.outline.draw_center = false;f.outline.border_color = Color("070b12", .9);f.outline.set_border_width_all(2)
	f.sheen = StyleBoxFlat.new();f.sheen.draw_center = false;f.sheen.border_blend = true
	return f

func _draw(item: RID, rect: Rect2) -> void:
	# Whole pixels: a card sized by a container can end on a half pixel, which made its outline
	# thin on one side and thick on the other.
	var end: Vector2 = rect.end.round();rect.position = rect.position.round();rect.size = end - rect.position
	var r: Rect2 = rect.grow_individual(face.expand_margin_left, face.expand_margin_top, face.expand_margin_right, face.expand_margin_bottom)
	var radius: int = face.corner_radius_top_left
	# A button's lip (a short hard shadow straight down) sits inside the outline too; a window's
	# soft drop shadow does not.
	var lip: float = face.shadow_offset.y + face.shadow_size if face.shadow_size <= 2 and face.shadow_offset.y <= ArenaUI.LIP and face.shadow_color.a > 0 else 0.0
	# The outline: a darker shade of the face's own colour (dark orange round an orange button).
	var ink: Color = Color(face.bg_color.darkened(.72), .95) if face.bg_color.a > .5 else Color("070b12", .9)
	ink.v = minf(ink.v, .22)
	# An opaque face sits on a filled shape of the outline colour 2px larger (lip included), so
	# the outline meets the face and its lip with no seam; a see-through face gets a ring.
	var solid: bool = face.bg_color.a > .9
	if r.size.x >= 4 and r.size.y >= 4:
		outline.draw_center = solid;outline.bg_color = ink;outline.border_color = ink
		outline.set_corner_radius_all(radius + 2)
		if solid:outline.draw(item, r.grow(2).grow_side(SIDE_BOTTOM, lip))
	face.draw(item, rect)
	if r.size.x < 4 or r.size.y < 4:return
	# A coloured rim fades down into a darker partner of its hue.
	var bw: int = face.border_width_top
	if bw > 0 and face.border_color.a > .3 and face.border_color.s > .08:
		var rim: Array = ArenaUI.rim_line(r, radius, bw, face.border_color)
		RenderingServer.canvas_item_add_polyline(item, rim[0], rim[1], bw + .6, true)
	if not solid:outline.draw(item, r.grow(2).grow_side(SIDE_BOTTOM, lip))
	if lit <= 0 or face.bg_color.a < .3:return
	# Top half: a light band fading down into the face.
	var band: Rect2 = r.grow(-1)
	sheen.set_corner_radius_all(maxi(0, radius - 1));sheen.border_width_top = int(band.size.y * .5)
	# Light in the face's own hue, not white.
	var glow: Color = face.bg_color.lightened(.45)
	sheen.border_color = Color(glow, .07 * lit);sheen.bg_color = Color(glow, 0);sheen.draw(item, band)
