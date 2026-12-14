class_name RewardBurst
extends Control
## A reward taken in a room (휴식소, 보물상자, events) shows before the room closes:
## "gold" — a golden flash where it was taken and gold sparks bursting up and raining down
##          (the coins themselves fly to the wallet with the director);
## "gem"  — the same in token blue;
## "heal" — green crosses rise up the whole screen from a soft green glow at the bottom;
## "item" — a white ring opens and violet and gold stars fly out.
const LIFE: float = 1.25
const COLORS: Dictionary = {"gold": Color("ffd36a"), "gem": Color("8fd0ff"), "item": Color("c9a2ff")}
var kinds: Array = []
var origin: Vector2
var age: float = 0
var parts: Array = []

## What an outcome shows, by its rewards.
static func kinds_of(outcome: Dictionary) -> Array:
	var out: Array = []
	if outcome.has("gold") or outcome.has("payout"):out.append("gold")
	if outcome.has("tokens"):out.append("gem")
	if outcome.has("hp_gained") or outcome.has("player_hp_gained") or outcome.has("revived") or outcome.get("choice", &"") == &"guild":out.append("heal")
	if outcome.has("item_id") or outcome.has("items") or outcome.has("card_id"):out.append("item")
	return out

## Plays `effects` (from kinds_of) over the screen; returns how long to wait before leaving (0 when
## nothing plays).
static func play(tree: SceneTree, effects: Array, point: Vector2) -> float:
	if tree == null or effects.is_empty() or not UiMotion.enabled:return 0.0
	var layer := CanvasLayer.new();layer.layer = 1090;tree.root.add_child(layer)
	var fx := RewardBurst.new();fx.mouse_filter = Control.MOUSE_FILTER_IGNORE;fx.kinds = effects;fx.origin = point
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);layer.add_child(fx)
	fx.tree_exited.connect(layer.queue_free)
	var view: Vector2 = fx.get_viewport_rect().size
	for kind in effects:
		if kind == "heal":
			for i in 22:fx.parts.append({"kind": kind, "x": randf() * view.x, "delay": randf_range(0, .5), "speed": randf_range(320, 520), "size": randf_range(7, 14), "sway": randf_range(-1, 1)})
		else:
			for i in (26 if kind != "item" else 16):
				var a: float = -PI * .5 + randf_range(-1.25, 1.25) if kind != "item" else i * TAU / 16 + randf_range(-.2, .2)
				fx.parts.append({"kind": kind, "dir": Vector2.from_angle(a), "speed": randf_range(160, 330), "size": randf_range(2.5, 5.5), "delay": randf_range(0, .12), "twinkle": randf() * TAU})
	return LIFE

func _process(dt: float) -> void:
	age += dt;queue_redraw()
	if age >= LIFE:queue_free()

func _draw() -> void:
	var k: float = age / LIFE;var fade: float = 1 - Motion.phase(k, .6, .4)
	var view: Vector2 = size
	for kind in kinds:
		if kind == "heal":
			var glow: float = sin(minf(k * 1.6, 1) * PI) * .35
			for i in 4:draw_rect(Rect2(0, view.y - 40 * (i + 1), view.x, 40), Color(Color("5ee08a"), glow * (1 - i * .24)))
			continue
		var c: Color = COLORS[kind]
		var flash: float = 1 - Motion.phase(k, 0, .35)
		draw_circle(origin, 16 + 70 * Motion.out_quint(minf(k * 2.2, 1)), Color(c, .28 * flash))
		draw_arc(origin, 12 + 90 * Motion.out_quint(minf(k * 1.8, 1)), 0, TAU, 48, Color(c.lightened(.4), .8 * flash), 3, true)
	for p in parts:
		var t: float = age - float(p.delay)
		if t <= 0:continue
		if p.kind == "heal":
			var at := Vector2(float(p.x) + sin(t * 4 + float(p.sway) * 3) * 10 * float(p.sway), view.y + 20 - t * float(p.speed))
			var r: float = float(p.size);var a: float = fade * clampf(t * 5, 0, 1)
			var col := Color(Color("6dff9e"), a)
			draw_rect(Rect2(at - Vector2(r * .32, r), Vector2(r * .64, r * 2)), col)
			draw_rect(Rect2(at - Vector2(r, r * .32), Vector2(r * 2, r * .64)), col)
			draw_circle(at, r * 1.4, Color(Color("6dff9e"), a * .18))
			continue
		var c: Color = COLORS[p.kind] if p.kind != "item" or int(p.size * 10) % 2 == 0 else COLORS.gold
		var at: Vector2 = origin + p.dir * float(p.speed) * t + (Vector2(0, 260) * t * t if p.kind != "item" else Vector2.ZERO)
		var r: float = float(p.size) * (.7 + .3 * sin(t * 14 + float(p.twinkle)))
		var a: float = fade * clampf(1.15 - t, 0, 1)
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r * 1.6), at + Vector2(r * .45, 0), at + Vector2(0, r * 1.6), at + Vector2(-r * .45, 0)]), Color(c.lightened(.35), a))
		draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 1.6, 0), at + Vector2(0, r * .45), at + Vector2(r * 1.6, 0), at + Vector2(0, -r * .45)]), Color(c.lightened(.35), a))
		draw_circle(at, r * .9, Color(c, a * .5))
