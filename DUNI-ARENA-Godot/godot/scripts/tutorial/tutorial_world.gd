class_name TutorialWorld
extends RefCounted
## Builds the tutorial's tower run from a scenario's "world" data, with the normal game classes:
## its floors and rooms (enemy types, levels and spots given), the guild's units, gold and tokens,
## no strategy cards (so no card pick before a battle), a recruit room's candidates and their token
## prices, and rooms that stay locked. The run is not a game save: the tutorial's checkpoint keeps
## it (save_run / load_run).
##   {"chapter": 0, "gold": 0, "tokens": 0, "guild": [unit type or {"type", "level"}],
##    "floors": [{"bonus"?: "heal", "rooms": [{"id", "type", "lane", "alias", "locked", "enemies": [{"type", "level", "x", "y"}],
##                           "recruits": [{"type" or "grade" (a random unit of that grade), "price"?}], "shop": [{"item" or "card": kind, "price"?}],
##                           "gold_gift"?: gold on first entry (shop: default the shelf's total),
##                           "turning_points"?: true}]}]}
static func build(world: Dictionary, seed_value: int = 7) -> TowerController:
	var controller := TowerController.new();controller.tutorial = true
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
		floor.bonus = StringName(floors[depth].get("bonus", "heal")) # 층 정복 보상: never random here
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
			if spec.has("recruits"):
				room.recruit = RecruitState.new()
				for i in range(spec.recruits.size()):
					var r: Dictionary = spec.recruits[i];var offer := RecruitOffer.new();offer.offer_id = "%s:recruit:0:%d" % [room.room_id, i]
					offer.unit_type_id = int(r.type) if r.has("type") else _random_of_grade(int(r.grade), spec.recruits);offer.token_price = int(r.get("price", UnitRarity.price(offer.unit_type_id)));room.recruit.offers.append(offer)
			if spec.has("shop"):
				room.shop = ShopState.new()
				for r in spec.shop:
					var offer := ShopOffer.new();offer.category = &"card" if r.has("card") else &"equipment";offer.kind = StringName(r.get("card", r.get("item", "")))
					offer.offer_id = "%s:stock:%s:%s:0" % [room.room_id, offer.category, offer.kind]
					offer.gold_price = int(r.get("price", StrategyCardCatalog.get_card(offer.kind).gold_price if offer.category == &"card" else ItemCatalog.price(offer.kind)));room.shop.offers.append(offer)
			floor.room_ids.append(room.room_id);map.rooms[room.room_id] = room
		map.floors.append(floor)
	run.tower.map = map
	mark(controller, world)
	controller.combat_rng.seed = seed_value;controller.content_rng.seed = seed_value ^ 0x628da7
	controller.content = TowerContentService.new(controller.guild, controller.content_rng)
	return controller

## The run as plain data, with the game's save codec (not a game save: those start at chapter 1).
static func save_run(controller: TowerController) -> Dictionary:
	var codec := SaveDomainCodec.new();var data: Dictionary = codec.encode(controller.guild.state, "run")
	if not codec.error.is_empty():return {}
	var rngs: Dictionary = {}
	for pair in [["map", controller.generator.rng], ["content", controller.content_rng], ["combat", controller.combat_rng]]:rngs[pair[0]] = [str(pair[1].seed), str(pair[1].state)]
	return {"run": data, "rng": rngs}

## A run saved by save_run, or null when it cannot be read.
static func load_run(saved: Dictionary) -> TowerController:
	var codec := SaveDomainCodec.new();var run: RunState = codec.decode(saved.get("run"), "run")
	if run == null or not codec.error.is_empty():return null
	var controller := TowerController.new();controller.tutorial = true;controller.guild = GuildManager.new(run)
	for room in run.tower.map.rooms.values():
		for spawn in room.encounter.enemies:
			var enemy: EnemyRoomState = room.enemy_state[spawn.enemy_id];enemy.spawn = spawn;enemy.combat_stats = TowerEnemyStatsAssembler.assemble(controller.guild.definition(spawn.unit_type_id), spawn)
	for pair in [["map", controller.generator.rng], ["content", controller.content_rng], ["combat", controller.combat_rng]]:
		var r: Array = saved.rng[pair[0]];pair[1].seed = String(r[0]).to_int();pair[1].state = String(r[1]).to_int()
	controller.content = TowerContentService.new(controller.guild, controller.content_rng)
	return controller

## The scenario's locked rooms, turning-point rooms and room names on a run (fresh or loaded).
static func mark(controller: TowerController, world: Dictionary, unlocked: Array = []) -> void:
	controller.locked_rooms.clear();controller.tutorial_turning.clear();controller.tutorial_no_rewards.clear();controller.tutorial_no_conquest.clear()
	for depth in range(world.get("floors", []).size()):
		var floor: Dictionary = world.floors[depth]
		if not floor.get("conquest", true):controller.tutorial_no_conquest.append(depth)
		for spec in floor.get("rooms", []):
			if spec.get("turning_points", false):controller.tutorial_turning.append(String(spec.id))
			if spec.get("no_rewards", false):controller.tutorial_no_rewards.append(String(spec.id))
			if spec.get("locked", false) and not String(spec.id) in unlocked:controller.locked_rooms.append(String(spec.id))
			if spec.has("alias"):TutorialTargets.alias(String(spec.alias), "room:" + String(spec.id))
## A random playable unit of a grade (its recruit price tier), not one the room already lists;
## a new one each time the tutorial starts.
static func _random_of_grade(grade: int, listed: Array) -> int:
	var taken: Array = listed.filter(func(r):return r.has("type")).map(func(r):return int(r.type))
	var pool: Array = CharacterCatalog.playable().filter(func(t):return CharacterCatalog.all()[t].recruit_tokens == grade and not t in taken)
	if pool.is_empty():return 0
	var rng := RandomNumberGenerator.new();rng.randomize()
	return pool[rng.randi_range(0, pool.size() - 1)]
