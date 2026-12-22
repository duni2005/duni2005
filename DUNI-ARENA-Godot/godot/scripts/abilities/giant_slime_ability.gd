extends "res://scripts/abilities/slime_ability.gd"
## 거대 슬라임 (chapter 2 미니보스): a big slime with the slime's hop and body slam, no ultimate.
## When it falls it bursts (physical · explosion · area · poison) and splits in two, up to
## GIANT_SPLITS times (1 → 2 → 4 → 8 → 16); each split fires SPRAY_COUNT slime shots all around.
## Split slimes deal SPLIT_DAMAGE_STEP less damage per split (10% → 20% → 30% → 40%). The last
## ones only burst. Its own strategy 물컹한 박치기 (EnemyTurningPlan.BUMP) is used by every slime
## of the family at once.
const GIANT_SPLITS: int = 4
const GIANT_SCALE: float = 1.6
const GIANT_SPLIT_HP: float = .45
const GIANT_SPLIT_SCALE: float = .82
const SPLIT_DAMAGE_STEP: float = .1
const BURST_RADIUS: float = 80
const SPRAY_COUNT: int = 8
const SPRAY_SPEED: float = 460

func on_spawn(u) -> void:
	super(u)
	if not u.character_specific_state.has("giantSized") and u.combat_stats != null:
		u.combat_stats.scale *= GIANT_SCALE;u.set_state("giantSized", 1.0)
func can_cast(_u) -> bool:return false
func can_ultimate(_u, _t) -> bool:return false

## Called instead of dying (CharacterLifecycle.intercept_lethal): bursts and splits; false once it
## has split GIANT_SPLITS times (then it only bursts as it dies).
static func split(u) -> bool:
	var done: int = int(u.state_value("slimeSplits"))
	if done >= GIANT_SPLITS:return false
	if u.combat_stats == null:u.combat_stats = UnitCombatStats.from_table(u.data)
	queue_burst(u, true)
	var stats: UnitCombatStats = shrunk(u.combat_stats, done)
	u.combat_stats = stats;u.current_hp = stats.max_hp
	u.set_state("slimeSplits", done + 1)
	u.invincible_remaining = maxf(u.invincible_remaining, .35)
	var away: Vector2 = Vector2.from_angle(u.battle.rng.randf_range(0, TAU))
	u.knockback_velocity = away * 260
	if not u.source_enemy_id.is_empty():u.set_state("splitSource", u.source_enemy_id)
	var state: Dictionary = u.character_specific_state.duplicate(true)
	for key in ["slimeLeap", "leapHeight", "burnStacks", "poisonStacks", "darkMark", "lightMark"]:state.erase(key)
	u.battle.queue_spawn(u, u.position - away * 30, halved(stats, 1.0), state, -away * 260)
	u.battle.emit_combat_event(&"slime_split", u.position, {"actor_id": u.battle_id, "split": done + 1})
	return true
## `stats` after split number `done` + 1: HP GIANT_SPLIT_HP, a smaller body, and damage down to
## 1 - SPLIT_DAMAGE_STEP × splits of the unsplit slime's.
static func shrunk(stats: UnitCombatStats, done: int) -> UnitCombatStats:
	var copy: UnitCombatStats = halved(stats, 1.0)
	var k: float = (1 - SPLIT_DAMAGE_STEP * (done + 1)) / (1 - SPLIT_DAMAGE_STEP * done)
	copy.max_hp *= GIANT_SPLIT_HP;copy.physical_damage *= k;copy.magic_damage *= k;copy.scale *= GIANT_SPLIT_SCALE
	return copy
## Damage share left after `splits` splits (1, .9, .8, .7, .6).
static func damage_share(splits: int) -> float:return 1 - SPLIT_DAMAGE_STEP * splits

## The blast (and, on a split, the spray) runs at the end of the step (BattleManager.burst_queue).
static func queue_burst(u, spray: bool) -> void:
	u.battle.burst_queue.append({"unit": u, "point": u.position, "radius": BURST_RADIUS * u.combat_scale(), "damage": UnitStatTable.raw(u, &"burst"), "spray": UnitStatTable.raw(u, &"spray") if spray else 0.0})
static func flush(battle) -> void:
	var rows: Array = battle.burst_queue.duplicate();battle.burst_queue.clear()
	for row in rows:
		var u = row.unit
		if not is_instance_valid(u):continue
		var point: Vector2 = row.point
		area_damage(u, point, float(row.radius), float(row.damage), 360, {"dmg": &"burst", "attack_token": "%s:burst%d" % [u.actor_id(), battle.physical_serial]})
		battle.emit_combat_event(&"slime_slam", point, {"radius": float(row.radius), "actor_id": u.battle_id})
		if float(row.spray) <= 0 or not u.alive:continue
		var turn: float = battle.rng.randf_range(0, TAU / SPRAY_COUNT)
		for i in SPRAY_COUNT:
			shoot(u, turn + TAU * i / SPRAY_COUNT, float(row.spray), {"dmg": &"spray", "kind": "slimeBlob", "speed": SPRAY_SPEED, "radius": 14, "offset": 20, "life": .9, "visual_scale": .7 * u.combat_scale()})
func debug_state(u) -> String:return "split:%d/%d" % [int(u.state_value("slimeSplits")), GIANT_SPLITS]
