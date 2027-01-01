class_name StrategyCardExecutor
extends RefCounted
## Card rules and effects, committed synchronously; UI never mutates combat values.
## A card can be played when it is in the battle's hand (loadout), not consumed, not on cooldown,
## not already used this battle (일반 / 쿨타임) and its conditions have a target or hold. Passive cards
## are never played: they apply for the battle they are taken into (BattlePassives).
## A 쿨타임 card starts its cooldown when it is taken into a battle (TurningPointManager.cooldown_armed)
## and stays playable once in that battle.
enum Code { OK, NOT_HOLD, INVALID_CARD, UNAVAILABLE, INVALID_TARGET, NO_EFFECT, DUPLICATE, NOT_IN_HAND, USED, COOLDOWN, CONDITION, NO_POSITION, PASSIVE }

## Owned and ready outside a battle: not consumed and no wins left on its cooldown.
static func availability(card: StrategyCardInstance, _context = null) -> bool:
	return card != null and not card.consumed and card.wins_left <= 0 and StrategyCardCatalog.get_card(card.kind) != null

## How a card in the hand stands: &"ready", &"used" (일반 / 쿨타임 used this battle),
## &"cooldown", &"gone" (consumed), &"blocked" (its condition has no target now) or, for a
## passive, &"passive" (적용 중) / &"passive_off" (its condition does not hold now).
static func hand_state(manager: TurningPointManager, card: StrategyCardInstance) -> StringName:
	var pdata: StrategyCardData = StrategyCardCatalog.get_card(card.kind) if card != null else null
	if pdata != null and pdata.passive():
		return &"passive" if manager.battle == null or BattlePassives.condition_holds(manager.battle, pdata, manager.team) else &"passive_off"
	if card == null or card.consumed:return &"gone"
	if manager.used_cards.has(card.card_id) or manager.sent_cards.has(card.card_id):return &"used"
	if card.wins_left > 0 and not card.card_id in manager.cooldown_armed:return &"cooldown"
	var data: StrategyCardData = StrategyCardCatalog.get_card(card.kind)
	# 도망칠 길은 없다: no card that pulls a unit out of the fight.
	if manager.battle != null and &"no_escape" in manager.battle.trials and card.kind in TrialCatalog.RETREAT_CARDS:return &"blocked"
	if not condition_open(manager, data):return &"blocked"
	return &"ready"

## Its condition has at least one fitting unit (or the situation holds).
static func condition_open(manager: TurningPointManager, data: StrategyCardData) -> bool:
	if data.disrupt != &"":return not targets(manager, data).is_empty()
	if data.conditions.is_empty():return true
	if data.situation():return situation_ok(manager, data)
	return not targets(manager, data).is_empty()
## Every situation condition of the card holds now.
static func situation_ok(manager: TurningPointManager, data: StrategyCardData) -> bool:
	for c in data.conditions:
		if c in StrategyCardData.SITUATION and not _situation(manager, c):return false
	return true
static func _situation(manager: TurningPointManager, condition: StringName) -> bool:
	var battle: BattleManager = manager.battle
	match condition:
		&"outnumbered":
			var allies: int = battle.units.filter(func(u): return u.alive and manager.mine(u, true)).size()
			var foes: int = battle.units.filter(func(u): return u.alive and manager.is_foe(u)).size()
			return allies < foes
		&"enemy_planning":return manager.current != null and manager.current.enemy_plans.any(func(p): return not p.executed)
		&"element_pair":return not BattlePassives.paired_elements(battle, manager.team).is_empty()
	return true
## Units the card can be played on now (its side, alive, its condition).
static func targets(manager: TurningPointManager, data: StrategyCardData) -> Array:
	var out: Array = []
	if not data.unit_target():return out
	for u in manager.battle.units:
		if valid_target(manager, data, u):out.append(u)
	return out
static func valid_target(manager: TurningPointManager, data: StrategyCardData, u) -> bool:
	if u == null or not u.alive:return false
	if not side_ok(manager, data, u):return false
	return situation_ok(manager, data) and target_condition(manager, data, u)
