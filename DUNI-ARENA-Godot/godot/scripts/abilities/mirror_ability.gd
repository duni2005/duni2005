extends CharacterAbility
func release_basic(u) -> void:shoot(u,u.combat.aim_angle,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","kind":"mirrorLight","speed":620,"radius":18,"offset":36,"life":10,"bounces":4,"impulse":145});u.knockback_velocity-=Vector2.from_angle(u.combat.aim_angle)*40
## 반사 (궁극기): every ally in WARD_RADIUS around it, itself included, turns hits back for WARD_TIME.
const WARD_TIME: float = 7
const WARD_RADIUS: float = 320
## A hit on `holder` (under 반사 from this mirror) flies back at its attacker from the holder.
func reflect(u,holder,source,damage: float,options: Dictionary) -> Dictionary:
	if source!=null and source!=holder and source.team!=holder.team and damage>0:
		var angle: float=(source.position-holder.position).angle()
		var p: BattleProjectile=shoot(u,angle,damage,{"dmg":options.get("dmg",&"basic"),"dmg_type":int(options.get("dmg_type",source.data.type_id)),"kind":"mirrorReflection","speed":620,"radius":18,"offset":36,"life":2.5,"impulse":145})
		if holder!=u:
			p.position=holder.position+Vector2.from_angle(angle)*36*holder.combat_scale();p.previous_position=p.position
			p.attack_instance.position=p.position;p.attack_instance.start_position=p.position
	return {"blocked":true,"reflected":damage}
func projectile_hit(u,p,t) -> bool:
	if p.kind!="mirrorReflection":return false
	u.battle.damage_resolver.resolve(u,t,p.damage,{"dmg":p.metadata.get("dmg",&"basic"),"dmg_type":int(p.metadata.get("dmg_type",u.data.type_id)),"mirror_raw":true,"critical":false,"impulse":145,"attack_origin":t.position-p.velocity*.08,"attack_token":p.projectile_id});p.live=false;return true
## 저 너머의 모습 (패시브): BEYOND_SHARE of the damage it takes becomes a 보호막 (BEYOND_TIME s) on
## its nearest ally, however far.
const BEYOND_SHARE: float = .25
const BEYOND_TIME: float = 6
func after_damage(u,_source,actual: float,_options: Dictionary) -> void:
	if actual<=0:return
	var ally=nearest(u,u.friends())
	var amount: float=CombatRules.js_round(actual*BEYOND_SHARE)
	if ally==null or amount<=0:return
	ally.shield_hp+=shield_gain(ally,amount,u);ally.shield_remaining=maxf(ally.shield_remaining,BEYOND_TIME)
	u.battle.emit_combat_event(&"mirror_beyond",ally.position,{"actor_id":ally.battle_id,"from":CharacterPersistence.point(u.position),"amount":amount})
func can_ultimate(u,t) -> bool:return t!=null and u.state_value("mirrorReflectTime")<=0 and (not u.threat_response.projectile_threat(u).is_empty() or u.enemies().any(func(e):return e.combat_state==CombatController.State.WINDUP and e.combat.attack_target==u) or u.current_hp/u.max_hp<.55 and u.position.distance_to(t.position)<260 or u.state_value("ultReadyAge")>4)
func release_ultimate(u,_a,_dt: float) -> bool:
	var ids: Array=[]
	for v in [u]+u.friends():
		if v.position.distance_to(u.position)>WARD_RADIUS*u.combat_scale()+18*v.combat_scale():continue
		v.set_state("mirrorReflectTime",WARD_TIME);v.character_specific_state["mirrorCaster"]=u.actor_id();ids.append(v.battle_id)
	u.battle.emit_combat_event(&"mirror_ward",u.position,{"actor_id":u.battle_id,"radius":WARD_RADIUS*u.combat_scale(),"allies":ids})
	return true
func defensive_ultimate() -> bool:return true
func debug_state(u) -> String:return " / ".join(["mirrorReflectTime"].map(func(k):return k+":"+str(u.character_specific_state.get(k,0))))
