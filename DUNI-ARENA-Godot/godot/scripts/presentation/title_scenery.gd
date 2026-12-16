class_name TitleScenery
extends Control
## Main menu scenery: the painted title landscape (assets/ui/title/title_bg.jpg: a sky with clouds and
## wind streaks, the DUNI tower with its glowing mango on a hill, ruins, the meadow and its path)
## brought to life in layers:
##   ground — the painting under a breeze shader (assets/vfx/title_meadow.gdshader): the grass
##            and flowers sway, gusts sweep a sheen across the meadow, a glint drifts on the sky;
##   petals — white petals blown across the meadow, fluttering as they turn;
##   shine  — (additive shader, assets/vfx/title_shine.gdshader) warm sunlight and soft god rays
##            from the upper right, and the mango's radiance: core, breathing bloom, corona, streak;
##   light  — (additive) wind streaks sliding along the sky's painted ones and over the grass,
##            pollen motes floating up, and golden sparks bursting from the mango that spread
##            and slowly fade.
## The picture covers the screen, centred on the tower.
##   play_entry(): the view settles back from a slight zoom while the light comes up.
##   play_dive(done): the camera pushes into the tower, then `done` runs.
signal dive_finished
## The painting's size and where things are on it.
const VIEW := Vector2(941, 1672)
const SUN := Vector2(575, 643)
const TOWER := Vector2(575, 780)
const HORIZON: float = 1010
## On wide screens the band around this height stays in view.
const FOCUS_Y: float = 720
const ENTRY_TIME: float = 2.4
const DIVE_TIME: float = 1.5
const MEADOW_SHADER = preload("res://assets/vfx/title_meadow.gdshader")
const SHINE_SHADER = preload("res://assets/vfx/title_shine.gdshader")
const PETALS: int = 18
const MOTES: int = 40
const SPARKS: int = 30
## The sky's painted wind streaks run up to the right at this slope.
const WIND := Vector2(1, -.46)
var time: float = 0
var entry: float = 1
var dive: float = 0
var tween: Tween
var background: Texture2D
var white: ImageTexture
## A soft round glow for the light particles.
var soft: GradientTexture2D
var ground: Control
var petals: Control
var shine: Control
var light: Control
var veil: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background = load("res://assets/ui/title/title_bg.jpg")
	var dot := Image.create(1, 1, false, Image.FORMAT_RGBA8);dot.fill(Color.WHITE);white = ImageTexture.create_from_image(dot)
	var g := Gradient.new();g.set_color(0, Color(1, 1, 1, 1));g.set_color(1, Color(1, 1, 1, 0));g.add_point(.35, Color(1, 1, 1, .45))
	soft = GradientTexture2D.new();soft.gradient = g;soft.fill = GradientTexture2D.FILL_RADIAL;soft.fill_from = Vector2(.5, .5);soft.fill_to = Vector2(1, .5);soft.width = 64;soft.height = 64
	ground = _layer(_draw_ground);var meadow := ShaderMaterial.new();meadow.shader = MEADOW_SHADER;meadow.set_shader_parameter("horizon", HORIZON / VIEW.y);ground.material = meadow
	petals = _layer(_draw_petals)
	shine = _layer(_draw_shine);var glow := ShaderMaterial.new();glow.shader = SHINE_SHADER;glow.set_shader_parameter("view", VIEW);glow.set_shader_parameter("sun", SUN);shine.material = glow
	# The light is a layer of its own, added onto the picture.
	light = _layer(_draw_light);var add := CanvasItemMaterial.new();add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD;light.material = add
	veil = _layer(_draw_veil)
	resized.connect(func():for c in [ground, petals, shine, light, veil]:c.queue_redraw())
func _layer(draw_fn: Callable) -> Control:
	var c := Control.new();c.mouse_filter = Control.MOUSE_FILTER_IGNORE;c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.draw.connect(draw_fn);add_child(c);return c

func _process(dt: float) -> void:
	if not is_visible_in_tree():return
	time += dt
	(ground.material as ShaderMaterial).set_shader_parameter("on", _on())
	(shine.material as ShaderMaterial).set_shader_parameter("on", _on())
	for c in [ground, petals, shine, light, veil]:c.queue_redraw()

