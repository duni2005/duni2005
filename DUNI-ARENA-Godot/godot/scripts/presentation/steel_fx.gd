class_name SteelFx
extends RefCounted
## 강철 기사단's look: the fallen (행동불능) knights, the merge (wave, charge, gathering, blast),
## the thrown sword, the 단장's phantom knights and its phase-3 aura. Reads battle state only.
const STEEL := Color("c9d4e0")
const BLUE := Color("7fb8ff")
const EMBER := Color("ffb45a")
const DARK := Color("1c2230")

## Combat events (CombatPresentation calls this for every event; false = not ours).
func event(pres, kind: String, at: Vector2, m: Dictionary) -> bool:
	var particles: VisualParticles = pres.particles
	match kind:
		"knight_swing":
			pres.add_effect("great_slash", at, STEEL, 120, .3, float(m.get("angle", 0)))
		"knight_down":
			pres.add_effect("slime_ring", at, STEEL, 60, .5);particles.burst(at, Color("8a94a4"), 14, 160, -PI * .5, "shard", true)
			particles.burst(at, DARK, 10, 80, -PI * .5, "smoke", false);pres.camera.impact(4, at)
		"knight_throw":
			var a: float = float(m.get("angle", 0))
			pres.add_effect("hero_shock", at + Vector2.from_angle(a) * 24, BLUE, 60, .25)
			particles.burst(at, STEEL, 10, 320, a, "spark", false)
		"knight_impale":
			var a: float = float(m.get("angle", 0))
			pres.add_effect("critical", at, Color("e8f2ff"), 110, .26, a);pres.effects[-1]["spin_at"] = a
			pres.add_effect("hero_shock", at, BLUE, 90, .35)
			particles.burst(at, STEEL, 18, 420, a, "spark", true);pres.camera.impact(8, at);pres.impact_pause(60)
		"knight_pull":
			var a: float = float(m.get("angle", 0))
			pres.add_effect("great_slash", at, Color("ff6a6a"), 110, .35, a + PI)
			particles.burst(at, Color("ff4a5a"), 16, 260, a + PI, "ember", true);particles.burst(at, STEEL, 10, 300, a + PI, "spark", true)
			pres.camera.impact(6, at)
		"knight_sword_back":particles.burst(at, STEEL, 8, 160, -PI * .5, "spark", false)
		"order_wave":
			# 2페이즈: a great steel-blue wave rolling out from the fallen knights.
			pres.add_effect("ult_flash", at, BLUE, 0, .8)
			pres.add_effect("hero_shock", at, BLUE, 560, 1.1);pres.add_effect("hero_shock", at, STEEL, 420, .9)
			pres.add_effect("slime_ring", at, Color("e8f2ff"), 380, .9)
			particles.burst(at, STEEL, 50, 760, 0, "spark", true);particles.burst(at, DARK, 40, 420, 0, "smoke", true)
			if pres.use_shader_fx:pres.shader_fx.shock(at, 500, .9, BLUE)
			pres.camera.impact(18, at);pres.impact_pause(160);_buzz(80)
		"order_gather":
			pres.add_effect("slime_ring", at, EMBER, 120, 1.0);particles.burst(at, EMBER, 24, 200, -PI * .5, "mote", true)
			pres.camera.impact(8, at);_buzz(60)
		"order_merge":
			# The knights become one: a huge blast and wave at the gathering point.
			pres.add_effect("ult_flash", at, EMBER, 0, .9)
			pres.add_effect("explosion", at, EMBER, 200, .7);pres.add_effect("hero_shock", at, Color("fff0d0"), 480, 1.0)
			pres.add_effect("slime_ring", at, BLUE, 300, .9);pres.add_effect("ult_impact", at, STEEL, 180, 1.2)
			particles.burst(at, EMBER, 60, 820, 0, "ember", true);particles.burst(at, STEEL, 40, 700, 0, "shard", true);particles.burst(at, DARK, 40, 300, -PI * .5, "smoke", true)
			if pres.use_shader_fx:pres.shader_fx.shock(at, 420, .8, EMBER)
			pres.camera.impact(22, at);pres.impact_pause(200);_buzz(150)
		"commander_rise":
			pres.add_effect("hero_shock", at, BLUE, 160, .6);particles.burst(at, Color("e8f2ff"), 20, 300, -PI * .5, "spark", true)
		"commander_swing":
			var a: float = float(m.get("angle", 0))
			pres.add_effect("great_slash", at, Color("ffb45a"), 190, .45, a);pres.add_effect("great_slash", at, BLUE, 150, .35, a + .3)
			particles.burst(at + Vector2.from_angle(a) * 80, EMBER, 16, 380, a, "ember", true);particles.burst(at + Vector2.from_angle(a) * 80, STEEL, 12, 420, a, "shard", true)
			pres.camera.impact(10, at)
		"commander_vanish":
			pres.add_effect("explosion", at, EMBER, 110, .45);pres.add_effect("hero_shock", at, BLUE, 220, .55)
			particles.burst(at, STEEL, 30, 520, 0, "shard", true);particles.burst(at, DARK, 24, 240, 0, "smoke", true)
			pres.camera.impact(12, at);pres.impact_pause(80)
		"phantom_hit":
			var a: float = float(m.get("angle", 0))
			pres.add_effect("critical", at, Color("dbe8ff"), 100, .24, a);pres.effects[-1]["spin_at"] = a
			particles.burst(at, BLUE, 14, 360, a, "spark", true);pres.camera.impact(5, at)
		"commander_return":
			var r: float = float(m.get("radius", 160))
			pres.add_effect("ult_flash", at, BLUE, 0, .6)
			pres.add_effect("explosion", at, EMBER, r * .8, .55);pres.add_effect("hero_shock", at, BLUE, r * 1.8, .7);pres.add_effect("slime_ring", at, STEEL, r, .6)
			particles.burst(at, EMBER, 40, r * 4, 0, "ember", true);particles.burst(at, STEEL, 26, r * 4, 0, "shard", true)
			if pres.use_shader_fx:pres.shader_fx.shock(at, r * 1.6, .6, BLUE)
			pres.camera.impact(16, at);pres.impact_pause(120);_buzz(60)
		"commander_steal":particles.burst(at, Color("7fe0a0"), 3, 60, -PI * .5, "heal", false)
		"commander_phase3":
			pres.add_effect("ult_flash", at, Color("ff5a4a"), 0, .9)
			pres.add_effect("explosion", at, Color("ff7a4a"), 220, .7);pres.add_effect("hero_shock", at, Color("ff5a4a"), 520, 1.0)
			pres.add_effect("slime_ring", at, Color("ffd0a0"), 320, .9)
			particles.burst(at, Color("ff7a4a"), 60, 800, 0, "ember", true);particles.burst(at, DARK, 40, 320, -PI * .5, "smoke", true)
			if pres.use_shader_fx:pres.shader_fx.shock(at, 460, .8, Color("ff7a4a"))
			pres.camera.impact(20, at);pres.impact_pause(180);_buzz(120)
		_:return false
	return true

