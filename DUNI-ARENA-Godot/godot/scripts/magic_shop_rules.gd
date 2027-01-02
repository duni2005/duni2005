class_name MagicShopRules
extends RefCounted
## 마법 토큰 상점 (학회): a shop level (1-4) kept for the run, raised with 마법 토큰. Each stock
## (rolled after a battle fought with 학회 on, and again after a level-up) has, by level:
##   학회 스탯 강화 STAT_SLOTS: a permanent bonus for every 학회 unit, owned or recruited later;
##   무작위 상품 RANDOM_SLOTS: HP 회복, 경험치, an item, a strategy card, item packs, 부활;
##   유닛 영입 UNIT_SLOTS: 학회 units by UNIT_ODDS.
## The run keeps its level in synergy_state["magic_level"] and the bought bonuses (in shown
## units: %, points, HP) in synergy_state["magic_stats"].

const MAX_LEVEL: int = 4
## Tokens to go from level n to n + 1 (index n - 1).
const UPGRADE_COSTS: Array[int] = [25, 55, 110]
## 대전 earns fewer tokens (one battle a round): its upgrades cost less.
const PVP_UPGRADE_COSTS: Array[int] = [12, 30, 60]
const STAT_SLOTS: Array[int] = [2, 2, 3, 4]
const RANDOM_SLOTS: Array[int] = [2, 2, 3, 4]
const UNIT_SLOTS: Array[int] = [2, 2, 3, 4]

## 학회 스탯 강화: key -> [name, amounts by level, percent]. 공격력 · 공격속도 are %, 모든 속성 points.
const STATS = {
	"attack": ["공격력", [2, 3, 5, 7], true],
	"magic": ["마법 피해", [3, 5, 8, 12], false],
	"hp": ["최대 HP", [20, 35, 55, 80], false],
	"defense": ["방어력", [3, 5, 8, 12], false],
	"atk_speed": ["공격속도", [2, 3, 5, 7], true],
	"element": ["모든 속성", [5, 8, 12, 18], false],
}
const STAT_PRICES: Array[int] = [8, 12, 18, 26]

## 무작위 상품: kind -> weights by level (0 = not in that level's stock).
const RANDOM_WEIGHTS = {
	"heal": [25, 18, 12, 8],
	"exp": [25, 20, 15, 12],
	"item": [30, 30, 25, 22],
	"card": [20, 17, 13, 10],
	"pack_rare": [0, 15, 12, 10],
	"pack_epic": [0, 0, 10, 14],
	"pack_legendary": [0, 0, 5, 14],
	"revive": [0, 0, 8, 10],
}
## HP 회복: share of max HP for every living unit; 경험치: EXP for every unit; 부활: HP share.
const HEAL = [.3, .45, .6, .8]
const HEAL_PRICES: Array[int] = [5, 7, 9, 12]
const EXP = [60, 120, 200, 320]
const EXP_PRICES: Array[int] = [6, 10, 15, 22]
const REVIVE_HP: float = .5
const REVIVE_PRICE: int = 10
const PACK_PRICES = {"pack_rare": 15, "pack_epic": 30, "pack_legendary": 60}
## 무작위 아이템 grade odds (%) by level.
const ITEM_ODDS = [
	{&"common": 70.0, &"rare": 30.0},
	{&"common": 30.0, &"rare": 50.0, &"epic": 20.0},
	{&"rare": 45.0, &"epic": 45.0, &"legendary": 10.0},
	{&"rare": 15.0, &"epic": 50.0, &"legendary": 35.0},
]
## 학회 유닛 grade odds (%) by level, tiers 일반 · 고급 · 희귀 · 영웅 · 전설. A tier 학회 has no
## unit of falls to the nearest lower tier it has (else the nearest higher one).
const UNIT_ODDS = [[70.0, 30.0, 0.0, 0.0, 0.0], [40.0, 40.0, 20.0, 0.0, 0.0], [10.0, 25.0, 30.0, 25.0, 10.0], [0.0, 5.0, 10.0, 35.0, 50.0]]
## 학회 units cost their full recruit price (in 마법 토큰: 마법사 10, 희귀 25, 영웅 35, 전설 75).
const UNIT_RATE: float = 1.0
## Items and strategy cards: 1 마법 토큰 per this much of their gold price.
const GOODS_GOLD: float = 40.0

static func level(run: RunState) -> int:return clampi(int(run.synergy_state.get("magic_level", 1)), 1, MAX_LEVEL)
## Tokens for the next level, -1 at the top.
static func upgrade_cost(run: RunState) -> int:
	if level(run) >= MAX_LEVEL:return -1
	return (PVP_UPGRADE_COSTS if run.run_id.begins_with("pvp_") else UPGRADE_COSTS)[level(run) - 1]
