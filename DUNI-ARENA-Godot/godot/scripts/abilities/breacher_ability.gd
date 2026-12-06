extends CharacterAbility
## 돌파병: goes for ranged enemies first (RANGED_REACH or more). 단검: dagger swings (physical ·
## melee). Ultimate 연막: throws a smoke bomb at its target; it bursts (physical · explosion · area)
## and blinds every enemy within SMOKE_RADIUS for BLIND_TIME (실명: no basic attacks).
const RANGED_REACH: float = 150
const SMOKE_RADIUS: float = 120
const BLIND_TIME: float = 5
const THROW_RANGE: float = 320

func target_priority(_u,enemy,_seen: Array) -> float:return 0.0 if enemy.data.attack_range>=RANGED_REACH else 1.0
func can_ultimate(u,t) -> bool:return t!=null and u.position.distance_to(t.position)<THROW_RANGE*u.combat_scale()
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	var t=ultimate_target(u)
	var at: Vector2=t.position if t!=null else u.position+Vector2.from_angle(u.facing)*160
	var r: float=SMOKE_RADIUS*u.combat_scale()
	u.battle.emit_combat_event(&"smoke_bomb",at,{"actor_id":u.battle_id,"radius":r,"from":CharacterPersistence.point(u.position)})
	for e in u.enemies(false):
		if e.unavailable() or e.position.distance_to(at)>r+22*e.combat_scale():continue
		u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"ult"),{"dmg":&"ult","critical":true,"impulse":160,"angle":(e.position-at).angle(),"attack_origin":at,"visible_hazard":true,"attack_token":"%s:smoke%d"%[u.actor_id(),u.ultimate.serial]})
		# The smoke blinds everyone in it, even those who dodged or parried the blast.
		if e.alive:e.set_state("blindTime",BLIND_TIME)
	return true
func cast_area(u,_a: Dictionary) -> Dictionary:
	var t=ultimate_target(u)
	return {"point":CharacterPersistence.point(t.position if t!=null else u.position),"radius":SMOKE_RADIUS*u.combat_scale()}
