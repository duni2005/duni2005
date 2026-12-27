class_name HunterFx
extends RefCounted
## 검은 사냥꾼's look: the 사냥 표식 reticle, the laser sight and muzzle flash of its revolver, the
## reload cylinder, the 압도 aura and the lingering black 연막. Reads battle state only.
const RED := Color("ff3d4f")
const EMBER := Color("ff6a4a")
const SHADOW := Color("1a0c1c")
## 검은달: the black moon's violet-black and its pale rim.
const MOON := Color("7a3cff")
const MOON_RIM := Color("e8d8ff")
const SMOKE_TIME: float = 8.0
const MOON_WARN_LIFE: float = .35

var clouds: Array[Dictionary] = []
var clock: Dictionary = {}

static func hunter(u) -> bool:return u != null and u.data.type_id == CharacterCatalog.BLACK_HUNTER

## Combat events (CombatPresentation calls this for every event; false = not ours).
func event(pres, kind: String, at: Vector2, m: Dictionary) -> bool:
	var particles: VisualParticles = pres.particles
	match kind:
		"hunter_shot":
			var a: float = float(m.get("angle", 0));var dir := Vector2.from_angle(a)
			# Muzzle blast: a white star flash, a red shock ring and a cone of sparks and smoke.
			pres.add_effect("hit", at + dir * 14, Color("ffd6a0"), 40, .16, a);pres.effects[-1]["spin_at"] = a
			pres.add_effect("slime_ring", at, Color("ffe0a0"), 44, .22)
			pres.add_effect("hero_shock", at + dir * 20, RED, 70, .26)
			particles.burst(at, Color("ffd27a"), 14, 520, a, "spark", false)
			particles.burst(at + dir * 20, RED, 6, 380, a, "ember", false)
			particles.burst(at, Color("4a3a40"), 8, 110, a, "smoke", false)
			# A brass casing kicked out to the side.
			particles.burst(at - dir * 18, Color("e8b04a"), 1, 160, a - PI * .6, "shard", false)
			if m.get("moon", false):
				# 검은달 round: a far bigger blast in violet-black.
				pres.add_effect("hit", at + dir * 20, MOON_RIM, 70, .2, a);pres.effects[-1]["spin_at"] = a
				pres.add_effect("hero_shock", at + dir * 30, MOON, 110, .3);pres.add_effect("slime_ring", at, MOON_RIM, 70, .28)
				particles.burst(at, MOON, 16, 620, a, "spark", false);particles.burst(at, SHADOW, 10, 160, a, "smoke", false)
				pres.camera.impact(7, at)
			else:pres.camera.impact(4.5, at)
		"hunter_reload":
			pres.add_effect("slime_ring", at, Color("ffcf6e"), 64, .5);pres.add_effect("hero_shock", at, Color("e8b04a"), 50, .35)
			particles.burst(at, Color("e8b04a"), 12, 220, -PI * .5, "shard", true)
		"hunter_stab":
			var a: float = float(m.get("angle", 0))
			# Dagger: a fast silver crescent with a red edge.
			pres.add_effect("great_slash", at, Color("ff6a7a"), 90, .28, a)
			pres.add_effect("hero_shock", at + Vector2.from_angle(a) * 40, Color("e8e8f4"), 64, .22)
			particles.burst(at + Vector2.from_angle(a) * 44, Color("f4f4ff"), 12, 360, a, "spark", false)
			particles.burst(at + Vector2.from_angle(a) * 44, RED, 8, 240, a, "ember", false)
			pres.camera.impact(3, at)
		"hunter_mark":
			pres.add_effect("slime_ring", at, RED, 70, .6);pres.add_effect("hero_shock", at, RED, 96, .45)
			particles.burst(at, RED, 18, 220, 0, "spark", false)
		"hunter_overwhelm":
			# 사냥감 압도: a black-red blast, spikes of shadow, a second ring rolling out and a red flash.
			pres.add_effect("ult_flash", at, RED, 200, .6)
			pres.add_effect("hero_shock", at, RED, 340, .8);pres.add_effect("slime_ring", at, Color("ff8a7a"), 230, .7)
			pres.add_effect("slime_ring", at, Color("1a0c1c"), 140, .9)
			pres.add_effect("dark_spikes", at, Color("ff5a6a"), 110, 1.1);pres.effects[-1]["seed"] = randf() * 100;pres.effects[-1]["tint"] = RED
			particles.burst(at, SHADOW, 44, 320, -PI * .5, "smoke", true);particles.burst(at, EMBER, 50, 560, 0, "ember", true)
			particles.burst(at, RED, 28, 380, -PI * .5, "mote", true);particles.burst(at, Color("ffd6c4"), 20, 620, 0, "spark", true)
			if pres.use_shader_fx:pres.shader_fx.shock(at, 260, .6, RED)
			var prey: Vector2 = CharacterPersistence.vector(m.get("prey", {}), Vector2.INF)
			if prey.is_finite():
				pres.add_effect("bounty_tracer", at, RED, 0, .45);pres.effects[-1]["to"] = prey
				pres.add_effect("hero_shock", prey, RED, 130, .6);pres.add_effect("slime_ring", prey, RED, 90, .6)
				particles.burst(prey, RED, 24, 300, 0, "spark", true)
			pres.camera.impact(13, at);pres.impact_pause(100)
		"hunter_daggers":
			var a: float = float(m.get("angle", 0))
			pres.add_effect("hero_shock", at, Color("e8e8f4"), 70, .3)
			for k in range(-2, 3):particles.burst(at + Vector2.from_angle(a + k * .3) * 30, Color("f4f4ff"), 3, 320, a + k * .3, "spark", false)
			pres.camera.impact(4, at)
		"black_moon":
			# 검은달: a huge black wave rolling out from the hunter, a violet flash and a stop.
			pres.add_effect("ult_flash", at, MOON, 0, .9)
			pres.add_effect("hero_shock", at, SHADOW, 520, 1.0);pres.add_effect("hero_shock", at, MOON, 420, .85)
			pres.add_effect("slime_ring", at, MOON_RIM, 360, .8);pres.add_effect("slime_ring", at, SHADOW, 220, 1.1)
			pres.add_effect("dark_spikes", at, MOON, 130, 1.3);pres.effects[-1]["seed"] = randf() * 100;pres.effects[-1]["tint"] = MOON
			particles.burst(at, SHADOW, 60, 520, 0, "smoke", true);particles.burst(at, MOON, 44, 700, 0, "mote", true)
			particles.burst(at, MOON_RIM, 26, 820, 0, "spark", true)
			if pres.use_shader_fx:pres.shader_fx.shock(at, 480, .8, MOON)
			pres.camera.impact(18, at);pres.impact_pause(180)
		"moon_dash":
			var to: Vector2 = CharacterPersistence.vector(m.get("to", {}), at)
			pres.add_effect("bounty_tracer", at, MOON, 0, .4);pres.effects[-1]["to"] = to
			pres.add_effect("hero_shock", at, MOON, 80, .3);particles.burst(at, SHADOW, 14, 200, (to - at).angle() + PI, "smoke", true)
		"moon_slash":
			# 처형 참격: a giant black-violet crescent with a white cut line.
			var a: float = float(m.get("angle", 0))
			pres.add_effect("great_slash", at, MOON, 170, .5, a)
			pres.add_effect("great_slash", at, MOON_RIM, 130, .35, a + .4)
			pres.add_effect("critical", at, MOON_RIM, 120, .3, a);pres.effects[-1]["spin_at"] = a
			pres.add_effect("hero_shock", at, MOON, 180, .5)
			particles.burst(at, MOON_RIM, 26, 600, a, "spark", true);particles.burst(at, RED, 18, 420, a, "ember", true);particles.burst(at, SHADOW, 20, 220, 0, "smoke", true)
			pres.camera.impact(14, at);pres.impact_pause(130)
		"moon_spike_warn":
			var r: float = float(m.get("radius", 58))
			pres.add_effect("slime_ring", at, MOON, r, MOON_WARN_LIFE)
			particles.burst(at, SHADOW, 6, 60, -PI * .5, "plume", false)
		"moon_spike":
			var r: float = float(m.get("radius", 58))
			pres.add_effect("dark_spikes", at, MOON, r * 1.1, .8);pres.effects[-1]["seed"] = randf() * 100;pres.effects[-1]["tint"] = MOON
			pres.add_effect("hero_shock", at, MOON, r * 1.6, .35)
			particles.burst(at, SHADOW, 12, r * 3, -PI * .5, "smoke", false);particles.burst(at, MOON_RIM, 8, r * 4, -PI * .5, "spark", false)
			pres.camera.impact(3, at)
		"smoke_bomb":
			if not m.get("hunter", false):return false
			var r: float = float(m.get("radius", 130))
			pres.add_effect("explosion", at, Color("3a2a44"), r * .6, .4);pres.add_effect("slime_ring", at, Color("8a6aa8"), r, .6)
			particles.burst(at, SHADOW, 36, r * 1.6, 0, "smoke", true);particles.burst(at, Color("6a4a8a"), 16, r * 1.2, 0, "smoke", true)
			particles.burst(at, Color("c9a6ff"), 10, r * 2, 0, "spark", true);pres.camera.impact(6, at)
			clouds.append({"p": at, "r": r, "age": 0.0})
		_:return false
	return true

