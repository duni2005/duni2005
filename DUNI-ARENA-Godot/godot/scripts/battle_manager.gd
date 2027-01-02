class_name BattleManager
extends Node2D

signal battle_finalizing(reason: BattleEndReason.Value)
signal battle_finished(result: BattleResult)
signal unit_died(unit: BattleUnit, source)

const UNIT_SCENE: PackedScene = preload("res://scenes/unit.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/projectile.tscn")
const WARRIOR: UnitData = preload("res://data/warrior.tres")
const ARCHER: UnitData = preload("res://data/archer.tres")

# Explicit golden-comparison mode preserves Phases 1–6 numerical fixtures.
# The current room/F5 screen enables the migrated common rules.
@export var common_combat_enabled: bool = true
## Custom battle: any number of teams/free-for-all units, every unit may use transcendence.
var custom_mode: bool = false
## 게임 종료 단계 (EndgamePhase): its start in battle seconds (-1: never) and the seconds it has burned.
var endgame_at: float = -1.0
var endgame_ticks: int = 0
## Per-team colours when set (전투 예측: up to five teams); otherwise blue against red.
var team_colors: Array[Color] = []
## The team this phone plays (멀티 대전 guest: 1): shown as the blue side. Display only.
var view_team: int = 0
## 시련 of this battle (TrialCatalog ids) and the floor their damage counts by; TrialEffects runs them.
var trials: Array[StringName] = []
var trial_floor: int = 1
var trial_state: Dictionary = {}
## 구조물 시련: the objects on the field (FieldObject, map space) and the saved layout they come
## from (board-space rows; a custom battle lays its own out).
## Team → its 시너지 this battle ([{key, count, tier}], SynergyCatalog.summary), the active ones
## (key → step) and the side's attack factor from them; the guild that brought the side.
var synergies: Dictionary = {}
var synergy_tiers: Dictionary = {}
var synergy_attack: Dictionary = {}
## Per team: the share of its damage it deals (멀티: a bot's side deals less).
var team_damage: Dictionary = {}
## 몬스터: team → the guild's living units left waiting.
var synergy_waiting: Dictionary = {}
## Per-battle synergy counts (신성 per side, bombs, souls ...).
var synergy_counts: Dictionary = {}
## 폭발! bombs on their way down ({team, point, t, radius, damage}).
var synergy_bombs: Array = []
## 특이점: wandering black holes ({team, point, dir, turn, clock, owners, record}).
var black_holes: Array = []
var synergy_guild: GuildManager = null
## 멀티 대전: each team's guild (team -> GuildManager) for its synergies.
var synergy_guilds: Dictionary = {}
## Tutorial: no 시너지 at all this battle (nothing set, so nothing settles either).
var synergies_off: bool = false
var field_objects: Array = []
var field_layout: Array = []
## The unit whose ultimate is releasing right now; attacks it spawns are tagged for presentation.
var ultimate_actor = null
@export var full_characters_enabled: bool = true
@export var auto_start: bool = true
@export var random_seed: int = -1
var units: Array[BattleUnit] = []
var projectiles: Array[BattleProjectile] = []
var clock := BattleClock.new()
var rng := RandomNumberGenerator.new()
var damage_resolver: DamageResolver
var started: bool = false
var finished: bool = false
var result: BattleResult
## The fight's last moments in slow motion (a battle on screen only): when it is decided, the result
## is taken at once, then attacks, effects and ultimates play on at AFTERMATH_SPEED for AFTERMATH
## real seconds (2 s) with no more HP lost, and only then does the battle finish (finished, the signal).
const AFTERMATH: float = 2.0
const AFTERMATH_SPEED: float = .3
var aftermath_enabled: bool = false
var ending: bool = false
var aftermath_left: float = 0
var _ending_reason: BattleEndReason.Value
var _ending_team: int = -1
var battle_result_id: String = ""
var source_run_id: String = ""
var room_id: String = ""
var run_end_requested: bool = false
var turning: TurningPointManager
## Tutorial only (empty otherwise): {enemy_damage_taken, enemy_damage_dealt, ally_min_hp}.
var tutorial_mod: Dictionary = {}
var melee_strikes: Array[AttackInstance] = []
var combat_waves: Array[CombatWave] = []
var physical_serial: int = 0
## Simulation steps so far (simulate_common). Units decide (threat, target, brain, movement) on
## every other step, half of them on each, and coast on the velocity they chose in between: the
## heaviest work runs 30 times a second while positions still move every step.
var ai_step: int = 0
## A move longer than this per second is a jump (teleport, blink): it lands at once, no coasting.
const AI_JUMP_SPEED: float = 2400.0
var knockback_serial: int = 0
var collision_pairs: Dictionary = {}
var combat_events: Array[Dictionary] = []
## 방벽 설치 walls (CardWalls).
var card_walls: Array[Dictionary] = []
## 치유 장판 areas placed by strategy cards (CardWalls.advance_zones).
var card_zones: Array[Dictionary] = []
## 집중 포화: team -> {id: the enemy its units all aim at, until: battle time}.
var focus_fire: Dictionary = {}
var combat_event_counts: Dictionary = {}
var stats := BattleStats.new() # per-unit totals for the result screen's 통계 page
var zones := BattleZones.new()
var transcendence: TranscendenceController
var unit_factory := BattleUnitFactory.new(UNIT_SCENE)

