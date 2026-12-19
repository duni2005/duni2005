extends CharacterAbility
## 크람푸스 (영웅, 기회주의 · 대치형). 약점: 화염 (Weakness).
## 기회주의: keeps behind its allies and runs to the quietest corner, away from the enemies; once
## it sees an enemy at or under PREY_HP it goes after that one.
## Basic 죄인의 사슬: lashes the front with its chain (physical · ice · dark). 나쁜아이: the first time it
## sees each enemy at or under PREY_HP (any distance) it throws a Christmas chain: the chain flies out
## (CHAIN_SPEED), coils round the enemy (COIL_TIME), drags it slowly to 크람푸스 (DRAG_SPEED) and
## stuns it for CHAIN_STUN.
## Ultimate 붉은 포대: chains up to SACK_COUNT of the farthest enemies into its sack; they cannot act
## for SACK_TIME (or until 크람푸스 takes damage) and take sack damage every second (magic · ice · dark · dot).
const PREY_HP: float = .2
const CHAIN_SPEED: float = 650
const COIL_TIME: float = .35
const DRAG_SPEED: float = 230
const CHAIN_STUN: float = 3.5
const CHAIN_GAP: float = 1.2
## Wandering round its corner: a new nearby spot every WANDER_EVERY seconds, within WANDER_REACH.
const WANDER_EVERY: float = 1.4
const WANDER_REACH: float = 80
const SACK_COUNT: int = 2
const SACK_TIME: float = 8
const FLEE_EVERY: float = .6
## 붉은 포대 needs more gauge: it charges at CHARGE of the usual rate.
const CHARGE: float = .6
func charge_rate(_u) -> float:return CHARGE

func _prey(u, e) -> bool:
	return e.alive and not e.unavailable() and e.current_hp <= e.max_hp * PREY_HP
func target_priority(u, enemy, _seen: Array) -> float:return -1.0 if _prey(u, enemy) else 0.0
func release_basic(u) -> void:
	melee(u, UnitStatTable.raw(u, &"basic"), {"dmg":&"basic", "cone":1.1, "impulse":260})

## 기회주의: no prey in sight → run to the safest spot (far from enemies, behind the allies).
func modify_movement(u, _target, dt: float) -> bool:
	if u.enemies().any(func(e):return _prey(u, e)):return false
	var clock: float = u.state_value("fleeClock") - dt;u.set_state("fleeClock", clock)
	if clock <= 0 or not u.character_specific_state.has("fleeX"):
		var spot: Vector2 = _safe_spot(u);u.set_state("fleeX", spot.x);u.set_state("fleeY", spot.y);u.set_state("fleeClock", FLEE_EVERY)
	var spot := Vector2(u.state_value("fleeX"), u.state_value("fleeY"))
	# Near its corner it does not freeze: it shuffles about it.
	var wander: float = u.state_value("wanderClock") - dt;u.set_state("wanderClock", wander)
	if wander <= 0:
		var off: Vector2 = Vector2.from_angle(u.battle.rng.randf() * TAU) * u.battle.rng.randf_range(WANDER_REACH * .35, WANDER_REACH)
		u.set_state("wanderX", off.x);u.set_state("wanderY", off.y);u.set_state("wanderClock", WANDER_EVERY * u.battle.rng.randf_range(.7, 1.3))
	var far: bool = u.position.distance_to(spot) > WANDER_REACH * 1.5
	var goal: Vector2 = MovementController.clamp_position(spot + (Vector2.ZERO if far else Vector2(u.state_value("wanderX"), u.state_value("wanderY"))))
	dash_to(u, goal, u.move_speed * movement_rate(u) * (.9 if far else .45), dt, 6)
	if u.position.distance_to(goal) > 1:u.facing = lerp_angle(u.facing, (goal - u.position).angle(), minf(1, dt * 6))
	return true
static func _safe_spot(u) -> Vector2:
	var enemies: Array = u.enemies().filter(func(e):return e.alive)
	var friends: Array = u.friends().filter(func(f):return f.alive)
	var mid := Vector2.ZERO
	for f in friends:mid += f.position
	if not friends.is_empty():mid /= friends.size()
	var hi: Vector2 = ArenaMap.hi(60);var best: Vector2 = u.position;var best_score: float = -INF
	for x in [60.0, hi.x * .5, hi.x]:
		for y in [60.0, hi.y * .5, hi.y]:
			var p := Vector2(x, y);var near: float = 1e9
			for e in enemies:near = minf(near, p.distance_to(e.position))
			var score: float = near - (p.distance_to(mid) * .25 if not friends.is_empty() else 0.0) - p.distance_to(u.position) * .1
			if score > best_score:best_score = score;best = p
	return best

## 나쁜아이 (once per enemy) and the pulls of both chains.
func passive_tick(u, dt: float) -> void:
	_advance_pulls(u, dt)
	_advance_sack(u, dt)
	if u.unavailable() or u.stun_remaining > 0 or locked(u):return
	var gap: float = u.state_value("chainGap") - dt;u.set_state("chainGap", gap)
	if gap > 0:return
	var done: Array = u.character_specific_state.get("chained", [])
	var prey: Array = u.enemies().filter(func(e):return _prey(u, e) and not e.battle_id in done)
	if prey.is_empty():return
	var e = nearest(u, prey);done.append(e.battle_id);u.character_specific_state["chained"] = done;u.set_state("chainGap", CHAIN_GAP)
	_pull(u, e, "chain")

