class_name MultiMatch
extends RefCounted
## 멀티 대전 for 2 to MAX_PLAYERS players (people and bots), played like an auto battler.
## Each round: ROOMS (상점 · 길드원 모집 · 이벤트 (every player gets the same kind) · 길드 휴식소 ·
## 토큰상점, up to ROOM_TIME s, or until everyone presses 전투 준비) → PREP (cards and deployment,
## up to PREP_TIME s, or until everyone presses 확정) → BATTLE → RESULT → next round.
## The players still in are paired at random each round (a repeat of the last opponent is avoided
## when it can be); with an odd number, the one left over fights the 분신 of another player: a copy
## of that player's guild and deployment that only it fights (the copied player is not touched).
## The loser of a battle loses LOSS_HP player HP and 1 more for each enemy unit left alive; the
## loser picks a reward; a draw counts as a loss for both. The next round starts once every player
## still in has pressed 다음 라운드 (a loser after its reward). The result pays the next round's ROUND_GOLD and
## start tokens at once, ROUND_GOLD_STEP gold and ROUND_TOKEN_STEP tokens more each round
## (LOSER_BONUS times as much after a loss); a new round fills the 모집 강화 gauge (ROUND_ODDS_GAUGE).
## Units keep their HP and deaths from battle to battle, as in the tower. A player at 0 HP, or
## with no unit to deploy when PREP starts, is out (its place is the number of players still in);
## the last one in wins (1위).
## Players act through rooms_ready / submit / pick_reward / reroll_reward / next_ready. Over the
## network (MultiNet) player 0's phone (the host) runs the phases; the others' matches are
## `follower`s: their actions go out through `sent` and the host's phases come back through
## `follow`. Each battle is computed by one phone (`authority`: the lower of its people, the host
## for bots only); the other person in it replays it and the host settles the round once every
## battle's result is in.
signal changed
signal sent(message: Dictionary)
## A chat line (CHAT index) from player `player`.
signal said(player: int, line: int)
signal profile_changed
## A turning point message for the other phone in this phone's battle (MultiNet sends it).
signal turning_sent(message: Dictionary)
enum Phase { ROOMS, PREP, BATTLE, RESULT, OVER }
const MAX_PLAYERS: int = 4
const ROOM_TIME: float = 150
const PREP_TIME: float = 120
const LOSS_HP: float = 15
const ROUND_GOLD: int = 800
const LOSER_BONUS: float = 1.7
## 이자: going into the next round, INTEREST G per 1000 G held (up to INTEREST_MAX thousands).
const INTEREST: int = 500
const INTEREST_MAX: int = 10
static func interest(gold: int) -> int:return mini(maxi(gold, 0) / 1000, INTEREST_MAX) * INTEREST
## 봇: its units deal this much of their damage; a loss to a bot costs this much of the HP.
const BOT_DAMAGE: float = .8
const BOT_LOSS: float = .5
## 모집 강화 gauge gold given each round: this x (round x 2).
const ROUND_ODDS_GAUGE: int = 100
## Each later round pays this much more than the one before.
const ROUND_GOLD_STEP: int = 250
const ROUND_TOKEN_STEP: int = 2
const REWARD_CHOICES: int = 4
const REWARD_REROLL: int = 100
const REWARD_REROLL_STEP: int = 150
const START_UNITS: int = 2
## A player name is at most this many letters.
const NAME_LIMIT: int = 7
## 정해진 채팅: the only lines a player can send.
const CHAT: Array[String] = ["덤벼보시지!", "안녕!", "빨리해!", "최강의 길드를 만들었어!", "겨우 그거야?", "각오해!", "운이 없네..", "떴다!!", "말도 안돼!", "컷", "GG", "하하", "?", "ㅋㅋ", "캐리", "한 라운드만 봐주세요..", "그래", "제발!", "봐줄게", "고마워!", "이걸 지네", "아"]
## The host waits this long past 2:00 for the other phones' deployments.
const REMOTE_GRACE: float = 8
## The host's battles with no person in them (bots only) run this many steps a frame, unseen.
const HIDDEN_STEPS: int = 30
## The random event room (토큰상점 has its own room).
const EVENTS: Array[StringName] = [&"prediction", &"hotSpring", &"supply", &"mangoSapling", &"gambler", &"abandonedShop", &"mushroom", &"witchHut", &"altar", &"astrologer", &"arena", &"innerMirror", &"redContract", &"cathedral"]
const ROOMS: Array = [[RoomType.SHOP, &""], [RoomType.RECRUIT, &""], [RoomType.EVENT, &"random"], [RoomType.REST, &""], [RoomType.EVENT, &"tokenShop"]]
var players: Array[TowerController] = []
var count: int = 2
var rng := RandomNumberGenerator.new()
var phase: Phase = Phase.ROOMS
var round_no: int = 0
var time_left: float = ROOM_TIME
var ready: Array[bool] = []
## Each player's deployment for this round: [{member_id, position}] in its own board space.
var formations: Array = []
## PREP drafts (what is on the board now), used when the time runs out before 확정.
var drafts: Array = []
var rewards: Array = []
var reward_rerolls: Array[int] = []
## The local player's last battle: the winner's player index (-1 draw; the 분신's player when it won).
var last_winner: int = -1
## The match: the last player in (-1: the last ones went out together) (while OVER).
var winner: int = -1
var bots: Array[MultiBot] = []
## The first bot (a match with one bot).
var bot: MultiBot:
	get:return bots[0] if not bots.is_empty() else null
	set(value):
		bots.clear()
		if value != null:bots.append(value)
