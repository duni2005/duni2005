class_name FieldLight
extends Control
## Sunlight over the garden floor (assets/vfx/field_light.gdshader): drifting tree-canopy shadows,
## dappled leaf gaps, sun shafts and pollen. The parent sets `view` (arena → this control) and
## `side` each frame; it draws over the floor and under the units.
const SHADER = preload("res://assets/vfx/field_light.gdshader")
const REACH: float = 420.0 # arena units of scenery around the garden it covers
var view: Transform2D = Transform2D.IDENTITY
var side: float = 800.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	material = ShaderMaterial.new();material.shader = SHADER

func set_view(value: Transform2D, garden: float) -> void:
	view = value;side = garden;visible = GameSettings.shader_effects;queue_redraw()

func _draw() -> void:
	material.set_shader_parameter("arena", side / ArenaMap.BOARD)
	draw_set_transform_matrix(view)
	var a := Vector2.ONE * -REACH;var b := Vector2.ONE * (side + REACH)
	var points := PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
	var uvs := PackedVector2Array()
	for point in points:uvs.append(point / ArenaMap.BOARD)
	draw_polygon(points, PackedColorArray([Color.WHITE]), uvs)
