extends CharacterAbility
## 사도 (신앙 시너지의 부름; never recruited, never an enemy).
## Basic 붉은 낫: the red scythe swung all round it (physical · melee · area · vortex); every
## SLASH_EVERY-th swing also sends a spinning red slash forward (physical · projectile · vortex).
## Ultimate 세라핌: at once a red wave hits every enemy (magic · area) with 실명 and 치유불가 for
## DEBUFF_TIME s.
const SLASH_EVERY: int = 3
const SLASH_SPEED: float = 760
const DEBUFF_TIME: float = 5.0
func release_basic(u) -> void:
	var swings: int = int(u.state_value("scytheSwings")) + 1;u.set_state("scytheSwings", float(swings))
	melee(u, UnitStatTable.raw(u, &"basic"), {"dmg": &"basic", "cone": TAU})
	u.battle.emit_combat_event(&"apostle_swing", u.position, {"actor_id": u.battle_id, "angle": u.combat.aim_angle, "scale": u.combat_scale()})
	if swings % SLASH_EVERY == 0:
		shoot(u, u.combat.aim_angle, UnitStatTable.raw(u, &"slash"), {"dmg": &"slash", "kind": "redSlash", "speed": SLASH_SPEED, "radius": 34, "offset": 30, "life": 1.0, "impulse": 180})
func release_ultimate(u, _a: Dictionary, _dt: float) -> bool:
	u.battle.emit_combat_event(&"apostle_seraphim", u.position, {"actor_id": u.battle_id})
	var until: float = u.battle.clock.elapsed + DEBUFF_TIME
	for e in u.enemies(false):
		if e.unavailable():continue
		u.battle.damage_resolver.resolve(u, e, UnitStatTable.raw(u, &"ult"), {"dmg": &"ult", "attack_origin": u.position, "angle": (e.position - u.position).angle(), "impulse": 120})
		if e.alive:
			e.set_state("blindTime", maxf(e.state_value("blindTime"), DEBUFF_TIME))
			e.set_state("noHealUntil", maxf(e.state_value("noHealUntil"), until))
	return true
func can_ultimate(u, _t) -> bool:return not u.enemies(false).is_empty()
func debug_state(u) -> String:return "scytheSwings:" + str(u.character_specific_state.get("scytheSwings", 0))
