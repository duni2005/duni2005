class_name MultiDuel
extends Control
## 멀티 대전 round result over the whole page: 승리! / 패배! and the two players' icons face to face;
## the winner dashes in and strikes, the loser is knocked back and its player HP bar drains. The
## match's end (`final`): 대전 승리! / 패배!, a heavier strike, and the loser's icon blows apart.
## A draw: both clash in the middle. A tap skips ahead.
signal finished
var game: MultiMatch
var me: int = 0
## The opponent (this round's; the copied player in a 분신 fight).
var other: int = 1
## The winner (a player index), -1: a draw.
var winner: int = -1
var final: bool = false
var t: float = 0
var sparks: Array = []
var shards: Array = []

const ENTER: float = .35

static func play(host: Control, match_game: MultiMatch, seat: int, won: int, is_final: bool) -> MultiDuel:
	var duel := MultiDuel.new();duel.game = match_game;duel.me = seat;duel.winner = won;duel.final = is_final
	var foe: int = match_game.opponent(seat);duel.other = foe if foe >= 0 else (1 - seat if match_game.count == 2 else seat)
	duel.z_index = 100;host.add_child(duel);duel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return duel

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var rng := RandomNumberGenerator.new();rng.randomize()
	for i in range(12):sparks.append({"a": rng.randf() * TAU, "s": rng.randf_range(.6, 1.2)})
	for i in range(22):shards.append({"a": rng.randf() * TAU, "s": rng.randf_range(.5, 1.3), "r": rng.randf_range(3, 8), "spin": rng.randf_range(-8, 8)})

# --- timeline -----------------------------------------------------------------------------
func _windup() -> Vector2:return Vector2(.55, 1.0) if final else Vector2(.55, .8)
func _hit() -> float:return 1.1 if final else .95
func _blast() -> float:return 1.85
func _hold() -> float:return 3.6 if final else 2.6
func _end() -> float:return _hold() + .3

func _process(dt: float) -> void:
	t += dt;queue_redraw()
	if t >= _end():finished.emit();queue_free()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed or event is InputEventScreenTouch and event.pressed:
		t = maxf(t, _hold() - .6 if t < _hold() - .6 else _hold());accept_event()

static func _out(x: float) -> float:x = clampf(x, 0, 1);return 1 - pow(1 - x, 3)
static func _span(x: float, a: float, b: float) -> float:return clampf((x - a) / (b - a), 0, 1)