## The unit is on the card's side: a deployed guild member (아군), an enemy (적) or either (전체).
static func side_ok(manager: TurningPointManager, data: StrategyCardData, u) -> bool:
	# 커스텀 전투: any unit, ally or enemy cards alike.
	if manager.sandbox:return not ItemEffects.card_immune(u)
	var ally: bool = u.team == manager.team and not u.source_member_id.is_empty() and manager.guild.get_member(u.source_member_id) != null and not ItemEffects.card_immune(u)
	var enemy: bool = manager.is_foe(u)
	match data.usage:
		&"unit_ally":return ally
		&"unit_enemy":return enemy
	return ally or enemy
## Every target condition of the card holds for the unit.
static func target_condition(manager: TurningPointManager, data: StrategyCardData, u) -> bool:
	# A disruption card needs an enemy preparing a strategy it can remove (not shown as a condition).
	if data.disrupt != &"" and not _target(manager, data, &"planning", u):return false
	for c in data.conditions:
		if not c in StrategyCardData.SITUATION and not _target(manager, data, c, u):return false
	return true
static func _target(manager: TurningPointManager, data: StrategyCardData, condition: StringName, u) -> bool:
	match condition:
		&"melee":return u.data.attack_range < StrategyCardTuning.MELEE_RANGE
		&"rush":return u.stance == CombatStance.RUSH
		&"low_hp":return u.current_hp <= u.max_hp * StrategyCardTuning.LOW_HP
		&"not_low_hp":return u.current_hp > u.max_hp * StrategyCardTuning.LOW_HP
		&"armed":return WeaponDrop.holds_weapon(u) and not WeaponDrop.lost(u)
		&"disarmed":return WeaponDrop.lost(u) and not u.lost_sword.get("seized", false) and (u.combat_stats == null or u.combat_stats.rank != &"boss")
		&"debuffed":return StrategyEffects.debuffed(u)
		&"has_ultimate":return u.data.ultimate_windup >= 0 and not u.character_specific_state.has("mirrorOf")
		&"planning":
			var plan: EnemyTurningPlan = manager.plan_of(u)
			return plan != null and (data.disrupt == &"" or tier_rank(plan.tier()) <= tier_rank(data.disrupt))
	return true
static func tier_rank(tier: StringName) -> int:return StrategyCardTuning.TIER_ORDER.find(tier)
## Short hint when the selected unit does not fit, e.g. "근접형 아군을 선택하세요".
static func target_hint(data: StrategyCardData) -> String:
	var side: String = {&"unit_ally":"아군", &"unit_enemy":"적"}.get(data.usage, "유닛")
	if data.disrupt != &"":return _hint(data, &"planning", side)
	for c in data.conditions:
		var h: String = _hint(data, c, side)
		if not h.is_empty():return h
	return "%s을 선택하세요" % side
static func _hint(data: StrategyCardData, condition: StringName, side: String) -> String:
	match condition:
		&"melee":return "근접형 아군을 선택하세요"
		&"rush":return "저돌적 성향의 %s을 선택하세요" % side
		&"low_hp":return "HP 30%% 이하인 %s을 선택하세요" % side
		&"not_low_hp":return "HP 30%% 초과인 %s을 선택하세요" % side
		&"armed":return "무기를 든 적을 선택하세요"
		&"disarmed":return "놓침 상태인 적(보스 제외)을 선택하세요"
		&"debuffed":return "디버프가 걸린 적을 선택하세요"
		&"has_ultimate":return "궁극기가 있는 아군을 선택하세요"
		&"planning":return "특수전략(%s)을 준비 중인 적을 선택하세요" % StrategyCardData.DISRUPT_NAMES.get(data.disrupt, "") if data.disrupt != &"high" else "특수전략을 준비 중인 적을 선택하세요"
	return ""

