class_name TurningPointManager
extends RefCounted
## Battle-local scheduler; never decides battle outcome or settles rooms.
signal ultimate_requested(source_enemy_id: String, request: Dictionary)
signal parry_readiness_requested(source_member_id: String, duration: float, cooldown_override: float)
## A card was played (presentation: flight to the target, effect).
signal card_played(card_id: int, target_actor_id: String, point: Vector2)
## A plan an enemy had prepared was removed by a disruption card.
signal plan_broken(source_enemy_id: String, plan_type: StringName)
## 멀티 대전 over the network: a message for the other phone (tp_play / tp_stance / tp_ready from
## the guest, tp_resolve from the host).
signal sent(message: Dictionary)
const FIRST: float = 12.0
const INTERVAL: float = 30.0
const BRAKE: float = 2.0
const DURATION: float = 40.0
var battle: BattleManager
var guild: GuildManager
var next_at: float = FIRST
var serial: int = 0
## 연속 지휘: the turning point (serial) in which played cards count twice.
var double_serial: int = -1
## 재사용: the turning point whose next card is copied; copies: card id -> it was consumed.
var reuse_serial: int = -1
var copies: Dictionary = {}
## 모방 (멀티 대전): the turning point whose first rival card is copied; mimic_copies: the copy
## cards made this way (gone when the turning point ends).
var mimic_serial: int = -1
var mimic_copies: Array[int] = []
## 역습 준비 (played by the rival): the turning point whose first card does nothing.
var countered_serial: int = -1
var enabled: bool = true
var current: TurningPointState
var resolve_count: int = 0
## Card ids taken into this battle (the loadout chosen before deployment), in slot order.
var hand: Array[int] = []
## 일반 / 쿨타임 cards already played this battle (card_id -> true): shown face down.
var used_cards: Dictionary = {}
var card_serial: int = 0
## 쿨타임 cards taken into this battle: their cooldown starts when the battle does (taking one
## in is enough), and they stay playable once in this battle.
var cooldown_armed: Array[int] = []
## Passive cards of the hand (marked used at battle start; shown as 적용 중, never played).
var passive_cards: Array[int] = []
## Seconds between turning points this battle (지휘 깃발 shortens it; the first stays at FIRST).
var interval: float = INTERVAL
## Tutorial: the turning point waits for 전투 재개 however long it takes.
var no_time_limit: bool = false
## The side this hand plays for (멀티 대전: player 1 is team 1).
var team: int = 0
## 멀티 대전: each player has a hand (two managers, paused and resumed together by the one the
## battle drives, `battle.turning`); there are no enemy special strategies and a turning point lasts
## PVP_DURATION s or until both players press 전투 재개.
const PVP_DURATION: float = 30.0
## The guest waits this long past 0 for the host's tp_resolve before it goes on by itself (going on
## alone splits the two phones' battles, so it waits out a host whose app stalls; a host that has
## left ends the battle sooner).
const PVP_GRACE: float = 75.0
var pvp: bool = false
var rival: TurningPointManager
## The guest's phone: its plays go to the host (shown as used here); the turning point resolves with
## the host's log of both players' plays.
var follower: bool = false
## Host: the rival plays on the other phone (its plays and 전투 재개 come as messages).
var remote: bool = false
## 멀티 대전 (the phone computing the battle): each turning point's log also goes out for players
## watching it.
var share: bool = false
## Bot match: plays the rival's cards when a turning point opens (it is ready at once).
var bot: Callable
## Teams that pressed 전투 재개 this turning point.
var ready_sides: Dictionary = {}
## Both players' plays this turning point, in order (shared with the rival): what the guest repeats.
var log: Array = []
## Messages from the other phone, handled at the turning point they belong to.
var inbox: Array = []
## Guest: cards sent to the host this turning point (shown as used until it resolves).
var sent_cards: Dictionary = {}
## Guest: stances sent to the host this turning point (member id -> stance), shown until it
## resolves. Only the host's log changes a unit's stance here: a change that reaches the host too
## late must not happen on this phone either.
var sent_stances: Dictionary = {}
## Guest: the host's log entries already repeated this turning point (sent live, tp_log), so both
## phones show each card as it is played, not only on resume.
var relayed: int = 0
## Guest: why the host turned down this phone's last card (shown once by the panel, then cleared).
var refused_note: String = ""
## 커스텀 전투: a turning point opened by hand (터닝포인트 button, sandbox_request) with every card,
## no time limit and no fixed side. Unit cards go on any unit: an ally card plays for the unit's
## side, an enemy card against it; position and instant cards play for the chosen unit's side.
var sandbox: bool = false
var sandbox_request: bool = false

