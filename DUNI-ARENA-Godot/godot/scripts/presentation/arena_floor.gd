class_name ArenaFloor
extends RefCounted
## The arena floor as a clean vector-style meadow inside the tower: grass tones, a winding worn
## path with a few stepping stones and puddles, a bush fringe, and beyond it rune pillars,
## boulders, columns, statues and fallen columns. A shader paints it once into cached textures
## (tiles), drawn in arena units. Two canopy-shadow layers are painted the same way and drawn
## over it every frame with a slow sway, so the shade moves like leaves in the wind.
const MARGIN: float = 800 # arena units of scenery around the arena
const SIZE: int = 2048
const SHADOW_MARGIN: float = 320 # the moving shade only falls in and near the arena
const SHADOW_SIZE: int = 1024
const SHADER = preload("res://assets/vfx/arena_floor.gdshader")
const BASE := Color("4f7a34")
## Painting a whole large floor in one frame is one very heavy GPU frame (about 11M shaded
## pixels for 사각 정원 · 대; a phone's GPU watchdog can end the app). Each layer is painted in
## TILE-pixel tiles instead, TILES_PER_FRAME a frame, nearest the middle first; a tile not painted
## yet shows the plain grass colour. PAD pixels of overlap keep the tile seams invisible.
const TILE: int = 1024
const PAD: int = 2
const TILES_PER_FRAME: int = 1
## Painted sides kept (the oldest is freed beyond this).
const KEEP: int = 2
## Map side → per layer, its tiles: {viewport, rect (texture pixels), ready (frame it shows from)}.
static var layers: Dictionary = {}
static var pending: Array = []
static var pumped: int = -1

## Texture pixels for a map: the same detail per arena unit as the small garden.
static func _pixels(side: float, layer: int) -> int:
	return roundi((SIZE if layer == 0 else SHADOW_SIZE) * (side + (MARGIN if layer == 0 else SHADOW_MARGIN) * 2) / (800.0 + (MARGIN if layer == 0 else SHADOW_MARGIN) * 2))

## Layer 0 is the floor; 1 and 2 are the two canopy-shadow masks.
static func tiles(layer: int = 0, side: float = 800) -> Array:
	var key: int = roundi(side)
	if not layers.has(key):
		while layers.size() >= KEEP:_free(layers.keys()[0])
		var set: Array = []
		var root: Window = (Engine.get_main_loop() as SceneTree).root
		for i in range(3):
			var px: int = _pixels(side, i);var count: int = ceili(px / float(TILE));var list: Array = []
			for ty in range(count):
				for tx in range(count):
					var rect := Rect2i(tx * TILE, ty * TILE, mini(TILE, px - tx * TILE), mini(TILE, px - ty * TILE))
					var viewport := SubViewport.new();viewport.size = rect.size + Vector2i.ONE * PAD * 2;viewport.transparent_bg = true;viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
					var paint := ColorRect.new();paint.size = Vector2(px, px);paint.position = -Vector2(rect.position - Vector2i.ONE * PAD)
					var material := ShaderMaterial.new();material.shader = SHADER;material.set_shader_parameter("margin", MARGIN if i == 0 else SHADOW_MARGIN);material.set_shader_parameter("layer", i);material.set_shader_parameter("side", side);paint.material = material
					viewport.add_child(paint);root.add_child.call_deferred(viewport)
					list.append({"viewport": viewport, "rect": Rect2(rect), "ready": -1, "order": i * 1e7 + (Vector2(rect.get_center()) - Vector2.ONE * px * .5).length()})
			set.append(list)
		layers[key] = set
		var queue: Array = set[0] + set[1] + set[2];queue.sort_custom(func(a, b):return a.order < b.order)
		pending.append_array(queue)
	return layers[key][layer]
static func _free(key: int) -> void:
	for list in layers[key]:
		for tile in list:
			pending.erase(tile)
			if is_instance_valid(tile.viewport):tile.viewport.queue_free()
	layers.erase(key)
## Starts painting the next tiles (once a frame, from whichever draw comes first).
static func _pump() -> void:
	var frame: int = Engine.get_frames_drawn()
	if frame == pumped:return
	pumped = frame
	var n: int = 0
	while n < TILES_PER_FRAME and not pending.is_empty():
		var tile: Dictionary = pending.pop_front()
		if not is_instance_valid(tile.viewport) or not tile.viewport.is_inside_tree():pending.push_front(tile);return
		tile.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE;tile.ready = frame + 2;n += 1

## Draws the floor of a `side`-unit garden in arena space with `margin` units of scenery around
## it; the canopy shade sways with `time` (seconds).
static func draw(canvas: CanvasItem, margin: float, time: float = 0, side: float = 800) -> void:
	margin = clampf(margin, 0, MARGIN)
	var dest := Rect2(-margin, -margin, side + margin * 2, side + margin * 2)
	# Plain grass colour shows where the texture is not painted yet.
	canvas.draw_rect(dest, BASE)
	_draw_layer(canvas, 0, side, dest, _source(margin, MARGIN, _pixels(side, 0), side))
	var shade: float = minf(margin, SHADOW_MARGIN)
	for i in [1, 2]:
		var sway := Vector2(sin(time * .55 + i * 2.1), cos(time * .4 + i * 1.3)) * 5.0
		_draw_layer(canvas, i, side, Rect2(Vector2(-shade, -shade) + sway, Vector2.ONE * (side + shade * 2)), _source(shade, SHADOW_MARGIN, _pixels(side, i), side))
	_pump()
## The painted tiles of `layer` that fall in `source` (texture pixels), drawn over `dest`.
static func _draw_layer(canvas: CanvasItem, layer: int, side: float, dest: Rect2, source: Rect2) -> void:
	var scale: Vector2 = dest.size / source.size;var frame: int = Engine.get_frames_drawn()
	for tile in tiles(layer, side):
		if tile.ready < 0 or frame < tile.ready:continue
		var part: Rect2 = source.intersection(tile.rect)
		if part.size.x <= 0 or part.size.y <= 0:continue
		canvas.draw_texture_rect_region(tile.viewport.get_texture(), Rect2(dest.position + (part.position - source.position) * scale, part.size * scale), Rect2(part.position - tile.rect.position + Vector2.ONE * PAD, part.size))
static func _source(margin: float, painted: float, pixels: int, side: float) -> Rect2:
	var px: float = pixels / (side + painted * 2)
	return Rect2(Vector2.ONE * (painted - margin) * px, Vector2.ONE * (side + margin * 2) * px)
