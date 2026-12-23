class_name CardFx
extends RefCounted
## How each strategy card looks when it takes effect ("card_fx" events from StrategyCardExecutor):
## a burst at once, then a short aura that follows the unit (or stays on the spot), and the
## 강풍 storm over the whole field. Reads battle state only.
const GOLD := Color("ffd36b")
const GREEN := Color("6fe08a")
const SHIELD := Color("8fd0ff")
const ULT := Color("c49dff")
const RED := Color("ff4a5a")
const STEEL := Color("c8d4e0")
const WIND := Color("dff8f0")
const LEAF := Color("8fd86a")
## Aura life per card (s).
const LIFE = {"mango": 1.4, "big_mango": 1.6, "endless_mango": 1.8, "full_heal": 1.8, "charge": 1.0, "overload": 1.2, "all_in": 1.1, "feast": 1.4,
	"shield": 1.3, "shield_plus": 1.5, "temper_shield": 1.4, "iron": 1.4, "evade": 1.0, "taunt": 1.3, "pressure": 1.1, "slip": 1.4, "disarm": 1.0,
	"seal": 1.3, "disrupt": 1.0, "block": 1.0, "usurp": 1.1, "execute": 1.2, "focus_fire": 1.1, "blood_pact": 1.3, "bounty": 1.3, "contagion": 1.1,
	"chain_command": 1.4, "reuse": 1.3, "counter": 1.4, "mimic": 1.2, "fate_dice": 1.3, "revive": 1.6, "barrier": .9, "heal_zone": 1.2,
	"trap": .9, "meteor": .9, "gravity_orb": 1.2, "decoy": 1.1}
const STORM_TIME: float = 2.6

var auras: Array[Dictionary] = []
var storm: float = -1.0
var storm_seed: float = 0