func _init(owner: BattleManager, manager: GuildManager, side: int = 0) -> void:
	battle = owner
	guild = manager
	team = side
	hand.assign(guild.state.card_loadout.filter(func(id): return guild.state.get_strategy_card(id) != null))
	# 시선 회피 (아티팩트): one card fewer.
	if ArtifactCatalog.has(guild.state, ArtifactCatalog.AVERTED_GAZE):hand.assign(hand.slice(0, ArtifactCatalog.loadout_size(guild.state)))
	for card in hand_cards():
		var data: StrategyCardData = StrategyCardCatalog.get_card(card.kind)
		if data != null and not data.passive() and data.cooldown_type == &"cooldown" and card.wins_left <= 0:
			card.wins_left = maxi(1, data.cooldown_wins);cooldown_armed.append(card.card_id)
	BattlePassives.start(self)

## 멀티 대전: `rival` (team 1 - this team) pauses and resumes with this manager.
func pair(other: TurningPointManager) -> void:
	pvp = true;rival = other
	other.pvp = true;other.rival = self;other.log = log

## Enemy units of this hand's side: the tower's enemies; in 멀티 대전 the other player's units.
func is_foe(u) -> bool:
	if sandbox:return u.team != team
	return u.team != team and (not u.source_enemy_id.is_empty() or pvp and not u.source_member_id.is_empty())

## A unit of this hand's side: a deployed guild member (커스텀 전투: any unit of the side).
func mine(u, original: bool = false) -> bool:
	return (u.original_team if original else u.team) == team and (sandbox or not u.source_member_id.is_empty())
## The id a card play records for the unit (커스텀 전투 units have no member id: their actor id).
func member_key(u) -> String:
	return u.source_member_id if not u.source_member_id.is_empty() else (u.actor_id() if sandbox else "")

func can_trigger() -> bool:
	if sandbox:return enabled and battle.started and not battle.finished and battle.clock.state == BattleClock.State.NORMAL and battle.units.any(func(u): return u.alive) and (current == null or current.resolved)
	if not enabled or not battle.started or battle.finished or battle.run_end_requested or guild.state.game_over or guild.state.player_hp <= 0 or battle.clock.state != BattleClock.State.NORMAL:
		return false
	var allies: bool = battle.units.any(func(u): return u.alive and u.team == team and not u.source_member_id.is_empty()) if pvp else battle.units.any(func(u): return u.alive and not u.source_member_id.is_empty())
	var enemies: bool = battle.units.any(func(u): return u.alive and is_foe(u))
	return allies and enemies and (current == null or current.resolved)

