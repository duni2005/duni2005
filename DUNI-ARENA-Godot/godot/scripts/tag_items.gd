class_name TagItems
extends RefCounted
## Battle effects of the 희귀 · 영웅 · 전설 태그 아이템 (docs/item_plans/TAG_ITEMS_2026_12.md). Numbers in
## ItemTuning; ItemEffects, the damage resolver and the battle call in here. Cooldowns are kept as
## the battle time an effect is ready again.

static func has(u,effect: StringName) -> bool:return ItemEffects.has(u,effect)
static func _now(u) -> float:return u.battle.clock.elapsed
static func _ready(u,key: String) -> bool:return _now(u)>=u.state_value(key)
static func _shield(u,amount: float,time: float) -> void:
	u.shield_hp+=CharacterAbility.shield_gain(u,amount,u);u.shield_remaining=maxf(u.shield_remaining,time)

## Battle start: 수호의 부적 shields at once and arms its second shield.
static func on_battle_start(u,stats: UnitCombatStats) -> void:
	if stats.has(&"guardCharm"):
		_shield(u,u.max_hp*ItemTuning.GUARD_CHARM_SHIELD,ItemTuning.GUARD_CHARM_TIME);u.set_state("guardCharmReady",1.0);ItemEffects.proc(u,&"guardCharm")
	# 원소 융합석 [융합]: every element gets the highest element's points.
	if stats.has(&"fusionStone"):
		var own: UnitCombatStats=ItemEffects._own(u);var top: float=0
		for e in UnitStatTable.ELEMENTS:top=maxf(top,float(own.flat.get(e,0)))
		for e in UnitStatTable.ELEMENTS:own.flat[e]=top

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
	if &"targeting" in spec.get("tags",[]) and has(source,&"executionerScope") and ItemEffects.elite(target) and target.current_hp<=target.max_hp*ItemTuning.EXECUTE_HP:factor*=1+ItemTuning.EXECUTE_ELITE
	if &"melee" in spec.get("tags",[]) and has(source,&"warGodArmor") and source.current_hp<=source.max_hp*ItemTuning.WAR_GOD_HP:factor*=1+ItemTuning.WAR_GOD_DEALT
	if &"area" in spec.get("tags",[]) and has(source,&"cursedTarget"):factor*=ItemTuning.CURSED_TARGET_AREA
	if direct and &"melee" in spec.get("tags",[]) and has(source,&"bareOath") and crush(target)>=ItemTuning.CRUSH_MAX:factor*=ItemTuning.CRUSH_BURST
	if direct and has(source,&"shadowStep") and source.state_value("counterStance")>0:
		source.set_state("counterStance",0.0);factor*=1+ItemTuning.SHADOW_STEP_DEALT;ItemEffects.proc(source,&"shadowStep")
	if direct and has(source,&"brawlerGauntlet") and spec.get("skill",&"")==&"basic" and &"melee" in spec.get("tags",[]):
		# Counted once per attack; every hit of the third attack gets the bonus.
		var n: int=BuildItems._count(source,"thirdFist")
		if n>0:source.set_state("thirdFistOn",1.0 if n%ItemTuning.THIRD_FIST_EVERY==0 else 0.0)
		if source.state_value("thirdFistOn")>0:factor*=1+ItemTuning.THIRD_FIST_DEALT;ItemEffects.proc(source,&"brawlerGauntlet")
	return factor
## Damage the target takes: 추적 표식, 분쇄 (melee).
static func incoming(target,spec: Dictionary={}) -> float:
	var factor: float=1+ItemTuning.TRACK_MARK_TAKEN if target.state_value("trackMarkUntil")>_now(target) else 1.0
	if &"melee" in spec.get("tags",[]):factor*=1+crush(target)*ItemTuning.CRUSH_TAKEN
	if target.shield_hp>0 and has(target,&"crystalShield"):factor*=ItemTuning.CRYSTAL_TAKEN
	return factor
