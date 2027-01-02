class_name CardFieldView
extends RefCounted
## Strategy cards on the field (drawn in arena space by CombatPresentation):
## - while a unit card is held, the units it can be played on glow and the others are dimmed;
## - 방벽 설치 walls (glowing barriers that flicker as they run out);
## - an enemy strategy badge breaking when a disruption card removes it, and wall hits;
## - passive cards: 전열 정비 shield light on the allies at the start, 원소 공명 solid lines in the
##   element's colour between the allies that share it, 불굴의 의지 a golden crack and "불굴".

static func draw_walls(c: CanvasItem, battle, time: float) -> void:
	# 치유 장판: a green circle with rising crosses, fading out in its last second.
	for z in battle.card_zones:
		var center: Vector2 = z.center;var r: float = float(z.radius);var fade: float = clampf(float(z.life), 0, 1)
		match str(z.get("kind", "heal")):
			"trap":_draw_trap(c, center, r, time);continue
			"meteor":_draw_meteor(c, center, r, 1 - float(z.life) / maxf(.01, float(z.max_life)), time);continue
			"execute":_draw_execute(c, center, float(z.life), float(z.max_life), time);continue
			"gravity_orb":_draw_gravity(c, center, r, fade, time);continue
			"windstorm":continue
		var col: Color = Color("7fe0a0")
		c.draw_circle(center, r, Color(col, .16 * fade));c.draw_arc(center, r, 0, TAU, 48, Color(col, .8 * fade), 2.5,VfxArt.aa)
		c.draw_arc(center, r * (.4 + .6 * fposmod(time * .6, 1)), 0, TAU, 40, Color(col.lightened(.3), .45 * fade * (1 - fposmod(time * .6, 1))), 2, true)
		for k in range(5):
			var rise: float = fposmod(time * .7 + k * .2, 1);var at: Vector2 = center + Vector2.from_angle(k * 1.3) * r * .55 * fposmod(k * .37 + .2, 1) - Vector2(0, 26 * rise)
			var a: float = (1 - rise) * .9 * fade
			c.draw_line(at - Vector2(5, 0), at + Vector2(5, 0), Color(col.lightened(.4), a), 2.5,VfxArt.aa);c.draw_line(at - Vector2(0, 5), at + Vector2(0, 5), Color(col.lightened(.4), a), 2.5,VfxArt.aa)
	for w in battle.card_walls:
		var a: Vector2 = w.a;var b: Vector2 = w.b;var left: float = float(w.life) / maxf(.01, float(w.max_life))
		var flick: float = 1.0 if left > .25 else .55 + .45 * sin(time * 30)
		var col: Color = Color("8fe3ff")
		var n: Vector2 = (b - a).normalized().orthogonal() * StrategyCardTuning.WALL_THICKNESS * .5
		c.draw_colored_polygon(PackedVector2Array([a + n, b + n, b - n, a - n]), Color(col, .28 * flick))
		c.draw_line(a, b, Color(col.lightened(.4), .9 * flick), 3,VfxArt.aa)
		for k in range(1, 6):
			var p: Vector2 = a.lerp(b, k / 6.0)
			c.draw_line(p - n, p + n, Color(col, .5 * flick), 1.5,VfxArt.aa)
		VfxArt.glow(c, Vector2(w.center), Vector2(w.a).distance_to(Vector2(w.b)) * .6, col, .18 * flick)

	# 집중 포화: a red crosshair turning over the marked enemy.
	for team in battle.focus_fire:
		var mark: Dictionary = battle.focus_fire[team]
		var foe = battle.find_actor(String(mark.id))
		if foe == null or not foe.alive or float(mark.until) <= battle.clock.elapsed:continue
		_crosshair(c, foe.position, 34 * foe.combat_scale(), time, Color("ff5a5a"))

