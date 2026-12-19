class_name CardWalls
extends RefCounted
## 방벽 설치: short walls placed by a strategy card. Each stops the enemy projectiles that cross
## it (from the other side's team) until it expires. Walls are battle-local (BattleManager.card_walls).

static func make(center: Vector2, along: Vector2, length: float, life: float, team: int) -> Dictionary:
	var d: Vector2 = along.normalized() * length * .5
	return {"a": center - d, "b": center + d, "center": center, "life": life, "max_life": life, "team": team, "length": length, "hits": 0}

static func advance(battle, dt: float) -> void:
	for w in battle.card_walls.duplicate():
		w.life = float(w.life) - dt
		if float(w.life) <= 0: battle.card_walls.erase(w)

## Card areas: 치유 장판 (every half second each living ally inside heals half its per-second
## share), 덫 지대, 유성 낙하, 처형 선고 and 중력 구슬.
static func advance_zones(battle, dt: float) -> void:
	for z in battle.card_zones.duplicate():
		z.life = float(z.life) - dt;z.tick = float(z.tick) + dt
		match str(z.get("kind", "heal")):
			"heal":
				while float(z.tick) >= .5:
					z.tick = float(z.tick) - .5
					for u in battle.units:
						if u.alive and u.team == int(z.get("team", 0)) and not ItemEffects.card_immune(u) and u.position.distance_to(Vector2(z.center)) <= float(z.radius) + 20 * u.combat_scale():
							StrategyEffects.heal(u, u.max_hp * float(z.rate) * .5)
			"trap":
				# The first enemy to step in: damage and 속박, then the trap is gone.
				for u in foes(battle, z):
					if u.position.distance_to(Vector2(z.center)) <= float(z.radius) + 20 * u.combat_scale():
						strike(battle, z, u)
						u.set_state("rootedUntil", maxf(u.state_value("rootedUntil"), battle.clock.elapsed + float(z.hold)))
						battle.emit_combat_event(&"card_trap_hit", u.position, {})
						z.life = 0.0;break
			"meteor":
				if float(z.life) <= 0:
					for u in foes(battle, z):
						if u.position.distance_to(Vector2(z.center)) <= float(z.radius) + 20 * u.combat_scale():
							strike(battle, z, u);StatusController.stun(u, float(z.stun))
					battle.emit_combat_event(&"card_meteor_hit", Vector2(z.center), {"radius": float(z.radius)})
			"execute":
				var target = battle.find_actor(str(z.actor))
				if target != null and target.alive:z.center = target.position
				if float(z.life) <= 0 and target != null and target.alive:
					strike(battle, z, target);battle.emit_combat_event(&"card_execute_hit", target.position, {})
			"windstorm":
				for u in foes(battle, z):strike(battle, z, u)
			"gravity_orb":
				# Pulls the enemies inside toward the centre, slows them and hurts them every second.
				for u in foes(battle, z):
					var off: Vector2 = Vector2(z.center) - u.position
					if off.length() > float(z.radius) + 20 * u.combat_scale():continue
					u.set_state("slowTime", maxf(u.state_value("slowTime"), .3))
					if off.length() > 12:u.position += off.normalized() * minf(off.length(), StrategyCardTuning.GRAVITY_PULL * dt / maxf(1, u.combat_scale()))
				while float(z.tick) >= 1:
					z.tick = float(z.tick) - 1
					for u in foes(battle, z):
						if u.position.distance_to(Vector2(z.center)) <= float(z.radius) + 20 * u.combat_scale():strike(battle, z, u)
		if float(z.life) <= 0: battle.card_zones.erase(z)
## Living enemies of the card's side.
static func foes(battle, z: Dictionary) -> Array:
	return battle.units.filter(func(u): return u.alive and u.team != int(z.team) and not u.unavailable())
## Card damage: a share of the target's max HP (a smaller share on bosses and mini-bosses), as it is.
static func strike(battle, z: Dictionary, u) -> void:
	var source = battle.find_actor(str(z.source))
	if source == null or not source.alive:
		source = null
		for v in battle.units:
			if v.alive and v.team == int(z.team):source = v;break
	if source == null:return
	var big: bool = u.combat_stats != null and u.combat_stats.rank != &"normal"
	var amount: float = float(z.amount) if z.has("amount") else u.max_hp * float(z.big_pct if big else z.pct)
	battle.damage_resolver.resolve(source, u, amount, {"dmg": StringName("card_" + str(z.kind)), "fixed": true, "plain": true, "critical": false, "transcendent": true, "impulse": 0, "attack_origin": u.position, "visible_hazard": true, "attack_token": "card%s%d" % [str(z.kind), battle.card_zones.find(z)]})

## A projectile that moved from `from` to `to` through a wall of the other team stops on it.
static func blocks(p) -> bool:
	var battle = p.source.battle
	if battle.card_walls.is_empty() or p.kind in ["frogBody", "openingAwl"]: return false
	for w in battle.card_walls:
		if int(w.team) == p.source.team: continue
		if _crosses(p.previous_position, p.position, Vector2(w.a), Vector2(w.b), StrategyCardTuning.WALL_THICKNESS * .5 + p.hit_radius * .5):
			if p.kind == "bladeBoomerang":
				if String(p.metadata.get("phase", "")) == "out":p.position = p.previous_position;ProjectileRules.boomerang_turn(p)
				return false
			w.hits = int(w.hits) + 1
			p.live = false
			if p.attack_instance != null: p.attack_instance.life = 0
			battle.emit_combat_event(&"wall_block", p.position, {"angle": p.velocity.angle()})
			return true
	return false

## The segment p0→p1 passes within `pad` of the wall segment a→b.
static func _crosses(p0: Vector2, p1: Vector2, a: Vector2, b: Vector2, pad: float) -> bool:
	if Geometry2D.segment_intersects_segment(p0, p1, a, b) != null: return true
	var near: Vector2 = Geometry2D.get_closest_point_to_segment(p1, a, b)
	return near.distance_to(p1) <= pad
