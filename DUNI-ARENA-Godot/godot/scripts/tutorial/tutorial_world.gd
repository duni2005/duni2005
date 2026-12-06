class_name TutorialWorld
extends RefCounted
## Builds the tutorial's tower run from a scenario's "world" data, with the normal game classes:
## its floors and rooms (enemy types, levels and spots given), the guild's units, gold and tokens,
## no strategy cards (so no card pick before a battle) and rooms that stay locked. The run is never
## saved; the tutorial keeps only its own checkpoint.
##   {"chapter": 0, "gold": 0, "tokens": 0, "guild": [unit type or {"type", "level"}],
##    "floors": [{"rooms": [{"id", "type", "lane", "alias", "locked", "enemies": [{"type", "level", "x", "y"}]}]}]}
static func build(world: Dictionary, seed_value: int = 7) -> TowerController:
	var controller := TowerController.new()
	var run := RunState.new();controller.guild = GuildManager.new(run)
	run.gold = int(world.get("gold", 0));run.tokens = int(world.get("tokens", 0));run.tower = TowerRunState.new()
	var chapter: int = int(world.get("chapter", 0));run.tower.current_chapter = chapter
	# A guild entry is a unit type, or {"type", "level"} for a unit that starts above Lv.0.
	for entry in world.get("guild", []):
		var member: GuildMemberState = controller.guild.create_member(int(entry.type if entry is Dictionary else entry))
		if entry is Dictionary:member.level = int(entry.get("level", 0));member.current_hp = controller.guild.member_stats(member).max_hp
	var catalog: Dictionary = CharacterCatalog.all();var map := TowerMapState.new()
	var floors: Array = world.get("floors", [])
	for depth in range(floors.size()):
		var floor := FloorState.new();floor.floor_index = depth;floor.chapter_index = chapter;floor.unlocked = depth == 0
		var rooms: Array = floors[depth].get("rooms", []);floor.required_clear_count = rooms.size()
		for spec in rooms:
			var room := RoomState.new(String(spec.id));room.source_run_id = run.run_id;room.floor_index = depth;room.chapter_index = chapter
			room.lane = int(spec.get("lane", floor.room_ids.size()));room.room_type = StringName(spec.get("type", "battle"));room.trials_set = true
			var encounter := EncounterState.new();encounter.room_kind = room.room_type;encounter.depth = depth;encounter.formation = &"전열"
			for i in range(spec.get("enemies", []).size()):
				var e: Dictionary = spec.enemies[i];var entry := EnemySpawnEntry.new()
				entry.unit_type_id = int(e.type);entry.set_rank(StringName(e.get("rank", "normal")));entry.level = int(e.get("level", 0))
				entry.enemy_id = "%s/enemy_%03d" % [room.room_id, i];entry.initial_position = Vector2(float(e.x), float(e.y));encounter.enemies.append(entry)
				var enemy: EnemyRoomState = room.add_enemy(entry.enemy_id, catalog[entry.unit_type_id], entry.initial_position)
				enemy.spawn = entry;enemy.combat_stats = TowerEnemyStatsAssembler.assemble(catalog[entry.unit_type_id], entry);enemy.current_hp = enemy.combat_stats.max_hp
			room.encounter = encounter
			if spec.get("locked", false):controller.locked_rooms.append(room.room_id)
			if spec.has("alias"):TutorialTargets.alias(String(spec.alias), "room:" + room.room_id)
			floor.room_ids.append(room.room_id);map.rooms[room.room_id] = room
		map.floors.append(floor)
	run.tower.map = map
	controller.combat_rng.seed = seed_value;controller.content_rng.seed = seed_value ^ 0x628da7
	controller.content = TowerContentService.new(controller.guild, controller.content_rng)
	return controller