func play_entry() -> void:
	if tween != null:tween.kill()
	dive = 0
	if not UiMotion.enabled:entry = 1;return
	entry = 0;tween = create_tween();tween.tween_property(self, "entry", 1.0, ENTRY_TIME)

func play_dive() -> void:
	if tween != null:tween.kill()
	if not UiMotion.enabled:dive = 0;dive_finished.emit();return
	dive = 0;tween = create_tween();tween.tween_property(self, "dive", 1.0, DIVE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():dive_finished.emit())

## Covers the screen: [scale, offset] of the painting, the tower kept in view.
func _fit() -> Array:
	var k: float = maxf(size.x / VIEW.x, size.y / VIEW.y)
	var off := Vector2((size.x - VIEW.x * k) * .5, size.y * .5 - FOCUS_Y * k)
	off.y = clampf(off.y, size.y - VIEW.y * k, 0);off.x = clampf(off.x, size.x - VIEW.x * k, 0)
	return [k, off]
## Painting → screen, with the entry settle and the dive zoom about the tower.
func _view(canvas: CanvasItem, depth: float) -> void:
	var fit: Array = _fit();var k: float = fit[0];var off: Vector2 = fit[1]
	var settle: float = 1 - _ease_out(entry)
	var s: float = 1 + dive * dive * (1.2 + depth * 1.6) + settle * (.06 + depth * .04)
	canvas.draw_set_transform(off + k * (TOWER - TOWER * s), 0, Vector2.ONE * k * s)
static func _ease_out(t: float) -> float:return 1 - pow(1 - t, 3)
## How much the moving layers show (they come up with the entry and go with the dive).
func _on() -> float:return clampf(entry * 1.4 - .2, 0, 1) * (1 - dive)
## A steady pseudo-random number per particle and channel.
static func _rand(i: int, k: int) -> float:return fposmod(sin(i * 12.9898 + k * 78.233) * 43758.5453, 1.0)

func _draw_ground() -> void:
	if background == null:return
	_view(ground, 0)
	ground.draw_texture_rect(background, Rect2(Vector2.ZERO, VIEW), false)

## Petals blown left to right over the meadow (a few higher, over the hills), each turning and
## fluttering (its width beats as it spins).
func _draw_petals() -> void:
	var on: float = _on()
	if on <= 0:return
	_view(petals, .15)
	for i in range(PETALS):
		var speed: float = 38 + 40 * _rand(i, 1);var span: float = VIEW.x + 120
		var x: float = fposmod(_rand(i, 2) * span + time * speed, span) - 60
		var y: float = HORIZON + 40 + _rand(i, 3) * (VIEW.y - HORIZON - 80) - (x / VIEW.x) * 90 + sin(time * (.8 + _rand(i, 4)) + i) * 18
		var spin: float = time * (1.5 + 2 * _rand(i, 5)) + i;var flutter: float = absf(cos(time * (2.4 + _rand(i, 6) * 2) + i * 1.7))
		var r: float = 6 + 4 * _rand(i, 7)
		var col: Color = Color(1, 1, .97, .9 * on) if i % 4 else Color(1, .93, .62, .9 * on)
		var pts := PackedVector2Array()
		for k in range(8):
			var a: float = k * TAU / 8;pts.append(Vector2(x, y) + Vector2(cos(a) * r * (.35 + .65 * flutter), sin(a) * r * .55).rotated(spin))
		petals.draw_colored_polygon(pts, col)

## One rect over the painting (UV 0..1 across it); the shader paints the light.
func _draw_shine() -> void:
	_view(shine, 0)
	shine.draw_texture_rect(white, Rect2(Vector2.ZERO, VIEW), false)

func _draw_veil() -> void:
	_draw_sparks()
	veil.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# Fades to white as the camera enters the tower.
	if dive > .6:veil.draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, (dive - .6) / .4))