func advance(real_delta: float) -> void:
	if not enabled or not is_finite(real_delta) or real_delta <= 0 or battle.finished:
		return
	if can_trigger() and (sandbox_request if sandbox else battle.clock.elapsed >= next_at):
		sandbox_request = false
		serial += 1
		current = TurningPointState.new()
		current.turning_point_id = battle.battle_result_id + "_tp_%03d" % serial
		current.trigger_simulation_time = battle.clock.elapsed
		next_at += interval # Web schedules at START: 12, 42, 72, not resume+30.
		battle.clock.begin_slowdown(BRAKE)
	if battle.clock.state == BattleClock.State.TURNING_SLOWDOWN:
		var extra: float = battle.clock.progress_slowdown(real_delta, BRAKE)
		if battle.clock.is_turning_paused():
			current.phase = TurningPointState.Phase.PAUSED
			ItemEffects.on_turning_point(battle)
			current.remaining_real_time = maxf(0, (PVP_DURATION if pvp else DURATION) - extra)
			current.enemy_plans = build_plans()
			if pvp:
				ready_sides.clear();log.clear();sent_cards.clear();sent_stances.clear();relayed = 0
				rival._open(self)
				# The two sides in team order, the same on both phones.
				for side in sides():BattlePassives.on_turning_point(side)
			else:
				BattlePassives.on_turning_point(self)
			current.selected_actor_id = ""
			ItemEffects.cancel_plans(battle, current.enemy_plans)
			_select_first()
			TutorialEvents.emit("turning_point_entered")
			if pvp and bot.is_valid():bot.call(rival);ready_sides[rival.team] = true
	elif battle.clock.is_turning_paused() and not no_time_limit:
		current.remaining_real_time = current.remaining_real_time - real_delta if follower else maxf(0, current.remaining_real_time - real_delta)
	if pvp and is_paused():
		_drain()
		if not is_paused():return
		# The guest waits for the host's log (or goes on alone well past the time).
		if follower:
			if current.remaining_real_time <= -PVP_GRACE:resolve()
			return
	if battle.clock.is_turning_paused() and current.remaining_real_time <= 0 and not no_time_limit:
		resolve()

## The first living unit of this side is selected when a turning point opens.
func _select_first() -> void:
	for unit in battle.units:
		if unit.alive and (sandbox or not unit.source_member_id.is_empty() and (not pvp or unit.team == team)):
			current.selected_member_id = member_key(unit)
			current.selected_actor_id = unit.actor_id()
			break

## 멀티 대전: the rival's turning point opens with `driver`'s.
func _open(driver: TurningPointManager) -> void:
	serial = driver.serial
	current = TurningPointState.new()
	current.turning_point_id = driver.current.turning_point_id + "_%d" % team
	current.trigger_simulation_time = driver.current.trigger_simulation_time
	current.phase = TurningPointState.Phase.PAUSED
	current.remaining_real_time = driver.current.remaining_real_time
	sent_cards.clear()
	_select_first()

## Both hands of a 멀티 대전 turning point, team 0 first.
func sides() -> Array:
	return [self, rival] if team == 0 else [rival, self]
func _side(t: int) -> TurningPointManager:return self if t == team else rival

## A message from the other phone (멀티 대전): kept until its turning point.
func receive(message: Dictionary) -> void:
	inbox.append(message)
	if is_paused():_drain()

func _drain() -> void:
	for m in inbox.duplicate():
		var at: int = int(m.get("serial", -1))
		if at > serial:continue
		inbox.erase(m)
		if at < serial or not is_paused():continue
		var point: Vector2 = Vector2(float(m.p[0]), float(m.p[1])) if m.get("p") is Array else Vector2.INF
		match String(m.get("t", "")):
			"tp_play":
				if not follower:
					# A card the host cannot apply goes back to the guest's hand at once.
					var r: Dictionary = rival.play(int(m.card), String(m.get("target", "")), point)
					if r.get("code") != StrategyCardExecutor.Code.OK and remote:sent.emit({"t": "tp_refused", "serial": serial, "card": int(m.card), "code": int(r.get("code", -1))})
			"tp_stance":if not follower:rival.change_stance(String(m.member), StringName(String(m.value)))
			"tp_copy":if follower:mimic_take(StringName(String(m.kind)), int(m.card))
			"tp_ready":
				if not follower:
					ready_sides[rival.team] = true
					if ready_sides.has(team):resolve()
			"tp_refused":
				if follower:
					sent_cards.erase(int(m.card));copies.erase(int(m.card))
					refused_note = "지금은 효과가 없습니다" if int(m.code) == StrategyCardExecutor.Code.NO_EFFECT else "사용할 수 없습니다"
			"tp_log":
				if follower:_side(int(m.entry.team)).repeat(m.entry);relayed += 1
			"tp_resolve":
				if follower:
					for e in m.get("log", []).slice(relayed):_side(int(e.team)).repeat(e)
					# The host's stances win: a change that reached it too late did not happen.
					var said = m.get("stances", {})
					if said is Dictionary:
						for id in said:
							var unit: BattleUnit = battle.find_actor(String(id))
							if unit != null and unit.team in [0, 1] and unit.stance != StringName(String(said[id])):_side(unit.team)._set_stance(unit.source_member_id, StringName(String(said[id])))
					resolve()

