class_name MultiMatch
extends RefCounted
## 1대1 멀티 대전 (단계 1: the opponent is a bot on this phone; the network comes in stage 2).
## Each round: ROOMS (상점 · 길드원 모집 · 이벤트 (both players get the same kind) · 길드 휴식소 ·
## 토큰상점, up to ROOM_TIME s, or until both press 전투 준비) → PREP (cards and deployment, up to
## PREP_TIME s, or until both press 확정) → BATTLE (player 0's phone computes it) → RESULT (the
## loser loses LOSS_HP player HP and 1 more for each enemy unit left alive, and picks a reward; a
## draw counts as a loss for both) → next round. The result pays the next round's ROUND_GOLD and
## start tokens at once, ROUND_GOLD_STEP gold and ROUND_TOKEN_STEP tokens more each round
## (LOSER_BONUS times as much after a loss); a new round raises the roster and recruit odds one level.
## Units keep their HP and deaths from battle to battle, as in the tower. A player at 0 HP, or
## with no unit to deploy when PREP starts, loses the match.
## Players act through rooms_ready / submit / pick_reward / reroll_reward / next_ready. Over the
## network (MultiNet) the host's match runs the phases and the battle; the guest's match is a
## `follower`: its actions go out through `sent` and the host's phases come back through `follow`.
signal changed
signal sent(message: Dictionary)
## A chat line (CHAT index) from player `player`.
signal said(player: int, line: int)
signal profile_changed
## A turning point message for the other phone (MultiNet sends it).
signal turning_sent(message: Dictionary)
enum Phase { ROOMS, PREP, BATTLE, RESULT, OVER }
const ROOM_TIME: float = 150
const PREP_TIME: float = 120
const LOSS_HP: float = 15
const ROUND_GOLD: int = 1600
const LOSER_BONUS: float = 1.7
## Each later round pays this much more than the one before.
const ROUND_GOLD_STEP: int = 600
const ROUND_TOKEN_STEP: int = 2
const REWARD_CHOICES: int = 4
const REWARD_REROLL: int = 100
const REWARD_REROLL_STEP: int = 150
const START_UNITS: int = 2
## A player name is at most this many letters.
const NAME_LIMIT: int = 7
## 정해진 채팅: the only lines a player can send.
const CHAT: Array[String] = ["덤벼보시지!", "안녕!", "빨리해!", "최강의 길드를 만들었어!", "겨우 그거야?", "각오해!", "운이 없네..", "떴다!!", "말도 안돼!", "컷", "GG", "하하", "?", "ㅋㅋ", "캐리", "한 라운드만 봐주세요..", "그래", "제발!", "봐줄게", "고마워!", "이걸 지네", "아"]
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
## The tower's start tokens: paid again at every new round.
var start_tokens: int = 0
## Player HP each side lost in the last battle (0: it won).
var hp_lost: Array[int] = [0, 0]
## What the last result paid each player for the next round: Vector2i(gold, tokens).
var round_pay: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO]
var battle: BattleManager
## The bot answers a chat line after this many seconds (-1: no answer due).
var bot_reply: float = -1
## Turning point messages for a battle that has not started here yet.
var turning_inbox: Array = []
## What each player's synergies paid after the last battle (lines for the result page).
var synergy_notes: Array = [[], []]
## Each player's icon (a unit type, -1: none) and name.
var profiles: Array = [{"icon": -1, "name": ""}, {"icon": -1, "name": ""}]

