class_name UnitMarks
extends RefCounted
## The round marks drawn for every unit (shadow, team rim, team arc and pointer) from one small
## texture, so they go out in a few draw calls instead of a polygon each.
const DISC := Rect2(0, 0, 96, 96)
const RING := Rect2(100, 0, 96, 96)
const ARC := Rect2(200, 0, 96, 96)
const UP := Rect2(300, 0, 24, 24)
const DOWN := Rect2(300, 48, 24, 24)
## The team arc's texture box spans this radius (arc radius 22 + half its width 3 + a margin).
const ARC_BOX: float = 24.5
static var _atlas: ImageTexture

static func atlas() -> Texture2D:
	if _atlas == null:
		# Regions sit 4 px apart so filtering never picks up a neighbour.
		var img := Image.create(328, 96, false, Image.FORMAT_RGBA8)
		for y in range(96):
			for x in range(96):
				var d: float = Vector2(x + .5 - 48, y + .5 - 48).length()
				# Disc of radius 47; the icon rim (radius .462, width .07 of the box).
				img.set_pixel(x, y, Color(1, 1, 1, clampf(47.5 - d, 0, 1)))
				img.set_pixel(100 + x, y, Color(1, 1, 1, clampf(.07 * 96 * .5 + .5 - absf(d - .462 * 96), 0, 1)))
				# Lower arc of radius 22 and width 3 (angles .12 to PI - .12) in a box of ARC_BOX.
				var k: float = 48.0 / ARC_BOX;var a: float = atan2(y + .5 - 48, x + .5 - 48)
				var cover: float = clampf(1.5 * k + .5 - absf(d - 22 * k), 0, 1)
				img.set_pixel(200 + x, y, Color(1, 1, 1, cover if a >= .12 and a <= PI - .12 else 0.0))
		# The pointer: a small triangle, up (0,-4)(-3,2)(3,2) and down, in a box of 8 at 3 px a unit.
		for y in range(24):
			for x in range(24):
				var p := Vector2(x + .5, y + .5) / 3.0 - Vector2(4, 4)
				var inside: bool = Geometry2D.point_is_inside_triangle(p, Vector2(0, -4), Vector2(-3, 2), Vector2(3, 2))
				img.set_pixel(300 + x, y, Color(1, 1, 1, 1.0 if inside else 0.0))
				img.set_pixel(300 + x, 48 + y, Color(1, 1, 1, 1.0 if Geometry2D.point_is_inside_triangle(p, Vector2(0, 4), Vector2(-3, -2), Vector2(3, -2)) else 0.0))
		_atlas = ImageTexture.create_from_image(img)
	return _atlas

static func disc(c: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	c.draw_texture_rect_region(atlas(), Rect2(center - Vector2.ONE * radius * 48 / 47.0, Vector2.ONE * radius * 96 / 47.0), DISC, color)
## The rim over a unit icon drawn in `rect`.
static func ring(c: CanvasItem, rect: Rect2, color: Color) -> void:
	var d: float = minf(rect.size.x, rect.size.y)
	c.draw_texture_rect_region(atlas(), Rect2(rect.get_center() - Vector2.ONE * d * .5, Vector2.ONE * d), RING, color)
## The team arc under a unit: radius 22 * scale round `center`.
static func arc(c: CanvasItem, center: Vector2, scale: float, color: Color) -> void:
	c.draw_texture_rect_region(atlas(), Rect2(center - Vector2.ONE * ARC_BOX * scale, Vector2.ONE * ARC_BOX * 2 * scale), ARC, color)
## The team pointer (up for team 0, down otherwise) at `at`.
static func pointer(c: CanvasItem, at: Vector2, up: bool, color: Color) -> void:
	c.draw_texture_rect_region(atlas(), Rect2(at - Vector2(4, 4), Vector2(8, 8)), UP if up else DOWN, color)