## Every deployed unit's stance as this turning point ends (the host's word for the guest).
func stances() -> Dictionary:
	var out: Dictionary = {}
	for u in battle.units:
		if u.team in [0, 1] and not u.source_member_id.is_empty():out[u.actor_id()] = String(u.stance)
	return out

## The guest repeats a play from the host's log on this hand.
func repeat(entry: Dictionary) -> void:
	if entry.has("stance"):
		var unit: BattleUnit = EnemyPlanExecutor.find_member(battle, String(entry.stance))
		# As the host did, even to the stance it already had (a change resets the unit's plans).
		if unit != null:_set_stance(String(entry.stance), StringName(String(entry.value)))
		return
	var point: Vector2 = Vector2(float(entry.p[0]), float(entry.p[1])) if entry.get("p") is Array else Vector2.INF
	if StrategyCardExecutor.apply(self, int(entry.card), String(entry.get("target", "")), String(entry.req), point).get("code") == StrategyCardExecutor.Code.OK:_played(int(entry.card))
## 모방: the first card a hand plays in a turning point; a waiting rival 모방 copies it.
func _played(card_id: int) -> void:
	var card: StrategyCardInstance = guild.state.get_strategy_card(card_id)
	if card != null:
		current.set_meta("cards", int(current.get_meta("cards", 0)) + 1);GapItems.on_card(battle, team)
		# 조커 (마법 토큰 상점 아티팩트): an active card played.
		if not sandbox:MagicShopRules.on_card(guild)
	if card == null or current.has_meta("first_card"):return
	current.set_meta("first_card", card.kind)
	if pvp and rival != null and rival.mimic_serial == serial:rival.mimic_take(card.kind)

## 전투 재개: in 멀티 대전 the turning point goes on once both players have pressed it (or its time
## is up).
func press_resume() -> bool:
	if not pvp:return resolve()
	if not is_paused() or ready_sides.has(team):return false
	ready_sides[team] = true
	if follower:sent.emit({"t": "tp_ready", "serial": serial});return true
	if ready_sides.has(rival.team):return resolve()
	return true

## Each turning point's strategies depend on the enemy count, the chapter (tower progress) and
## the room: battle, miniboss or chapter boss.
func build_plans() -> Array[EnemyTurningPlan]:
	var plans: Array[EnemyTurningPlan] = []
	if sandbox:return _sandbox_plans()
	if pvp:return plans
	var tower: TowerRunState = guild.state.tower
	var room: RoomState = tower.map.get_room(tower.selected_room_id) if tower != null and tower.map != null else null
	var room_type: StringName = room.room_type if room != null else RoomType.BATTLE
	var i: float = EnemyStrategyPlanner.intensity(guild.state.strategy_progress.current_depth, room_type)
	# 거대 슬라임's split slimes have no room id: every one uses the strategy (named by actor id).
	var enemies: Array = battle.units.filter(func(u): return u.alive and u.team == 1 and (not u.source_enemy_id.is_empty() or EnemyTurningPlan.EXCLUSIVE.has(u.data.type_id)))
	var high_left: int = EnemyStrategyPlanner.high_cap(i, room_type)
	for enemy in enemies:
		var rank: StringName = &"normal"
		if room != null and room.encounter != null:
			for spawn in room.encounter.enemies:
				if spawn.enemy_id == enemy.source_enemy_id:rank = spawn.rank
		var plan: EnemyTurningPlan = EnemyStrategyPlanner.plan(enemy, i, battle.rng, enemies.size(), rank, high_left > 0)
		# 봉인의 낙인: a sealed enemy prepares nothing at this turning point.
		if enemy.state_value("planSealedThrough") >= serial:
			continue
		if plan == null:
			continue
		if plan.tier() == EnemyTurningPlan.HIGH:high_left -= 1
		var key: String = enemy.source_enemy_id if not enemy.source_enemy_id.is_empty() else enemy.actor_id()
		plan.plan_id = current.turning_point_id + "_" + key
		plan.source_enemy_id = key
		plans.append(plan)
	return plans