## Attack speed: 행운의 리듬, 수정 결계 after its shield breaks, 끓는 피 stacks.
static func attack_speed(u) -> float:
	var k: float=1.0
	if has(u,&"goldenHorseshoe"):k*=1+floorf(u.combat_stats.luck/10.0)*ItemTuning.GOLD_SHOE_SPEED
	if u.state_value("crystalUntil")>_now(u):k*=1+ItemTuning.CRYSTAL_SPEED
	return k*(1+u.state_value("chainStacks")*ItemTuning.CHAIN_SPEED)
## 맨손의 서약 [분쇄]: the stacks on an enemy (they fade CRUSH_TIME after the last).
static func crush(u) -> float:return u.state_value("crushStacks") if u.state_value("crushUntil")>_now(u) else 0.0
## 저주받은 과녁 [저주의 과녁]: its targeting points count on every attack.
static func extra_points(source,spec: Dictionary) -> float:
	if not is_instance_valid(source) or &"targeting" in spec.get("tags",[]) or not has(source,&"cursedTarget"):return 0.0
	return float(source.combat_stats.flat.get(&"targeting",0))
## 소환의 문 [두 번째 문]: a summon comes with a second one at GATE_SHARE ({} for none).
static func second_summon(source,at: Vector2,stats: UnitCombatStats,state: Dictionary) -> Dictionary:
	if not state.has("summoner") or state.has("gateCopy") or state.has("soulBound") or stats==null or not has(source,&"summonGate"):return {}
	var twin: UnitCombatStats=stats.copy();twin.max_hp*=ItemTuning.GATE_SHARE;twin.physical_damage*=ItemTuning.GATE_SHARE;twin.magic_damage*=ItemTuning.GATE_SHARE
	ItemEffects.proc(source,&"summonGate")
	return {"source":source,"at":at+Vector2.from_angle(source.battle.rng.randf()*TAU)*30*source.combat_scale(),"stats":twin,"state":state.merged({"gateCopy":1.0})}
## 수정 심장 [수정화]: healing becomes a lasting shield. The shield gained.
static func crystallize(u,heal: float) -> float:
	var gain: float=minf(heal*ItemTuning.CRYSTAL_HEART_SHIELD,u.max_hp*ItemTuning.CRYSTAL_HEART_CAP-u.shield_hp)
	if gain<=0:return 0.0
	u.shield_hp+=gain;u.shield_remaining=maxf(u.shield_remaining,ItemTuning.LASTING_SHIELD);ItemEffects.proc(u,&"crystalHeart")
	return gain
## 무한 탄창 [과부하 사격]: an ultimate opens the double-shot window.
static func after_ultimate(u) -> void:
	if has(u,&"infiniteMag"):u.set_state("overloadUntil",_now(u)+ItemTuning.OVERLOAD_TIME);ItemEffects.proc(u,&"infiniteMag")
## Chance a hit is ignored by 회피 (어둠 속으로 adds PITCH_EVASION for a while).
static func ignore_chance(u) -> float:
	var e: float=maxf(0,UnitStatTable.evasion(u.combat_stats)+(ItemTuning.PITCH_EVASION if u.state_value("pitchUntil")>_now(u) else 0.0)+Growth.evasion(u))
	return lucky(u,e/(e+UnitStatTable.EVASION_SCALE))
## 일곱 잎 클로버 [행운의 여신]: a chance rolled twice, the better kept.
static func lucky(u,chance: float) -> float:
	return 1-(1-clampf(chance,0,1))*(1-clampf(chance,0,1)) if is_instance_valid(u) and has(u,&"sevenClover") else chance
static func roll(u,rng: RandomNumberGenerator,chance: float) -> bool:return rng.randf()<lucky(u,chance)
## 유령 걸음: the next attack after an evade is a sure critical hit (spent by it).
static func sure_crit(source) -> bool:
	if source.state_value("ghostCrit")<=0:return false
	source.set_state("ghostCrit",0.0);return true
