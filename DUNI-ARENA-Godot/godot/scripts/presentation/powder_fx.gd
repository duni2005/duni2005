class_name PowderFx
extends RefCounted
## 파우더: its feathers in flight (수리 깃, the ones flying back, the golden 월광 폭풍 ones), the feathers
## lying on the ground (they glow and rise when 월광 폭풍 calls them), the moonlight it gathers and the
## 월광 it holds. Light, glow and particles only. Observes battle state, never writes it.
const WHITE := Color("f6f0ff")
const LILAC := Color("c8b4f0")
const MOON := Color("cfe0ff")
const GOLD := Color("ffd55a")
const GOLD_HOT := Color("fff2c0")

## The feather (the supplied art, tip pointing +x, its own soft glow included).
const FEATHER: Texture2D = preload("res://assets/vfx/powder_feather.png")
## The same feather in gold, for the 월광 폭풍 storm.
const GOLD_FEATHER: Texture2D = preload("res://assets/vfx/powder_feather_gold.png")

## The feather `width` px long at `at`, tip along `angle`.
static func feather(c: CanvasItem, parent: Transform2D, at: Vector2, angle: float, width: float, alpha: float, gold: bool = false) -> void:
	var k: float = width / FEATHER.get_width()
	c.draw_set_transform_matrix(parent * Transform2D(angle, Vector2(k, k), 0, at))
	c.draw_texture(GOLD_FEATHER if gold else FEATHER, -FEATHER.get_size() * .5, Color(1, 1, 1, alpha))
	c.draw_set_transform_matrix(parent)

## A four-pointed twinkle of starlight.
static func star(c: CanvasItem, at: Vector2, r: float, col: Color, alpha: float) -> void:
	if alpha <= .02 or r <= .3:return
	VfxArt.glow(c, at, r * 2.6, col, .45 * alpha)
	c.draw_line(at - Vector2(r, 0), at + Vector2(r, 0), Color(col, alpha), maxf(1, r * .28))
	c.draw_line(at - Vector2(0, r), at + Vector2(0, r), Color(col, alpha), maxf(1, r * .28))
	c.draw_circle(at, maxf(1, r * .25), Color(1, 1, 1, alpha))

## Projectiles (AttackVisuals.projectile hands these over). Every feather shines with moonlight and
## carries starlight twinkling round it; the 월광 폭풍 ones leave fading afterimages of themselves
## (the stars they shed are in combat_presentation).
static func projectile(c: CanvasItem, p, trail: Array, time: float, scale: float, parent: Transform2D) -> void:
	var at: Vector2 = p.position;var a: float = p.velocity.angle();var id: float = float(p.projectile_id)
	var halo: Color = MOON;var twinkle: Color = Color("eef4ff");var length: float = 84;var stars: int = 3;var ghosts: bool = false
	match p.kind:
		"powReturn":length = 80;stars = 4;ghosts = true
		"powGold":halo = GOLD;twinkle = GOLD_HOT;length = 92;stars = 5;ghosts = true
	# The wake: moonlight along the path, and (ultimate) fading copies of the feather.
	for i in range(trail.size()):
		var k: float = float(i + 1) / maxi(1, trail.size())
		VfxArt.glow(c, trail[i], (14 + 10 * k) * scale * k, halo, .28 * k)
		if ghosts and i % 2 == 1:feather(c, parent, trail[i], a, length * scale * (.7 + .3 * k), .3 * k, p.kind == "powGold")
	# Moonlight round the feather: a wide soft halo under the art, which carries its own glow.
	VfxArt.glow(c, at, (length * .7) * scale * (1 + .08 * sin(time * 11 + id)), halo, .22 if p.kind != "powGold" else .42)
	if p.kind == "powGold":
		# Fired fast and blazing: a hot streak behind it and a bright golden core round the art.
		for j in range(6):
			var q: Vector2 = at - Vector2.from_angle(a) * length * scale * (.35 + j * .22)
			VfxArt.glow(c, q, (26 - 3 * j) * scale, GOLD, .32 * (1 - j / 6.0))
		VfxArt.glow(c, at, length * .55 * scale, GOLD, .45)
		VfxArt.glow(c, at, length * .4 * scale, GOLD_HOT, .55 + .15 * sin(time * 17 + id))
	feather(c, parent, at, a, length * scale, 1, p.kind == "powGold")
	# Starlight circling it, each point twinkling on its own beat.
	for k in range(stars):
		var spin: float = time * (3.2 + k * .4) + k * TAU / stars + id
		var q: Vector2 = at + Vector2.from_angle(spin) * (length * .3 + 6 * sin(time * 5 + k)) * scale - Vector2.from_angle(a) * 6 * scale
		var tw: float = .5 + .5 * sin(time * 9 + k * 2.3 + id * .7)
		star(c, q, (4 + 3 * tw) * scale, twinkle, .35 + .65 * tw)

