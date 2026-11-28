extends Node2D
## 공장 화면 (탑뷰 도트). 시뮬레이션 상태는 읽기만 해요.
## 층 순서 (아래 → 위)
##   바닥 타일(TileMapLayer) → 전선·파이프·물 샘(얇게) → 벽 타일(TileMapLayer) → 방 표시(점선·이름판)
##   → 설비 스프라이트(설비 하나당 Sprite2D) → 레일 위 물건(한 노드 _draw로 일괄)
##   → 천장 형광등 빛(더하기 합성) → 표시(전력 등·고스트·선택)
##   → '층 보기'를 켜면 전선·파이프를 진하게 맨 위에 한 번 더
##   밤에는 night_fx가 전체를 어둡게(화면 UI는 따로라 그대로)

const TILE := 32.0
const TILE_FLOOR_FROM_X := 40     # 이 x부터 정문 쪽은 사무실 타일 바닥
const LIGHT_SPACING := 8          # 천장 형광등 간격 (칸)
const LIGHT_SIZE := 9.0           # 형광등 빛 웅덩이 지름 (칸)
const LIGHT_COLOR := Color(1.0, 0.92, 0.6, 0.16)  # 누런 형광등 (더해서 그려요)
const POSTER_EVERY := 13          # 벽 포스터 빈도 (칸)

const RoomOverlay := preload("res://scripts/view/room_overlay.gd")
const LineLayer := preload("res://scripts/view/line_layer.gd")
const BuildingLayer := preload("res://scripts/view/building_layer.gd")
const ItemLayer := preload("res://scripts/view/item_layer.gd")
const MarkerLayer := preload("res://scripts/view/marker_layer.gd")
const NightFx := preload("res://scripts/view/night_fx.gd")

var factory: Factory = null
var ghost := {}             # {def, pos, rot, ok}
var selected = null         # Building
var show_layers := false    # 켜면 전선·파이프를 진하게

var floor_layer: TileMapLayer
var wall_layer: TileMapLayer
var buildings: Node2D       # BuildingLayer
var items: Node2D           # ItemLayer
var lights: Node2D         # 형광등 빛 웅덩이


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	RenderingServer.set_default_clear_color(Palette.c(Palette.INK).darkened(0.45))
	var ts := _tile_set()
	floor_layer = _tile_layer(ts)
	_add(LineLayer, {"bold": false})
	wall_layer = _tile_layer(ts)
	_add(RoomOverlay, {})
	buildings = _add(BuildingLayer, {})
	items = _add(ItemLayer, {})
	lights = Node2D.new()
	lights.name = "Lights"
	add_child(lights)
	_add(MarkerLayer, {})
	_add(LineLayer, {"bold": true})
	_add(NightFx, {})   # 밤: 어둡게 + 작업 컴퓨터만 은은하게
	if factory.room != null:
		_fill_room(factory.room)


func _add(script: Script, props: Dictionary) -> Node2D:
	var n: Node2D = script.new()
	n.set("world", self)
	for k in props:
		n.set(k, props[k])
	add_child(n)
	return n


func add_actor(n: Node) -> void:
	## 플레이어처럼 움직이는 것: 설비·물건 위, 형광등 빛 아래에 끼워 넣어요
	add_child(n)
	move_child(n, lights.get_index())


func visible_rect() -> Rect2:
	## 지금 화면에 보이는 월드 영역 (조금 넉넉하게)
	var inv := get_viewport().get_canvas_transform().affine_inverse()
	var a: Vector2 = inv * Vector2.ZERO
	var b: Vector2 = inv * get_viewport_rect().size
	return Rect2(a, b - a).abs().grow(TILE)


func cell_rect(c: Vector2i, s: Vector2i = Vector2i.ONE) -> Rect2:
	return Rect2(Vector2(c) * TILE, Vector2(s) * TILE)


func cell_center(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * TILE


# ---------- 바닥·벽 타일 ----------

func _tile_set() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(Art.DOT, Art.DOT)
	var src := TileSetAtlasSource.new()
	src.texture = Art.tex("tiles")
	src.texture_region_size = Vector2i(Art.DOT, Art.DOT)
	for i in SpriteGen.TILES.size():
		src.create_tile(Vector2i(i, 0))
	ts.add_source(src, 0)
	return ts


func _tile_layer(ts: TileSet) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.tile_set = ts
	l.scale = Vector2(Art.SCALE, Art.SCALE)
	add_child(l)
	return l


func _set_tile(l: TileMapLayer, c: Vector2i, tile_name: String) -> void:
	l.set_cell(c, 0, Vector2i(Art.tile_index(tile_name), 0))


func _fill_room(room: Room) -> void:
	var inner := room.interior()
	for y in range(inner.position.y, inner.end.y):
		for x in range(inner.position.x, inner.end.x):
			var c := Vector2i(x, y)
			var t := "floor"
			if room.terrain_at(c) == Room.T.NO_BUILD:
				t = "hazard"
			elif x >= TILE_FLOOR_FROM_X:
				t = "office"
			else:
				var h := absi(hash(c)) % 23
				t = "floor_worn" if h == 0 else ("floor_quad" if h < 3 else "floor")
			_set_tile(floor_layer, c, t)
	var ring := inner.grow(1)
	for y in range(ring.position.y, ring.end.y):
		for x in range(ring.position.x, ring.end.x):
			var c := Vector2i(x, y)
			match room.terrain_at(c):
				Room.T.WALL:
					var poster := y == -1 and absi(hash(c)) % POSTER_EVERY == 0
					_set_tile(wall_layer, c, "wall_poster" if poster else "wall")
				Room.T.DOOR:
					_set_tile(wall_layer, c, "door")
				Room.T.CORRIDOR:
					_set_tile(wall_layer, c, "barrier")
	_add_lights(inner)
	# 복도: 벽 바깥으로 이어지는 어두운 통로와 양옆 벽
	for r in room.corridor_rects():
		var dir := -1 if r.position.y < 0 else 1
		for k in range(1, Room.CORRIDOR_LEN + 1):
			var y: int = r.position.y + dir * k
			for x in range(r.position.x, r.end.x):
				_set_tile(floor_layer, Vector2i(x, y), "corridor")
			_set_tile(wall_layer, Vector2i(r.position.x - 1, y), "corridor_wall")
			_set_tile(wall_layer, Vector2i(r.end.x, y), "corridor_wall")


func _add_lights(inner: Rect2i) -> void:
	## 누런 형광등: 부드러운 원형 빛을 더하기 합성으로 바닥·설비 위에 살짝 얹어요 (스프라이트 몇 개뿐)
	var g := Gradient.new()
	g.set_color(0, LIGHT_COLOR)
	g.set_color(1, Color(LIGHT_COLOR, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var half := int(LIGHT_SPACING / 2.0)
	for y in range(inner.position.y + half, inner.end.y, LIGHT_SPACING):
		for x in range(inner.position.x + half, inner.end.x, LIGHT_SPACING):
			var s := Sprite2D.new()
			s.texture = tex
			s.material = mat
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			s.position = Vector2(x, y) * TILE
			s.scale = Vector2.ONE * (LIGHT_SIZE * TILE / 64.0)
			lights.add_child(s)

