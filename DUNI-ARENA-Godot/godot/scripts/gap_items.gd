class_name GapItems
extends RefCounted
## Battle effects of the 빈 빌드 채우기 아이템 (docs/item_plans/GAP_ITEMS_2026_12.md). Numbers in
## ItemTuning; ItemEffects and the ultimate controller call in here. Cooldowns are kept as the
## battle time an effect is ready again. Hits of one attack land in the same frame, so "one attack"
## is counted by the battle time.

static func has(u,effect: StringName) -> bool:return ItemEffects.has(u,effect)
static func _now(u) -> float:return u.battle.clock.elapsed
static func _ready(u,key: String) -> bool:return _now(u)>=u.state_value(key)

## Damage the bearer deals: 연속 명중, 파문, 갈고리, 응축.
static func outgoing(source,target,spec: Dictionary,direct: bool) -> float:
	var factor: float=1.0;var now: float=_now(source)
	if direct and has(source,&"bullseyeTip"):
		var armed: String=str(source.character_specific_state.get("bullseyeOn",""))
		if armed==target.actor_id() and now>source.state_value("bullseyeAt"):
			source.set_state("bullseyeOn","");source.set_state("bullseyeUsed",target.actor_id());source.set_state("bullseyeAt",now)
			ItemEffects.proc(source,&"bullseyeTip")
		if str(source.character_specific_state.get("bullseyeUsed",""))==target.actor_id() and is_equal_approx(source.state_value("bullseyeAt"),now):factor*=1+ItemTuning.BULLSEYE_DEALT
	if direct and has(source,&"rippleBell"):
		if source.state_value("rippleStacks")>0 and now>source.state_value("rippleAt"):
			source.set_state("rippleBonus",source.state_value("rippleStacks"));source.set_state("rippleUseAt",now);source.set_state("rippleStacks",0.0)
			ItemEffects.proc(source,&"rippleBell")
		if is_equal_approx(source.state_value("rippleUseAt"),now):factor*=1+source.state_value("rippleBonus")*ItemTuning.RIPPLE_STEP
	if has(source,&"bloodHook") and target.state_value("bleedStacks")>=ItemTuning.HOOK_BLEED:factor*=1+ItemTuning.HOOK_DEALT
	if spec.get("skill",&"")==&"ultimate" and source.state_value("condenseBonus")>0:factor*=1+source.state_value("condenseBonus")
	return factor
## Damage the bearer takes: 신중함 with 성향 견장, and an ally covered by a 엄호 bearer.
static func incoming(target) -> float:
	var factor: float=1.0
	if target.stance==CombatStance.CAUTIOUS and has(target,&"stanceEpaulet"):factor*=1-ItemTuning.EPAULET_CAUTIOUS
	for ally in target.battle.units:
		if ally!=target and ally.alive and ally.team==target.team and ally.stance==CombatStance.COVER and ally.cover_actor_id==target.actor_id() and has(ally,&"stanceEpaulet"):
			factor*=1-ItemTuning.EPAULET_COVER;break
	return factor
## 저돌적 with 성향 견장: attack speed.
static func attack_speed(u) -> float:
	return 1+ItemTuning.EPAULET_RUSH if u.stance==CombatStance.RUSH and has(u,&"stanceEpaulet") else 1.0