var match_seed: int = 0
## Not the host: the host runs the phases; this match follows them.
var follower: bool = false
## The host's player (0 until the host leaves the match and another phone takes over).
var host_index: int = 0
## Host: the players played on other phones.
var remotes: Array[int] = []
## The first other phone's player (-1: none).
var remote: int:
	get:return remotes[0] if not remotes.is_empty() else -1
	set(value):
		remotes.clear()
		if value >= 0:remotes.append(value)
## This phone's player.
var local: int = 0
var battle_seed: int = 0
## The tower's start tokens: paid again at every new round.
var start_tokens: int = 0
## Player HP each player lost in the last battle (0: it won).
var hp_lost: Array[int] = []
## What the last result paid each player for the next round: Vector2i(gold, tokens).
var round_pay: Array[Vector2i] = []
## The local player's battle.
var battle: BattleManager
## The battles this phone runs, by pair.
var battles: Dictionary = {}
## Where the host's unseen battles (bots only) run (MultiScreen sets it).
var stage: Node
## A bot answers a chat line after this many seconds (-1: no answer due).
var bot_reply: float = -1
## Turning point messages for a battle that has not started here yet.
var turning_inbox: Array = []
## What each player's synergies paid after the last battle (lines for the result page).
var synergy_notes: Array = []
## Each player's icon (a unit type, -1: none) and name.
var profiles: Array = []
## Players out of the match, and their places (1: the winner; 0: still in).
var out: Array[bool] = []
var places: Array[int] = []
## This round's battles: {a, b, ghost} (a stands on the left as team 0; with `ghost`, b is the 분신).
var pairs: Array = []
## Each pair's result: {winner (player index, -1 draw), units [{member_id: snapshot}, {}]}.
var results: Dictionary = {}
## Each player's last opponent (-1: none).
var last_foe: Array[int] = []
## The 분신 guilds of this round, by pair.
var ghosts: Dictionary = {}

func _init(seed_value: int = 1, player_count: int = 2) -> void:
	match_seed = seed_value;rng.seed = seed_value;count = clampi(player_count, 2, MAX_PLAYERS)
	for i in range(count):players.append(_make_player(seed_value + i * 7919, i))
	start_tokens = players[0].guild.state.tokens
	# One run id for the battle (placements from both guilds share it), the same on every phone;
	# the member ids differ.
	for c in players:c.guild.state.run_id = "pvp_%d" % seed_value
	for i in range(count):
		reward_rerolls.append(0);hp_lost.append(0);round_pay.append(Vector2i.ZERO);out.append(false);places.append(0);last_foe.append(-1)
		formations.append([]);drafts.append([]);rewards.append([]);synergy_notes.append([]);profiles.append({"icon": -1, "name": ""})
	_open_round()

func _reset_ready() -> void:ready.assign(range(count).map(func(_i):return false))
## Everyone still in is ready.
func _all_ready() -> bool:return range(count).all(func(i):return out[i] or ready[i])
func alive() -> Array:return range(count).filter(func(i):return not out[i])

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

## The round's event: every event comes once before any comes again (by weight among those not
## yet met, so the frequent ones tend to come first), then a new cycle. The same on every phone.
static func round_event(seed_value: int, r: int) -> StringName:
	var seen: Array = [];var event: StringName = &""
	for i in range(1, r + 1):
		if seen.size() >= EVENTS.size():seen.clear()
		var pick := RandomNumberGenerator.new();pick.seed = seed_value * 1013 + i
		event = TowerController.pick_event(pick, EVENTS.filter(func(e):return not e in seen));seen.append(event)
	return event
## A new floor of rooms for each player (the same event for all), and the round's pairs.
func _open_round() -> void:
	round_no += 1;watch_logs = [];watch_clocks = {};watch_pair = -1;watching = null
	# The same event on every phone.
	var pick := RandomNumberGenerator.new();pick.seed = match_seed * 1013 + round_no
	var event: StringName = round_event(match_seed, round_no)
	# 도시의 영웅 일당: a bot cashes out at each even round (people choose on their own phone).
	if round_no % 2 == 0:
		for b in bots:
			if SynergyCatalog.salary(players[b.index].guild.state) > 0:SynergyCatalog.cash_out(players[b.index].guild.state, pick, true)
	for c in players:
		var state: RunState = c.guild.state;var map: TowerMapState = state.tower.map
		# 이자 on the gold held as the next round starts.
		if round_no > 1:state.gold += interest(state.gold)
		# 작은 금 목걸이: gold as the round starts.
		state.gold += ArtifactCatalog.round_gold(state)
		if round_no > 1:MagicShopRules.on_floor(state, true)
		# 정복자의 왕관: no floors to conquer in 대전, so it grows each time a round passes.
		if round_no > 1:BuildItems.on_floor_conquered(c.guild)
		# 모집 강화: every round fills the gauge with 100 x (round x 2) G for free.
		GrowthRules.fill_odds(state, ROUND_ODDS_GAUGE * round_no * 2)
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
	_clear_battles();_pair_up()
	phase = Phase.ROOMS;time_left = ROOM_TIME;_reset_ready()
	changed.emit()
	_bots_act()

func _bots_act() -> void:
	if follower:return
	for b in bots:
		if not out[b.index]:b.act(self)