## 덫 지대: a dark iron ring with teeth that breathe a little.
static func _draw_trap(c: CanvasItem, at: Vector2, r: float, time: float) -> void:
	var col: Color = Color("e0a060");var pulse: float = .5 + .5 * sin(time * 4)
	c.draw_circle(at, r, Color(0.12, .08, .05, .55));c.draw_arc(at, r, 0, TAU, 32, Color(col, .9), 3, VfxArt.aa)
	for k in range(8):
		var a: float = k * TAU / 8;var d: Vector2 = Vector2.from_angle(a)
		c.draw_primitive(PackedVector2Array([at + d * r, at + d * (r * .45) + d.orthogonal() * 5, at + d * (r * .45) - d.orthogonal() * 5]),PackedColorArray([ Color(col.lightened(.2), .75 + .2 * pulse)]),PackedVector2Array())
	c.draw_circle(at, 5, Color(col, .9))
## 유성 낙하: a red warning circle filling up, the meteor dropping in at the end.
static func _draw_meteor(c: CanvasItem, at: Vector2, r: float, t: float, time: float) -> void:
	var col: Color = Color("ff6a3a")
	c.draw_circle(at, r, Color(col, .12 + .1 * t));c.draw_arc(at, r, 0, TAU, 48, Color(col, .9), 3, VfxArt.aa)
	c.draw_circle(at, r * t, Color(col, .22))
	c.draw_arc(at, r * .35, 0, TAU, 24, Color(col.lightened(.3), .6 + .4 * sin(time * 12)), 2, VfxArt.aa)
	if t > .55:
		var k: float = (t - .55) / .45;var rock: Vector2 = at + Vector2(260, -420) * (1 - k)
		VfxArt.glow(c, rock, 60, Color("ffb050"), .5)
		c.draw_line(rock, rock + Vector2(130, -210) * .6, Color("ffd080", .6), 18, VfxArt.aa)
		c.draw_circle(rock, 26, Color("8a4a2a"));c.draw_circle(rock, 18, Color("ff9a4a"))
## 처형 선고: a red brand over the enemy with a closing countdown ring.
static func _draw_execute(c: CanvasItem, at: Vector2, life: float, max_life: float, time: float) -> void:
	var col: Color = Color("ff3a4a");var top: Vector2 = at + Vector2(0, -70);var left: float = clampf(life / maxf(.01, max_life), 0, 1)
	VfxArt.glow(c, top, 40, col, .35 + .15 * sin(time * 10))
	c.draw_arc(top, 20, -PI * .5, -PI * .5 + TAU * left, 32, Color(col, .95), 4, VfxArt.aa)
	c.draw_line(top + Vector2(-9, -9), top + Vector2(9, 9), Color("ffe0e0"), 4, VfxArt.aa);c.draw_line(top + Vector2(9, -9), top + Vector2(-9, 9), Color("ffe0e0"), 4, VfxArt.aa)
	_crosshair(c, at, 40, time, col)
## 중력 구슬: a violet swirl round a dark orb.
static func _draw_gravity(c: CanvasItem, at: Vector2, r: float, fade: float, time: float) -> void:
	var col: Color = Color("a070ff")
	c.draw_circle(at, r, Color(col, .12 * fade));c.draw_arc(at, r, 0, TAU, 48, Color(col, .7 * fade), 2.5, VfxArt.aa)
	for k in range(4):
		var a0: float = -time * 3 + k * TAU / 4
		var pts := PackedVector2Array()
		for i in range(14):pts.append(at + Vector2.from_angle(a0 + i * .22) * r * (1 - i / 14.0))
		c.draw_polyline(pts, Color(col.lightened(.3), .6 * fade), 3, VfxArt.aa)
	VfxArt.glow(c, at, 50, col, .5 * fade);c.draw_circle(at, 16, Color(0.08, .03, .15, fade));c.draw_arc(at, 16, 0, TAU, 24, Color(col.lightened(.4), fade), 2, VfxArt.aa)