static func stat_total(run: RunState, key: String) -> float:return float(run.synergy_state.get("magic_stats", {}).get(key, 0))
static func stat_amount(key: String, lv: int) -> float:return float(STATS[key][1][clampi(lv, 1, MAX_LEVEL) - 1])
static func stat_line(key: String, amount: float) -> String:
	return "%s +%d%s" % [STATS[key][0], roundi(amount), "%" if STATS[key][2] else ""]
static func is_magic_unit(type_id: int) -> bool:return type_id in SynergyCatalog.DEFS[SynergyCatalog.MAGIC].units

## The bought bonuses on a 학회 unit's stats (before finish_items, so damage points turn into damage).
static func apply_stats(stats: UnitCombatStats, run: RunState, type_id: int) -> void:
	if run == null or not is_magic_unit(type_id) or run.synergy_state.get("magic_stats", {}).is_empty():return
	stats.attack *= 1 + stat_total(run, "attack") / 100.0
	stats.magic_power += stat_total(run, "magic") / UnitStatTable.REF_DAMAGE
	stats.max_hp += stat_total(run, "hp")
	stats.armor += stat_total(run, "defense")
	stats.attack_speed += stat_total(run, "atk_speed") / 100.0
	stats.add_flat(UnitStatTable.ELEMENT_STAT, stat_total(run, "element") / 100.0)

## A fresh stock for the shop's level.
static func stock(run: RunState, rng: RandomNumberGenerator, guild: GuildManager = null) -> Array:
	var lv: int = level(run);var offers: Array = [];var n: int = 0
	var keys: Array = STATS.keys()
	for i in range(STAT_SLOTS[lv - 1]):
		var key: String = keys.pop_at(rng.randi_range(0, keys.size() - 1))
		n += 1;offers.append({"id": "m%d" % n, "category": "stat", "kind": key, "amount": stat_amount(key, lv), "level": lv, "bought": false})
	var weights: Dictionary = {}
	for kind in RANDOM_WEIGHTS:
		var w: int = int(RANDOM_WEIGHTS[kind][lv - 1])
		if kind == "revive" and (guild == null or guild.all_members().all(func(m):return m.is_alive())):w = 0
		if w > 0:weights[kind] = w
	for i in range(RANDOM_SLOTS[lv - 1]):
		if weights.is_empty():break
		var kind: String = _weighted(rng, weights);weights.erase(kind)
		n += 1;offers.append(_random_offer(run, rng, kind, lv, "m%d" % n))
	for i in range(UNIT_SLOTS[lv - 1]):
		n += 1;offers.append({"id": "m%d" % n, "category": "unit", "kind": str(_magic_unit(rng, lv)), "level": lv, "bought": false})
	# 마법 토큰 수입 강화: one of the shop's own 아티팩트 the run does not have yet.
	var left: Array = artifacts(lv).filter(func(id):return not ArtifactCatalog.has(run, id))
	if not left.is_empty():
		n += 1;offers.append({"id": "m%d" % n, "category": "artifact", "kind": String(left[rng.randi_range(0, left.size() - 1)]), "level": lv, "bought": false})
	for o in offers:o["price"] = price(o)
	return offers
static func _weighted(rng: RandomNumberGenerator, weights: Dictionary) -> String:
	var total: float = 0
	for k in weights:total += float(weights[k])
	var roll: float = rng.randf() * total
	for k in weights:
		roll -= float(weights[k])
		if roll < 0:return k
	return weights.keys()[-1]
static func _random_offer(run: RunState, rng: RandomNumberGenerator, kind: String, lv: int, id: String) -> Dictionary:
	var o: Dictionary = {"id": id, "category": kind, "kind": kind, "level": lv, "bought": false}
	match kind:
		"heal":o["amount"] = HEAL[lv - 1]
		"exp":o["amount"] = EXP[lv - 1]
		"revive":o["amount"] = REVIVE_HP
		"item":o["kind"] = String(ItemRewards.roll(rng, ITEM_ODDS[lv - 1], 1, ItemRewards.owned_legendaries(run))[0])
		"card":o["kind"] = String(StrategyCardCatalog.roll(rng, StrategyCardCatalog.banned(run)))
		"pack_rare", "pack_epic", "pack_legendary":o["category"] = "pack";o["kind"] = PackRules.ITEM_PREFIX + kind.trim_prefix("pack_");o["pack"] = kind
	return o
