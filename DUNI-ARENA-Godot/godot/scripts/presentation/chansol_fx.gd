class_name ChansolFx
extends RefCounted
## 찬 솔's 강림 while it is in the air (its body is hidden then: AttackVisuals.body_visible):
## it shoots up out of sight on a trail of fire; MARK s before the fall a glow of heat gathers on
## the landing spot with embers drawn into it; then it plummets in a streak of flame. Light, glow
## and particles only. Observes battle state, never writes it.
const UP: float = 720
const FIRE := Color("ff6a2a")
const HEAT := Color("ffb347")
const CORE := Color("fff0c8")

static func draw(c: CanvasItem, battle, parent: Transform2D) -> void:
	for u in battle.units:
		if u.alive and u.data.type_id == CharacterCatalog.CHANSOL and not u.ultimate.cast.is_empty():
			c.draw_set_transform_matrix(parent);_gather(c, u, battle.clock.elapsed)
		if not u.alive or u.data.type_id != CharacterCatalog.CHANSOL or u.state_value("solAway") <= 0:continue
		var clock: float = u.state_value("solClock");var s: float = u.combat_scale()
		c.draw_set_transform_matrix(parent)
		if clock < ChansolAbility.RISE:
			# The leap: up and out of sight, a flame trail left below it.
			var k: float = clock / ChansolAbility.RISE;var h: float = UP * k * k
			_trail(c, u.position + Vector2(0, -h), minf(h, 220.0), s, 1 - k * .5)
			CharacterPainter.draw_unit(c, u, parent, 0, {}, Vector2(0, -h))
		if u.character_specific_state.has("solX"):
			# The landing spot heats up: a soft glow that grows and brightens, embers drawn in.
			var left: float = ChansolAbility.total() - clock;var k: float = clampf(1 - left / (ChansolAbility.MARK + ChansolAbility.FALL), 0, 1)
			var r: float = ChansolAbility.BLAST_RADIUS * s;var p: Vector2 = u.position
			VfxArt.glow(c, p, r * (.8 + .5 * k), Color(.1, .03, 0), .45 + .3 * k, .55)
			VfxArt.glow(c, p, r * (.9 + .5 * k), FIRE, .45 + .45 * k, .55)
			VfxArt.glow(c, p, r * .55 * (.5 + k), HEAT, .5 + .5 * k, .55)
			VfxArt.glow(c, p, r * .25 * (.3 + k), CORE, .4 + .5 * k, .55)
			for i in range(10):
				var a: float = i * 2.399 + clock * 2;var d: float = r * (1 - fmod(clock * 1.6 + i * .13, 1.0)) * .9
				VfxArt.glow(c, p + Vector2(cos(a) * d, sin(a) * d * .45), 7 * s, HEAT, .7 * k)
			if clock >= ChansolAbility.AWAY:
				# The fall: very fast, wrapped in flame.
				var f: float = clampf((clock - ChansolAbility.AWAY) / ChansolAbility.FALL, 0, 1);var h: float = UP * pow(1 - f, 2)
				_trail(c, p + Vector2(0, -h), 260, s, 1.0)
				CharacterPainter.draw_unit(c, u, parent, 0, {}, Vector2(0, -h))
				c.draw_set_transform_matrix(parent)
				VfxArt.glow(c, p + Vector2(0, -h), 46 * s, CORE, .55)
		c.draw_set_transform_matrix(parent)

## A column of fire glow above `at` (the unit), `length` long.
static func _trail(c: CanvasItem, at: Vector2, length: float, s: float, alpha: float) -> void:
	for i in range(9):
		var k: float = float(i) / 8.0
		VfxArt.glow(c, at + Vector2(0, -length * k), (34 - 18 * k) * s, FIRE, .5 * (1 - k) * alpha, 1.6)
	VfxArt.glow(c, at, 40 * s, HEAT, .6 * alpha)

## 화염구 being cast: flames swirl in fast to its hand and a burning ball swells there.
static func _gather(c: CanvasItem, u, now: float) -> void:
	var cast: Dictionary = u.ultimate.cast;var k: float = clampf(float(cast.t) / maxf(.01, float(cast.duration)), 0, 1)
	var s: float = u.combat_scale();var p: Vector2 = u.position + Vector2.from_angle(float(cast.angle)) * 36 * s
	for i in range(14):
		var ph: float = fmod(k * 2.2 + i * .071, 1.0);var a: float = i * 2.399 + now * 6
		var q: Vector2 = p + Vector2.from_angle(a + ph * 2.5) * (110 * s * (1 - ph))
		VfxArt.glow(c, q, (9 + 6 * ph) * s, HEAT if i % 2 == 0 else FIRE, .8 * ph * (.4 + .6 * k))
	var r: float = (10 + 30 * k) * s * (1 + .12 * sin(now * 40))
	VfxArt.glow(c, p, r * 2.4, FIRE, .35 + .35 * k)
	VfxArt.glow(c, p, r * 1.3, Color("ff8a2a"), .7)
	VfxArt.glow(c, p, r * .7, HEAT, .9);VfxArt.glow(c, p, r * .35, CORE, 1)
