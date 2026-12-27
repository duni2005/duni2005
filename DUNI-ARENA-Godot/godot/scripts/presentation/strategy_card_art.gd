class_name StrategyCardArt
extends RefCounted
## The one strategy card look, used everywhere a card appears (pre-battle choice, turning-point
## hand, inventory, shop, rewards, codex, details). Drawn with CardFace:
## - frame: the card's rarity colour (StrategyCardCatalog.RARITY_COLORS: 일반 ~ 전설, 특성);
## - the name plate at the top centre; the card picture under it (data.image when it exists, else
##   the one-colour card icon (assets/ui/strategy) on a dark shade of the rarity colour);
## - the band between picture and text: "액티브 · 유닛 지정(아군)", "액티브 · 위치 지정",
##   "액티브 · 즉시 시전", "패시브";
## - the description in the lower half (large cards only), shrunk to fit: a condition first as
##   [조건: …] in the accent colour, numbers in the accent colour (disruption grades are in the
##   effect text);
## - the cooldown-type badge on the picture's top-right corner: "소모" over an X-shaped star,
##   "일반" over a +-shaped star, the cooldown number over an hourglass (the wins still to go when
##   waiting).
## Small cards (about five across a phone) show name, badge, picture and band; large cards add
## the description. A card used this battle is drawn face down (draw_back).
const FRAME := {&"active": Color("6f93c4"), &"passive": Color("d9b45a")}
const BODY := {&"active": Color("161f2f"), &"passive": Color("2a2111")}
## The picture ground (card kind colour, top and bottom).
const PICTURE := {&"active": [Color("34527d"), Color("131c2c")], &"passive": [Color("7a5a1e"), Color("261c0a")]}
const ACCENT := {&"active": Color("9fd0ff"), &"passive": Color("ffd77a")}
const LARGE_WIDTH := 110.0
## state: "ready"; "selected" / "lifted" (held: bright rim); "used" (face down); "waiting"
## (cooldown: dimmed, the hourglass shows `wins` still to go); "blocked" (dimmed, note on a
## band); "passive" (적용 중: soft pulsing glow); "passive_off" (its condition does not hold).
## large: 1 / 0 forces the layout, -1 picks by width (LARGE_WIDTH).
static func draw(c: CanvasItem, rect: Rect2, kind: String, state: String = "ready", note: String = "", wins: int = 0, large: int = -1) -> void:
	if state == "used":
		draw_back(c, rect, note if not note.is_empty() else "사용함");return
	var data: StrategyCardData = StrategyCardCatalog.get_card(StringName(kind))
	if data == null:return
	var big: bool = rect.size.x >= LARGE_WIDTH if large < 0 else large == 1
	var w: float = rect.size.x;var h: float = rect.size.y
	var dim: bool = state in ["waiting", "blocked", "passive_off"]
	# Frame, body, picture ground and accent all come from the rarity colour.
	var rim: Color = StrategyCardCatalog.color_of(StringName(kind));var acc: Color = rim.lightened(.35)
	# One dark colour with a touch of the rarity colour: the body, and a deeper shade under the picture.
	var tint: Color = Color.from_hsv(rim.h, rim.s * .45, rim.v)
	var ground: Color = Color("12161f").lerp(tint, .07);var pic_ground: Color = Color(Color("0a0d14").lerp(tint, .09), .35)
	# The body: the rarity's tone rising in waves from below (each kind its own stretch of them).
	var wave: Color = Color(Color.from_hsv(fposmod(rim.h - .04, 1.0), minf(1, rim.s * .75), .55), .9)
	CardFace.frame(c, rect, ground, rim, dim, state in ["selected", "lifted"], wave, float(absi(hash(kind)) % 100) / 100.0)
	if not dim:_rim_light(c, rect, rim)
	var inset: float = maxf(3, w * .06)
	# A small card has no type band (the detail shows it): a taller name plate (12 or more) and a
	# bigger picture instead.
	var plate := Rect2(rect.position + Vector2(inset * .7, h * .035), Vector2(w - inset * 1.4, h * (.085 if big else .2)))
	var pic := Rect2(Vector2(rect.position.x + inset, plate.end.y + h * .03), Vector2(w - inset * 2, h * (.37 if big else .68)))
	var band := Rect2(Vector2(rect.position.x + inset * .6, pic.end.y + h * .012), Vector2(w - inset * 1.2, h * (.065 if big else .14)))
	var tex: Texture2D = load(data.image) if not data.image.is_empty() and ResourceLoader.exists(data.image) else null
	if tex != null:CardFace.picture(c, pic, kind, pic_ground, rim, dim, tex)
	else:
		# The card icon: one colour (the rarity's), a soft top-to-bottom gradient, as the stat icons.
		var pr: float = maxf(3, pic.size.x * .04);var pg: Color = pic_ground.darkened(.4) if dim else pic_ground
		CardFace.fill(c, pic, pr, pg, pg)
		StatGlyph.paint(c, pic.get_center(), _icon(kind), minf(pic.size.y * .66, pic.size.x * .6), Color(acc, .45 if dim else 1.0))
		CardFace.outline(c, pic, pr, Color(rim, .1 if dim else .22), 1)
	CardFace.plate(c, plate, data.display_name, rim, dim)
	if big:CardFace.band(c, band, data.type_text(false), acc, dim)
	if big:
		var body := Rect2(Vector2(rect.position.x + inset * 1.2, band.end.y + h * .02), Vector2(w - inset * 2.4, rect.end.y - band.end.y - h * .055))
		var lines: Array = []
		if not data.conditions.is_empty():lines.append(["[조건: %s]" % data.condition_text(), Color(acc, .5 if dim else 1.0)])
		lines.append([data.description, Color(0, 0, 0, 0)])
		CardFace.text(c, body, lines, int(clampf(w * .07, 9, 17)), Color("c6cddd", .5 if dim else 1.0), Color(acc.lightened(.1), .5 if dim else 1.0))
	var br: float = w * (.12 if big else .155)
	_badge(c, Vector2(pic.end.x - br * .55, pic.position.y + br * .55), br, data, wins if state == "waiting" else 0, .5 if dim else 1.0)
	# State marks.
	var heading: Font = ArenaUI.heading_font()
	if state == "passive":
		var ph: float = h * (.07 if big else .12)
		var pb := Rect2(Vector2(pic.position.x, pic.end.y - ph - 2), Vector2(pic.size.x, ph))
		c.draw_rect(pb, Color(.1, .07, .02, .72))
		var ps: int = int(clampf(ph * .62, 7, 15))
		c.draw_string(heading, Vector2(pb.position.x, pb.get_center().y + ps * .36), "적용 중", HORIZONTAL_ALIGNMENT_CENTER, pb.size.x, ps, ArenaUI.GOLD)
	elif dim:
		var stamp: String = note if not note.is_empty() else "조건 미충족" if state == "passive_off" else "사용 불가"
		var sh: float = h * (.1 if big else .15)
		var sb := Rect2(Vector2(rect.position.x + 2, pic.get_center().y - sh * .5), Vector2(w - 4, sh))
		c.draw_rect(sb, Color(0, 0, 0, .6))
		var ss: int = int(clampf(sh * .55, 8, 16))
		c.draw_string(heading, Vector2(sb.position.x, sb.get_center().y + ss * .36), stamp, HORIZONTAL_ALIGNMENT_CENTER, sb.size.x, ss, Color("e6ecff"))