## This round's pairs (the same on every phone): a shuffle of the players still in, the one with
## the fewest repeats of last opponents; an odd one out fights another player's 분신.
func _pair_up() -> void:
	pairs = []
	var left: Array = alive()
	if left.size() < 2:return
	var pick := RandomNumberGenerator.new();pick.seed = match_seed * 7907 + round_no
	var best: Array = [];var best_repeats: int = 99
	for attempt in range(12):
		var order: Array = left.duplicate()
		for k in range(order.size() - 1, 0, -1):
			var j: int = pick.randi_range(0, k);var t: int = order[k]
			order[k] = order[j];order[j] = t
		var repeats: int = 0
		for k in range(0, order.size() - 1, 2):
			if last_foe[order[k]] == order[k + 1]:repeats += 1
		if repeats < best_repeats:best = order;best_repeats = repeats
		if repeats == 0:break
	for k in range(0, best.size() - 1, 2):pairs.append({"a": mini(best[k], best[k + 1]), "b": maxi(best[k], best[k + 1]), "ghost": false})
	if best.size() % 2 == 1:
		var extra: int = best[-1];var others: Array = left.filter(func(i):return i != extra)
		pairs.append({"a": extra, "b": others[pick.randi_range(0, others.size() - 1)], "ghost": true})

## The pair where player `i` fights in person (-1: none).
func pair_of(i: int) -> int:
	for p in range(pairs.size()):
		if int(pairs[p].a) == i or int(pairs[p].b) == i and not pairs[p].ghost:return p
	return -1
## Player `i`'s opponent this round (for a 분신 fight, the copied player; -1: none).
func opponent(i: int) -> int:
	var p: int = pair_of(i)
	if p < 0:return -1
	return int(pairs[p].b) if int(pairs[p].a) == i else int(pairs[p].a)
## Player `i` fights a 분신 this round.
func fights_ghost(i: int) -> bool:
	var p: int = pair_of(i);return p >= 0 and bool(pairs[p].ghost)
## The players who fight in person in pair `p`.
func fighters(p: int) -> Array:return [int(pairs[p].a)] if pairs[p].ghost else [int(pairs[p].a), int(pairs[p].b)]
func is_bot(i: int) -> bool:return bots.any(func(b):return b.index == i)
## Player `i`'s name as shown: a bot's says it is one.
func name_of(i: int) -> String:
	var name: String = String(profiles[i].name)
	return name if not is_bot(i) or name.begins_with("봇") else "%s (봇)" % name
func bot_of(i: int) -> MultiBot:
	for b in bots:
		if b.index == i:return b
	return null
## The phone (its player) that computes pair `p`'s battle: the lower of its people, the host for bots.
func authority(p: int) -> int:
	var people: Array = fighters(p).filter(func(i):return not is_bot(i))
	return host_index if people.is_empty() else people.min()
## This phone replays pair `p`'s battle and waits for its result.
func replays(p: int) -> bool:return local in fighters(p) and authority(p) != local

func advance(dt: float) -> void:
	if bot_reply >= 0:
		bot_reply -= dt
		if bot_reply < 0 and not bots.is_empty():say(bots[randi() % bots.size()].index, randi() % CHAT.size())
	if phase == Phase.BATTLE:_step_hidden();return
	if phase not in [Phase.ROOMS, Phase.PREP]:return
	time_left -= dt
	if time_left > 0:return
	if follower:
		# The host moves the rooms on; this phone's deployment goes in when its 2:00 is up.
		if phase == Phase.PREP and not ready[local] and not out[local] and not in_arena(local):submit(local, drafts[local] if not drafts[local].is_empty() else auto_formation(local))
		return
	if phase == Phase.ROOMS:_enter_prep()
	else:
		for i in range(count):
			if out[i] or ready[i] or in_arena(i) or i in remotes and time_left > -REMOTE_GRACE:continue
			submit(i, drafts[i] if not drafts[i].is_empty() else auto_formation(i))

func set_profile(i: int, icon: int, name: String) -> void:
	if i < 0 or i >= count:return
	profiles[i] = {"icon": icon if icon in CharacterCatalog.playable() else -1, "name": name.strip_edges().left(NAME_LIMIT)}
	profile_changed.emit()

## Player `i` sends chat line `line`; a bot answers with a random line.
func say(i: int, line: int) -> void:
	if line < 0 or line >= CHAT.size():return
	said.emit(i, line)
	if not bots.is_empty() and not is_bot(i) and bot_reply < 0:bot_reply = randf_range(1.0, 2.5)

## 전투 준비 pressed in the rooms.
func rooms_ready(i: int) -> void:
	if phase != Phase.ROOMS or ready[i] or out[i]:return
	ready[i] = true
	if follower:sent.emit({"t": "rooms_ready"});changed.emit();return
	if _all_ready():_enter_prep()
	else:changed.emit()

## 투기장: player `i`'s fight is on (or its result is on show). The round's 전투 준비 leaves it be
## until it is back on the map (MultiScreen), and its deployment is not sent for it meanwhile.
func in_arena(i: int) -> bool:
	var c: TowerController = players[i]
	return ArenaRules.is_arena(c.current_room()) and c.guild.state.tower.phase in [&"battle", &"result"]
## Player `i` out of its 투기장 fight during 전투 준비: its deployment now.
func leave_arena(i: int) -> void:
	if phase != Phase.PREP or in_arena(i):return
	players[i].guild.state.tower.phase = &"deploy";players[i].guild.state.card_loadout.clear()

