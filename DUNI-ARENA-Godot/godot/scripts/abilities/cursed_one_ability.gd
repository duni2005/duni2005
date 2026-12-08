extends CharacterAbility
## 저주받은 자 (고급, 파멸자 · 금단의 기술). Basic 후려치기: a punch ahead (physical · melee).
## Passive 저주: healing from allies (not itself) is cut by ALLY_HEAL_CUT; whatever healing it
## takes from its own side (itself too) hurts the enemies within CURSE_RADIUS by that much
## (magic · targeting) - CharacterAbility.restore_hp calls curse(). Ultimate 저주받은 힘: for
## POWER_TIME s it heals REGEN_BASE + REGEN_MAGIC x magic damage each second.
const ALLY_HEAL_CUT: float = .5
const CURSE_RADIUS: float = 170
const POWER_TIME: float = 6.0
const REGEN_BASE: float = 10
const REGEN_MAGIC: float = .05

## 저주: what an ally's healing is worth to it.
func heal_factor(target,source) -> float:
	return ALLY_HEAL_CUT if source!=null and source!=target and source.team==target.team else 1.0
## 저주: healing `amount` taken from its own side lashes out at the enemies around it.
func curse(u,amount: float) -> void:
	if amount<=0 or not u.alive or u.has_meta("cursing"):return
	u.set_meta("cursing",true)
	var hit: Array=u.enemies(false).filter(func(e):return not e.unavailable() and e.position.distance_to(u.position)<=CURSE_RADIUS*u.combat_scale()+20*e.combat_scale())
	for e in hit:
		u.battle.emit_combat_event(&"curse_strike",e.position,{"actor_id":u.battle_id,"from":CharacterPersistence.point(u.position)})
		u.battle.damage_resolver.resolve(u,e,amount,{"dmg":&"curse","critical":false,"impulse":30,"angle":(e.position-u.position).angle(),"attack_origin":u.position})
	u.remove_meta("cursing")
func tick(u,dt: float) -> void:
	if not u.alive or u.state_value("cursedPowerTime")<=0:return
	u.set_state("cursedPowerTime",maxf(0,u.state_value("cursedPowerTime")-dt))
	u.set_state("cursedPowerClock",u.state_value("cursedPowerClock")+dt)
	if u.state_value("cursedPowerClock")>=1.0:
		u.set_state("cursedPowerClock",u.state_value("cursedPowerClock")-1.0)
		var magic: float=u.combat_stats.magic_damage if u.combat_stats!=null else 0.0
		restore_hp(u,REGEN_BASE+REGEN_MAGIC*magic,u)
		u.battle.emit_combat_event(&"cursed_regen",u.position,{"actor_id":u.battle_id})
func can_ultimate(u,t) -> bool:return t!=null and u.state_value("cursedPowerTime")<=0
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	u.set_state("cursedPowerTime",POWER_TIME);u.set_state("cursedPowerClock",0.0)
	u.battle.emit_combat_event(&"cursed_power",u.position,{"actor_id":u.battle_id})
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