## ArenaMap size this battle runs on.
var map: int = ArenaMap.SMALL
func _ready() -> void:
	if auto_start:
		start_battle(default_placements(), random_seed)

static func default_placements() -> Array[Dictionary]:
	return [
		{"data": WARRIOR, "team": 0, "position": Vector2(160, 260)},
		{"data": WARRIOR, "team": 0, "position": Vector2(160, 540)},
		{"data": ARCHER, "team": 0, "position": Vector2(80, 400)},
		{"data": WARRIOR, "team": 1, "position": Vector2(640, 260)},
		{"data": WARRIOR, "team": 1, "position": Vector2(640, 540)},
		{"data": ARCHER, "team": 1, "position": Vector2(720, 400)},
	]

## `map_id`: ArenaMap size (사각 정원 · 소/중/대). Placements are in 800-unit board space.
func start_battle(placements: Array[Dictionary], seed_value: int = -1, map_id: int = ArenaMap.SMALL) -> bool:
	# One manager instance represents one battle; no implicit restart/persistence.
	if started:
		return false
	if full_characters_enabled:common_combat_enabled=true
	var validation: Dictionary = BattleUnitFactory.validate_placements(placements)
	if not validation.ok:
		return false
	if seed_value < 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	damage_resolver = DamageResolver.new(self, rng)
	# Independent of combat RNG, type/member IDs and Godot Node instance IDs.
	battle_result_id = "battle_" + Crypto.new().generate_random_bytes(16).hex_encode()
	source_run_id = validation.source_run_id
	started = true
	ArenaMap.use(map_id);map = ArenaMap.id
	for board_placement in placements:
		var placement: Dictionary = board_placement
		if ArenaMap.id != ArenaMap.SMALL and placement.get("position") is Vector2:placement = board_placement.duplicate();placement.position = ArenaMap.from_board(placement.position)
		var unit: BattleUnit = unit_factory.create(placement, units.size() + 1, self, rng)
		unit.died.connect(_on_unit_died)
		units.append(unit)
		add_child(unit)
		stats.register(unit)
	if full_characters_enabled:
		transcendence=TranscendenceController.new(self)
		for actor in units:
			CharacterPersistence.restore(actor)
			if not actor.character_specific_state.has("heal"):actor.set_state("heal",rng.randf_range(1,3))
			if not actor.character_specific_state.has("dash"):actor.set_state("dash",rng.randf_range(2,5))
		for actor in units:
			actor.ability.on_spawn(actor)
			if actor.stance==CombatStance.COVER:CharacterLifecycle.bind_cover(actor)
		for actor in units:CharacterPersistence.restore_control(actor)
		ItemEffects.on_battle_start(self)
		TrialEffects.start(self)
	if not synergies_off:SynergyCatalog.apply(self,synergy_guild)
	if full_characters_enabled:ArtifactCatalog.on_battle_start(self)
	check_outcome()
	return true