# --- drawing --------------------------------------------------------------------------------
func _draw() -> void:
	var view: Vector2 = size;var d: float = minf(120, view.x * .3)
	var fade: float = 1 - _span(t, _hold(), _end())
	draw_rect(Rect2(Vector2.ZERO, view), Color(.02, .03, .07, .92 * _out(t / ENTER) * fade))
	# The page shakes on the strike.
	var since: float = t - _hit();var shake := Vector2.ZERO
	if since > 0:
		var power: float = (20.0 if final else 9.0) * maxf(0, 1 - since / (.5 if final else .35))
		shake = Vector2(sin(t * 91), cos(t * 77)) * power
	draw_set_transform(shake)
	var mid := Vector2(view.x * .5, view.y * .5)
	var spread: float = minf(view.x * .23, d * 1.6)
	var home := [mid + Vector2(spread, 0), mid - Vector2(spread, 0)]  # [me, opponent]
	var pos: Array = []
	for side in range(2):
		var enter: float = _out(t / ENTER);var from: Vector2 = home[side] + Vector2((1 if side == 0 else -1) * view.x * .5, 0)
		pos.append(from.lerp(home[side], enter))
	var hp_drain: float = _out(_span(t, _hit() + .05, _hit() + .65))
	var tilt: Array = [0.0, 0.0]
	if winner == -1:
		# Both run in and clash in the middle.
		for side in range(2):pos[side] = _strike(side, pos[side], mid + Vector2((d * .45) * (1 if side == 0 else -1), 0), d, tilt, side)
	else:
		var attacker: int = 0 if winner == me else 1
		pos[attacker] = _strike(attacker, pos[attacker], pos[1 - attacker] + (pos[attacker] - pos[1 - attacker]).normalized() * d * .8, d, tilt, 1 - attacker)
	var blown: bool = final and winner != -1 and t >= _blast()
	var loser_side: int = -1 if winner == -1 else (1 if winner == me else 0)
	for side in range(2):
		var player: int = me if side == 0 else other
		var p: Vector2 = pos[side]
		if not (blown and side == loser_side):
			var grow: float = 1.0;var white: float = 0.0
			if final and side == loser_side and t > _hit():
				# Trembling, swelling and whitening until it bursts.
				var k: float = _span(t, _hit() + .2, _blast())
				p += Vector2(sin(t * 140), cos(t * 120)) * 4 * k;grow = 1 + .25 * k * k;white = k * k
			draw_set_transform(p + shake, tilt[side], Vector2.ONE * grow)
			ChatBadge.paint(self, Rect2(-Vector2.ONE * d * .5, Vector2.ONE * d), game.profiles[player], side == 0, Color(1, 1, 1, fade))
			if game.is_bot(player):ChatBadge.bot_tag(self, Rect2(-Vector2.ONE * d * .5, Vector2.ONE * d), fade)
			if white > 0:draw_circle(Vector2.ZERO, d * .48, Color(1, 1, 1, white * .85 * fade))
			draw_set_transform(shake)
		_bar(home[side], d, player, side == 0, hp_drain, fade)
	_effects(pos, d, loser_side, fade)
	# The heading pops in over the icons.
	var heading: String = ("대전 " if final else "") + ("무승부" if winner == -1 else "승리!" if winner == me else "패배!")
	var colour: Color = ArenaUI.TEXT if winner == -1 else ArenaUI.GOLD if winner == me else ArenaUI.DANGER
	var pop: float = _out(_span(t, .1, .45));var font_size: int = 46 if final else 40
	draw_set_transform(Vector2(mid.x, view.y * .5 - d * 1.05) + shake, 0, Vector2.ONE * lerpf(1.5, 1, pop))
	draw_string(ArenaUI.heading_font(), Vector2(-view.x * .5, font_size * .35), heading, HORIZONTAL_ALIGNMENT_CENTER, view.x, font_size, Color(colour, pop * fade))
	draw_set_transform(Vector2.ZERO)

## The side's run: back for the swing, a dash to `target`, then home again. Returns its position;
## the struck side (`struck`) is knocked back and tilted at the hit.
func _strike(side: int, at: Vector2, target: Vector2, d: float, tilt: Array, struck: int) -> Vector2:
	var away: Vector2 = (at - target).normalized()
	var wind: Vector2 = _windup()
	var back: Vector2 = at + away * d * (.4 if final else .25) * _out(_span(t, wind.x, wind.y))
	var dash: float = _span(t, wind.y, _hit())
	var p: Vector2 = back.lerp(target, dash * dash)
	if t > _hit():p = target.lerp(at, _out(_span(t, _hit() + .1, _hit() + .45)))
	if winner != -1 and t > _hit():
		var k: float = maxf(0, 1 - (t - _hit()) / .45)
		tilt[struck] = (-.5 if struck == 1 else .5) * k
	elif winner == -1 and t > _hit():
		tilt[side] = (.3 if side == 0 else -.3) * maxf(0, 1 - (t - _hit()) / .4)
	return p

