class_name FieldLight
extends Control
## Sunlight over the garden floor (assets/vfx/field_light.gdshader): drifting tree-canopy shadows,
## dappled leaf gaps, sun shafts and pollen. The parent sets `view` (arena → this control) and
## `side` each frame; it draws over the floor and under the units, across all the scenery.
const SHADER = preload("res://assets/vfx/field_light.gdshader")
const CANOPY = preload("res://assets/vfx/canopy_noise.png")
var view: Transform2D = Transform2D.IDENTITY
var side: float = 800.0
## How far past the garden it reaches (the placing board's copy stops at the garden: the scenery's
## own copy lights what lies beyond).
var reach: float = ArenaFloor.MARGIN

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	material = ShaderMaterial.new();material.shader = SHADER
	material.set_shader_parameter("canopy", CANOPY)

func set_view(value: Transform2D, garden: float) -> void:
	view = value;side = garden;visible = GameSettings.shader_effects;queue_redraw()

func _process(_dt: float) -> void:
	# One clock for every copy (the battle floor and the scenery behind it line up), kept here in
	# full precision and handed to the shader already wrapped.
	var clock: float = Time.get_ticks_msec() * .001
	var m: ShaderMaterial = material
	var wind: Vector2 = Vector2(.0021, .0012) * clock
	m.set_shader_parameter("drift", _wrap(wind))
	m.set_shader_parameter("drift_mid", _wrap(wind * 1.5))
	m.set_shader_parameter("drift_fine", _wrap(wind * 2.0))
	m.set_shader_parameter("drift_fleck", _wrap(wind * 2.6))
	m.set_shader_parameter("drift2", _wrap(Vector2(-.0016, .0019) * clock))
	m.set_shader_parameter("sway", Vector2(sin(clock * .5), cos(clock * .37)) * .0035)
	m.set_shader_parameter("ray_shift", fposmod(clock * .006, 1.0))
	m.set_shader_parameter("ray_shift2", fposmod(clock * -.0078, 1.0))
	m.set_shader_parameter("phase", fposmod(clock * .35, TAU))
	var motes: Vector2 = Vector2(.18, -.32) * clock
	var whole := Vector2(floorf(motes.x), floorf(motes.y))
	m.set_shader_parameter("mote_frac", motes - whole)
	m.set_shader_parameter("mote_cell", Vector2(fposmod(whole.x, 256), fposmod(whole.y, 256)))
	m.set_shader_parameter("twinkle", fposmod(clock * 2.0, TAU))

func _wrap(v: Vector2) -> Vector2:return Vector2(fposmod(v.x, 1.0), fposmod(v.y, 1.0))

func _draw() -> void:
	material.set_shader_parameter("arena", side / ArenaMap.BOARD)
	draw_set_transform_matrix(view)
	var a := Vector2.ONE * -reach;var b := Vector2.ONE * (side + reach)
	var points := PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
	var uvs := PackedVector2Array()
	for point in points:uvs.append(point / ArenaMap.BOARD)
	draw_polygon(points, PackedColorArray([Color.WHITE]), uvs)
