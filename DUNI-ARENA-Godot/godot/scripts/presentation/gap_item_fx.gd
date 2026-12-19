class_name GapItemFx
extends RefCounted
## Looks of the GapItems effects, drawn with the unit (p: body centre, s: scale). Growth items show
## how far they have grown: dust, glowing pips, afterimages.

static func draw_unit(fx, c: CanvasItem, u, p: Vector2, s: float) -> void:
	var host = fx.host;var t: float = host.real_age;var now: float = host.battle.clock.elapsed
	var stats: UnitCombatStats = u.combat_stats
	if u.state_value("manaWardUntil") > now:
		VfxArt.arc(c, p, 34 * s, 0, TAU, 32, Color("8fb8ff", .55 + .25 * sin(t * 6)), 3, VfxArt.aa);VfxArt.glow(c, p, 40 * s, Color("6a8cff"), .18)
	if u.state_value("armorBreakUntil") > now and u.state_value("armorBreak") > 0:
		for k in range(int(u.state_value("armorBreak"))):
			var a: float = -PI * .5 + (k - 2) * .35;var q: Vector2 = p + Vector2.from_angle(a) * 30 * s
			c.draw_line(q, q + Vector2.from_angle(a + .8) * 7 * s, Color("ff8f6b", .9), 2, VfxArt.aa)
	if stats == null or stats.effects.is_empty():return
	# 무거운 걸음: dust behind the feet, heavier with the speed it gives.
	if stats.has(&"ironBoots") and u.velocity.length() > 20:
		var k: float = GapItems.heavy_step(u) / ItemTuning.HEAVY_MAX;var back: Vector2 = -u.velocity.normalized()
		for i in range(1 + int(k * 4)):
			var age: float = fposmod(t * 2.5 + i * .23, 1.0)
			VfxArt.glow(c, p + Vector2(0, 20 * s) + back * (10 + age * 30) * s, (6 + age * 6) * s, Color("b49a78"), (.25 + .4 * k) * (1 - age))
	# 칼날 다듬기: a red pip on the weapon for every parry.
	if stats.has(&"parryHone") and u.state_value("honeStacks") > 0:
		var n: int = int(u.state_value("honeStacks"));var tip: Vector2 = p + Vector2.from_angle(u.facing) * 26 * s
		VfxArt.glow(c, tip, (8 + n * 1.4) * s, Color("ff4a3a"), .2 + n * .05)
		for i in range(n):c.draw_circle(tip + Vector2.from_angle(u.facing + PI * .5) * (i - (n - 1) * .5) * 4 * s, 1.8 * s, Color("ff7a5a"))
	# 잔상: the afterimages wait where the bearer evaded.
	if stats.has(&"shadowPrints"):
		for img in u.character_specific_state.get("afterimages", []):
			var at: Vector2 = CharacterPersistence.vector(img.p);var a: float = clampf(float(img.t) / ItemTuning.AFTERIMAGE_TIME, 0, 1)
			VfxArt.glow(c, at, 26 * s, Color("8a6aff"), .35 * a);VfxArt.arc(c, at, 18 * s, 0, TAU, 24, Color("c8b4ff", .55 * a), 2, VfxArt.aa)
	# 일출: gold pips fill a ring, one per light stack.
	if stats.has(&"sunriseGrail") and u.state_value("sunStacks") > 0:
		var n: int = int(u.state_value("sunStacks"))
		for i in range(n):c.draw_circle(p + Vector2(0, -50 * s) + Vector2.from_angle(-PI * .5 + i * TAU / ItemTuning.SUNRISE_STACKS) * 10 * s, 2.2 * s, Color("ffe27a"))
	# 작전 개시 / 카드 공명: a gold glow while the attack is up; one card mark per stack.
	if u.state_value("mapUntil") > now:VfxArt.glow(c, p, 44 * s, Color("ffd36b"), .25 + .1 * sin(t * 8))
	if stats.has(&"cardCollector") and u.state_value("collectorStacks") > 0:
		var n: int = int(u.state_value("collectorStacks"))
		for i in range(n):
			var a: float = t * 1.2 + i * TAU / n;var q: Vector2 = p + Vector2.from_angle(a) * 32 * s
			c.draw_rect(Rect2(q - Vector2(2.5, 3.5) * s, Vector2(5, 7) * s), Color("dfe8ff", .85))
	# 피의 왕좌: a red crown.
	if stats.has(&"bloodThrone"):VfxArt.glow(c, p + Vector2(0, -50 * s), 10 * s, Color("c0102e"), .6)
	var head: Vector2 = p + Vector2(0, -46 * s)
	# 회전 가속: one wind streak per gust stack.
	if stats.has(&"pinwheel") and u.state_value("windStacks") > 0:
		for i in range(int(u.state_value("windStacks"))):
			var a: float = t * 4 + i * TAU / 13;VfxArt.arc(c, p, (26 + (i % 3) * 5) * s, a, a + .5, 6, Color("d8fff0", .55), 1.6, VfxArt.aa)
	# 수정 탄막: the crystals waiting over the head are the next volley.
	if stats.has(&"resonanceCrystal"):
		var n: int = Growth.crystals(u)
		for i in range(n):
			var a: float = t * 1.6 + i * TAU / maxi(1, n);var q: Vector2 = head + Vector2(cos(a) * 16, sin(a) * 5) * s
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -5) * s, q + Vector2(3, 0) * s, q + Vector2(0, 5) * s, q + Vector2(-3, 0) * s]), Color("b9a8ff", .95))
	# 회전 칼날: the blades really turning around the bearer.
	if stats.has(&"bladeOrbit"):
		var n: int = Growth.blades(u);var r: float = ItemTuning.ORBIT_RADIUS * s
		for i in range(n):
			var a: float = Growth.blade_angle(u, i, n);var q: Vector2 = p + Vector2.from_angle(a) * r;var d: Vector2 = Vector2.from_angle(a + PI * .5)
			c.draw_line(q - d * 8 * s, q + d * 8 * s, Color("e8eef8"), 3, VfxArt.aa);VfxArt.glow(c, q, 8 * s, Color("c8d4ec"), .35)
	# 충격 흡수: the shield rim brightens with each charge.
	if stats.has(&"recoilShield") and u.state_value("recoilCharge") > 0:
		var k: float = u.state_value("recoilCharge") / ItemTuning.RECOIL_CHARGES
		VfxArt.arc(c, p, 30 * s, u.facing - .9, u.facing + .9, 14, Color("9fd8ff", .3 + .6 * k), 2 + 3 * k, VfxArt.aa)
	# 돌격 준비: a flame tail grows while running; ready, it burns at the front.
	if stats.has(&"chargeSpur"):
		if u.state_value("spurReady") > 0:VfxArt.glow(c, p + Vector2.from_angle(u.facing) * 24 * s, 12 * s, Color("ff8a3d"), .55 + .25 * sin(t * 10))
		elif u.state_value("spurMove") > 0 and u.velocity.length() > 10:
			var k: float = clampf(u.state_value("spurMove") / ItemTuning.SPUR_TIME, 0, 1);var back: Vector2 = -u.velocity.normalized()
			for i in range(4):VfxArt.glow(c, p + back * (8 + i * 9) * k * s, (9 - i * 1.5) * s, Color("ff8a3d"), .45 * k * (1 - i * .2))
	# 멀리서 한 방: the aim line grows with range.
	if stats.has(&"longScope"):
		var k: float = Growth.crit_damage(u) / ItemTuning.SCOPE_CRIT_MAX;var from: Vector2 = p + Vector2.from_angle(u.facing) * 20 * s
		c.draw_line(from, from + Vector2.from_angle(u.facing) * (20 + 50 * k) * s, Color("ff5a5a", .25 + .45 * k), 1.5, VfxArt.aa)
	# 누적 기폭: orange pips, one per stack.
	if stats.has(&"chainDetonator") and u.state_value("detonateStacks") > 0:
		var n: int = int(u.state_value("detonateStacks"))
		for i in range(n):c.draw_circle(head + Vector2((i - (n - 1) * .5) * 5, -8) * s, 2 * s, Color("ffa040"))
	# 피의 값: a red aura, deeper the lower the HP.
	if stats.has(&"bloodContract"):
		var k: float = Growth.blood_price(u) / ItemTuning.CONTRACT_MAX
		if k > 0:VfxArt.glow(c, p, 46 * s, Color("d01830"), .12 + .35 * k)
	# 철벽 공세: a gold rim, brighter with more defense.
	if stats.has(&"shieldLord"):
		var k: float = clampf(u.state_value("lordGain") / 75.0, 0, 1)
		VfxArt.arc(c, p, 31 * s, 0, TAU, 32, Color("ffd36b", .2 + .5 * k), 1.5 + 2 * k, VfxArt.aa)