func _init(seed_value: int = 1) -> void:
	match_seed = seed_value;rng.seed = seed_value
	for i in range(2):players.append(_make_player(seed_value + i * 7919, i))
	start_tokens = players[0].guild.state.tokens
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
	# No enemy special strategies here: no card that removes one.
	state.strategy_cards.assign(state.strategy_cards.filter(func(card):return StrategyCardCatalog.get_card(card.kind).disrupt == &""))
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
		if round_no > 1:
			if GrowthRules.roster_cost(state) >= 0:state.roster_level += 1
			if GrowthRules.odds_cost(state) >= 0:state.odds_level += 1
		var floor := FloorState.new();floor.floor_index = map.floors.size();floor.chapter_index = 1;floor.unlocked = true
		# No tower floor conquest (its heal and bonus) when every room is used.
		floor.conquered = true
		for lane in range(ROOMS.size()):
			var room := RoomState.new("%d:%d" % [floor.floor_index, lane])
			room.floor_index = floor.floor_index;room.lane = lane;room.room_type = ROOMS[lane][0];room.source_run_id = state.run_id
			room.event_type = event if ROOMS[lane][1] == &"random" else ROOMS[lane][1];room.trials_set = true
			room.publicly_visible = true # every room of the round is shown from the start
			map.rooms[room.room_id] = room;floor.room_ids.append(room.room_id)
		map.floors.append(floor)
		state.tower.unlocked_floor = floor.floor_index;state.strategy_progress.current_depth = floor.floor_index
		state.tower.phase = &"route";state.tower.selected_room_id = ""
	phase = Phase.ROOMS;time_left = ROOM_TIME;ready = [false, false]
	changed.emit()
	if bot != null:bot.act(self)

func advance(dt: float) -> void:
	if bot_reply >= 0:
		bot_reply -= dt
		if bot_reply < 0:say(bot.index, randi() % CHAT.size())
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

func set_profile(i: int, icon: int, name: String) -> void:
	profiles[i] = {"icon": icon if icon in CharacterCatalog.playable() else -1, "name": name.strip_edges().left(NAME_LIMIT)}
	profile_changed.emit()

## Player `i` sends chat line `line`; the bot answers with a random line.
func say(i: int, line: int) -> void:
	if line < 0 or line >= CHAT.size():return
	said.emit(i, line)
	if bot != null and i != bot.index and bot_reply < 0:bot_reply = randf_range(1.0, 2.5)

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
func launch(on: BattleManager, seed_value: int) -> bool:
	if phase != Phase.BATTLE or on == null or on.started:return false
	battle = on
	var placements: Array[Dictionary] = []
	for i in range(2):
		var guild: GuildManager = players[i].guild
		for f in formations[i]:
			var at: Vector2 = f.position if i == 0 else Vector2(ArenaMap.BOARD - f.position.x, f.position.y)
			var p: Dictionary = BattleUnitFactory.guild_placement(guild, f.member_id, at, i)
			if not p.is_empty():placements.append(p)
	battle.common_combat_enabled = true;battle.full_characters_enabled = true
	battle.room_id = "pvp:%d" % round_no;battle.synergy_guild = players[0].guild
	# Each side's synergies come from its own guild.
	battle.synergy_guilds = {0: players[0].guild, 1: players[1].guild}
	battle.endgame_at = EndgamePhase.START
	if not battle.start_battle(placements, seed_value):return false
	_enable_turning()
	if follower:battle.pacer = pace_steps
	# The next 전투 준비 starts from this deployment, as in the tower.
	for i in range(2):
		var kept := FormationState.new()
		for f in formations[i]:kept.entries.append(DeploymentEntry.new(f.member_id, f.position, 0))
		players[i].guild.state.last_formation = kept
	battle.battle_finished.connect(settle)
	battle.unit_died.connect(_card_bounty)
	return true

## 현상금 (strategy card): a unit killed in its time pays the card's player its gold (paid at the
## result, from the fallen unit's snapshot).
func _card_bounty(unit, _source) -> void:
	if unit.alive or unit.state_value("cardBountyTime") <= 0:return
	unit.set_state("cardBountyPaid", unit.state_value("cardBountyPaid") + unit.state_value("cardBountyGold"));unit.set_state("cardBountyTime", 0.0)

## Turning points for both players: each has its hand (team 0 first, the same on both phones);
## this phone's player drives them (battle.turning). Over the network the host decides each
## turning point and the guest repeats it; the bot plays its cards when one opens.
func _enable_turning() -> void:
	if battle.finished:return
	var hands: Array = [TurningPointManager.new(battle, players[0].guild, 0), TurningPointManager.new(battle, players[1].guild, 1)]
	hands[0].pair(hands[1])
	var mine: TurningPointManager = hands[local]
	mine.follower = follower;mine.remote = remote >= 0
	if bot != null:mine.bot = bot.play_cards
	mine.sent.connect(func(m):m.round = round_no;turning_sent.emit(m))
	battle.turning = mine
	for m in turning_inbox.filter(func(v):return int(v.get("round", 0)) == round_no):mine.receive(m)
	turning_inbox.clear()

