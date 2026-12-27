class_name BellatrixAbility
extends CharacterAbility
## 벨라트릭스 (전설, 메아리 · 활력 · 기류; 방황: drifts freely over the map).
## Basic 파동 (slow, every WAVE_EVERY s ÷ attack speed): one homing shot at a random ally and one at a
## random enemy. An ally hit gains 1 울림; an enemy hit takes damage and gains 1 격류.
## Ultimate 성운의 순환: ULT_SHOTS homing shots at random allies and ULT_SHOTS at random enemies.
## Passive 별무리 공명:
##  울림 STACKS -> the ally spends them for 울려퍼지는 메아리 (BUFF_TIME s): every PULSE s, allies within
##   RADIUS heal ECHO_HEAL + magic × ECHO_HEAL_MAGIC and gain ECHO_GAUGE 궁극기 게이지.
##  격류 STACKS -> the enemy spends them for 요동치는 격류 (BUFF_TIME s): every PULSE s, every one of
##   Bellatrix's enemies within RADIUS of it takes 소용돌이 damage and gets 받는 치유 -SURGE_HEAL_CUT.
## State on units: ringStacks / torrentStacks, echoUntil / surgeUntil (+ echoBy / surgeBy = battle_id + 1),
## surgeCutUntil, echoPulse / surgePulse (time to the next pulse).
const WAVE_EVERY: float = 2.2
const WAVE_SPEED: float = 430.0
const ULT_SHOTS: int = 4
const STACKS: int = 5
const BUFF_TIME: float = 5.0
const PULSE: float = .5
const RADIUS: float = 150.0
const ECHO_HEAL: float = 3.0
const ECHO_HEAL_MAGIC: float = .08
const ECHO_GAUGE: float = 2.5
const SURGE_HEAL_CUT: float = .4
const MARGIN: float = 60.0

static func echo_heal(u) -> float:return ECHO_HEAL + UnitStatTable.damage_stat(u, &"magic") * ECHO_HEAL_MAGIC
static func echoing(v) -> bool:return is_instance_valid(v.battle) and v.state_value("echoUntil") > v.battle.clock.elapsed
static func surging(v) -> bool:return is_instance_valid(v.battle) and v.state_value("surgeUntil") > v.battle.clock.elapsed
static func heal_cut(v) -> bool:return is_instance_valid(v.battle) and v.state_value("surgeCutUntil") > v.battle.clock.elapsed
func can_attack(_u, _t) -> bool:return false
## 방황: it drifts from one random spot to the next, never at the enemy.
func modify_movement(u, _t, dt: float) -> bool:
	var s: Dictionary = u.character_specific_state
	s["wanderClock"] = float(s.get("wanderClock", 0)) - dt
	var to: Vector2 = CharacterPersistence.vector(s.get("wanderTo", {}), u.position)
	if float(s.wanderClock) <= 0 or to.distance_to(u.position) < 40:
		s.wanderClock = u.battle.rng.randf_range(1.5, 3.0)
		to = Vector2(u.battle.rng.randf_range(MARGIN, ArenaMap.side - MARGIN), u.battle.rng.randf_range(MARGIN, ArenaMap.side - MARGIN));s["wanderTo"] = CharacterPersistence.point(to)
	u.brain.steer(u, (to - u.position).normalized(), dt);return true
func tick(u, dt: float) -> void:
	if not u.alive or not u.battle.started or u.unavailable() or u.stun_remaining > 0:return
	var clock: float = u.state_value("waveClock") + dt * EquipmentCombatEffects.attack_speed(u)
	if clock >= WAVE_EVERY:
		clock -= WAVE_EVERY;volley(u, 1, &"basic")
	u.set_state("waveClock", clock)
## `count` different random units of `pool` (the same ones again only when there are fewer).
func _picks(u, pool: Array, count: int) -> Array:
	var out: Array = []
	if pool.is_empty():return out
	var bag: Array = []
	while out.size() < count:
		if bag.is_empty():
			bag = pool.duplicate()
			for i in range(bag.size() - 1, 0, -1):
				var j: int = u.battle.rng.randi_range(0, i);var x = bag[i];bag[i] = bag[j];bag[j] = x
		out.append(bag.pop_back())
	return out
