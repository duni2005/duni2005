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
	return factor*Growth.outgoing(source,spec,direct)
## Damage the bearer takes: 신중함 with 성향 견장, an ally covered by a 엄호 bearer, 마력 장벽.
static func incoming(target,spec: Dictionary={}) -> float:
	var factor: float=1.0
	if target.state_value("manaWardUntil")>_now(target) and StringName(spec.get("kind",&"physical"))==&"magic":factor*=1-ItemTuning.FORTRESS_TAKEN
	if target.stance==CombatStance.CAUTIOUS and has(target,&"stanceEpaulet"):factor*=1-ItemTuning.EPAULET_CAUTIOUS
	for ally in target.battle.units:
		if ally!=target and ally.alive and ally.team==target.team and ally.stance==CombatStance.COVER and ally.cover_actor_id==target.actor_id() and has(ally,&"stanceEpaulet"):
			factor*=1-ItemTuning.EPAULET_COVER;break
	return factor
## 저돌적 with 성향 견장: attack speed.
static func attack_speed(u) -> float:
	var k: float=1+ItemTuning.EPAULET_RUSH if u.stance==CombatStance.RUSH and has(u,&"stanceEpaulet") else 1.0
	return k*(1+u.state_value("collectorStacks")*ItemTuning.COLLECTOR_STEP)*Growth.attack_speed(u)
## Attack %: 칼날 다듬기 (parries), 작전 개시 (after a turning point), 카드 공명 (cards played).
static func attack_factor(u) -> float:
	var k: float=(1+u.state_value("honeStacks")*ItemTuning.HONE_STEP)*(1+u.state_value("collectorStacks")*ItemTuning.COLLECTOR_STEP)
	if u.state_value("mapUntil")>_now(u):k*=1+ItemTuning.MAP_ATTACK
	return k*Growth.attack_factor(u)
## Move speed: 무거운 걸음 (defense into speed, the defense stays).
static func move_speed(u) -> float:
	return (1+heavy_step(u) if has(u,&"ironBoots") else 1.0)*Growth.move_speed(u)
static func heavy_step(u) -> float:return minf(ItemTuning.HEAVY_MAX,floorf(CombatRules.armor(u)/10.0)*ItemTuning.HEAVY_STEP)
## 갑옷 파괴: defense the target has lost.
static func armor_break(u) -> float:
	return u.state_value("armorBreak")*ItemTuning.BREAK_ARMOR if u.state_value("armorBreakUntil")>_now(u) else 0.0
## 피의 왕: a living bearer on the attacker's side doubles the bleed it adds.
static func bleed_factor(source) -> int:
	if not is_instance_valid(source) or source.battle==null:return 1
	for a in source.battle.units:
		if a.alive and a.team==source.team and has(a,&"bloodThrone"):return 2
	return 1
## 덩치: a bigger body is pushed less.
static func push_factor(u) -> float:return 1/(1+u.state_value("bulkBonus"))

## The bearer hit an enemy with an attack (not item or status damage).
static func struck(source,target,spec: Dictionary,direct: bool) -> void:
	if not direct:return
	Growth.struck(source,target,spec)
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
	if &"explosion" in tags and has(source,&"chainDetonator") and not (source.character_specific_state.has("detonateAt") and is_equal_approx(source.state_value("detonateAt"),now)):
		source.set_state("detonateAt",now);source.set_state("detonateStacks",minf(ItemTuning.DETONATE_MAX,source.state_value("detonateStacks")+1))
	if &"area" in tags and has(source,&"rippleBell"):
		if not is_equal_approx(source.state_value("rippleAt"),now):source.set_state("rippleStacks",0.0)
		source.set_state("rippleAt",now);source.set_state("rippleStacks",minf(ItemTuning.RIPPLE_MAX,source.state_value("rippleStacks")+1))
	if &"light" in tags and has(source,&"sunriseGrail") and not (source.character_specific_state.has("sunAt") and is_equal_approx(source.state_value("sunAt"),now)):
		source.set_state("sunAt",now);source.set_state("sunStacks",source.state_value("sunStacks")+1)
		if source.state_value("sunStacks")>=ItemTuning.SUNRISE_STACKS:_sunrise(source)
	if not target.alive:return
	if spec.get("skill",&"")==&"basic" and has(source,&"armorCrusher"):
		target.set_state("armorBreak",minf(ItemTuning.BREAK_MAX,target.state_value("armorBreak")+1 if target.state_value("armorBreakUntil")>now else 1.0));target.set_state("armorBreakUntil",now+ItemTuning.BREAK_TIME)
		ItemEffects.proc(source,&"armorCrusher")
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
		target.shield_hp+=CharacterAbility.shield_gain(target,taken*ItemTuning.RUNE_SHIELD,target);target.shield_remaining=maxf(target.shield_remaining,ItemTuning.RUNE_SHIELD_TIME);ItemEffects.proc(target,&"runeCloak")
## An ultimate starts: 응축 sets its bonus from how long the gauge has stayed full.
static func on_cast(u) -> void:
	var bonus: float=0.0
	if has(u,&"condenseCore"):bonus=minf(ItemTuning.CONDENSE_MAX,floorf(u.state_value("ultReadyAge")/ItemTuning.CONDENSE_EVERY)*ItemTuning.CONDENSE_STEP)
	u.set_state("condenseBonus",bonus)
	Growth.on_cast(u)
	if bonus>0:ItemEffects.proc(u,&"condenseCore")

