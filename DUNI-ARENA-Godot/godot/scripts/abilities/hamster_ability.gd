class_name HamsterAbility
extends CharacterAbility
## 햄스터 (일반, 야생 · 행운, 방황).
## Passive 해바라기 씨!: every SEED_EVERY s, SEEDS_BASE + 1 per 10% attack speed over 100%
## sunflower seeds fall at random spots (at most SEED_MAX on the field). The hamster runs to a
## random seed; touching it, it eats it: HP +HEAL (+HEAL_PER_LEVEL a level) for itself and the
## nearest ally, and spits a seed at once (its basic attack).
## Basic 해바라기 씨: never used by itself; a seed spat at the nearest enemy (physical · light · projectile).
## Ultimate 흡입!: sucks in every seed on the field at once (each one eaten as above).
## State: seeds (array of points), seedClock, seedGoal (index in seeds).
const SEED_EVERY: float = 3.0
const SEEDS_BASE: int = 1
const SEED_MAX: int = 12
const EAT_RADIUS: float = 26
const HEAL: float = 30
const HEAL_PER_LEVEL: float = 5
const MARGIN: float = 60

static func seeds(u) -> Array:return u.character_specific_state.get("seeds", [])
static func heal_amount(u) -> float:return HEAL + HEAL_PER_LEVEL * maxi(0, u.combat_stats.level if u.combat_stats != null else 0)
func can_attack(_u, _t) -> bool:return false
func tick(u, dt: float) -> void:
	if not u.alive:return
	var s: Dictionary = u.character_specific_state
	s["seedClock"] = float(s.get("seedClock", 0)) + dt
	if float(s.seedClock) >= SEED_EVERY:
		s.seedClock = float(s.seedClock) - SEED_EVERY
		var speed: float = u.combat_stats.attack_speed if u.combat_stats != null else 1.0
		var n: int = SEEDS_BASE + maxi(0, int(floor((speed - 1.0) * 10 + .0001)))
		var list: Array = seeds(u);var fresh: Array = []
		for i in range(n):
			if list.size() >= SEED_MAX:break
			var p := Vector2(u.battle.rng.randf_range(MARGIN, ArenaMap.side - MARGIN), u.battle.rng.randf_range(MARGIN, ArenaMap.side - MARGIN))
			list.append(CharacterPersistence.point(p));fresh.append(CharacterPersistence.point(p))
		s["seeds"] = list
		if not fresh.is_empty():u.battle.emit_combat_event(&"hamster_seeds", u.position, {"actor_id": u.battle_id, "points": fresh})
	# Eats any seed it touches.
	var list: Array = seeds(u)
	for i in range(list.size() - 1, -1, -1):
		if CharacterPersistence.vector(list[i]).distance_to(u.position) <= EAT_RADIUS * u.combat_scale():_eat(u, i)
## 방황: it never walks at the enemy. It wanders the field and runs to a seed when there is one;
## after eating it stands still for SPIT_PAUSE s, facing the enemy it spits at.
const SPIT_PAUSE: float = .6
func modify_movement(u, _t, dt: float) -> bool:
	var s: Dictionary = u.character_specific_state
	if float(s.get("spitPause", 0)) > 0:
		s.spitPause = float(s.spitPause) - dt;u.velocity = Vector2.ZERO
		var foe = u.nearest_enemy()
		if foe != null:u.facing = (foe.position - u.position).angle()
		return true
	var list: Array = seeds(u);var to: Vector2
	if not list.is_empty():
		var goal: int = int(s.get("seedGoal", -1))
		if goal < 0 or goal >= list.size():goal = u.battle.rng.randi_range(0, list.size() - 1);s["seedGoal"] = goal
		to = CharacterPersistence.vector(list[goal], u.position)
	else:
		s["wanderClock"] = float(s.get("wanderClock", 0)) - dt
		var wander: Vector2 = CharacterPersistence.vector(s.get("wanderTo", {}), u.position)
		if float(s.wanderClock) <= 0 or wander.distance_to(u.position) < 40:
			s.wanderClock = u.battle.rng.randf_range(1.2, 2.4)
			wander = Vector2(u.battle.rng.randf_range(MARGIN, ArenaMap.side - MARGIN), u.battle.rng.randf_range(MARGIN, ArenaMap.side - MARGIN));s["wanderTo"] = CharacterPersistence.point(wander)
		to = wander
	u.brain.steer(u, (to - u.position).normalized(), dt);return true
func _eat(u, i: int) -> void:
	var list: Array = seeds(u);var at: Vector2 = CharacterPersistence.vector(list[i], u.position)
	list.remove_at(i);u.character_specific_state.erase("seedGoal")
	var amount: float = heal_amount(u);restore_hp(u, amount, u)
	var ally = nearest(u, u.friends().filter(func(v):return v.alive))
	if ally != null:restore_hp(ally, amount, u)
	u.battle.emit_combat_event(&"hamster_eat", at, {"actor_id": u.battle_id, "ally": ally.battle_id if ally != null else -1})
	u.character_specific_state["spitPause"] = SPIT_PAUSE
	_spit(u)
func _spit(u) -> void:
	var t = u.nearest_enemy()
	if t == null:return
	u.facing = (t.position - u.position).angle()
	shoot(u, (t.position - u.position).angle(), UnitStatTable.raw(u, &"basic"), {"kind": "sunSeed", "dmg": &"basic", "speed": u.data.attack_profile.projectile_speed, "radius": 12, "life": u.data.attack_profile.projectile_lifetime})
func can_ultimate(u, _t) -> bool:return not seeds(u).is_empty()
func release_ultimate(u, _a: Dictionary, _dt: float) -> bool:
	var points: Array = seeds(u).duplicate()
	u.battle.emit_combat_event(&"hamster_inhale", u.position, {"actor_id": u.battle_id, "points": points})
	for i in range(points.size() - 1, -1, -1):_eat(u, i)
	return true
func ultimate_danger(_u, _observer, _a: Dictionary) -> bool:return false
func debug_state(u) -> String:return "seeds:%d" % seeds(u).size()
