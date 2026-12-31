class_name ResultArt
extends Control
## The picture between a result's title and its numbers (assets/ui/results/<key>.png:
## victory, defeat, retreat, prediction_success, prediction_failure, prediction_draw).
## A result without its picture yet shows its icon on a soft glow instead.
var key: String = ""
var icon: String = "star"
var accent: Color = ArenaUI.GOLD
var age: float = 0

## Kept loaded: a texture drawn and then let go is freed before the frame renders (it shows white).
static var cache: Dictionary = {}
static func texture(k: String) -> Texture2D:
	if not cache.has(k):
		var path: String = "res://assets/ui/results/%s.png" % k
		cache[k] = load(path) if k != "" and ResourceLoader.exists(path) else null
	return cache[k]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not UiMotion.enabled:age = 10
	set_process(UiMotion.enabled)
func _process(dt: float) -> void:
	age += dt;queue_redraw()
	if age > 3:set_process(false)
func _draw() -> void:paint(self, Rect2(Vector2.ZERO, size), key, icon, accent, age)

## The picture fitted (whole, centred) into `rect`, popping in over its first half second.
static func paint(c: CanvasItem, rect: Rect2, k: String, ic: String, col: Color, t: float) -> void:
	var pop: float = clampf(t / .45, 0, 1);var grow: float = 1 + 1.6 * pow(pop - 1, 3) + .9 * pow(pop - 1, 2) if pop < 1 else 1.0
	var mid: Vector2 = rect.get_center();var side: float = minf(rect.size.x, rect.size.y)
	VfxArt.glow(c, mid, side * .55, col, .16 * pop)
	var tex: Texture2D = texture(k)
	if tex != null:
		var ts: Vector2 = tex.get_size();var s: float = minf(rect.size.x / ts.x, rect.size.y / ts.y) * grow
		c.draw_texture_rect(tex, Rect2(mid - ts * s * .5, ts * s), false, Color(1, 1, 1, pop))
		return
	# No ring: the icon large, on a soft pulsing light of its colour, with motes rising round it.
	var r: float = side * .5 * grow;var beat: float = .5 + .5 * sin(t * 2.4)
	VfxArt.glow(c, mid, r * 1.2, col, (.42 + .12 * beat) * pop)
	VfxArt.glow(c, mid, r * .65, col.lightened(.35), (.3 + .1 * beat) * pop)
	for i in range(20):
		var life: float = fposmod(t * .45 + i * .618, 1.0);var spin: float = i * 2.39996
		var at: Vector2 = mid + Vector2(cos(spin), sin(spin) * .55) * r * (.55 + .4 * fposmod(i * .37, 1.0)) + Vector2(0, r * (.35 - life * .9))
		var fade: float = sin(life * PI) * pop
		if i % 3 == 0:VfxArt.star(c, at, r * .06 * (.6 + .4 * fade), col.lightened(.4), fade, t + i)
		else:c.draw_circle(at, r * (.018 + .012 * fposmod(i * .53, 1.0)), Color(col.lightened(.3), .85 * fade))
	ArenaIcon.draw(c, mid, ic, r * 1.25, Color(1, 1, 1, pop))
