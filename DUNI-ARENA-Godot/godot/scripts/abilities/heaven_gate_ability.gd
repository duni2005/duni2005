class_name HeavenGateAbility
extends CharacterAbility
## 천국 문지기 (고급, 환상 · 인내; 호위형).
## Basic (slow): a wide shield swing (physical · area · melee); each enemy hit gives it 보호막
## HIT_SHIELD[star] + magic damage × HIT_MAGIC.
## Ultimate 파수꾼: the 3 nearest allies get 보호막 WARD_SHIELD[star] + magic damage × WARD_MAGIC and
## 파수꾼의 보호 for WARD_TIME s: a round barrier (WARD_RADIUS) that destroys enemy projectiles touching it.
## State on the ally: wardUntil (battle time), wardBy (gatekeeper battle_id + 1).
const HIT_SHIELD: Array[float] = [10.0, 30.0, 80.0]
const HIT_MAGIC: float = .1
const WARD_SHIELD: Array[float] = [30.0, 70.0, 250.0]
const WARD_MAGIC: float = .3
const WARD_ALLIES: int = 3
const WARD_TIME: float = 5.0
const WARD_RADIUS: float = 64.0
## 0.116.140: the 보호막 it gives fades: HIT_SHIELD_TIME s from a hit, WARD_SHIELD_TIME s from 파수꾼.
const HIT_SHIELD_TIME: float = 2.0
const WARD_SHIELD_TIME: float = 4.0

static func _star(u) -> int:return clampi(u.combat_stats.stars if u.combat_stats != null else 0, 0, 2)
static func hit_shield(u) -> float:return HIT_SHIELD[_star(u)] + UnitStatTable.damage_stat(u, &"magic") * HIT_MAGIC
static func ward_shield(u) -> float:return WARD_SHIELD[_star(u)] + UnitStatTable.damage_stat(u, &"magic") * WARD_MAGIC
static func warded(v) -> bool:return is_instance_valid(v.battle) and v.state_value("wardUntil") > v.battle.clock.elapsed
static func _shield(v, amount: float, time: float, from = null) -> void:
	v.shield_hp += shield_gain(v, amount, from);v.shield_remaining = maxf(v.shield_remaining, time)
func melee_hit(u, _attack, t, out) -> void:
	if out == null or out.avoided or out.parried or out.ignored:return
	_shield(u, hit_shield(u), HIT_SHIELD_TIME, u)
	u.battle.emit_combat_event(&"gate_guard", u.position, {"actor_id": u.battle_id, "angle": (t.position - u.position).angle()})
func can_ultimate(u, _t) -> bool:return true
func defensive_ultimate() -> bool:return true
func ultimate_target(u):return u
func release_ultimate(u, _a: Dictionary, _dt: float) -> bool:
	var allies: Array = u.battle.units.filter(func(v):return v.alive and v.team == u.team and v != u)
	allies.sort_custom(func(a, b):return a.position.distance_squared_to(u.position) < b.position.distance_squared_to(u.position))
	var amount: float = ward_shield(u)
	for v in allies.slice(0, WARD_ALLIES):
		_shield(v, amount, WARD_SHIELD_TIME, u)
		v.set_state("wardUntil", u.battle.clock.elapsed + WARD_TIME);v.set_state("wardBy", u.battle_id + 1)
		u.battle.emit_combat_event(&"gate_ward", v.position, {"actor_id": v.battle_id, "from": CharacterPersistence.point(u.position)})
	u.battle.emit_combat_event(&"gate_call", u.position, {"actor_id": u.battle_id})
	return true
## 파수꾼의 보호: enemy projectiles that touch a barrier break (it keeps working if the gatekeeper falls).
func projectile_tick(u, _dt: float) -> void:
	var now: float = u.battle.clock.elapsed
	for v in u.battle.units:
		if not v.alive or int(v.state_value("wardBy")) - 1 != u.battle_id or v.state_value("wardUntil") <= now:continue
		var r: float = WARD_RADIUS * v.combat_scale()
		for p in u.battle.projectiles:
			if not p.live or not is_instance_valid(p.source) or p.source.team == v.team or p.position.distance_to(v.position) > r + p.hit_radius:continue
			p.live = false
			if p.attack_instance != null:p.attack_instance.life = 0
			u.battle.emit_combat_event(&"gate_block", p.position, {"actor_id": v.battle_id})
func ultimate_danger(_u, _observer, _a: Dictionary) -> bool:return false