## Custom battle turning point: every boss on the field (any team) uses its own strategy, at a
## middle intensity. The plan names the unit by its actor id (EnemyPlanExecutor.find_enemy).
const SANDBOX_INTENSITY: float = .5
func _sandbox_plans() -> Array[EnemyTurningPlan]:
	var plans: Array[EnemyTurningPlan] = []
	for u in battle.units.duplicate():
		if not u.alive or not EnemyTurningPlan.EXCLUSIVE.has(u.data.type_id):continue
		var plan: EnemyTurningPlan = EnemyStrategyPlanner.exclusive(u, SANDBOX_INTENSITY)
		if plan == null:continue
		plan.plan_id = current.turning_point_id + "_" + u.actor_id();plan.source_enemy_id = u.actor_id()
		plans.append(plan)
	return plans

func is_paused() -> bool:
	return enabled and not battle.finished and current != null and not current.resolved and current.phase == TurningPointState.Phase.PAUSED and battle.clock.is_turning_paused()

func change_stance(member_id: String, value: StringName) -> bool:
	if not is_paused() or value not in CombatStance.VALUES:
		return false
	if pvp and follower:
		var unit: BattleUnit = EnemyPlanExecutor.find_member(battle, member_id)
		if unit == null or unit.team != team or guild.get_member(member_id) == null:return false
		sent_stances[member_id] = value;current.selected_member_id = member_id
		sent.emit({"t": "tp_stance", "serial": serial, "member": member_id, "value": String(value)})
		return true
	if not _set_stance(member_id, value):return false
	if pvp:log.append({"team": team, "stance": member_id, "value": String(value)});_relay(log[-1])
	return true
## The stance the panel shows: a guest's sent one until the turning point resolves.
func shown_stance(unit) -> StringName:
	return sent_stances.get(unit.source_member_id, unit.stance) if unit.team == team else unit.stance

func _set_stance(member_id: String, value: StringName) -> bool:
	var unit: BattleUnit = EnemyPlanExecutor.find_member(battle, member_id)
	var member: GuildMemberState = guild.get_member(member_id)
	if unit == null or member == null or unit.team != team:
		return false
	unit.stance = value
	if battle.full_characters_enabled:unit.brain.stance_changed(unit)
	if battle.full_characters_enabled and value==CombatStance.COVER:CharacterLifecycle.bind_cover(unit)
	member.stance = value
	current.selected_member_id = member_id
	TutorialEvents.emit("stance_changed", {"unit_id": member_id, "unit_type": member.unit_type_id, "stance": String(value)})
	return true

