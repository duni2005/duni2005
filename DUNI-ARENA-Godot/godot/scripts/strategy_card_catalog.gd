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
	&"focus_fire": preload("res://data/strategy/focus_fire.tres"),
	&"trap": preload("res://data/strategy/trap.tres"),
	&"blood_pact": preload("res://data/strategy/blood_pact.tres"),
	&"loot": preload("res://data/strategy/loot.tres"),
	&"chain_command": preload("res://data/strategy/chain_command.tres"),
	&"execute": preload("res://data/strategy/execute.tres"),
	&"meteor": preload("res://data/strategy/meteor.tres"),
	&"gravity_orb": preload("res://data/strategy/gravity_orb.tres"),
	&"all_in": preload("res://data/strategy/all_in.tres"),
	&"the_moon": preload("res://data/strategy/the_moon.tres"),
	&"reuse": preload("res://data/strategy/reuse.tres"),
	&"rhythm": preload("res://data/strategy/rhythm.tres"),
	&"fate_dice": preload("res://data/strategy/fate_dice.tres"),
	&"training": preload("res://data/strategy/training.tres"),
	&"temper_shield": preload("res://data/strategy/temper_shield.tres"),
	&"usurp": preload("res://data/strategy/usurp.tres"),
	&"temperance": preload("res://data/strategy/temperance.tres"),
	&"the_tower": preload("res://data/strategy/the_tower.tres"),
	&"strength": preload("res://data/strategy/strength.tres"),
	&"counter": preload("res://data/strategy/counter.tres"),
	&"revive": preload("res://data/strategy/revive.tres"),
	&"full_heal": preload("res://data/strategy/full_heal.tres"),
	&"mad_movie": preload("res://data/strategy/mad_movie.tres"),
	&"slip": preload("res://data/strategy/slip.tres"),
	&"windstorm": preload("res://data/strategy/windstorm.tres"),
	&"sole_card": preload("res://data/strategy/sole_card.tres"),
	&"empty_hand": preload("res://data/strategy/empty_hand.tres"),
	&"disarm": preload("res://data/strategy/disarm.tres"),
	&"contagion": preload("res://data/strategy/contagion.tres"),
	&"echo": preload("res://data/strategy/echo.tres"),
	&"overload": preload("res://data/strategy/overload.tres"),
	&"debt": preload("res://data/strategy/debt.tres"),
	&"bounty": preload("res://data/strategy/bounty.tres"),
	&"insurance": preload("res://data/strategy/insurance.tres"),
	&"decoy": preload("res://data/strategy/decoy.tres"),
	&"mimic": preload("res://data/strategy/mimic.tres"),
	&"big_mango": preload("res://data/strategy/big_mango.tres"),
	&"endless_mango": preload("res://data/strategy/endless_mango.tres"),
	&"shield_plus": preload("res://data/strategy/shield_plus.tres"),
	&"high_risk": preload("res://data/strategy/high_risk.tres"),
	&"infiltrate": preload("res://data/strategy/infiltrate.tres"),
	&"elite_squad": preload("res://data/strategy/elite_squad.tres"),
	&"the_fool": preload("res://data/strategy/the_fool.tres"),
	&"the_devil": preload("res://data/strategy/the_devil.tres"),
	&"the_emperor": preload("res://data/strategy/the_emperor.tres"),
	&"hierophant": preload("res://data/strategy/hierophant.tres"),
	&"the_magician": preload("res://data/strategy/the_magician.tres"),
	&"the_chariot": preload("res://data/strategy/the_chariot.tres"),
	&"the_hanged": preload("res://data/strategy/the_hanged.tres"),
	&"the_hermit": preload("res://data/strategy/the_hermit.tres"),
	&"judgement": preload("res://data/strategy/judgement.tres"),
	&"the_star": preload("res://data/strategy/the_star.tres"),
	&"justice": preload("res://data/strategy/justice.tres"),
	&"death": preload("res://data/strategy/death.tres"),
	&"the_world": preload("res://data/strategy/the_world.tres"),
	&"ace_wands": preload("res://data/strategy/ace_wands.tres"),
	&"ace_cups": preload("res://data/strategy/ace_cups.tres"),
	&"king_swords": preload("res://data/strategy/king_swords.tres"),
	&"high_priestess": preload("res://data/strategy/high_priestess.tres"),
	&"knight_wands": preload("res://data/strategy/knight_wands.tres"),
	&"the_lovers": preload("res://data/strategy/the_lovers.tres"),
	&"knight_swords": preload("res://data/strategy/knight_swords.tres"),
	&"page_swords": preload("res://data/strategy/page_swords.tres"),
}
## Rarity (like items): 일반 · 희귀 · 영웅 · 전설, and 특성 above them (cards only). Shops, rewards,
## chests and gifts draw a rarity by ODDS first, then a card of it. The card frame is its colour.
const RARITIES: Array[StringName] = [&"common", &"rare", &"epic", &"legendary", &"trait"]
const RARITY_NAMES = {&"common":"일반", &"rare":"희귀", &"epic":"영웅", &"legendary":"전설", &"trait":"특성"}
const RARITY_COLORS = {&"common":Color("aab4c8"), &"rare":Color("5fb0ff"), &"epic":Color("b884ff"), &"legendary":Color("ffc34a"), &"trait":Color("39e6c8")}
const ODDS = {&"common":48.0, &"rare":30.0, &"epic":15.0, &"legendary":5.0, &"trait":1.0}
const RARITY = {
	&"mango":&"common", &"slip":&"common", &"insurance":&"common", &"shield":&"common", &"lunchbox":&"common", &"evade":&"common", &"disrupt":&"common", &"taunt":&"common",
	&"charge":&"rare", &"pressure":&"rare", &"seal":&"rare", &"rally":&"rare", &"barrier":&"rare",
	&"focus_fire":&"rare", &"trap":&"rare", &"blood_pact":&"rare", &"loot":&"rare", &"fate_dice":&"rare", &"training":&"rare",
	&"disarm":&"rare", &"contagion":&"rare", &"overload":&"rare", &"debt":&"rare", &"bounty":&"rare", &"decoy":&"rare", &"big_mango":&"rare",
	&"resonance":&"epic", &"block":&"epic", &"iron":&"epic", &"heal_zone":&"epic",
	&"chain_command":&"epic", &"execute":&"epic", &"meteor":&"epic", &"gravity_orb":&"epic",
	&"reuse":&"epic", &"rhythm":&"epic", &"temper_shield":&"epic", &"counter":&"epic", &"empty_hand":&"epic", &"echo":&"epic", &"mimic":&"epic", &"endless_mango":&"epic", &"shield_plus":&"epic", &"high_risk":&"epic", &"infiltrate":&"epic", &"elite_squad":&"epic",
	&"feast":&"legendary", &"command_flag":&"legendary", &"indomitable":&"legendary", &"all_in":&"legendary", &"usurp":&"legendary", &"revive":&"legendary", &"full_heal":&"legendary", &"mad_movie":&"legendary", &"windstorm":&"legendary", &"sole_card":&"legendary",
	&"ace_swords":&"trait", &"the_sun":&"trait", &"wheel_fortune":&"trait", &"the_moon":&"trait", &"temperance":&"trait", &"the_tower":&"trait", &"strength":&"trait",
	&"the_fool":&"trait", &"the_devil":&"trait", &"the_emperor":&"trait", &"hierophant":&"trait", &"the_magician":&"trait", &"the_chariot":&"trait", &"the_hanged":&"trait", &"the_hermit":&"trait", &"judgement":&"trait", &"the_star":&"trait", &"justice":&"trait", &"death":&"trait", &"the_world":&"trait", &"ace_wands":&"trait", &"ace_cups":&"trait", &"king_swords":&"trait", &"high_priestess":&"trait", &"knight_wands":&"trait", &"the_lovers":&"trait", &"knight_swords":&"trait", &"page_swords":&"trait",
}
## 특성 passives: [the synergy they add one to, the damage tag they raise by `amount`]. A main
## synergy's card only adds one to it (no tag, &"").
const TRAITS = {&"ace_swords":[&"gladiator", &""], &"the_sun":[&"light", &""], &"wheel_fortune":[&"storm", &"wind"], &"the_moon":[&"darkness", &"dark"], &"temperance":[&"frost", &"ice"], &"the_tower":[&"boom", &"explosion"], &"strength":[&"red", &"bleed"],
	&"the_fool":[&"wild", &""], &"the_devil":[&"forbidden", &""], &"the_emperor":[&"city", &""], &"hierophant":[&"jet", &""], &"the_magician":[&"magic", &""], &"the_chariot":[&"squad", &""], &"the_hanged":[&"monster", &""], &"the_hermit":[&"watcher", &""], &"judgement":[&"echo_main", &""], &"the_star":[&"ruler", &""], &"justice":[&"marksman", &""], &"death":[&"ruin", &""], &"the_world":[&"singularity", &""],
	&"ace_wands":[&"blaze", &"fire"], &"ace_cups":[&"mist", &"poison"], &"king_swords":[&"spark", &"lightning"], &"high_priestess":[&"flash", &"light"], &"knight_wands":[&"archer", &"projectile"], &"the_lovers":[&"precision", &"targeting"], &"knight_swords":[&"tempest", &"vortex"], &"page_swords":[&"blade", &"melee"]}
