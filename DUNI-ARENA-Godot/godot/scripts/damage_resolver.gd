class_name DamageResolver
extends RefCounted
## Phase 7 common pipeline and explicit Phase 1–6 golden-comparison pipeline.
## General: crit -> parry -> invincible/evade -> armor/reduction ->
## unique defense -> shield -> HP -> impact -> death/counter. Collision is separate.
## Rules emit outcomes/events; drawing belongs to the debug presentation.
## MIGRATION_NOTE: only additional armor reduces general damage; base defense
## contributes to parry strength. This preserves the web's current behavior.
## Full-character battles (tower, custom) use the stat system instead: each hit names a damage
## instance ("dmg", optionally "dmg_type") in UnitStatTable, which gives its kind and tags; the
## raw value is scaled by attack %, the summed tag bonuses, element %, critical damage and
## ultimate damage, then mitigated by defense + physical/magic defense. Reflected and shared
## damage keeps the original kind but only gets mitigated.

signal damage_applied(source, target, amount: float, critical: bool)
signal damage_resolved(source, target, outcome: DamageOutcome)

const CRITICAL_MULTIPLIER: float = 1.5
var battle
var rng: RandomNumberGenerator

func _init(owner, random_source: RandomNumberGenerator) -> void:
	battle = owner
	rng = random_source

func apply(source, target, raw_damage: float) -> float:
	# Preserve the Phase 1 numeric API and existing signal's actual-HP-loss meaning.
	return resolve(source, target, raw_damage).hp_damage

func resolve(source, target, raw_damage: float, options: Dictionary = {}) -> DamageOutcome:
	if battle.common_combat_enabled: return resolve_common(source, target, raw_damage, options)
	return resolve_minimal(source, target, raw_damage)

func resolve_minimal(source, target, raw_damage: float) -> DamageOutcome:
	var outcome := DamageOutcome.new()
	if not battle.started or battle.finished or battle.clock.is_turning_paused() or not is_instance_valid(source) or not is_instance_valid(target):
		return outcome
	if not target.alive or source.team == target.team or not is_finite(raw_damage) or raw_damage <= 0.0:
		return outcome
	# Released arrows may hit after the shooter dies (same behavior as the web).
	outcome.accepted = true
	outcome.attempted_damage = raw_damage
	outcome.critical = rng.randf() < clampf(source.data.critical_chance+EquipmentCombatEffects.crit(source)+(source.ability.critical_bonus(source,target) if battle.full_characters_enabled else 0),0,1)
	outcome.resolved_damage = roundf(raw_damage * (CRITICAL_MULTIPLIER if outcome.critical else 1.0)*EquipmentCombatEffects.damage_factor(source,{}))
	outcome.shield_absorbed = StrategyEffects.absorb(target, outcome.resolved_damage)
	outcome.hp_damage = target.receive_damage(outcome.resolved_damage - outcome.shield_absorbed, source)
	battle.stats.damage(source, target, outcome.hp_damage + outcome.shield_absorbed)
	if outcome.hp_damage > 0.0:
		damage_applied.emit(source, target, outcome.hp_damage, outcome.critical)
	damage_resolved.emit(source, target, outcome)
	return outcome

func complete(source, target, outcome: DamageOutcome) -> DamageOutcome:
	if battle.full_characters_enabled and not outcome.ignored and (outcome.avoided or outcome.parried):StanceRules.grant_counter(target, source);ItemEffects.on_defended(target,outcome.parried)
	if battle.full_characters_enabled and outcome.avoided and not outcome.invulnerable:TagItems.on_evaded(target,source);GapItems.on_evaded(target)
	if outcome.hp_damage > 0: damage_applied.emit(source, target, outcome.hp_damage, outcome.critical)
	damage_resolved.emit(source, target, outcome)
	return outcome

