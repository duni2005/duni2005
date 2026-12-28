class_name LoadingScreen
extends CanvasLayer
## Short loading cover for entering the tower, the next floor and custom battle: a dark gradient,
## a warrior running and a mango hopping in place on a white floor, and a loading bar.
## The music fades out as it opens (unless kept, as when climbing to the next floor); music asked
## for while it is up starts once it lifts.
const FADE_IN: float = .3
const FADE_OUT: float = .4
const MIN_TIME: float = 1.2
var progress: float = 0
var keep_music: bool = false
var time: float = 0
var cover: Control
var background: GradientTexture2D
const KNIGHT_RUN = preload("res://assets/ui/loading/knight_run.png")
const KNIGHT_LAND = preload("res://assets/ui/loading/knight_land.png")
const MANGO = preload("res://assets/ui/loading/mango.png")
const GROUND = preload("res://assets/ui/loading/ground.png")
## The ground: a third of the strip shows (GROUND_VIEW px wide), scrolling left at GROUND_SPEED
## px/s so the two seem to run; its ends fade out over GROUND_FADE of the view.
const GROUND_VIEW: float = 136
const GROUND_SPEED: float = 110
const GROUND_FADE: float = .3
## The strip's ground line, as a share of its height from the top.
const GROUND_LINE: float = .836
## The warrior's stride and the mango's hop (s), and how much of each is in the air.
const STRIDE: float = .44
const STRIDE_AIR: float = .6
const HOP: float = .62
const HOP_AIR: float = .7

## Covers the screen, runs `work` behind the cover, then lifts and runs `done`.
## Without UI motion both run at once. With `keep_music` the music plays on underneath.
static func run(host: Node, work: Callable, done: Callable = Callable(), keep_music: bool = false) -> void:
	if not keep_music:BackgroundMusic.hold()
	if not UiMotion.enabled:
		work.call()
		if not keep_music:BackgroundMusic.release()
		if done.is_valid():done.call()
		return
	var screen := LoadingScreen.new();screen.keep_music = keep_music;host.get_tree().root.add_child(screen);screen._start(work, done)

func _ready() -> void:
	layer = 1200
	var g := Gradient.new();g.offsets = PackedFloat32Array([0, .55, 1]);g.colors = PackedColorArray([Color("1c1838"), Color("0e1428"), Color("070a14")])
	background = GradientTexture2D.new();background.gradient = g;background.fill_from = Vector2(0, 0);background.fill_to = Vector2(0, 1);background.width = 4;background.height = 256
	cover = Control.new();cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);cover.mouse_filter = Control.MOUSE_FILTER_STOP;add_child(cover)
	cover.draw.connect(_paint)

func _process(delta: float) -> void:
	time += delta;cover.queue_redraw()

func _start(work: Callable, done: Callable) -> void:
	cover.modulate.a = 0
	var t := create_tween()
	t.tween_property(cover, "modulate:a", 1.0, FADE_IN)
	t.parallel().tween_property(self, "progress", .15, FADE_IN)
	t.tween_callback(work)
	t.tween_property(self, "progress", 1.0, MIN_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not keep_music:t.tween_callback(BackgroundMusic.release)
	t.tween_property(cover, "modulate:a", 0.0, FADE_OUT)
	t.tween_callback(func():
		if done.is_valid():done.call()
		queue_free())

func _paint() -> void:
	var size: Vector2 = cover.size;var center := Vector2(size.x * .5, size.y * .46)
	cover.draw_texture_rect(background, Rect2(Vector2.ZERO, size), false)
	# The floor: a white bar the two stand on (both stay in place).
	var floor_y: float = center.y + 34
	# The scene stays narrower than the loading bar under it (180).
	_ground(Vector2(center.x - GROUND_VIEW * .5, floor_y))
	# Both stand a little above the floor, never touching it.
	_knight(Vector2(center.x - 30, floor_y - 5))
	_mango(Vector2(center.x + 52, floor_y - 5))
	# Loading bar.
	var bar := Rect2(center.x - 90, center.y + 64, 180, 6)
	ArenaUI.bar(cover, bar, clampf(progress, 0, 1), ArenaUI.GOLD, Color("151b30"), 1)

## The warrior's run: image 1 while in the air (a small lift and lean), image 2 when a foot lands
## (a slight settle).
func _knight(foot: Vector2) -> void:
	var p: float = fmod(time, STRIDE) / STRIDE;var air: bool = p < STRIDE_AIR
	var lift: float = sin(PI * p / STRIDE_AIR) * 7 if air else 0.0
	var settle: float = sin(PI * (p - STRIDE_AIR) / (1 - STRIDE_AIR)) if not air else 0.0
	var tex: Texture2D = KNIGHT_RUN if air else KNIGHT_LAND;var h: float = 60;var w: float = h * tex.get_width() / tex.get_height()
	cover.draw_set_transform(foot - Vector2(0, lift), -.04 * lift / 7, Vector2(1 + .04 * settle, 1 - .05 * settle))
	cover.draw_texture_rect(tex, Rect2(-w * .5, -h * (.97 if air else 1.0), w, h), false)
	cover.draw_set_transform(Vector2.ZERO)
## The mango's hop, like a slime: thinner and taller on the way up and down, squashed wide on
## landing; one smooth deformation through the whole hop (stretch > 0, squash < 0).
func _mango(foot: Vector2) -> void:
	var p: float = fmod(time, HOP) / HOP;var k: float;var height: float = 0
	if p < HOP_AIR:
		var q: float = p / HOP_AIR;height = sin(PI * q) * 34;k = .2 * absf(cos(PI * q))
	else:
		var r: float = (p - HOP_AIR) / (1 - HOP_AIR);k = .2 - .5 * sin(PI * r)
	var h: float = 32;var w: float = h * MANGO.get_width() / MANGO.get_height()
	cover.draw_set_transform(foot - Vector2(0, height), 0, Vector2(1 - k * .8, 1 + k))
	cover.draw_texture_rect(MANGO, Rect2(-w * .5, -h, w, h), false)
	cover.draw_set_transform(Vector2.ZERO)
## The scrolling ground, drawn in thin slices so each fades by its distance from the view's ends.
func _ground(left_line: Vector2) -> void:
	var length: float = GROUND_VIEW * 3;var px: float = GROUND.get_width() / length;var h: float = GROUND.get_height() / px
	var top: float = left_line.y - h * GROUND_LINE;var shift: float = fmod(time * GROUND_SPEED, length);var step: float = 2
	var x: float = 0
	while x < GROUND_VIEW:
		var u: float = fmod(shift + x, length);var w: float = minf(step, length - u)
		var edge: float = minf(x, GROUND_VIEW - x) / (GROUND_VIEW * GROUND_FADE);var a: float = smoothstep(0, 1, clampf(edge, 0, 1))
		cover.draw_texture_rect_region(GROUND, Rect2(left_line.x + x, top, w, h), Rect2(u * px, 0, w * px, GROUND.get_height()), Color(1, 1, 1, a))
		x += w