## Plays a card. target_id: a member id or actor id (unit cards); point: the field position
## (position cards). Records the use (consumed / used this battle / cooldown) on success.
## `dry`: only whether it can be played (멀티 대전: the guest's play before it goes to the host).
static func apply(manager: TurningPointManager, card_id: int, target_id: String, request_id: String, point: Vector2 = Vector2.INF, dry: bool = false) -> Dictionary:
	if manager == null or not manager.is_paused() or manager.battle.run_end_requested or manager.guild.state.game_over:
		return {"code": Code.NOT_HOLD}
	var run: RunState = manager.guild.state
	if request_id.is_empty(): return {"code": Code.INVALID_CARD}
	if run.strategy_use_receipts.has(request_id): return {"code": Code.DUPLICATE}
	var card: StrategyCardInstance = run.get_strategy_card(card_id)
	if card == null or StrategyCardCatalog.get_card(card.kind) == null: return {"code": Code.INVALID_CARD}
	if StrategyCardCatalog.get_card(card.kind).passive(): return {"code": Code.PASSIVE}
	if not card_id in manager.hand: return {"code": Code.NOT_IN_HAND}
	if card.consumed: return {"code": Code.UNAVAILABLE}
	if manager.used_cards.has(card_id) or dry and manager.sent_cards.has(card_id): return {"code": Code.USED}
	if card.wins_left > 0 and not card_id in manager.cooldown_armed: return {"code": Code.COOLDOWN}
	var data: StrategyCardData = StrategyCardCatalog.get_card(card.kind)
	if not situation_ok(manager, data): return {"code": Code.CONDITION}
	var unit: BattleUnit = null
	if data.unit_target():
		unit = EnemyPlanExecutor.find_enemy(manager.battle, target_id) if data.usage == &"unit_enemy" else EnemyPlanExecutor.find_member(manager.battle, target_id)
		if unit == null: unit = manager.battle.find_actor(target_id)
		if unit == null or not unit.alive or not side_ok(manager, data, unit):
			return {"code": Code.INVALID_TARGET}
		if not target_condition(manager, data, unit): return {"code": Code.CONDITION, "hint": target_hint(data)}
	if data.usage == &"position" and (not point.is_finite() or point.x < 20 or point.y < 20 or point.x > ArenaMap.side - 20 or point.y > ArenaMap.side - 20):
		return {"code": Code.NO_POSITION}
	# 덫 지대: never on or next to an enemy.
	if card.kind == &"trap" and manager.battle.units.any(func(v): return v.alive and manager.is_foe(v) and v.position.distance_to(point) < StrategyCardTuning.TRAP_CLEAR):
		return {"code": Code.NO_POSITION, "hint": "적이 없는 곳에 설치하세요"}
	if dry: return {"code": Code.OK, "kind": card.kind, "pending": true}
	var member_id: String = manager.member_key(unit) if unit != null and unit.team == manager.team else ""
	# 전술가의 깃펜: cards used on the bearer are QUILL_POWER times as strong.
	var k: float = ItemTuning.QUILL_POWER if unit != null and unit.team == manager.team and ItemEffects.has(unit, &"tacticianQuill") else 1.0
	if k > 1: ItemEffects.proc(unit, &"tacticianQuill")
	# 연속 지휘: every other card played in this turning point is twice as strong.
	if manager.double_serial == manager.serial and card.kind != &"chain_command": k *= StrategyCardCatalog.get_card(&"chain_command").amount
	# 비장의 카드: a hand with one active card makes it twice as strong.
	if BattlePassives.has(manager.battle, &"sole_card", manager.team) and BattlePassives.sole_card(manager): k *= StrategyCardCatalog.get_card(&"sole_card").amount
	var source = card_source(manager)
	# 역습 준비 (멀티 대전): the rival's first card of this turning point is spent for nothing.
	if manager.countered_serial == manager.serial:
		manager.countered_serial = -1
		record_use(manager, card, data)
		run.strategy_use_receipts[request_id] = {"card_id": card_id, "member_id": member_id}
		manager.battle.emit_combat_event(&"card_countered", unit.position if unit != null else (point if point.is_finite() else Vector2(ArenaMap.side * .5, ArenaMap.side * .5)), {})
		manager.card_played.emit(card_id, unit.actor_id() if unit != null else "", point)
		return {"code": Code.OK, "kind": card.kind, "pending": false, "countered": true}
	var command: StrategyCommand
	match card.kind:
		&"disrupt", &"block", &"seal":
			if manager.remove_plan(unit) == null: return {"code": Code.NO_EFFECT}
			if card.kind == &"seal" and data.extra > 0: unit.set_state("planSealedThrough", float(manager.serial + int(data.extra)))
		&"barrier":
			manager.add_wall(point, data.amount, data.duration * k)
		&"heal_zone":
			manager.add_heal_zone(point, data.extra, data.amount * k, data.duration)
		&"slip":
			if not WeaponDrop.drop(unit, source): return {"code": Code.NO_EFFECT}
		&"windstorm":
			if source == null or not manager.battle.units.any(func(x): return x.alive and manager.is_foe(x)): return {"code": Code.NO_EFFECT}
			# The hits land when the battle resumes (no damage while paused); 놓침 at once.
			manager.battle.card_zones.append({"kind": "windstorm", "team": manager.team, "source": source.actor_id(), "amount": data.amount * k, "life": 0.0, "max_life": 0.0, "tick": 0.0, "center": Vector2(ArenaMap.side * .5, ArenaMap.side * .5), "radius": 0.0})
			var points: Array = []
			for v in manager.battle.units.filter(func(x): return x.alive and manager.is_foe(x) and not x.unavailable()):
				WeaponDrop.drop(v, source);points.append(v.position)
			manager.battle.emit_combat_event(&"card_windstorm", Vector2(ArenaMap.side * .5, ArenaMap.side * .5), {"points": points})
		&"disarm":
			var taker = nearest_ally(manager, unit.position)
			if taker == null: return {"code": Code.NO_EFFECT}
			unit.lost_sword["seized"] = true
			taker.set_state("seizeTime", data.duration * k);taker.set_state("seizePower", data.amount * k)
			manager.battle.emit_combat_event(&"card_disarm", taker.position, {"from": CharacterPersistence.vector(unit.lost_sword.point)})
		&"contagion":
			var near: Array = manager.battle.units.filter(func(v): return v != unit and v.alive and manager.is_foe(v) and not v.unavailable() and v.position.distance_to(unit.position) <= data.extra * k)
			if near.is_empty(): return {"code": Code.NO_EFFECT}
			for v in near: StrategyEffects.spread(unit, v)
			manager.battle.emit_combat_event(&"card_contagion", unit.position, {"points": near.map(func(v): return v.position)})
		&"overload":
			if unit.ultimate_gauge >= 100 or (manager.battle.common_combat_enabled and StatusController.skill_charge_blocked(unit)): return {"code": Code.NO_EFFECT}
			var spill: float = unit.ultimate_gauge
			unit.ultimate_gauge = 100
			StrategyEffects.heal(unit, unit.max_hp * data.amount * spill * k)
			unit.set_state("overloadStun", data.duration)
			manager.battle.emit_combat_event(&"card_overload", unit.position, {"actor_id": unit.battle_id})
		&"bounty":
			unit.set_state("cardBountyTime", data.duration * k);unit.set_state("cardBountyGold", float(bounty_gold(manager, unit, data)));unit.set_state("cardBountyTeam", float(manager.team))
			manager.battle.emit_combat_event(&"card_bounty", unit.position, {"actor_id": unit.battle_id})
		&"decoy":
			var model = null
			for v in manager.battle.units:
				if v.alive and manager.mine(v) and (model == null or v.max_hp > model.max_hp): model = v
			if model == null: return {"code": Code.NO_EFFECT}
			var doll = spawn_decoy(manager, model, point, data.amount * k, data.duration * k)
			var foes: Array = manager.battle.units.filter(func(v): return v.alive and manager.is_foe(v) and v.position.distance_to(point) <= data.extra)
			for v in foes:
				v.taunted_until = manager.battle.clock.elapsed + data.duration * k;v.taunted_member_id = doll.actor_id()
			manager.battle.emit_combat_event(&"card_decoy", point, {"radius": data.extra, "points": foes.map(func(v): return v.position)})
		&"mimic":
			if manager.rival == null or manager.mimic_serial == manager.serial: return {"code": Code.NO_EFFECT}
			manager.mimic_serial = manager.serial
			# The rival's first card of this turning point, if it played one already.
			if manager.rival.current != null and manager.rival.current.has_meta("first_card"): manager.mimic_take(manager.rival.current.get_meta("first_card"))
		&"full_heal":
			unit.current_hp = unit.max_hp
			unit.shield_hp = maxf(unit.shield_hp if unit.shield_remaining > 0 else 0.0, CharacterAbility.shield_gain(unit, unit.max_hp * data.amount * k));unit.shield_remaining = maxf(unit.shield_remaining, data.duration)
			StrategyEffects.cleanse(unit);unit.queue_redraw()
			manager.battle.emit_combat_event(&"card_full_heal", unit.position, {"actor_id": unit.battle_id})
		&"revive":
			var fallen: Array = manager.battle.units.filter(func(v): return revivable(manager, v))
			if fallen.is_empty(): return {"code": Code.NO_EFFECT}
			fallen.sort_custom(func(a, b): return a.state_value("diedAt") > b.state_value("diedAt"))
			for v in fallen.slice(0, int(data.duration)): revive(manager, v, minf(1, data.amount * k))
		&"reuse":
			if manager.reuse_serial == manager.serial: return {"code": Code.NO_EFFECT}
			manager.reuse_serial = manager.serial
		&"counter":
			if manager.rival == null: return {"code": Code.NO_EFFECT}
			manager.rival.countered_serial = manager.serial + 1
		&"fate_dice":
			var allies: Array = manager.battle.units.filter(func(v): return v.alive and manager.mine(v) and not ItemEffects.card_immune(v))
			if allies.is_empty(): return {"code": Code.NO_EFFECT}
			var luck: float = 0
			for v in allies: luck += v.combat_stats.luck if v.combat_stats != null else UnitStatTable.BASE_LUCK
			luck /= allies.size()
			var faces: Array = [0, 1, 2]
			var picks: Array = [faces.pop_at(manager.battle.rng.randi_range(0, 2))]
			if manager.battle.rng.randf() < luck / (luck + 100): picks.append(faces[manager.battle.rng.randi_range(0, 1)])
			for v in allies:
				for face in picks:
					match face:
						0: v.shield_hp = maxf(v.shield_hp if v.shield_remaining > 0 else 0.0, CharacterAbility.shield_gain(v, data.amount * k));v.shield_remaining = maxf(v.shield_remaining, data.duration)
						1:
							if manager.battle.full_characters_enabled: v.ultimate.gain(v, 30 * k)
							else: v.ultimate_gauge = minf(100, v.ultimate_gauge + 30 * k)
						2: StrategyEffects.heal(v, v.max_hp * data.extra * k)
			manager.battle.emit_combat_event(&"card_dice", allies[0].position, {"faces": picks})
		&"temper_shield":
			var uses: int = int(run.synergy_state.get("temper_shield", 0))
			unit.shield_hp = minf(StrategyCardTuning.TEMPER_MAX, data.amount + data.extra * uses) * k
			unit.shield_remaining = data.duration
			run.synergy_state["temper_shield"] = uses + 1
		&"usurp":
			var plan: EnemyTurningPlan = manager.remove_plan(unit)
			if plan == null: return {"code": Code.NO_EFFECT}
			var taker = null
			for v in manager.battle.units:
				if v.alive and manager.mine(v) and (taker == null or v.position.distance_to(unit.position) < taker.position.distance_to(unit.position)): taker = v
			if taker != null:
				manager.current.stolen.append({"kind": plan.plan_type, "tier": plan.tier(), "actor": taker.actor_id()})
				manager.battle.emit_combat_event(&"card_usurp", taker.position, {"from": unit.position})
		&"chain_command":
			if manager.double_serial == manager.serial: return {"code": Code.NO_EFFECT}
			manager.double_serial = manager.serial
		&"all_in":
			var any_full: bool = false
			for ally in manager.battle.units:
				if not ally.alive or not manager.mine(ally) or ItemEffects.card_immune(ally): continue
				if manager.battle.full_characters_enabled: any_full = ally.ultimate.gain(ally, data.amount) > 0 or any_full
				elif ally.ultimate_gauge < 100: ally.ultimate_gauge = 100;any_full = true
			if not any_full: return {"code": Code.NO_EFFECT}
		&"focus_fire":
			manager.battle.focus_fire[manager.team] = {"id": unit.actor_id(), "until": manager.battle.clock.elapsed + data.duration * k}
			unit.set_state("focusFireTime", data.duration * k);unit.set_state("focusFireTaken", data.amount * k)
			manager.battle.emit_combat_event(&"card_focus", unit.position, {"actor_id": unit.battle_id})
		&"blood_pact":
			unit.current_hp = maxf(1, unit.current_hp - unit.max_hp * data.extra)
			unit.set_state("bloodPactTime", data.duration);unit.set_state("bloodPactPower", data.amount * k)
			manager.battle.emit_combat_event(&"card_blood_pact", unit.position, {"actor_id": unit.battle_id})
		&"execute", &"trap", &"meteor", &"gravity_orb":
			if source == null: return {"code": Code.NO_EFFECT}
			var zone: Dictionary = {"kind": String(card.kind), "team": manager.team, "source": source.actor_id(), "pct": data.amount * k, "big_pct": data.extra * k, "life": data.duration, "max_life": data.duration, "tick": 0.0, "center": point}
			match card.kind:
				&"execute":zone.merge({"actor": unit.actor_id(), "center": unit.position, "radius": 0.0}, true)
				&"trap":zone.merge({"radius": StrategyCardTuning.TRAP_RADIUS, "life": 9999.0, "hold": data.duration * k}, true)
				&"meteor":zone.merge({"radius": StrategyCardTuning.METEOR_RADIUS, "stun": 1.0 * k}, true)
				&"gravity_orb":zone.merge({"radius": StrategyCardTuning.GRAVITY_RADIUS, "life": data.duration + .05}, true)
			manager.battle.card_zones.append(zone)
			manager.battle.emit_combat_event(StringName("card_" + String(card.kind)), zone.center, {"radius": float(zone.radius)})
		&"pressure":
			if unit.ultimate_gauge <= 0: return {"code": Code.NO_EFFECT}
			unit.ultimate_gauge = 0
		&"feast":
			var any: bool = false
			for ally in manager.battle.units:
				if not ally.alive or not manager.mine(ally, true) or ItemEffects.card_immune(ally): continue
				var healed: float = StrategyEffects.heal(ally, ally.max_hp * data.amount * k)
				var gained: float = ally.ultimate.gain(ally, data.extra * k) if manager.battle.full_characters_enabled else 0.0
				if not manager.battle.full_characters_enabled and ally.ultimate_gauge < 100: gained = minf(100, ally.ultimate_gauge + data.extra * k) - ally.ultimate_gauge;ally.ultimate_gauge += gained
				any = any or healed > 0 or gained > 0
			if not any: return {"code": Code.NO_EFFECT}
		&"mango", &"big_mango", &"endless_mango":
			if StrategyEffects.heal(unit, unit.max_hp * data.amount * k) <= 0: return {"code": Code.NO_EFFECT}
		&"charge":
			if unit.ultimate_gauge >= 100 or (manager.battle.common_combat_enabled and StatusController.skill_charge_blocked(unit)): return {"code": Code.NO_EFFECT}
			if manager.battle.full_characters_enabled:
				if unit.ultimate.gain(unit,data.amount*k)<=0:return {"code":Code.NO_EFFECT}
			else:unit.ultimate_gauge = minf(100, unit.ultimate_gauge + data.amount * k)
		&"shield", &"shield_plus":
			unit.shield_hp = data.amount * k
			unit.shield_remaining = data.duration * k
		&"iron":
			unit.iron_defense_remaining = data.duration * k
			unit.parry_cooldown = 0
			if unit.data.type_id == 0: unit.defense_cooldown = 0
		&"evade", &"taunt":
			for pending in manager.current.pending_commands:
				if not pending.executed and pending.member_id == member_id and pending.command_type == card.kind:
					return {"code": Code.NO_EFFECT}
			command = StrategyCommand.new()
			command.command_id = request_id
			command.card_id = card_id
			command.member_id = member_id
			command.command_type = card.kind
			command.duration = data.duration * k
			if card.kind == &"taunt":
				# Both currently implemented types are visible. Perception/stealth later.
				var enemies: Array = manager.battle.units.filter(func(v): return v.alive and manager.is_foe(v) and (not manager.battle.common_combat_enabled or CombatPerception.can_perceive(v,unit)))
				enemies.sort_custom(func(a, b): return unit.position.distance_squared_to(a.position) < unit.position.distance_squared_to(b.position))
				if enemies.is_empty(): return {"code": Code.NO_EFFECT}
				var ids: Array[String] = []
				for enemy in enemies.slice(0, int(data.amount)): ids.append(enemy.source_enemy_id if not enemy.source_enemy_id.is_empty() else enemy.actor_id())
				command.metadata = {"target_enemy_ids": ids}
			manager.current.pending_commands.append(command)
	record_use(manager, card, data)
	after_play(manager, card, data)
	if member_id != "": manager.current.selected_member_id = member_id
	run.strategy_use_receipts[request_id] = {"card_id": card_id, "member_id": member_id if member_id != "" else (unit.actor_id() if unit != null else "")}
	if card.kind == &"iron":
		manager.parry_readiness_requested.emit(member_id, data.duration * k, data.amount)
	# Every card that takes effect has its own look (CardFx).
	manager.battle.emit_combat_event(&"card_fx", unit.position if unit != null else point if point.is_finite() else fx_point(manager), {"kind": String(card.kind), "actor_id": unit.battle_id if unit != null else -1, "team": manager.team})
	manager.card_played.emit(card_id, unit.actor_id() if unit != null else "", point)
	return {"code": Code.OK, "kind": card.kind, "pending": command != null}
