class_name SteelFx
extends RefCounted
## 강철 기사단's look (red and gold): the fallen (행동불능) knights, the merge (wave, charge,
## gathering, blast), the thrown sword, the 단장's phantom knights and its phase-3 aura.
## Reads battle state only.
const GOLD := Color("ffc34a")
const PALE := Color("fff0c2")
const RED := Color("e0303c")
const CRIMSON := Color("8a1424")
const DARK := Color("1c1418")

## Rings that follow a big moment a little later: [{at, color, radius, life, wait}].
var echoes: Array = []
## Gold pillars of light rising from a point: [{at, age, life, width}].
var pillars: Array = []
var charge_age: float = 0.0
## 균열대검 sweeps: [{at, angle, reach, cone, age}].
var swings: Array = []
const SWING_LIFE: float = .5
## 강철기사단 target marks: {actor_id: {at, age, travel}}.
var goals: Dictionary = {}

func _echo(at: Vector2, color: Color, radius: float, life: float, wait: float) -> void:
	echoes.append({"at": at, "color": color, "radius": radius, "life": life, "wait": wait})
func _pillar(at: Vector2, width: float, life: float) -> void:
	pillars.append({"at": at, "age": 0.0, "life": life, "width": width})

## Combat events (CombatPresentation calls this for every event; false = not ours).
func event(pres, kind: String, at: Vector2, m: Dictionary) -> bool:
	var particles: VisualParticles = pres.particles
	match kind:
		"knight_swing":
			var a: float = float(m.get("angle", 0))
			pres.add_effect("great_slash", at, GOLD, 125, .3, a)
			particles.burst(at + Vector2.from_angle(a) * 60, RED, 6, 260, a, "ember", false)
		"knight_down":
			pres.add_effect("slime_ring", at, RED, 64, .5);pres.add_effect("hit", at, GOLD, 40, .3)
			particles.burst(at, GOLD, 12, 180, -PI * .5, "shard", true);particles.burst(at, CRIMSON, 10, 90, -PI * .5, "smoke", false)
			pres.camera.impact(5, at)
		"knight_throw":
			var a: float = float(m.get("angle", 0))
			pres.add_effect("hero_shock", at + Vector2.from_angle(a) * 24, GOLD, 70, .25)
			particles.burst(at, GOLD, 12, 340, a, "spark", false);particles.burst(at, RED, 6, 220, a, "ember", false)
		"knight_impale":
			var a: float = float(m.get("angle", 0))
			pres.add_effect("critical", at, PALE, 120, .28, a);pres.effects[-1]["spin_at"] = a
			pres.add_effect("hero_shock", at, RED, 100, .38)
			particles.burst(at, GOLD, 18, 440, a, "spark", true);particles.burst(at, RED, 12, 300, a, "ember", true)
			pres.camera.impact(9, at);pres.impact_pause(60)
		"knight_pull":
			var a: float = float(m.get("angle", 0))
			pres.add_effect("great_slash", at, RED, 120, .38, a + PI);pres.add_effect("slime_ring", at, CRIMSON, 70, .45)
			particles.burst(at, RED, 18, 280, a + PI, "ember", true);particles.burst(at, GOLD, 10, 320, a + PI, "spark", true)
			pres.camera.impact(7, at)
		"knight_sword_back":particles.burst(at, GOLD, 8, 160, -PI * .5, "spark", false)
		"order_wave":
			# 2페이즈 begins: a great gold-and-red wave rolling out from the fallen knights, then more.
			pres.add_effect("ult_flash", at, GOLD, 0, 1.0)
			pres.add_effect("hero_shock", at, GOLD, 620, 1.2);pres.add_effect("hero_shock", at, RED, 460, 1.0)
			pres.add_effect("slime_ring", at, PALE, 400, 1.0);pres.add_effect("ult_impact", at, GOLD, 200, 1.2)
			for i in range(3):_echo(at, RED if i % 2 == 0 else GOLD, 300 + i * 140, .9, .18 + i * .18)
			particles.burst(at, GOLD, 60, 820, 0, "spark", true);particles.burst(at, RED, 40, 600, 0, "ember", true);particles.burst(at, DARK, 40, 420, 0, "smoke", true)
			if pres.use_shader_fx:pres.shader_fx.shock(at, 560, 1.0, GOLD)
			pres.camera.impact(22, at);pres.impact_pause(200);_buzz(120)
			charge_age = 0.0
		"order_gather":
			pres.add_effect("slime_ring", at, GOLD, 150, 1.0);pres.add_effect("hero_shock", at, RED, 220, .8)
			particles.burst(at, GOLD, 30, 240, -PI * .5, "mote", true);particles.burst(at, RED, 20, 200, -PI * .5, "ember", true)
			pres.camera.impact(10, at);_buzz(80)
		"order_merge":
			# The knights become one: a white-gold flash, a pillar of light, a huge blast and waves.
			pres.add_effect("ult_flash", at, PALE, 0, 1.1)
			pres.add_effect("explosion", at, GOLD, 240, .8);pres.add_effect("explosion", at, RED, 170, .7)
			pres.add_effect("hero_shock", at, PALE, 560, 1.1);pres.add_effect("hero_shock", at, RED, 420, 1.0)
			pres.add_effect("slime_ring", at, GOLD, 340, 1.0);pres.add_effect("ult_impact", at, GOLD, 220, 1.3)
			for i in range(4):_echo(at, GOLD if i % 2 == 0 else RED, 260 + i * 150, 1.0, .12 + i * .16)
			_pillar(at, 120, 1.6)
			particles.burst(at, GOLD, 80, 900, 0, "spark", true);particles.burst(at, RED, 60, 760, 0, "ember", true)
			particles.burst(at, PALE, 40, 700, 0, "shard", true);particles.burst(at, DARK, 40, 320, -PI * .5, "smoke", true)
			if pres.use_shader_fx:pres.shader_fx.shock(at, 520, 1.0, GOLD)
			pres.camera.impact(28, at);pres.impact_pause(260);_buzz(220)
		"commander_rise":
			pres.add_effect("hero_shock", at, GOLD, 180, .7);particles.burst(at, PALE, 24, 320, -PI * .5, "spark", true)
		"commander_swing":
			# 균열대검: a huge crescent across the whole reach, embers thrown off its edge.
			var a: float = float(m.get("angle", 0));var reach: float = float(m.get("reach", 200));var cone: float = float(m.get("cone", 1.8))
			swings.append({"at": at, "angle": a, "reach": reach, "cone": cone, "age": 0.0})
			pres.add_effect("great_slash", at, GOLD, reach, .5, a)
			for i in range(7):
				var q: Vector2 = at + Vector2.from_angle(a + (i / 6.0 - .5) * 2 * cone) * reach * .85
				particles.burst(q, RED if i % 2 == 0 else GOLD, 4, 300, a + (i / 6.0 - .5) * 2 * cone, "ember", true)
			var hit: Vector2 = at + Vector2.from_angle(a) * reach * .7
			pres.add_effect("hero_shock", hit, RED, reach * .7, .4);particles.burst(hit, PALE, 14, 460, a, "shard", true)
			pres.camera.impact(14, at);pres.impact_pause(60)
		"commander_vanish":
			if m.has("goal"):goals[int(m.get("actor_id", -1))] = {"at": CharacterPersistence.vector(m.goal), "age": 0.0, "travel": float(m.get("travel", 1.0))}
			pres.add_effect("ult_flash", at, GOLD, 0, .5)
			pres.add_effect("explosion", at, GOLD, 130, .5);pres.add_effect("hero_shock", at, RED, 260, .6)
			particles.burst(at, GOLD, 34, 560, 0, "shard", true);particles.burst(at, RED, 24, 300, 0, "ember", true);particles.burst(at, DARK, 24, 240, 0, "smoke", true)
			pres.camera.impact(13, at);pres.impact_pause(80)
		"phantom_hit":
			var a: float = float(m.get("angle", 0))
			pres.add_effect("critical", at, PALE, 105, .25, a);pres.effects[-1]["spin_at"] = a
			particles.burst(at, GOLD, 14, 380, a, "spark", true);particles.burst(at, RED, 8, 260, a, "ember", false)
			pres.camera.impact(6, at)
		"commander_return":
			goals.erase(int(m.get("actor_id", -1)))
			var r: float = float(m.get("radius", 160))
			pres.add_effect("ult_flash", at, GOLD, 0, .7)
			pres.add_effect("explosion", at, GOLD, r * .85, .6);pres.add_effect("hero_shock", at, RED, r * 1.9, .75);pres.add_effect("slime_ring", at, PALE, r, .6)
			_echo(at, GOLD, r * 1.4, .7, .15);_pillar(at, 70, .9)
			particles.burst(at, GOLD, 44, r * 4, 0, "spark", true);particles.burst(at, RED, 30, r * 4, 0, "ember", true)
			if pres.use_shader_fx:pres.shader_fx.shock(at, r * 1.7, .7, GOLD)
			pres.camera.impact(18, at);pres.impact_pause(130);_buzz(70)
		"commander_steal":particles.burst(at, GOLD, 3, 60, -PI * .5, "heal", false)
		"commander_phase3":
			# 3페이즈: blood-red blast, a pillar, rolling red and gold waves.
			pres.add_effect("ult_flash", at, RED, 0, 1.0)
			pres.add_effect("explosion", at, RED, 240, .8);pres.add_effect("explosion", at, GOLD, 160, .6)
			pres.add_effect("hero_shock", at, RED, 580, 1.1);pres.add_effect("slime_ring", at, GOLD, 340, 1.0);pres.add_effect("ult_impact", at, RED, 200, 1.2)
			for i in range(3):_echo(at, RED if i % 2 == 0 else GOLD, 320 + i * 150, .9, .15 + i * .18)
			_pillar(at, 100, 1.4)
			particles.burst(at, RED, 70, 860, 0, "ember", true);particles.burst(at, GOLD, 40, 700, 0, "spark", true);particles.burst(at, DARK, 40, 320, -PI * .5, "smoke", true)
			if pres.use_shader_fx:pres.shader_fx.shock(at, 500, .9, RED)
			pres.camera.impact(24, at);pres.impact_pause(220);_buzz(160)
		_:return false
	return true