func start_guild_battle(guild: GuildManager, deployments: Array[Dictionary], enemies: Array[Dictionary], seed_value: int = -1) -> bool:
	if started or guild == null or deployments.is_empty():
		return false
	synergy_guild = guild
	var placements: Array[Dictionary] = []
	for deployment in deployments:
		if not deployment.get("member_id") is String or not deployment.get("position") is Vector2:
			return false
		var prepared: Dictionary = BattleUnitFactory.guild_placement(guild, deployment.member_id, deployment.position, int(deployment.get("team", 0)))
		if prepared.is_empty():
			return false
		placements.append(prepared)
	for enemy in enemies:
		if enemy.has("member"):
			return false
		placements.append(enemy)
	return start_battle(placements, seed_value)

func enable_turning_points(guild: GuildManager) -> void:
	if turning == null and started and not finished and not room_id.is_empty():
		turning = TurningPointManager.new(self, guild)

## 멀티 대전 (guest): how many physics steps to run this tick (MultiMatch.pace_steps), so its
## battle keeps step with the host's. Whole steps only: the replay stays the same as the host's.
var pacer: Callable
func _physics_process(delta: float) -> void:
	var steps: int = pacer.call() if pacer.is_valid() else 1
	for i in range(steps):
		simulate(delta)
		if clock.state != BattleClock.State.NORMAL:break

func simulate(real_delta: float) -> void:
	if not started or finished:
		return
	if ending:
		aftermath_left -= real_delta
		if aftermath_left <= 0:_finish_now(_ending_reason, _ending_team);return
		# A set slow pace whatever the battle speed (1×/2×/4×).
		var slow: float = clock.advance(real_delta, real_delta * AFTERMATH_SPEED / maxf(clock.speed, .01))
		if slow > 0.0:
			if common_combat_enabled:simulate_common(slow)
			else:advance_attacks(slow)
		return
	if transcendence!=null and transcendence.advance(real_delta):return
	var simulation_real_delta: float = real_delta
	if turning != null:
		# Outcomes outrank a pending trigger or resume, including during pause.
		if turning.guild.state.player_hp <= 0:
			run_end_requested = true
		check_outcome()
		if finished:
			return
		var previous_resolves: int = turning.resolve_count
		turning.advance(real_delta)
		if turning.resolve_count != previous_resolves:
			# Web resumes with capped frame dt, never the whole strategy wall time.
			simulation_real_delta = minf(real_delta, 0.1)
	var delta: float = clock.advance(real_delta, simulation_real_delta)
	if delta <= 0.0:
		return
	if common_combat_enabled:
		simulate_common(delta)
		return
	for unit in units:
		if not unit.alive:
			continue
		StrategyEffects.advance(unit, delta)
		if EnemyPlanExecutor.advance(unit, delta):
			unit.queue_redraw()
			continue
		unit.target = unit.target_selector.select_target(unit, units)
		unit.movement.advance(unit, delta)
		unit.combat.advance(unit, delta, self)
		if unit.combat.can_start(unit, unit.target):
			unit.combat.start(unit, unit.target, rng)
		unit.queue_redraw()
	# Like web physicalSlice: collect/time-sort contacts, then apply; only then end.
	var remaining: float = delta
	while remaining > 0.00000001:
		var slice: float = minf(remaining, 1.0 / 120.0)
		advance_attacks(slice)
		remaining -= slice
	check_outcome()
	queue_redraw()