func event(pres, kind: String, at: Vector2, m: Dictionary) -> bool:
	if kind == "card_revive":
		# 부활: a pillar of light on each unit brought back (CardFieldView draws the rest).
		_aura("revive", int(m.get("actor_id", -1)), at);pres.particles.burst(at, GOLD, 20, 220, -PI * .5, "mote", true)
		return false
	if kind != "card_fx":return false
	var card: String = str(m.get("kind", ""));var battle = pres.battle
	var p: VisualParticles = pres.particles
	var unit = battle.find_unit(int(m.get("actor_id", -1))) if int(m.get("actor_id", -1)) >= 0 else null
	var s: float = unit.combat_scale() if unit != null else 1.0
	var team: int = int(m.get("team", 0))
	var mates: Array = battle.units.filter(func(v):return v.alive and v.team == team)
	_flourish(pres, card, at, s)
	match card:
		"mango", "big_mango", "endless_mango", "full_heal":
			var big: float = {"mango": 1.0, "big_mango": 1.4, "endless_mango": 1.8, "full_heal": 2.0}[card]
			pres.add_effect("hero_shock", at, GOLD, 60 * big * s, .5);pres.add_effect("slime_ring", at, GREEN, 50 * big * s, .6)
			p.burst(at, GREEN, int(14 * big), 170 * big, -PI * .5, "plus", true)
			p.burst(at, GOLD, int(10 * big), 140, -PI * .5, "mote", true)
		"feast":
			for v in mates:
				_aura("mango", v.battle_id, v.position);p.burst(v.position, GREEN, 10, 150, -PI * .5, "plus", true);p.burst(v.position, ULT, 6, 120, -PI * .5, "mote", true)
			return true
		"charge", "overload":
			pres.add_effect("hero_shock", at, ULT, 70 * s, .45)
			p.burst(at, Color("e0c8ff"), 18, 230, 0, "spark", true);p.burst(at, ULT, 12, 130, -PI * .5, "mote", true)
			if card == "overload":pres.camera.impact(4, at)
		"all_in":
			for v in mates:
				_aura("charge", v.battle_id, v.position);p.burst(v.position, Color("e0c8ff"), 12, 200, 0, "spark", true)
			pres.add_effect("hero_shock", at, GOLD, 200, .6);pres.camera.impact(4, at)
			return true
		"shield", "shield_plus", "temper_shield":
			var col: Color = Color("ffb36b") if card == "temper_shield" else SHIELD
			pres.add_effect("shield_hit", at, col, 46 * s);pres.add_effect("slime_ring", at, col, 60 * s, .5)
			p.burst(at, col.lightened(.3), 18, 200, 0, "shard", true)
			if card == "temper_shield":p.burst(at, Color("ff9a3a"), 14, 220, -PI * .5, "ember", true)
		"iron":
			pres.add_effect("shield_hit", at, STEEL, 50 * s);pres.add_effect("hero_shock", at, STEEL, 70 * s, .4)
			p.burst(at, Color("eef4ff"), 16, 240, 0, "shard", true);p.burst(at, Color("fff4dd"), 8, 260, 0, "spark", true);pres.camera.impact(3, at)
		"evade":
			pres.add_effect("slime_ring", at, Color("9fe8ff"), 56 * s, .4)
			p.burst(at, Color("dff8ff"), 16, 260, 0, "spark", true);p.burst(at, Color("cfe6f0"), 6, 60, 0, "smoke", true)
		"taunt":
			pres.add_effect("hero_shock", at, RED, 120 * s, .6);pres.add_effect("slime_ring", at, Color("ff8a6a"), 90 * s, .5)
			p.burst(at, Color("ffb0a0"), 16, 260, 0, "spark", true);pres.camera.impact(4, at)
		"pressure":
			pres.add_effect("hero_shock", at, Color("7a4ab8"), 70 * s, .45)
			p.burst(at, ULT, 20, 260, 0, "shard", true);p.burst(at, Color("2a1840"), 8, 80, 0, "plume", true)
		"slip":
			p.burst(at, Color("ffe08a"), 14, 220, 0, "spark", true);pres.add_effect("slime_ring", at, Color("ffe08a"), 44 * s, .4)
		"disrupt", "block", "seal":
			var col: Color = {"disrupt": ULT, "block": SHIELD, "seal": GOLD}[card]
			pres.add_effect("hero_shock", at, col, 70 * s, .45);p.burst(at + Vector2(0, -50 * s), col.lightened(.3), 14, 200, 0, "spark", true)
		"execute":
			pres.add_effect("hero_shock", at, RED, 90 * s, .5);p.burst(at, Color("ff8a9a"), 16, 240, 0, "shard", true);pres.camera.impact(3, at)
		"bounty":
			p.burst(at + Vector2(0, -40 * s), GOLD, 18, 200, -PI * .5, "shard", true);p.burst(at, Color("fff0b0"), 10, 160, 0, "spark", true)
		"revive":
			return true
		"chain_command", "reuse", "counter":
			var col: Color = {"chain_command": GOLD, "reuse": SHIELD, "counter": Color("ff9a5a")}[card]
			for v in mates:
				_aura(card, v.battle_id, v.position);p.burst(v.position, col, 8, 150, 0, "spark", true)
			if card == "chain_command":
				for i in range(mates.size() - 1):pres.item_fx._mark("beam", mates[i].position, 1.0, {"to": mates[i + 1].position, "color": GOLD})
			pres.add_effect("hero_shock", at, col, 180, .55)
			return true
		"windstorm":
			storm = 0.0;storm_seed = randf() * 100
			pres.camera.impact(9, at);pres.impact_pause(60)
			for i in range(10):
				var q := Vector2(randf() * ArenaMap.side, randf() * ArenaMap.side)
				p.burst(q, WIND, 6, 420, -.25, "spark", true);p.burst(q, LEAF, 3, 300, -.25, "shard", true)
			return true
		"barrier", "heal_zone", "trap", "meteor", "gravity_orb", "decoy":
			var col: Color = {"barrier": Color("8fe3ff"), "heal_zone": GREEN, "trap": Color("e0a060"), "meteor": Color("ff6a3a"), "gravity_orb": Color("a070ff"), "decoy": Color("e0b060")}[card]
			pres.add_effect("hero_shock", at, col, 110, .5)
			if card == "heal_zone":p.burst(at, GREEN, 20, 200, -PI * .5, "plus", true)
			elif card == "gravity_orb":p.burst(at, Color("d0b8ff"), 22, 260, 0, "spark", true)
			else:p.burst(at, col.lightened(.3), 18, 220, 0, "shard", true)
			_aura(card, -1, at)
			return true
	_aura(card, unit.battle_id if unit != null else -1, at)
	return true

