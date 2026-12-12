class_name MultiMatch
extends RefCounted
## 1대1 멀티 대전 (단계 1: the opponent is a bot on this phone; the network comes in stage 2).
## Each round: ROOMS (상점 · 길드원 모집 · 이벤트 (both players get the same kind) · 길드 휴식소 ·
## 토큰상점, up to ROOM_TIME s, or until both press 전투 준비) → PREP (cards and deployment, up to
## PREP_TIME s, or until both press 확정) → BATTLE (player 0's phone computes it) → RESULT (the
## loser loses LOSS_HP player HP and picks a reward; a draw counts as a loss for both) → next round.
## Every new round pays the start gold and tokens again. Unit deaths cost no player HP, and every unit is back at full HP after the battle. A player at
## 0 HP, or with no unit to deploy when PREP starts, loses the match.
## Players act through rooms_ready / submit / pick_reward / reroll_reward / next_ready. Over the
## network (MultiNet) the host's match runs the phases and the battle; the guest's match is a
## `follower`: its actions go out through `sent` and the host's phases come back through `follow`.
signal changed
signal sent(message: Dictionary)
enum Phase { ROOMS, PREP, BATTLE, RESULT, OVER }
const ROOM_TIME: float = 150
const PREP_TIME: float = 120
const LOSS_HP: float = 12
const REWARD_CHOICES: int = 4
const REWARD_REROLL: int = 100
const REWARD_REROLL_STEP: int = 150
const START_UNITS: int = 2
## The host waits this long past 2:00 for the other phone's deployment.
const REMOTE_GRACE: float = 8
## The random event room (토큰상점 has its own room).
const EVENTS: Array[StringName] = [&"prediction", &"hotSpring", &"supply", &"mangoSapling", &"gambler"]
const ROOMS: Array = [[RoomType.SHOP, &""], [RoomType.RECRUIT, &""], [RoomType.EVENT, &"random"], [RoomType.REST, &""], [RoomType.EVENT, &"tokenShop"]]
var players: Array[TowerController] = []
var rng := RandomNumberGenerator.new()
var phase: Phase = Phase.ROOMS
var round_no: int = 0
var time_left: float = ROOM_TIME
var ready: Array[bool] = [false, false]
## Each player's deployment for this round: [{member_id, position}] in its own board space.
var formations: Array = [[], []]
## PREP drafts (what is on the board now), used when the time runs out before 확정.
var drafts: Array = [[], []]
## Every player-HP heal in 멀티 대전 (rest, 보물상자, rewards).
const PLAYER_HEAL: int = 5
var rewards: Array = [[], []]
var reward_rerolls: Array[int] = [0, 0]
## Last battle: 0 / 1 won, -1 draw.
var last_winner: int = -1
## The match: 0 / 1 won, -1 draw (while OVER).
var winner: int = -1
var bot: MultiBot
var match_seed: int = 0
## Guest: the host runs the phases; this match follows them.
var follower: bool = false
## Host: the seat played on the other phone (-1: none).
var remote: int = -1
## This phone's seat.
var local: int = 0
var battle_seed: int = 0
## The tower's start gold and tokens: paid again at every new round.
var start_gold: int = 0
var start_tokens: int = 0

func _init(seed_value: int = 1) -> void:
	match_seed = seed_value;rng.seed = seed_value
	for i in range(2):players.append(_make_player(seed_value + i * 7919, i))
	start_gold = players[0].guild.state.gold;start_tokens = players[0].guild.state.tokens
	# One run id for the battle (placements from both guilds share it), the same on both phones;
	# the member ids differ.
	for c in players:c.guild.state.run_id = "pvp_%d" % seed_value
	_open_round()

## A tower run (gold, tokens, cards and HP as the tower starts) with START_UNITS random 1-token units.
func _make_player(seed_value: int, index: int) -> TowerController:
	var c := TowerController.new()
	c.new_run(seed_value, seed_value ^ 0x35a921)
	var state: RunState = c.guild.state
	state.guild_members.clear();state.last_formation = FormationState.new()
	state.next_member_number = 1 + index * 500000
	var cheap: Array = CharacterCatalog.playable().filter(func(t):return CharacterCatalog.all()[t].recruit_tokens == 1)
	for i in range(START_UNITS):c.guild.create_member(cheap[rng.randi_range(0, cheap.size() - 1)])
	state.tower.map = TowerMapState.new()
	return c