func spawn_projectile(unit: BattleUnit, aim: float) -> void:
	if finished or not started or not unit.alive or clock.is_turning_paused():
		return
	var spread: float = unit.data.attack_profile.projectile_spread
	var arrow: BattleProjectile = PROJECTILE_SCENE.instantiate()
	arrow.initialize(unit, aim + rng.randf_range(-spread, spread))
	if common_combat_enabled:
		physical_serial += 1
		arrow.projectile_id = physical_serial
		var attack := AttackInstance.new()
		attack.attack_id = physical_serial
		attack.source_battle_id = unit.battle_id
		attack.team = unit.team
		attack.attack_type = &"projectile"
		attack.shape = &"circle"
		attack.position = arrow.position
		attack.start_position = arrow.position
		attack.end_position = arrow.position+arrow.velocity*arrow.lifetime
		attack.velocity = arrow.velocity
		attack.power = arrow.power
		attack.damage = arrow.damage
		attack.impulse = unit.data.attack_profile.impulse
		attack.radius = arrow.hit_radius
		attack.life = arrow.lifetime
		attack.hidden_launch = arrow.hidden_launch
		arrow.attack_instance = attack
		unit.knockback_velocity -= Vector2.from_angle(aim)*60
	projectiles.append(arrow)
	add_child(arrow)
	# MIGRATION_NOTE: archer's third-shot fan/bounces are not part of Phase 1.

func advance_attacks(delta: float) -> void:
	if finished or clock.is_turning_paused():
		return
	if common_combat_enabled:
		PhysicalAttackSystem.advance(self,delta)
		for actor in units: actor.queue_redraw()
		queue_redraw()
		return
	var contacts: Array[Dictionary] = []
	for unit in units:
		contacts.append_array(unit.combat.collect_melee_hits(unit, units, delta))
	for arrow in projectiles:
		contacts.append_array(arrow.collect_hits(units, delta))
	contacts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)
	for contact in contacts:
		if not contact.target.alive:
			continue
		if contact.projectile:
			var arrow: BattleProjectile = contact.object
			if not arrow.live:
				continue
			arrow.position += arrow.velocity * float(contact.time)
			arrow.live = false
		elif not contact.source.alive:
			continue
		damage_resolver.apply(contact.source, contact.target, contact.damage)
	for arrow in projectiles:
		arrow.advance(delta)
	for index in range(projectiles.size() - 1, -1, -1):
		if not projectiles[index].live:
			projectiles[index].queue_free()
			projectiles.remove_at(index)

## Units born during the fight (슬라임 분열) wait here and join after the current tick, so no unit
## list changes while it is being walked. They are battle-only: no member or room-enemy identity.
var spawn_queue: Array[Dictionary] = []
## 거대 슬라임: blasts (and slime sprays) waiting for the end of the step, so a death never deals
## damage or fires projectiles in the middle of another hit.
var burst_queue: Array[Dictionary] = []
## `data`: another character to spawn on the source's side (왕실 전사's guards); null, a copy of it.
func queue_spawn(source: BattleUnit, at: Vector2, stats: UnitCombatStats, state: Dictionary, push: Vector2 = Vector2.ZERO, data: UnitData = null) -> void:
	spawn_queue.append({"source": source, "at": at, "stats": stats, "state": state, "push": push, "data": data})
	var second: Dictionary = TagItems.second_summon(source, at, stats, state) if full_characters_enabled else {}
	if not second.is_empty():spawn_queue.append(second.merged({"push": push, "data": data}))
func _flush_spawns() -> void:
	for row in spawn_queue:
		var source: BattleUnit = row.source
		if not is_instance_valid(source):continue
		var unit: BattleUnit = unit_factory.create({"data": row.data if row.get("data") != null else source.data, "team": source.team, "position": MovementController.clamp_position(row.at), "combat_stats": row.stats}, units.size() + 1, self, rng)
		if unit == null:continue
		unit.original_team = source.original_team;unit.stance = source.stance;unit.ultimate_gauge = source.ultimate_gauge
		unit.character_specific_state = row.state.duplicate(true)
		unit.set_state("heal", rng.randf_range(1, 3));unit.set_state("dash", rng.randf_range(2, 5))
		unit.died.connect(_on_unit_died);units.append(unit);add_child(unit);stats.register(unit, source)
		unit.ability.on_spawn(unit)
		if full_characters_enabled and row.state.has("summoner"):TagItems.on_summoned(unit, source)
		unit.invincible_remaining = .35;unit.knockback_velocity = row.push
		emit_combat_event(&"unit_spawned", unit.position, {"actor_id": unit.battle_id})
	spawn_queue.clear()