func _aura(kind: String, id: int, at: Vector2) -> void:
	if auras.size() > 60:auras.pop_front()
	var g: int = grade(kind)
	auras.append({"kind": kind, "id": id, "p": at, "age": 0.0, "life": float(LIFE.get(kind, 1.0)) * (1 + .2 * g), "g": g})

## 0 일반 · 1 희귀 · 2 영웅 · 3 전설: higher grades play bigger and longer.
static func grade(kind: String) -> int:
	return mini(3, StrategyCardCatalog.rarity_rank(StringName(kind)))

## What the grade adds on top of the card's own look: 희귀 a blue ring and sparks; 영웅 also a
## turning magic circle and a shake; 전설 also a gold light pillar, a field-wide flash and a pause.
func _flourish(pres, card: String, at: Vector2, s: float) -> void:
	var g: int = grade(card)
	if g <= 0:return
	var col: Color = StrategyCardCatalog.color_of(StringName(card))
	var p: VisualParticles = pres.particles
	pres.add_effect("slime_ring", at, col, (60 + 30 * g) * s, .5 + .1 * g)
	p.burst(at, col.lightened(.35), 10 + 8 * g, 200 + 60 * g, 0, "spark", true)
	if g >= 2:
		p.burst(at, col, 10 + 6 * g, 260 + 40 * g, 0, "shard", true)
		pres.camera.impact(2 + 2 * g, at)
	if g >= 3:
		pres.add_effect("hero_shock", at, col, 220, .7)
		p.burst(at, Color("fff2c0"), 26, 200, -PI * .5, "mote", true)
		pres.impact_pause(70)
	if auras.size() > 60:auras.pop_front()
	auras.append({"kind": "flourish", "id": -1, "p": at, "age": 0.0, "life": .9 + .35 * g, "g": g, "col": col, "pillar": card != "windstorm"})

func advance(pres, battle, dt: float) -> void:
	for a in auras:a.age = float(a.age) + dt
	auras = auras.filter(func(a):return float(a.age) < float(a.life))
	if storm >= 0:
		storm += dt
		if storm > STORM_TIME:storm = -1.0
		elif battle != null:
			# Gusts keep throwing leaves and dust across the field.
			var n: float = VisualParticles.noise(pres.real_age * 31 + storm_seed)
			var q := Vector2(-20, n * ArenaMap.side)
			pres.particles.burst(q, LEAF if n > .5 else Color("c8b88a"), 2, 520, -.18, "shard", false)
			pres.particles.burst(q + Vector2(0, 60), WIND, 2, 600, -.18, "spark", false)
	if battle == null:return
	# The shimmer on the units a card is still on: sparks for mangos, motes for the rest.
	for a in auras:
		var u = battle.find_unit(int(a.id)) if int(a.id) >= 0 else null
		if u == null or not u.alive:continue
		a.p = u.position
		if str(a.kind) in ["mango", "big_mango", "endless_mango", "full_heal"] and VisualParticles.noise(pres.real_age * 53 + u.battle_id) > .4:
			pres.particles.burst(u.position + Vector2((VisualParticles.noise(pres.real_age * 17) - .5) * 70, 10), GREEN, 1, 120, -PI * .5, "plus", false)

## Above the units.
func draw(c: CanvasItem, battle, time: float) -> void:
	for a in auras:
		var t: float = float(a.age) / float(a.life);var fade: float = minf(1, (1 - t) * 2.5)
		var u = battle.find_unit(int(a.id)) if int(a.id) >= 0 else null
		var p: Vector2 = u.position if u != null and u.alive else a.p
		var s: float = u.combat_scale() if u != null else 1.0
		if str(a.kind) == "flourish":_draw_flourish(c, a, s, t, fade, time);continue
		_draw_aura(c, str(a.kind), p, s * (1 + .25 * int(a.get("g", 0))), t, fade, time)
	if storm >= 0:_draw_storm(c, time)

