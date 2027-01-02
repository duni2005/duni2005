class_name CharacterCombat
extends RefCounted
## Ordered extension hooks for abilities; DamageResolver remains the HP owner.
static func champion_factor(u) -> float:
	if u==null or not u.battle.full_characters_enabled:return 1
	var devotees: int=u.battle.units.filter(func(v):return v.alive and v.team==u.team and v.saint_actor==u.actor_id() and not v.character_specific_state.get("saintFallen",false)).size()
	return u.ability.attack_factor(u)*(1+devotees*.1)
## 소환수: HP is the summoner's max HP × hp_share × its 소환수 HP; damage is the summoner's
## physical / magic damage × its 소환수 피해. Of the summoner's tag points only 소환수 carries over.
static func summon_stats(summoner,data: UnitData,hp_share: float) -> UnitCombatStats:
	var own: UnitCombatStats=summoner.combat_stats if summoner.combat_stats!=null else UnitCombatStats.from_table(summoner.data)
	var stats:=UnitCombatStats.from_table(data)
	var command: float=SynergyCatalog.summon_factor(summoner) if summoner is BattleUnit else 1.0
	stats.max_hp=roundf(summoner.max_hp*hp_share*own.summon_hp*command)
	stats.physical_damage=own.physical_damage*own.summon_damage*command;stats.magic_damage=own.magic_damage*own.summon_damage*command
	stats.flat[&"summon"]=float(own.flat.get(&"summon",0))
	stats.level=-1
	return stats
## 파멸의 군주: an enemy of a living 군주 hit by a dark attack gains a 군주의 침식 stack.
static func dark_hit(source,target) -> void:
	if source.battle.units.any(func(v):return v.alive and v.team==source.team and v.data.type_id==CharacterCatalog.DOOM_LORD):
		target.set_state("lordErosion",target.state_value("lordErosion")+1)
## 엑시온 칼리버's 빛의 투지: a stack each time it or an ally uses a 근접공격 attack (once per attack,
## however many it hits).
static func melee_used(source,options: Dictionary) -> void:
	var key: String="%d:%s"%[source.battle_id,str(options.get("attack_token",""))]
	for v in source.battle.units:
		if not v.alive or v.team!=source.team or v.data.type_id!=CharacterCatalog.AXION_CALIBUR:continue
		if options.has("attack_token") and str(v.character_specific_state.get("lightLast",""))==key:continue
		v.character_specific_state["lightLast"]=key;v.set_state("lightSpirit",v.state_value("lightSpirit")+1)
## 광신도's 성자: followed by a living 광신도, its basic attacks also carry 출혈.
static func saint_spec(u,spec: Dictionary) -> Dictionary:
	if spec.get("skill",&"")!=&"basic" or &"bleed" in spec.get("tags",[]):return spec
	if not u.battle.units.any(func(v):return v.alive and v.team==u.team and v.saint_actor==u.actor_id() and not v.character_specific_state.get("saintFallen",false)):return spec
	spec=spec.duplicate();spec.tags=Array(spec.get("tags",[])).duplicate();spec.tags.append(&"bleed");return spec
## Before a hit lands: 반사 (금간 거울's ultimate, on any ally it covered) turns it back, then the
## target's own ability may intercept it.
static func intercept(target,source,damage: float,options: Dictionary) -> Dictionary:
	# 몽환 (꿈결의 기사): nothing from an enemy outside the zone reaches an ally inside it.
	if target.battle.full_characters_enabled and DreamKnightAbility.shelters(target,source):return {"blocked":true}
	if target.state_value("mirrorReflectTime")>0:
		var caster=target.battle.find_actor(str(target.character_specific_state.get("mirrorCaster",target.actor_id())))
		if caster==null or not caster.ability.has_method("reflect"):caster=target
		if caster.ability.has_method("reflect"):return caster.ability.reflect(caster,target,source,damage,options)
		return {"blocked":true,"reflected":damage}
	return target.ability.pre_damage(target,source,damage,options)
## Damage passed on to linked units keeps the hit's kind; only the receiver's defense applies.
static func plan_share(u,hp_damage: float,source,options: Dictionary,kind: StringName=&"physical") -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	if hp_damage>0 and u.state_value("magnetTime")>0 and u.state_value("magnetPull")<=0:
		var partner=u.battle.find_actor(str(u.character_specific_state.get("magnetPartner","")))
		var echo: int=CombatRules.js_round(hp_damage*BindingController.MAGNET_SHARE)
		if partner!=null and partner.alive and echo>0:result.append({"unit":partner,"damage":echo,"source":source,"extra":true,"kind":kind})
	if u.puppet_links.is_empty() or hp_damage<=0 or options.get("puppet_shared",false):return result
	var friends: Array=[]
	for id in u.puppet_links:
		var actor=u.battle.find_actor(id)
		if actor!=null and actor.alive and actor.team==u.team:friends.append(actor)
	if friends.is_empty():return result
	var total: int=int(minf(hp_damage,CombatRules.js_round(hp_damage*.3)))
	var each: int=total/friends.size();var remainder: int=total-each*friends.size()
	for i in range(friends.size()):result.append({"unit":friends[i],"damage":each+(1 if i<remainder else 0),"source":source,"kind":kind})
	return result
static func apply_shares(owner,shares: Array[Dictionary]) -> void:
	for s in shares:
		var target=s.unit
		if not target.alive or target.invincible_remaining>0 or CharacterLifecycle.protected(target):continue
		var amount: float=CombatRules.js_round(float(s.damage)*CombatRules.mitigation(target,s.kind))
		if CharacterLifecycle.intercept_lethal(target,maxf(0,amount-target.shield_hp)):continue
		var absorbed: float=StrategyEffects.absorb(target,amount)
		var actual: float=target.receive_damage(amount-absorbed,s.source,true)
		target.battle.stats.damage(s.source,target,actual+absorbed)
		# 수호의 사슬: the damage taken for an ally shows as a grey number over the bearer.
		if s.get("chain",false):ItemEffects.fx(target,&"guardChain",target.position,{"amount":actual+absorbed})
		if actual>0:target.ability.on_damage(target,actual,{"puppet_shared":true})
		target.ultimate.charge(target,actual+absorbed,false)
		if s.source!=null and s.source.team!=target.team:s.source.damage_dealt+=actual;s.source.ultimate.charge(s.source,actual+absorbed,true)
		target.announce_death(s.source)
static func after_hit(source,target,out: DamageOutcome,options: Dictionary) -> void:
	var charge: float=out.hp_damage+out.shield_absorbed
	if source!=null and source.team!=target.team:
		source.damage_dealt+=out.hp_damage
		var key: StringName=options.get("dmg",&"")
		var ult: bool=key==&"ult" or key!=&"" and UnitStatTable.spec(UnitStatTable.spec_type(source,key),key).get("skill",&"")==&"ultimate"
		# 울림: an extra cast's ultimate damage never charges the gauge.
		if not (ult and source.state_value("echoNoCharge")>0):source.ultimate.charge(source,charge*(UnitBalance.ult_self_charge(source.data.type_id) if ult else 1.0),true)
		if out.hp_damage>0:source.ability.dealt_damage(source,target,out.hp_damage,options.merged({"critical_hit":true}) if out.critical else options)
	if out.hp_damage>0:
		target.last_damage_time=target.battle.clock.elapsed
		target.last_damage_actor=source.actor_id() if source!=null else ""
		target.set_state("revealTime",3)
		target.ability.on_damage(target,out.hp_damage,options)
	target.ultimate.charge(target,charge,false)