static func _buzz(ms: int) -> void:
	if OS.has_feature("mobile") and GameSettings.vibration:Input.vibrate_handheld(ms)

## Echo rings and pillars come due; during the merge the screen shakes harder and harder and
## the knights shed sparks toward the gathering point.
func advance(pres, battle, dt: float) -> void:
	if dt <= 0:return
	for e in echoes:
		e.wait = float(e.wait) - dt
		if float(e.wait) <= 0:
			pres.add_effect("hero_shock", e.at, e.color, float(e.radius), float(e.life))
			pres.particles.burst(e.at, e.color, 14, float(e.radius) * 2.2, 0, "spark", false)
	echoes = echoes.filter(func(e):return float(e.wait) > 0)
	for p in pillars:p.age = float(p.age) + dt
	for w in swings:w.age = float(w.age) + dt
	swings = swings.filter(func(w):return float(w.age) < SWING_LIFE)
	for id in goals.keys():
		goals[id].age = float(goals[id].age) + dt
		if float(goals[id].age) > float(goals[id].travel) + 1.5:goals.erase(id)
	pillars = pillars.filter(func(p):return float(p.age) < float(p.life))
	if battle == null or not battle.has_meta("steel_merge"):return
	charge_age += dt
	for team in battle.get_meta("steel_merge"):
		var m: Dictionary = battle.get_meta("steel_merge")[team]
		var center: Vector2 = CharacterPersistence.vector(m.center)
		pres.camera.impact(3 + minf(charge_age, 2.2) * 3.0, center)
		if VisualParticles.noise(pres.real_age * 37) < .2:_buzz(25)
		for k in SteelOrder.knights(battle, int(team)):
			if VisualParticles.noise(pres.real_age * 61 + k.battle_id) < .55:
				pres.particles.burst(k.position, GOLD if VisualParticles.noise(pres.real_age * 13 + k.battle_id) < .5 else RED, 1, 180, (center - k.position).angle(), "spark", false)

