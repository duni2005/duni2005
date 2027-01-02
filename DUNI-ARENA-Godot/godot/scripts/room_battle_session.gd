class_name RoomBattleSession
extends RefCounted
## Run/room orchestration. UI and placement never own live death losses.
signal settled(result: BattleResult, status: BattleSettlement.Status)
var guild: GuildManager
var room: RoomState
var battle: BattleManager
var retreat := RetreatController.new()
var settlement := BattleSettlement.new()
## Off in the tutorial: the battle has no turning points.
var turning_points: bool = true
## Off in the tutorial: its token count is set by its data.
var kill_tokens: bool = true
## Tutorial rooms that pay nothing: kills pay no gold either.
var kill_gold: bool = true
## Off in the tutorial: no 게임 종료 단계.
var endgame: bool = true
var settlement_status: BattleSettlement.Status = BattleSettlement.Status.INVALID_RESULT

func _init(manager: GuildManager, encounter: RoomState) -> void:
	guild = manager
	room = encounter
	if room != null and room.source_run_id.is_empty():
		room.source_run_id = guild.state.run_id

func can_enter() -> bool:
	return room != null and room.source_run_id == guild.state.run_id and not room.cleared and room.active_result_id.is_empty() and not guild.state.game_over and guild.state.player_hp > 0 and not guild.living_members().is_empty() and not room.living_enemies().is_empty()

func start(plan: DeploymentPlan, manager: BattleManager, seed_value: int = -1) -> bool:
	if not can_enter() or plan == null or plan.guild != guild or manager == null or manager.started:
		return false
	var enemies: Array[Dictionary] = CombatPersistence.placements(room, guild)
	if enemies.is_empty():
		return false
	# 투기장: one unit goes in.
	if ArenaRules.is_arena(room) and DeploymentRules.counted(guild, plan.entries()) > ArenaRules.sortie(room, 99):
		return false
	battle = manager
	battle.room_id = room.room_id
	battle.endgame_at = EndgamePhase.TOWER_START if endgame else -1.0
	# 0.97 items read the room and the sortie: 용사의 휘장, 고독한 왕의 검, 계약의 인장.
	battle.set_meta("room_type", room.room_type)
	battle.trials.assign(TrialCatalog.active(room, guild.state));battle.trial_floor = room.floor_index + 1
	battle.field_layout = room.field_objects.duplicate(true)
	battle.set_meta("sortie_limit", ArenaRules.sortie(room, StrategyCardCatalog.room_sortie(guild.state, TrialCatalog.sortie_limit(GrowthRules.sortie_limit(guild.state), battle.trials))))
	# 투기장: no retreat (RetreatController).
	if ArenaRules.is_arena(room):battle.set_meta("arena", true)
	var pact: Array = BuildItems.pact_bearers(guild, plan)
	battle.set_meta("pact_off", pact.slice(floori(float(guild.state.gold) / ItemTuning.PACT_GOLD)) if not pact.is_empty() else [])
	battle.unit_died.connect(_on_death)
	battle.battle_finished.connect(_on_finished)
	if not plan.launch(battle, enemies, seed_value):
		battle.unit_died.disconnect(_on_death)
		battle.battle_finished.disconnect(_on_finished)
		battle.room_id = ""
		battle = null
		return false
	# 계약의 인장: each bearer that goes out pays (a bearer the guild cannot pay for fights without it).
	for id in pact:
		if not id in Array(battle.get_meta("pact_off", [])):guild.state.gold -= ItemTuning.PACT_GOLD
	room.battle_attempt_count += 1
	room.active_result_id = battle.battle_result_id
	# Web launchOpeningEquipment skips every retry of an already-started room.
	if room.battle_attempt_count == 1 and room.floor_index >= 0: EquipmentCombatEffects.launch_opening(battle)
	if turning_points:battle.enable_turning_points(guild)
	# 정예 부대: the enemy the room promoted wears its mark (StatusCatalog, TrialFx).
	var elite_id: String = TrialCatalog.trial_elite_id(room)
	for u in battle.units:
		if not elite_id.is_empty() and u.source_enemy_id == elite_id:u.set_state("trialElite", 1.0)
		# 투기장: its champion wears 투기장의 환호 (StatusCatalog).
		if ArenaRules.is_arena(room) and u.team == 1:u.set_state("arenaCheer", 1.0)
	return true

func _on_death(unit: BattleUnit, _source) -> void:
	# One owner for death loss: this event path, never the final dead list.
	settlement.record_member_death(unit, guild, room)
	# 현상금 (strategy card): an enemy killed in its time pays the card's gold.
	if not unit.alive and unit.state_value("cardBountyTime") > 0 and kill_gold and room.floor_index >= 0:
		var paid: int = int(unit.state_value("cardBountyGold"));unit.set_state("cardBountyTime", 0.0)
		guild.state.gold += paid
		battle.set_meta("card_bounty_gold", int(battle.get_meta("card_bounty_gold", 0)) + paid)
		battle.emit_combat_event(&"card_bounty_paid", unit.position, {"gold": paid})
	# A split family (슬라임, 분열 시련) pays once, when its last member falls.
	var enemy_id: String = TrialEffects.reward_enemy_id(unit)
	if room.floor_index >= 0 and not enemy_id.is_empty() and not unit.alive and not room.kill_rewards.has(enemy_id) and not TrialEffects.family_alive(unit):
		var enemy: EnemyRoomState = room.enemy_state.get(enemy_id)
		if enemy != null and enemy.spawn != null:
			var factor: float = unit.data.recruit_tokens / 2.0 * (1 + enemy.spawn.level * .12)
			var reward: Dictionary = {"gold": floori((10 + battle.rng.randi_range(0,30)) * factor * TrialEffects.kill_gold(room.trials) + .5), "tokens": int(battle.rng.randf() < minf(.25,.03*factor) and kill_tokens)}
			# 행운: every kill pays more.
			reward.gold += SynergyCatalog.kill_gold(battle)
			# 전리품 사냥 (passive card): kill gold doubled.
			if BattlePassives.has(battle, &"loot"):reward.gold *= int(StrategyCardCatalog.get_card(&"loot").amount)
			if not kill_gold:reward.gold = 0
			room.kill_rewards[enemy_id] = reward
			guild.state.gold += reward.gold; guild.state.tokens += reward.tokens
	if guild.state.player_hp <= 0:
		battle.run_end_requested = true

func _on_finished(result: BattleResult) -> void:
	settlement_status = settlement.apply_room(result, guild, room)
	if settlement_status == BattleSettlement.Status.APPLIED:BattlePassives.debt(battle, guild, result.end_reason);BattlePassives.win_cards(battle, guild, result.end_reason)
	# 망고 도시락 (passive card): a won battle heals the survivors after the room settles.
	BattlePassives.settle(battle, guild, result.end_reason == BattleEndReason.Value.VICTORY and settlement_status == BattleSettlement.Status.APPLIED)
	settled.emit(result, settlement_status)

func request_retreat() -> bool:
	return retreat.request(battle, guild.state)
