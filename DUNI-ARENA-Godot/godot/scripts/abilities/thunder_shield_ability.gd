extends CharacterAbility
## 천둥 방패: 방패검 — sword swings (physical · lightning · melee); every SLAM_EVERY-th attack slams
## the shield instead, hitting every enemy in SLAM_RADIUS (physical · lightning · area) with one
## more shock stack. Ultimate 짜릿한 힘!: gathers power for CHARGE_TIME seconds, then bursts
## (magic · lightning · area) and gives every ally in BURST_RADIUS (itself too) 촉진 for
## QUICKEN_TIME seconds (UltimateController.QUICKEN_CHARGE, EquipmentCombatEffects.QUICKEN_SPEED).
const SLAM_EVERY: int = 4
const SLAM_RADIUS: float = 95
const CHARGE_TIME: float = 3
const BURST_RADIUS: float = 180
const QUICKEN_TIME: float = 5

func release_basic(u) -> void:
	var count: int=int(u.state_value("shieldSwings"))+1
	if count<SLAM_EVERY:
		u.set_state("shieldSwings",count);super.release_basic(u);return
	u.set_state("shieldSwings",0)
	var r: float=SLAM_RADIUS*u.combat_scale()
	for e in u.enemies(false):
		if e.unavailable() or e.position.distance_to(u.position)>r+22*e.combat_scale():continue
		u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"slam"),{"dmg":&"slam","critical":true,"impulse":200,"shock_stacks":2,"angle":(e.position-u.position).angle(),"attack_origin":u.position,"attack_token":"%s:slam%d"%[u.actor_id(),u.combat.attack_serial]})
	u.battle.emit_combat_event(&"thunder_slam",u.position,{"actor_id":u.battle_id,"radius":r})

func can_ultimate(u,t) -> bool:return t!=null and u.position.distance_to(t.position)<220*u.combat_scale()
## The burst comes after CHARGE_TIME of charging (the cast keeps it in place).
func release_ultimate(u,a: Dictionary,dt: float) -> bool:
	a["charge"]=float(a.get("charge",0))+dt;u.velocity=Vector2.ZERO
	u.set_state("thunderCharge",clampf(float(a.charge)/CHARGE_TIME,0,1))
	if float(a.charge)<CHARGE_TIME:return false
	u.set_state("thunderCharge",0.0)
	var r: float=BURST_RADIUS*u.combat_scale()
	for e in u.enemies(false):
		if e.unavailable() or e.position.distance_to(u.position)>r+24*e.combat_scale():continue
		u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"ult"),{"dmg":&"ult","critical":true,"impulse":260,"angle":(e.position-u.position).angle(),"attack_origin":u.position,"visible_hazard":true,"attack_token":"%s:burst%d"%[u.actor_id(),u.ultimate.serial]})
	var ids: Array=[]
	for v in [u]+u.friends():
		if v.position.distance_to(u.position)>r+18*v.combat_scale():continue
		v.set_state("quickenTime",QUICKEN_TIME);ids.append(v.battle_id)
	u.battle.emit_combat_event(&"thunder_burst",u.position,{"actor_id":u.battle_id,"radius":r,"allies":ids})
	return true
func ultimate_danger(u,observer,_a: Dictionary) -> bool:return observer.position.distance_to(u.position)<BURST_RADIUS*u.combat_scale()+40
func cast_area(u,_a: Dictionary) -> Dictionary:return {"point":CharacterPersistence.point(u.position),"radius":BURST_RADIUS*u.combat_scale()}
func debug_state(u) -> String:return "swings:%d charge:%.2f"%[int(u.state_value("shieldSwings")),u.state_value("thunderCharge")]
