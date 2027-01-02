class_name GuildMemberCombatStats
extends RefCounted
## Integer level growth (UnitCombatStats.leveled: HP +20, physical/magic +3 … per level; defense
## GrowthRules.LEVEL_DEFENSE), multiplicative gear, attack % growth from fang kills. Stars multiply HP
## and damage (GrowthRules.STAR_BONUS), every defense less (STAR_DEFENSE_BONUS), raise attack and move speed (STAR_ATTACK_SPEED, STAR_SPEED),
## add points to every tag (STAR_POINTS) and add equipment slots.
static func assemble(data: UnitData,member: GuildMemberState,inventory: InventoryService) -> UnitCombatStats:
	var level: int=member.level;var star: float=1+GrowthRules.star_bonus(member.stars)
	var guard: float=1+GrowthRules.star_defense_bonus(member.stars)
	# 역할 (UnitRole) sets how much each stat grows a level.
	var stats:=UnitCombatStats.leveled(data,level,star,star,guard,1+GrowthRules.star_speed(member.stars),true)
	stats.attack_speed+=GrowthRules.star_attack_speed(member.stars);stats.stars=member.stars
	stats.physical_defense=floorf(stats.physical_defense*guard+.5);stats.magic_defense=floorf(stats.magic_defense*guard+.5)
	if member.stars>0:
		for key in UnitStatTable.ELEMENTS+UnitStatTable.DAMAGE_TAGS+[UnitStatTable.ULTIMATE_STAT]:stats.flat[key]=float(stats.flat.get(key,0))+GrowthRules.star_points(member.stars)
	var plain: int=0
	for instance in inventory.equipped(member.member_id):
		var item: ItemData=ItemCatalog.of(instance)
		if item==null:continue
		if item.grade!=&"ancient":plain+=1
		stats.apply_item(item)
		if instance.growth>0 and item.effect!=&"":stats.growth[item.effect]=instance.growth
	Growth.grow_crystal(stats,level)
	# 마법 토큰 상점: the 학회 스탯 강화 bought this run.
	MagicShopRules.apply_stats(stats,inventory.run,member.unit_type_id)
	stats.finish_items()
	# 0.97: 예비대의 휘장, 연승의 띠, 정복자의 왕관, 망고 신자의 염주 grow over the run.
	BuildItems.run_stats(stats,inventory.run)
	# 탐욕의 황금손: attack % from the gold the guild holds.
	if stats.has(&"greedPouch"):stats.attack*=1+ItemEffects.greed_attack(inventory.run.gold)
	# 마나 압축 (마나 가디언): max HP from the 마법 토큰 spent this run.
	stats.max_hp+=SynergyCatalog.mana_hp(inventory.run,member.member_id) if inventory.run!=null else 0.0
	# 무시무시한 괴물 (몬스터): max HP from this run's kills.
	stats.max_hp+=SynergyCatalog.monster_hp(inventory.run,member.member_id) if inventory.run!=null else 0.0
	# 마녀 오두막: 초록 약물 (최대 HP +500, 공격력 -30%) and 붉은 약물 (공격력 +25%, 받는 피해 +30%).
	var green: int=int(member.potions.get("green",0));var red: int=int(member.potions.get("red",0))
	stats.max_hp+=GREEN_HP*green
	stats.max_hp=floorf(stats.max_hp+.5)
	stats.equipment_attack_without_growth=stats.attack
	stats.attack*=1+member.fang_kills*stats.fang_rate()
	stats.attack*=pow(1-GREEN_ATTACK,green)*pow(1+RED_ATTACK,red)
	# 제단의 저주: 받는 피해 +10% each.
	stats.damage_taken*=pow(1+RED_TAKEN,red)*pow(1+ALTAR_TAKEN,int(member.potions.get("altarCurse",0)));stats.potions=member.potions.duplicate()
	# 붉은 계약: 받는 피해 +15% for each item that is not 고대.
	if contracted(member):stats.damage_taken*=1+CONTRACT_TAKEN*plain
	return stats
## 붉은 계약서: a signed unit ("redContract" mark, kept through 승급) wears up to CONTRACT_ANCIENT 고대.
const CONTRACT_ANCIENT: int = 4
const CONTRACT_TAKEN: float = .15
static func contracted(member: GuildMemberState) -> bool:return member != null and int(member.potions.get("redContract",0)) > 0
static func ancient_limit(member: GuildMemberState) -> int:return CONTRACT_ANCIENT if contracted(member) else ItemTuning.ANCIENT_PER_UNIT
const GREEN_HP: float = 500
const GREEN_ATTACK: float = .3
const RED_ATTACK: float = .25
const RED_TAKEN: float = .3
const ALTAR_TAKEN: float = .1
static func equipment_limit(member: GuildMemberState) -> int:return 2+clampi(member.stars,0,GrowthRules.MAX_STARS)+level_slots(member.level)
## Item slots a level adds (0.99.8 balance layer): +1 at Lv.10 and +1 more at Lv.20.
const SLOT_LEVELS: Array[int] = [10, 20]
## The first level above `level` that adds an item slot (0: none left).
static func next_slot_level(level: int) -> int:
	for l in SLOT_LEVELS:
		if l>level and UnitBalance.enabled:return l
	return 0
static func level_slots(level: int) -> int:
	return SLOT_LEVELS.filter(func(l):return level>=l).size() if UnitBalance.enabled else 0
static func heal(guild: GuildManager,member: GuildMemberState,base: float,revive: bool=false) -> float:
	if member==null or base<=0 or not is_finite(base) or not member.is_alive() and not revive:return 0
	var stats: UnitCombatStats=guild.member_stats(member);var was_down: bool=not member.is_alive()
	var gain: float=minf(maxf(0,stats.max_hp-member.current_hp),base*stats.healing_received)
	member.current_hp+=gain
	# 귀환 (마법 토큰 상점 아티팩트): a fallen unit brought back.
	if was_down and member.is_alive():MagicShopRules.on_revive(guild)
	return gain
static func reset_bomber(member: GuildMemberState) -> void:
	var state: Dictionary=member.character_specific_state;state["bomberRush"]=false;state["bomberRushTime"]=0;state["bomberFuse"]=null;member.character_specific_state=state