## Where a card with no unit or spot shows: the middle of its side's living units.
static func fx_point(manager: TurningPointManager) -> Vector2:
	var sum := Vector2.ZERO;var n: int = 0
	for v in manager.battle.units:
		if v.alive and manager.mine(v):sum += v.position;n += 1
	return sum / n if n > 0 else Vector2(ArenaMap.side * .5, ArenaMap.side * .5)

## After an active card takes effect: 지휘관의 리듬 counts it; 재사용 copies it once (the copy can be
## played in this turning point only).
static func after_play(manager: TurningPointManager, card: StrategyCardInstance, data: StrategyCardData) -> void:
	if BattlePassives.has(manager.battle, &"rhythm", manager.team):
		var key: String = BattlePassives.key("rhythm_plays", manager.team)
		manager.battle.set_meta(key, int(manager.battle.get_meta(key, 0)) + 1)
		BattlePassives.fire(manager.battle, &"rhythm", manager.team)
	if manager.copies.has(card.card_id):
		manager.copies.erase(card.card_id)
	elif manager.reuse_serial == manager.serial and card.kind != &"reuse":
		manager.reuse_serial = -1
		manager.copies[card.card_id] = card.consumed
		card.consumed = false;manager.used_cards.erase(card.card_id)
## 무기 가로채기 / 역이용: the living deployed ally nearest to `at`.
static func nearest_ally(manager: TurningPointManager, at: Vector2):
	var best = null
	for v in manager.battle.units:
		if v.alive and manager.mine(v) and (best == null or v.position.distance_to(at) < best.position.distance_to(at)): best = v
	return best
