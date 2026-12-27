class_name WatcherAbility
extends CharacterAbility
## 지켜보는자 (희귀, 감시자 · 비전; 후열 · 신중형).
## Basic 억압하는 시선: from the start it puts 응시 on the nearest enemy (one at a time; when that one
## falls, the next nearest). 응시: 받는 치유 -GAZE_HEAL_CUT, and the basic damage (magic · light · dot)
## every TICK s, faster with attack speed. It never attacks otherwise.
## Ultimate 경외감: the 응시 target is rooted for ROOT_TIME s and loses GAUGE_CUT 궁극기 게이지.
## State: gazeTarget (battle_id + 1), gazeClock; on the target, gazedBy (watcher battle_id + 1).
const TICK: float = 2.0
const GAZE_HEAL_CUT: float = .4
const ROOT_TIME: float = 3.0
const GAUGE_CUT: float = 30.0

## The enemy under this watcher's 응시 (null: none).
static func target_of(u):
	var id: int = int(u.state_value("gazeTarget")) - 1
	var t = u.battle.find_unit(id) if id >= 0 else null
	return t if t != null and t.alive else null
## True while a living 지켜보는자 holds 응시 on `v`.
static func gazed(v) -> bool:
	var id: int = int(v.state_value("gazedBy")) - 1
	if id < 0 or not is_instance_valid(v.battle):return false
	var w = v.battle.find_unit(id)
	return w != null and w.alive and int(w.state_value("gazeTarget")) - 1 == v.battle_id
func can_attack(_u, _t) -> bool:return false
func tick(u, dt: float) -> void:
	if not u.alive or not u.battle.started:return
	var t = target_of(u)
	if t == null:
		t = u.nearest_enemy(false)
		if t == null:return
		u.set_state("gazeTarget", t.battle_id + 1);t.set_state("gazedBy", u.battle_id + 1);u.set_state("gazeClock", 0)
		u.battle.emit_combat_event(&"gaze_mark", t.position, {"actor_id": t.battle_id, "from": CharacterPersistence.point(u.position)})
	var clock: float = u.state_value("gazeClock") + dt * EquipmentCombatEffects.attack_speed(u)
	if clock >= TICK:
		clock -= TICK
		u.battle.damage_resolver.resolve(u, t, UnitStatTable.raw(u, &"basic"), {"dmg": &"basic", "critical": false, "impulse": 0, "attack_origin": t.position, "attack_token": "gaze%d:%d" % [u.battle_id, int(u.battle.clock.elapsed * 10)]})
		u.battle.emit_combat_event(&"gaze_tick", t.position, {"actor_id": t.battle_id})
	u.set_state("gazeClock", clock)
func can_ultimate(u, _t) -> bool:return target_of(u) != null
func ultimate_target(u):return target_of(u)
func release_ultimate(u, _a: Dictionary, _dt: float) -> bool:
	var t = target_of(u)
	if t == null:return false
	t.set_state("rootedUntil", maxf(t.state_value("rootedUntil"), u.battle.clock.elapsed + ROOT_TIME))
	t.ultimate_gauge = maxf(0, t.ultimate_gauge - GAUGE_CUT)
	u.battle.emit_combat_event(&"gaze_awe", t.position, {"actor_id": t.battle_id, "from": CharacterPersistence.point(u.position)})
	return true
func ultimate_danger(_u, _observer, _a: Dictionary) -> bool:return false
func debug_state(u) -> String:return "gaze:%d" % (int(u.state_value("gazeTarget")) - 1)
