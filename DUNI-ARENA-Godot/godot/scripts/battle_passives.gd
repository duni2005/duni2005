class_name BattlePassives
extends RefCounted
## Passive strategy cards: taken into a battle in a loadout slot and on for that battle, never
## played. When the battle starts (TurningPointManager is created) every passive in the hand is
## marked used: 소모 is consumed, 일반 is used this battle, 쿨타임 N starts its cooldown. Copies of
## the same passive apply once. A passive with a condition is on only while it holds.
## The battle keeps meta "passives" (kinds in hand order) and "passive_fired" (kind -> clock time
## of the last time its effect fired, for the HUD flash).
## 전열 정비 rally · 원소 공명 resonance · 지휘 깃발 command_flag · 불굴의 의지 indomitable ·
## 망고 도시락 lunchbox.
## 멀티 대전: each player's hand works for its own team (the metas of team 1 end in "_1").

## The battle meta `name` of `team`'s passives.
static func key(name: String, team: int) -> String:return name if team == 0 else "%s_%d" % [name, team]

static func start(manager: TurningPointManager) -> void:
	var battle: BattleManager = manager.battle;var team: int = manager.team
	var kinds: Array = []
	for card in manager.hand_cards():
		var data: StrategyCardData = StrategyCardCatalog.get_card(card.kind)
		if data == null or not data.passive():continue
		StrategyCardExecutor.record_use(manager, card, data)
		manager.passive_cards.append(card.card_id)
		if not card.kind in kinds:kinds.append(card.kind)
	battle.set_meta(key("passives", team), kinds)
	battle.set_meta(key("empty_slots", team), maxi(0, ArtifactCatalog.loadout_size(manager.guild.state) - manager.hand.size()))
	battle.set_meta(key("passive_fired", team), {})
	for kind in kinds:
		var data: StrategyCardData = StrategyCardCatalog.get_card(kind)
		if StrategyCardCatalog.TRAITS.has(kind):fire(battle, kind, team)
		match kind:
			&"rally":
				for u in allies(battle, team):
					u.shield_hp = maxf(u.shield_hp, CharacterAbility.shield_gain(u, u.max_hp * data.amount));u.shield_remaining = maxf(u.shield_remaining, data.duration)
					battle.emit_combat_event(&"passive_rally", u.position, {"actor_id": u.battle_id})
				fire(battle, kind, team)
			&"resonance":
				for e in element_counts(battle, team):
					var points: Array = allies(battle, team).filter(func(u): return CharacterCatalog.element(u.data.type_id) == e).map(func(u): return u.position)
					battle.emit_combat_event(&"passive_resonance", points[0], {"element": String(e), "points": points})
				if not element_counts(battle, team).is_empty():fire(battle, kind, team)

static func active(battle, team: int = 0) -> Array:
	return battle.get_meta(key("passives", team), []) if battle != null else []
static func has(battle, kind: StringName, team: int = 0) -> bool:return kind in active(battle, team)
## The deployed guild members still standing.
static func allies(battle, team: int = 0) -> Array:
	return battle.units.filter(func(u): return u.alive and u.original_team == team and not u.source_member_id.is_empty() and not ItemEffects.card_immune(u) and not GapItems.passive_immune(u))
## 지휘 깃발: every turning point heals the deployed allies by its share of their max HP.
static func on_turning_point(manager: TurningPointManager) -> void:
	var battle: BattleManager = manager.battle
	if not has(battle, &"command_flag", manager.team):return
	var data: StrategyCardData = StrategyCardCatalog.get_card(&"command_flag")
	for u in allies(battle, manager.team):StrategyEffects.heal(u, u.max_hp * data.amount)
	fire(battle, &"command_flag", manager.team)
## Living deployed allies per element (원소 공명): element -> count.
static func element_counts(battle, team: int = 0) -> Dictionary:
	var count: Dictionary = {}
	for u in allies(battle, team):
		var e: StringName = CharacterCatalog.element(u.data.type_id)
		if e != &"":count[e] = int(count.get(e, 0)) + 1
	return count
## Elements two or more living deployed allies share.
static func paired_elements(battle, team: int = 0) -> Array:
	var count: Dictionary = {}
	for u in allies(battle, team):
		var e: StringName = CharacterCatalog.element(u.data.type_id)
		if e != &"":count[e] = int(count.get(e, 0)) + 1
	return count.keys().filter(func(e): return count[e] >= 2)
static func condition_holds(battle, data: StrategyCardData, team: int = 0) -> bool:
	for c in data.conditions:
		if c == &"element_pair" and paired_elements(battle, team).is_empty():return false
	return true
## The HUD icon of the passive flashes.
static func fire(battle, kind: StringName, team: int = 0) -> void:
	var fired: Dictionary = battle.get_meta(key("passive_fired", team), {})
	fired[kind] = battle.clock.elapsed;battle.set_meta(key("passive_fired", team), fired)

