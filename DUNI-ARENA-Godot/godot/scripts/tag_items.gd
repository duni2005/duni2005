class_name TagItems
extends RefCounted
## Battle effects of the 희귀 · 영웅 태그 아이템 (docs/item_plans/TAG_ITEMS_2026_12.md). Numbers in
## ItemTuning; ItemEffects, the damage resolver and the battle call in here. Cooldowns are kept as
## the battle time an effect is ready again.

static func has(u,effect: StringName) -> bool:return ItemEffects.has(u,effect)
static func _now(u) -> float:return u.battle.clock.elapsed
static func _ready(u,key: String) -> bool:return _now(u)>=u.state_value(key)
static func _shield(u,amount: float,time: float) -> void:
	u.shield_hp+=amount;u.shield_remaining=maxf(u.shield_remaining,time)

## Battle start: 수호의 부적 shields at once and arms its second shield.
static func on_battle_start(u,stats: UnitCombatStats) -> void:
	if stats.has(&"guardCharm"):
		_shield(u,u.max_hp*ItemTuning.GUARD_CHARM_SHIELD,ItemTuning.GUARD_CHARM_TIME);u.set_state("guardCharmReady",1.0);ItemEffects.proc(u,&"guardCharm")

## Damage the bearer deals: 반격 태세 after an evade, 세 번째 주먹 on every third melee basic attack,
## 매의 공격 on the enemy highest on max HP, 어둠 속으로 while it lasts.
static func outgoing(source,target,spec: Dictionary,direct: bool) -> float:
	var factor: float=1.0
	if has(source,&"hawkEye") and target.alive:
		var top: float=0
		for e in source.enemies(false):
			if e.alive:top=maxf(top,e.max_hp)
		if target.max_hp>=top:factor*=1+ItemTuning.HAWK_DEALT
	if source.state_value("pitchUntil")>_now(source):factor*=1+ItemTuning.PITCH_DEALT
	if direct and has(source,&"shadowStep") and source.state_value("counterStance")>0:
		source.set_state("counterStance",0.0);factor*=1+ItemTuning.SHADOW_STEP_DEALT;ItemEffects.proc(source,&"shadowStep")
	if direct and has(source,&"brawlerGauntlet") and spec.get("skill",&"")==&"basic" and &"melee" in spec.get("tags",[]):
		# Counted once per attack; every hit of the third attack gets the bonus.
		var n: int=BuildItems._count(source,"thirdFist")
		if n>0:source.set_state("thirdFistOn",1.0 if n%ItemTuning.THIRD_FIST_EVERY==0 else 0.0)
		if source.state_value("thirdFistOn")>0:factor*=1+ItemTuning.THIRD_FIST_DEALT;ItemEffects.proc(source,&"brawlerGauntlet")
	return factor
## Damage the target takes: 추적 표식.
static func incoming(target) -> float:
	var factor: float=1+ItemTuning.TRACK_MARK_TAKEN if target.state_value("trackMarkUntil")>_now(target) else 1.0
	if target.shield_hp>0 and has(target,&"crystalShield"):factor*=ItemTuning.CRYSTAL_TAKEN
	return factor
## Attack speed: 행운의 리듬, 수정 결계 after its shield breaks, 끓는 피 stacks.
static func attack_speed(u) -> float:
	var k: float=1.0
	if has(u,&"goldenHorseshoe"):k*=1+floorf(u.combat_stats.luck/10.0)*ItemTuning.GOLD_SHOE_SPEED
	if u.state_value("crystalUntil")>_now(u):k*=1+ItemTuning.CRYSTAL_SPEED
	return k*(1+u.state_value("chainStacks")*ItemTuning.CHAIN_SPEED)
## Chance a hit is ignored by 회피 (어둠 속으로 adds PITCH_EVASION for a while).
static func ignore_chance(u) -> float:
	if u.state_value("pitchUntil")<=_now(u):return UnitStatTable.ignore_chance(u.combat_stats)
	var e: float=maxf(0,UnitStatTable.evasion(u.combat_stats)+ItemTuning.PITCH_EVASION)
	return e/(e+UnitStatTable.EVASION_SCALE)
## 행운의 편자: critical chance from luck.
static func crit(u) -> float:
	if not has(u,&"luckyHorseshoe"):return 0.0
	return floorf(u.combat_stats.luck/10.0)*ItemTuning.HORSESHOE_CRIT
