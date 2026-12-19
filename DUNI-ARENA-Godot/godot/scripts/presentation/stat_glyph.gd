class_name StatGlyph
## Stat and skill icons: one-colour emblems (assets/ui/stat, the synergy icons' style) filled
## with a soft top-to-bottom gradient of the stat's own colour.

const COLORS := {
	&"hp": Color("7fe0a0"), &"defense": Color("a9c4e8"), &"armor": Color("e0b07a"), &"magic_def": Color("a59bff"),
	&"evade": Color("8fe3ff"), &"attack": Color("ffd36b"), &"physical": Color("ff9f68"), &"magic": Color("8fb8ff"),
	&"atk_speed": Color("ffe08a"), &"range": Color("c8d4ec"), &"crit": Color("ff7f8a"), &"crit_dmg": Color("ff6b9a"),
	&"move": Color("9fe08a"), &"luck": Color("7fe0c0"), &"heal_out": Color("7fe0a0"), &"heal_in": Color("b6e8a0"),
	&"ult_dmg": Color("c49dff"), &"ult_charge": Color("d7b6ff"), &"element": Color("ffb05e"), &"tag": Color("c9d0e6"),
	&"summon": Color("e0a0ff"), &"stance": Color("8fe3ff"), &"basic": Color("f3d48e"), &"passive": Color("9fe08a"),
	&"transcend": Color("ff9ec4"),
	&"ice": Color("9fe4ff"), &"fire": Color("ff8a4c"), &"poison": Color("a6e05a"), &"wind": Color("8fe8c8"),
	&"light": Color("ffe27a"), &"dark": Color("b08cff"), &"lightning": Color("ffd94a"), &"bleed": Color("ff5f6d"),
	&"explosion": Color("ffa04a"), &"area": Color("7fd0ff"), &"projectile": Color("c8d4ec"), &"dot": Color("c59bff"),
	&"melee": Color("ff9f68"), &"vortex": Color("7fc8ff"), &"targeting": Color("ff7f8a"), &"pierce": Color("ff8f6b"),
}
static var _textures: Dictionary = {}

static func texture(key: StringName) -> Texture2D:
	if not _textures.has(key):
		var path: String = "res://assets/ui/stat/%s.svg" % key
		_textures[key] = load(path) if ResourceLoader.exists(path) else null
	return _textures[key]

static func color(key: StringName) -> Color:return COLORS.get(key, Color("c9d0e6"))

## The icon centred on `at`, `size` px square, in `tint` (the stat's own colour by default):
## lighter at the top, deeper at the bottom.
static func draw(canvas: CanvasItem, at: Vector2, key: StringName, size: float, tint: Color = Color(0, 0, 0, 0)) -> void:
	paint(canvas, at, texture(key), size, tint if tint.a > 0 else color(key))
## Any one-colour icon texture drawn the same way (strategy cards use it too).
static func paint(canvas: CanvasItem, at: Vector2, tex: Texture2D, size: float, c: Color) -> void:
	if tex == null:return
	var top: Color = c.lightened(.3);var bottom: Color = Color.from_hsv(c.h, minf(1, c.s * 1.2), c.v * .78, c.a)
	var r := Rect2(at - Vector2.ONE * size * .5, Vector2.ONE * size)
	canvas.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]), PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]), tex)
