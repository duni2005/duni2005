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
	battle.set_meta(key("passive_fired", team), {})
	for kind in kinds:
		var data: StrategyCardData = StrategyCardCatalog.get_card(kind)
		if StrategyCardCatalog.TRAITS.has(kind):fire(battle, kind, team)
		match kind:
			&"rally":
				for u in allies(battle, team):
					u.shield_hp = maxf(u.shield_hp, u.max_hp * data.amount);u.shield_remaining = maxf(u.shield_remaining, data.duration)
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
	return battle.units.filter(func(u): return u.alive and u.original_team == team and not u.source_member_id.is_empty() and not ItemEffects.card_immune(u))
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
	if source == null or source.battle == null or source.team != source.original_team or source.source_member_id.is_empty() or not has(source.battle, &"resonance", source.team) or ItemEffects.card_immune(source):return 1.0
	var e: StringName = CharacterCatalog.element(source.data.type_id)
	if e == &"":return 1.0
	var battle = source.battle;var team: int = source.team
	var n: int = int(element_counts(battle, team).get(e, 0))
	if n <= 0:return 1.0
	if battle.clock.elapsed - float(battle.get_meta(key("passive_fired", team), {}).get(&"resonance", -9.0)) > 1.5:fire(battle, &"resonance", team)
	return 1.0 + StrategyCardCatalog.get_card(&"resonance").amount * n

## 불굴의 의지: the first ally that would fall stays at 30% HP with 2 s invincibility (once).
static func indomitable(u) -> bool:
	var battle = u.battle
	if battle == null or u.team != u.original_team or u.source_member_id.is_empty() or not has(battle, &"indomitable", u.team) or ItemEffects.card_immune(u) or battle.get_meta(key("indomitable_used", u.team), false):return false
	var data: StrategyCardData = StrategyCardCatalog.get_card(&"indomitable")
	battle.set_meta(key("indomitable_used", u.team), true)
	u.current_hp = maxf(1, u.max_hp * data.amount);u.invincible_remaining = maxf(u.invincible_remaining, data.duration)
	u.velocity = Vector2.ZERO;u.knockback_velocity = Vector2.ZERO
	battle.emit_combat_event(&"passive_indomitable", u.position, {"actor_id": u.battle_id})
	fire(battle, &"indomitable", u.team)
	return true

## 망고 도시락: a won battle heals the deployed members still standing by 15% of max HP.
## Returns member_id -> healed HP (also kept as battle meta "lunchbox_healed" for the result).
## 매드무비: the strongest living deployed ally gets +amount 공격력 and 궁극기 충전 효율 for every
## fallen deployed ally of its side.
static func mad_movie(u) -> float:
	if u.battle == null or not has(u.battle, &"mad_movie", u.original_team) or u.source_member_id.is_empty():return 1.0
	var team: int = u.original_team;var best = null;var best_power: float = -1;var fallen: int = 0
	for v in u.battle.units:
		if v.original_team != team or v.source_member_id.is_empty():continue
		if not v.alive:fallen += 1;continue
		var power: float = UnitStatTable.damage_stat(v, UnitStatTable.main_kind(v.data.type_id)) * v.max_hp
		if power > best_power:best = v;best_power = power
	return 1.0 + StrategyCardCatalog.get_card(&"mad_movie").amount * fallen if best == u else 1.0
## 지휘관의 리듬: 공격속도 +amount for every active card its side played in this battle.
static func attack_speed(u) -> float:
	if u.battle == null or not u.battle.has_meta(key("rhythm_plays", u.original_team)):return 1.0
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