## World pass (with the units): the merge's dark veil and energy streams, pillars of light, and
## the 단장's phantom knights while it is gone.
func draw_world(c: CanvasItem, battle, time: float) -> void:
	if battle.has_meta("steel_merge"):
		for team in battle.get_meta("steel_merge"):
			var m: Dictionary = battle.get_meta("steel_merge")[team]
			var center: Vector2 = CharacterPersistence.vector(m.center)
			var k: float = clampf(charge_age / 1.2, 0, 1)
			c.draw_rect(Rect2(-400, -400, 2400, 2000), Color(DARK, .32 * k))
			VfxArt.glow(c, center, 90 + 60 * k + 12 * sin(time * 18), GOLD, .35 + .3 * k)
			VfxArt.glow(c, center, 50 + 30 * k, PALE, .4 * k)
			for kn in SteelOrder.knights(battle, int(team)):
				var from: Vector2 = kn.position
				for j in range(3):
					var f: float = fmod(time * 1.6 + j / 3.0 + kn.battle_id * .17, 1.0)
					c.draw_circle(from.lerp(center, f), 5 + 4 * (1 - f), Color(GOLD if j % 2 == 0 else RED, .8 * k))
				c.draw_line(from, center, Color(GOLD, .35 * k), 3, VfxArt.aa)
			for i in range(8):
				var a: float = time * 2.4 + i * TAU / 8
				var r: float = 160 * (1 - fmod(time * .9 + i * .125, 1.0))
				c.draw_line(center + Vector2.from_angle(a) * r, center + Vector2.from_angle(a) * (r + 26), Color(PALE, .7 * k), 3, VfxArt.aa)
	for p in pillars:
		var t: float = float(p.age) / float(p.life);var w: float = float(p.width) * (1 - t * .6)
		var at: Vector2 = p.at;var alpha: float = (1 - t) * (1 - t)
		c.draw_rect(Rect2(at.x - w * .5, at.y - 900, w, 900), Color(GOLD, .35 * alpha))
		c.draw_rect(Rect2(at.x - w * .2, at.y - 900, w * .4, 900), Color(PALE, .6 * alpha))
		VfxArt.glow(c, at, w * 1.4, GOLD, .6 * alpha)
	for w in swings:_draw_swing(c, w)
	for id in goals:
		# Where the knights will meet: a closing gold ring and a red core that swells.
		var g: Dictionary = goals[id];var k: float = clampf(float(g.age) / float(g.travel), 0, 1)
		var at: Vector2 = g.at
		c.draw_circle(at, 150, Color(CRIMSON, .14 + .14 * k))
		c.draw_arc(at, 160 * (1.4 - .4 * k), 0, TAU, 48, Color(GOLD, .5 + .4 * k), 4, VfxArt.aa)
		c.draw_arc(at, 120, time * 3, time * 3 + TAU * .75, 36, Color(RED, .6), 3, VfxArt.aa)
		VfxArt.glow(c, at, 40 + 80 * k, GOLD, .3 + .5 * k)
	for u in battle.units:
		if not u.alive or u.data.type_id != CharacterCatalog.STEEL_COMMANDER or u.state_value("steelHidden") <= 0 or u.state_value("steelSplit") > 0:continue
		var s: float = u.combat_scale()
		var goal: Vector2 = CharacterPersistence.vector(u.character_specific_state.get("phantomGoal", CharacterPersistence.point(u.position)))
		var k: float = clampf(u.state_value("phantomTime") / maxf(.1, u.state_value("phantomTravel", 1.0)), 0, 1)
		var script = u.ability.get_script()
		for r in u.character_specific_state.get("phantoms", []):
			if not r.has("a"):continue
			var p: Vector2 = script.phantom_point(r, goal, k)
			# A tapering red-gold trail along the curve behind each knight.
			var last: Vector2 = p
			for j in range(1, 9):
				var q: Vector2 = script.phantom_point(r, goal, maxf(0, k - j * .03))
				var f: float = 1 - j / 9.0
				c.draw_line(last, q, Color(GOLD if j < 3 else RED, .8 * f), 16 * s * f + 2, VfxArt.aa)
				last = q
			VfxArt.glow(c, p, 52 * s, RED, .5)
			VfxArt.glow(c, p, 30 * s, GOLD, .5)
			UnitIcon.draw(c, Rect2(p - Vector2.ONE * 24 * s, Vector2.ONE * 48 * s), CharacterCatalog.STEEL_KNIGHT, .9)
			c.draw_arc(p, 26 * s, 0, TAU, 24, Color(GOLD, .95), 3, VfxArt.aa)