## 현상금: 350, an elite 400, a 미니보스 600, a boss 800.
static func bounty_gold(manager: TurningPointManager, unit, data: StrategyCardData) -> int:
	var rank: StringName = unit.combat_stats.rank if unit.combat_stats != null else &"normal"
	var tower: TowerRunState = manager.guild.state.tower
	var room: RoomState = tower.map.get_room(tower.selected_room_id) if tower != null and tower.map != null else null
	if rank == &"boss": return StrategyCardTuning.BOUNTY_BOSS
	if rank == &"elite" and room != null and room.room_type == RoomType.MINIBOSS: return StrategyCardTuning.BOUNTY_MINIBOSS
	if rank != &"normal": return StrategyCardTuning.BOUNTY_ELITE
	return int(data.amount)
## 미끼 인형: a still copy of `model` at `point` with `share` of its max HP; it never attacks, holds
## no items and fades after its time (mirrorOf: its fall is no kill and costs nothing).
static func spawn_decoy(manager: TurningPointManager, model, point: Vector2, share: float, life: float):
	var stats: UnitCombatStats = model.combat_stats.copy() if model.combat_stats != null else UnitCombatStats.from_table(model.data)
	stats.max_hp = roundf(model.max_hp * share);stats.physical_damage = 0;stats.magic_damage = 0
	stats.effects = {};stats.items = [];stats.growth = {}
	BuildItems._strip(stats)
	manager.battle.queue_spawn(model, point, stats, {"mirrorOf": model.actor_id(), "decoyTime": life})
	manager.battle._flush_spawns()
	var doll = manager.battle.units[-1]
	doll.set_state("rootedUntil", 1e9);doll.combat.cooldown = 1e9;doll.ultimate_gauge = 0
	return doll
