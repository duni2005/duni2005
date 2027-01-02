class_name ArenaRules
extends RefCounted
## 투기장 (event): after its story, 관중석에 앉기 (SEAT_GOLD, then the room ends) or 투기장에 들어간다:
## one unit against one elite (no 서포터) far above the floor, with 투기장의 환호 (HP_BUFF more HP).
## Balance (simulated: a floor's best unit with its stars and items): it wins about 1 in 3
## (영웅 ~48%, 희귀 ~42%, 고급 ~24%); the elite's own HP and damage are lower than a room elite's
## (CHAMPION_HP, DAMAGE) because it fights alone, one on one.
## A win pays gold(); win or lose, the room ends with the fight (no retreat).
const SEAT_GOLD: int = 600
## Levels above the floor's average enemy (대전: above the round's level).
const LEVEL_BONUS: int = 4
## The champion's own HP and damage (an elite's body), then 투기장의 환호: HP_BUFF more HP.
const CHAMPION_HP: float = 2.4
const DAMAGE: float = 1.45
const HP_BUFF: float = 1.3
## 대전: the champion is this much sturdier and stronger again (units there carry more stars and items).
const PVP_HP: float = 1.5
const PVP_DAMAGE: float = 1.25
## ...and both grow by this share every round (players grow faster than the round level).
const PVP_PER_ROUND: float = .05
const GOLD_BASE: int = 1500
const GOLD_STEP: int = 200
const PVP_GOLD_BASE: int = 1200
const PVP_GOLD_STEP: int = 350
## 대전: the round's unit level (simulated: a side's best unit gains about this much a round).
const PVP_LEVEL_PER_ROUND: float = .85
const SPOT := Vector2(640, 400)

static func is_arena(room) -> bool:return room != null and room.room_type == RoomType.EVENT and room.event_type == &"arena"
## The fight has been chosen (its champion stands in the room).
static func fighting(room) -> bool:return is_arena(room) and room.encounter != null and not room.encounter.enemies.is_empty()
static func sortie(room, limit: int) -> int:return mini(limit, 1) if is_arena(room) else limit
static func pvp(state: RunState) -> bool:return state.run_id.begins_with("pvp_")
## A win's gold: grows with the floor (대전: the round).
static func gold(depth: int, is_pvp: bool) -> int:
	return PVP_GOLD_BASE + PVP_GOLD_STEP * depth if is_pvp else GOLD_BASE + GOLD_STEP * depth
static func level(depth: int, is_pvp: bool) -> int:
	return (floori(PVP_LEVEL_PER_ROUND * depth + .5) if is_pvp else TowerMapGenerator.average_level(depth)) + LEVEL_BONUS
## Units that may come out as the champion: every playable one but the 서포터.
static func pool() -> Array:return CharacterCatalog.playable().filter(func(t):return UnitRole.of(t) != UnitRole.SU)

## Puts the champion in `room` (seeded by the room, so a reload meets the same one).
static func setup(room: RoomState, state: RunState) -> EnemySpawnEntry:
	var is_pvp: bool = pvp(state);var depth: int = maxi(0, room.floor_index)
	var generator := TowerMapGenerator.new();generator.rng.seed = hash("%s/%s:arena" % [state.run_id, room.room_id])
	var none: Array[EnemySpawnEntry] = []
	var e := EnemySpawnEntry.new();e.unit_type_id = generator.pick(pool(), none, depth);e.set_rank(&"elite")
	e.hp_multiplier = CHAMPION_HP * HP_BUFF;e.damage_multiplier = DAMAGE;e.level = level(depth, is_pvp);e.enemy_id = "%s/enemy_000" % room.room_id;e.initial_position = SPOT
	# 대전 has no tower chapters: the champion keeps chapter 1's strength (the round's level scales it).
	var chapter: int = TowerEnemyStatsAssembler.chapter_of(e)
	if is_pvp and chapter >= 2:
		var A = TowerEnemyStatsAssembler
		e.hp_multiplier *= A.CH1_BOSS_HP / ((1 + float(A.CHAPTER_HP[mini(chapter, 4)])) * A.LATER_BOSS_HP)
		e.damage_multiplier *= A.CH1_BOSS_DAMAGE / ((1 + float(A.CHAPTER_POWER[mini(chapter, 4)])) * A.LATER_BOSS_DAMAGE)
	if is_pvp:
		var grow: float = 1 + PVP_PER_ROUND * depth
		e.hp_multiplier *= PVP_HP * grow;e.damage_multiplier *= PVP_DAMAGE * grow
	var item_rng := RandomNumberGenerator.new();item_rng.seed = hash("%s:items" % e.enemy_id)
	e.items = EnemyItems.roll(item_rng, depth, &"elite")
	if room.encounter == null:room.encounter = EncounterState.new()
	room.encounter.room_kind = RoomType.EVENT;room.encounter.depth = room.floor_index;room.encounter.formation = &"전열";room.encounter.enemies.assign([e])
	var data: UnitData = CharacterCatalog.all()[e.unit_type_id]
	var enemy: EnemyRoomState = room.add_enemy(e.enemy_id, data, e.initial_position)
	enemy.spawn = e;enemy.combat_stats = TowerEnemyStatsAssembler.assemble(data, e);enemy.current_hp = enemy.combat_stats.max_hp
	room.gold_reward = gold(depth, is_pvp);room.token_reward = 0
	return e