func _on_unit_died(unit: BattleUnit, source) -> void:
	unit_died.emit(unit, source)
	# Never decide victory during individual damage: other contacts may still kill.

const EMPTY_SIDE_HOLD: float = 1.5
func check_outcome() -> void:
	if not started or finished or ending:
		return
	if run_end_requested:
		finish_with_reason(BattleEndReason.Value.RUN_ENDED, -1)
		return
	# 멀티: a side that placed nobody loses only once the battle is visibly under way.
	if has_meta("empty_side") and clock.elapsed < EMPTY_SIDE_HOLD:
		return
	var factions: Dictionary = {}
	for unit in units:
		# A 거울 분신 alone does not keep its side in the fight.
		if unit.alive and not unit.character_specific_state.has("mirrorOf"):
			factions[unit.original_team if full_characters_enabled else unit.team] = true
	# 신앙 부름: a side whose 사도 is gathering (or about to join) is still in the fight.
	for team in synergy_tiers:
		if SynergyCatalog.gathering(self, int(team)):factions[int(team)] = true
	for row in spawn_queue:
		if row.state.has("apostle") and is_instance_valid(row.source):factions[row.source.original_team if full_characters_enabled else row.source.team] = true
	if factions.size() > 1:
		return
	var winning_team: int = -1 if factions.is_empty() else int(factions.keys()[0])
	# Custom battles have no player side: whichever faction survives is the victor.
	var reason: BattleEndReason.Value = BattleEndReason.Value.DRAW if factions.is_empty() else BattleEndReason.Value.VICTORY if winning_team == 0 or custom_mode else BattleEndReason.Value.DEFEAT
	finish_with_reason(reason, winning_team)

func finish_with_reason(reason: BattleEndReason.Value, winning_team: int) -> bool:
	if not started or finished or ending:
		return false
	if full_characters_enabled: CharacterLifecycle.release_cargo(self);SynergyCatalog.end_believers(self)
	if turning != null:
		turning.cancel()
	if aftermath_enabled and reason in [BattleEndReason.Value.VICTORY, BattleEndReason.Value.DEFEAT, BattleEndReason.Value.DRAW]:
		_capture_result(reason, winning_team)
		ending = true;aftermath_left = AFTERMATH;_ending_reason = reason;_ending_team = winning_team
		return true
	_capture_result(reason, winning_team)
	_finish_now(reason, winning_team)
	return true
## The result as the fight stands at its decision (before the slow-motion ending plays on).
func _capture_result(reason: BattleEndReason.Value, winning_team: int) -> void:
	# Room-owned victory recovery happens once, after cargo release and before
	# detached snapshots. Combat is already stopped so no new attacks can occur.
	battle_finalizing.emit(reason)
	# Snapshot cooldown before cancelling normal attack execution.
	result = BattleResult.new()
	result.completed = true
	result.battle_result_id = battle_result_id
	result.source_run_id = source_run_id
	result.room_id = room_id
	result.end_reason = reason
	result.draw = reason == BattleEndReason.Value.DRAW
	result.winner_team = winning_team
	result.elapsed = clock.elapsed
	result.stats = stats.snapshot(self)
	for unit in units:
		# Battle-only max HP (용사의 휘장, 고독한 왕의 검...) is not carried back to the guild.
		if unit.has_meta("hp_cap"):unit.current_hp=minf(unit.current_hp,float(unit.get_meta("hp_cap")))
		if unit.alive:
			result.survivors.append(unit.battle_id)
		result.units.append({"battle_id": unit.battle_id, "type_id": unit.data.type_id, "team": unit.team, "hp": unit.current_hp, "alive": unit.alive, "position": unit.position})
		result.capture_member(unit)
		if not unit.source_member_id.is_empty():result.bounty_gold += int(unit.state_value("bountyGold"));result.greed_gold += ItemEffects.greed_gold(unit)
		result.capture_enemy(unit)
