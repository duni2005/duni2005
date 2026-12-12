class_name SparkleBurst
extends Control
## A short gold sparkle where a buy or an enhance landed: a few four-point stars fly out and fade.

const LIFE: float = .55
var age: float = 0
var stars: Array = []

static func at(tree: SceneTree, point: Vector2) -> void:
	if tree == null or not UiMotion.enabled:return
	var layer := CanvasLayer.new();layer.layer = 1090;tree.root.add_child(layer)
	var fx := SparkleBurst.new();fx.mouse_filter = Control.MOUSE_FILTER_IGNORE;fx.position = point;layer.add_child(fx)
	fx.tree_exited.connect(layer.queue_free)
	for i in 10:
		var a: float = i * TAU / 10 + randf_range(-.25, .25)
		fx.stars.append({"dir":Vector2.from_angle(a), "speed":randf_range(50, 95), "size":randf_range(3.5, 6.5)})

func _process(dt: float) -> void:
	age += dt;queue_redraw()
	if age >= LIFE:queue_free()

func _draw() -> void:
	var k: float = age / LIFE;var fade: float = 1.0 - k * k
	draw_circle(Vector2.ZERO, 22 * (1 - k), Color(ArenaUI.GOLD, .25 * fade))
	for s in stars:
		var p: Vector2 = s.dir * s.speed * Motion.out_quint(k);var r: float = s.size * (1 - k * .5)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * .3, 0), p + Vector2(0, r), p + Vector2(-r * .3, 0)]), Color(Color("fff1c2"), fade))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-r, 0), p + Vector2(0, r * .3), p + Vector2(r, 0), p + Vector2(0, -r * .3)]), Color(Color("fff1c2"), fade))