## 균열대검: a thick crescent that sweeps the whole cone at its reach, then fades.
func _draw_swing(c: CanvasItem, w: Dictionary) -> void:
	var t: float = float(w.age) / SWING_LIFE
	var sweep: float = clampf(t / .35, 0, 1);sweep = 1 - pow(1 - sweep, 3)
	var fade: float = 1.0 if t < .35 else 1 - (t - .35) / .65
	var cone: float = float(w.cone);var a0: float = float(w.angle) - cone;var span: float = 2 * cone * sweep
	var at: Vector2 = w.at;var reach: float = float(w.reach)
	var n: int = 28
	for band in [[.45, 1.0, RED, .4], [.62, 1.0, GOLD, .55], [.82, 1.0, PALE, .7]]:
		var pts := PackedVector2Array()
		for i in range(n + 1):pts.append(at + Vector2.from_angle(a0 + span * i / n) * reach * float(band[1]))
		for i in range(n, -1, -1):
			# Thicker at the leading edge, thin at the tail.
			var lead: float = float(i) / n
			pts.append(at + Vector2.from_angle(a0 + span * i / n) * reach * lerpf(float(band[1]) - .05, float(band[0]), lead))
		if span > .02:c.draw_colored_polygon(pts, Color(band[2], float(band[3]) * fade))
	if span > .02:
		VfxArt.arc(c, at, reach, a0, a0 + span, n, Color(PALE, .9 * fade), 4, VfxArt.aa)
		VfxArt.glow(c, at + Vector2.from_angle(a0 + span) * reach * .85, 40, GOLD, .7 * fade)

