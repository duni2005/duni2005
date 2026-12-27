class_name FrostGhostAbility
extends CharacterAbility
## 서리귀 (일반, 금단의 기술 · 원소공명).
## Basic 혹한의 숨결: breathes a cone of freezing mist — PUFFS piercing puffs spread over CONE,
## slow down (DRAG) and fade after PUFF_LIFE. An enemy touching any puff of this ghost takes the
## basic damage (magic · ice · dark · dot · area) every TICK s.
## Ultimate 얼어붙은 원념: freezes the nearest enemy, first dealing &"grudge" damage for every
## 빙결 스택 it held.
## State: mist (array of {x, y, vx, vy, age, life}); on enemies, frostMist<id> (time to next tick).
const PUFFS: int = 7
const CONE: float = .75
const PUFF_SPEED: float = 380
const DRAG: float = 2.6
const PUFF_LIFE: float = 1.8
const PUFF_RADIUS: float = 34
const TICK: float = .6

static func mist(u) -> Array:return u.character_specific_state.get("mist", [])
## A puff's reach grows a little as it spreads out.
static func puff_radius(u, p: Dictionary) -> float:return PUFF_RADIUS * (1 + .35 * minf(1, float(p.age) / PUFF_LIFE)) * u.combat_scale()
func release_basic(u) -> void:
	var r: RandomNumberGenerator = u.battle.rng;var list: Array = mist(u)
	var from: Vector2 = u.position + Vector2.from_angle(u.combat.aim_angle) * 26 * u.combat_scale()
	for i in range(PUFFS):
		var a: float = u.combat.aim_angle + lerpf(-CONE, CONE, i / float(PUFFS - 1)) + r.randf_range(-.06, .06)
		var v: Vector2 = Vector2.from_angle(a) * PUFF_SPEED * r.randf_range(.8, 1.15)
		list.append({"x": from.x, "y": from.y, "vx": v.x, "vy": v.y, "age": 0.0, "life": PUFF_LIFE * r.randf_range(.85, 1.1)})
	u.character_specific_state["mist"] = list
	u.battle.emit_combat_event(&"frost_breath", from, {"actor_id": u.battle_id, "angle": u.combat.aim_angle})
## The mist moves and fades every step, whatever the ghost is doing (stunned, frozen or fallen: then
## it only fades, harmless). It used to run in tick(), which stops for those, so the mist stayed.
func projectile_tick(u, dt: float) -> void:
	var list: Array = mist(u)
	if list.is_empty():return
	var key: String = "frostMist%d" % u.battle_id
	for i in range(list.size() - 1, -1, -1):
		var p: Dictionary = list[i];p.age = float(p.age) + dt
		if float(p.age) >= float(p.life):list.remove_at(i);continue
		var slow: float = exp(-DRAG * dt);p.vx = float(p.vx) * slow;p.vy = float(p.vy) * slow
		var at: Vector2 = MovementController.clamp_position(Vector2(float(p.x) + float(p.vx) * dt, float(p.y) + float(p.vy) * dt));p.x = at.x;p.y = at.y
	if not u.alive:return
	for foe in u.enemies(false):
		if not foe.alive or foe.unavailable():continue
		var wait: float = foe.state_value(key) - dt
		if wait > 0:foe.set_state(key, wait);continue
		if list.any(func(p):return foe.position.distance_to(Vector2(float(p.x), float(p.y))) <= puff_radius(u, p) + 14 * foe.combat_scale()):
			foe.set_state(key, TICK)
			u.battle.damage_resolver.resolve(u, foe, UnitStatTable.raw(u, &"basic"), {"dmg": &"basic", "critical": false, "impulse": 0, "attack_origin": foe.position, "attack_token": "%s%d" % [key, int(u.battle.clock.elapsed / TICK)]})
		else:foe.set_state(key, 0)
func can_ultimate(u, _t) -> bool:return u.nearest_enemy() != null
func release_ultimate(u, _a: Dictionary, _dt: float) -> bool:
	var foe = u.nearest_enemy()
	if foe == null:return false
	var stacks: int = int(foe.state_value("frostStacks"))
	u.battle.emit_combat_event(&"frost_grudge", foe.position, {"actor_id": foe.battle_id, "from": CharacterPersistence.point(u.position), "stacks": stacks})
	if stacks > 0:u.battle.damage_resolver.resolve(u, foe, UnitStatTable.raw(u, &"grudge") * stacks, {"dmg": &"grudge", "critical": false, "impulse": 0})
	if foe.alive:ElementEffects.freeze(foe)
	return true
func ultimate_danger(_u, _observer, _a: Dictionary) -> bool:return false
func debug_state(u) -> String:return "mist:%d" % mist(u).size()
