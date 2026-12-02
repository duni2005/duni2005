class_name TitleScenery
extends Control
## Main menu scenery: the painted title landscape (assets/ui/title/title_bg.jpg: sky, the DUNI
## tower with its glowing mango, hills and meadow) with two moving layers on top of it:
##   clouds — the sky's clouds cut out as their own sprites (cloud_N.png), drifting slowly
##            across the sky and wrapping round, each at its own pace with a slight bob;
##   light  — sunlight: a pulsing glow, slow-turning rays and a twinkling flare on the mango at
##            the tower's top, and soft sun shafts sweeping down from the upper right (additive).
## The picture covers the screen, centred on the tower.
##   play_entry(): the view settles back from a slight zoom while the light comes up.
##   play_dive(done): the camera pushes into the tower, then `done` runs.
signal dive_finished
## The painting's size and where things are on it.
const VIEW := Vector2(941, 1672)
const SUN := Vector2(566, 556)
const TOWER := Vector2(566, 700)
## On wide screens the band around this height stays in view.
const FOCUS_Y: float = 640
const ENTRY_TIME: float = 2.4
const DIVE_TIME: float = 1.5
## Cloud sprites: file, top-left on the painting, drift speed (px/s) and bob.
const CLOUDS = [["cloud_0.png", Vector2(488, 37), 7.0, 5.0], ["cloud_1.png", Vector2(0, 417), 4.5, 7.0], ["cloud_2.png", Vector2(657, 574), 2.5, 3.0]]
var time: float = 0
var entry: float = 1
var dive: float = 0
var tween: Tween
var background: Texture2D
var cloud_tex: Array = []
var glow: GradientTexture2D
var light: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background = load("res://assets/ui/title/title_bg.jpg")
	for c in CLOUDS:cloud_tex.append(load("res://assets/ui/title/" + c[0]))
	var g := Gradient.new();g.set_color(0, Color(1, .95, .75, .9));g.set_color(1, Color(1, .95, .75, 0))
	glow = GradientTexture2D.new();glow.gradient = g;glow.fill = GradientTexture2D.FILL_RADIAL;glow.fill_from = Vector2(.5, .5);glow.fill_to = Vector2(1, .5);glow.width = 128;glow.height = 128
	# The sunlight is a layer of its own, added onto the picture.
	light = Control.new();light.mouse_filter = Control.MOUSE_FILTER_IGNORE;light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var add := CanvasItemMaterial.new();add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD;light.material = add
	light.draw.connect(_draw_light);add_child(light)
	resized.connect(queue_redraw)

func _process(dt: float) -> void:
	if is_visible_in_tree():time += dt;queue_redraw();light.queue_redraw()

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

func _draw() -> void:
	if background == null:return
	_view(self, 0)
	draw_texture_rect(background, Rect2(Vector2.ZERO, VIEW), false)
	# Clouds drift right and come back in from the left.
	_view(self, .3)
	for i in range(CLOUDS.size()):
		var tex: Texture2D = cloud_tex[i]
		if tex == null:continue
		var c: Array = CLOUDS[i];var w: float = tex.get_width()
		var x: float = fposmod(c[1].x + w + time * float(c[2]), VIEW.x + w) - w
		var y: float = c[1].y + sin(time * .35 + i * 2.1) * float(c[3])
		draw_texture(tex, Vector2(x, y), Color(1, 1, 1, clampf(entry * 1.5, 0, 1)))
	# Fades to white as the camera enters the tower.
	if dive > .6:
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, (dive - .6) / .4))

func _draw_light() -> void:
	var on: float = clampf(entry * 1.4 - .2, 0, 1) * (1 - dive)
	if on <= 0:return
	# Sun shafts from the upper right, slowly shifting.
	light.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var corner := Vector2(size.x * 1.05, -size.y * .05);var reach: float = size.length() * 1.1
	for i in range(4):
		var a: float = deg_to_rad(118 + i * 9 + sin(time * .17 + i * 1.7) * 2.5);var spread: float = deg_to_rad(2.2 + i % 2 * 1.6)
		var alpha: float = (.045 + .03 * sin(time * .5 + i * 2.3)) * on
		light.draw_polygon(PackedVector2Array([corner, corner + Vector2.from_angle(a - spread) * reach, corner + Vector2.from_angle(a + spread) * reach]), PackedColorArray([Color(1, .97, .85, alpha), Color(1, .97, .85, 0), Color(1, .97, .85, 0)]))
	# The mango's glow: a breathing halo, turning rays and a twinkling flare.
	_view(light, 0)
	var pulse: float = .5 + .5 * sin(time * 1.6)
	var r: float = 52 + 10 * pulse
	light.draw_texture_rect(glow, Rect2(SUN - Vector2.ONE * r, Vector2.ONE * r * 2), false, Color(1, 1, 1, (.16 + .12 * pulse) * on))
	for i in range(12):
		var a: float = time * .12 + i * TAU / 12;var ray: float = (80 + 30 * sin(time * .9 + i * 1.3)) * (1 if i % 2 == 0 else .6)
		var side := Vector2.from_angle(a + PI * .5) * 3.5
		light.draw_polygon(PackedVector2Array([SUN + side, SUN - side, SUN + Vector2.from_angle(a) * ray]), PackedColorArray([Color(1, .9, .6, .1 * on), Color(1, .9, .6, .1 * on), Color(1, .9, .6, 0)]))
	var twinkle: float = .55 + .45 * sin(time * 2.7)
	for d in [Vector2(1, 0), Vector2(0, 1)]:
		var arm: float = 26 * twinkle + 8
		light.draw_colored_polygon(PackedVector2Array([SUN - d * arm, SUN + Vector2(-d.y, d.x) * 2.2, SUN + d * arm, SUN - Vector2(-d.y, d.x) * 2.2]), Color(1, 1, .9, .35 * twinkle * on))