## `count` shots at random allies and `count` at random enemies.
func volley(u, count: int, key: StringName) -> void:
	var allies: Array = _picks(u, u.friends().filter(func(v):return v.alive and v != u), count)
	var foes: Array = _picks(u, u.enemies(false).filter(func(e):return e.alive and not e.unavailable()), count)
	for i in range(count):
		for side in [0, 1]:
			var list: Array = allies if side == 0 else foes
			if i >= list.size():continue
			var t = list[i]
			var kind: String = "waveAlly" if side == 0 else "waveFoe"
			shoot(u, (t.position - u.position).angle(), UnitStatTable.raw(u, key) if side == 1 else 0.0, {"dmg": key, "kind": kind, "speed": WAVE_SPEED, "radius": 14, "offset": 20, "life": 4.0, "impulse": 40, "lock": t.actor_id(), "target": t.actor_id(), "ultimate": key != &"basic"})
	u.battle.emit_combat_event(&"wave_cast", u.position, {"actor_id": u.battle_id, "ultimate": key != &"basic"})
## A shot at an ally passes the enemies it crosses; one at an enemy only hits its own target.
func projectile_hit(_u, p, t) -> bool:
	return p.kind == "waveAlly" or (p.kind == "waveFoe" and t.actor_id() != str(p.metadata.get("target", "")))
func dealt_damage(u, t, _actual: float, options: Dictionary) -> void:
	if not options.get("dmg", &"") in [&"basic", &"nebula"] or not t.alive:return
	_stack(u, t, "torrentStacks")
func _stack(u, v, key: String) -> void:
	var n: int = int(v.state_value(key)) + 1
	var buff: String = "echo" if key == "ringStacks" else "surge"
	if n >= STACKS:
		n = 0
		v.set_state(buff + "Until", u.battle.clock.elapsed + BUFF_TIME);v.set_state(buff + "By", u.battle_id + 1);v.set_state(buff + "Pulse", 0)
		u.battle.emit_combat_event(&"echo_start" if buff == "echo" else &"surge_start", v.position, {"actor_id": v.battle_id})
	v.set_state(key, n)
func release_ultimate(u, _a: Dictionary, _dt: float) -> bool:
	volley(u, ULT_SHOTS, &"nebula");return true
func can_ultimate(u, _t) -> bool:return u.enemies(false).any(func(e):return e.alive)
func ultimate_target(u):return u.nearest_enemy()
func ultimate_danger(_u, _observer, _a: Dictionary) -> bool:return false
## Shots reaching their ally; 별무리 공명 pulses (they keep going if Bellatrix falls).
func projectile_tick(u, dt: float) -> void:
	for p in u.battle.projectiles:
		if p.source != u or not p.live or p.kind != "waveAlly":continue
		var ally = u.battle.find_actor(str(p.metadata.get("target", "")))
		if ally == null or not ally.alive:p.live = false;p.attack_instance.life = 0;continue
		if p.position.distance_to(ally.position) < 26 * ally.combat_scale():
			p.live = false;p.attack_instance.life = 0
			_stack(u, ally, "ringStacks");u.battle.emit_combat_event(&"wave_ally", ally.position, {"actor_id": ally.battle_id})
	var now: float = u.battle.clock.elapsed
	for v in u.battle.units:
		if not v.alive:continue
		for buff in ["echo", "surge"]:
			if int(v.state_value(buff + "By")) - 1 != u.battle_id or v.state_value(buff + "Until") <= now:continue
			var left: float = v.state_value(buff + "Pulse") - dt
			if left <= 0:
				left += PULSE;_pulse(u, v, buff == "echo")
			v.set_state(buff + "Pulse", left)
func _pulse(u, v, echo: bool) -> void:
	var r: float = RADIUS * v.combat_scale()
	u.battle.emit_combat_event(&"echo_pulse" if echo else &"surge_pulse", v.position, {"actor_id": v.battle_id, "radius": r})
	for w in u.battle.units:
		if not w.alive or w.position.distance_to(v.position) > r + 20 * w.combat_scale():continue
		if echo and w.team == u.team:
			restore_hp(w, echo_heal(u), u);w.ultimate.gain(w, ECHO_GAUGE)
		elif not echo and w.team != u.team and not w.unavailable():
			w.set_state("surgeCutUntil", maxf(w.state_value("surgeCutUntil"), u.battle.clock.elapsed + PULSE + .1))
			u.battle.damage_resolver.resolve(u, w, UnitStatTable.raw(u, &"surge"), {"dmg": &"surge", "critical": false, "impulse": 0, "attack_origin": v.position, "attack_token": "surge%d:%d:%d" % [u.battle_id, w.battle_id, int(u.battle.clock.elapsed * 10)]})
func debug_state(u) -> String:return "wave:%.1f" % u.state_value("waveClock")