## Player HP under the icon, red (플레이어 HP); the part lost drains away.
func _bar(at: Vector2, d: float, player: int, mine: bool, drain: float, fade: float) -> void:
	var state: RunState = game.players[player].guild.state
	var top: float = maxf(1, state.player_max_hp);var after: float = state.player_hp;var before: float = after + game.hp_lost[player]
	var now: float = lerpf(before, after, drain)
	var w: float = d * 1.3;var rect := Rect2(at + Vector2(-w * .5, d * .5 + 30), Vector2(w, 12))
	var tone: Color = ArenaUI.PLAYER_HP
	draw_string(get_theme_default_font(), rect.position - Vector2(0, 8), game.name_of(player), HORIZONTAL_ALIGNMENT_CENTER, w, 14, Color(ArenaUI.TEXT, fade))
	draw_rect(rect, Color(0, 0, 0, .6 * fade))
	draw_rect(Rect2(rect.position, Vector2(w * clampf(before / top, 0, 1), 12)), Color(1, 1, 1, .5 * fade * (1 - drain)))
	draw_rect(Rect2(rect.position, Vector2(w * clampf(now / top, 0, 1), 12)), Color(tone, fade))
	draw_rect(rect, Color(tone.darkened(.3), fade), false, 2)
	draw_string(get_theme_default_font(), rect.position + Vector2(0, 30), "%d / %d" % [ceili(now), int(top)], HORIZONTAL_ALIGNMENT_CENTER, w, 12, Color(ArenaUI.MUTED, fade))
	var lost: int = game.hp_lost[player]
	if lost > 0 and t > _hit():
		var k: float = _span(t, _hit(), _hit() + 1.0)
		# Beside the icon's outer top, rising a little.
		var out: float = d * .55 * (1.0 if mine else -1.0)
		draw_string(ArenaUI.heading_font(), at + Vector2(out - w * .5, -d * .3 - 24 * _out(k)), "-%d" % lost, HORIZONTAL_ALIGNMENT_CENTER, w, 30 if final else 26, Color(ArenaUI.DANGER, (1 - k * k) * fade))

## The strike's flash and sparks; at the match's end the loser's burst.
func _effects(pos: Array, d: float, loser_side: int, fade: float) -> void:
	var since: float = t - _hit()
	if since < 0:return
	var point: Vector2 = (pos[0] + pos[1]) * .5 if loser_side == -1 else pos[loser_side].lerp(pos[1 - loser_side], .4)
	var flash: float = maxf(0, 1 - since / .25) * (.8 if final else .45)
	if flash > 0:draw_rect(Rect2(-size, size * 3), Color(1, 1, 1, flash * fade))
	var k: float = since / .4
	if k < 1:
		for s in sparks:
			var dir := Vector2.from_angle(s.a);var reach: float = d * (.3 + .9 * _out(k)) * s.s * (1.5 if final else 1.0)
			draw_line(point + dir * reach * .5, point + dir * reach, Color(ArenaUI.GOLD, 1 - k), 3)
		draw_arc(point, d * .6 * _out(k) * (1.4 if final else 1.0), 0, TAU, 40, Color(1, 1, 1, (1 - k) * .8), 3, true)
	if not final or loser_side == -1:return
	var boom: float = t - _blast()
	if boom < 0:return
	var at: Vector2 = pos[loser_side]
	var b: float = boom / .9
	if boom < .2:draw_rect(Rect2(-size, size * 3), Color(1, .95, .8, (1 - boom / .2) * .9))
	if b < 1:
		draw_circle(at, d * .6 * _out(b * 2), Color(1, .85, .5, maxf(0, 1 - b * 2) * fade))
		draw_arc(at, d * (.4 + 1.4 * _out(b)), 0, TAU, 48, Color(ArenaUI.DANGER, (1 - b) * fade), 6 * (1 - b) + 1, true)
		for s in shards:
			var dir := Vector2.from_angle(s.a);var fly: Vector2 = dir * d * 1.6 * s.s * _out(b) + Vector2(0, 160 * b * b)
			draw_set_transform(at + fly, s.spin * b)
			draw_rect(Rect2(-Vector2.ONE * s.r, Vector2.ONE * s.r * 2), Color(ArenaUI.DANGER.lightened(.3), (1 - b) * fade))
			draw_set_transform(Vector2.ZERO)