func resolve() -> bool:
	if not is_paused() or battle.run_end_requested or guild.state.game_over or guild.state.player_hp <= 0:
		return false
	current.resolved = true # Mark BEFORE effects/signals, guarding reentrant resume.
	for side in (sides() if pvp and rival != null else [self]):
		GapItems.after_turning(battle, side.team, int(side.current.get_meta("cards", 0)))
		# 마음의 상흔 (아티팩트).
		if not sandbox:ArtifactCatalog.after_turning(battle, side.team)
	# 찬란한 혜성: each side with 환상 (custom battles: every team on the field).
	for t in (battle.synergy_tiers.keys() if sandbox else sides().map(func(x):return x.team) if pvp and rival != null else [team]):SynergyCatalog.light_comets(battle, int(t));SynergyCatalog.monster_leap(battle, int(t));SynergyCatalog.guard_shields(battle, int(t))
	_end_copies()
	if pvp and rival != null:rival._end_copies()
	current.phase = TurningPointState.Phase.RESOLVED
	current.remaining_real_time = 0.0
	resolve_count += 1
	if pvp:
		if remote or share:sent.emit({"t": "tp_resolve", "serial": serial, "log": log.duplicate(true), "stances": stances()})
		rival.current.resolved = true;rival.current.phase = TurningPointState.Phase.RESOLVED;rival.current.remaining_real_time = 0.0
		sent_cards.clear();sent_stances.clear()
		if not battle.finished:
			for side in sides():
				StrategyCommandExecutor.execute_all(side)
				side.cancel_card_selection()
			battle.clock.resume()
		return true
	for plan in current.enemy_plans:
		if battle.finished:
			break
		var request: Dictionary = EnemyPlanExecutor.execute(plan, battle)
		if not request.is_empty():
			ultimate_requested.emit(request.source_enemy_id, request.request)
	_run_stolen()
	if not battle.finished:
		StrategyCommandExecutor.execute_all(self)
		cancel_card_selection()
		battle.clock.resume()
	TutorialEvents.emit("battle_resumed")
	return true

## 모방: a copy of `kind` joins the hand for this turning point. The host makes the guest's copy
## and sends its id (tp_copy); the guest makes it only from that message.
func mimic_take(kind: StringName, id: int = -1) -> void:
	mimic_serial = -2
	if follower and id < 0:return
	var card := StrategyCardInstance.new();card.kind = kind
	card.card_id = id if id >= 0 else guild.state.next_strategy_card_number
	guild.state.next_strategy_card_number = maxi(guild.state.next_strategy_card_number, card.card_id + 1)
	guild.state.strategy_cards.append(card)
	hand.append(card.card_id);mimic_copies.append(card.card_id)
	battle.emit_combat_event(&"card_mimic", Vector2(ArenaMap.side * .5, ArenaMap.side * .5), {"team": team})
	if rival != null and rival.remote and not follower:rival.sent.emit({"t": "tp_copy", "serial": serial, "kind": String(kind), "card": card.card_id})
## 재사용: a copy not played in its turning point is gone (the card is used as before).
func _end_copies() -> void:
	for id in mimic_copies:
		var copy: StrategyCardInstance = guild.state.get_strategy_card(id)
		if copy != null:copy.consumed = true
		hand.erase(id)
	mimic_copies.clear()
	if mimic_serial == serial:mimic_serial = -1
	for id in copies:
		var card: StrategyCardInstance = guild.state.get_strategy_card(id)
		if card == null:continue
		if copies[id]:card.consumed = true
		else:used_cards[id] = true
	copies.clear()
## 역이용: each stolen strategy is planned again for the ally that took it and run at once.
func _run_stolen() -> void:
	if current == null:return
	var tower: TowerRunState = guild.state.tower
	var room: RoomState = tower.map.get_room(tower.selected_room_id) if tower != null and tower.map != null else null
	var i: float = EnemyStrategyPlanner.intensity(guild.state.strategy_progress.current_depth, room.room_type if room != null else RoomType.BATTLE)
	for s in current.stolen:
		var ally: BattleUnit = battle.find_actor(String(s.actor))
		if ally == null or not ally.alive or battle.finished:continue
		var plan: EnemyTurningPlan = EnemyStrategyPlanner.plan(ally, i, battle.rng, 3, &"normal", true, StringName(s.kind), StringName(s.tier))
		if plan != null:EnemyPlanExecutor.run(plan, ally, battle)
	current.stolen.clear()

func cancel() -> void:
	cancel_card_selection()
	enabled = false
	if rival != null and rival.enabled:rival.cancel()
	next_at = INF
	if current != null and not current.resolved:
		current.phase = TurningPointState.Phase.CANCELLED
		current.remaining_real_time = 0.0
		current.resolved = true

func permits_full_retreat() -> bool:
	# canRetreatTower does NOT exclude strategyBattleActive/frozen.
	return enabled and not battle.finished and battle.clock.state in [BattleClock.State.NORMAL, BattleClock.State.TURNING_SLOWDOWN, BattleClock.State.TURNING_PAUSED]

