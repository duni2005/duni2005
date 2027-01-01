extends CharacterAbility
## 승려 (고급, 타오르는 힘 · 강인한 결의, 엄호형). Basic 불의 구: a fire orb locked onto the
## nearest enemy (physical · projectile · fire · targeting: it homes in and cannot be dodged)
## and EXTRA_BURN more burn stacks. Ultimate 업화의 가호: flames burst out to RADIUS, pushing
## every enemy away (fire · area · physical), and every ally in range gets a shield of
## SHIELD_BASE + SHIELD_HP of the monk's max HP for SHIELD_TIME seconds.
const EXTRA_BURN: int = 1
const RADIUS: float = 170
const PUSH: float = 520
const SHIELD_BASE: float = 55
const SHIELD_HP: float = .08
const SHIELD_TIME: float = 6

func choose_target(u,enemies: Array):return nearest(u,enemies)
func release_basic(u) -> void:
	var t=u.target if is_instance_valid(u.target) and u.target.alive and not u.target.unavailable() else nearest(u,u.enemies().filter(func(e):return e.alive and not e.unavailable()))
	var angle: float=(t.position-u.position).angle() if t!=null else u.combat.aim_angle
	shoot(u,angle,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","kind":"fireOrb","speed":520,"radius":16,"life":2.0,"impulse":60,"lock":t.actor_id() if t!=null else ""})
func dealt_damage(_u,target,_actual: float,options: Dictionary) -> void:
	if options.get("dmg",&"")==&"basic" and target.alive:ElementEffects.add_burn(_u,target,EXTRA_BURN)

func shield_amount(u) -> float:return SHIELD_BASE+u.max_hp*SHIELD_HP
func ultimate_target(u):return nearest(u,u.enemies().filter(func(e):return e.alive and not e.unavailable()))
func can_ultimate(u,t) -> bool:
	if t==null:return false
	var r: float=RADIUS*u.combat_scale()
	return t.position.distance_to(u.position)<=r or u.friends().any(func(a):return a.current_hp<a.max_hp*.6 and a.position.distance_to(u.position)<=r)
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	var r: float=RADIUS*u.combat_scale()
	area_damage(u,u.position,r,UnitStatTable.raw(u,&"ult"),PUSH,{"dmg":&"ult","critical":true})
	var shield: float=shield_amount(u);var guarded: Array=[]
	for a in u.battle.units:
		if not a.alive or a.team!=u.team or a.unavailable() or a.position.distance_to(u.position)>r+20*a.combat_scale():continue
		a.shield_hp+=shield_gain(a,shield,u);a.shield_remaining=maxf(a.shield_remaining,SHIELD_TIME);guarded.append(a.battle_id)
	u.battle.emit_combat_event(&"monk_blessing",u.position,{"actor_id":u.battle_id,"radius":r,"allies":guarded})
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
func cast_area(u,_a: Dictionary) -> Dictionary:return {"point":CharacterPersistence.point(u.position),"radius":RADIUS*u.combat_scale()}
