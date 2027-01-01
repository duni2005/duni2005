class_name EnemyPlanExecutor
extends RefCounted
## Effects use persistent actor IDs; nodes are looked up only while executing.
const SMASH_ARC: float = deg_to_rad(55) # half-angle of the smash fan
const SHOUT_ARC: float = deg_to_rad(50) # half-angle of the shout fan
const CLEAVE_SPEED: float = 1100
static func find_enemy(battle: BattleManager, id: String) -> BattleUnit:
	for unit in battle.units:
		if unit.source_enemy_id == id and unit.alive and unit.team == 1:
			return unit
	# Custom battle bosses: the plan names the unit by its actor id, on any team.
	for unit in battle.units:
		if unit.source_enemy_id.is_empty() and unit.alive and not id.is_empty() and unit.actor_id() == id:
			return unit
	return null

static func find_member(battle: BattleManager, id: String) -> BattleUnit:
	for unit in battle.units:
		if unit.source_member_id == id and unit.alive and unit.team == unit.original_team:
			return unit
	return null

static func execute(plan: EnemyTurningPlan, battle: BattleManager) -> Dictionary:
	if plan.executed or battle.finished:
		return {}
	plan.executed = true
	var enemy: BattleUnit = find_enemy(battle, plan.source_enemy_id)
	if enemy == null:
		return {}
	return run(plan, enemy, battle)
## Runs a strategy for `enemy` (any side: 역이용 gives one to an ally).
static func run(plan: EnemyTurningPlan, enemy: BattleUnit, battle: BattleManager) -> Dictionary:
	var m: Dictionary = plan.metadata
	match plan.plan_type:
		EnemyTurningPlan.HEAL:
			StrategyEffects.heal(enemy, enemy.max_hp * float(m.amount))
		EnemyTurningPlan.CHARGE:
			if not battle.common_combat_enabled or not StatusController.skill_charge_blocked(enemy):
				if battle.full_characters_enabled:enemy.ultimate.gain(enemy, float(m.gauge))
				else:enemy.ultimate_gauge = clampf(enemy.ultimate_gauge + float(m.gauge), 0, 100)
		EnemyTurningPlan.MOVE, EnemyTurningPlan.EVADE:
			StrategyCommandExecutor.cancel_intent(enemy)
			var to: Vector2 = CharacterPersistence.vector(m.to, enemy.position)
			enemy.strategy_dash = {"direction": (to - enemy.position).normalized(), "remaining": to.distance_to(enemy.position), "speed": 720.0}
		EnemyTurningPlan.MEND:
			var target: BattleUnit = battle.find_actor(String(m.get("target", "")))
			if target != null and target.alive and target.team == enemy.team:StrategyEffects.heal(target, target.max_hp * float(m.amount))
		EnemyTurningPlan.UNITE:
			for ally in battle.units.filter(func(u): return u.alive and u.team == enemy.team):
				ally.shield_hp = maxf(ally.shield_hp if ally.shield_remaining > 0 else 0.0, CharacterAbility.shield_gain(ally, ally.max_hp * float(m.shield)))
				ally.shield_remaining = maxf(ally.shield_remaining, float(m.time))
		EnemyTurningPlan.BLESSING:
			enemy.set_state("royalBlessing", maxf(enemy.state_value("royalBlessing"), float(m.time)))
			battle.emit_combat_event(&"royal_blessing", enemy.position, {"actor_id": enemy.battle_id})
		EnemyTurningPlan.STEALTH:
			enemy.set_state("shadowTime", maxf(enemy.state_value("shadowTime"), float(m.time)));enemy.set_state("strategyShadow", 1.0);enemy.hidden_from_enemies = true
		EnemyTurningPlan.SMASH, EnemyTurningPlan.CLEAVE, EnemyTurningPlan.BUMP, EnemyTurningPlan.SMOKE, EnemyTurningPlan.DAGGERS, EnemyTurningPlan.SLASH, EnemyTurningPlan.SWEEP, EnemyTurningPlan.SHOUT, EnemyTurningPlan.LAVA, EnemyTurningPlan.MISSILE, EnemyTurningPlan.SLUG, EnemyTurningPlan.LEAP:
			StrategyCommandExecutor.cancel_intent(enemy)
			m["kind"] = plan.plan_type
			m["age"] = 0.0
			enemy.strategy_cast = m
		EnemyTurningPlan.OVERCHARGE:
			StrategyCommandExecutor.cancel_intent(enemy)
			if m.get("mode") == "temporary_boost":
				enemy.strategy_special_until = battle.clock.elapsed + float(m.duration)
				enemy.combat.cooldown = 0.0
				# The shotgun Ability reads these exact ammo/reload runtime fields.
				enemy.character_specific_state["ammo"] = m.ammo
				enemy.character_specific_state["reloadRemaining"] = m.reloadRemaining
			else:
				if not battle.common_combat_enabled or not StatusController.skill_charge_blocked(enemy):
					if battle.full_characters_enabled:enemy.ultimate.gain(enemy,100)
					else:enemy.ultimate_gauge = clampf(enemy.ultimate_gauge + 100.0, 0, 100)
				# UltimateController owns think; this is a one-shot strategy readiness request.
				enemy.ultimate.think=0
				enemy.character_specific_state["ultReadyAge"] = 5.0
				enemy.character_specific_state["strategyUltimateReady"] = true
				if enemy.source_enemy_id.is_empty():return {}
				return {"source_enemy_id": enemy.source_enemy_id, "unit_type_id": enemy.data.type_id, "request": m}
	return {}

