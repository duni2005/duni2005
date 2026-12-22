class_name TargetSelector
extends RefCounted
## Replace this policy later without changing movement or damage code.

func is_valid_enemy(unit, candidate) -> bool:
	return is_instance_valid(candidate) and candidate != unit and candidate.alive and candidate.team != unit.team and (not unit.battle.common_combat_enabled or CombatPerception.can_perceive(unit, candidate))

func select_target(unit, candidates: Array):
	if not unit.alive or unit.battle.finished:
		return null
	if unit.battle.full_characters_enabled and unit.character_specific_state.has("frenzyTeam"):
		# 광란: the nearest former ally first; with none left, the nearest enemy.
		var side: int=int(unit.character_specific_state.frenzyTeam)
		var mates: Array=unit.battle.units.filter(func(v):return v!=unit and v.alive and not v.unavailable() and v.team==side)
		return CharacterAbility.nearest(unit,mates if not mates.is_empty() else unit.enemies(false))
	if unit.battle.full_characters_enabled and unit.data.type_id in [15,24,CharacterCatalog.HOUND,CharacterCatalog.BLACK_HUNTER]:return unit.ability.choose_target(unit,unit.enemies())
	if unit.taunted_until > unit.battle.clock.elapsed:
		for candidate in candidates:
			if (candidate.source_member_id == unit.taunted_member_id or candidate.source_member_id.is_empty() and candidate.actor_id() == unit.taunted_member_id) and is_valid_enemy(unit, candidate):
				return candidate
	# 집중 포화 (strategy card): the whole side aims at the marked enemy; healers keep their allies.
	var focus=focus_target(unit)
	if focus!=null:
		if unit.battle.full_characters_enabled:
			var own=unit.ability.choose_target(unit,unit.enemies())
			if own!=null and own.team==unit.team:return own
		return focus
	if unit.battle.full_characters_enabled:
		if unit.stance==CombatStance.RUSH:return rush_target(unit)
		if unit.stance==CombatStance.COVER:
			var anchor=unit.battle.find_actor(unit.cover_actor_id)
			if anchor==null or not anchor.alive or anchor.team!=unit.team:
				var allies: Array=unit.friends();allies.sort_custom(func(a,b):return unit.deployment_position.distance_to(a.deployment_position)<unit.deployment_position.distance_to(b.deployment_position))
				anchor=allies[0] if not allies.is_empty() else null;unit.cover_actor_id=anchor.actor_id() if anchor!=null else ""
			if anchor!=null and anchor.alive:
				var threats: Array=unit.enemies().filter(func(e):return e.position.distance_to(anchor.position)<320)
				if not threats.is_empty():return CharacterAbility.nearest(anchor,threats)
		if unit.threat_response.response.get("mode",&"")==&"counter":
			var reply=unit.battle.find_unit(unit.threat_response.response.get("source_id",0))
			if is_valid_enemy(unit,reply):return reply
		var punish=unit.battle.find_actor(unit.brain.punish_actor)
		if unit.brain.punish_until>unit.battle.clock.elapsed and is_valid_enemy(unit,punish):return punish
		# One enemy list for the whole choice (nothing changes while choosing); choose_target gets
		# its own copy because some characters sort it.
		var foes: Array=unit.enemies()
		var best=unit.ability.choose_target(unit,foes.duplicate())
		# Character choices that aim at allies (healing, support) are kept as they are.
		if best!=null and best.team==unit.team:return committed(unit,best,foes)
		best=cautious_target(unit,foes) if unit.stance==CombatStance.CAUTIOUS else unit.mind.pick_target(unit,best,foes)
		return committed(unit,best,foes)
	var nearest = null
	var nearest_distance: float = INF
	for candidate in candidates:
		if not is_valid_enemy(unit, candidate):
			continue
		var distance: float = unit.position.distance_squared_to(candidate.position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest

func focus_target(unit):
	var mark=unit.battle.focus_fire.get(unit.team)
	if mark==null or float(mark.until)<=unit.battle.clock.elapsed:return null
	var foe=unit.battle.find_actor(String(mark.id))
	return foe if is_valid_enemy(unit,foe) else null
## Rush stance: the nearest enemy, kept until it dies or is gone (taunts are handled before).
## Character choices that aim at allies (healing, support) are kept.
func rush_target(unit):
	var own=unit.ability.choose_target(unit,unit.enemies())
	if own!=null and own.team==unit.team:return own
	var current=unit.target
	if is_valid_enemy(unit,current) and not current.unavailable() and unit.enemies().has(current):return current
	return unit.nearest_enemy()
## Cautious stance: whoever is attacking this unit from close by, else the most isolated enemy
## (each other enemy near a candidate counts as extra distance).
func cautious_target(unit,foes=null):
	if foes==null:foes=unit.enemies()
	var best=null;var best_score: float=INF
	for e in foes:
		if e.combat.attack_target==unit and e.combat_state!=CombatController.State.IDLE and unit.position.distance_to(e.position)<unit.data.attack_range+160:return e
	for e in foes:
		var crowd: int=foes.filter(func(o):return o!=e and o.position.distance_to(e.position)<StanceRules.CAUTIOUS_ISOLATION_RADIUS).size()
		var score: float=unit.position.distance_to(e.position)+crowd*StanceRules.CAUTIOUS_ISOLATION_WEIGHT
		if score<best_score:best_score=score;best=e
	return best
## Target commitment (full characters): keep the current target for a while instead of
## flicking between enemies at similar range. Switch early only when the target is gone,
## another enemy is already in reach while this one is not, or another is far closer.
## After the hold, a better-priority choice or a clearly closer one takes over.
const HOLD: float = 1.6
var hold_until: float = 0
func committed(unit, best, foes=null):
	var current = unit.target
	if best == null or current == best:
		if best != null and hold_until <= unit.battle.clock.elapsed:hold_until = unit.battle.clock.elapsed + HOLD
		return best
	if current == null or not is_valid_enemy(unit, current) or current.unavailable() or not (foes if foes != null else unit.enemies()).has(current):
		return _switch(unit, best)
	var now: float = unit.battle.clock.elapsed
	var dc: float = unit.position.distance_to(current.position);var db: float = unit.position.distance_to(best.position)
	var reach: float = unit.data.attack_range + 30 * unit.combat_scale()
	if (db < reach and dc > reach * 1.4) or db < dc * .5:return _switch(unit, best)
	if now < hold_until:return current
	var seen: Array = foes if foes != null else unit.enemies()
	var pb: float = unit.ability.target_priority(unit, best, seen);var pc: float = unit.ability.target_priority(unit, current, seen)
	if pb < pc or (is_equal_approx(pb, pc) and db < dc * .75):return _switch(unit, best)
	hold_until = now + HOLD * .5
	return current
func _switch(unit, target):
	hold_until = unit.battle.clock.elapsed + HOLD
	return target
