class_name StrategyCardCatalog
extends RefCounted
## Card definitions are data (data/strategy/*.tres): card kind (active / passive), usage, cooldown
## type, conditions, disruption grade and effect numbers.
const DEFINITIONS = {
	&"mango": preload("res://data/strategy/mango.tres"),
	&"evade": preload("res://data/strategy/evade.tres"),
	&"charge": preload("res://data/strategy/charge.tres"),
	&"shield": preload("res://data/strategy/shield.tres"),
	&"iron": preload("res://data/strategy/iron.tres"),
	&"taunt": preload("res://data/strategy/taunt.tres"),
	&"disrupt": preload("res://data/strategy/disrupt.tres"),
	&"block": preload("res://data/strategy/block.tres"),
	&"seal": preload("res://data/strategy/seal.tres"),
	&"barrier": preload("res://data/strategy/barrier.tres"),
	&"feast": preload("res://data/strategy/feast.tres"),
	&"rally": preload("res://data/strategy/rally.tres"),
	&"resonance": preload("res://data/strategy/resonance.tres"),
	&"command_flag": preload("res://data/strategy/command_flag.tres"),
	&"indomitable": preload("res://data/strategy/indomitable.tres"),
	&"lunchbox": preload("res://data/strategy/lunchbox.tres"),
	&"heal_zone": preload("res://data/strategy/heal_zone.tres"),
	&"pressure": preload("res://data/strategy/pressure.tres"),
	&"ace_swords": preload("res://data/strategy/ace_swords.tres"),
	&"the_sun": preload("res://data/strategy/the_sun.tres"),
	&"wheel_fortune": preload("res://data/strategy/wheel_fortune.tres"),
}
## Rarity (like items): 일반 · 희귀 · 영웅 · 전설, and 특성 above them (cards only). Shops, rewards,
## chests and gifts draw a rarity by ODDS first, then a card of it. The card frame is its colour.
const RARITIES: Array[StringName] = [&"common", &"rare", &"epic", &"legendary", &"trait"]
const RARITY_NAMES = {&"common":"일반", &"rare":"희귀", &"epic":"영웅", &"legendary":"전설", &"trait":"특성"}
const RARITY_COLORS = {&"common":Color("aab4c8"), &"rare":Color("5fb0ff"), &"epic":Color("b884ff"), &"legendary":Color("ffc34a"), &"trait":Color("39e6c8")}
const ODDS = {&"common":48.0, &"rare":30.0, &"epic":15.0, &"legendary":5.0, &"trait":2.0}
const RARITY = {
	&"mango":&"common", &"shield":&"common", &"lunchbox":&"common", &"evade":&"common", &"disrupt":&"common", &"taunt":&"common",
	&"charge":&"rare", &"pressure":&"rare", &"seal":&"rare", &"rally":&"rare", &"barrier":&"rare",
	&"resonance":&"epic", &"block":&"epic", &"iron":&"epic", &"heal_zone":&"epic",
	&"feast":&"legendary", &"command_flag":&"legendary", &"indomitable":&"legendary",
	&"ace_swords":&"trait", &"the_sun":&"trait", &"wheel_fortune":&"trait",
}
## 특성 passives: [the synergy they add one to, the damage tag they raise by `amount`].
const TRAITS = {&"ace_swords":[&"gladiator", &"melee"], &"the_sun":[&"light", &"light"], &"wheel_fortune":[&"storm", &"wind"]}
static func rarity_of(kind: StringName) -> StringName:return RARITY.get(kind, &"common")
static func rarity_name(kind: StringName) -> String:return RARITY_NAMES[rarity_of(kind)]
static func color_of(kind: StringName) -> Color:return RARITY_COLORS[rarity_of(kind)]
static func rarity_rank(kind: StringName) -> int:return RARITIES.find(rarity_of(kind))
## One card: a rarity by ODDS (among rarities with a card left), then one of its cards.
static func roll(rng: RandomNumberGenerator, exclude: Array = []) -> StringName:
	var pools: Dictionary = {}
	for kind in DEFINITIONS:
		if not kind in exclude:
			if not pools.has(rarity_of(kind)):pools[rarity_of(kind)] = []
			pools[rarity_of(kind)].append(kind)
	if pools.is_empty():return &""
	var total: float = 0
	for r in pools:total += float(ODDS[r])
	var pick: float = rng.randf() * total;var chosen: StringName = pools.keys()[0]
	for r in RARITIES:
		if not pools.has(r):continue
		pick -= float(ODDS[r])
		if pick <= 0:chosen = r;break
	var pool: Array = pools[chosen]
	return pool[rng.randi_range(0, pool.size() - 1)]
## `count` different cards.
static func roll_many(rng: RandomNumberGenerator, count: int, exclude: Array = []) -> Array:
	var out: Array = []
	for i in range(count):
		var kind: StringName = roll(rng, exclude + out)
		if kind == &"":break
		out.append(kind)
	return out
## Cards a run never gets: 멀티 대전 has no enemy special strategies, so no card that removes one.
static func banned(run: RunState) -> Array:
	if run == null or not run.run_id.begins_with("pvp_"):return []
	return DEFINITIONS.keys().filter(func(k):return DEFINITIONS[k].disrupt != &"")
static func get_card(kind: StringName) -> StrategyCardData:
	return DEFINITIONS.get(kind)