static func _buzz(ms: int) -> void:
	if OS.has_feature("mobile") and GameSettings.vibration:Input.vibrate_handheld(ms)

## Lingering: sparks off the gathering knights and a steady shake while they charge.
func advance(pres, battle, dt: float) -> void:
	if battle == null or dt <= 0 or not battle.has_meta("steel_merge"):return
	for team in battle.get_meta("steel_merge"):
		var m: Dictionary = battle.get_meta("steel_merge")[team]
		pres.camera.impact(3 if int(m.stage) == 0 else 5, CharacterPersistence.vector(m.center))
		for k in SteelOrder.knights(battle, int(team)):
			if VisualParticles.noise(pres.real_age * 61 + k.battle_id) < .35:
				pres.particles.burst(k.position, EMBER if int(m.stage) == 0 else BLUE, 1, 140, -PI * .5, "spark", false)

## World pass (with the units): the 단장's phantom knights while it is gone.
func draw_world(c: CanvasItem, battle, time: float) -> void:
	for u in battle.units:
		if not u.alive or u.data.type_id != CharacterCatalog.STEEL_COMMANDER or u.state_value("steelHidden") <= 0:continue
		var s: float = u.combat_scale()
		for r in u.character_specific_state.get("phantoms", []):
			var p: Vector2 = CharacterPersistence.vector(r.p)
			VfxArt.glow(c, p, 46 * s, BLUE, .5)
			UnitIcon.draw(c, Rect2(p - Vector2.ONE * 24 * s, Vector2.ONE * 48 * s), CharacterCatalog.STEEL_KNIGHT, .75)
			c.draw_arc(p, 26 * s, 0, TAU, 24, Color(STEEL, .8), 2.5, VfxArt.aa)

## On a unit: a fallen knight (grey, cracked), the merge glow, the 단장's phase-3 aura.
func draw_unit(c: CanvasItem, battle, u, p: Vector2, s: float, time: float) -> void:
	var type: int = u.data.type_id
	if type == CharacterCatalog.STEEL_KNIGHT:
		if u.state_value("steelDown") > 0:
			c.draw_circle(p, 30 * s, Color(DARK, .55))
			for i in range(4):
				var a: float = i * PI * .5 + .4
				c.draw_line(p + Vector2.from_angle(a) * 8 * s, p + Vector2.from_angle(a + .3) * 26 * s, Color(STEEL, .8), 2, VfxArt.aa)
			if battle.has_meta("steel_merge"):
				var pulse: float = .5 + .5 * sin(time * 14 + u.battle_id)
				VfxArt.glow(c, p, (50 + 16 * pulse) * s, EMBER, .45 + .2 * pulse)
		elif u.state_value("steelMortal") > 0:
			VfxArt.glow(c, p, 46 * s, Color("ff5a4a"), .18)
	elif type == CharacterCatalog.STEEL_COMMANDER and u.state_value("steelPhase3") > 0:
		var pulse: float = .5 + .5 * sin(time * 6)
		VfxArt.glow(c, p, 100 * s, Color("ff5a4a"), .22 + .1 * pulse)
		for i in range(3):
			var a: float = time * 1.8 + i * TAU / 3
			VfxArt.arc(c, p, (54 + 4 * pulse) * s, a, a + 1.1, 16, Color("ff8a5a", .85), 3.5, VfxArt.aa)