## Lingering effects: the smoke clouds, the 압도 embers, a red glint over the mark.
func advance(pres, battle, dt: float) -> void:
	for c in clouds:c.age = float(c.age) + dt
	clouds = clouds.filter(func(c):return float(c.age) < SMOKE_TIME)
	if dt <= 0 or battle == null:return
	var particles: VisualParticles = pres.particles
	for c in clouds:
		var t: float = float(clock.get("cloud", 0.0)) + dt
		while t >= .12:
			t -= .12;var n: float = VisualParticles.noise(pres.real_age * 37 + float(c.r))
			particles.burst(c.p + Vector2.from_angle(n * TAU) * float(c.r) * n, SHADOW if n < .6 else Color("4a3458"), 1, 30, -PI * .5, "plume", false)
		clock["cloud"] = t
	for u in battle.units:
		if not u.alive or not hunter(u):continue
		var s: float = u.combat_scale()
		if u.state_value("overwhelmTime") > 0:
			var t: float = float(clock.get(u.battle_id, 0.0)) + dt
			while t >= .05:
				t -= .05;var n: float = VisualParticles.noise(pres.real_age * 71 + u.battle_id)
				particles.burst(u.position + Vector2((n - .5) * 40 * s, 12 * s), EMBER if n > .4 else RED, 1, 90 * s, -PI * .5, "ember", false)
				if n < .25:particles.burst(u.position + Vector2((n - .12) * 80 * s, 6 * s), SHADOW, 1, 40 * s, -PI * .5, "plume", false)
			clock[u.battle_id] = t