## Guest: the host's battle clock [round, elapsed, running, received at (usec)], from its ticks.
var host_clock: Array = []
## The host's battle clock (MultiNet sends it a few times a second during the battle).
func clock_message(message: Dictionary) -> void:
	if follower:host_clock = [int(message.get("round", 0)), float(message.get("e", 0)), bool(message.get("run", false)), Time.get_ticks_usec()]
## Guest: physics steps for this tick, catching up (up to 4) when its battle is behind the host's
## and holding (0) when it is ahead; 1 otherwise.
const PACE_SLACK: float = .12
func pace_steps() -> int:
	if not follower or host_clock.size() < 4 or int(host_clock[0]) != round_no or not is_instance_valid(battle) or battle.clock.state != BattleClock.State.NORMAL:return 1
	var since: float = minf((Time.get_ticks_usec() - int(host_clock[3])) / 1e6, .3) if host_clock[2] else 0.0
	var gap: float = float(host_clock[1]) + since - battle.clock.elapsed
	if gap > PACE_SLACK:return mini(1 + int(gap * Engine.physics_ticks_per_second), 4)
	if gap < -PACE_SLACK:return 0
	return 1

## A turning point message from the other phone.
func turning_message(message: Dictionary) -> void:
	var at: int = int(message.get("round", 0))
	if at < round_no:return
	if at == round_no and phase == Phase.BATTLE and is_instance_valid(battle) and battle.started and battle.turning != null:battle.turning.receive(message)
	else:turning_inbox.append(message)

## The battle's end: the units' HP and deaths carry on, HP for the loser (both on a draw), rewards
## to pick.
func settle(result: BattleResult) -> void:
	# The guest's replay of the battle waits for the host's result.
	if phase != Phase.BATTLE or follower:return
	_settle(result.winner_team if result.end_reason in [BattleEndReason.Value.VICTORY, BattleEndReason.Value.DEFEAT] else -1, outcome())

## Each side's deployed units as they ended the battle: [{member_id: unit snapshot}, ...] (sent to
## the guest with the result).
func outcome() -> Array:
	var out: Array = [{}, {}]
	if not is_instance_valid(battle):return out
	for unit in battle.units:
		if unit.team in [0, 1] and not unit.source_member_id.is_empty() and not unit.data.type_id in CharacterCatalog.SUMMON_TYPES:
			var snap: Dictionary = UnitStateCodec.snapshot(unit)
			# 현상금 and 탐욕 gold this unit earned.
			if not snap.is_empty():snap.bounty = int(unit.state_value("bountyGold"));snap.greed = ItemEffects.greed_gold(unit);snap.card_bounty = int(unit.state_value("cardBountyPaid"))
			if not snap.is_empty():out[unit.team][unit.source_member_id] = snap
	return out

func _settle(won: int, units: Array = [{}, {}]) -> void:
	last_winner = won
	var alive: Array = units.map(func(side):return side.values().filter(func(s):return float(s.current_hp) > 0).size())
	for i in range(2):
		var state: RunState = players[i].guild.state
		for id in units[i]:
			var member: GuildMemberState = players[i].guild.get_member(id)
			if member != null:UnitStateCodec.restore(member, units[i][id])
		players[i].guild.clamp_member_hp()
		_settle_synergies(i, units)
		# A battle brings every strategy card cooldown one round closer (not the cards it took in).
		state.count_card_win(state.card_loadout)
		state.card_loadout.clear();state.tower.phase = &"route"
		rewards[i] = [];reward_rerolls[i] = 0;hp_lost[i] = 0
		if last_winner == i:continue
		var before: float = state.player_hp
		state.player_hp = maxf(0, state.player_hp - LOSS_HP - alive[1 - i]);hp_lost[i] = roundi(before - state.player_hp)
		_roll_reward(i)
	var out: Array = range(2).filter(func(i):return players[i].guild.state.player_hp <= 0)
	if not out.is_empty():_finish(-1 if out.size() == 2 else 1 - out[0]);return
	# The next round's gold and tokens come with the result (more for the loser).
	for i in range(2):
		var bonus: float = LOSER_BONUS if hp_lost[i] > 0 else 1.0
		var step: int = round_no - 1
		round_pay[i] = Vector2i(roundi((ROUND_GOLD + ROUND_GOLD_STEP * step) * bonus), roundi((start_tokens + ROUND_TOKEN_STEP * step) * bonus))
		players[i].guild.state.gold += round_pay[i].x;players[i].guild.state.tokens += round_pay[i].y
	phase = Phase.RESULT;ready = [false, false]
	changed.emit()
	if bot != null:bot.act(self)