## On a unit: a fallen knight (dark, cracked red), its charge glow in the merge, the 단장's aura.
func draw_unit(c: CanvasItem, battle, u, p: Vector2, s: float, time: float) -> void:
	var type: int = u.data.type_id
	if type == CharacterCatalog.STEEL_KNIGHT:
		if u.state_value("steelDown") > 0:
			c.draw_circle(p, 30 * s, Color(DARK, .55))
			for i in range(4):
				var a: float = i * PI * .5 + .4
				c.draw_line(p + Vector2.from_angle(a) * 8 * s, p + Vector2.from_angle(a + .3) * 26 * s, Color(RED, .85), 2, VfxArt.aa)
			if battle.has_meta("steel_merge"):
				var pulse: float = .5 + .5 * sin(time * 16 + u.battle_id)
				VfxArt.glow(c, p, (54 + 18 * pulse) * s, GOLD, .5 + .25 * pulse)
				c.draw_arc(p, (34 + 6 * pulse) * s, 0, TAU, 28, Color(RED, .9), 3, VfxArt.aa)
		elif u.state_value("steelMortal") > 0:
			VfxArt.glow(c, p, 46 * s, RED, .2)
	elif type == CharacterCatalog.STEEL_COMMANDER:
		var pulse: float = .5 + .5 * sin(time * 6)
		var hot: bool = u.state_value("steelPhase3") > 0
		VfxArt.glow(c, p, (70 if not hot else 104) * s, RED if hot else GOLD, (.12 if not hot else .26) + .1 * pulse)
		for i in range(3):
			var a: float = time * (1.2 if not hot else 2.2) + i * TAU / 3
			VfxArt.arc(c, p, (50 + 4 * pulse) * s, a, a + 1.1, 16, Color(RED if hot else GOLD, .85), 3.5 if hot else 2.5, VfxArt.aa)