## 원소 공명: an ally's damage grows by its share for every living deployed ally of its element
## (itself included).
static func outgoing(source) -> float:
	if source == null or source.battle == null or source.team != source.original_team or source.source_member_id.is_empty() or not has(source.battle, &"resonance", source.team) or ItemEffects.card_immune(source) or GapItems.passive_immune(source):return 1.0
	var e: StringName = CharacterCatalog.element(source.data.type_id)
	if e == &"":return 1.0
	var battle = source.battle;var team: int = source.team
	var n: int = int(element_counts(battle, team).get(e, 0))
	if n <= 0:return 1.0
	if battle.clock.elapsed - float(battle.get_meta(key("passive_fired", team), {}).get(&"resonance", -9.0)) > 1.5:fire(battle, &"resonance", team)
	return 1.0 + StrategyCardCatalog.get_card(&"resonance").amount * n

## 불굴의 의지: the first lethal hit on an ally is ignored and it is 무적 for 5 s (once).
static func indomitable(u) -> bool:
	var battle = u.battle
	if battle == null or u.team != u.original_team or u.source_member_id.is_empty() or not has(battle, &"indomitable", u.team) or ItemEffects.card_immune(u) or GapItems.passive_immune(u) or battle.get_meta(key("indomitable_used", u.team), false):return false
	var data: StrategyCardData = StrategyCardCatalog.get_card(&"indomitable")
	battle.set_meta(key("indomitable_used", u.team), true)
	# The lethal hit is ignored (the resolver drops it); then 무적 for its time.
	u.current_hp = maxf(1, u.current_hp);u.invincible_remaining = maxf(u.invincible_remaining, data.duration)
	u.velocity = Vector2.ZERO;u.knockback_velocity = Vector2.ZERO
	battle.emit_combat_event(&"passive_indomitable", u.position, {"actor_id": u.battle_id})
	fire(battle, &"indomitable", u.team)
	return true

## 망고 도시락: a won battle heals the deployed members still standing by 15% of max HP.
## Returns member_id -> healed HP (also kept as battle meta "lunchbox_healed" for the result).
## 매드무비: the strongest living deployed ally gets +amount 공격력 and 궁극기 충전 효율 for every
## fallen deployed ally of its side.
static func mad_movie(u) -> float:
	if u.battle == null or not has(u.battle, &"mad_movie", u.original_team) or u.source_member_id.is_empty() or GapItems.passive_immune(u):return 1.0
	var team: int = u.original_team;var best = null;var best_power: float = -1;var fallen: int = 0
	for v in u.battle.units:
		if v.original_team != team or v.source_member_id.is_empty():continue
		if not v.alive:fallen += 1;continue
		var power: float = UnitStatTable.damage_stat(v, UnitStatTable.main_kind(v.data.type_id)) * v.max_hp
		if power > best_power:best = v;best_power = power
	return 1.0 + StrategyCardCatalog.get_card(&"mad_movie").amount * fallen if best == u else 1.0
## 빈손의 지휘관: 공격력 +amount for every empty card slot of the side.
static func empty_hand(u) -> float:
	if u.battle == null or u.source_member_id.is_empty() or not has(u.battle, &"empty_hand", u.original_team) or GapItems.passive_immune(u):return 1.0
	return 1.0 + StrategyCardCatalog.get_card(&"empty_hand").amount * int(u.battle.get_meta(key("empty_slots", u.original_team), 0))
## 비장의 카드: the hand holds a single active card.
static func sole_card(manager: TurningPointManager) -> bool:
	var count: int = 0
	for id in manager.hand:
		var card: StrategyCardInstance = manager.guild.state.get_strategy_card(id)
		if card != null and not id in manager.mimic_copies and not manager.copies.has(id) and not StrategyCardCatalog.get_card(card.kind).passive():count += 1
	return count == 1
## 잔향: an ally's ultimate gives the nearest other ally of its side 궁극기 게이지.
static func echo(u) -> void:
	if u.battle == null or not has(u.battle, &"echo", u.original_team) or u.character_specific_state.has("mirrorOf"):return
	var best = null
	for v in u.battle.units:
		if v != u and v.alive and v.original_team == u.original_team and not v.source_member_id.is_empty() and not GapItems.passive_immune(v) and (best == null or v.position.distance_to(u.position) < best.position.distance_to(u.position)):best = v
	if best == null:return
	if best.ultimate.gain(best, StrategyCardCatalog.get_card(&"echo").amount) > 0:
		fire(u.battle, &"echo", u.original_team);u.battle.emit_combat_event(&"passive_echo", best.position, {"from": u.position})