## The bearer hit an enemy with an attack (not item or status damage).
static func struck(source,target,spec: Dictionary,direct: bool) -> void:
	if not direct:return
	var tags: Array=spec.get("tags",[]);var now: float=_now(source)
	if &"projectile" in tags and has(source,&"bullseyeTip"):
		var n: float=source.state_value("bullseyeCount")+1 if str(source.character_specific_state.get("bullseyeLast",""))==target.actor_id() else 1.0
		source.set_state("bullseyeLast",target.actor_id())
		if n>=ItemTuning.BULLSEYE_HITS:n=0;source.set_state("bullseyeOn",target.actor_id());source.set_state("bullseyeAt",now)
		source.set_state("bullseyeCount",n)
	if &"explosion" in tags and has(source,&"shortFuse"):
		var hits: float=source.state_value("fuseHits")+1 if is_equal_approx(source.state_value("fuseAt"),now) else 1.0
		source.set_state("fuseAt",now);source.set_state("fuseHits",hits)
		if hits>=ItemTuning.FUSE_TARGETS and _ready(source,"fuseReady") and source.ultimate.gain(source,ItemTuning.FUSE_GAUGE)>0:
			source.set_state("fuseReady",now+ItemTuning.FUSE_COOLDOWN);ItemEffects.proc(source,&"shortFuse")
	if &"area" in tags and has(source,&"rippleBell"):
		if not is_equal_approx(source.state_value("rippleAt"),now):source.set_state("rippleStacks",0.0)
		source.set_state("rippleAt",now);source.set_state("rippleStacks",minf(ItemTuning.RIPPLE_MAX,source.state_value("rippleStacks")+1))
	if not target.alive:return
	if has(source,&"redHuntKnife") and target.state_value("bleedStacks")>=ItemTuning.BLOOD_BURST_STACKS:
		var key: String="bloodBurst:"+source.actor_id()
		if _ready(target,key):
			var stacks: float=target.state_value("bleedStacks")
			target.set_state(key,now+ItemTuning.BLOOD_BURST_COOLDOWN);target.set_state("bleedStacks",0.0);ItemEffects.proc(source,&"redHuntKnife")
			ItemEffects._hit(source,target,&"blood_burst",&"item_blood_burst",stacks*ItemTuning.BLOOD_BURST_DAMAGE,{"plain":true})
			if not target.alive:return
	if spec.get("skill",&"")==&"basic" and has(source,&"oilyGlove") and _ready(target,"oilyReady") and (target.combat_stats==null or target.combat_stats.rank!=&"boss") and WeaponDrop.holds_weapon(target) and not WeaponDrop.lost(target) and source.battle.rng.randf()<ItemTuning.OILY_CHANCE:
		if WeaponDrop.drop(target,source):target.set_state("oilyReady",now+ItemTuning.OILY_COOLDOWN);ItemEffects.proc(source,&"oilyGlove")
	if &"targeting" in tags and has(source,&"snareChain"):
		var key: String="snare:"+source.actor_id()
		if _ready(target,key):
			target.set_state(key,now+ItemTuning.SNARE_COOLDOWN);target.set_state("rootedUntil",maxf(target.state_value("rootedUntil"),now+ItemTuning.SNARE_TIME));ItemEffects.proc(source,&"snareChain")
## The bearer was hit by an enemy: 마력 흡수 turns part of a magic hit into a shield.
static func was_struck(target,out: DamageOutcome,spec: Dictionary) -> void:
	var taken: float=out.hp_damage+out.shield_absorbed
	if taken>0 and StringName(spec.get("kind",&"physical"))==&"magic" and has(target,&"runeCloak") and _ready(target,"runeReady") and target.alive:
		target.set_state("runeReady",_now(target)+ItemTuning.RUNE_COOLDOWN)
		target.shield_hp+=taken*ItemTuning.RUNE_SHIELD;target.shield_remaining=maxf(target.shield_remaining,ItemTuning.RUNE_SHIELD_TIME);ItemEffects.proc(target,&"runeCloak")
## An ultimate starts: 응축 sets its bonus from how long the gauge has stayed full.
static func on_cast(u) -> void:
	var bonus: float=0.0
	if has(u,&"condenseCore"):bonus=minf(ItemTuning.CONDENSE_MAX,floorf(u.state_value("ultReadyAge")/ItemTuning.CONDENSE_EVERY)*ItemTuning.CONDENSE_STEP)
	u.set_state("condenseBonus",bonus)
	if bonus>0:ItemEffects.proc(u,&"condenseCore")