func _enter_prep() -> void:
	# Whatever room a player is in closes (a 투기장 fight goes on to its result).
	for i in range(count):
		if in_arena(i):continue
		var c: TowerController = players[i]
		c.guild.state.tower.phase = &"deploy";c.guild.state.card_loadout.clear()
	# A player with no unit left still fights: its battle starts and is lost (see _start_pair).
	phase = Phase.PREP;time_left = PREP_TIME;_reset_ready()
	for i in range(count):formations[i] = [];drafts[i] = []
	changed.emit()
	_bots_act()

## 확정: the player's deployment ([{member_id, position}]); empty means every unit placed for it.
func submit(i: int, formation: Array) -> void:
	if phase != Phase.PREP or ready[i] or out[i]:return
	formations[i] = formation if not formation.is_empty() else auto_formation(i)
	ready[i] = true
	if follower:sent.emit({"t": "submit", "formation": formations[i]});changed.emit();return
	if _all_ready():_begin_battle();return
	changed.emit()
func _begin_battle() -> void:
	battle_seed = rng.randi();phase = Phase.BATTLE;results = {};ghosts = {}
	_start_hidden()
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

## The 분신 of pair `p`: a copy of its b player's guild (no strategy cards).
func ghost(p: int) -> GuildManager:
	if not ghosts.has(p):
		var codec := SaveDomainCodec.new();var run = codec.decode(codec.encode(players[int(pairs[p].b)].guild.state, "run"), "run")
		var copy := GuildManager.new(run);copy.state.card_loadout.clear();ghosts[p] = copy
	return ghosts[p]
func _side_guilds(p: int) -> Array:
	return [players[int(pairs[p].a)].guild, ghost(p) if pairs[p].ghost else players[int(pairs[p].b)].guild]

## Starts pair `p`'s battle (the local player's when -1) on `on` (already in the tree): player a
## on the left as team 0, player b (or its 분신) mirrored on the right as team 1.
func launch(on: BattleManager, seed_value: int, p: int = -1) -> bool:
	if p < 0:p = pair_of(local)
	if phase != Phase.BATTLE or on == null or on.started or p < 0 or p >= pairs.size() or battles.has(p):return false
	if not _start_pair(on, seed_value, p):return false
	battles[p] = on
	if local in fighters(p):
		battle = on
		_enable_turning(p)
		if replays(p):on.pacer = pace_steps
	# The next 전투 준비 starts from this deployment, as in the tower.
	for i in fighters(p):
		var kept := FormationState.new()
		for f in formations[i]:kept.entries.append(DeploymentEntry.new(f.member_id, f.position, 0))
		players[i].guild.state.last_formation = kept
	on.battle_finished.connect(settle.bind(p))
	on.unit_died.connect(_card_bounty)
	return true
## Pair `p`'s battle on `on` (the same on every phone: the same runs, deployments and seed).
func _start_pair(on: BattleManager, seed_value: int, p: int, guilds: Array = []) -> bool:
	var who: Array = [int(pairs[p].a), int(pairs[p].b)]
	if guilds.is_empty():guilds = _side_guilds(p)
	var placements: Array[Dictionary] = []
	for side in range(2):
		for f in formations[who[side]]:
			var at: Vector2 = f.position if side == 0 else Vector2(ArenaMap.BOARD - f.position.x, f.position.y)
			var placed: Dictionary = BattleUnitFactory.guild_placement(guilds[side], f.member_id, at, side)
			if not placed.is_empty():placements.append(placed)
	on.common_combat_enabled = true;on.full_characters_enabled = true
	on.room_id = "pvp:%d" % round_no;on.synergy_guild = guilds[0]
	# Each side's synergies come from its own guild.
	on.synergy_guilds = {0: guilds[0], 1: guilds[1]}
	on.endgame_at = EndgamePhase.START
	# A bot's side deals less damage.
	for side in range(2):
		if is_bot(who[side]):on.team_damage[side] = BOT_DAMAGE
	# A side with nothing placed: the battle still starts and that side loses once it has begun.
	if placements.filter(func(x):return int(x.team) == 0).is_empty() or placements.filter(func(x):return int(x.team) == 1).is_empty():on.set_meta("empty_side", true)
	return on.start_battle(placements, seed_value + p * 7919)

## 관전: a player whose battle is over watches another pair's battle, replayed on this phone. It
## follows the clock the phone computing that battle sends and repeats each turning point from
## that phone's log (shared with everyone). It opens where the battle is now: until it gets there
## the replay runs unseen, as many steps as WATCH_BUDGET µs a frame allow (`watch_live` false).
const WATCH_CATCHUP: int = 8
const WATCH_BUDGET: int = 12000
var watch_pair: int = -1
var watching: BattleManager
var watch_live: bool = false
## Per pair: the computing phone's battle clock [elapsed, running, received at (usec)].
var watch_clocks: Dictionary = {}
## The turning point logs (tp_resolve) of the other pairs' battles this round.
var watch_logs: Array = []
func can_watch(p: int) -> bool:
	return phase == Phase.BATTLE and p >= 0 and p < pairs.size() and not local in fighters(p)
