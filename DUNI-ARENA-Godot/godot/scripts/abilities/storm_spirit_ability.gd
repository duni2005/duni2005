class_name StormSpiritAbility
extends CharacterAbility
## 폭풍의 정령 (고급, 꿈의 파편 · 원소공명).
## Basic 낙뢰: marks where the nearest enemy stands; BOLT_DELAY s later a bolt strikes that spot,
## hitting every enemy within BOLT_RADIUS (magic · lightning · area).
## Ultimate 폭풍우: STORM_TIME s of storm over the map (darker, raining); every RAIN_EVERY s a
## small bolt strikes RAIN_TARGETS different random enemies (&"rain": magic · lightning · targeting).
## State: bolts (array of {x, y, t}), stormTime, rainClock.
const BOLT_DELAY: float = 1.0
const BOLT_RADIUS: float = 70
const STORM_TIME: float = 10
const RAIN_EVERY: float = 1.0
const RAIN_TARGETS: int = 2

static func bolts(u) -> Array:return u.character_specific_state.get("bolts", [])
static func storming(u) -> bool:return u.state_value("stormTime") > 0
func release_basic(u) -> void:
	var foe = u.nearest_enemy()
	if foe == null:return
	var list: Array = bolts(u)
	list.append({"x": foe.position.x, "y": foe.position.y, "t": BOLT_DELAY})
	u.character_specific_state["bolts"] = list
	u.battle.emit_combat_event(&"storm_mark", foe.position, {"actor_id": u.battle_id, "radius": BOLT_RADIUS * u.combat_scale(), "time": BOLT_DELAY})
## Marks and the storm run every step (also while the spirit is stunned); a fallen spirit's marks
## and storm end.
func projectile_tick(u, dt: float) -> void:
	var list: Array = bolts(u)
	for i in range(list.size() - 1, -1, -1):
		var b: Dictionary = list[i];b.t = float(b.t) - dt
		if float(b.t) > 0:continue
		list.remove_at(i)
		if u.alive:strike(u, Vector2(float(b.x), float(b.y)))
	if not storming(u):return
	if not u.alive:u.set_state("stormTime", 0);return
	u.set_state("stormTime", maxf(0, u.state_value("stormTime") - dt))
	var clock: float = u.state_value("rainClock") - dt
	if clock <= 0:
		clock += RAIN_EVERY;rain(u)
	u.set_state("rainClock", clock)
func strike(u, point: Vector2) -> void:
	var radius: float = BOLT_RADIUS * u.combat_scale()
	u.battle.emit_combat_event(&"storm_bolt", point, {"actor_id": u.battle_id, "radius": radius})
	for e in u.enemies(false):
		if e.unavailable() or e.position.distance_to(point) > radius + 24 * e.combat_scale():continue
		u.battle.damage_resolver.resolve(u, e, UnitStatTable.raw(u, &"basic"), {"dmg": &"basic", "impulse": 0, "attack_origin": point, "visible_hazard": true})
	if not u.battle.field_objects.is_empty():FieldObjects.area(u.battle, point, radius)
func rain(u) -> void:
	var pool: Array = u.enemies(false).filter(func(e):return e.alive and not e.unavailable())
	for i in range(pool.size() - 1, 0, -1):
		var j: int = u.battle.rng.randi_range(0, i);var x = pool[i];pool[i] = pool[j];pool[j] = x
	for e in pool.slice(0, RAIN_TARGETS):
		u.battle.emit_combat_event(&"storm_rain_bolt", e.position, {"actor_id": e.battle_id})
		u.battle.damage_resolver.resolve(u, e, UnitStatTable.raw(u, &"rain"), {"dmg": &"rain", "critical": false, "impulse": 0, "attack_origin": e.position})
func can_ultimate(u, t) -> bool:return t != null and not storming(u)
func can_cast(u) -> bool:return not storming(u)
func release_ultimate(u, _a: Dictionary, _dt: float) -> bool:
	u.set_state("stormTime", STORM_TIME);u.set_state("rainClock", RAIN_EVERY * .5)
	u.battle.emit_combat_event(&"storm_call", u.position, {"actor_id": u.battle_id, "time": STORM_TIME})
	return true
func ultimate_danger(_u, _observer, _a: Dictionary) -> bool:return false
func debug_state(u) -> String:return "bolts:%d storm:%.1f" % [bolts(u).size(), u.state_value("stormTime")]
