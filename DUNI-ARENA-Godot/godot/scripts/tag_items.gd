class_name TagItems
extends RefCounted
## Battle effects of the 희귀 태그 아이템 (docs/item_plans/TAG_ITEMS_2026_12.md). Numbers in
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

## Damage the bearer deals: 반격 태세 after an evade, 세 번째 주먹 on every third melee basic attack.
static func outgoing(source,spec: Dictionary,direct: bool) -> float:
	var factor: float=1.0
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
	return 1+ItemTuning.TRACK_MARK_TAKEN if target.state_value("trackMarkUntil")>_now(target) else 1.0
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
## The bearer was hit: 파편 반사 when its shield breaks, 수호의 가호 under half HP.
static func was_struck(target,out: DamageOutcome) -> void:
	if not target.alive:return
	if has(target,&"shardMirror") and out.shield_absorbed>0 and target.shield_hp<=0 and _ready(target,"shardReady"):
		target.set_state("shardReady",_now(target)+ItemTuning.SHARD_COOLDOWN);ItemEffects.proc(target,&"shardMirror")
		var amount: float=ItemTuning.SHARD_DAMAGE+target.max_hp*ItemTuning.SHARD_HP
		for e in target.enemies(false).filter(func(v):return v.alive and not v.unavailable() and v.position.distance_to(target.position)<=ItemTuning.SHARD_RADIUS*target.combat_scale()):
			ItemEffects._hit(target,e,&"shard_mirror",&"item_shard",amount,{"plain":true})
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