func watch(on: BattleManager, p: int) -> bool:
	if not can_watch(p) or on == null or on.started:return false
	# Copies of the two runs as they went into the battle: the replay may outlast the round (the
	# next one changes the players' runs).
	var codec := SaveDomainCodec.new()
	var guilds: Array = _side_guilds(p).map(func(g):return GuildManager.new(codec.decode(codec.encode(g.state, "run"), "run")))
	if not _start_pair(on, battle_seed, p, guilds):return false
	watch_pair = p;watching = on;watch_live = false;on.pacer = _watch_pace
	# Battles with a person in them have turning points (bots alone play without).
	if fighters(p).any(func(i):return not is_bot(i)):
		var hands: Array = [TurningPointManager.new(on, guilds[0], 0), TurningPointManager.new(on, guilds[1], 1)]
		hands[0].pair(hands[1]);hands[0].follower = true;on.turning = hands[0]
		for m in watch_logs.filter(func(v):return int(v.get("pair", -1)) == p and int(v.get("round", 0)) == round_no):hands[0].receive(m)
	return true
## The battle this phone itself computes for pair `p` (bots only), still going: watched as it is
## (shown and run at the usual pace while watched; no replay to catch up).
func unseen_battle(p: int) -> BattleManager:
	var b = battles.get(p, null)
	if not can_watch(p) or not is_instance_valid(b) or b == battle or b.finished or b.get_parent() != stage:return null
	return b
func watch_unseen(b: BattleManager, p: int) -> void:
	watch_pair = p;watching = b;watch_live = true
func stop_watching() -> void:
	watch_pair = -1;watching = null;watch_live = false
## How far (s) the watched replay is behind the real battle (none known: 0).
func _watch_gap() -> float:
	# This phone runs that battle itself (the host's bots): its own clock.
	var own = battles.get(watch_pair, null)
	if is_instance_valid(own) and own != watching:return own.clock.elapsed - watching.clock.elapsed
	var c: Array = watch_clocks.get(watch_pair, [])
	if c.size() < 4 or int(c[0]) != round_no:return 0.0
	var since: float = minf((Time.get_ticks_usec() - int(c[3])) / 1e6, .3) if c[2] else 0.0
	return float(c[1]) + since - watching.clock.elapsed
## How much of the way to the battle's time the replay is (1: there).
func watch_progress() -> float:
	if watch_live or not is_instance_valid(watching):return 1.0
	var gap: float = maxf(_watch_gap(), 0.0)
	return clampf(watching.clock.elapsed / maxf(watching.clock.elapsed + gap, .01), 0.0, 1.0)
func _watch_pace() -> int:
	if not is_instance_valid(watching) or watching.clock.state != BattleClock.State.NORMAL:return 1
	# The battle is over (its result is in): the replay plays on at the usual pace to its end.
	if results.has(watch_pair):watch_live = true;return 1
	var gap: float = _watch_gap()
	if not watch_live:
		# Unseen, up to where the battle is now (a turning point on the way plays as usual).
		# A step that moves no battle time (its opening, a turning point) is left to the usual frame.
		# At least WATCH_CATCHUP steps a frame, more while the budget lasts.
		# Steps of the frame's own physics step, as the real battle takes them (the replay stays the same).
		var until: int = Time.get_ticks_usec() + WATCH_BUDGET;var done: int = 0;var step: float = watching.get_physics_process_delta_time()
		while gap > PACE_SLACK and not watching.finished and watching.clock.state == BattleClock.State.NORMAL and (done < WATCH_CATCHUP or Time.get_ticks_usec() < until):
			var before: float = watching.clock.elapsed;watching.simulate(step);gap -= watching.clock.elapsed - before;done += 1
			if watching.clock.elapsed == before and not watching.ending:return 1
		if gap <= PACE_SLACK or watching.finished:watch_live = true
		return 0
	if gap > PACE_SLACK:return mini(1 + int(gap * Engine.physics_ticks_per_second), WATCH_CATCHUP)
	if gap < -PACE_SLACK:return 0
	return 1

## Host: the battles with no person in them run unseen here.
func _start_hidden() -> void:
	if stage == null or not is_instance_valid(stage) or not stage.is_inside_tree():return
	for p in range(pairs.size()):
		if authority(p) != local or local in fighters(p) or results.has(p) or battles.has(p):continue
		var b := BattleManager.new();b.auto_start = false;b.name = "Unseen%d" % p;stage.add_child(b);b.set_physics_process(false);b.hide()
		if not launch(b, battle_seed, p):b.queue_free()
## A frame's unseen battles stop after HIDDEN_BUDGET ms (a phone keeps its frame rate); each
## still takes at least one step a frame, so none falls behind the battle on screen.
const HIDDEN_BUDGET: int = 3000
func _step_hidden() -> void:
	var until: int = Time.get_ticks_usec() + HIDDEN_BUDGET
	for p in battles:
		var b: BattleManager = battles[p]
		if not is_instance_valid(b) or b == battle or b.finished or not b.is_inside_tree() or b.is_physics_processing():continue
		for k in range(HIDDEN_STEPS):
			b.simulate(1.0 / 60.0)
			if b.finished or Time.get_ticks_usec() >= until:break
func _clear_battles() -> void:
	for p in battles:
		var b = battles[p]
		if is_instance_valid(b) and b != battle and b.get_parent() == stage and stage != null:b.queue_free()
	battles = {};ghosts = {}

## 현상금 (strategy card): a unit killed in its time pays the card's player its gold (paid at the
## result, from the fallen unit's snapshot).
func _card_bounty(unit, _source) -> void:
	if unit.alive or unit.state_value("cardBountyTime") <= 0:return
	unit.set_state("cardBountyPaid", unit.state_value("cardBountyPaid") + unit.state_value("cardBountyGold"));unit.set_state("cardBountyTime", 0.0)