## Under the units: the black smoke clouds.
func draw_ground(c: CanvasItem, time: float) -> void:
	for cl in clouds:
		var k: float = float(cl.age) / SMOKE_TIME;var fade: float = minf(1, (1 - k) * 3) * minf(1, float(cl.age) * 4)
		var r: float = float(cl.r)
		for i in range(7):
			var a: float = i * TAU / 7 + time * .15 * (1 if i % 2 == 0 else -1)
			VfxArt.glow(c, cl.p + Vector2.from_angle(a) * r * .45, r * (.75 + .08 * sin(time * 1.3 + i)), SHADOW, .45 * fade)
		VfxArt.glow(c, cl.p, r * 1.1, SHADOW, .6 * fade)
		c.draw_arc(cl.p, r, 0, TAU, 48, Color("6a4a8a", .35 * fade), 2, VfxArt.aa)

## On a unit: the mark (on its prey), and the hunter's own state.
func draw_unit(c: CanvasItem, battle, u, p: Vector2, s: float, time: float) -> void:
	if u.state_value("huntedTime") > 0:_reticle(c, battle, u, p, s, time)
	if not hunter(u):return
	var overwhelm: bool = u.state_value("overwhelmTime") > 0
	if overwhelm:
		var pulse: float = .5 + .5 * sin(time * 6)
		VfxArt.glow(c, p, 100 * s, RED, .3 + .12 * pulse)
		c.draw_circle(p + Vector2(0, 10 * s), 44 * s, Color(SHADOW, .5))
		for i in range(3):
			var a: float = time * 2.2 + i * TAU / 3
			VfxArt.arc(c, p, (46 + 5 * pulse) * s, a, a + 1.2, 16, Color(RED, .9), 4, VfxArt.aa)
			VfxArt.arc(c, p, (60 + 4 * pulse) * s, -a, -a + .7, 12, Color("ff8a7a", .6), 2.5, VfxArt.aa)
		# The time left, a thin red ring.
		var left: float = clampf(u.state_value("overwhelmTime") / 10.0, 0, 1)
		VfxArt.arc(c, p, 48 * s, -PI * .5, -PI * .5 + TAU * left, 40, Color("ff8a7a", .7), 2, VfxArt.aa)
	# 검은달: a black-violet aura and a black moon over its head.
	if u.state_value("blackMoon") > 0:
		var pulse: float = .5 + .5 * sin(time * 4)
		VfxArt.glow(c, p, 110 * s, MOON, .22 + .08 * pulse)
		for i in range(4):
			var a: float = -time * 1.6 + i * TAU / 4
			VfxArt.arc(c, p, (54 + 4 * pulse) * s, a, a + .9, 14, Color(MOON, .85), 3.5, VfxArt.aa)
		var moon_at: Vector2 = p + Vector2(0, -96 * s + sin(time * 2) * 3)
		VfxArt.glow(c, moon_at, 34 * s, MOON, .5)
		c.draw_circle(moon_at, 14 * s, MOON_RIM);c.draw_circle(moon_at, 13 * s, Color("0d0612"))
		c.draw_circle(moon_at + Vector2(5, -3) * s, 11 * s, Color(MOON, .35))
		VfxArt.arc(c, moon_at, 14 * s, PI * .3, PI * 1.3, 16, Color(MOON_RIM, .9), 2, VfxArt.aa)
	# Laser sight while it takes aim with the revolver.
	var aiming: bool = u.combat_state == CombatController.State.WINDUP and u.combat.active_profile != null and u.combat.active_profile.kind == AttackData.Kind.PROJECTILE
	if aiming:
		var dir := Vector2.from_angle(u.combat.aim_angle);var from: Vector2 = p + dir * 30 * s
		var reach: float = u.data.attack_range * 1.1 * s
		c.draw_line(from, from + dir * reach, Color(RED, .3), 5, VfxArt.aa)
		c.draw_line(from, from + dir * reach, Color(RED, .75), 2, VfxArt.aa)
		VfxArt.glow(c, from + dir * reach, 12, RED, .6);c.draw_circle(from + dir * reach, 4, Color("ffd6c4"))
	# Reloading: a cylinder over the head, its chambers filling.
	var reload: float = u.state_value("reloadRemaining")
	var at: Vector2 = p + Vector2(0, -70 * s)
	if reload > 0:
		var filled: int = int(floor((1 - reload / 8.0) * 6))
		var spin: float = time * 1.5
		c.draw_circle(at, 13, Color(SHADOW, .85));VfxArt.arc(c, at, 13, 0, TAU, 24, Color("c9b07a", .9), 2, VfxArt.aa)
		for i in range(6):
			var q: Vector2 = at + Vector2.from_angle(spin + i * TAU / 6) * 8
			c.draw_circle(q, 3, Color("e8b04a") if i < filled else Color("3a2a30"))
	else:
		# Loaded: the shots left, small brass pips.
		var ammo: int = int(u.state_value("ammo"))
		for i in range(ammo):c.draw_circle(at + Vector2((i - 2.5) * 7, 6), 2.4, Color("e8b04a"))