## 불멸: no stun while the bearer has a shield.
static func stun_immune(u) -> bool:return u.shield_hp>0 and has(u,&"immortalBulwark")
## 행운의 편자: critical chance from luck.
static func crit(u) -> float:
	if not has(u,&"luckyHorseshoe"):return 0.0
	return floorf(u.combat_stats.luck/10.0)*ItemTuning.HORSESHOE_CRIT
## 추적자의 낙인: its targeting attacks are never ignored by 회피.
static func sure_hit(source,spec: Dictionary) -> bool:
	return is_instance_valid(source) and &"targeting" in spec.get("tags",[]) and has(source,&"trackerBrand")

## The bearer hit an enemy (not with item or status damage).
static func struck(source,target,spec: Dictionary,attack: bool,out: DamageOutcome=null,options: Dictionary={}) -> void:
	if not attack:return
	var tags: Array=spec.get("tags",[]);var key: StringName=StringName(spec.get("key",&""))
	var dealt: float=out.hp_damage+out.shield_absorbed if out!=null else 0.0
	if out!=null:_legend_struck(source,target,spec,tags,key,dealt,out,options)
	if not target.alive:return
	# 분쇄: a hit at full stacks spends them; otherwise one stack per attack.
	if &"melee" in tags and has(source,&"bareOath") and not options.get("duplicate",false):
		if crush(target)>=ItemTuning.CRUSH_MAX:target.set_state("crushStacks",0.0);ItemEffects.proc(source,&"bareOath")
		elif BuildItems._count(source,"crushHit")>0:target.set_state("crushStacks",crush(target)+1);target.set_state("crushUntil",_now(source)+ItemTuning.CRUSH_TIME)
	if &"targeting" in tags and has(source,&"trackArrow") and _ready(source,"trackReady"):
		source.set_state("trackReady",_now(source)+ItemTuning.TRACK_MARK_COOLDOWN);target.set_state("trackMarkUntil",_now(source)+ItemTuning.TRACK_MARK_TIME)
		ItemEffects.proc(source,&"trackArrow")
	if &"vortex" in tags and has(source,&"spinBlade"):
		var wind_key: String="bladeWind:"+source.actor_id()
		if _ready(target,wind_key):target.set_state(wind_key,_now(source)+ItemTuning.BLADE_WIND_COOLDOWN);ElementEffects.add_bleed(target,ItemTuning.BLADE_WIND_BLEED);ItemEffects.proc(source,&"spinBlade")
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
static func on_evaded(u,attacker=null) -> void:
	if not is_instance_valid(u) or not u.alive:return
	# 그림자 쌍둥이 [그림자 반격]: the bearer's basic attack at TWIN_SHARE on the attacker.
	if has(u,&"shadowTwin") and is_instance_valid(attacker) and attacker.alive and attacker.team!=u.team and _ready(u,"twinReady"):
		u.set_state("twinReady",_now(u)+ItemTuning.SHADOW_TWIN_COOLDOWN);ItemEffects.proc(u,&"shadowTwin")
		u.battle.damage_resolver.resolve(u,attacker,UnitStatTable.raw(u,&"basic")*ItemTuning.SHADOW_TWIN_SHARE,{"dmg":&"basic","duplicate":true,"attack_token":"twin:%s:%d"%[u.actor_id(),int(_now(u)*1000)]})
	if has(u,&"shadowStep") and _ready(u,"shadowReady"):
		u.set_state("shadowReady",_now(u)+ItemTuning.SHADOW_STEP_COOLDOWN);u.set_state("counterStance",1.0)
	if has(u,&"ghostCloak") and _ready(u,"ghostReady"):
		u.set_state("ghostReady",_now(u)+ItemTuning.GHOST_COOLDOWN);u.set_state("ghostCrit",1.0);u.ultimate_gauge=minf(100,u.ultimate_gauge+ItemTuning.GHOST_GAUGE);ItemEffects.proc(u,&"ghostCloak")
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
	if source.alive and has(source,&"voidCore"):
		var storms: Array=source.character_specific_state.get("voidStorms",[])
		storms.append({"at":CharacterPersistence.point(victim.position),"life":ItemTuning.VOID_STORM_TIME,"tick":0.0})
		source.set_state("voidStorms",storms.slice(maxi(0,storms.size()-ItemTuning.VOID_STORM_MAX)));ItemEffects.proc(source,&"voidCore")
	if source.alive and has(source,&"gasolineCan") and victim.state_value("burnStacks")>0 and _ready(source,"gasolineReady"):
		source.set_state("gasolineReady",_now(source)+ItemTuning.GASOLINE_COOLDOWN);ItemEffects.proc(source,&"gasolineCan")
		var radius: float=ItemTuning.GASOLINE_RADIUS*source.combat_scale()
		CharacterAbility.area_damage(source,victim.position,radius,UnitStatTable.raw(source,&"gasoline_can"),40,{"dmg":&"gasoline_can","critical":false})
		for e in source.enemies(false):
			if e.alive and e.position.distance_to(victim.position)<=radius:ElementEffects.add_burn(source,e,ItemTuning.GASOLINE_BURN)