## Turning points in pair `p` (the local player's): each side has its hand (team 0 first, the same
## on both phones); this phone's player drives its own. With another person the battle's
## authority decides each turning point and the other phone repeats it; a bot plays its cards when
## one opens; a 분신 has none.
func _enable_turning(p: int) -> void:
	var on: BattleManager = battles[p]
	if on.finished:return
	var guilds: Array = _side_guilds(p);var who: Array = [int(pairs[p].a), int(pairs[p].b)]
	var hands: Array = [TurningPointManager.new(on, guilds[0], 0), TurningPointManager.new(on, guilds[1], 1)]
	hands[0].pair(hands[1])
	var side: int = 0 if who[0] == local else 1
	var mine: TurningPointManager = hands[side];var other: int = who[1 - side]
	mine.follower = authority(p) != local
	if pairs[p].ghost:mine.bot = func(_m):pass
	elif is_bot(other):mine.bot = bot_of(other).play_cards
	else:mine.remote = authority(p) == local
	mine.share = not mine.follower
	mine.sent.connect(func(m):m.round = round_no;m.pair = p;turning_sent.emit(m))
	on.turning = mine
	for m in turning_inbox.filter(func(v):return int(v.get("round", 0)) == round_no):mine.receive(m)
	turning_inbox.clear()

## A replay's authority's battle clock [round, elapsed, running, received at (usec)], from its ticks.
var host_clock: Array = []
## The authority's battle clock (MultiNet sends it a few times a second during the battle).
func clock_message(message: Dictionary) -> void:
	if message.has("pair") and int(message.pair) != pair_of(local):
		watch_clocks[int(message.pair)] = [int(message.get("round", 0)), float(message.get("e", 0)), bool(message.get("run", false)), Time.get_ticks_usec()];return
	host_clock = [int(message.get("round", 0)), float(message.get("e", 0)), bool(message.get("run", false)), Time.get_ticks_usec()]
## A replay: physics steps for this tick, catching up (up to 4) when its battle is behind the
## authority's and holding (0) when it is ahead; 1 otherwise.
const PACE_SLACK: float = .12
func pace_steps() -> int:
	if host_clock.size() < 4 or int(host_clock[0]) != round_no or not is_instance_valid(battle) or battle.clock.state != BattleClock.State.NORMAL:return 1
	var since: float = minf((Time.get_ticks_usec() - int(host_clock[3])) / 1e6, .3) if host_clock[2] else 0.0
	var gap: float = float(host_clock[1]) + since - battle.clock.elapsed
	if gap > PACE_SLACK:return mini(1 + int(gap * Engine.physics_ticks_per_second), 4)
	if gap < -PACE_SLACK:return 0
	return 1

## A turning point message from the other phone in this phone's battle.
func turning_message(message: Dictionary) -> void:
	var at: int = int(message.get("round", 0))
	if at < round_no:return
	# Another pair's turning point log: for watching it.
	if message.has("pair") and int(message.pair) != pair_of(local):
		if String(message.get("t", "")) != "tp_resolve":return
		watch_logs.append(message)
		if at == round_no and is_instance_valid(watching) and watching.turning != null and int(message.pair) == watch_pair:watching.turning.receive(message)
		return
	if at == round_no and phase == Phase.BATTLE and is_instance_valid(battle) and battle.started and battle.turning != null:battle.turning.receive(message)
	else:turning_inbox.append(message)

## Pair `p`'s battle has ended (the local player's when -1). Its authority records the result; a
## replay waits for the host's.
func settle(result: BattleResult, p: int = -1) -> void:
	if p < 0:p = pair_of(local)
	if phase != Phase.BATTLE or p < 0 or results.has(p) or authority(p) != local:return
	var team: int = result.winner_team if result.end_reason in [BattleEndReason.Value.VICTORY, BattleEndReason.Value.DEFEAT] else -1
	battle_done(p, -1 if team < 0 else [int(pairs[p].a), int(pairs[p].b)][team], outcome(p))

## Pair `p`'s result: kept by the host (the round settles once every pair's is in), sent to it by
## another phone.
func battle_done(p: int, won: int, units: Array) -> void:
	if phase != Phase.BATTLE or p < 0 or p >= pairs.size() or results.has(p):return
	results[p] = {"winner": won, "units": units}
	if follower:sent.emit({"t": "bresult", "pair": p, "winner": won, "units": units, "round": round_no});return
	if results.size() >= pairs.size():_settle_all(results)

## Each side's deployed units as they ended pair `p`'s battle: [{member_id: unit snapshot}, ...].
func outcome(p: int = -1) -> Array:
	if p < 0:p = pair_of(local)
	var out_units: Array = [{}, {}]
	var on = battles.get(p, battle)
	if not is_instance_valid(on):return out_units
	for unit in on.units:
		if unit.team in [0, 1] and not unit.source_member_id.is_empty() and not unit.data.type_id in CharacterCatalog.SUMMON_TYPES:
			var snap: Dictionary = UnitStateCodec.snapshot(unit)
			# 현상금 and 탐욕 gold this unit earned.
			if not snap.is_empty():snap.bounty = int(unit.state_value("bountyGold"));snap.greed = ItemEffects.greed_gold(unit);snap.card_bounty = int(unit.state_value("cardBountyPaid"))
			if not snap.is_empty():out_units[unit.team][unit.source_member_id] = snap
	return out_units