static func _crosshair(c: CanvasItem, at: Vector2, r: float, time: float, col: Color) -> void:
	var spin: float = time * 1.6
	c.draw_arc(at, r, 0, TAU, 32, Color(col, .85), 2.5, VfxArt.aa)
	for k in range(4):
		var d: Vector2 = Vector2.from_angle(spin + k * PI * .5)
		c.draw_line(at + d * (r - 8), at + d * (r + 8), Color(col, .95), 3, VfxArt.aa)

## Held unit card: rings on the units it can be played on, a shade over the others.
static func draw_focus(c: CanvasItem, battle, board, time: float) -> void:
	if board == null or not board.card_focus_on:return
	for u in battle.units:
		if not u.alive:continue
		var r: float = 30 * u.combat_scale()
		if u.actor_id() in board.card_focus_ids:
			var pulse: float = .5 + .5 * sin(time * 6)
			VfxArt.glow(c, u.position, r * 2.2, ArenaUI.GOLD, .3 + .15 * pulse)
			c.draw_arc(u.position, r + 4 + 3 * pulse, 0, TAU, 32, Color(ArenaUI.GOLD, .95), 3,VfxArt.aa)
		else:
			c.draw_circle(u.position, r * 1.2, Color(0, 0, 0, .55))

## Combat events: a strategy badge shatters (disruption), a wall is raised or stops a shot.
static func event(presentation, kind: StringName, point: Vector2, m: Dictionary) -> bool:
	match kind:
		&"plan_broken":
			var tier: StringName = StringName(str(m.get("tier", "normal")))
			var col: Color = {&"normal":Color("8fd0ff"), &"danger":Color("ffb05e"), &"high":Color("ff5a6a")}.get(tier, Color.WHITE)
			var at: Vector2 = point + Vector2(0, -52)
			presentation.particles.burst(at, col, 26, 260, 0, "shard", true)
			presentation.particles.burst(at, Color.WHITE, 10, 160, 0, "spark", true)
			presentation.add_effect("slime_ring", at, col, 46, .5)
			presentation.add_effect("hero_shock", point, col, 70, .45)
			presentation.camera.impact(4, point)
			return true
		&"card_heal_zone":
			presentation.particles.burst(point, Color("b8f5c8"), 22, 180, 0, "spark", true)
			presentation.add_effect("slime_ring", point, Color("7fe0a0"), float(m.get("radius", 110)), .6)
			return true
		&"card_wall":
			presentation.particles.burst(point, Color("8fe3ff"), 22, 200, 0, "spark", true)
			presentation.add_effect("slime_ring", point, Color("8fe3ff"), 70, .5)
			return true
		&"passive_rally":
			presentation.add_effect("slime_ring", point, Color("9fe0ff"), 54, .7)
			presentation.add_effect("shield_hit", point, Color("c8f0ff"), 40)
			presentation.particles.burst(point, Color("c8f0ff"), 10, 120, 0, "spark", true)
			return true
		&"passive_resonance":
			var col: Color = ItemFx.ELEMENT_COLORS.get(str(m.get("element", "")), Color("ffd36b"))
			var points: Array = m.get("points", [])
			for i in range(points.size()):
				var p: Vector2 = points[i];var q: Vector2 = points[(i + 1) % points.size()]
				if points.size() == 2 and i == 1:break
				presentation.item_fx._mark("beam", p, 1.4, {"to": q, "color": col})
				presentation.particles.burst(p, col, 8, 110, 0, "spark", true)
			return true
		&"passive_indomitable":
			presentation.item_fx._mark("card_crack", point, 1.1, {"color": ArenaUI.GOLD})
			presentation.item_fx._mark("text", point, 1.3, {"text": "불굴", "color": ArenaUI.GOLD})
			presentation.add_effect("hero_shock", point, ArenaUI.GOLD, 80, .5)
			presentation.particles.burst(point, Color("ffe08a"), 22, 240, 0, "shard", true)
			presentation.camera.impact(4, point)
			return true
		&"card_focus":
			presentation.add_effect("hero_shock", point, Color("ff5a5a"), 60, .45)
			presentation.particles.burst(point, Color("ff9a9a"), 14, 160, 0, "spark", true)
			return true
		# 아티팩트 마음의 상흔 · 거짓된 평온: a soft violet glow.
		&"artifact_scar":
			presentation.particles.burst(point, Color("c49dff"), 10, 110, 0, "spark", true)
			return true
		&"artifact_peace":
			presentation.particles.burst(point, Color("e8d8ff"), 18, 150, 0, "spark", true)
			return true
		# 십자 팬던트: a warm holy light rising.
		&"artifact_cross":
			presentation.particles.burst(point, Color("fff1b8"), 24, 170, 0, "spark", true)
			return true
		&"card_blood_pact":
			presentation.add_effect("hero_shock", point, Color("d23a4a"), 60, .5)
			presentation.particles.burst(point, Color("ff5a6a"), 22, 200, 0, "shard", true)
			return true
		&"card_trap", &"card_gravity_orb", &"card_meteor", &"card_execute":
			var col2: Color = {&"card_trap":Color("e0a060"), &"card_gravity_orb":Color("a070ff"), &"card_meteor":Color("ff6a3a")}.get(kind, Color("ff3a4a"))
			presentation.add_effect("slime_ring", point, col2, maxf(50, float(m.get("radius", 60))), .5)
			presentation.particles.burst(point, col2.lightened(.3), 14, 160, 0, "spark", true)
			return true
		&"card_countered":
			presentation.item_fx._mark("text", point, 1.3, {"text": "무효", "color": Color("ff8a5a")})
			presentation.add_effect("hero_shock", point, Color("ff8a5a"), 70, .45)
			presentation.particles.burst(point, Color("ffc0a0"), 20, 220, 0, "shard", true)
			return true
		&"card_dice":
			var names: Array = ["보호막", "궁극기", "회복"];var cols: Array = [Color("8fd0ff"), Color("c49dff"), Color("7fe0a0")]
			var faces: Array = m.get("faces", [])
			for i in range(faces.size()):
				var f: int = int(faces[i])
				presentation.item_fx._mark("text", point + Vector2(0, -40 - 30 * i), 1.4, {"text": names[f], "color": cols[f]})
				presentation.particles.burst(point, cols[f], 14, 200, 0, "spark", true)
			presentation.add_effect("slime_ring", point, Color("ffe08a"), 80, .5)
			return true
		&"card_usurp":
			var from: Vector2 = m.get("from", point)
			presentation.item_fx._mark("beam", from, 1.0, {"to": point, "color": Color("ffc34a")})
			presentation.add_effect("hero_shock", point, Color("ffc34a"), 70, .5)
			presentation.particles.burst(from, Color("ffd36b"), 18, 200, 0, "shard", true)
			return true
		&"card_disarm":
			var from: Vector2 = m.get("from", point)
			presentation.item_fx._mark("beam", from, 1.0, {"to": point, "color": Color("ffb05e")})
			presentation.add_effect("hero_shock", point, Color("ffb05e"), 60, .45)
			presentation.particles.burst(from, Color("ffd8a0"), 16, 200, 0, "shard", true)
			return true
		&"card_contagion":
			for p in m.get("points", []):
				presentation.item_fx._mark("beam", point, 1.0, {"to": p, "color": Color("9ad04a")})
				presentation.particles.burst(p, Color("c8f08a"), 10, 160, 0, "spark", true)
			presentation.add_effect("slime_ring", point, Color("9ad04a"), 90, .5)
			return true
		&"card_overload":
			presentation.add_effect("hero_shock", point, Color("c49dff"), 70, .5)
			presentation.particles.burst(point, Color("e0c8ff"), 22, 240, 0, "spark", true)
			return true
		&"card_overload_stun":
			presentation.item_fx._mark("text", point, 1.2, {"text": "과부하", "color": Color("c49dff")})
			presentation.particles.burst(point, Color("c49dff"), 14, 180, 0, "shard", true)
			return true
		&"card_bounty":
			presentation.add_effect("slime_ring", point, ArenaUI.GOLD, 50, .5)
			presentation.particles.burst(point, Color("ffe08a"), 14, 160, 0, "spark", true)
			return true
		&"card_bounty_paid":
			presentation.item_fx._mark("text", point, 1.4, {"text": "+%d G" % int(m.get("gold", 0)), "color": ArenaUI.GOLD})
			presentation.particles.burst(point, Color("ffe08a"), 26, 260, 0, "shard", true)
			return true
		&"card_decoy":
			presentation.add_effect("slime_ring", point, Color("e0b060"), float(m.get("radius", 200)), .6)
			for p in m.get("points", []):presentation.item_fx._mark("beam", p, .8, {"to": point, "color": Color("e0b060")})
			presentation.particles.burst(point, Color("f0d090"), 20, 200, 0, "spark", true)
			return true
		&"card_mimic":
			presentation.add_effect("hero_shock", point, Color("8fd0ff"), 120, .5)
			presentation.particles.burst(point, Color("c8e8ff"), 20, 220, 0, "spark", true)
			return true
		&"passive_echo":
			var src: Vector2 = m.get("from", point)
			presentation.item_fx._mark("beam", src, .8, {"to": point, "color": Color("c49dff")})
			presentation.particles.burst(point, Color("e0c8ff"), 10, 140, 0, "spark", true)
			return true
		&"card_windstorm":
			for p in m.get("points", []):
				presentation.add_effect("slime_ring", p, Color("bff0e0"), 46, .5)
				presentation.particles.burst(p, Color("dffff4"), 12, 260, 0, "spark", true)
			presentation.add_effect("hero_shock", point, Color("9fe8d0"), 320, .6)
			presentation.camera.impact(5, point)
			return true
		&"card_full_heal":
			presentation.add_effect("hero_shock", point, Color("7fe0a0"), 70, .5)
			presentation.add_effect("shield_hit", point, Color("c8f0ff"), 44)
			presentation.particles.burst(point, Color("c8ffd8"), 24, 220, 0, "spark", true)
			return true
		&"card_revive":
			presentation.add_effect("slime_ring", point, Color("ffe08a"), 60, .7)
			presentation.add_effect("hero_shock", point, Color("fff2a3"), 80, .6)
			presentation.particles.burst(point, Color("fff2c0"), 28, 240, 0, "spark", true)
			presentation.item_fx._mark("text", point, 1.3, {"text": "부활", "color": ArenaUI.GOLD})
			return true
		&"card_trap_hit":
			presentation.add_effect("hero_shock", point, Color("e0a060"), 60, .4)
			presentation.particles.burst(point, Color("f0c090"), 18, 220, 0, "shard", true)
			presentation.camera.impact(3, point)
			return true
		&"card_meteor_hit":
			var r2: float = float(m.get("radius", 110))
			presentation.add_effect("hero_shock", point, Color("ff8a3a"), r2 * 1.3, .6)
			presentation.add_effect("slime_ring", point, Color("ffd080"), r2, .5)
			presentation.particles.burst(point, Color("ffb050"), 40, 380, 0, "shard", true)
			presentation.particles.burst(point, Color("ffe0a0"), 24, 260, 0, "spark", true)
			presentation.camera.impact(8, point)
			return true
		&"card_execute_hit":
			presentation.add_effect("hero_shock", point, Color("ff3a4a"), 80, .5)
			presentation.particles.burst(point, Color("ff8a9a"), 26, 300, 0, "shard", true)
			presentation.camera.impact(5, point)
			return true
		&"wall_block":
			presentation.particles.burst(point, Color("dff6ff"), 10, 180, float(m.get("angle", 0)) + PI, "spark", true)
			presentation.add_effect("shield_hit", point, Color("8fe3ff"), 26)
			return true
	return false
