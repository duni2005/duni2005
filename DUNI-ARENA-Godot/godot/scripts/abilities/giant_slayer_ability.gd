extends CharacterAbility
## 거인 척결자 (영웅, 녹빛 안개).
## Basic 독창술: a long spear thrust that runs through every enemy in a narrow line (physical ·
## melee · poison); each one also takes MAX_HP_SHARE of its max HP.
## Ultimate 적혈독: throws the spear at its target: a heavy knockback, a STUN stun, then 치유불가
## (no healing of any kind) for NO_HEAL seconds after it.
const REACH: float = 185
const CONE: float = .28
const MAX_HP_SHARE: float = .03
const THROW_SPEED: float = 980
const THROW_PUSH: float = 900
const STUN: float = 2.0
const NO_HEAL: float = 7.0

func release_basic(u) -> void:
	melee(u, UnitStatTable.raw(u, &"basic"), {"dmg":&"basic", "reach":REACH * u.combat_scale(), "cone":CONE, "impulse":200, "spear":true})
## Every enemy the thrust reaches also loses a share of its max HP.
func melee_hit(u, _attack, t, out) -> void:
	if out == null or out.avoided or out.parried or not t.alive:return
	u.battle.damage_resolver.resolve(u, t, t.max_hp * MAX_HP_SHARE, {"dmg":&"basic", "fixed":true, "status":&"spear_share", "critical":false, "impulse":0, "attack_origin":u.position})
	u.battle.emit_combat_event(&"spear_thrust", t.position, {"actor_id":t.battle_id, "from":CharacterPersistence.point(u.position)})
func can_ultimate(u, t) -> bool:return t != null and t.alive and u.position.distance_to(t.position) < 620
func release_ultimate(u, a: Dictionary, _dt: float) -> bool:
	var t = ultimate_target(u)
	var angle: float = (t.position - u.position).angle() if t != null else u.facing
	shoot(u, angle, UnitStatTable.raw(u, &"ult"), {"dmg":&"ult", "kind":"spear", "speed":THROW_SPEED, "life":.9, "radius":22, "offset":30, "impulse":0})
	u.battle.emit_combat_event(&"spear_throw", u.position, {"actor_id":u.battle_id, "angle":angle})
	return true
func projectile_hit(u, p, target) -> bool:
	if p.kind != "spear":return false
	p.live = false
	var out: DamageOutcome = u.battle.damage_resolver.resolve(u, target, p.damage, p.attack_instance.options(target.position - p.velocity * .08).merged({"melee":false, "impulse":0}, true))
	if target.alive and not out.avoided and not out.parried:
		KnockbackController.apply(target, p.velocity.normalized() * THROW_PUSH, u)
		StatusController.stun(target, STUN)
		target.set_state("noHealUntil", u.battle.clock.elapsed + STUN + NO_HEAL)
		u.battle.emit_combat_event(&"spear_impale", target.position, {"actor_id":target.battle_id, "time":STUN + NO_HEAL})
	return true