## 과부하 (strategy card): once the ultimate it filled has played out, 기절.
static func after_ultimate(u) -> void:
	if u.state_value("overloadStun") <= 0:return
	var time: float = u.state_value("overloadStun");u.set_state("overloadStun", 0.0)
	StatusController.stun(u, time)
	u.battle.emit_combat_event(&"card_overload_stun", u.position, {"actor_id": u.battle_id})
## 하이리스크 하이리턴: allies take more damage.
static func taken(u) -> float:
	if u.battle == null or u.source_member_id.is_empty() or not has(u.battle, &"high_risk", u.original_team) or GapItems.passive_immune(u):return 1.0
	return 1.0 + StrategyCardCatalog.get_card(&"high_risk").amount
## 하이리스크 하이리턴 / 최정예: a won battle pays gold and tokens (meta "win_cards" for the result).
const WIN_TOKENS = {&"high_risk": 2, &"elite_squad": 1}
static func win_cards(battle, guild: GuildManager, reason: int) -> Dictionary:
	var out: Dictionary = {}
	if not is_instance_valid(battle) or reason != BattleEndReason.Value.VICTORY:return out
	for kind in WIN_TOKENS:
		if not has(battle, kind):continue
		var gold: int = int(StrategyCardCatalog.get_card(kind).extra)
		guild.state.gold += gold;guild.state.tokens += int(WIN_TOKENS[kind])
		out[kind] = {"gold": gold, "tokens": int(WIN_TOKENS[kind])};fire(battle, kind)
	battle.set_meta("win_cards", out)
	return out
## 보험: the share of player HP a fall costs (1: all of it).
static func death_share(battle) -> float:
	return StrategyCardCatalog.get_card(&"insurance").amount if is_instance_valid(battle) and has(battle, &"insurance") else 1.0
## 빚 계약: a won battle pays gold, a lost or left one costs player HP. Returns the change (meta
## "debt_result" for the result page): {"gold": n} or {"hp": n}.
static func debt(battle, guild: GuildManager, reason: int) -> Dictionary:
	if not is_instance_valid(battle) or not has(battle, &"debt"):return {}
	var data: StrategyCardData = StrategyCardCatalog.get_card(&"debt")
	var out: Dictionary = {}
	if reason == BattleEndReason.Value.VICTORY:
		guild.state.gold += int(data.amount);out = {"gold": int(data.amount)}
	elif reason in [BattleEndReason.Value.DEFEAT, BattleEndReason.Value.RETREAT, BattleEndReason.Value.DRAW]:
		guild.state.player_hp = maxf(0, guild.state.player_hp - data.extra);out = {"hp": int(data.extra)}
		if guild.state.player_hp <= 0:
			guild.state.game_over = true;guild.state.game_over_reason = RunState.GameOverReason.PLAYER_HP
	battle.set_meta("debt_result", out);fire(battle, &"debt")
	return out
## 지휘관의 리듬: 공격속도 +amount for every active card its side played in this battle.
static func attack_speed(u) -> float:
	if u.battle == null or not u.battle.has_meta(key("rhythm_plays", u.original_team)) or GapItems.passive_immune(u):return 1.0
	return 1.0 + StrategyCardCatalog.get_card(&"rhythm").amount * int(u.battle.get_meta(key("rhythm_plays", u.original_team)))
## 훈련 교본: a won battle gives every unit that fought in it (fallen ones too) EXP. Returns it (0: none).
static func train(battle, guild: GuildManager, result: BattleResult, team: int = 0) -> int:
	if result.end_reason != BattleEndReason.Value.VICTORY or not is_instance_valid(battle) or not has(battle, &"training", team):return 0
	var gained: int = int(StrategyCardCatalog.get_card(&"training").amount)
	for id in result.participating_member_ids:
		var m: GuildMemberState = guild.get_member(id)
		if m == null:continue
		var old_max: float = guild.member_max_hp(m);m.add_exp(gained)
		if m.is_alive():GuildMemberCombatStats.heal(guild, m, maxf(0, guild.member_max_hp(m) - old_max))
	fire(battle, &"training", team)
	return gained
static func settle(battle, guild: GuildManager, victory: bool) -> Dictionary:
	var healed: Dictionary = {}
	if not victory or not has(battle, &"lunchbox"):return healed
	var data: StrategyCardData = StrategyCardCatalog.get_card(&"lunchbox")
	for u in battle.units:
		if u.original_team != 0 or u.source_member_id.is_empty() or ItemEffects.card_immune(u):continue
		var member: GuildMemberState = guild.get_member(u.source_member_id)
		if member == null or not member.is_alive():continue
		var gain: float = GuildMemberCombatStats.heal(guild, member, guild.member_stats(member).max_hp * data.amount)
		if gain > 0:healed[member.member_id] = gain
	battle.set_meta("lunchbox_healed", healed)
	fire(battle, &"lunchbox")
	return healed