## Growth items 15-21 (and the legion's gold rim on summons).
static func draw_growth(fx, c: CanvasItem, u, p: Vector2, s: float) -> void:
	var t: float = fx.host.real_age;var now: float = fx.host.battle.clock.elapsed
	if u.character_specific_state.has("summoner") and Growth.attack_speed(u) > 1:VfxArt.arc(c, p, 26 * s, 0, TAU, 28, Color("ffd36b", .75), 2.5, VfxArt.aa)
	var stats: UnitCombatStats = u.combat_stats
	if stats == null or stats.effects.is_empty():return
	# 검의 경지: the blade goes white → blue → purple → gold.
	if stats.has(&"swordSaint") and u.state_value("saintStacks") > 0:
		var tier: int = Growth.saint_tier(u);var col: Color = [Color("f4f6ff"), Color("7fc4ff"), Color("b48cff"), Color("ffd36b"), Color("ffd36b")][tier]
		var tip: Vector2 = p + Vector2.from_angle(u.facing) * 26 * s
		VfxArt.glow(c, tip, (10 + tier * 4) * s, col, .35 + tier * .1)
		c.draw_line(p + Vector2.from_angle(u.facing) * 12 * s, tip + Vector2.from_angle(u.facing) * 8 * s, Color(col, .8), 2 + tier, VfxArt.aa)
	# 바람 걸음: the faster, the more the body blurs into the wind.
	if stats.has(&"windGod") and u.velocity.length() > 10:
		var k: float = Growth.evasion(u) / ItemTuning.WIND_GOD_MAX;var back: Vector2 = -u.velocity.normalized()
		for i in range(1 + int(k * 3) + int(u.state_value("windSteps")) / 2):VfxArt.glow(c, p + back * (10 + i * 10) * s, 18 * s, Color("d8fff0"), (.18 + .2 * k) * (1 - i * .2))
	# 끝없는 성장: three steps of light by level.
	if stats.has(&"growthCrystal"):
		var tier: int = mini(3, int(stats.growth.get(&"growthCrystal", 0)) / 10)
		if tier > 0:VfxArt.glow(c, p, (34 + tier * 6) * s, Color("9ff0ff"), .1 + tier * .08 + .05 * sin(t * 3))
	# 거인의 주먹 / 군단의 깃대 / 폭군의 갑옷 marks.
	if stats.has(&"legionStaff") and Growth.legion(u) > 0:
		for i in range(mini(8, Growth.legion(u))):c.draw_circle(p + Vector2(0, -54 * s) + Vector2((i - (mini(8, Growth.legion(u)) - 1) * .5) * 5, 0) * s, 2 * s, Color("ffd36b"))