## The hand as instances, in slot order (consumed copies dropped; passives stay: 적용 중).
func hand_cards() -> Array[StrategyCardInstance]:
	var out: Array[StrategyCardInstance] = []
	for id in hand:
		var card: StrategyCardInstance = guild.state.get_strategy_card(id)
		if card != null and (not card.consumed or id in passive_cards): out.append(card)
	return out
## The plan an enemy prepared at this turning point (not yet carried out), or null.
func plan_of(enemy) -> EnemyTurningPlan:
	if current == null or enemy == null: return null
	for plan in current.enemy_plans:
		if plan.source_enemy_id == enemy.source_enemy_id and not plan.executed: return plan
	return null
## Tutorial: `enemy_id` prepares `kind` now (the turning point's other plans are dropped when
## `only`); the badge shows over its head.
func script_plan(enemy_id: String, kind: StringName, metadata: Dictionary, only: bool = true) -> bool:
	var enemy: BattleUnit = EnemyPlanExecutor.find_enemy(battle, enemy_id)
	if current == null or enemy == null or not enemy.alive:return false
	if only:current.enemy_plans.clear()
	var plan := EnemyTurningPlan.new();plan.plan_type = kind;plan.metadata = metadata;plan.source_enemy_id = enemy_id;plan.plan_id = current.turning_point_id + "_" + enemy_id
	current.enemy_plans.append(plan)
	return true
## Disruption: the enemy's plan is dropped, with its badge and ground warning.
func remove_plan(enemy) -> EnemyTurningPlan:
	var plan: EnemyTurningPlan = plan_of(enemy)
	if plan == null: return null
	current.enemy_plans.erase(plan)
	battle.emit_combat_event(&"plan_broken", enemy.position, {"actor_id": enemy.battle_id, "plan": String(plan.plan_type), "tier": String(plan.tier())})
	plan_broken.emit(plan.source_enemy_id, plan.plan_type)
	TutorialEvents.emit("enemy_strategy_canceled", {"enemy_id": plan.source_enemy_id})
	return plan
## 방벽 설치: a wall of `length` across the line to the enemies, blocking enemy shots for `life` s.
func add_wall(point: Vector2, length: float, life: float) -> void:
	var foes: Array = battle.units.filter(func(u): return u.alive and u.team != team)
	var toward := Vector2.RIGHT
	if not foes.is_empty():
		var center := Vector2.ZERO
		for f in foes: center += f.position
		center /= foes.size()
		if center.distance_to(point) > 1: toward = (center - point).normalized()
	battle.card_walls.append(CardWalls.make(point, toward.orthogonal(), length, life, team))
	battle.emit_combat_event(&"card_wall", point, {"angle": toward.orthogonal().angle(), "length": length})
## 치유 장판: a healing area at `point` for `life` s; allies inside heal `rate` of max HP a second.
func add_heal_zone(point: Vector2, radius: float, rate: float, life: float) -> void:
	battle.card_zones.append({"kind": "heal", "center": point, "radius": radius, "rate": rate, "life": life, "max_life": life, "tick": 0.0, "team": team})
	battle.emit_combat_event(&"card_heal_zone", point, {"radius": radius})