## A chain flies to `e`, coils round it and drags it to 크람푸스; then it is stunned ("chain") or
## goes into the sack ("sack"). The enemy is held from the moment the chain catches it.
## Pull: {id, kind, phase: fly / coil / drag, t (phase time), head (0..1 of the way out)}.
func _pull(u, e, kind: String) -> void:
	var pulls: Array = u.character_specific_state.get("krampusPulls", [])
	pulls.append({"id":e.battle_id, "kind":kind, "phase":"fly", "t":0.0, "head":0.0})
	u.character_specific_state["krampusPulls"] = pulls
	u.facing = (e.position - u.position).angle()
	u.battle.emit_combat_event(&"krampus_chain", u.position, {"actor_id":u.battle_id, "target_id":e.battle_id, "sack":kind == "sack"})
func _advance_pulls(u, dt: float) -> void:
	var left: Array = []
	for p in u.character_specific_state.get("krampusPulls", []):
		var e = _unit(u, int(p.id))
		if e == null or not e.alive or not u.alive:continue
		p.t = float(p.t) + dt
		match String(p.phase):
			"fly":
				var dist: float = maxf(1, u.position.distance_to(e.position))
				p.head = minf(1, float(p.head) + CHAIN_SPEED * dt / dist)
				if float(p.head) >= 1:p.phase = "coil";p.t = 0.0;StatusController.stun(e, 5.0);u.battle.emit_combat_event(&"krampus_coil", e.position, {"actor_id":e.battle_id})
			"coil":
				e.knockback_velocity = Vector2.ZERO
				if float(p.t) >= COIL_TIME:p.phase = "drag";p.t = 0.0
			"drag":
				var spot: Vector2 = u.position + Vector2.from_angle((e.position - u.position).angle()) * (40 * u.combat_scale())
				e.position = MovementController.clamp_position(e.position.move_toward(spot, DRAG_SPEED * (1.6 if p.kind == "sack" else 1.0) * dt));e.knockback_velocity = Vector2.ZERO
				e.stun_remaining = maxf(e.stun_remaining, .2)
				if e.position.distance_to(spot) <= 2:
					if p.kind == "sack":_bag(u, e)
					else:
						e.stun_remaining = 0;StatusController.stun(e, CHAIN_STUN)
						u.battle.emit_combat_event(&"krampus_naughty", e.position, {"actor_id":e.battle_id, "time":CHAIN_STUN})
					continue
		left.append(p)
	u.character_specific_state["krampusPulls"] = left

## 붉은 포대: the farthest enemies into the sack.
func can_ultimate(u, _t) -> bool:return not u.enemies().filter(func(e):return e.alive and not e.unavailable()).is_empty()
func ultimate_target(u):
	var far: Array = _farthest(u);return far[0] if not far.is_empty() else null
func _farthest(u) -> Array:
	var list: Array = u.enemies().filter(func(e):return e.alive and not e.unavailable() and e.state_value("krampusSack") <= 0)
	list.sort_custom(func(a, b):return u.position.distance_squared_to(a.position) > u.position.distance_squared_to(b.position))
	return list.slice(0, SACK_COUNT)
func release_ultimate(u, _a: Dictionary, _dt: float) -> bool:
	for e in _farthest(u):_pull(u, e, "sack")
	return true
func _bag(u, e) -> void:
	e.set_state("krampusSack", SACK_TIME);e.set_state("sackTick", 1.0);e.character_specific_state["sackBy"] = u.battle_id
	StatusController.stun(e, SACK_TIME)
	var bagged: Array = u.character_specific_state.get("sacked", []);bagged.append(e.battle_id);u.character_specific_state["sacked"] = bagged
	u.battle.emit_combat_event(&"krampus_sack", e.position, {"actor_id":e.battle_id, "by":u.battle_id, "time":SACK_TIME})
func _advance_sack(u, dt: float) -> void:
	var left: Array = []
	for id in u.character_specific_state.get("sacked", []):
		var e = _unit(u, int(id))
		if e == null or not e.alive or e.state_value("krampusSack") <= 0:continue
		e.set_state("krampusSack", maxf(0, e.state_value("krampusSack") - dt))
		e.set_state("sackTick", e.state_value("sackTick") - dt)
		if e.state_value("sackTick") <= 0:
			e.set_state("sackTick", 1.0)
			u.battle.damage_resolver.resolve(u, e, UnitStatTable.raw(u, &"sack"), {"dmg":&"sack", "critical":false, "impulse":0, "attack_origin":e.position, "status":&"krampus_sack"})
		if e.alive and e.state_value("krampusSack") > 0:left.append(id)
		elif e.alive:_release(u, e)
	u.character_specific_state["sacked"] = left
func _release(u, e) -> void:
	e.set_state("krampusSack", 0.0);e.character_specific_state.erase("sackBy");e.stun_remaining = 0
	u.battle.emit_combat_event(&"krampus_release", e.position, {"actor_id":e.battle_id})
## Hit while it carries the sack: everyone inside gets out.
func after_damage(u, _source, actual: float, _options: Dictionary) -> void:
	if actual <= 0:return
	for id in u.character_specific_state.get("sacked", []):
		var e = _unit(u, int(id))
		if e != null and e.alive:_release(u, e)
	u.character_specific_state["sacked"] = []
func on_death(u) -> void:
	after_damage(u, null, 1.0, {})
	# Chains still out let go.
	for p in u.character_specific_state.get("krampusPulls", []):
		var e = _unit(u, int(p.id))
		if e != null and e.alive and String(p.phase) != "fly":e.stun_remaining = 0
	u.character_specific_state["krampusPulls"] = []
static func _unit(u, id: int):
	for v in u.battle.units:
		if v.battle_id == id:return v
	return null
func debug_state(u) -> String:return "chained:%s sacked:%s" % [str(u.character_specific_state.get("chained", [])), str(u.character_specific_state.get("sacked", []))]