## Short effects of the growth items. True when handled.
static func event(fx, item: String, m: Dictionary, at: Vector2, g: float) -> bool:
	var host = fx.host
	match item:
		"resonanceCrystal":
			fx._mark("orb", at, .3, {"to": CharacterPersistence.vector(m.get("to", {}), at), "color": Color("b9a8ff"), "size": 5.0 * g, "trail": true, "delay": .05 * int(m.get("i", 0))})
		"nebulaCrown":
			fx._mark("orb", at + Vector2(-40, -220), .3, {"to": at, "color": Color("fff0a8"), "size": 7.0 * g, "trail": true})
			host.add_effect("slime_ring", at, Color("fff0a8"), ItemTuning.NEBULA_RADIUS, .4)
		"recoilShield":
			host.add_effect("hero_shock", at, Color("9fd8ff"), ItemTuning.RECOIL_RADIUS * 1.6, .45);host.camera.impact(4, at)
		"swordSaint":
			fx._mark("orb", at, .3, {"to": CharacterPersistence.vector(m.get("to", {}), at), "color": Color("ffd36b"), "size": 7.0 * g, "trail": true})
		"giantFist":
			var r: float = clampf(float(m.get("size", 1000)) / 4000.0, .3, 1.2)
			host.add_effect("slime_ring", at, Color("c8a878"), 40 * r + 10, .4);fx._mark("slash", at, .3, {"color": Color("e8d2a8"), "size": r + .5})
		"tyrantArmor":
			host.add_effect("shield_hit", at, Color("ffd36b"), 28 * g)
		"shadowPrints":
			fx._mark("slash", CharacterPersistence.vector(m.get("to", {}), at), .35, {"color": Color("b48cff"), "size": g})
		_:return false
	return true
