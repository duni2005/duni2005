class_name UiBurst
extends Control
## A short effect drawn over a control, frees itself when done:
## "place" — something landed here (a unit placed, a card slotted, an item equipped): a flash, a
##           ring opening out and sparks flying off in `color`.
## "level" — the card levelled up: its edge glows gold and pulses out, light sweeps up the card
##           and sparks rise from its bottom with a few up chevrons.
var kind: String = "place"
var color: Color = ArenaUI.GOLD
var age: float = 0
var life: float = .5
var sparks: Array = []
var host: Control
var spot: Vector2

## On `host` (local `at`; "level" covers the whole host). It is drawn in a layer of its own over
## everything else on screen (never clipped by a scrolling list or hidden by a window over it),
## following the host while it plays.
static func on(host: Control, at: Vector2, effect: String = "place", tint: Color = ArenaUI.GOLD) -> void:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree() or not UiMotion.enabled:return
	var fx := UiBurst.new();fx.kind = effect;fx.color = tint;fx.mouse_filter = Control.MOUSE_FILTER_IGNORE;fx.z_index = 20
	fx.host = host;fx.spot = at if effect == "place" else Vector2.ZERO;fx.size = host.size if effect == "level" else Vector2.ZERO
	fx.life = .5 if effect == "place" else .95
	for i in 12 if effect == "place" else 14:
		if effect == "place":fx.sparks.append({"dir": Vector2.from_angle(i * TAU / 12 + randf_range(-.2, .2)), "speed": randf_range(38, 70), "size": randf_range(2, 3.6)})
		else:fx.sparks.append({"x": randf(), "delay": randf_range(0, .35), "speed": randf_range(50, 90), "size": randf_range(1.8, 3.2)})
	var layer := CanvasLayer.new();layer.layer = 120;host.add_child(layer);layer.add_child(fx);fx._follow()

func _follow() -> void:
	var xf: Transform2D = host.get_global_transform_with_canvas()
	position = xf * spot;scale = xf.get_scale()

func _process(dt: float) -> void:
	age += dt;queue_redraw()
	if age >= life or not is_instance_valid(host) or not host.is_visible_in_tree():get_parent().queue_free();return
	_follow()

func _draw() -> void:
	var k: float = clampf(age / life, 0, 1)
	if kind == "place":
		var e: float = Motion.out_quint(k)
		draw_circle(Vector2.ZERO, 18 * (1 - k), Color(Color.WHITE, .55 * (1 - k)))
		draw_arc(Vector2.ZERO, 10 + 30 * e, 0, TAU, 36, Color(color, .9 * (1 - k)), 3 * (1 - k) + .5, true)
		for s in sparks:
			var p: Vector2 = s.dir * s.speed * e;var r: float = s.size * (1 - k * .6)
			draw_circle(p, r, Color(color.lightened(.45), 1 - k))
		return
	# level
	var rect := Rect2(Vector2.ZERO, size)
	var pulse: float = Motion.out_quint(Motion.phase(k, 0, .6))
	var fade: float = 1 - Motion.phase(k, .55, .45)
	for i in 3:
		var grow: float = 2 + pulse * (6 + i * 5)
		var rim: StyleBoxFlat = ArenaUI.box(Color(0, 0, 0, 0), Color(ArenaUI.GOLD, (.8 - i * .25) * fade * (1 - pulse * .5)))
		rim.draw_center = false;rim.set_border_width_all(2);rim.set_corner_radius_all(int(ArenaUI.RADIUS_CARD + grow))
		draw_style_box(rim, rect.grow(grow))
	# Light sweeping up the card.
	var y: float = lerpf(size.y, -size.y * .3, Motion.out_quint(Motion.phase(k, 0, .7)))
	draw_rect(Rect2(0, maxf(0, y), size.x, minf(size.y * .3, size.y - maxf(0, y))), Color(Color("fff1c2"), .22 * fade))
	for s in sparks:
		var t: float = maxf(0, age - float(s.delay));if t <= 0:continue
		var p := Vector2(size.x * (.1 + .8 * float(s.x)), size.y - t * float(s.speed))
		draw_circle(p, float(s.size), Color(Color("ffe6a0"), fade * clampf(1 - t * .9, 0, 1)))
	for i in 3:
		var t: float = Motion.phase(k, .1 + i * .12, .5)
		if t <= 0 or t >= 1:continue
		var c := Vector2(size.x * .5, size.y * (.75 - .5 * t));var w: float = size.x * .16
		draw_polyline(PackedVector2Array([c + Vector2(-w, w * .55), c, c + Vector2(w, w * .55)]), Color(ArenaUI.GOLD, sin(t * PI) * fade), 3, true)
