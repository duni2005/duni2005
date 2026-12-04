extends CharacterAbility
## 홀리우드 (희귀, 크리스마스). 약점: 빛 (Weakness).
## Basic 썩은 덩쿨: vines burst up under every enemy within RADIUS of it (physical · bleed ·
## targeting) and each one gets EXTRA_BLEED more bleed stacks.
## Passive 기생: at the start of a battle, with an ally of its own on the field, it latches onto the
## strongest enemy: it cannot be targeted (unavailable), rides on its host and attacks PARASITE_SLOW
## times slower; the host receives 85% less healing and deals 10% less damage (ElementEffects). A
## host that falls passes it on to the next strongest. With no ally left it lets go and is stunned
## for RELEASE_STUN.
## Ultimate 뒤얽힌 선물: vines stab the nearest enemy (physical · targeting · bleed): ULT_BLEED more
## bleed stacks and 치유불가 for ULT_NO_HEAL seconds.
## State: parasiteOn (1 while attached), parasiteHost (battle id), vineClock; on the host: parasitized.
const RADIUS: float = 150
const EXTRA_BLEED: int = 1
const PARASITE_SLOW: float = 3.0
const RELEASE_STUN: float = 4.0
const ULT_BLEED: int = 3
const ULT_NO_HEAL: float = 4.0
const ULT_VINES: int = 5

func release_basic(u) -> void:_vines(u)
func _vines(u) -> void:
	var r: float = RADIUS * u.combat_scale();var hit: Array = []
	for e in u.enemies():
		if not e.alive or e.unavailable() or e.position.distance_to(u.position) > r + 20 * e.combat_scale():continue
		var out: DamageOutcome = u.battle.damage_resolver.resolve(u, e, UnitStatTable.raw(u, &"basic"), {"dmg":&"basic", "impulse":0, "attack_origin":e.position})
		if e.alive and not out.avoided:ElementEffects.add_bleed(e, EXTRA_BLEED)
		hit.append(CharacterPersistence.point(e.position))
	u.battle.emit_combat_event(&"hollywood_vines", u.position, {"actor_id":u.battle_id, "radius":r, "to":hit})

## Strongest enemy: max HP times its main damage stat.
static func _strongest(u):
	var best = null;var best_score: float = -1
	for e in u.enemies(false):
		if not e.alive or e.unavailable():continue
		var score: float = e.max_hp * maxf(1, UnitStatTable.damage_stat(e, UnitStatTable.main_kind(e.data.type_id)))
		if score > best_score:best_score = score;best = e
	return best
## Another living ally that is not itself riding an enemy.
static func _has_ally(u) -> bool:
	return u.battle.units.any(func(v):return v != u and v.alive and v.team == u.team and v.state_value("parasiteOn") <= 0)
static func _host(u):
	var id: int = int(u.character_specific_state.get("parasiteHost", -1))
	for v in u.battle.units:
		if v.battle_id == id:return v
	return null
func _attach(u, host) -> void:
	u.set_state("parasiteOn", 1.0);u.character_specific_state["parasiteHost"] = host.battle_id
	host.set_state("parasitized", host.state_value("parasitized") + 1)
	u.set_state("vineClock", u.data.attack_interval * PARASITE_SLOW)
	u.battle.emit_combat_event(&"hollywood_attach", host.position, {"actor_id":host.battle_id, "by":u.battle_id})
func _detach(u) -> void:
	var host = _host(u)
	if host != null:host.set_state("parasitized", maxf(0, host.state_value("parasitized") - 1))
	u.character_specific_state.erase("parasiteHost");u.set_state("parasiteOn", 0.0)
func _release(u) -> void:
	_detach(u);StatusController.stun(u, RELEASE_STUN)
	u.battle.emit_combat_event(&"hollywood_release", u.position, {"actor_id":u.battle_id})

func passive_tick(u, dt: float) -> void:
	if not u.character_specific_state.has("parasiteTried"):
		u.set_state("parasiteTried", 1.0)
		var first = _strongest(u)
		if first != null and _has_ally(u):_attach(u, first)
		return
	if u.state_value("parasiteOn") <= 0:return
	if not _has_ally(u):_release(u);return
	var host = _host(u)
	if host == null or not host.alive:
		_detach(u);host = _strongest(u)
		if host == null:return
		_attach(u, host)
	u.position = host.position + Vector2(0, -6) * host.combat_scale();u.velocity = Vector2.ZERO;u.knockback_velocity = Vector2.ZERO
	if u.stun_remaining > 0:return
	# The usual attack and ultimate loops skip an unavailable unit: it attacks and casts from here.
	var clock: float = u.state_value("vineClock") - dt * EquipmentCombatEffects.attack_speed(u)
	if clock <= 0:clock = u.data.attack_interval * PARASITE_SLOW;_vines(u)
	u.set_state("vineClock", clock)
	u.ultimate.gain(u, 1.5 * dt * u.ultimate.efficiency(u))
	if u.ultimate_gauge >= 100 and u.ultimate.cast.is_empty():
		var t = ultimate_target(u)
		if t != null:
			u.ultimate_gauge = 0;u.set_state("ultUses", u.state_value("ultUses") + 1)
			u.battle.emit_combat_event(&"ultimate", u.position, {"actor":u.actor_id(), "type":u.data.type_id})
			_gift(u, t)
func on_death(u) -> void:
	if u.state_value("parasiteOn") > 0:_detach(u)

func ultimate_target(u):
	return nearest(u, u.enemies().filter(func(e):return e.alive and not e.unavailable()))
func can_ultimate(_u, t) -> bool:return t != null
func release_ultimate(u, _a: Dictionary, _dt: float) -> bool:
	var t = ultimate_target(u)
	if t != null:_gift(u, t)
	return true
## 뒤얽힌 선물: a ring of vines stabs one enemy.
func _gift(u, t) -> void:
	var out: DamageOutcome = u.battle.damage_resolver.resolve(u, t, UnitStatTable.raw(u, &"ult"), {"dmg":&"ult", "impulse":0, "attack_origin":t.position})
	if t.alive and not out.avoided:
		ElementEffects.add_bleed(t, ULT_BLEED)
		t.set_state("noHealUntil", maxf(t.state_value("noHealUntil"), u.battle.clock.elapsed + ULT_NO_HEAL))
	u.battle.emit_combat_event(&"hollywood_gift", t.position, {"actor_id":t.battle_id, "vines":ULT_VINES})
func debug_state(u) -> String:return "parasite:%s host:%s" % [str(u.state_value("parasiteOn")), str(u.character_specific_state.get("parasiteHost", -1))]