func _draw_aura(c: CanvasItem, kind: String, p: Vector2, s: float, t: float, fade: float, time: float) -> void:
	var r: float = 38 * s
	match kind:
		"mango", "big_mango", "endless_mango", "full_heal":
			# Golden light from inside: a warm glow, rays turning, a rising green ring.
			var big: float = {"mango": 1.0, "big_mango": 1.25, "endless_mango": 1.5, "full_heal": 1.6}[kind]
			VfxArt.glow(c, p, r * 5 * big, GOLD, .9 * fade)
			VfxArt.glow(c, p, r * 2.4 * big, Color("fff4c0"), .85 * fade)
			c.draw_circle(p, r * 1.3 * big, Color(Color("ffe68a"), .28 * fade))
			for i in range(10):
				var a: float = time * .9 + i * TAU / 10;var d := Vector2.from_angle(a)
				c.draw_line(p + d * r * 1.0, p + d * r * (2.4 + .5 * sin(time * 5 + i)) * big, Color(Color("ffe68a"), .85 * fade), 6, VfxArt.aa)
			var rise: float = fposmod(t * 2, 1)
			VfxArt.arc(c, p + Vector2(0, (10 - 40 * rise) * s), r * (1.4 - .3 * rise) * big, 0, TAU, 32, Color(GREEN, fade * (1 - rise)), 6, VfxArt.aa)
		"charge", "overload":
			# Energy pulled in: violet rings closing on the unit, crackles around it.
			for k in range(3):
				var q: float = fposmod(t * 2.2 + k / 3.0, 1)
				VfxArt.arc(c, p, r * (2.6 - 2.0 * q), 0, TAU, 32, Color(ULT, .8 * fade * q), 3, VfxArt.aa)
			VfxArt.glow(c, p, r * 2, ULT, .4 * fade)
			for i in range(4):
				var a: float = time * 6 + i * TAU / 4
				VisualShapes.bolt(c, p + Vector2.from_angle(a) * r * .6, p + Vector2.from_angle(a + .5) * r * 1.6, Color("e0c8ff", fade), floor(time * 20) + i, 2)
		"shield", "shield_plus", "temper_shield":
			# A hex bubble swelling up and settling round the unit.
			var col: Color = Color("ffb36b") if kind == "temper_shield" else SHIELD
			var k: float = 1.0 + .35 * (1 - minf(1, t * 3)) + (.12 if kind == "shield_plus" else 0)
			var pts := PackedVector2Array()
			for i in range(7):pts.append(p + Vector2.from_angle(i * TAU / 6 + PI / 6) * r * 1.5 * k)
			c.draw_colored_polygon(pts.slice(0, 6), Color(col, .18 * fade))
			c.draw_polyline(pts, Color(col.lightened(.3), .9 * fade), 3, VfxArt.aa)
			for i in range(6):c.draw_line(p, pts[i], Color(col, .25 * fade), 1.5, VfxArt.aa)
			VfxArt.glow(c, p, r * 2.4 * k, col, .3 * fade)
		"iron":
			# Four steel plates closing round the unit and locking.
			var close: float = 1 - minf(1, t * 2.5)
			for i in range(4):
				var a: float = i * PI * .5 + PI * .25 + close * 1.2;var d := Vector2.from_angle(a);var n := d.orthogonal()
				var q: Vector2 = p + d * r * (1.25 + close * 1.2)
				c.draw_colored_polygon(PackedVector2Array([q + n * r * .55 - d * 6, q + n * r * .55 + d * 6, q - n * r * .55 + d * 6, q - n * r * .55 - d * 6]), Color(STEEL, .85 * fade))
				c.draw_line(q + n * r * .55 + d * 6, q - n * r * .55 + d * 6, Color(1, 1, 1, .8 * fade), 2, VfxArt.aa)
			VfxArt.glow(c, p, r * 2.4, STEEL, .3 * fade)
		"evade":
			# Afterimages and a swirl of wind.
			for k in range(3):
				var a0: float = time * 8 + k * TAU / 3
				VfxArt.arc(c, p, r * (1.2 + .25 * k), a0, a0 + 1.6, 16, Color("bff0ff", .7 * fade), 3, VfxArt.aa)
			for k in range(3):c.draw_circle(p + Vector2(-(k + 1) * 12 * s, 0) * (1 - t), r * .8, Color("9fe8ff", .12 * fade))
		"taunt":
			# Red shouts rolling out and a "!" over the head.
			for k in range(3):
				var q: float = fposmod(t * 2 + k / 3.0, 1)
				VfxArt.arc(c, p, r * (1 + 3 * q), 0, TAU, 40, Color(RED, .8 * fade * (1 - q)), 4, VfxArt.aa)
			_bang(c, p + Vector2(0, -64 * s), RED, fade, time)
		"pressure":
			# A broken violet ring bursting open, the gauge drained.
			var q: float = minf(1, t * 1.6)
			for i in range(6):
				var a: float = i * TAU / 6 + q;VfxArt.arc(c, p, r * (1 + 1.4 * q), a, a + .6, 8, Color(ULT, .85 * fade), 4, VfxArt.aa)
			c.draw_circle(p, r * .9, Color(0.08, .03, .15, .35 * fade))
		"slip":
			# Dizzy stars circling the head.
			for i in range(3):
				var a: float = time * 4 + i * TAU / 3
				VfxArt.star(c, p + Vector2(0, -52 * s) + Vector2(cos(a) * 22, sin(a) * 7) * s, 7, Color("ffe08a"), fade, time + i)
		"disrupt", "block", "seal":
			var col: Color = {"disrupt": ULT, "block": SHIELD, "seal": GOLD}[kind]
			var at: Vector2 = p + Vector2(0, -60 * s)
			VfxArt.glow(c, at, 36, col, .4 * fade)
			if kind == "seal":
				# A golden lock over the plan.
				c.draw_rect(Rect2(at - Vector2(11, 4), Vector2(22, 17)), Color(GOLD, fade));VfxArt.arc(c, at - Vector2(0, 4), 8, PI, TAU, 12, Color(GOLD, fade), 3, VfxArt.aa)
				c.draw_circle(at + Vector2(0, 4), 2.5, Color(0.2, .14, 0, fade))
			else:
				var w: float = 12 * (1.2 - .2 * t)
				c.draw_line(at + Vector2(-w, -w), at + Vector2(w, w), Color(col.lightened(.3), fade), 5, VfxArt.aa);c.draw_line(at + Vector2(w, -w), at + Vector2(-w, w), Color(col.lightened(.3), fade), 5, VfxArt.aa)
		"usurp", "disarm":
			var col: Color = GOLD if kind == "usurp" else Color("ffb05e")
			VfxArt.arc(c, p, r * (1.2 + .8 * t), 0, TAU, 32, Color(col, .8 * fade), 3, VfxArt.aa);VfxArt.glow(c, p, r * 2, col, .25 * fade)
		"execute", "focus_fire":
			var spin: float = time * 2;var rr: float = r * (2.2 - 1.0 * minf(1, t * 2))
			for i in range(4):
				var d := Vector2.from_angle(spin + i * PI * .5);c.draw_line(p + d * rr, p + d * (rr + 14), Color(RED, fade), 4, VfxArt.aa)
			VfxArt.arc(c, p, rr, 0, TAU, 40, Color(RED, .85 * fade), 3, VfxArt.aa)
		"blood_pact":
			VfxArt.glow(c, p, r * 2.6, Color("d23a4a"), .45 * fade)
			for i in range(6):
				var a: float = i * TAU / 6 + time;var drop: Vector2 = p + Vector2.from_angle(a) * r * 1.2 + Vector2(0, 30 * t)
				c.draw_circle(drop, 4, Color("ff3a4a", fade))
		"bounty":
			var at: Vector2 = p + Vector2(0, -66 * s + sin(time * 4) * 3)
			VfxArt.glow(c, at, 30, GOLD, .5 * fade);c.draw_circle(at, 12, Color(GOLD, fade));c.draw_circle(at, 8, Color("fff0b0", fade))
			c.draw_line(at + Vector2(0, -6), at + Vector2(0, 6), Color("8a5a10", fade), 2.5, VfxArt.aa)
		"contagion":
			VfxArt.glow(c, p, r * 2.4, Color("9ad04a"), .35 * fade);VfxArt.arc(c, p, r * (1 + t * 2), 0, TAU, 32, Color("c8f08a", .7 * fade), 3, VfxArt.aa)
		"chain_command", "reuse", "counter":
			var col: Color = {"chain_command": GOLD, "reuse": SHIELD, "counter": Color("ff9a5a")}[kind]
			VfxArt.glow(c, p, r * 2.2, col, .35 * fade)
			var spin: float = time * (3 if kind == "reuse" else 1.5)
			for i in range(2):VfxArt.arc(c, p, r * 1.4, spin + i * PI, spin + i * PI + 2.2, 20, Color(col, .9 * fade), 3, VfxArt.aa)
		"mimic", "fate_dice":
			VfxArt.glow(c, p, r * 2.2, SHIELD if kind == "mimic" else GOLD, .3 * fade)
		"revive":
			# A pillar of light.
			var h: float = 220 * (1 - .3 * t)
			c.draw_rect(Rect2(p + Vector2(-r * .8, -h), Vector2(r * 1.6, h + 10)), Color("fff2a3", .25 * fade))
			c.draw_rect(Rect2(p + Vector2(-r * .35, -h), Vector2(r * .7, h + 10)), Color("fffbe0", .45 * fade))
			VfxArt.glow(c, p, r * 3, GOLD, .45 * fade)
		"barrier", "heal_zone", "trap", "meteor", "gravity_orb", "decoy":
			var col: Color = {"barrier": Color("8fe3ff"), "heal_zone": GREEN, "trap": Color("e0a060"), "meteor": Color("ff6a3a"), "gravity_orb": Color("a070ff"), "decoy": Color("e0b060")}[kind]
			var q: float = minf(1, t * 1.8)
			if kind == "gravity_orb":
				for k in range(3):VfxArt.arc(c, p, 160 * (1 - fposmod(t * 2 + k / 3.0, 1)), 0, TAU, 40, Color(col, .7 * fade), 3, VfxArt.aa)
			else:
				VfxArt.arc(c, p, 40 + 90 * q, 0, TAU, 48, Color(col, .85 * fade * (1 - q * .5)), 4, VfxArt.aa)
				# A pillar of light where it lands.
				c.draw_rect(Rect2(p + Vector2(-10, -160 * (1 - q)), Vector2(20, 160 * (1 - q))), Color(col.lightened(.4), .5 * fade))
			VfxArt.glow(c, p, 90, col, .3 * fade)