## A new floor of rooms for each player (the same event for both).
func _open_round() -> void:
	round_no += 1
	# The same event on both phones.
	var pick := RandomNumberGenerator.new();pick.seed = match_seed * 1013 + round_no
	var event: StringName = EVENTS[pick.randi_range(0, EVENTS.size() - 1)]
	for c in players:
		var state: RunState = c.guild.state;var map: TowerMapState = state.tower.map
		if round_no > 1:state.gold += start_gold;state.tokens += start_tokens
		var floor := FloorState.new();floor.floor_index = map.floors.size();floor.chapter_index = 1;floor.unlocked = true
		# No tower floor conquest (its heal and bonus) when every room is used.
		floor.conquered = true
		for lane in range(ROOMS.size()):
			var room := RoomState.new("%d:%d" % [floor.floor_index, lane])
			room.floor_index = floor.floor_index;room.lane = lane;room.room_type = ROOMS[lane][0];room.source_run_id = state.run_id
			room.event_type = event if ROOMS[lane][1] == &"random" else ROOMS[lane][1];room.trials_set = true
			map.rooms[room.room_id] = room;floor.room_ids.append(room.room_id)
			if room.room_type == RoomType.RECRUIT:c.content.ensure_recruit(room)
		map.floors.append(floor)
		state.tower.unlocked_floor = floor.floor_index;state.strategy_progress.current_depth = floor.floor_index
		state.tower.phase = &"route";state.tower.selected_room_id = ""
	phase = Phase.ROOMS;time_left = ROOM_TIME;ready = [false, false]
	changed.emit()
	if bot != null:bot.act(self)

func advance(dt: float) -> void:
	if phase not in [Phase.ROOMS, Phase.PREP]:return
	time_left -= dt
	if time_left > 0:return
	if follower:
		# The host moves the rooms on; this phone's deployment goes in when its 2:00 is up.
		if phase == Phase.PREP and not ready[local]:submit(local, drafts[local] if not drafts[local].is_empty() else auto_formation(local))
		return
	if phase == Phase.ROOMS:_enter_prep()
	else:
		for i in range(2):
			if ready[i] or i == remote and time_left > -REMOTE_GRACE:continue
			submit(i, drafts[i] if not drafts[i].is_empty() else auto_formation(i))

## 전투 준비 pressed in the rooms.
func rooms_ready(i: int) -> void:
	if phase != Phase.ROOMS or ready[i]:return
	ready[i] = true
	if follower:sent.emit({"t": "rooms_ready"});changed.emit();return
	if ready[0] and ready[1]:_enter_prep()
	else:changed.emit()

func _enter_prep() -> void:
	# Whatever room a player is in closes.
	for c in players:
		c.guild.state.tower.phase = &"deploy";c.guild.state.card_loadout.clear()
	var empty: Array = range(2).filter(func(i):return players[i].guild.living_members().is_empty())
	if not empty.is_empty() and not follower:
		_finish(-1 if empty.size() == 2 else 1 - empty[0]);return
	phase = Phase.PREP;time_left = PREP_TIME;ready = [false, false];formations = [[], []];drafts = [[], []]
	changed.emit()
	if bot != null:bot.act(self)

## 확정: the player's deployment ([{member_id, position}]); empty means every unit placed for it.
func submit(i: int, formation: Array) -> void:
	if phase != Phase.PREP or ready[i]:return
	formations[i] = formation if not formation.is_empty() else auto_formation(i)
	ready[i] = true
	if follower:sent.emit({"t": "submit", "formation": formations[i]});changed.emit();return
	if ready[0] and ready[1]:
		# A side with nothing to deploy loses the match.
		var empty: Array = range(2).filter(func(p):return formations[p].is_empty())
		if not empty.is_empty():_finish(-1 if empty.size() == 2 else 1 - empty[0]);return
		battle_seed = rng.randi();phase = Phase.BATTLE
	changed.emit()

## Living units in columns from the front of the player's side (as many as it may send out).
func auto_formation(i: int) -> Array:
	var guild: GuildManager = players[i].guild
	var plan := DeploymentPlan.new(guild);plan.sortie_rule = func():return GrowthRules.sortie_limit(guild.state)
	var spots: Array[Vector2] = []
	for x in [330, 250, 170, 90]:
		for y in [400, 320, 480, 240, 560, 160, 640]:spots.append(Vector2(x, y))
	for member in guild.living_members():
		for spot in spots:
			if plan.place(member.member_id, spot) == DeploymentRules.Code.OK:spots.erase(spot);break
	return plan.entries().map(func(e):return {"member_id": e.member_id, "position": e.position})