## The feathers on the ground, the rise, the gathering moonlight and the 월광 it holds.
static func draw(c: CanvasItem, battle, parent: Transform2D) -> void:
	var now: float = battle.clock.elapsed
	for u in battle.units:
		if not u.alive or u.data.type_id != CharacterCatalog.POWDER:continue
		var s: float = u.combat_scale()
		c.draw_set_transform_matrix(parent)
		var cast: Dictionary = u.ultimate.cast
		var phase: String = str(cast.get("phase", ""));var pt: float = float(cast.get("pt", 0))
		var rise: float = clampf(pt / PowderAbility.LIFT, 0, 1) if phase == "lift" else 0.0
		for i in range(PowderAbility.feathers(u).size()):
			var f: Array = PowderAbility.feathers(u)[i]
			var at := Vector2(float(f[0]), float(f[1]));var ang: float = float(f[2])
			if rise > 0:
				# 월광 폭풍: it glows and lifts, turning to point home.
				var home: float = lerp_angle(ang, (u.position - at).angle(), rise)
				var up: Vector2 = at + Vector2(0, -26 * s * rise)
				VfxArt.glow(c, at, 20 * s, Color(0, 0, 0), .2 * (1 - rise), .5)
				VfxArt.glow(c, up, (22 + 18 * rise) * s, MOON, .35 + .4 * rise)
				feather(c, parent, up, home, 64 * s, 1)
			else:
				# Lying on the ground: a soft shadow, a faint shimmer now and then.
				var glint: float = .5 + .5 * sin(now * 2.2 + i * 1.7)
				VfxArt.glow(c, at + Vector2(0, 3 * s), 16 * s, Color(0, 0, 0), .22, .45)
				VfxArt.glow(c, at, 16 * s, LILAC, .18 + .14 * glint)
				feather(c, parent, at, ang, 60 * s, .95)
		var moon: int = PowderAbility.moon(u)
		if phase == "gather" or phase == "storm" or phase == "return":
			# 월광: a pale mote circling it for every feather that came home.
			for k in range(moon):
				var q: Vector2 = u.position + Vector2.from_angle(now * 2.6 + k * TAU / maxi(1, moon)) * Vector2(44, 26) * s
				VfxArt.glow(c, q, 9 * s, MOON, .85)
		if phase == "gather":
			# It gathers the moonlight: light drawn in from all round, a crescent glow building over it.
			var g: float = clampf(pt / PowderAbility.GATHER, 0, 1)
			for k in range(10):
				var ph: float = fmod(now * 1.8 + k * .1, 1.0)
				VfxArt.glow(c, u.position + Vector2.from_angle(k * TAU / 10 + now * .8) * 120 * s * (1 - ph), 6 * s, MOON, .9 * sin(ph * PI))
			VfxArt.glow(c, u.position, (50 + 40 * g) * s, MOON, .25 + .35 * g)
			VfxArt.glow(c, u.position + Vector2(0, -56 * s), 20 * s * g, GOLD_HOT, .8 * g)
		elif phase == "storm":
			VfxArt.glow(c, u.position, 70 * s, GOLD, .28 + .1 * sin(now * 14))
	c.draw_set_transform_matrix(parent)