func _draw_flourish(c: CanvasItem, a: Dictionary, s: float, t: float, fade: float, time: float) -> void:
	var g: int = int(a.g);var col: Color = a.col;var p: Vector2 = a.p
	var grow: float = minf(1, t * 4)
	# 희귀: a bright ring that opens out.
	VfxArt.arc(c, p, (50 + 40 * g) * s * (.6 + .8 * t), 0, TAU, 48, Color(col.lightened(.3), .9 * fade * (1 - t)), 3 + g, VfxArt.aa)
	if g >= 2:
		# 영웅: a magic circle turning under the unit.
		VfxArt.sigil(c, p, (70 + 25 * g) * s * grow, time * (2 + g), col, .75 * fade)
		VfxArt.arc(c, p, (82 + 25 * g) * s * grow, 0, TAU, 56, Color(col, .7 * fade), 3, VfxArt.aa)
		for i in range(6):
			var an: float = -time * 1.5 + i * TAU / 6
			VfxArt.star(c, p + Vector2.from_angle(an) * (82 + 25 * g) * s * grow, 9, col.lightened(.4), fade, time + i)
	if g >= 3:
		# 전설: a column of gold light from the sky, rays and a flash over the field.
		if bool(a.get("pillar", true)):
			var h: float = 900;var w: float = 46 * s * (1.3 - .5 * t)
			c.draw_rect(Rect2(p + Vector2(-w, -h), Vector2(w * 2, h)), Color(col, .32 * fade))
			c.draw_rect(Rect2(p + Vector2(-w * .4, -h), Vector2(w * .8, h)), Color(1, .97, .85, .6 * fade))
			VfxArt.glow(c, p, 170 * s, col, .7 * fade)
		for i in range(14):
			var an: float = time * .5 + i * TAU / 14;var d := Vector2.from_angle(an)
			c.draw_line(p + d * 60 * s, p + d * (150 + 40 * sin(time * 4 + i)) * s * grow, Color(Color("fff0b0"), .6 * fade), 5, VfxArt.aa)
		if t < .3:c.draw_rect(Rect2(0, 0, ArenaMap.side, ArenaMap.side), Color(col, .22 * (1 - t / .3)))