## Every frame for a bearer: 폭풍의 잔해 ticks, 축전 shields and refunds.
static func advance(u,stats: UnitCombatStats,dt: float) -> void:
	_advance_legend(u,stats,dt)
	_storms(u,"storms",&"storm_core",ItemTuning.CORE_STORM_EVERY,ItemTuning.CORE_STORM_RADIUS,dt)
	_storms(u,"voidStorms",&"void_core",ItemTuning.VOID_STORM_EVERY,ItemTuning.VOID_STORM_RADIUS,dt)
	# 보호막 변환기 [변환]: every shield gained counts CONVERTER_SHIELD times and stays.
	if stats.has(&"shieldConverter"):
		var last: float=u.state_value("convertShield")
		if u.shield_hp>last+.5:u.shield_hp+=(u.shield_hp-last)*(ItemTuning.CONVERTER_SHIELD-1);ItemEffects.proc(u,&"shieldConverter")
		if u.shield_hp>0:u.shield_remaining=maxf(u.shield_remaining,ItemTuning.LASTING_SHIELD)
		u.set_state("convertShield",u.shield_hp)
	if stats.has(&"shieldCapacitor"):
		u.set_state("capacitorClock",u.state_value("capacitorClock")+dt)
		if u.state_value("capacitorClock")>=ItemTuning.CAPACITOR_EVERY:
			u.set_state("capacitorClock",0.0);_shield(u,u.max_hp*ItemTuning.CAPACITOR_SHIELD,ItemTuning.CAPACITOR_TIME)
		if u.shield_hp>u.state_value("capacitorShield")+.5 and _ready(u,"capacitorReady"):
			u.set_state("capacitorReady",_now(u)+ItemTuning.CAPACITOR_COOLDOWN);u.ultimate_gauge=minf(100,u.ultimate_gauge+ItemTuning.CAPACITOR_GAUGE);ItemEffects.proc(u,&"shieldCapacitor")
		u.set_state("capacitorShield",u.shield_hp)
## Storms left on the map: each ticks `key` damage every `every` seconds until its life runs out.
static func _storms(u,list: String,key: StringName,every: float,radius: float,dt: float) -> void:
	if not u.character_specific_state.has(list):return
	var left: Array=[]
	for storm in u.character_specific_state[list]:
		storm.life=float(storm.life)-dt;storm.tick=float(storm.tick)-dt
		if float(storm.tick)<=0:
			storm.tick=every
			CharacterAbility.area_damage(u,CharacterPersistence.vector(storm.at),radius*u.combat_scale(),UnitStatTable.raw(u,key),0,{"dmg":key,"critical":false})
		if float(storm.life)>0:left.append(storm)
	u.set_state(list,left)