## Seconds a cast holds its warning before it lands.
static func windup(cast: Dictionary) -> float:return float(cast.get("windup", EnemyTurningPlan.WINDUP))

## Runs a smash, cleave, slash or sweep after the turning point: the unit holds still through the
## warning, then strikes. Returns true while the strategy owns the unit this frame.
static func advance(unit: BattleUnit, delta: float) -> bool:
	var cast: Dictionary = unit.strategy_cast
	if cast.is_empty():
		return false
	var battle: BattleManager = unit.battle
	cast.age = float(cast.age) + delta
	unit.velocity = Vector2.ZERO
	if cast.kind in [EnemyTurningPlan.SLASH, EnemyTurningPlan.SWEEP]:
		var center: Vector2 = CharacterPersistence.vector(cast.center, unit.position)
		if center.distance_to(unit.position) > 1:unit.facing = (center - unit.position).angle()
		if cast.age < windup(cast):
			return true
		var reach: float = float(cast.radius);var damage: float = float(cast.damage);var sweep: bool = cast.kind == EnemyTurningPlan.SWEEP
		var gather: Vector2 = CharacterPersistence.vector(cast.get("gather", {}), center)
		unit.strategy_cast = {}
		for foe in battle.units.filter(func(u): return u.alive and u.team != unit.team):
			if foe.position.distance_to(center) > reach + 20 * foe.combat_scale():continue
			battle.damage_resolver.resolve(unit, foe, damage, {"impulse": 0 if sweep else 220, "visible_hazard": true, "dmg": &"strategy_sweep" if sweep else &"strategy_slash"})
			# The sweep drags everyone it caught to one point (knockback slides about speed / 4.6).
			if sweep and foe.alive:KnockbackController.apply(foe, ((gather - foe.position) * 4.6).limit_length(KnockbackController.MAX_SPEED), unit)
		battle.emit_combat_event(&"ult_impact", center, {"actor": unit.actor_id(), "type": unit.data.type_id, "radius": reach})
		return true
	if cast.kind in [EnemyTurningPlan.LAVA, EnemyTurningPlan.MISSILE]:
		var center: Vector2 = CharacterPersistence.vector(cast.center, unit.position)
		if center.distance_to(unit.position) > 1:unit.facing = (center - unit.position).angle()
		if cast.age < windup(cast):
			return true
		var m: Dictionary = cast.duplicate()
		unit.strategy_cast = {}
		if m.kind == EnemyTurningPlan.LAVA:
			# The pool lives on as a zone (BattleZones.advance ticks it).
			battle.zones.add(unit, "lava", center, float(m.radius), float(m.time), {"damage": float(m.damage)})
		else:
			for foe in battle.units.filter(func(u): return u.alive and u.team != unit.team):
				if foe.position.distance_to(center) <= float(m.radius) + 20 * foe.combat_scale():
					battle.damage_resolver.resolve(unit, foe, float(m.damage), {"impulse": 300, "visible_hazard": true, "attack_origin": center, "dmg": &"strategy_missile"})
			battle.emit_combat_event(&"ult_impact", center, {"actor": unit.actor_id(), "type": unit.data.type_id, "radius": float(m.radius)})
		return true
	if cast.kind == EnemyTurningPlan.LEAP:
		# 도약 후 내려치기: a short crouch, then it lands on the marked spot and slams.
		var center: Vector2 = CharacterPersistence.vector(cast.center, unit.position)
		if center.distance_to(unit.position) > 1:unit.facing = (center - unit.position).angle()
		if cast.age < windup(cast):
			return true
		var from: Vector2 = unit.position;var reach: float = float(cast.radius);var damage: float = float(cast.damage)
		unit.strategy_cast = {}
		unit.position = MovementController.clamp_position(center);unit.velocity = Vector2.ZERO;unit.knockback_velocity = Vector2.ZERO
		if not battle.field_objects.is_empty():FieldObjects.constrain(battle)
		for foe in battle.units.filter(func(u): return u.alive and u.team != unit.team):
			var offset: Vector2 = foe.position - unit.position
			if offset.length() > reach + 20 * foe.combat_scale():continue
			battle.damage_resolver.resolve(unit, foe, damage, {"impulse": 0, "visible_hazard": true, "attack_origin": unit.position, "dmg": &"strategy_leap"})
			if foe.alive:KnockbackController.apply(foe, (offset.normalized() if offset.length() > .01 else Vector2.RIGHT) * EnemyTurningPlan.LEAP_PUSH, unit)
		if not battle.field_objects.is_empty():FieldObjects.area(battle, unit.position, reach)
		battle.emit_combat_event(&"royal_leap", unit.position, {"actor": unit.actor_id(), "from": from, "radius": reach})
		return true
	if cast.kind == EnemyTurningPlan.SLUG:
		# 폭발 슬러그 탄약: the fan blasts; the near ones take more and burn longer.
		unit.facing = float(cast.angle)
		if cast.age < windup(cast):
			return true
		var forward := Vector2.from_angle(float(cast.angle));var reach: float = float(cast.range);var near: float = float(cast.near);var damage: float = float(cast.damage)
		unit.strategy_cast = {}
		for foe in battle.units.filter(func(u): return u.alive and u.team != unit.team):
			var offset: Vector2 = foe.position - unit.position;var body: float = 20 * foe.combat_scale()
			if offset.length() > reach + body or absf(forward.angle_to(offset)) > EnemyTurningPlan.SLUG_ARC:continue
			var close: bool = offset.length() <= near + body
			battle.damage_resolver.resolve(unit, foe, damage * (EnemyTurningPlan.SLUG_NEAR_FACTOR if close else 1.0), {"impulse": 320 if close else 200, "visible_hazard": true, "attack_origin": unit.position, "dmg": &"strategy_slug"})
			if foe.alive:ElementEffects.add_burn(unit, foe, EnemyTurningPlan.SLUG_NEAR_BURN if close else EnemyTurningPlan.SLUG_BURN)
		if not battle.field_objects.is_empty():FieldObjects.area(battle, unit.position + forward * reach * .5, reach * .5)
		battle.emit_combat_event(&"slug_blast", unit.position, {"actor": unit.actor_id(), "angle": float(cast.angle), "range": reach, "near": near})
		unit.knockback_velocity -= forward * 360
		return true
	if cast.kind in [EnemyTurningPlan.SMASH, EnemyTurningPlan.SHOUT]:
		unit.facing = float(cast.angle)
		if cast.age < windup(cast):
			return true
		# Hits can interrupt the striker (a parry, say) and clear the cast, so read it first.
		var shout: bool = cast.kind == EnemyTurningPlan.SHOUT
		var forward := Vector2.from_angle(float(cast.angle));var reach: float = float(cast.range);var damage: float = float(cast.damage);var stun: float = float(cast.get("stun", 0));var headwind: float = float(cast.get("headwind", 0))
		unit.strategy_cast = {}
		for foe in battle.units.filter(func(u): return u.alive and u.team != unit.team):
			var offset: Vector2 = foe.position - unit.position
			if offset.length() <= reach + 20 * foe.combat_scale() and absf(forward.angle_to(offset)) <= (SHOUT_ARC if shout else SMASH_ARC):
				battle.damage_resolver.resolve(unit, foe, damage, {"impulse": 160 if shout else 260, "visible_hazard": true, "dmg": &"strategy_shout" if shout else &"strategy_smash"})
				if foe.alive and stun > 0:StatusController.stun(foe, stun)
				# 역풍 (ElementEffects): slower moves and attacks.
				if foe.alive and headwind > 0:foe.set_state("headwindTime", maxf(foe.state_value("headwindTime"), headwind))
		battle.emit_combat_event(&"ult_impact", unit.position + forward * reach * .5, {"actor": unit.actor_id(), "type": unit.data.type_id, "radius": reach})
		return true
	if cast.kind == EnemyTurningPlan.SMOKE:
		# 연막: the bomb bursts on the marked spot; every foe in it is slowed and blinded.
		var center: Vector2 = CharacterPersistence.vector(cast.center, unit.position)
		if center.distance_to(unit.position) > 1:unit.facing = (center - unit.position).angle()
		if cast.age < windup(cast):
			return true
		var r: float = float(cast.radius);var time: float = float(cast.time)
		unit.strategy_cast = {}
		for foe in battle.units.filter(func(u): return u.alive and u.team != unit.team):
			if foe.position.distance_to(center) > r + 20 * foe.combat_scale():continue
			for key in ["slowTime", "blindTime"]:foe.set_state(key, maxf(foe.state_value(key), time))
		battle.emit_combat_event(&"smoke_bomb", center, {"actor_id": unit.battle_id, "radius": r, "from": CharacterPersistence.point(unit.position), "hunter": true})
		return true
	if cast.kind == EnemyTurningPlan.DAGGERS:
		# 단검 세례: a fan of daggers; each foe is hit by one dagger of the volley at most.
		unit.facing = float(cast.angle)
		if cast.age < windup(cast):
			return true
		var angle: float = float(cast.angle);var reach: float = float(cast.range);var damage: float = float(cast.damage)
		unit.strategy_cast = {}
		battle.emit_combat_event(&"hunter_daggers", unit.position, {"actor_id": unit.battle_id, "angle": angle})
		var volley: int = int(unit.state_value("daggerVolley")) + 1;unit.set_state("daggerVolley", volley);unit.set_state("daggerHits", [])
		for i in EnemyTurningPlan.DAGGERS_COUNT:
			var a: float = angle - EnemyTurningPlan.DAGGERS_ARC + EnemyTurningPlan.DAGGERS_ARC * 2 * i / float(EnemyTurningPlan.DAGGERS_COUNT - 1)
			CharacterAbility.shoot(unit, a, damage, {"dmg": &"daggers", "kind": "huntDagger", "speed": EnemyTurningPlan.DAGGERS_SPEED, "life": reach / EnemyTurningPlan.DAGGERS_SPEED, "radius": 16, "offset": 30, "impulse": 140, "volley": volley})
		return true
	if cast.kind == EnemyTurningPlan.BUMP:
		# 물컹한 박치기: a dash at the marked foe; the first foe it meets is hit and knocked back, and
		# the slime bounces off and stops.
		var aim: Vector2 = CharacterPersistence.vector(cast.to, unit.position)
		if not cast.has("dashing"):
			if aim.distance_to(unit.position) > 1:unit.facing = (aim - unit.position).angle()
			if cast.age < windup(cast):
				return true
			cast["dashing"] = true;cast["dir"] = CharacterPersistence.point((aim - unit.position).normalized() if aim.distance_to(unit.position) > 1 else Vector2.from_angle(unit.facing))
			unit.strategy_dash = {"direction": CharacterPersistence.vector(cast.dir), "remaining": aim.distance_to(unit.position), "speed": EnemyTurningPlan.BUMP_SPEED}
		StrategyMovementController.advance(unit, delta)
		var dir: Vector2 = CharacterPersistence.vector(cast.dir, Vector2.RIGHT);var damage: float = float(cast.damage)
		for foe in battle.units.filter(func(u): return u.alive and u.team != unit.team and not u.unavailable()):
			if foe.position.distance_to(unit.position) > 22 * unit.combat_scale() + 22 * foe.combat_scale():continue
			unit.strategy_cast = {};unit.strategy_dash = {}
			battle.damage_resolver.resolve(unit, foe, damage, {"impulse": 0, "visible_hazard": true, "attack_origin": unit.position, "dmg": &"bump"})
			if foe.alive:KnockbackController.apply(foe, dir * EnemyTurningPlan.BUMP_PUSH, unit)
			unit.knockback_velocity = -dir * EnemyTurningPlan.BUMP_RECOIL
			battle.emit_combat_event(&"slime_slam", unit.position.lerp(foe.position, .5), {"radius": 40 * unit.combat_scale(), "actor_id": unit.battle_id})
			return true
		if unit.strategy_dash.is_empty():unit.strategy_cast = {}
		return true
	var from: Vector2 = CharacterPersistence.vector(cast.from, unit.position);var to: Vector2 = CharacterPersistence.vector(cast.to, unit.position)
	unit.facing = (to - from).angle()
	if cast.age < windup(cast):
		return true
	if not cast.has("hit"):
		cast["hit"] = []
		unit.strategy_dash = {"direction": (to - unit.position).normalized(), "remaining": to.distance_to(unit.position), "speed": CLEAVE_SPEED}
	StrategyMovementController.advance(unit, delta)
	var hit: Array = cast.hit;var half: float = float(cast.width) * .5;var damage: float = float(cast.damage)
	for foe in battle.units.filter(func(u): return u.alive and u.team != unit.team and u.battle_id not in hit):
		if foe.position.distance_to(unit.position) <= half + 25 * foe.combat_scale():
			hit.append(foe.battle_id)
			battle.damage_resolver.resolve(unit, foe, damage, {"impulse": 320, "visible_hazard": true, "dmg": &"strategy_cleave"})
	if unit.strategy_dash.is_empty() or cast.is_empty():
		unit.strategy_cast = {}
	return true
