class_name CombatPersistence
extends RefCounted
## Room identity validation and detached enemy snapshot batches.
static func placements(room: RoomState, guild: GuildManager) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for enemy in room.enemy_state.values():
		if not EnemyStateCodec.valid(enemy, guild.definition(enemy.unit_type_id)):
			return []
	for enemy in room.living_enemies():
		var entry: Dictionary = EnemyStateCodec.placement(enemy, guild.definition(enemy.unit_type_id), room.room_id)
		if entry.is_empty():
			return [] # never partially spawn a malformed encounter
		result.append(entry)
	return result

static func valid_result(result: BattleResult, guild: GuildManager, room: RoomState) -> bool:
	if room == null or room.source_run_id != guild.state.run_id or result.room_id != room.room_id or room.active_result_id != result.battle_result_id or room.cleared:
		return false
	var seen: Dictionary = {}
	for enemy_id in result.enemy_states:
		var enemy: EnemyRoomState = room.enemy_state.get(enemy_id)
		var saved = result.enemy_states[enemy_id]
		if not saved is Dictionary or not EnemyStateCodec.valid_snapshot(saved, enemy, guild.definition(enemy.unit_type_id) if enemy != null else null):
			return false
		# Previously dead enemies cannot be resurrected by a stale result.
		if not enemy.alive:
			return false
		var survived: bool = saved.alive
		if result.surviving_enemy_ids.count(enemy_id) != int(survived) or result.dead_enemy_ids.count(enemy_id) != int(not survived):
			return false
		seen[enemy_id] = true
	for enemy in room.living_enemies():
		if not seen.has(enemy.enemy_id):
			return false
	for saved in result.summoned_enemies:
		if not _summon_ok(saved, guild):
			return false
	return not seen.is_empty() and result.surviving_enemy_ids.size() + result.dead_enemy_ids.size() == seen.size()
static func _summon_ok(saved, guild: GuildManager) -> bool:
	if not saved is Dictionary or not (saved.get("unit_type_id") is int) or guild.definition(saved.unit_type_id) == null or saved.get("alive") != true:
		return false
	var hp = saved.get("current_hp");var gauge = saved.get("ultimate_gauge");var level = saved.get("level")
	return (hp is float or hp is int) and is_finite(float(hp)) and hp > 0 and (gauge is float or gauge is int) and is_finite(float(gauge)) and (level is int) and level >= 0 and saved.get("position") is Vector2 and saved.position.is_finite() and saved.get("persistent_state") is Dictionary and UnitStateCodec.is_pure_data(saved.persistent_state)

static func restore(result: BattleResult, room: RoomState) -> void:
	for enemy_id in result.enemy_states:
		EnemyStateCodec.restore(room.enemy_state[enemy_id], result.enemy_states[enemy_id])
	# Summoned guards join the encounter as ordinary enemies (saved, reloaded and fought as such).
	for saved in result.summoned_enemies:
		var data: UnitData = CharacterCatalog.all()[saved.unit_type_id]
		var spawn := EnemySpawnEntry.new();spawn.unit_type_id = data.type_id;spawn.set_rank(&"normal");spawn.level = saved.level
		var index: int = room.encounter.enemies.size()
		while room.enemy_state.has("%s/enemy_%03d" % [room.room_id, index]):index += 1
		spawn.enemy_id = "%s/enemy_%03d" % [room.room_id, index];spawn.initial_position = EnemyStateCodec.safe_position(saved.position)
		room.encounter.enemies.append(spawn)
		var enemy := EnemyRoomState.new();enemy.enemy_id = spawn.enemy_id;enemy.unit_type_id = data.type_id;enemy.spawn = spawn
		enemy.combat_stats = TowerEnemyStatsAssembler.assemble(data, spawn)
		var state: Dictionary = saved.duplicate(true);state.enemy_id = spawn.enemy_id;state.position = spawn.initial_position
		state.current_hp = minf(float(state.current_hp), enemy.max_hp(data))
		EnemyStateCodec.restore(enemy, state)
		room.enemy_state[spawn.enemy_id] = enemy
