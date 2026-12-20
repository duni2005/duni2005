class_name ParryController
extends RefCounted
var rolls: Dictionary = {}
var counter_targets: Dictionary = {}
## The cooldown the last parry started (for the ring next to the HP bar).
var cooldown_total: float = ParryReadiness.NORMAL_COOLDOWN
## Around the parrying unit: enemies are knocked back; the attacker is answered only inside it.
const RANGE: float = 220.0
## 완벽 패링: rolled after a success. A wider push, a bigger flash and a harder counter.
const PERFECT_CHANCE: float = .3
const PERFECT_RANGE: float = 1.5
const PERFECT_DAMAGE: float = 2.0
const PERFECT_FORCE: float = 1.5
## A failed parry starts the cooldown half run.
const FAIL_COOLDOWN: float = .5
static func perfect(unit) -> bool:
	return unit.stun_remaining <= 0 and unit.parry_remaining > .8 + 1e-8
static func factor(unit) -> float:
	return 1 if unit.stun_remaining > 0 else 0 if perfect(unit) else .4 if unit.parry_remaining > 0 else 1
static func available(unit) -> bool:
	if unit.battle.full_characters_enabled and (unit.unavailable() or not unit.frog_action.is_empty() or not unit.hero_rescue.is_empty() or not unit.machine_dash.is_empty() or not unit.ultimate.cast.is_empty() or not unit.duel.is_empty()):return false
	return unit.alive and not unit.battle.finished and unit.stun_remaining <= 0 and unit.parry_cooldown <= 0 and unit.parry_remaining <= 0 and unit.evade_remaining <= 0 and unit.dodge_state.is_empty() and unit.strategy_dash.is_empty() and unit.combat_state in [CombatController.State.IDLE, CombatController.State.WINDUP]
## Ready to parry: off cooldown and free to act (stunned or mid-ultimate units cannot).
static func can_parry(unit) -> bool:
	if unit.battle.full_characters_enabled and (unit.unavailable() or not unit.frog_action.is_empty() or not unit.hero_rescue.is_empty() or not unit.machine_dash.is_empty() or not unit.ultimate.cast.is_empty() or not unit.duel.is_empty()):return false
	return unit.alive and not unit.battle.finished and unit.stun_remaining <= 0 and unit.parry_cooldown <= 0 and unit.dodge_state.is_empty() and unit.strategy_dash.is_empty()
## 30% when defense equals the attack's power.
const BASE_SUCCESS: float = .3
static func success_chance(unit, power: float) -> float:
	var full: bool = unit.battle != null and unit.battle.full_characters_enabled
	return minf(1, clampf(BASE_SUCCESS * pow(CombatRules.defense(unit) / maxf(1, power), 1.2), .05, 1) * StanceRules.pick(unit, 1.0, StanceRules.CAUTIOUS_PARRY_SUCCESS, 1.0) + (BuildItems.parry_bonus(unit) + Growth.parry_bonus(unit) if full else 0.0))
func start(unit, source = null) -> bool:
	if not available(unit) or unit.battle.clock.is_turning_paused(): return false
	unit.combat.cancel(unit)
	unit.parry_remaining = 1.2
	unit.parry_cooldown = ParryReadiness.cooldown_duration(unit) * (Growth.parry_cooldown(unit) if unit.battle.full_characters_enabled else 1.0)
	if unit.data.type_id == 0: unit.defense_cooldown = unit.parry_cooldown
	unit.parry_counter_used = false
	unit.parry_pulse_used = false
	rolls.clear()
	counter_targets.clear()
	unit.strategy_heading = Vector2.ZERO
	if unit.battle.full_characters_enabled:
		unit.brain.heading=Vector2.ZERO;unit.brain.commit_until=0;unit.brain.punish_until=0;unit.brain.attack_decision.clear();unit.brain.disengage_until=unit.battle.clock.elapsed+.55
	if is_instance_valid(source) and (not unit.battle.full_characters_enabled or unit.data.type_id!=18): unit.facing = (source.position - unit.position).angle()
	unit.battle.emit_combat_event(&"parry_start", unit.position, {"actor_id": unit.battle_id})
	ElementEffects.on_action(unit)
	return true
## A ready unit parries any hit but damage over time on its own: the cooldown starts and the
## success roll decides. Every contact of the same attack gets the same answer.
func try_block(unit, source, power: float, token: Variant) -> bool:
	var key: String = str(token) if token != null else "%d:%d:%s" % [source.battle_id, source.combat.attack_serial, power]
	if rolls.has(key): return rolls[key]
	if not can_parry(unit) or unit.battle.clock.is_turning_paused(): return false
	rolls.clear()
	cooldown_total = ParryReadiness.cooldown_duration(unit) * (Growth.parry_cooldown(unit) if unit.battle.full_characters_enabled else 1.0)
	var ok: bool = unit.battle.rng.randf() < success_chance(unit, power) * unit.mind.parry_factor(unit)
	unit.parry_cooldown = cooldown_total * (1.0 if ok else FAIL_COOLDOWN)
	rolls[key] = ok
	if not ok:
		unit.battle.emit_combat_event(&"parry_fail", unit.position, {"actor_id": unit.battle_id})
		return false
	counter_targets.clear()
	unit.parry_counter_used = false
	unit.parry_pulse_used = false
	if is_instance_valid(source) and (not unit.battle.full_characters_enabled or unit.data.type_id!=18): unit.facing = (source.position - unit.position).angle()
	var flawless: bool = unit.battle.rng.randf() < PERFECT_CHANCE
	reprisal(unit, source, power, PERFECT_DAMAGE if flawless else 1.0, flawless)
	if unit.data.type_id == 0 and not unit.parry_counter_used and in_range(unit, source, flawless):
		unit.parry_counter_used = true
		unit.combat.start_counter(unit, source)
	unit.battle.emit_combat_event(&"parry_success", unit.position, {"actor_id": unit.battle_id, "source_id": source.battle_id, "perfect": flawless})
	ElementEffects.on_action(unit)
	return true
static func in_range(unit, source, flawless: bool = false) -> bool:
	return is_instance_valid(source) and source.alive and unit.position.distance_to(source.position) <= RANGE * (PERFECT_RANGE if flawless else 1.0)
func reprisal(unit, source, power: float, strength: float = 1, flawless: bool = false) -> void:
	if counter_targets.has(source.battle_id): return
	counter_targets[source.battle_id] = true
	unit.parry_pulse_used = true
	# Enemies nearby are only pushed away; the attacker is answered only when it is close.
	unit.battle.spawn_combat_wave(&"parry", unit.position, [unit.battle_id], RANGE * (PERFECT_RANGE if flawless else 1.0), 0, 470 * (PERFECT_FORCE if flawless else 1.0), [unit.battle_id, source.battle_id])
	if in_range(unit, source, flawless) and source.team != unit.team:
		var amount: float = CombatRules.js_round(clampf(CombatRules.attack(unit) * .65 + power * .1, 10, 30) * strength * (Growth.counter_factor(unit) if unit.battle.full_characters_enabled else 1.0))
		unit.battle.damage_resolver.resolve(unit, source, amount, {"parry_recoil": true, "critical": false, "impulse": 0})
		if source.alive:
			StatusController.stun(source, 1.3)
			KnockbackController.apply(source, (source.position - unit.position).normalized() * 640 * (PERFECT_FORCE if flawless else 1.0), unit)
