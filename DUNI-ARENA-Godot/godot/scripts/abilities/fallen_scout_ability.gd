class_name FallenScoutAbility
extends CharacterAbility
## 몰락한 척후병 (희귀, 파멸자 · 사수; 후열 · 대치형).
## Basic 칼날: throws a blade (physical · dark · projectile); every enemy it hits gets 1 칼날
## (state scoutBlades, it stays for the battle); each 칼날 raises the damage it takes by BLADE_TAKEN
## (CombatRules.taken).
## Ultimate 칼날의 저주: CURSE_TIME s of 칼날의 저주 (bladeCurseTime): attack speed +CURSE_SPEED, and
## each basic hit adds CURSE_DAMAGE magic damage per CURSE_PER 칼날 the target holds (&"blade_curse").
const CURSE_TIME: float = 9.0
const CURSE_SPEED: float = .4
const CURSE_PER: int = 5
const CURSE_DAMAGE: float = 10
const BLADE_TAKEN: float = .002

static func cursed(u) -> bool:return u.state_value("bladeCurseTime") > 0
func attack_rate(u) -> float:return 1 + CURSE_SPEED if cursed(u) else 1.0
func release_basic(u) -> void:
	shoot(u, u.combat.aim_angle, UnitStatTable.raw(u, &"basic"), {"kind": "scoutBlade", "dmg": &"basic", "speed": u.data.attack_profile.projectile_speed, "radius": 14, "life": u.data.attack_profile.projectile_lifetime})
func dealt_damage(u, target, _actual: float, options: Dictionary) -> void:
	if options.get("dmg", &"") != &"basic" or not target.alive:return
	var blades: int = int(target.state_value("scoutBlades"))
	if cursed(u) and blades >= CURSE_PER:
		u.battle.damage_resolver.resolve(u, target, UnitStatTable.raw(u, &"blade_curse") * int(blades / CURSE_PER), {"dmg": &"blade_curse", "critical": false, "impulse": 0})
		u.battle.emit_combat_event(&"blade_curse_hit", target.position, {"actor_id": target.battle_id, "stacks": blades})
	if target.alive:target.set_state("scoutBlades", blades + 1)
func tick(u, dt: float) -> void:
	if u.state_value("bladeCurseTime") > 0:u.set_state("bladeCurseTime", maxf(0, u.state_value("bladeCurseTime") - dt))
func can_ultimate(_u, t) -> bool:return t != null
func release_ultimate(u, _a: Dictionary, _dt: float) -> bool:
	u.set_state("bladeCurseTime", CURSE_TIME)
	u.battle.emit_combat_event(&"blade_curse", u.position, {"actor_id": u.battle_id})
	return true
func ultimate_danger(_u, _observer, _a: Dictionary) -> bool:return false
func debug_state(u) -> String:return "curse:%.1f" % u.state_value("bladeCurseTime")