static var _icons: Dictionary = {}
static func _icon(kind: String) -> Texture2D:
	if not _icons.has(kind):
		var path: String = "res://assets/ui/strategy/%s.svg" % kind
		_icons[kind] = load(path) if ResourceLoader.exists(path) else ArenaIcon.texture(kind)
	return _icons[kind]
## A short light running once round the coloured rim every few seconds (CardShine).
static func _rim_light(c: CanvasItem, rect: Rect2, rim: Color) -> void:
	if not c.has_meta("card_shine"):
		c.set_meta("card_shine", true);c.add_child.call_deferred(CardShine.new())
	var u: float = CardShine.phase(c)
	if u < 0:return
	var radius: float = maxf(4, rect.size.x * .05);var r: Rect2 = rect.grow(-maxf(.75, rect.size.x * .007))
	var head: float = u * u * (3 - 2 * u)
	var points := PackedVector2Array();var colors := PackedColorArray()
	var fade: float = sin(u * PI)
	var light: Color = Color.WHITE.lerp(rim, .3)
	for i in range(17):
		var k: float = i / 16.0
		points.append(Motion.perimeter_point(r, radius, .1 + head - .24 * (1 - k)));colors.append(Color(light, k * fade))
	c.draw_polyline_colors(points, colors, maxf(2.5, rect.size.x * .03), true)
	c.draw_circle(points[points.size() - 1], maxf(1.6, rect.size.x * .022), Color(1, 1, 1, .9 * fade))