## Starts this round's battle on `battle` (already in the tree): player 0 on the left as team 0,
## player 1 mirrored on the right as team 1.
func launch(battle: BattleManager, seed_value: int) -> bool:
	if phase != Phase.BATTLE or battle == null or battle.started:return false
	var placements: Array[Dictionary] = []
	for i in range(2):
		var guild: GuildManager = players[i].guild
		for f in formations[i]:
			var at: Vector2 = f.position if i == 0 else Vector2(ArenaMap.BOARD - f.position.x, f.position.y)
			var p: Dictionary = BattleUnitFactory.guild_placement(guild, f.member_id, at, i)
			if not p.is_empty():placements.append(p)
	battle.common_combat_enabled = true;battle.full_characters_enabled = true
	battle.room_id = "pvp:%d" % round_no;battle.synergy_guild = players[0].guild
	if not battle.start_battle(placements, seed_value):return false
	battle.enable_turning_points(players[0].guild)
	# The next 전투 준비 starts from this deployment, as in the tower.
	for i in range(2):
		var kept := FormationState.new()
		for f in formations[i]:kept.entries.append(DeploymentEntry.new(f.member_id, f.position, 0))
		players[i].guild.state.last_formation = kept
	battle.battle_finished.connect(settle)
	return true

## The battle's end: HP for the loser (both on a draw), rewards to pick, every unit restored.
func settle(result: BattleResult) -> void:
	# The guest's replay of the battle waits for the host's result.
	if phase != Phase.BATTLE or follower:return
	_settle(result.winner_team if result.end_reason in [BattleEndReason.Value.VICTORY, BattleEndReason.Value.DEFEAT] else -1)

func _settle(won: int) -> void:
	last_winner = won
	for i in range(2):
		var state: RunState = players[i].guild.state
		for member in players[i].guild.all_members():member.current_hp = players[i].guild.member_max_hp(member)
		state.card_loadout.clear();state.tower.phase = &"route"
		rewards[i] = [];reward_rerolls[i] = 0
		if last_winner == i:continue
		state.player_hp = maxf(0, state.player_hp - LOSS_HP)
		_roll_reward(i)
	var out: Array = range(2).filter(func(i):return players[i].guild.state.player_hp <= 0)
	if not out.is_empty():_finish(-1 if out.size() == 2 else 1 - out[0]);return
	phase = Phase.RESULT;ready = [false, false]
	changed.emit()
	if bot != null:bot.act(self)

func _roll_reward(i: int) -> void:
	rewards[i] = ClearRewards.roll(rng, players[i].guild.state, ItemRewards.odds(round_no - 1), REWARD_CHOICES)
	# 멀티: player HP rewards heal PLAYER_HEAL whatever their grade.
	rewards[i] = rewards[i].map(func(r):return &"heal:common" if String(r).begins_with("heal:") else r)
func reroll_cost(i: int) -> int:return REWARD_REROLL + REWARD_REROLL_STEP * reward_rerolls[i]
func reroll_reward(i: int) -> bool:
	var state: RunState = players[i].guild.state
	if phase != Phase.RESULT or rewards[i].is_empty() or state.gold < reroll_cost(i):return false
	state.gold -= reroll_cost(i);reward_rerolls[i] += 1;_roll_reward(i)
	changed.emit();return true
func pick_reward(i: int, kind: StringName) -> Dictionary:
	if phase != Phase.RESULT or not kind in rewards[i]:return {}
	var out: Dictionary = ClearRewards.apply(kind, players[i].guild, players[i].content.inventory, "pvp:%d:%d" % [round_no, i])
	if not out.is_empty():rewards[i] = []
	changed.emit();return out

## 다음 라운드 (after the loser's reward).
func next_ready(i: int) -> void:
	if phase != Phase.RESULT or not rewards[i].is_empty() or ready[i]:return
	ready[i] = true
	if follower:sent.emit({"t": "next"});changed.emit();return
	if ready[0] and ready[1]:_open_round()
	else:changed.emit()

func _finish(won: int) -> void:
	winner = won;phase = Phase.OVER;changed.emit()

## Guest: the host's phase messages (see MultiNet).
func follow(message: Dictionary) -> void:
	match String(message.get("t", "")):
		"round":
			while round_no < int(message.round):_open_round()
			time_left = float(message.time);changed.emit()
		"prep":
			if phase == Phase.ROOMS:_enter_prep()
			time_left = float(message.time);changed.emit()
		"ready":
			for i in range(2):ready[i] = bool(message.ready[i])
			changed.emit()
		"battle":
			formations = message.formations;battle_seed = int(message.seed);ready = [true, true];phase = Phase.BATTLE
			changed.emit()
		"result":
			if phase == Phase.BATTLE:_settle(int(message.winner))
		"over":
			if phase != Phase.OVER:_finish(int(message.winner))

## A player's run as plain data (the save codec), sent to the other phone.
func snapshot(i: int) -> Dictionary:return SaveDomainCodec.new().encode(players[i].guild.state, "run")
## The other phone's run (from `snapshot`) in place of this match's copy of it.
func load_state(i: int, data: Variant) -> bool:
	var codec := SaveDomainCodec.new();var run = codec.decode(data, "run")
	if run == null or not codec.error.is_empty():return false
	var c: TowerController = players[i];c.guild = GuildManager.new(run);c.content = TowerContentService.new(c.guild, c.content_rng)
	return true