## 부활: a guild member of this side that fell in this battle (not a summon or a taken unit).
static func revivable(manager: TurningPointManager, v) -> bool:
	return not v.alive and manager.mine(v, true) and (manager.sandbox or manager.guild.get_member(v.source_member_id) != null) and not v.data.type_id in CharacterCatalog.SUMMON_TYPES and v.state_value("royalAbsorbed") <= 0 and v.state_value("beastGone") <= 0 and not v.has_meta("jet_offered") and not v.character_specific_state.has("mirrorOf")
## Brings the unit back at `share` of its max HP; the player HP its death cost is given back.
static func revive(manager: TurningPointManager, v, share: float) -> void:
	v.alive = true;v.death_emitted = false;v.current_hp = maxf(1, v.max_hp * share);v.invincible_remaining = maxf(v.invincible_remaining, 1.0)
	v.set_state("diedAt", 0.0);v.lost_sword.clear();v.queue_redraw()
	var run: RunState = manager.guild.state;var result_id: String = manager.battle.battle_result_id
	var receipts: Dictionary = run.death_losses_by_result_id.get(result_id, {})
	if receipts.has(v.source_member_id):
		run.player_hp = minf(run.player_max_hp, run.player_hp + float(receipts[v.source_member_id]))
		receipts.erase(v.source_member_id)
	manager.battle.emit_combat_event(&"card_revive", v.position, {"actor_id": v.battle_id})
## The ally that card damage is credited to (kills and their gold): the first living deployed ally.
static func card_source(manager: TurningPointManager):
	for u in manager.battle.units:
		if u.alive and manager.mine(u):return u
	for u in manager.battle.units:
		if u.alive and u.team == manager.team:return u
	return null
## Marks a card used: 소모 → consumed; 일반 / 쿨타임 → used this battle, 쿨타임 also starts its
## cooldown (won battle rooms). Passives are marked this way when the battle starts.
static func record_use(manager: TurningPointManager, card: StrategyCardInstance, data: StrategyCardData) -> void:
	if data.cooldown_type == &"consume":
		card.consumed = true
	else:
		manager.used_cards[card.card_id] = true
		if data.cooldown_type == &"cooldown": card.wins_left = maxi(1, data.cooldown_wins)
