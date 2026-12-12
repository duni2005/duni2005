class_name ArenaFloor
extends RefCounted
## The arena floor: one painted meadow picture (assets/arena/meadow_floor.jpg). Its middle square
## (ARENA_SHARE of its width) is the arena inside the hedge; the rest is scenery around it. It is
## drawn at one scale so that square fills `side` units (larger gardens show it larger).
const MARGIN: float = 800 # arena units of scenery around the arena
const TEXTURE: Texture2D = preload("res://assets/arena/meadow_floor.jpg")
const ARENA_SHARE: float = 720.0 / 2160.0

## Draws the floor of a `side`-unit garden in arena space with `margin` units of scenery around it.
static func draw(canvas: CanvasItem, margin: float, side: float = 800) -> void:
	margin = clampf(margin, 0, MARGIN)
	var px: float = TEXTURE.get_width();var arena: float = px * ARENA_SHARE;var k: float = side / arena
	var dest := Rect2(-margin, -margin, side + margin * 2, side + margin * 2)
	canvas.draw_texture_rect_region(TEXTURE, dest, Rect2(Vector2.ONE * ((px - arena) * .5 - margin / k), Vector2.ONE * (side + margin * 2) / k))