static func rarity_of(kind: StringName) -> StringName:return RARITY.get(kind, &"common")
static func rarity_name(kind: StringName) -> String:return RARITY_NAMES[rarity_of(kind)]
static func color_of(kind: StringName) -> Color:return RARITY_COLORS[rarity_of(kind)]
static func rarity_rank(kind: StringName) -> int:return RARITIES.find(rarity_of(kind))
## Where a card stands when cards are sorted by grade: 전설 first, 일반 last, then 특성.
static func grade_order(kind: StringName) -> int:return [&"legendary", &"epic", &"rare", &"common", &"trait"].find(rarity_of(kind))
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
## 역습 준비 is the other way round: 멀티 대전 only.
const PVP_ONLY = [&"counter", &"mimic"]
## Tower economy cards (gold, player HP): nothing to do in 멀티 대전.
const TOWER_ONLY = [&"debt", &"bounty", &"insurance", &"high_risk", &"infiltrate", &"elite_squad"]
static func banned(run: RunState) -> Array:
	var out: Array = PVP_ONLY.duplicate() if run == null or not run.run_id.begins_with("pvp_") else DEFINITIONS.keys().filter(func(k):return DEFINITIONS[k].disrupt != &"" or k in TOWER_ONLY)
	# A 특성 card the run already holds never comes again (shops, rewards, chests, gifts).
	if run != null:
		for card in run.strategy_cards:
			if TRAITS.has(card.kind) and not card.kind in out:out.append(card.kind)
	return out
## 잠입 / 최정예: sortie places the confirmed card loadout adds (+1 / -1).
static func sortie_bonus(run: RunState) -> int:
	var n: int = 0
	if run == null:return 0
	for id in run.card_loadout:
		var card: StrategyCardInstance = run.get_strategy_card(id)
		if card == null or card.consumed:continue
		if card.kind == &"infiltrate":n += int(get_card(&"infiltrate").amount)
		elif card.kind == &"elite_squad":n -= int(get_card(&"elite_squad").amount)
	return n
## The sortie limit of a battle room: its base (growth, trials) and the card loadout, at least 1.
static func room_sortie(run: RunState, base: int) -> int:return maxi(1, base + sortie_bonus(run))
static func get_card(kind: StringName) -> StrategyCardData:
	return DEFINITIONS.get(kind)
