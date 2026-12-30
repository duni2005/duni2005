extends CharacterAbility
## 소서러 (영웅, 메아리 · 지휘자 · 파괴). Basic 마나탄: a bolt of light (magic · projectile · light).
## Ultimate 응축 마나: mana gathers round it, then FAMILIARS 마나 소환수 (소환수) step out beside it
## (FAMILIAR_HP_SHARE of its HP). They shoot at its attack speed and, after their fifth shot, fly
## into the nearest enemy and burst in a shockwave (ManaFamiliarAbility).
const FAMILIARS: int = 2
const FAMILIAR_HP_SHARE: float = 1.05
## The shockwave takes this share of the sorcerer's 범위 피해 points.
const AREA_SHARE: float = .6

func release_basic(u) -> void:
	shoot(u,u.combat.aim_angle,UnitStatTable.raw(u,&"basic"),{"kind":"sorcererBolt","dmg":&"basic","speed":u.data.attack_profile.projectile_speed,"radius":18,"life":u.data.attack_profile.projectile_lifetime})
## The 마나 소환수 that answer to `u` (living or not).
static func familiars(u) -> Array:
	return u.battle.units.filter(func(v):return v.data.type_id==CharacterCatalog.MANA_FAMILIAR and String(v.character_specific_state.get("summoner",""))==u.actor_id())
func can_ultimate(_u,t) -> bool:return t!=null
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	var data: UnitData=CharacterCatalog.all()[CharacterCatalog.MANA_FAMILIAR]
	var points: Array=[]
	for i in range(FAMILIARS):
		var at: Vector2=MovementController.clamp_position(u.position+Vector2.from_angle(u.facing+(PI*.5 if i%2==0 else -PI*.5))*60*u.combat_scale())
		var stats: UnitCombatStats=CharacterCombat.summon_stats(u,data,FAMILIAR_HP_SHARE)
		var own: UnitCombatStats=u.combat_stats
		if own!=null:stats.flat[&"area"]=float(own.flat.get(&"area",0))*AREA_SHARE
		u.battle.queue_spawn(u,at,stats,{"summoner":u.actor_id()},Vector2.ZERO,data)
		points.append(at)
	u.battle.emit_combat_event(&"mana_condense",u.position,{"actor_id":u.battle_id,"points":points})
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