## The same attack once more on the same target after `delay`: its options (tags, effects,
## debuffs) as they were, at `share` of its raw damage. Its own hit does not repeat again.
static func _again(source,target,options: Dictionary,amount: float,delay: float,item: StringName) -> void:
	var again: Dictionary=options.duplicate();again["duplicate"]=true;again.erase("attack_origin");again.erase("angle")
	again["attack_token"]="%s:%s"%[str(options.get("attack_token","")),item]
	var shots: Array=source.character_specific_state.get("duplicateShots",[])
	shots.append({"t":delay,"target":target.actor_id(),"amount":amount,"options":again,"item":String(item)});source.set_state("duplicateShots",shots)
## The 전설 items' on-hit effects (they need the damage dealt; some act on a kill).
static func _legend_struck(source,target,spec: Dictionary,tags: Array,key: StringName,dealt: float,out: DamageOutcome,options: Dictionary) -> void:
	var now: float=_now(source)
	# 처형 선고: a targeting hit that leaves a normal enemy at EXECUTE_HP or less finishes it.
	if &"targeting" in tags and has(source,&"executionerScope") and target.alive and not ItemEffects.elite(target) and target.current_hp<=target.max_hp*ItemTuning.EXECUTE_HP:
		ItemEffects.proc(source,&"executionerScope");source.ultimate_gauge=minf(100,source.ultimate_gauge+ItemTuning.EXECUTE_GAUGE)
		ItemEffects._hit(source,target,&"execution",&"item_execute",ceilf(target.current_hp+target.shield_hp),{"fixed":true})
	if &"melee" in tags and has(source,&"warGodArmor") and dealt>0 and _ready(source,"warGodReady"):
		source.set_state("warGodReady",now+ItemTuning.WAR_GOD_COOLDOWN);CharacterAbility.restore_hp(source,dealt*ItemTuning.WAR_GOD_LEECH,source)
	# 해일: every TIDE_HITS vortex hits (the wave's own hits count too, the cooldown keeps it apart).
	if &"vortex" in tags and has(source,&"tidalTrident"):
		source.set_state("tideHits",source.state_value("tideHits")+1)
		if source.state_value("tideHits")>=ItemTuning.TIDE_HITS and _ready(source,"tideReady"):
			source.set_state("tideHits",0.0);source.set_state("tideReady",now+ItemTuning.TIDE_COOLDOWN);ItemEffects.proc(source,&"tidalTrident")
			CharacterAbility.area_damage(source,source.position,ItemTuning.TIDE_RADIUS*source.combat_scale(),UnitStatTable.raw(source,&"tidal_trident"),ItemTuning.TIDE_PUSH,{"dmg":&"tidal_trident","critical":false})
	# 복제 탄: a projectile basic attack hits the same target again (once per attack).
	var basic: bool=spec.get("skill",&"")==&"basic" and dealt>0 and not options.get("duplicate",false) and target.alive
	if basic and &"projectile" in tags and has(source,&"duplicator") and BuildItems._count(source,"duplicateShot")>0:
		_again(source,target,options,out.attempted_damage*ItemTuning.DUPLICATE_SHARE,ItemTuning.DUPLICATE_DELAY,&"duplicator")
	# 과부하 사격: after an ultimate, every basic attack hits once more for a while.
	if basic and source.state_value("overloadUntil")>now and has(source,&"infiniteMag") and BuildItems._count(source,"overloadShot")>0:
		_again(source,target,options,out.attempted_damage*ItemTuning.OVERLOAD_SHARE,ItemTuning.OVERLOAD_DELAY,&"infiniteMag")
	# 별빛 낙하: one area attack hitting CANDLE_TARGETS enemies drops a star on their middle.
	if &"area" in tags and has(source,&"starCandle") and key!=&"star_candle":
		if now-source.state_value("candleAt")>.12:source.set_state("candleHit",[])
		source.set_state("candleAt",now)
		var hit: Array=source.character_specific_state.get("candleHit",[])
		if not target.actor_id() in hit:hit.append(target.actor_id());source.set_state("candleHit",hit)
		if hit.size()>=ItemTuning.CANDLE_TARGETS and _ready(source,"candleReady"):
			source.set_state("candleReady",now+ItemTuning.CANDLE_COOLDOWN);ItemEffects.proc(source,&"starCandle")
			var middle:=Vector2.ZERO;var n: int=0
			for id in hit:
				var e=source.battle.find_actor(id)
				if e!=null:middle+=e.position;n+=1
			if n>0:CharacterAbility.area_damage(source,middle/n,ItemTuning.CANDLE_RADIUS*source.combat_scale(),UnitStatTable.raw(source,&"star_candle"),0,{"dmg":&"star_candle","critical":false})
	# 연쇄 폭발: an explosion that kills explodes again where the enemy fell (not from itself).
	if &"explosion" in tags and has(source,&"chainBomb") and not target.alive and key!=&"chain_bomb" and dealt>0:
		ItemEffects.proc(source,&"chainBomb")
		CharacterAbility.area_damage(source,target.position,ItemTuning.CHAIN_BOMB_RADIUS*source.combat_scale(),dealt*ItemTuning.CHAIN_BOMB_SHARE,30,{"dmg":&"chain_bomb","critical":false,"fixed":true})