## 추적자의 낙인: its targeting attacks are never ignored by 회피.
static func sure_hit(source,spec: Dictionary) -> bool:
	return is_instance_valid(source) and &"targeting" in spec.get("tags",[]) and has(source,&"trackerBrand")

## The bearer hit an enemy (not with item or status damage).
static func struck(source,target,spec: Dictionary,attack: bool) -> void:
	if not attack or not target.alive:return
	var tags: Array=spec.get("tags",[])
	if &"targeting" in tags and has(source,&"trackArrow") and _ready(source,"trackReady"):
		source.set_state("trackReady",_now(source)+ItemTuning.TRACK_MARK_COOLDOWN);target.set_state("trackMarkUntil",_now(source)+ItemTuning.TRACK_MARK_TIME)
		ItemEffects.proc(source,&"trackArrow")
	if &"vortex" in tags and has(source,&"spinBlade"):
		var key: String="bladeWind:"+source.actor_id()
		if _ready(target,key):target.set_state(key,_now(source)+ItemTuning.BLADE_WIND_COOLDOWN);ElementEffects.add_bleed(target,ItemTuning.BLADE_WIND_BLEED);ItemEffects.proc(source,&"spinBlade")
	if &"vortex" in tags and has(source,&"bladeTop") and _ready(source,"topReady"):
		source.set_state("topReady",_now(source)+ItemTuning.TOP_COOLDOWN);target.set_state("slowTime",maxf(target.state_value("slowTime"),ItemTuning.TOP_SLOW_TIME));ItemEffects.proc(source,&"bladeTop")
	if &"vortex" in tags and has(source,&"stormCore") and _ready(source,"stormReady"):
		source.set_state("stormReady",_now(source)+ItemTuning.CORE_STORM_COOLDOWN);ItemEffects.proc(source,&"stormCore")
		var storms: Array=source.character_specific_state.get("storms",[]);storms.append({"at":CharacterPersistence.point(target.position),"life":ItemTuning.CORE_STORM_TIME,"tick":0.0})
		source.set_state("storms",storms)
	if &"melee" in tags and has(source,&"berserkerChain") and source.state_value("chainStacks")<ItemTuning.CHAIN_STACKS and BuildItems._count(source,"chainHit")>0:
		source.set_state("chainStacks",source.state_value("chainStacks")+1);ItemEffects.proc(source,&"berserkerChain")
## The bearer was hit: 파편 반사 when its shield breaks, 수호의 가호 under half HP.
static func was_struck(target,out: DamageOutcome) -> void:
	if not target.alive:return
	if has(target,&"shardMirror") and out.shield_absorbed>0 and target.shield_hp<=0 and _ready(target,"shardReady"):
		target.set_state("shardReady",_now(target)+ItemTuning.SHARD_COOLDOWN);ItemEffects.proc(target,&"shardMirror")
		var amount: float=ItemTuning.SHARD_DAMAGE+target.max_hp*ItemTuning.SHARD_HP
		for e in target.enemies(false).filter(func(v):return v.alive and not v.unavailable() and v.position.distance_to(target.position)<=ItemTuning.SHARD_RADIUS*target.combat_scale()):
			ItemEffects._hit(target,e,&"shard_mirror",&"item_shard",amount,{"plain":true})
	if has(target,&"crystalShield") and out.shield_absorbed>0 and target.shield_hp<=0 and _ready(target,"crystalReady"):
		target.set_state("crystalReady",_now(target)+ItemTuning.CRYSTAL_COOLDOWN);target.set_state("crystalUntil",_now(target)+ItemTuning.CRYSTAL_TIME);ItemEffects.proc(target,&"crystalShield")
	if has(target,&"pitchCloak") and target.state_value("pitchUsed")<=0 and target.current_hp<target.max_hp*ItemTuning.PITCH_HP:
		target.set_state("pitchUsed",1.0);target.set_state("pitchUntil",_now(target)+ItemTuning.PITCH_TIME);ItemEffects.proc(target,&"pitchCloak")
	if has(target,&"guardCharm") and target.state_value("guardCharmReady")>0 and target.current_hp<target.max_hp*ItemTuning.GUARD_CHARM_HP:
		target.set_state("guardCharmReady",0.0);_shield(target,target.max_hp*ItemTuning.GUARD_CHARM_SHIELD,ItemTuning.GUARD_CHARM_TIME);ItemEffects.proc(target,&"guardCharm")