## The synergies that pay after a battle (열정 EXP, 크리스마스 선물, 도시 월급, 마법 토큰, 행운), for
## player `i` (team i). Their draws use a generator of their own, the same on both phones.
func _settle_synergies(i: int, units: Array) -> void:
	var fought: Dictionary = units[i]
	synergy_notes[i] = []
	if not is_instance_valid(battle):return
	var guild: GuildManager = players[i].guild
	var won: bool = last_winner == i
	var result := BattleResult.new();result.end_reason = BattleEndReason.Value.VICTORY if won else BattleEndReason.Value.DEFEAT
	result.participating_member_ids.assign(fought.keys())
	result.surviving_member_ids.assign(fought.keys().filter(func(id):return float(fought[id].current_hp) > 0))
	var draw := RandomNumberGenerator.new();draw.seed = battle_seed + 7919 * (i + 1)
	var notes: Array = []
	# 현상금 · 탐욕 gold, and the items that grow or pay after a battle (승전의 술잔, 황금 거위...).
	var bounty: int = 0;var greed: int = 0
	for id in fought:bounty += int(fought[id].get("bounty", 0));greed += int(fought[id].get("greed", 0))
	guild.state.gold += bounty + greed
	if bounty > 0:notes.append("현상금 +%d G" % bounty)
	if greed > 0:notes.append("탐욕 +%d G" % greed)
	var card_gold: int = 0
	for id in units[1 - i]:card_gold += int(units[1 - i][id].get("card_bounty", 0))
	guild.state.gold += card_gold
	if card_gold > 0:notes.append("현상금 카드 +%d G" % card_gold)
	var items: Dictionary = BuildItems.settle(guild, result)
	if int(items.gold) > 0:notes.append("황금 거위 +%d G" % int(items.gold))
	var exp: int = SynergyCatalog.settle_victory(guild, result, battle, i)
	var trained: int = BattlePassives.train(battle, guild, result, i)
	if exp > 0:notes.append("열정 EXP +%d" % exp)
	if trained > 0:notes.append("훈련 교본 EXP +%d" % trained)
	notes.append(SynergyCatalog.christmas_gift(guild, battle, draw, i).get("text", ""))
	notes.append(SynergyCatalog.settle_city(guild, battle, result.end_reason, null, draw, i).get("text", ""))
	notes.append(SynergyCatalog.settle_magic(guild, battle, result.end_reason, null, draw, i).get("text", ""))
	notes.append(SynergyCatalog.settle_luck(guild, battle, won, i).get("text", ""))
	synergy_notes[i] = notes.filter(func(t):return not String(t).is_empty())

func _roll_reward(i: int) -> void:
	# No player-HP reward in 멀티 대전.
	var rolled: Array = ClearRewards.roll(rng, players[i].guild.state, ItemRewards.run_odds(players[i].guild.state, round_no - 1), REWARD_CHOICES + 4)
	rewards[i] = rolled.filter(func(r):return not String(r).begins_with("heal:")).slice(0, REWARD_CHOICES)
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
			formations = message.formations;battle_seed = int(message.seed);ready = [true, true];phase = Phase.BATTLE;host_clock = []
			changed.emit()
		"result":
			# A result sent again after a rejoin settles only the battle it belongs to.
			if phase == Phase.BATTLE and int(message.get("round", round_no)) == round_no:_settle(int(message.winner), message.get("units", [{}, {}]))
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