## 끝나지 않는 계약: a fallen summon of a bearer comes back after SOUL_BOND_DELAY, once.
static func on_death(victim) -> void:
	var lord=victim.battle.find_actor(str(victim.character_specific_state.get("summoner","")))
	if lord==null or not lord.alive or not has(lord,&"soulBondRing") or victim.state_value("soulBound")>0 or victim.combat_stats==null:return
	var back: Array=lord.character_specific_state.get("soulRebinds",[])
	back.append({"t":ItemTuning.SOUL_BOND_DELAY,"stats":victim.combat_stats.copy(),"data":victim.data});lord.set_state("soulRebinds",back)
static func _advance_legend(u,stats: UnitCombatStats,dt: float) -> void:
	if u.character_specific_state.has("duplicateShots"):
		var left: Array=[]
		for shot in u.character_specific_state.duplicateShots:
			shot.t=float(shot.t)-dt
			if float(shot.t)>0:left.append(shot);continue
			var target=u.battle.find_actor(str(shot.target))
			if target!=null and target.alive:u.battle.damage_resolver.resolve(u,target,float(shot.amount),shot.options);ItemEffects.proc(u,StringName(shot.item))
		u.set_state("duplicateShots",left)
	if u.character_specific_state.has("soulRebinds"):
		var wait: Array=[]
		for row in u.character_specific_state.soulRebinds:
			row.t=float(row.t)-dt
			if float(row.t)>0:wait.append(row);continue
			var again: UnitCombatStats=row.stats.copy();again.physical_damage*=1+ItemTuning.SOUL_BOND_DEALT;again.magic_damage*=1+ItemTuning.SOUL_BOND_DEALT
			u.battle.queue_spawn(u,u.position+Vector2.from_angle(u.battle.rng.randf()*TAU)*55*u.combat_scale(),again,{"summoner":u.actor_id(),"soulBound":1.0},Vector2.ZERO,row.data)
			ItemEffects.proc(u,&"soulBondRing")
		u.set_state("soulRebinds",wait)
	if stats.has(&"immortalBulwark"):
		if u.shield_hp>0 and u.stun_remaining>0:u.stun_remaining=0
		u.set_state("bulwarkClock",u.state_value("bulwarkClock")+dt)
		if u.state_value("bulwarkClock")>=ItemTuning.BULWARK_EVERY:
			u.set_state("bulwarkClock",0.0)
			var cap: float=u.max_hp*ItemTuning.BULWARK_CAP
			if u.shield_hp<cap:u.shield_hp=minf(cap,u.shield_hp+CharacterAbility.shield_gain(u,u.max_hp*ItemTuning.BULWARK_SHIELD,u));ItemEffects.proc(u,&"immortalBulwark")
		# Its shield does not fade: it is topped up before it runs out.
		if u.shield_hp>0:u.shield_remaining=maxf(u.shield_remaining,ItemTuning.BULWARK_EVERY+1)