## Stops the battle: combat is cancelled, attacks and zones cleared, and battle_finished goes out.
func _finish_now(reason: BattleEndReason.Value, winning_team: int) -> void:
	ending = false;finished = true
	clock.stop()
	# Discard runtime execution AFTER detached persistence snapshots are captured.
	for unit in units:
		unit.combat.cancel(unit)
		unit.velocity = Vector2.ZERO
		if not room_id.is_empty():
			unit.target = null
	for arrow in projectiles:
		arrow.queue_free()
	projectiles.clear()
	melee_strikes.clear()
	combat_waves.clear()
	zones.entries.clear()
	if transcendence!=null:transcendence.reset()
	for unit in units:
		unit.knockback_velocity = Vector2.ZERO
		unit.threat_response.response.clear()
	battle_finished.emit(result)
	queue_redraw()

func _draw() -> void:
	var side: float = ArenaMap.SIDES[map]
	draw_rect(Rect2(0, 0, side, side), Color("101824"))
	for grid in range(0, int(side) + 1, 100):
		draw_line(Vector2(grid, 0), Vector2(grid, side), Color("1a2636"))
		draw_line(Vector2(0, grid), Vector2(side, grid), Color("1a2636"))
	draw_rect(Rect2(0, 0, side, side), Color("34445d"), false, 2.0)
	if full_characters_enabled:
		for zone in zones.entries:
			var color: Color=Color(.5,.9,.6,.18) if zone.kind in ["healing","holy"] else Color(.8,.5,1,.2)
			draw_circle(CharacterPersistence.vector(zone.point),float(zone.radius),color)
		if transcendence!=null:
			var action: Dictionary=transcendence.aim if not transcendence.aim.is_empty() else transcendence.cast
			if not action.is_empty():
				var actor=find_actor(action.actor)
				if actor!=null:
					var direction: Vector2=Vector2.from_angle(action.angle)
					draw_line(actor.position,actor.position+direction*310*actor.combat_scale(),Color("cd9aff"),5)
	if common_combat_enabled:
		for attack in melee_strikes:
			var owner: BattleUnit = find_unit(attack.source_battle_id)
			if owner != null:
				var blade: Array[Vector2] = attack.blade(owner.position)
				draw_line(blade[0],blade[1],Color("ffe7a0"),3)
		for event in combat_events:
			if clock.elapsed-float(event.time) > .45: continue
			if event.kind in [&"clash",&"parry_success",&"warrior_parry"]:
				var font: Font=ThemeDB.fallback_font
				draw_string(font,event.point+Vector2(-30,-75),str(event.kind),HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("d7eeff"))
		for wave in combat_waves:
			# Diagnostic pulse only, deliberately subdued; final VFX remains later.
			var radius: float=wave.radius*minf(1,wave.age/wave.duration)
			for i in range(16):
				var a: float=TAU*i/16
				draw_line(wave.origin+Vector2.from_angle(a)*radius,wave.origin+Vector2.from_angle(a+.08)*radius,Color(0.7,0.8,1,.25),2)

func find_unit(id: int) -> BattleUnit:
	for unit in units:
		if unit.battle_id == id: return unit
	return null
func emit_combat_event(kind: StringName, point: Vector2, metadata: Dictionary) -> void:
	combat_event_counts[kind] = int(combat_event_counts.get(kind,0))+1
	if kind == &"ultimate":stats.ultimate(find_actor(String(metadata.get("actor",""))))
	combat_events.append({"kind":kind,"point":point,"metadata":metadata.duplicate(true),"time":clock.elapsed})
	if kind == &"ultimate" and not synergy_tiers.is_empty():
		var caster: BattleUnit=find_actor(String(metadata.get("actor","")))
		if caster!=null:SynergyCatalog.on_ultimate(self,caster)
	if not field_objects.is_empty():FieldObjects.on_event(self,kind,point,metadata)
	if combat_events.size() > 64: combat_events.pop_front()
