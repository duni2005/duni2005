class_name GoblinAbility
extends CharacterAbility
## 고블린 (영웅, 몬스터 · 신속 · 붉은 힘).
## Passive 강탈: RAID_DELAY s into a battle (not a retried room) it leaps onto the strongest enemy,
## takes one random item it wears (worn by the goblin over its slots) and leaps back. The item
## goes back when the goblin falls; after the battle every unit's stats are rebuilt anyway.
## Basic 단검: a dagger slash (physical · melee · bleed); every GOLD_EVERY-th attack earns BASIC_GOLD.
## Ultimate 슬쩍하기: dashes through the nearest enemy; every enemy it passes takes damage
## (physical · area · bleed), 치유불가 for NO_HEAL s and ULT_BLEED 출혈, and earns ULT_GOLD.
## Gold is paid after the battle like 현상금 (state bountyGold).
## State: raidWait (s until the raid), raid {phase, from, target}, stolen {victim, kind}, dash {...}, stabs.
const RAID_DELAY: float = 1.2
const LEAP_SPEED: float = 900
const GOLD_EVERY: int = 5
const BASIC_GOLD: int = 10
const ULT_GOLD: int = 30
const NO_HEAL: float = 4.0
const ULT_BLEED: int = 3
const DASH_SPEED: float = 1300
const DASH_PAST: float = 110
const DASH_MAX: float = 380
const DASH_WIDTH: float = 34

static func earn(u, gold: int) -> void:
	u.set_state("bountyGold", u.state_value("bountyGold") + gold)
	u.battle.emit_combat_event(&"goblin_gold", u.position, {"actor_id": u.battle_id, "gold": gold})
func busy(u) -> bool:return u.character_specific_state.has("gobRaid") or u.character_specific_state.has("gobDash")
func locked(u) -> bool:return super(u) or busy(u)
func modify_movement(u,_t,_dt: float) -> bool:return busy(u)

func release_basic(u) -> void:
	super(u)
	var n: int = int(u.character_specific_state.get("gobStabs", 0)) + 1;u.character_specific_state["gobStabs"] = n
	if n % GOLD_EVERY == 0:earn(u, BASIC_GOLD)

## Strongest enemy: max HP times its main damage stat.
static func strongest(u):
	var best = null;var best_score: float = -1
	for e in u.enemies(false):
		if not e.alive or e.unavailable():continue
		var score: float = e.max_hp * maxf(1, UnitStatTable.damage_stat(e, UnitStatTable.main_kind(e.data.type_id)))
		if score > best_score:best_score = score;best = e
	return best
static func worn(v) -> Array:return v.combat_stats.items.filter(func(i):return i is ItemData) if v != null and v.combat_stats != null else []
func tick(u, dt: float) -> void:
	var s: Dictionary = u.character_specific_state
	if s.has("gobRaidWait") and u.alive:
		s.gobRaidWait = float(s.gobRaidWait) - dt
		if float(s.gobRaidWait) <= 0 and u.stun_remaining <= 0:
			s.erase("gobRaidWait");var t = strongest(u)
			if t != null:s["gobRaid"] = {"phase": 0, "from": CharacterPersistence.point(u.position), "target": t.actor_id()};u.battle.emit_combat_event(&"goblin_leap", u.position, {"actor_id": u.battle_id})
	if s.has("gobRaid"):_raid(u, s.gobRaid, dt)
	if s.has("gobDash"):_dash(u, s.gobDash, dt)

func _raid(u, r: Dictionary, dt: float) -> void:
	if not u.alive:u.character_specific_state.erase("gobRaid");return
	u.velocity = Vector2.ZERO
	if int(r.phase) == 0:
		var t = u.battle.find_actor(String(r.target))
		if t == null or not t.alive:r.phase = 1;return
		if dash_to(u, t.position, LEAP_SPEED, dt, 30 * t.combat_scale()):
			_steal(u, t);r.phase = 1
	elif dash_to(u, CharacterPersistence.vector(r.from, u.position), LEAP_SPEED, dt):
		u.character_specific_state.erase("gobRaid")
func _steal(u, v) -> void:
	var items: Array = worn(v) if u.combat_stats != null else []
	var item: ItemData = items[u.battle.rng.randi_range(0, items.size() - 1)] if not items.is_empty() else null
	u.battle.emit_combat_event(&"goblin_steal", v.position, {"actor_id": u.battle_id, "victim": v.battle_id, "took": item != null, "kind": String(item.kind) if item != null else "", "name": item.display_name if item != null else ""})
	if item == null:return
	v.combat_stats.remove_item_live(item);v.current_hp = minf(v.current_hp, v.max_hp)
	u.combat_stats.add_item_live(item)
	u.character_specific_state["gobStolen"] = {"victim": v.actor_id(), "item": item}
## The item goes back to its owner when the goblin falls.
func on_death(u) -> void:
	var st: Dictionary = u.character_specific_state.get("gobStolen", {})
	if st.is_empty():return
	u.character_specific_state.erase("gobStolen")
	var v = u.battle.find_actor(String(st.victim))
	if v != null and v.combat_stats != null:v.combat_stats.add_item_live(st.item);u.battle.emit_combat_event(&"goblin_return", v.position, {"actor_id": v.battle_id})

func can_ultimate(u, t) -> bool:return t != null and not busy(u)
func release_ultimate(u, _a: Dictionary, _dt: float) -> bool:
	var t = u.nearest_enemy()
	if t == null:return true
	var dir: Vector2 = (t.position - u.position).normalized()
	var length: float = minf(DASH_MAX, u.position.distance_to(t.position) + DASH_PAST)
	var to: Vector2 = MovementController.clamp_position(u.position + dir * length)
	u.character_specific_state["gobDash"] = {"to": CharacterPersistence.point(to), "hit": []}
	u.battle.emit_combat_event(&"goblin_dash", u.position, {"actor_id": u.battle_id, "to": CharacterPersistence.point(to)})
	return true
func _dash(u, d: Dictionary, dt: float) -> void:
	if not u.alive or u.stun_remaining > 0:u.character_specific_state.erase("gobDash");return
	var before: Vector2 = u.position
	var done: bool = dash_to(u, CharacterPersistence.vector(d.to, u.position), DASH_SPEED, dt)
	for e in u.enemies(false):
		if not e.alive or e.unavailable() or e.battle_id in d.hit:continue
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(e.position, before, u.position)
		if near.distance_to(e.position) > DASH_WIDTH + 22 * e.combat_scale():continue
		d.hit.append(e.battle_id)
		var out: DamageOutcome = u.battle.damage_resolver.resolve(u, e, UnitStatTable.raw(u, &"ult"), {"dmg": &"ult", "critical": false, "impulse": 0})
		if e.alive and not out.avoided:
			e.set_state("noHealUntil", maxf(e.state_value("noHealUntil"), u.battle.clock.elapsed + NO_HEAL));ElementEffects.add_bleed(e, ULT_BLEED)
		earn(u, ULT_GOLD)
		u.battle.emit_combat_event(&"goblin_snatch", e.position, {"actor_id": u.battle_id, "angle": (u.position - before).angle()})
	if done:u.character_specific_state.erase("gobDash")
func ultimate_danger(_u, _observer, _a: Dictionary) -> bool:return false
func debug_state(u) -> String:return "gobRaid" if u.character_specific_state.has("gobRaid") else "gobDash" if u.character_specific_state.has("gobDash") else ""