## 강풍: streaks of wind sweep the whole field, thick at first, then thinning out.
func _draw_storm(c: CanvasItem, time: float) -> void:
	var k: float = storm / STORM_TIME;var fade: float = minf(1, storm * 4) * minf(1, (1 - k) * 2.2)
	var side: float = ArenaMap.side;var dir := Vector2.from_angle(-.18)
	c.draw_rect(Rect2(0, 0, side, side), Color(WIND, .16 * fade))
	# Broad pale bands of air rolling across.
	for i in range(5):
		var n: float = VisualParticles.noise(storm_seed + 50 + i * 4.1)
		var x: float = fposmod(time * 1300 + n * 3000, side + 900) - 450
		VfxArt.glow(c, Vector2(x, n * side), 520, WIND, .4 * fade, .3)
	for i in range(60):
		var n: float = VisualParticles.noise(storm_seed + i * 7.3)
		var y: float = fposmod(n * side + i * 23, side);var len: float = 90 + 160 * VisualParticles.noise(storm_seed + i * 3.1)
		var x: float = fposmod(time * (900 + 600 * n) + n * 2000, side + len * 2) - len
		var from := Vector2(x, y);var to: Vector2 = from + dir * len
		c.draw_line(from, to, Color(WIND, (.55 + .4 * n) * fade), 3 + 5 * n, VfxArt.aa)
		c.draw_line(from.lerp(to, .4), to, Color(1, 1, 1, .7 * fade), 1.5 + 2 * n, VfxArt.aa)
		if i % 4 == 0:
			# A curl at the head of some gusts.
			VfxArt.arc(c, to + Vector2(0, -14), 16 + 12 * n, -PI * .5, PI * 1.1, 14, Color(WIND, .85 * fade), 4, VfxArt.aa)
	for i in range(26):
		var n: float = VisualParticles.noise(storm_seed + 91 + i * 5.7)
		var q := Vector2(fposmod(time * (700 + 400 * n) + n * 1500, side + 40) - 20, fposmod(n * side * 1.7 + sin(time * 3 + i) * 30, side))
		var a: float = time * 9 + i;var d := Vector2.from_angle(a) * 11;var nn := d.orthogonal() * .45
		c.draw_colored_polygon(PackedVector2Array([q + d, q + nn, q - d, q - nn]), Color(LEAF, .85 * fade))

func _bang(c: CanvasItem, at: Vector2, col: Color, fade: float, time: float) -> void:
	var bob: float = sin(time * 10) * 2
	VfxArt.glow(c, at, 24, col, .45 * fade)
	c.draw_rect(Rect2(at + Vector2(-3.5, -14 + bob), Vector2(7, 16)), Color(col, fade))
	c.draw_circle(at + Vector2(0, 8 + bob), 4, Color(col, fade))
