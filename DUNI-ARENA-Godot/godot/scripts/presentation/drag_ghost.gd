class_name DragGhost
extends Control
## The icon a long-pressed card leaves behind while it is dragged (a unit onto the field, an item
## onto a unit): it lifts off the card with a little overshoot, trails the finger smoothly with a
## tilt from its speed, and on release settles into place (land) or glides back to its card (back).
## top_level: `position` is in the canvas's coordinates.
var unit_type: int = -1
var item_kind: String = ""
var radius: float = 24
## Where it is heading (follow), and the card it came from (back).
var goal := Vector2.ZERO
var home := Vector2.ZERO
## A card it would drop on, outlined while it hovers there (canvas coordinates; empty for none).
var target := Rect2()
var state: String = ""
var t: float = 0
var lift: float = 0
var tilt: float = 0
var start := Vector2.ZERO
const LIFT: float = .2
const LAND: float = .16
const BACK: float = .24

func _ready() -> void:
	top_level = true;z_index = 50;mouse_filter = Control.MOUSE_FILTER_IGNORE;hide()

## Picked up from `from` (the card), heading for `to` (above the finger).
func pick(from: Vector2, to: Vector2) -> void:
	home = from;goal = to;state = "hold";t = 0;tilt = 0;target = Rect2()
	position = from if UiMotion.enabled else to
	lift = 0.0 if UiMotion.enabled else 1.0
	modulate.a = 1;show();set_process(true);queue_redraw()
func follow(to: Vector2) -> void:goal = to
## Let go on a spot it was accepted at: it settles there and fades into the placed unit / card.
func land(at: Vector2) -> void:_end("land", at)
## Let go where it does nothing: it glides back to its card.
func back() -> void:_end("back", home)
func _end(kind: String, at: Vector2) -> void:
	target = Rect2()
	if not UiMotion.enabled or not visible:hide();set_process(false);return
	state = kind;goal = at;start = position;t = 0

func _process(dt: float) -> void:
	t += dt
	var before: Vector2 = position
	if state == "hold":
		lift = minf(1, lift + dt / LIFT)
		position = position.lerp(goal, 1 - exp(-dt * 26))
	else:
		var k: float = clampf(t / (LAND if state == "land" else BACK), 0, 1)
		position = start.lerp(goal, Motion.out_quint(k))
		modulate.a = 1 - Motion.phase(k, .45 if state == "land" else .6, .55 if state == "land" else .4)
		if k >= 1:hide();set_process(false);state = ""
	# Leans into its motion and rights itself when it stops.
	var lean: float = clampf((position.x - before.x) / maxf(dt, .001) * .0006, -.3, .3)
	tilt = lerpf(tilt, lean, 1 - exp(-dt * 14))
	queue_redraw()

func _draw() -> void:
	if target.has_area():
		var rim: StyleBoxFlat = ArenaUI.box(Color(ArenaUI.GOLD, .12), Color(ArenaUI.GOLD, .55 + .35 * sin(Time.get_ticks_msec() * .012)))
		rim.set_border_width_all(2);rim.set_corner_radius_all(10)
		draw_style_box(rim, Rect2(target.position - position, target.size).grow(3))
	var grow: float = lerpf(.55, 1.0, Motion.emphasis(lift))
	if state == "land":grow *= lerpf(1, .7, Motion.out_quint(clampf(t / LAND, 0, 1)))
	elif state == "back":grow *= lerpf(1, .6, Motion.out_quint(clampf(t / BACK, 0, 1)))
	# Lifted: the shadow drops away below it.
	draw_circle(Vector2(2, 4 + 8 * lift) , radius * grow, Color(0, 0, 0, .18 + .12 * lift))
	draw_set_transform(Vector2.ZERO, tilt, Vector2.ONE * grow)
	var r: float = radius
	if unit_type >= 0:
		UnitIcon.draw_team(self, Rect2(-Vector2.ONE * r, Vector2.ONE * r * 2), unit_type, CustomBattleSetup.team_color(0))
	else:
		draw_circle(Vector2.ZERO, r, Color("1d2333", .96));draw_arc(Vector2.ZERO, r, 0, TAU, 32, ArenaUI.GOLD, 2, true)
		ArenaIcon.draw(self, Vector2.ZERO, item_kind, r * 1.2, Color.WHITE)
	draw_set_transform(Vector2.ZERO)