## The bearer evaded an attack (a dodge or a 회피 roll): 반격 태세.
static func on_evaded(u) -> void:
	if is_instance_valid(u) and u.alive and has(u,&"shadowStep") and _ready(u,"shadowReady"):
		u.set_state("shadowReady",_now(u)+ItemTuning.SHADOW_STEP_COOLDOWN);u.set_state("counterStance",1.0)
## A summon came out: 무리의 결속 shields it from its summoner's leash.
static func on_summoned(unit,summoner) -> void:
	if is_instance_valid(summoner) and has(summoner,&"packLeash"):
		_shield(unit,unit.max_hp*ItemTuning.PACK_SHIELD,ItemTuning.PACK_SHIELD_TIME);ItemEffects.proc(summoner,&"packLeash")
## 행운의 부적 [구사일생]: a lethal hit leaves HP 1 and a moment of invincibility, once a battle.
static func last_stand(u) -> bool:
	if not has(u,&"luckyCharm") or u.state_value("luckyCharmUsed")>0:return false
	u.set_state("luckyCharmUsed",1.0);u.current_hp=1.0
	u.invincible_remaining=maxf(u.invincible_remaining,ItemTuning.LUCKY_CHARM_INVINCIBLE);ItemEffects.proc(u,&"luckyCharm")
	return true
## A kill: 지휘 신호 (a summon's kill fills its summoner's gauge), 인화 (a burning enemy the bearer
## kills bursts).
static func on_kill(source,victim) -> void:
	if not is_instance_valid(source) or victim==null:return
	var lord=source.battle.find_actor(str(source.character_specific_state.get("summoner","")))
	if lord!=null and lord.alive and has(lord,&"summonScepter") and _ready(lord,"scepterReady"):
		lord.set_state("scepterReady",_now(lord)+ItemTuning.SCEPTER_COOLDOWN);lord.ultimate_gauge=minf(100,lord.ultimate_gauge+ItemTuning.SCEPTER_GAUGE);ItemEffects.proc(lord,&"summonScepter")
	if source.alive and has(source,&"gasolineCan") and victim.state_value("burnStacks")>0 and _ready(source,"gasolineReady"):
		source.set_state("gasolineReady",_now(source)+ItemTuning.GASOLINE_COOLDOWN);ItemEffects.proc(source,&"gasolineCan")
		var radius: float=ItemTuning.GASOLINE_RADIUS*source.combat_scale()
		CharacterAbility.area_damage(source,victim.position,radius,UnitStatTable.raw(source,&"gasoline_can"),40,{"dmg":&"gasoline_can","critical":false})
		for e in source.enemies(false):
			if e.alive and e.position.distance_to(victim.position)<=radius:ElementEffects.add_burn(source,e,ItemTuning.GASOLINE_BURN)
## Every frame for a bearer: 폭풍의 잔해 ticks, 축전 shields and refunds.
static func advance(u,stats: UnitCombatStats,dt: float) -> void:
	if u.character_specific_state.has("storms"):
		var left: Array=[]
		for storm in u.character_specific_state.storms:
			storm.life=float(storm.life)-dt;storm.tick=float(storm.tick)-dt
			if float(storm.tick)<=0:
				storm.tick=ItemTuning.CORE_STORM_EVERY
				CharacterAbility.area_damage(u,CharacterPersistence.vector(storm.at),ItemTuning.CORE_STORM_RADIUS*u.combat_scale(),UnitStatTable.raw(u,&"storm_core"),0,{"dmg":&"storm_core","critical":false})
			if float(storm.life)>0:left.append(storm)
		u.set_state("storms",left)
	if stats.has(&"shieldCapacitor"):
		u.set_state("capacitorClock",u.state_value("capacitorClock")+dt)
		if u.state_value("capacitorClock")>=ItemTuning.CAPACITOR_EVERY:
			u.set_state("capacitorClock",0.0);_shield(u,u.max_hp*ItemTuning.CAPACITOR_SHIELD,ItemTuning.CAPACITOR_TIME)
		if u.shield_hp>u.state_value("capacitorShield")+.5 and _ready(u,"capacitorReady"):
			u.set_state("capacitorReady",_now(u)+ItemTuning.CAPACITOR_COOLDOWN);u.ultimate_gauge=minf(100,u.ultimate_gauge+ItemTuning.CAPACITOR_GAUGE);ItemEffects.proc(u,&"shieldCapacitor")
		u.set_state("capacitorShield",u.shield_hp)