func _reticle(c: CanvasItem, battle, u, p: Vector2, s: float, time: float) -> void:
	var over: bool = battle.units.any(func(h):return h.alive and hunter(h) and h.state_value("overwhelmTime") > 0 and int(h.character_specific_state.get("huntMark", -1)) == u.battle_id)
	var pulse: float = .5 + .5 * sin(time * (8 if over else 4))
	var r: float = (30 + 3 * pulse) * s * (1.15 if over else 1.0);var spin: float = time * (1.6 if over else .8)
	var col: Color = Color(RED, .7 + .3 * pulse)
	for i in range(4):
		var a: float = spin + i * PI * .5
		VfxArt.arc(c, p, r, a - .45, a + .45, 10, col, 3 if over else 2, VfxArt.aa)
		var d := Vector2.from_angle(a + PI * .25)
		c.draw_line(p + d * (r - 8 * s), p + d * (r + 6 * s), col, 2.5, VfxArt.aa)
	c.draw_circle(p, 3 * s, col)
	# A red mark over the head: a sharp diamond with a glint.
	var top: Vector2 = p + Vector2(0, -62 * s + sin(time * 3) * 2)
	var w: float = 7 * s;var h: float = 10 * s
	c.draw_colored_polygon(PackedVector2Array([top + Vector2(0, -h), top + Vector2(w, 0), top + Vector2(0, h), top + Vector2(-w, 0)]), col)
	c.draw_primitive(PackedVector2Array([top + Vector2(0, -h * .6), top + Vector2(w * .4, 0), top + Vector2(0, h * .2)]),PackedColorArray([ Color(1, .9, .9, .8)]),PackedVector2Array())
	if over:VfxArt.glow(c, p, 50 * s, RED, .2 + .12 * pulse)
