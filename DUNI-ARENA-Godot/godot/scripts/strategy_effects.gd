class_name StrategyEffects
extends RefCounted
const FIELDS = {"shieldHp": "shield_hp", "shieldTime": "shield_remaining", "ironDefenseTime": "iron_defense_remaining", "parryCooldown": "parry_cooldown", "parryTime": "parry_remaining", "defenseCooldown": "defense_cooldown", "stun": "stun_remaining", "invincible": "invincible_remaining"}
const BOOL_FIELDS = {"parryCounterUsed": "parry_counter_used", "parryPulseUsed": "parry_pulse_used"}
static func heal(unit: BattleUnit, base: float) -> float:
	# Strategy recovery during hold uses the recipient's healing received, no caster.
	var gain: float = minf(maxf(0, base)*(unit.healing_received*ElementEffects.healing(unit)*ElementEffects.healing_received(unit) if unit.battle.full_characters_enabled else 1), unit.max_hp - unit.current_hp)
	if not unit.alive or gain <= 0 or ElementEffects.heal_blocked(unit): return 0
	unit.current_hp += gain
	unit.battle.stats.heal(null, unit, gain)
	unit.queue_redraw()
	return gain
## 완전 치유: removes the debuffs (damage over time, slows, 기절, 속박, marks, 치유불가).
const DEBUFFS = ["burnStacks", "poisonStacks", "frostStacks", "frozenTime", "frostbiteTime", "shockStacks", "headwindTime", "slowTime", "erosionTime", "curseTime", "targetedTime", "giftWeakTime", "focusFireTime", "bleedTime", "bleedStacks", "weakTime", "whisperStacks", "blindTime", "charmTime", "noHealUntil", "rootedUntil"]
## Companions copied with a debuff (전염): its damage source and tick clock.
const DEBUFF_SOURCES = ["burnTick", "burnSource", "poisonSource", "erosionSource", "frostbiteSource"]
static func debuffed(unit) -> bool:
	return unit.stun_remaining > 0 or DEBUFFS.any(func(key): return unit.state_value(key) > (unit.battle.clock.elapsed if key.ends_with("Until") else 0.0))
## 전염: `to` gets every debuff of `from` (the stronger one where it has its own).
static func spread(from, to) -> void:
	for key in DEBUFFS:
		if from.state_value(key) > to.state_value(key):to.set_state(key, from.state_value(key))
	for key in DEBUFF_SOURCES:
		if from.character_specific_state.has(key) and not to.character_specific_state.has(key):to.set_state(key, from.character_specific_state[key])
	to.stun_remaining = maxf(to.stun_remaining, from.stun_remaining)
static func cleanse(unit: BattleUnit) -> void:
	for key in DEBUFFS:
		if unit.character_specific_state.has(key):unit.set_state(key, 0.0)
	unit.stun_remaining = 0;unit.cosmic_marked = false
static func advance(unit: BattleUnit, delta: float) -> void:
	for field in ["shield_remaining", "iron_defense_remaining", "parry_cooldown", "parry_remaining", "defense_cooldown", "invincible_remaining", "evade_remaining"]:
		unit.set(field, maxf(0, float(unit.get(field)) - delta))
	if unit.shield_remaining <= 0: unit.shield_hp = 0
	# 미끼 인형 (strategy card): straw-tinted, gone when its time is up.
	if unit.character_specific_state.has("decoyTime"):
		if not unit.has_meta("decoy_shown"):unit.set_meta("decoy_shown", true);unit.modulate = Color(1, .86, .55, .8)
		unit.set_state("decoyTime", unit.state_value("decoyTime") - delta)
		if unit.state_value("decoyTime") <= 0 and unit.alive:unit.invincible_remaining = 0;unit.receive_damage(unit.current_hp + unit.shield_hp + 1, null)
	# 은신 (enemy special strategy): seen again when its time runs out.
	if unit.state_value("strategyShadow") > 0 and unit.state_value("shadowTime") <= 0:
		unit.set_state("strategyShadow", 0.0);unit.hidden_from_enemies = false
static func absorb(unit: BattleUnit, amount: float) -> float:
	var absorbed: float = minf(amount, unit.shield_hp) if unit.shield_remaining > 0 else 0.0
	unit.shield_hp -= absorbed
	if unit.shield_hp <= 0: unit.shield_remaining = 0
	return absorbed
static func inject(unit: BattleUnit, state: Dictionary) -> void:
	for key in FIELDS:
		var value = state.get(key, 0)
		if (value is int or value is float) and is_finite(float(value)):
			unit.set(FIELDS[key], maxf(0, float(value)))
	for pair in [["retreatRemaining", "command_retreat_until"], ["specialRemaining", "strategy_special_until"]]:
		var value = state.get(pair[0], 0)
		if (value is int or value is float) and is_finite(float(value)):
			unit.set(pair[1], maxf(0, float(value)))
	for key in BOOL_FIELDS:
		if state.get(key) is bool: unit.set(BOOL_FIELDS[key], state[key])
	if (state.get("face") is int or state.get("face") is float) and is_finite(float(state.face)): unit.facing = float(state.face)
	unit.retreat_point = unit.position
static func snapshot(unit: BattleUnit) -> Dictionary:
	var state: Dictionary = unit.character_specific_state.duplicate(true)
	for key in FIELDS:
		var value: float = unit.get(FIELDS[key])
		if value > 0 or state.has(key): state[key] = value
	for pair in [["retreatRemaining", "command_retreat_until"], ["specialRemaining", "strategy_special_until"]]:
		var value: float = maxf(0, float(unit.get(pair[1])) - unit.battle.clock.elapsed)
		if value > 0 or state.has(pair[0]): state[pair[0]] = value
	for key in BOOL_FIELDS:
		if unit.get(BOOL_FIELDS[key]) or state.has(key): state[key] = unit.get(BOOL_FIELDS[key])
	if unit.battle.common_combat_enabled or state.has("face"): state["face"] = unit.facing
	return CharacterPersistence.snapshot(unit,state)
