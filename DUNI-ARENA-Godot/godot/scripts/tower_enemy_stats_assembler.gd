class_name TowerEnemyStatsAssembler
extends RefCounted
## dist/tower.js towerEnemyStats: enemy scaling is independent of guild growth. 0.99.7: the items an
## enemy wears count like a guild member's, and 미니보스 / 보스 are tougher (RANK_HP, RANK_DAMAGE;
## off with the balance layer for the source-parity tests).
const RANK_HP = {&"normal": 1.0, &"elite": 1.1, &"boss": 1.1}
const RANK_DAMAGE = {&"normal": 1.0, &"elite": 1.05, &"boss": 1.05}
## 0.99.40 (balance layer): chapter 1's 미니보스 and 보스 are weaker (CH1_BOSS_*); from chapter 2 every
## enemy gets CHAPTER_POWER more HP and damage per chapter past the first.
const CH1_BOSS_HP: float = .65
const CH1_BOSS_DAMAGE: float = .7
## 0.99.53: 미니보스 and 보스 of chapters 2-4 are weaker too (on top of CHAPTER_POWER).
const LATER_BOSS_HP: float = .85
const LATER_BOSS_DAMAGE: float = .85
const CHAPTER_POWER: float = .08
## 0.99.87: 챕터 보스 (rank boss) are weaker again, in every chapter.
const CHAPTER_BOSS_HP: float = .8
const CHAPTER_BOSS_DAMAGE: float = .8
## The chapter (1-4) of a tower enemy from its id ("floor:lane/enemy_N"); 0 when it has none.
static func chapter_of(entry: EnemySpawnEntry) -> int:
	if not ":" in entry.enemy_id:return 0
	return int(entry.enemy_id.get_slice(":", 0)) / TowerMapGenerator.CHAPTER_FLOORS + 1
static func assemble(data: UnitData, entry: EnemySpawnEntry) -> UnitCombatStats:
	# Level growth scales the damage stats; elite/boss damage multipliers scale attack % (the
	# whole hit), defense multipliers every defense.
	var stats := UnitCombatStats.from_table(data, .8 * (1 + entry.level * .12) * entry.hp_multiplier, .8 * (1 + entry.level * .08), .8 * (1 + entry.level * .08) * entry.defense_multiplier, .8 * (1 + entry.level * .02) * entry.speed_multiplier)
	for kind in entry.items:
		var item: ItemData = ItemCatalog.get_item(kind)
		if item != null:stats.apply_item(item)
	stats.finish_items()
	var chapter_hp: float = 1.0;var chapter_damage: float = 1.0
	if UnitBalance.enabled:
		var chapter: int = chapter_of(entry)
		if chapter == 1 and entry.rank in [&"elite", &"boss"]:chapter_hp = CH1_BOSS_HP;chapter_damage = CH1_BOSS_DAMAGE
		elif chapter >= 2:
			chapter_hp = 1 + CHAPTER_POWER * (chapter - 1);chapter_damage = chapter_hp
			if entry.rank in [&"elite", &"boss"]:chapter_hp *= LATER_BOSS_HP;chapter_damage *= LATER_BOSS_DAMAGE
		if entry.rank == &"boss":chapter_hp *= CHAPTER_BOSS_HP;chapter_damage *= CHAPTER_BOSS_DAMAGE
		stats.max_hp *= float(RANK_HP.get(entry.rank, 1.0)) * chapter_hp
	stats.max_hp = floorf(stats.max_hp + .5)
	stats.attack = entry.damage_multiplier * (float(RANK_DAMAGE.get(entry.rank, 1.0)) * chapter_damage if UnitBalance.enabled else 1.0) * stats.attack
	stats.physical_defense *= entry.defense_multiplier;stats.magic_defense *= entry.defense_multiplier
	stats.scale *= entry.body_scale;stats.rank = entry.rank;stats.level = entry.level
	return stats