static func _result_of(all, p: int) -> Dictionary:
	var r = null
	if all is Array:r = all[p] if p < all.size() else null
	elif all is Dictionary:r = all.get(p, all.get(str(p), null))
	return r if r is Dictionary else {"winner": -1, "units": [{}, {}]}

## The round's end: the units' HP and deaths carry on, HP off each loser (both on a draw), rewards
## to pick; players at 0 HP are out.
func _settle_all(all) -> void:
	for i in range(count):hp_lost[i] = 0
	for p in range(pairs.size()):
		var r: Dictionary = _result_of(all, p);var who: Array = [int(pairs[p].a), int(pairs[p].b)];var won: int = int(r.winner)
		var units: Array = r.get("units", [{}, {}])
		var alive_units: Array = units.map(func(side):return side.values().filter(func(s):return float(s.current_hp) > 0).size())
		if local in fighters(p):last_winner = won
		for side in range(2):
			if side == 1 and pairs[p].ghost:continue
			var i: int = who[side];var state: RunState = players[i].guild.state
			last_foe[i] = who[1 - side]
			for id in units[side]:
				var member: GuildMemberState = players[i].guild.get_member(id)
				if member != null:UnitStateCodec.restore(member, units[side][id])
			players[i].guild.clamp_member_hp();players[i].guild.revive_towers()
			# Synergies pay on the player's own phone (bots on the host's), from the battle it ran.
			synergy_notes[i] = []
			if (i == local or is_bot(i) and not follower) and battles.has(p):_settle_synergies(i, units, side, battles[p], 1 if won == i else 0)
			# A battle brings every strategy card cooldown one round closer (not the cards it took in).
			state.count_card_win(state.card_loadout)
			state.card_loadout.clear();state.tower.phase = &"route"
			rewards[i] = [];reward_rerolls[i] = 0
			# The winner takes no HP loss; the loser (both on a draw) picks a reward.
			if won == i:continue
			var before: float = state.player_hp
			var loss: float = roundf((LOSS_HP + alive_units[1 - side]) * (BOT_LOSS if won >= 0 and is_bot(won) else 1.0))
			state.player_hp = maxf(0, state.player_hp - loss);hp_lost[i] = roundi(before - state.player_hp)
			_roll_reward(i)
	_eliminate(alive().filter(func(i):return players[i].guild.state.player_hp <= 0))
	if _check_over():return
	# The next round's gold and tokens come with the result (more for a loser).
	for i in alive():
		var bonus: float = LOSER_BONUS if hp_lost[i] > 0 else 1.0
		var step: int = round_no - 1
		round_pay[i] = Vector2i(roundi((ROUND_GOLD + ROUND_GOLD_STEP * step) * bonus), roundi((start_tokens + ROUND_TOKEN_STEP * step) * bonus))
		players[i].guild.state.gold += round_pay[i].x;players[i].guild.state.tokens += round_pay[i].y
	phase = Phase.RESULT;_reset_ready()
	changed.emit()
	_bots_act()

## Players out together share the place after those still in.
func _eliminate(list: Array) -> void:
	var place: int = alive().size()
	for i in list:
		if not out[i]:out[i] = true;places[i] = place;rewards[i] = []
## One player left (or none): the match is over.
func _check_over() -> bool:
	var left: Array = alive()
	if left.size() > 1:return false
	_finish(left[0] if left.size() == 1 else -1);return true

## The synergies that pay after a battle (열정 EXP, 크리스마스 선물, 도시 월급, 마법 토큰, 행운), for
## player `i` (team `side` of `on`).
func _settle_synergies(i: int, units: Array, side: int = -1, on: BattleManager = null, won_flag: int = -1) -> void:
	if side < 0:side = i
	if on == null:on = battle
	var fought: Dictionary = units[side]
	synergy_notes[i] = []
	if not is_instance_valid(on):return
	var guild: GuildManager = players[i].guild
	var won: bool = last_winner == i if won_flag < 0 else won_flag == 1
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
	for id in units[1 - side]:card_gold += int(units[1 - side][id].get("card_bounty", 0))
	guild.state.gold += card_gold
	if card_gold > 0:notes.append("현상금 카드 +%d G" % card_gold)
	var items: Dictionary = BuildItems.settle(guild, result)
	if int(items.gold) > 0:notes.append("황금 거위 +%d G" % int(items.gold))
	var exp: int = SynergyCatalog.settle_victory(guild, result, on, side)
	var trained: int = BattlePassives.train(on, guild, result, side)
	if exp > 0:notes.append("열정 EXP +%d" % exp)
	if trained > 0:notes.append("훈련 교본 EXP +%d" % trained)
	notes.append(SynergyCatalog.christmas_gift(guild, on, draw, side).get("text", ""))
	notes.append(SynergyCatalog.settle_city(guild, on, result.end_reason, null, draw, side, true).get("text", ""))
	MagicShopRules.on_battle(guild, on, draw, side)
	notes.append(SynergyCatalog.settle_magic(guild, on, result.end_reason, null, draw, side, SynergyCatalog.MULTI_MAGIC_FACTOR).get("text", ""))
	notes.append(SynergyCatalog.settle_luck(guild, on, won, side).get("text", ""))
	SynergyCatalog.settle_monster(guild, on, side)
	SynergyCatalog.settle_jet(guild, on)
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
	var got: Dictionary = ClearRewards.apply(kind, players[i].guild, players[i].content.inventory, "pvp:%d:%d" % [round_no, i])
	if not got.is_empty():rewards[i] = []
	changed.emit();return got