## 일반 / 소모 / 쿨타임 each in their own colour (badge, inventory label).
const KIND_COLORS = {&"normal": Color("5fd38a"), &"consume": Color("ff9a3c"), &"cooldown": Color("b48cff")}
static func kind_color(data: StrategyCardData) -> Color:return KIND_COLORS.get(data.cooldown_type, Color("d6dbe6"))
## The cooldown-type badge: text over an icon, in the kind's colour. waiting > 0: the wins still to
## go on the hourglass.
static func _badge(c: CanvasItem, at: Vector2, r: float, data: StrategyCardData, waiting: int, a: float) -> void:
	var kind: Color = kind_color(data);var col := Color.WHITE
	c.draw_circle(at, r + 1, Color(0, 0, 0, .55 * a))
	c.draw_circle(at, r, Color(kind.darkened(.72), .97 * a))
	c.draw_arc(at, r - .5, 0, TAU, 32, Color(kind, a), maxf(1.6, r * .12), true)
	var s: float = r * .78
	match data.cooldown_type:
		&"consume":_star(c, at, s, PI * .25, Color(kind, .4 * a))
		&"normal":_star(c, at, s, 0, Color(kind, .4 * a))
		_:_hourglass(c, at, s, Color(kind, .4 * a))
	var text: String = str(waiting) if waiting > 0 else str(data.cooldown_wins) if data.cooldown_type == &"cooldown" else data.kind_text()
	var font: Font = ArenaUI.heading_font()
	var size: int = int(r * (1.1 if text.length() <= 1 else .7))
	c.draw_string(font, Vector2(at.x - r, at.y + size * .36), text, HORIZONTAL_ALIGNMENT_CENTER, r * 2, size, Color(col, a))
## A four-pointed star (rotation 0: +, PI/4: X).
static func _star(c: CanvasItem, at: Vector2, s: float, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(8):pts.append(at + Vector2.from_angle(rot - PI * .5 + i * PI * .25) * (s if i % 2 == 0 else s * .28))
	c.draw_colored_polygon(pts, col)
static func _hourglass(c: CanvasItem, at: Vector2, s: float, col: Color) -> void:
	var w: float = s * .6;var h: float = s * .85
	c.draw_primitive(PackedVector2Array([at + Vector2(-w, -h), at + Vector2(w, -h), at + Vector2(0, -h * .06)]),PackedColorArray([ col]),PackedVector2Array())
	c.draw_primitive(PackedVector2Array([at + Vector2(-w, h), at + Vector2(w, h), at + Vector2(0, h * .06)]),PackedColorArray([ col]),PackedVector2Array())

## The back of a card (used this battle).
static func draw_back(c: CanvasItem, rect: Rect2, note: String = "") -> void:
	CardFace.frame(c, rect, Color("12161f"), Color("5a6585"), false, false)
	c.draw_arc(rect.get_center(), rect.size.x * .22, 0, TAU, 32, Color("8a96c0", .45), 1.5, true)
	ArenaIcon.draw(c, rect.get_center(), "card_back", rect.size.x * .3, Color(1, 1, 1, .45))
	if not note.is_empty():
		var big: bool = rect.size.x >= LARGE_WIDTH
		c.draw_string(ArenaUI.get_theme().default_font, Vector2(rect.position.x, rect.end.y - rect.size.y * .1), note, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 12 if big else 8, Color("aab4d6"))