func spawn_melee_strike(unit: BattleUnit, profile: AttackData, damage: float) -> AttackInstance:
	if finished or clock.is_turning_paused() or not unit.alive or unit.stun_remaining > 0: return null
	physical_serial += 1
	var attack := AttackInstance.new()
	attack.attack_id = physical_serial
	attack.source_battle_id = unit.battle_id
	attack.source_attack_serial = unit.combat.attack_serial
	attack.team = unit.team
	attack.angle = unit.combat.aim_angle
	attack.position = unit.position
	attack.start_position = unit.position
	attack.end_position = unit.position+Vector2.from_angle(attack.angle)*profile.reach
	attack.reach = profile.reach*(unit.combat_scale() if full_characters_enabled else 1)
	attack.cone = profile.cone
	attack.damage = damage
	attack.power = damage
	attack.impulse = profile.impulse
	attack.duration = profile.active
	attack.life = profile.active+PhysicalAttackSystem.GRACE
	attack.hidden_launch = unit.combat.hidden_launch
	melee_strikes.append(attack)
	return attack
func spawn_combat_wave(kind: StringName, point: Vector2, sources: Array, radius: float, stun: float, force: float, excludes: Array) -> CombatWave:
	var wave := CombatWave.new()
	wave.kind = kind
	wave.origin = point
	for id in sources: wave.source_ids.append(int(id))
	for id in excludes: wave.hit_ids[int(id)] = true
	wave.radius = radius
	wave.stun_duration = stun
	wave.force = force
	combat_waves.append(wave)
	if combat_waves.size() > 24: combat_waves.pop_front()
	return wave