## 다음 라운드 (after a loser's reward).
func next_ready(i: int) -> void:
	if phase != Phase.RESULT or not rewards[i].is_empty() or ready[i] or out[i]:return
	ready[i] = true
	if follower:sent.emit({"t": "next"});changed.emit();return
	if _all_ready():_open_round()
	else:changed.emit()

func _finish(won: int) -> void:
	winner = won
	if won >= 0:places[won] = 1
	phase = Phase.OVER;changed.emit()

## Host: player `i`'s phone has left the match: it is out (its battle, if any, is lost).
func player_left(i: int) -> void:
	if i < 0 or i >= count or out[i] or phase == Phase.OVER:return
	if phase == Phase.BATTLE:
		var p: int = pair_of(i)
		if p >= 0 and not results.has(p) and authority(p) == i:
			var other: int = opponent(i)
			results[p] = {"winner": other if not pairs[p].ghost else -1, "units": [{}, {}]}
	release_turning(i)
	players[i].guild.state.player_hp = 0
	_eliminate([i])
	if _check_over():return
	# Before the battle the others are paired again (nobody fights a player who has left).
	if phase in [Phase.ROOMS, Phase.PREP] and not follower:_pair_up()
	match phase:
		Phase.ROOMS:if _all_ready():_enter_prep();return
		Phase.PREP:if _all_ready():_begin_battle();return
		Phase.BATTLE:if results.size() >= pairs.size():_settle_all(results);return
		Phase.RESULT:if _all_ready():_open_round();return
	changed.emit()

## The host (player `old`) has left the match: this phone runs it now, with `people` the other
## phones. The old host's word on who was ready is lost: the bots act again here and the other
## phones send their last message again; the bots' battles start here.
func take_over(old: int, people: Array) -> void:
	follower = false;host_index = local;remotes.assign(people)
	if phase in [Phase.ROOMS, Phase.PREP, Phase.RESULT]:
		for i in range(count):
			if i != local and not out[i]:ready[i] = false
	if phase == Phase.BATTLE:_start_hidden()
	player_left(old)
	if phase != Phase.OVER:_bots_act()
	changed.emit()

## Not the host: player `i` has left. Its player HP goes to 0 here as on the host (whichever comes
## first, this or the round's result), and this phone's battle against it stops waiting for it.
func left_elsewhere(i: int) -> void:
	if i < 0 or i >= count or phase == Phase.OVER:return
	players[i].guild.state.player_hp = 0
	release_turning(i);changed.emit()

## Player `i` has left: this phone's battle against it no longer waits for its turning point plays.
func release_turning(i: int) -> void:
	if phase != Phase.BATTLE or opponent(local) != i or fights_ghost(local) or not is_instance_valid(battle) or battle.turning == null:return
	var mine: TurningPointManager = battle.turning
	if not mine.remote:return
	mine.remote = false;mine.bot = func(_m):pass
	if mine.is_paused():
		mine.ready_sides[mine.rival.team] = true
		if mine.ready_sides.has(mine.team):mine.resolve()

## The pairs and outs the host sent with a phase.
func _adopt(message: Dictionary) -> void:
	if message.has("pairs"):pairs = message.pairs.map(func(v):return {"a": int(v.a), "b": int(v.b), "ghost": bool(v.ghost)})
	if message.has("out"):
		for i in range(mini(count, message.out.size())):out[i] = bool(message.out[i])
	if message.has("places"):
		for i in range(mini(count, message.places.size())):places[i] = int(message.places[i])

## A follower: the host's phase messages (see MultiNet).
func follow(message: Dictionary) -> void:
	match String(message.get("t", "")):
		"round":
			while round_no < int(message.round):_open_round()
			_adopt(message);time_left = float(message.time);changed.emit()
		"prep":
			if phase == Phase.ROOMS:_enter_prep()
			_adopt(message);time_left = float(message.time);changed.emit()
		"ready":
			for i in range(mini(count, message.ready.size())):ready[i] = bool(message.ready[i])
			_adopt(message);changed.emit()
		"battle":
			_adopt(message)
			for i in range(mini(count, message.formations.size())):formations[i] = message.formations[i]
			battle_seed = int(message.seed);ready.assign(range(count).map(func(_i):return true));phase = Phase.BATTLE;host_clock = [];results = {};ghosts = {}
			changed.emit()
		"result":
			# A result sent again after a rejoin settles only the battle it belongs to.
			if phase == Phase.BATTLE and int(message.get("round", round_no)) == round_no:_settle_all(message.get("results", []))
		"over":
			# The last round's results come with it (the host's match ended as it settled them).
			if phase == Phase.BATTLE and message.has("results") and int(message.get("round", round_no)) == round_no:_settle_all(message.results)
			_adopt(message);_finish(int(message.winner))

## A player's run as plain data (the save codec), sent to the other phones.
func snapshot(i: int) -> Dictionary:return SaveDomainCodec.new().encode(players[i].guild.state, "run")
## Another phone's run (from `snapshot`) in place of this match's copy of it.
func load_state(i: int, data: Variant) -> bool:
	if i < 0 or i >= count:return false
	var codec := SaveDomainCodec.new();var run = codec.decode(data, "run")
	if run == null or not codec.error.is_empty():return false
	var c: TowerController = players[i];c.guild = GuildManager.new(run);c.content = TowerContentService.new(c.guild, c.content_rng)
	return true
