class_name RadishFx
extends RefCounted
## 무's 파고들기 in three steps, then 광합성. Its body is hidden meanwhile (AttackVisuals.body_visible)
## and drawn here: it sinks into a growing heap of turned earth; underground a ridge of fresh earth runs
## behind a moving mound with its leaf tips, like a mole; under the spot the mound churns and swells;
## then it jumps out of a crater. While 광합성 lasts a warm column of sunlight falls on it.
## Light, glow and particles only (the clods are in combat_presentation). Observes battle state.
const SOIL := Color("6a4a32")
const DARK := Color("3a2618")
const CRUMB := Color("8a6a4a")
const LEAF := Color("a6d65a")
const LEAF_DARK := Color("5a8a2a")
const SUN := Color("ffd873")
const WARM := Color("fff2c0")

static func draw(c: CanvasItem, battle, parent: Transform2D) -> void:
	var now: float = battle.clock.elapsed
	for u in battle.units:
		if not u.alive or u.data.type_id != CharacterCatalog.RADISH:continue
		var s: float = u.combat_scale();var p: Vector2 = u.position
		c.draw_set_transform_matrix(parent)
		if RadishAbility.under(u):
			var clock: float = u.state_value("mooClock");var arrive: float = u.state_value("mooArrive")
			var from := Vector2(u.state_value("mooFromX"), u.state_value("mooFromY"))
			if clock < RadishAbility.SINK:
				# 1. It digs in: the body sinks as the heap of earth round it grows over it.
				var k: float = clock / RadishAbility.SINK
				if k < .8:CharacterPainter.draw_unit(c, u, parent, 0, {}, Vector2(sin(now * 60) * 3 * s, 34 * k * k * s))
				c.draw_set_transform_matrix(parent)
				_heap(c, p, s, .4 + .6 * k, now)
			else:
				# 2. It runs like a mole: a ridge of fresh earth behind it, fading back to the hole.
				_ridge(c, from, p, s, now)
				VfxArt.glow(c, from + Vector2(0, 4 * s), 30 * s, DARK, .6, .55)
				var churn: float = clampf((clock - arrive) / RadishAbility.CHURN, 0, 1) if arrive > 0 else 0.0
				# 3. Under the spot the mound churns and swells, faster and faster.
				var shake: Vector2 = Vector2(sin(now * 70), cos(now * 53)) * 4 * churn * s
				_mound(c, p + shake, s * (1 + .5 * churn), now, 1 + 2 * churn)
				if churn > 0:VfxArt.glow(c, p, 70 * s * churn, CRUMB, .35 * churn, .5)
		var rise: float = u.state_value("mooRise")
		if rise > 0:
			# It jumps out of a crater and drops back onto the ground.
			var k: float = 1 - rise / RadishAbility.RISE
			VfxArt.glow(c, p + Vector2(0, 8 * s), 56 * s, DARK, .7 * (1 - k * .5), .55)
			CharacterPainter.draw_unit(c, u, parent, 0, {}, Vector2(0, (30 - 30 * k - 46 * sin(k * PI)) * s))
			c.draw_set_transform_matrix(parent)
		var sun: float = u.state_value("mooSun")
		if sun > 0:
			# 광합성: a soft column of sunlight, brightest at its feet, fading in and out.
			var f: float = clampf(minf(RadishAbility.SUN_TIME - sun, sun) / .4, 0, 1)
			for i in range(8):
				var h: float = float(i) / 7.0
				VfxArt.glow(c, p + Vector2(0, -260 * h * s), (60 - 22 * h) * s, SUN, .5 * (1 - h * .6) * f, 1.6)
			VfxArt.glow(c, p, 80 * s * (1 + .06 * sin(now * 5)), Color("ffb84a"), .45 * f, .6)
			VfxArt.glow(c, p, 60 * s, SUN, .6 * f, .6)
			VfxArt.glow(c, p, 30 * s, WARM, .7 * f, .6)
			for i in range(7):
				var ph: float = fmod(now * .45 + i * .143, 1.0);var x: float = (VisualParticles.noise(i * 7.3) - .5) * 70 * s
				VfxArt.glow(c, p + Vector2(x, -220 * s * (1 - ph)), 7 * s, WARM, 1.0 * f * sin(ph * PI))
	c.draw_set_transform_matrix(parent)

## A heap of turned earth (grown = 0..1) with crumbs jiggling on it.
static func _heap(c: CanvasItem, p: Vector2, s: float, grown: float, now: float) -> void:
	VfxArt.glow(c, p + Vector2(0, 10 * s), 64 * s, DARK, .8 * grown, .5)
	VfxArt.glow(c, p + Vector2(0, 12 * s), 46 * s * grown, SOIL, 1.0, .55)
	for i in range(6):
		var a: float = i * TAU / 6 + now * 2;var q: Vector2 = p + Vector2(cos(a) * 30, 10 + sin(a) * 8) * s * grown
		VfxArt.glow(c, q, 9 * s, CRUMB, .9 * grown, .8)

## The mound over it, with its leaf tips poking out (wiggle = how hard it digs).
static func _mound(c: CanvasItem, p: Vector2, s: float, now: float, wiggle: float) -> void:
	VfxArt.glow(c, p + Vector2(0, 10 * s), 72 * s, DARK, .85, .55)
	VfxArt.glow(c, p + Vector2(0, 4 * s), 50 * s, SOIL, 1.0, .62)
	VfxArt.glow(c, p, 30 * s, CRUMB, 1.0, .7)
	VfxArt.glow(c, p + Vector2(-6, -4) * s, 12 * s, Color("a88a6a"), .8, .8)
	var sway: float = sin(now * 18 * wiggle) * .25 * wiggle
	for i in range(3):
		var a: float = -PI * .5 + (i - 1) * .55 + sway
		for j in range(3):
			var tip: Vector2 = p + Vector2(0, -8 * s) + Vector2.from_angle(a) * (8 + 7 * j + 5 * (1 - absf(i - 1))) * s
			VfxArt.glow(c, tip, (12 - 2 * j) * s, LEAF_DARK, .95, .8);VfxArt.glow(c, tip, (8 - j) * s, LEAF, 1.0, .8)

## The ridge of fresh earth along the tunnel, brightest right behind the mound.
static func _ridge(c: CanvasItem, from: Vector2, to: Vector2, s: float, now: float) -> void:
	var length: float = from.distance_to(to);if length < 4:return
	var dir: Vector2 = (to - from) / length;var side: Vector2 = dir.orthogonal()
	var step: float = 14 * s;var n: int = int(length / step)
	for i in range(n + 1):
		var d: float = i * step;var fade: float = clampf(1 - (length - d) / (260 * s), .25, 1)
		var q: Vector2 = from + dir * d + side * (VisualParticles.noise(i * 3.1) - .5) * 6 * s
		VfxArt.glow(c, q + Vector2(0, 4 * s), 24 * s, DARK, .55 * fade, .55)
		VfxArt.glow(c, q, 15 * s, SOIL, .9 * fade, .6)
		if i % 2 == 0:VfxArt.glow(c, q + side * (VisualParticles.noise(i * 5.7) - .5) * 18 * s, 6 * s, CRUMB, .9 * fade, .8)