func simulate_common(delta: float) -> void:
	ai_step+=1
	if endgame_at>=0:EndgamePhase.advance(self,delta)
	if has_meta("steel_merge"):SteelOrder.advance(self,delta)
	if has_meta("jet_victim"):SynergyCatalog.finish_offering(self)
	if not synergy_tiers.is_empty():SynergyCatalog.tick(self,delta)
	if full_characters_enabled:
		CharacterLifecycle.advance(self,delta)
	var old_stuns: Dictionary = {}
	for unit in units:
		if not unit.alive: continue
		if unit.stun_remaining > 0:
			old_stuns[unit.battle_id] = {"time":unit.stun_remaining,"revision":unit.stun_revision}
			StatusController.interrupt(unit)
		StrategyEffects.advance(unit,delta)
	if full_characters_enabled:zones.advance(self,delta)
	if not card_walls.is_empty():CardWalls.advance(self,delta)
	if not card_zones.is_empty():CardWalls.advance_zones(self,delta)
	for unit in units:
		if not unit.alive: continue
		if unit.stun_remaining > 0:
			unit.velocity = Vector2.ZERO
			unit.combat.cooldown -= delta*(unit.ability.attack_rate(unit) if full_characters_enabled else 1)
			KnockbackController.advance(unit,delta)
			unit.queue_redraw()
			continue
		if full_characters_enabled:
			if unit.unavailable():
				# 강철기사단장 away: its knights still run.
				if unit.state_value("steelHidden")>0:unit.ability.tick(unit,delta)
				continue
			# 검의 왕 stands still until its time comes.
			if unit.synergy_hold_until>clock.elapsed:unit.velocity=Vector2.ZERO;KnockbackController.advance(unit,delta);unit.queue_redraw();continue
			unit.combat.cooldown-=delta*unit.ability.attack_rate(unit)
			unit.ultimate.advance_charge(unit,delta)
			if unit.data.type_id!=5:unit.ability.tick(unit,delta)
			if unit.ability.locked(unit):continue
		if EnemyPlanExecutor.advance(unit,delta):
			KnockbackController.advance(unit,delta);unit.queue_redraw();continue
		# A unit coming back to its decisions (after a stun, a lock, its first step) decides at once.
		var fresh: bool=unit.ai_reached!=ai_step-1
		if fresh:unit.ai_time=0;unit.ai_velocity=Vector2.ZERO
		unit.ai_reached=ai_step;unit.ai_time+=delta
		# Reacting (a parry, dodge, dash or read attack under way) needs every step: those decide on time.
		var urgent: bool=not unit.threat_response.response.is_empty() or not unit.dodge_state.is_empty() or not unit.strategy_dash.is_empty() or unit.evade_remaining>0 or unit.parry_remaining>0
		if fresh or urgent or (ai_step+unit.battle_id)%2==0:
			var think: float=unit.ai_time;unit.ai_time=0
			unit.threat_response.advance(unit)
			unit.target = unit.target_selector.select_target(unit,units)
			if full_characters_enabled:unit.brain.advance(unit,unit.target,think)
			var from: Vector2=unit.position
			unit.movement.advance(unit,think)
			# The move covers the time since the last decision; this step takes its share now and
			# the steps until the next decision coast on the same velocity.
			var moved: Vector2=unit.position-from
			if think>delta*1.001 and moved.length()<AI_JUMP_SPEED*think:
				unit.ai_velocity=moved/think;unit.position=from+unit.ai_velocity*delta
			else:unit.ai_velocity=moved/think if moved.length()<AI_JUMP_SPEED*think else Vector2.ZERO
		elif unit.ai_velocity!=Vector2.ZERO:
			unit.position=MovementController.clamp_position(unit.position+unit.ai_velocity*delta);unit.velocity=unit.ai_velocity
		if full_characters_enabled and unit.target!=null and unit.combat_state==CombatController.State.IDLE and unit.ultimate.cast.is_empty():unit.brain.turn_face(unit,unit.target.position,delta)
		KnockbackController.advance(unit,delta)
		if not unit.alive: continue
		if full_characters_enabled:
			unit.ultimate.advance_action(unit,delta)
		unit.combat.advance(unit,delta,self,not full_characters_enabled)
		if full_characters_enabled and unit.data.type_id==5:unit.ability.tick(unit,delta)
		# Starting an attack is a decision too: made on the unit's deciding steps.
		if unit.ai_reached==ai_step and unit.ai_time==0 and unit.combat.can_start(unit,unit.target): unit.combat.start(unit,unit.target,rng)
		unit.queue_redraw()
	if not field_objects.is_empty():FieldObjects.constrain(self)
	if full_characters_enabled:BindingController.advance(self,delta);ElementEffects.advance(self,delta);ItemEffects.advance(self,delta)
	if full_characters_enabled and not trials.is_empty():TrialEffects.advance(self,delta)
	if not burst_queue.is_empty():load("res://scripts/abilities/giant_slime_ability.gd").flush(self)
	if not spawn_queue.is_empty():_flush_spawns()
	PhysicalAttackSystem.advance(self,delta)
	for wave in combat_waves: wave.advance(self,delta)
	for i in range(combat_waves.size()-1,-1,-1):
		if combat_waves[i].life <= 0: combat_waves.remove_at(i)
	for id in old_stuns:
		var unit: BattleUnit = find_unit(id)
		if unit.alive and unit.stun_revision == old_stuns[id].revision: unit.stun_remaining = maxf(0,old_stuns[id].time-delta)
	if collision_pairs.size() > 150:
		for key in collision_pairs.keys():
			if clock.elapsed-float(collision_pairs[key]) > 1: collision_pairs.erase(key)
	check_outcome()
	queue_redraw()

func find_actor(id: String) -> BattleUnit:
	for u in units:
		if u.actor_id()==id:return u
	return null
func character_death(victim,source) -> void:
	var enemy_kill: bool=is_instance_valid(source) and source.team!=victim.team and not victim.character_specific_state.has("mirrorOf")
	victim.ability.on_death(victim)
	ItemEffects.on_death(victim)
	TrialEffects.on_death(self,victim)
	if enemy_kill:
		source.ability.on_kill(source,victim)
		EquipmentCombatEffects.on_kill(source);ItemEffects.on_kill(source,victim);SynergyCatalog.on_kill(source,victim)
	CharacterLifecycle.on_death(victim)