func resolve_common(source, target, raw_damage: float, options: Dictionary) -> DamageOutcome:
	var out := DamageOutcome.new()
	var status: bool = StringName(options.get("status", &"")) != &""
	out.ultimate = not status and (options.get("ultimate", false) or (battle.ultimate_actor != null and battle.ultimate_actor == source))
	out.status = StringName(options.get("status", &""))
	var collision: bool = options.get("collision", false)
	if not battle.started or battle.finished or battle.clock.is_turning_paused() or not is_instance_valid(target) or not target.alive or not is_finite(raw_damage) or raw_damage <= 0: return out
	if not collision and (battle.run_end_requested or not is_instance_valid(source) or source.team == target.team and not options.get("ignore_team", false)): return out
	if battle.full_characters_enabled and CharacterLifecycle.protected(target):return out
	out.accepted = true
	out.attempted_damage = raw_damage
	var damage: float = raw_damage
	var recoil: bool = options.get("parry_recoil", false) or options.get("clash_recoil", false) or options.get("mirror_shard",false)
	# Element status damage (burn, poison, erosion, chain jumps) cannot be parried or dodged.
	var transcend: bool=options.get("transcendent",false) or status
	var duel_result: bool=options.get("duel_result",false)
	var full: bool=battle.full_characters_enabled
	var spec_type: int=int(options.get("dmg_type",UnitStatTable.spec_type(source,StringName(options.get("dmg",&"basic"))) if is_instance_valid(source) else -1))
	var spec: Dictionary=UnitStatTable.spec(spec_type,StringName(options.get("dmg",&"basic"))) if full else {}
	if full and is_instance_valid(source):spec=CharacterCombat.saint_spec(source,ItemEffects.adjust_spec(source,spec,target,options))
	if full and is_instance_valid(source) and not status and &"melee" in spec.get("tags",[]):CharacterCombat.melee_used(source,options)
	var kind: StringName=spec.get("kind",&"physical")
	var plain: bool=recoil or options.get("mirror_raw",false) or options.get("plain",false)
	if not collision:
		var chance: float=(EquipmentCombatEffects.crit(source)+source.ability.critical_bonus(source,target)+SynergyCatalog.crit_chance(source)+TagItems.crit(source)) if full else source.data.critical_chance+EquipmentCombatEffects.crit(source)
		# 반격의 방패: an armed sure critical is spent by the next attack.
		# 포병: one critical roll for the whole shell, made when it was fired.
		if options.has("force_crit"):out.critical=bool(options.force_crit)
		else:out.critical = options.get("critical", true) and ((full and not status and ItemEffects.sure_crit(source,options,target)) or rng.randf() < TagItems.lucky(source,clampf(chance,0,1)))
		if not full:damage *= (CRITICAL_MULTIPLIER if out.critical else 1.0)*EquipmentCombatEffects.damage_factor(source,options)
		elif not plain:
			var stats: UnitCombatStats=source.combat_stats
			# 정수 스텟: the unit's own points plus its side's synergies and trait cards.
			var side: Vector2=SynergyCatalog.flat_points(source,spec)
			damage*=UnitStatTable.flat_factor(stats,spec_type,spec,UnitStatTable.flat_points(stats,spec)+side.x+TagItems.extra_points(source,spec),side.y)
			damage*=CombatRules.attack_factor(source)*SynergyCatalog.damage_factor(source,spec)
			if out.critical:damage*=(stats.crit_damage if stats!=null else UnitStatTable.CRIT_DAMAGE)+ElementEffects.crit_taken(target)+Growth.crit_damage(source)
			if out.ultimate or spec.skill==&"ultimate":out.ultimate=true;damage*=stats.ult_damage if stats!=null else 1.0
			if not status:damage*=StanceRules.spend_counter(source)
	if battle.full_characters_enabled:
		if not collision and options.get("critical",true):damage*=CharacterCombat.champion_factor(source)
		if source!=null and not collision:
			damage*=.7 if source.cosmic_marked else 1
			damage*=ElementEffects.outgoing(source,target,spec,options)*source.ability.outgoing_factor(source,target,options)
			# 원소 공명 (passive card): an ally sharing its element with another deployed ally.
			damage*=BattlePassives.outgoing(source)
			if not status and not recoil:damage*=ItemEffects.outgoing(source,target,options,spec)
			if not options.get("mirror_shard",false):damage*=target.ability.incoming_factor(target,source,options)*ItemEffects.incoming(target,spec)
			# 약점: the element a unit is weak to hurts it more.
			damage*=CharacterCatalog.weakness_factor(target,spec.get("tags",[]))
			if not recoil and not options.get("mirror_raw",false) and not duel_result and source.state_value("paladinBlessingTime")>0:damage*=1.3
		var interception: Dictionary=CharacterCombat.intercept(target,source,damage,options)
		if not interception.is_empty():out.reflected_damage=interception.get("reflected",0);return complete(source,target,out)
	var power: float = options.get("attack_power", damage)
	if not collision and not recoil and not transcend and target.parry.try_block(target, source, power, options.get("attack_token")):
		out.parried = true
		return complete(source, target, out)
	var reducing: bool = not recoil and not collision and not status and target.stun_remaining <= 0 and target.parry_remaining > 0
	var origin: Vector2 = options.get("attack_origin", source.position if is_instance_valid(source) else target.position)
	var can_evade: bool = not (&"targeting" in spec.get("tags", [])) and not collision and not recoil and not transcend and not duel_result and target.duel.is_empty() and target.stun_remaining <= 0 and CombatPerception.can_see_attack(target, source, origin, options.get("hidden_launch", false))
	if target.invincible_remaining > 0 or (target.evade_remaining > 0 and can_evade):
		out.invulnerable = target.invincible_remaining > 0
		out.avoided = not out.invulnerable
		return complete(source, target, out)
	# 무시: 회피 ignores an attack (not damage over time).
	if full and not collision and not recoil and not transcend and not duel_result and not options.get("fixed", false) and not &"dot" in spec.get("tags", []) and not TagItems.sure_hit(source, spec) and rng.randf() < TagItems.ignore_chance(target):
		out.avoided = true;out.ignored = true
		return complete(source, target, out)
	var amount: float = CombatRules.js_round(damage * CombatRules.taken(target)*100/(100+CombatRules.armor(target))*(1 if collision else 1+maxf(0,battle.clock.elapsed-60)/70))
	if full:
		var mitigation: float=CombatRules.mitigation(target,kind,ItemEffects.defense_pen(source,out.critical) if not collision else 0.0)
		if options.get("mirror_shard",false):amount=CombatRules.js_round(damage*mitigation)
		elif duel_result:amount=CombatRules.js_round(damage*CombatRules.taken(target)*mitigation)
		else:
			amount=CombatRules.js_round(damage*CombatRules.taken(target)*target.ability.incoming_reduction(target)*mitigation*(1 if collision else 1+maxf(0,battle.clock.elapsed-60)/70))
			if not target.duel.is_empty() and source!=null and source.actor_id() not in [target.duel.master,target.duel.target]:amount=CombatRules.js_round(amount*(.2 if target.duel.master==target.actor_id() else .35))
		# Item damage derived from damage already dealt (메아리 · 출혈 · 처형) lands as it is.
		if options.get("fixed",false):amount=CombatRules.js_round(raw_damage)
		else:amount=Growth.inviolable(target,amount)
	var impulse: float = options.get("impulse", source.data.attack_profile.impulse if is_instance_valid(source) else 0)
	var angle: float = options.get("angle", (target.position-source.position).angle() if is_instance_valid(source) else 0)
	if collision:
		# Collision has its own pipeline; perfect-window factor is deterministic.
		amount = CombatRules.js_round(damage*ParryController.factor(target)*CombatRules.taken(target)*(CombatRules.mitigation(target,&"physical") if full else 100/(100+CombatRules.armor(target))))
	elif reducing:
		amount = CombatRules.js_round(amount*.4)
		impulse *= .4
		out.damage_reduced = true
	# 카운터 시련: after defense, enemies take less of the countered kinds and tags (once).
	if full and not battle.trials.is_empty():
		var countered: StringName = TrialEffects.counter_of(battle,target,&"physical" if collision else kind,[] if collision else spec.get("tags",[]))
		if countered != &"":amount = CombatRules.js_round(amount*TrialCatalog.COUNTER_TAKEN);out.trial_counter = countered
	if battle.full_characters_enabled and not reducing and not recoil and not collision and not transcend and not duel_result and target.stun_remaining<=0:
		var unique: Dictionary=target.ability.unique_defense(target,source,amount,can_evade,options)
		if unique.get("avoid",false):out.avoided=true;return complete(source,target,out)
		if unique.has("amount"):amount=unique.amount;impulse*=float(unique.get("impulse_factor",1));out.damage_reduced=true
	if not reducing and can_evade and target.defense_cooldown <= 0:
		if target.stance == CombatStance.CAUTIOUS and rng.randf() < StanceRules.CAUTIOUS_DODGE_CHANCE:
			target.defense_cooldown = StanceRules.CAUTIOUS_DODGE_COOLDOWN
			DodgeController.start(target, source)
			out.avoided = true
			return complete(source, target, out)
		if target.data.type_id in ([1,3,5,7] if battle.full_characters_enabled else [1]) and rng.randf() < (.2 if target.data.type_id in [5,7] else .25)*(StanceRules.RUSH_ROLE_DODGE if target.stance == CombatStance.RUSH else 1):
			target.defense_cooldown = 6 if target.data.type_id==3 else .8 if target.data.type_id==5 else 4
			DodgeController.start(target, source,&"healer" if target.data.type_id==5 else &"roll")
			out.avoided = true
			return complete(source, target, out)
	# 결투가의 망토: its own dodge on top of the stance and role dodges.
	if full and not reducing and can_evade and BuildItems.dodge(target):
		DodgeController.start(target, source)
		out.avoided = true
		return complete(source, target, out)
	var warrior_defended: bool = not transcend and not duel_result and not collision and not recoil and not reducing and target.stun_remaining <= 0 and target.data.type_id == 0 and target.defense_cooldown <= 0 and target.parry_cooldown <= 0
	if warrior_defended:
		target.defense_cooldown = ParryReadiness.cooldown_duration(target)
		target.parry_cooldown = target.defense_cooldown
		target.facing = angle+PI
		var perfect: bool = rng.randf() < .2*ParryController.success_chance(target,power)
		target.parry.counter_targets.clear()
		target.parry_pulse_used = false
		target.parry.reprisal(target,source,power,1 if perfect else .75)
		amount = 0 if perfect else ceilf(amount*.5)
		impulse *= .05 if perfect else .3
		target.combat.cancel(target)
		out.parried = perfect
		out.damage_reduced = not perfect
		battle.emit_combat_event(&"warrior_parry",target.position,{"actor_id":target.battle_id,"perfect":perfect})
		ElementEffects.on_action(target)
	var shares: Array[Dictionary]=[]
	var executed: bool=false
	if battle.full_characters_enabled:
		if not collision:amount=ItemEffects.cap_hit(target,amount,status)
		shares=CharacterCombat.plan_share(target,maxf(0,amount-target.shield_hp),source,options,kind)
		shares.append_array(ItemEffects.plan_share(target,maxf(0,amount-target.shield_hp),source,kind))
		for share in shares:
			if not share.get("extra",false):amount-=float(share.get("cut",share.damage))
		var threshold: float=float(options.get("execute_threshold",0))
		executed=threshold>0 and amount>target.shield_hp and target.current_hp-maxf(0,amount-target.shield_hp)<=target.max_hp*threshold+1e-7
		if CharacterLifecycle.intercept_lethal(target,maxf(0,amount-target.shield_hp),executed):out.avoided=true;return complete(source,target,out)
	out.resolved_damage = amount
	out.shield_absorbed = StrategyEffects.absorb(target, amount)
	out.hp_damage = target.receive_damage(target.current_hp if executed else amount-out.shield_absorbed,source,true)
	# 공허의 활 (금단의 장비): at or under VOID_BOW_HP of its HP the bearer dies at once.
	if target.alive and out.hp_damage>0 and battle.full_characters_enabled and target.current_hp<=target.max_hp*ItemTuning.VOID_BOW_HP and ItemEffects.has(target,&"voidBow"):
		ItemEffects.proc(target,&"voidBow");out.hp_damage+=target.receive_damage(target.current_hp,source,true)
	battle.stats.damage(source,target,out.hp_damage+out.shield_absorbed)
	if battle.full_characters_enabled:
		CharacterCombat.after_hit(source,target,out,options)
		if target.state_value("guardRemaining")>0:impulse=0
		# A collision's own damage must not clear the stun its knockback carries (성기사 방패치기, 그리핀 돌풍).
		if not collision:target.knockback_collision_stun=options.get("collision_stun",0)
	# Shield absorption still creates impact. Invulnerability returned before shield.
	if not collision and target.alive and amount > 0:
		KnockbackController.apply(target, Vector2.from_angle(angle)*KnockbackController.attack_force(amount,impulse,source,target),source)
	target.announce_death(source)
	# 파멸의 군주: a dark attack that lands leaves 군주의 침식.
	if full and is_instance_valid(source) and not status and &"dark" in spec.get("tags",[]) and out.hp_damage+out.shield_absorbed>0:CharacterCombat.dark_hit(source,target)
	# 폭발! 폭탄 투하: the side's lost HP.
	if full and out.hp_damage>0:SynergyCatalog.on_damage_taken(battle,target,out.hp_damage)
	# 타오르는 힘 연쇄발화: a fire kill (not a chain's own) spreads.
	if full and not target.alive and is_instance_valid(source) and not options.get("synergy_chain",false) and (&"fire" in spec.get("tags",[]) or out.status==&"burn"):SynergyCatalog.on_fire_kill(battle,source,target)
	if battle.full_characters_enabled:
		CharacterCombat.apply_shares(target,shares)
		target.ability.after_damage(target,source,out.hp_damage,options)
	if warrior_defended and target.alive: target.combat.start_counter(target,source)
	if full and not collision and (out.hp_damage > 0 or out.shield_absorbed > 0):
		ElementEffects.on_hit(source,target,out,spec,options);ItemEffects.after_hit(source,target,out,spec,options)
		if is_instance_valid(source) and source.team!=target.team:SynergyCatalog.after_hit(source,target,spec,options)
	if out.hp_damage > 0 or out.shield_absorbed > 0: battle.emit_combat_event(&"hit",target.position,{"actor_id":target.battle_id,"hp_damage":out.hp_damage,"shield":out.shield_absorbed})
	return complete(source,target,out)