## Plays a hand card from the UI: on a unit (actor id) or at a field point.
func play(card_id: int, target_actor_id: String = "", point: Vector2 = Vector2.INF) -> Dictionary:
	if not is_paused(): return {"code": StrategyCardExecutor.Code.NOT_HOLD}
	card_serial += 1
	var request: String = current.turning_point_id + "_play_%d" % card_serial
	if follower:
		# The guest's play goes to the host; it takes effect when the turning point resolves.
		var check: Dictionary = StrategyCardExecutor.apply(self, card_id, target_actor_id, request, point, true)
		if check.get("code") == StrategyCardExecutor.Code.OK:
			# 재사용: the guest keeps its copy in hand until it plays it too (the host does the same).
			var kind: StringName = guild.state.get_strategy_card(card_id).kind
			if kind == &"reuse":reuse_serial = serial;sent_cards[card_id] = true
			elif reuse_serial == serial and not copies.has(card_id):reuse_serial = -1;copies[card_id] = false
			else:copies.erase(card_id);sent_cards[card_id] = true
			sent.emit({"t": "tp_play", "serial": serial, "card": card_id, "target": target_actor_id, "p": [point.x, point.y] if point.is_finite() else null})
		current.last_card_result = check
		return check
	if sandbox:_sandbox_side(card_id, target_actor_id)
	current.last_card_result = StrategyCardExecutor.apply(self, card_id, target_actor_id, request, point)
	if current.last_card_result.get("code") == StrategyCardExecutor.Code.OK:
		_played(card_id)
		# 커스텀 전투: every card stays in hand.
		if sandbox:
			var again: StrategyCardInstance = guild.state.get_strategy_card(card_id)
			again.consumed = false;again.wins_left = 0;used_cards.erase(card_id)
		if pvp:log.append({"team": team, "card": card_id, "target": target_actor_id, "p": [point.x, point.y] if point.is_finite() else null, "req": request});_relay(log[-1])
		var card: StrategyCardInstance = guild.state.get_strategy_card(card_id);var target: BattleUnit = battle.find_actor(target_actor_id) if not target_actor_id.is_empty() else null
		TutorialEvents.emit("card_used", {"card_id": String(card.kind) if card != null else "", "target_id": (target.source_enemy_id if target.team == 1 else target.source_member_id) if target != null else "", "target_type": target.data.type_id if target != null else -1})
	return current.last_card_result

## 커스텀 전투: the side a card plays for: an ally card the target's, an enemy card any other side
## than the target's, other cards the chosen unit's.
func _sandbox_side(card_id: int, target_actor_id: String) -> void:
	var card: StrategyCardInstance = guild.state.get_strategy_card(card_id)
	var data: StrategyCardData = StrategyCardCatalog.get_card(card.kind) if card != null else null
	if data == null:return
	var target: BattleUnit = battle.find_actor(target_actor_id) if not target_actor_id.is_empty() else battle.find_actor(current.selected_actor_id)
	if target == null:return
	if data.usage != &"unit_enemy":team = target.team;return
	team = target.team + 1
	for u in battle.units:
		if u.alive and u.team != target.team:team = u.team;break

## Host: a play (or stance) goes to the guest at once (tp_log); tp_resolve still carries the log.
func _relay(entry: Dictionary) -> void:
	var driver: TurningPointManager = battle.turning
	if driver != null and driver.remote and not driver.follower:driver.sent.emit({"t": "tp_log", "serial": serial, "entry": entry})

func select_card(id: int) -> bool:
	if not is_paused(): return false
	if current.selected_card_id == id:
		cancel_card_selection()
		return true
	var card: StrategyCardInstance = guild.state.get_strategy_card(id)
	if not id in hand or StrategyCardExecutor.hand_state(self, card) != &"ready": return false
	current.selection_serial += 1
	current.selected_card_id = id
	current.selected_request_id = current.turning_point_id + "_card_%d" % current.selection_serial
	current.last_card_result.clear()
	return true
func cancel_card_selection() -> void:
	if current != null:
		current.selected_card_id = 0
		current.selected_request_id = ""
func use_selected_card() -> Dictionary:
	if not is_paused() or current.selected_card_id == 0:
		return {"code": StrategyCardExecutor.Code.NOT_HOLD}
	var data: StrategyCardData = StrategyCardCatalog.get_card(guild.state.get_strategy_card(current.selected_card_id).kind)
	var target: String = current.selected_actor_id if data.usage == &"unit_enemy" or current.selected_member_id.is_empty() else current.selected_member_id
	current.last_card_result = StrategyCardExecutor.apply(self, current.selected_card_id, target, current.selected_request_id)
	if current.last_card_result.code == StrategyCardExecutor.Code.OK:
		cancel_card_selection()
	return current.last_card_result