static func _magic_unit(rng: RandomNumberGenerator, lv: int) -> int:
	var by_tier: Dictionary = {}
	for t in SynergyCatalog.DEFS[SynergyCatalog.MAGIC].units:
		if not by_tier.has(UnitRarity.tier(t)):by_tier[UnitRarity.tier(t)] = []
		by_tier[UnitRarity.tier(t)].append(t)
	var odds: Array = UNIT_ODDS[lv - 1];var roll: float = rng.randf() * 100.0;var tier: int = 1
	for i in range(odds.size()):
		roll -= float(odds[i])
		if roll < 0:tier = i + 1;break
	var pick: int = -1
	for t in range(tier, 0, -1):
		if by_tier.has(t):pick = t;break
	if pick < 0:
		for t in range(tier + 1, 6):
			if by_tier.has(t):pick = t;break
	var pool: Array = by_tier[pick]
	return int(pool[rng.randi_range(0, pool.size() - 1)])

## The shop's own 아티팩트 a shop of level `lv` can offer.
static func artifacts(lv: int) -> Array:
	return ArtifactCatalog.DEFS.keys().filter(func(id):return ArtifactCatalog.DEFS[id].get("shop", false) and int(ArtifactCatalog.DEFS[id].level) <= lv)
## An offer's price in 마법 토큰 (items and cards follow today's gold price / GOODS_GOLD).
static func price(o: Dictionary) -> int:
	var lv: int = clampi(int(o.get("level", 1)), 1, MAX_LEVEL)
	match String(o.category):
		"stat":return STAT_PRICES[lv - 1]
		"heal":return HEAL_PRICES[lv - 1] if o.has("amount") else int(o.get("price", 6))
		"exp":return EXP_PRICES[lv - 1] if o.has("amount") else int(o.get("price", 8))
		"revive":return REVIVE_PRICE
		"pack":return int(PACK_PRICES.get(String(o.get("pack", "")), 9))
		"item":return maxi(1, ceili(ItemCatalog.price(StringName(o.kind)) / GOODS_GOLD))
		"card":
			var card: StrategyCardData = StrategyCardCatalog.get_card(StringName(o.kind))
			return maxi(1, ceili(card.gold_price / GOODS_GOLD)) if card != null else int(o.get("price", 1))
		"artifact":return int(ArtifactCatalog.DEFS[StringName(o.kind)].price) if ArtifactCatalog.DEFS.has(StringName(o.kind)) else 0
		"unit":return maxi(1, roundi(UnitRarity.price(int(o.kind)) * SynergyCatalog.MAGIC_PER_TOKEN * (UNIT_RATE if o.has("level") else 1.0)))
	return int(o.get("price", 0))

## Raises the shop one level and restocks it at the new level. Returns {ok, code}.
static func upgrade(guild: GuildManager, rng: RandomNumberGenerator) -> Dictionary:
	var run: RunState = guild.state;var cost: int = upgrade_cost(run)
	if cost < 0:return {"ok": false, "code": "max"}
	if SynergyCatalog.magic_tokens(run) < cost:return {"ok": false, "code": "funds"}
	SynergyCatalog.spend_magic_tokens(guild, cost);run.synergy_state["magic_level"] = level(run) + 1
	if SynergyCatalog.magic_shop(run).get("open", false):run.synergy_state["magic_shop"] = {"open": true, "offers": stock(run, rng, guild)}
	return {"ok": true, "level": level(run)}

## Buys one offer. `member_id` names the fallen unit for 부활. Returns {ok, code, text}.
static func buy(guild: GuildManager, offer_id: String, content: TowerContentService, member_id: String = "") -> Dictionary:
	var run: RunState = guild.state;var shop: Dictionary = SynergyCatalog.magic_shop(run)
	if not shop.get("open", false):return {"ok": false, "code": "closed"}
	var offer: Dictionary = {}
	for o in shop.offers:
		if o.id == offer_id:offer = o
	if offer.is_empty() or offer.bought:return {"ok": false, "code": "invalid"}
	offer["price"] = price(offer)
	if SynergyCatalog.magic_tokens(run) < int(offer.price):return {"ok": false, "code": "funds"}
	var text: String = ""
	match String(offer.category):
		"stat":
			var totals: Dictionary = run.synergy_state.get("magic_stats", {}).duplicate()
			totals[offer.kind] = float(totals.get(offer.kind, 0)) + float(offer.amount);run.synergy_state["magic_stats"] = totals
			text = "학회 유닛 " + stat_line(offer.kind, float(offer.amount))
		"item", "pack":InventoryService.new(run).give(StringName(offer.kind));text = ItemCatalog.get_item(StringName(offer.kind)).display_name
		"card":text = StrategyCardCatalog.get_card(run.give_strategy_card(StringName(offer.kind)).kind).display_name
		"unit":
			if content != null and content.guild_full():return {"ok": false, "code": "guild_full"}
			text = guild.definition(int(offer.kind)).display_name;guild.create_member(int(offer.kind))
		"heal":
			var share: float = float(offer.get("amount", .3))
			for m in guild.living_members():GuildMemberCombatStats.heal(guild, m, guild.member_max_hp(m) * share)
			text = "모든 생존 유닛 HP +%d%%" % roundi(share * 100)
		"exp":
			var gain: int = int(offer.get("amount", 60))
			for m in guild.all_members():
				var old_max: float = guild.member_max_hp(m);m.add_exp(gain)
				if m.is_alive():GuildMemberCombatStats.heal(guild, m, maxf(0, guild.member_max_hp(m) - old_max))
			text = "모든 유닛 경험치 +%d" % gain
		"artifact":
			if not ArtifactCatalog.grant(run, StringName(offer.kind)):return {"ok": false, "code": "owned"}
			text = ArtifactCatalog.name_of(StringName(offer.kind))
		"revive":
			var member: GuildMemberState = guild.get_member(member_id) if not member_id.is_empty() else null
			if member == null or member.is_alive():return {"ok": false, "code": "invalid_target"}
			GuildMemberCombatStats.heal(guild, member, guild.member_max_hp(member) * float(offer.get("amount", REVIVE_HP)), true);GuildMemberCombatStats.reset_bomber(member)
			text = "%s 부활" % guild.definition(member.unit_type_id).display_name
	SynergyCatalog.spend_magic_tokens(guild, int(offer.price));offer["bought"] = true
	return {"ok": true, "text": text}

