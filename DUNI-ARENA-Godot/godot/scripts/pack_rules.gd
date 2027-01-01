class_name PackRules
extends RefCounted
## 꾸러미 (consumables): a unit pack per unit grade (UnitRarity tiers 1-5) offers UNIT_CHOICES units of
## that grade, an item pack per item grade (ItemTuning.GRADES) ITEM_CHOICES items of it; one is taken.
## Opening keeps the choices on the pack (ItemInstance.variant, comma-separated; growth = rerolls
## used), so leaving mid-way brings back the same choices. Packs are in no reward or enemy pool; the 마법 토큰 상점 sells item packs (MagicShopRules).
const UNIT_CHOICES: int = 3
const ITEM_CHOICES: int = 4
## 새로고침 gold, in order (two in all).
const REROLL_COSTS = [500, 1000]
const UNIT_PREFIX: String = "unitPack"
const ITEM_PREFIX: String = "itemPack_"

static func kinds() -> Array[StringName]:
	var out: Array[StringName] = []
	for tier in range(1, 6):out.append(StringName(UNIT_PREFIX + str(tier)))
	for grade in ItemTuning.GRADES:out.append(StringName(ITEM_PREFIX + grade))
	return out
static func is_pack(kind: StringName) -> bool:return is_unit(kind) or is_item(kind)
static func is_unit(kind: StringName) -> bool:return String(kind).begins_with(UNIT_PREFIX)
static func is_item(kind: StringName) -> bool:return String(kind).begins_with(ITEM_PREFIX)
static func tier(kind: StringName) -> int:return int(String(kind).substr(UNIT_PREFIX.length()))
static func grade(kind: StringName) -> StringName:return StringName(String(kind).substr(ITEM_PREFIX.length()))
static func color(kind: StringName) -> Color:
	return UnitRarity.COLORS[tier(kind)] if is_unit(kind) else ItemTuning.GRADE_COLORS.get(grade(kind), Color.WHITE)
static func grade_name(kind: StringName) -> String:
	return UnitRarity.NAMES[tier(kind)] if is_unit(kind) else ItemTuning.GRADE_NAMES.get(grade(kind), "")
static func make(kind: StringName) -> ItemData:
	var item := ItemData.new();item.kind = kind;item.consumable = true;item.grade = &"common";item.gold_price = 0
	var what: String = "유닛" if is_unit(kind) else "아이템"
	item.display_name = "%s %s 꾸러미" % [grade_name(kind), what]
	item.description = "[꾸러미 열기]\n%s %s %d개 중 1개를 골라 얻는다." % [grade_name(kind), what, UNIT_CHOICES if is_unit(kind) else ITEM_CHOICES]
	return item
## Next 새로고침 price, -1 when both are used.
static func reroll_cost(instance: ItemInstance) -> int:
	return int(REROLL_COSTS[instance.growth]) if instance.growth < REROLL_COSTS.size() else -1
static func opened(instance: ItemInstance) -> bool:return instance.variant != &""
static func choices(instance: ItemInstance) -> Array:
	if not opened(instance):return []
	var out: Array = []
	for part in String(instance.variant).split(","):out.append(int(part) if is_unit(instance.kind) else StringName(part))
	return out
## Fresh choices for the pack (distinct; owned 전설 items left out).
static func roll(rng: RandomNumberGenerator, run: RunState, kind: StringName) -> Array:
	if is_unit(kind):
		var pool: Array = CharacterCatalog.playable().filter(func(t):return UnitRarity.tier(t) == tier(kind))
		var out: Array = []
		while out.size() < UNIT_CHOICES and not pool.is_empty():out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
		return out
	return Array(ItemRewards.roll(rng, {grade(kind):1.0}, ITEM_CHOICES, ItemRewards.owned_legendaries(run)))
static func store(instance: ItemInstance, picks: Array) -> void:
	instance.variant = StringName(",".join(picks.map(func(p):return str(p))))
## Save check: an opened pack holds valid choices of its grade.
static func valid(instance: ItemInstance) -> bool:
	if instance.growth < 0 or instance.growth > REROLL_COSTS.size():return false
	for pick in choices(instance):
		if is_unit(instance.kind) and (not pick in CharacterCatalog.playable() or UnitRarity.tier(pick) != tier(instance.kind)):return false
		if is_item(instance.kind) and ItemCatalog.grade_of(pick) != grade(instance.kind):return false
	return true
