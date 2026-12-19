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