# ---- 마법 토큰 수입 강화 (the shop's 아티팩트) ----
static func gain(run: RunState, amount: int) -> void:
	if run != null and amount > 0:run.synergy_state["magic_tokens"] = SynergyCatalog.magic_tokens(run) + amount
static func _tokens(id: StringName) -> int:return int(ArtifactCatalog.DEFS[id].get("tokens", 0))
## 증표: each enemy unit (not a summon) that fell in the battle, a chance at a token. Returns the gain.
static func on_battle(guild: GuildManager, battle, rng: RandomNumberGenerator, team: int = 0) -> int:
	if guild == null or not is_instance_valid(battle) or not ArtifactCatalog.has(guild.state, ArtifactCatalog.TOKEN_MARK):return 0
	var got: int = 0;var chance: float = float(ArtifactCatalog.DEFS[ArtifactCatalog.TOKEN_MARK].chance)
	for u in battle.units:
		if u.original_team == team or u.alive or u.source_enemy_id.is_empty() and u.source_member_id.is_empty():continue
		if rng.randf() < chance:got += 1
	gain(guild.state, got);return got
## 조커: an active strategy card played.
static func on_card(guild: GuildManager) -> void:
	if guild != null and ArtifactCatalog.has(guild.state, ArtifactCatalog.JOKER):gain(guild.state, _tokens(ArtifactCatalog.JOKER))
## 귀환: a fallen guild unit brought back.
static func on_revive(guild: GuildManager) -> void:
	if guild != null and ArtifactCatalog.has(guild.state, ArtifactCatalog.HOMECOMING):gain(guild.state, _tokens(ArtifactCatalog.HOMECOMING))
## 진화: a unit promoted. 푸른 구 (점성술사의 방) too: gold, more in a 대전.
static func on_promote(guild: GuildManager) -> void:
	if guild != null and ArtifactCatalog.has(guild.state, ArtifactCatalog.EVOLUTION):gain(guild.state, _tokens(ArtifactCatalog.EVOLUTION))
	if guild != null and ArtifactCatalog.has(guild.state, ArtifactCatalog.BLUE_ORB):
		guild.state.gold += int(ArtifactCatalog.DEFS[ArtifactCatalog.BLUE_ORB]["pvp_gold" if guild.state.run_id.begins_with("pvp_") else "gold"])
## 성과: entering the next floor (대전: the next round), per 10 tokens held. Returns the gain.
static func on_floor(run: RunState, pvp: bool = false) -> int:
	if run == null or not ArtifactCatalog.has(run, ArtifactCatalog.ACHIEVEMENT):return 0
	var d: Dictionary = ArtifactCatalog.DEFS[ArtifactCatalog.ACHIEVEMENT]
	var got: int = SynergyCatalog.magic_tokens(run) / 10 * int(d.pvp_tokens if pvp else d.tokens)
	gain(run, got);return got
## 결말: gold for every 10 tokens spent (counted over the run). Returns the gold.
static func on_spend(run: RunState, amount: int) -> int:
	if run == null or amount <= 0:return 0
	var before: int = int(run.synergy_state.get("magic_spent", 0));var after: int = before + amount
	run.synergy_state["magic_spent"] = after
	if not ArtifactCatalog.has(run, ArtifactCatalog.FINALE):return 0
	var gold: int = (after / 10 - before / 10) * int(ArtifactCatalog.DEFS[ArtifactCatalog.FINALE].gold)
	run.gold += gold;return gold