## 일출: the bearer's light stacks are full: nearby allies heal, nearby enemies are blinded.
static func _sunrise(u) -> void:
	u.set_state("sunStacks",0.0);ItemEffects.proc(u,&"sunriseGrail");ItemEffects.fx(u,&"sunriseGrail",u.position)
	var r: float=ItemTuning.SUNRISE_RADIUS*u.combat_scale()
	for a in u.battle.units:
		if not a.alive or a.unavailable() or a.position.distance_to(u.position)>r:continue
		if a.team==u.team:CharacterAbility.restore_hp(a,a.max_hp*ItemTuning.SUNRISE_HEAL,u)
		else:a.set_state("blindTime",maxf(a.state_value("blindTime"),ItemTuning.SUNRISE_BLIND))
## Battle start: 덩치 grows the body by max HP.
static func on_battle_start(u,stats: UnitCombatStats) -> void:
	if stats.has(&"bulkBelt"):
		var bonus: float=minf(ItemTuning.BULK_MAX,floorf(u.max_hp/ItemTuning.BULK_HP)*ItemTuning.BULK_STEP)
		if bonus>0:ItemEffects._own(u).scale*=1+bonus;u.set_state("bulkBonus",bonus);ItemEffects.proc(u,&"bulkBelt")
	Growth.on_battle_start(u,stats)
## A parry or dodge: 칼날 다듬기 grows on a parry.
static func on_defended(u,parried: bool) -> void:
	if parried and has(u,&"parryHone") and u.state_value("honeStacks")<ItemTuning.HONE_MAX:
		u.set_state("honeStacks",u.state_value("honeStacks")+1);ItemEffects.proc(u,&"parryHone")
	if parried:Growth.on_parry(u)
## An evade: 잔상 stays where the bearer stood.
static func on_evaded(u) -> void:
	if not has(u,&"shadowPrints"):return
	var images: Array=u.character_specific_state.get("afterimages",[])
	Growth.on_evaded(u)
	if images.size()>=ItemTuning.AFTERIMAGE_MAX:return
	images.append({"p":CharacterPersistence.point(u.position),"t":ItemTuning.AFTERIMAGE_TIME,"f":u.facing});u.character_specific_state["afterimages"]=images
	ItemEffects.proc(u,&"shadowPrints")
## Every frame: 잔상 slashes, 마력 장벽 pulses.
static func advance(u,stats: UnitCombatStats,dt: float) -> void:
	Growth.advance(u,stats,dt)
	if stats.has(&"shadowPrints") and u.character_specific_state.has("afterimages"):
		var left: Array=[]
		for img in u.character_specific_state["afterimages"]:
			img.t=float(img.t)-dt
			var at: Vector2=CharacterPersistence.vector(img.p);var best=null
			if float(img.t)<ItemTuning.AFTERIMAGE_TIME-ItemTuning.AFTERIMAGE_DELAY:
				for e in u.enemies(false):
					if e.alive and not e.unavailable() and e.position.distance_to(at)<=ItemTuning.AFTERIMAGE_RANGE*u.combat_scale() and (best==null or e.position.distance_to(at)<best.position.distance_to(at)):best=e
			if best!=null:
				ItemEffects.fx(u,&"shadowPrints",at,{"to":CharacterPersistence.point(best.position)})
				ItemEffects._hit(u,best,&"afterimage",&"item_afterimage",UnitStatTable.raw(u,&"afterimage"))
			elif float(img.t)>0:left.append(img)
		u.character_specific_state["afterimages"]=left
	if stats.has(&"manaFortress") and _now(u)>=u.state_value("fortressNext"):
		u.set_state("fortressNext",_now(u)+ItemTuning.FORTRESS_EVERY);ItemEffects.proc(u,&"manaFortress");ItemEffects.fx(u,&"manaFortress",u.position)
		for a in u.battle.units:
			if a.alive and a.team==u.team and a.position.distance_to(u.position)<=ItemTuning.FORTRESS_RADIUS*u.combat_scale():a.set_state("manaWardUntil",_now(u)+ItemTuning.FORTRESS_TIME)
## An active strategy card of `team` was played: 카드 공명.
static func on_card(battle,team: int) -> void:
	for u in battle.units:
		if u.alive and u.original_team==team and has(u,&"cardCollector") and u.state_value("collectorStacks")<ItemTuning.COLLECTOR_MAX:
			u.set_state("collectorStacks",u.state_value("collectorStacks")+1);ItemEffects.proc(u,&"cardCollector")
## A turning point of `team` ended after `cards` cards: 작전 개시.
static func after_turning(battle,team: int,cards: int) -> void:
	for u in battle.units:
		if u.original_team==team and u.state_value("detonateStacks")>0:u.set_state("detonateStacks",0.0)
		if u.alive and u.original_team==team and has(u,&"battleMap"):
			u.set_state("mapUntil",battle.clock.elapsed+(ItemTuning.MAP_LONG if cards>=ItemTuning.MAP_CARDS else ItemTuning.MAP_TIME));ItemEffects.proc(u,&"battleMap")
## 카드 수집가의 책: passive strategy cards do nothing to the bearer.
static func passive_immune(u) -> bool:return has(u,&"cardCollector")
## 피의 왕좌: the bearer cannot be healed.
static func no_heal(u) -> bool:return has(u,&"bloodThrone")