func _draw_light() -> void:
	var on: float = _on()
	if on <= 0:return
	_view(light, 0)
	_draw_wind(on)
	# Pollen motes rising slowly on the breeze, twinkling.
	for i in range(MOTES):
		var span: float = VIEW.x + 60
		var x: float = fposmod(_rand(i, 11) * span + time * (10 + 14 * _rand(i, 12)), span) - 30
		var rise: float = VIEW.y - HORIZON + 200
		var y: float = VIEW.y - fposmod(_rand(i, 13) * rise + time * (8 + 10 * _rand(i, 14)), rise) + sin(time * .9 + i) * 6
		var tw: float = .5 + .5 * sin(time * (1.5 + _rand(i, 15) * 2) + i * 2.1)
		var r: float = 1.4 + 1.8 * _rand(i, 16)
		_glow(light, Vector2(x, y), r * 2.4, Color(1, .94, .7, .35 * tw * on))

## Golden sparks (drawn over the light, so they stay gold on the bright sky): each leaves the
## mango, drifts out (sinking a little) and fades as it goes.
func _draw_sparks() -> void:
	var on: float = _on()
	if on <= 0:return
	_view(veil, 0)
	for i in range(SPARKS):
		var life: float = 6.0 + 3.0 * _rand(i, 41);var u: float = fposmod(time / life + _rand(i, 42), 1.0)
		var dir := Vector2.from_angle(_rand(i, 43) * TAU);var reach: float = 70 + 120 * _rand(i, 44)
		var out: float = 1 - pow(1 - u, 2.2)
		var pos: Vector2 = SUN + dir * (14 + reach * out) + Vector2(sin(time * .6 + i) * 5, 40 * u * u)
		var alpha: float = minf(u * 8, 1) * pow(1 - u, 1.4) * on
		var r: float = (5.5 + 5 * _rand(i, 45)) * (1 - .5 * u)
		_glow(veil, pos, r * 2.4, Color(1, .9, .5, .18 * alpha))
		_glow(veil, pos, r, Color(1, .93, .6, .4 * alpha))
		_glow(veil, pos, r * .45, Color(1, .97, .8, .5 * alpha))

## A soft round glow of radius r.
func _glow(canvas: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	canvas.draw_texture_rect(soft, Rect2(at - Vector2.ONE * r, Vector2.ONE * r * 2), false, col)

## Wind: bright strokes sliding up the sky along its painted streaks, and lower, curling
## gusts running across the meadow. Each lives a few seconds: it grows, glides and fades.
func _draw_wind(on: float) -> void:
	var dir: Vector2 = WIND.normalized()
	for i in range(5):
		var life: float = 5.5 + 2 * _rand(i, 21);var t: float = fposmod(time + _rand(i, 22) * life, life) / life
		var start := Vector2(-120 + _rand(i, 23) * 700, 260 + _rand(i, 24) * 520) + dir * t * 520
		var length: float = 220 + 160 * _rand(i, 25);var fade: float = sin(t * PI)
		_stroke(start, dir, length, 0.0, 4.0, Color(1, 1, 1, .4 * fade * on))
	for i in range(4):
		var life: float = 4.0 + 1.5 * _rand(i, 31);var t: float = fposmod(time + _rand(i, 32) * life, life) / life
		var start := Vector2(-200 + t * 900 + _rand(i, 33) * 300, HORIZON + 120 + _rand(i, 34) * 520)
		_stroke(start, Vector2(1, -.12), 180 + 90 * _rand(i, 35), 22 + 14 * _rand(i, 36), 3.0, Color(1, 1, .92, .3 * sin(t * PI) * on))
## One wind stroke: a line along `dir`, bent by `curl` (a gentle S), thickest and brightest in
## the middle.
func _stroke(from: Vector2, dir: Vector2, length: float, curl: float, width: float, col: Color) -> void:
	if col.a <= .003:return
	var n := Vector2(-dir.y, dir.x)
	var pts := PackedVector2Array();var cols := PackedColorArray()
	for k in range(13):
		var u: float = k / 12.0
		pts.append(from + dir * length * u + n * sin(u * TAU) * curl * .5)
		cols.append(Color(col, col.a * sin(u * PI)))
	light.draw_polyline_colors(pts, cols, width, true)
