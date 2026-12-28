class_name TowerEnemyStatsAssembler
extends RefCounted
## dist/tower.js towerEnemyStats: enemy scaling is independent of guild growth. 0.99.7: the items an
## enemy wears count like a guild member's, and 미니보스 / 보스 are tougher (RANK_HP, RANK_DAMAGE;
## off with the balance layer for the source-parity tests).
const RANK_HP = {&"normal": 1.0, &"elite": 1.1, &"boss": 1.1}
const RANK_DAMAGE = {&"normal": 1.0, &"elite": 1.05, &"boss": 1.05}
## 0.99.40 (balance layer): chapter 1's 미니보스 and 보스 are weaker (CH1_BOSS_*); from chapter 2 every
## enemy gets CHAPTER_HP more HP and CHAPTER_POWER more damage per chapter past the first.
const CH1_BOSS_HP: float = .65
const CH1_BOSS_DAMAGE: float = .7
## 0.99.53: 미니보스 and 보스 of chapters 2-4 were weaker too; 0.115.5 sets them back to full (1.0).
const LATER_BOSS_HP: float = 1.0
const LATER_BOSS_DAMAGE: float = 1.0
## 0.115: more HP and damage from chapter 2 (floor 6) on, much more from chapter 3 (floor 11).
const CHAPTER_POWER = {2: .2, 3: .45, 4: .65}
## 0.115.4: HP grows much more by chapter (CHAPTER_HP), damage a bit more (CHAPTER_POWER).
const CHAPTER_HP = {2: .4, 3: .8, 4: 1.2}
## Enemies get this much more max HP per level than guild units (LEVEL_HP), before the factors.
const LEVEL_HP_EXTRA: float = 16.0
## 0.115.2: enemies also get more damage per level.
const LEVEL_DAMAGE_EXTRA: float = 3.0
## 0.115.3: 방어력 관통 grows floor by floor: PEN_PER_FLOOR a floor after PEN_START_FLOOR, at most PEN_MAX.
const PEN_START_FLOOR: int = 3
const PEN_PER_FLOOR: float = .025
const PEN_MAX: float = .5
## 0.99.87: 챕터 보스 (rank boss) are weaker again, in every chapter (0.115.5: .8 -> .9;
## 0.116.141: HP .9 -> 1.05, damage .9 -> .96).
const CHAPTER_BOSS_HP: float = 1.05
const CHAPTER_BOSS_DAMAGE: float = .96
## The chapter (1-4) of a tower enemy from its id ("floor:lane/enemy_N"); 0 when it has none.
static func chapter_of(entry: EnemySpawnEntry) -> int:
	if not ":" in entry.enemy_id:return 0
	return int(entry.enemy_id.get_slice(":", 0)) / TowerMapGenerator.CHAPTER_FLOORS + 1
## HP and damage factor of a tower enemy's floor: EARLY_EASE on floor 1, 1.0 from floor 13 on.
static func early_ease(entry: EnemySpawnEntry) -> float:
	if not ":" in entry.enemy_id:return 1.0
	return lerpf(TowerMapGenerator.EARLY_EASE, 1.0, TowerMapGenerator.ease_of(int(entry.enemy_id.get_slice(":", 0))))
## 방어력 관통 of a tower enemy (floor 4 2.5% ... floor 20 42.5%); 0 outside the tower.
static func floor_pen(entry: EnemySpawnEntry) -> float:
	if not ":" in entry.enemy_id:return 0.0
	return clampf(PEN_PER_FLOOR * (int(entry.enemy_id.get_slice(":", 0)) + 1 - PEN_START_FLOOR), 0.0, PEN_MAX)
static func assemble(data: UnitData, entry: EnemySpawnEntry) -> UnitCombatStats:
	# Level growth scales the damage stats; elite/boss damage multipliers scale attack % (the
	# whole hit), defense multipliers every defense.
	var stats := UnitCombatStats.leveled(data, entry.level, .8 * entry.hp_multiplier, .8, .8 * entry.defense_multiplier, .8 * entry.speed_multiplier)
	if UnitBalance.enabled:
		stats.max_hp += floorf(LEVEL_HP_EXTRA * maxi(0, entry.level) * .8 * entry.hp_multiplier + .5)
		var extra: float = LEVEL_DAMAGE_EXTRA * maxi(0, entry.level) * .8
		if stats.physical_damage > 0:stats.physical_damage += extra
		if stats.magic_damage > 0:stats.magic_damage += extra
		stats.defense_pen = floor_pen(entry)
	for kind in entry.items:
		var item: ItemData = ItemCatalog.get_item(kind)
		if item != null:stats.apply_item(item)
	Growth.grow_crystal(stats, entry.level)
	stats.finish_items()
	var chapter_hp: float = 1.0;var chapter_damage: float = 1.0
	if UnitBalance.enabled:
		var chapter: int = chapter_of(entry)
		if chapter == 1 and entry.rank in [&"elite", &"boss"]:chapter_hp = CH1_BOSS_HP;chapter_damage = CH1_BOSS_DAMAGE
		elif chapter >= 2:
			chapter_hp = 1 + float(CHAPTER_HP.get(mini(chapter, 4), 0.0));chapter_damage = 1 + float(CHAPTER_POWER.get(mini(chapter, 4), 0.0))
			if entry.rank in [&"elite", &"boss"]:chapter_hp *= LATER_BOSS_HP;chapter_damage *= LATER_BOSS_DAMAGE
		if entry.rank == &"boss":chapter_hp *= CHAPTER_BOSS_HP * (1 + ChapterBossBuff.hp(chapter));chapter_damage *= CHAPTER_BOSS_DAMAGE
		# Early and middle floors: a little less HP and damage (TowerMapGenerator.EARLY_EASE).
		var ease: float = early_ease(entry);chapter_hp *= ease;chapter_damage *= ease
		stats.max_hp *= float(RANK_HP.get(entry.rank, 1.0)) * chapter_hp
	stats.max_hp = floorf(stats.max_hp + .5)
	stats.attack = entry.damage_multiplier * (float(RANK_DAMAGE.get(entry.rank, 1.0)) * chapter_damage if UnitBalance.enabled else 1.0) * stats.attack
	stats.physical_defense *= entry.defense_multiplier;stats.magic_defense *= entry.defense_multiplier
	stats.scale *= entry.body_scale;stats.rank = entry.rank;stats.level = entry.level
	return stats
