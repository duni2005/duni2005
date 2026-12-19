extends CharacterAbility
## 스키 마스터 (고급, 대치형).
## Basic 스키! (very slow): picks a line through its target, goes to the map edge at one end of it,
## sets itself (SET_TIME), then skis across at DASH_SPEED to the far edge; a solid structure stops
## it. Every enemy it runs into takes damage (physical · ice), is knocked aside and gets one frost.
## Ultimate 스키 클럽!: the next run is ready at once and CLUB_MEMBERS club members line up on its
## left and right: that run sweeps a far wider path (CLUB_WIDTH), hits harder and gives two frost.
## Passive 활강: both hit harder the faster it moves (SPEED_DAMAGE).
## State "ski": {phase: go / set / run, ax, ay (start), dx, dy (direction), t, hit: [ids], club}.
const DASH_SPEED: float = 900
const SET_TIME: float = .45
const GO_LIMIT: float = 3.0
const EDGE: float = 40
const WIDTH: float = 34
const CLUB_WIDTH: float = 120
const CLUB_MEMBERS: int = 4
const KNOCK: float = 520
## Every run (basic and 스키 클럽!) hits SPEED_DAMAGE harder per point of current move speed.
const SPEED_DAMAGE: float = .0025
static func speed_factor(u) -> float:return 1 + SPEED_DAMAGE * maxf(0, u.move_speed)

func can_attack(_u, _target) -> bool:return false
func modify_movement(u, target, dt: float) -> bool:
	var ski: Dictionary = u.character_specific_state.get("ski", {})
	if ski.is_empty():
		if u.state_value("skiCd") > 0 or target == null or not is_instance_valid(target) or not target.alive:return false
		ski = _plan(u, target);u.character_specific_state["ski"] = ski
	ski.t = float(ski.t) + dt
	var start := Vector2(ski.ax, ski.ay);var dir := Vector2(ski.dx, ski.dy)
	match String(ski.phase):
		"go":
			# To the edge at the start of the line (the walk takes the usual speed).
			u.facing = (start - u.position).angle() if u.position.distance_to(start) > 4 else dir.angle()
			if dash_to(u, start, u.move_speed * movement_rate(u), dt, 4) or float(ski.t) >= GO_LIMIT:
				ski.phase = "set";ski.t = 0.0;ski.ax = u.position.x;ski.ay = u.position.y
				u.battle.emit_combat_event(&"ski_set", u.position, {"actor_id":u.battle_id, "angle":dir.angle(), "club":bool(ski.club)})
		"set":
			u.velocity = Vector2.ZERO;u.facing = dir.angle()
			if float(ski.t) >= SET_TIME:ski.phase = "run";ski.t = 0.0;u.battle.emit_combat_event(&"ski_run", u.position, {"actor_id":u.battle_id, "angle":dir.angle(), "club":bool(ski.club)})
		"run":
			u.facing = dir.angle()
			var before: Vector2 = u.position;var next: Vector2 = before + dir * DASH_SPEED * dt
			var stop: bool = false
			for o in u.battle.field_objects:
				if FieldObjects.solid(o) and next.distance_to(o.position) < FieldObjects.reach(o, u):stop = true;next = before;break
			var clamped: Vector2 = MovementController.clamp_position(next)
			if clamped.distance_to(next) > .5:stop = true
			u.position = clamped;u.velocity = (u.position - before) / maxf(.000001, dt);u.knockback_velocity = Vector2.ZERO
			_sweep(u, before, u.position, ski)
			if stop or float(ski.t) > 3.0:_finish(u, ski)
	return true
## A line through the target: start at the map edge behind it (on the ski master's side), run to the
## far edge. The line is the one from the ski master to the target.
func _plan(u, target) -> Dictionary:
	var dir: Vector2 = (target.position - u.position).normalized() if target.position.distance_to(u.position) > 1 else Vector2.RIGHT
	var start: Vector2 = _edge(target.position, -dir)
	return {"phase":"go", "ax":start.x, "ay":start.y, "dx":dir.x, "dy":dir.y, "t":0.0, "hit":[], "club":u.state_value("skiClub") > 0}
static func _edge(from: Vector2, dir: Vector2) -> Vector2:
	var lo: float = EDGE;var hi: float = ArenaMap.hi(EDGE).x;var best: float = 1e9
	for axis in [0, 1]:
		var d: float = dir[axis]
		if absf(d) < 1e-4:continue
		var t: float = ((hi if d > 0 else lo) - from[axis]) / d
		if t >= 0:best = minf(best, t)
	return MovementController.clamp_position(from + dir * (best if best < 1e8 else 0.0))
## Enemies the run passes through (once each per run).
func _sweep(u, a: Vector2, b: Vector2, ski: Dictionary) -> void:
	var width: float = (CLUB_WIDTH if bool(ski.club) else WIDTH) * u.combat_scale()
	var seg: Vector2 = b - a;var len2: float = maxf(seg.length_squared(), 1e-6)
	for e in u.enemies():
		if not e.alive or e.unavailable() or e.battle_id in ski.hit:continue
		var k: float = clampf((e.position - a).dot(seg) / len2, 0, 1)
		if e.position.distance_to(a + seg * k) > width + 22 * e.combat_scale():continue
		ski.hit.append(e.battle_id)
		var club: bool = bool(ski.club);var key: StringName = &"club" if club else &"basic"
		var out: DamageOutcome = u.battle.damage_resolver.resolve(u, e, UnitStatTable.raw(u, key) * speed_factor(u), {"dmg":key, "impulse":0, "attack_origin":u.position})
		var dir := Vector2(ski.dx, ski.dy);var side: Vector2 = dir.orthogonal() * (1.0 if dir.orthogonal().dot(e.position - u.position) >= 0 else -1.0)
		if e.alive:
			KnockbackController.apply(e, (side * .8 + dir * .45).normalized() * KNOCK, u)
			if not out.avoided:ElementEffects.add_frost(u, e, 2 if club else 1)
		u.battle.emit_combat_event(&"ski_hit", e.position, {"actor_id":e.battle_id, "club":club})
func _finish(u, ski: Dictionary) -> void:
	u.character_specific_state.erase("ski")
	if bool(ski.club):u.set_state("skiClub", 0.0)
	u.set_state("skiCd", u.data.attack_interval / maxf(.1, EquipmentCombatEffects.attack_speed(u)))
	u.battle.emit_combat_event(&"ski_stop", u.position, {"actor_id":u.battle_id})
func passive_tick(u, dt: float) -> void:
	if u.state_value("skiCd") > 0:u.set_state("skiCd", maxf(0, u.state_value("skiCd") - dt))
	# A stun or a hold mid-run ends the run.
	if (u.stun_remaining > 0 or u.unavailable()) and u.character_specific_state.has("ski"):
		var ski: Dictionary = u.character_specific_state.ski
		if String(ski.phase) == "run":_finish(u, ski)
		else:u.character_specific_state.erase("ski")
## 스키 클럽!: the next run now, with the club.
func can_ultimate(u, t) -> bool:return t != null and not u.character_specific_state.has("ski")
func release_ultimate(u, _a: Dictionary, _dt: float) -> bool:
	u.set_state("skiCd", 0.0);u.set_state("skiClub", 1.0)
	u.battle.emit_combat_event(&"ski_club", u.position, {"actor_id":u.battle_id, "members":CLUB_MEMBERS})
	return true
func debug_state(u) -> String:return str(u.character_specific_state.get("ski", {}))
