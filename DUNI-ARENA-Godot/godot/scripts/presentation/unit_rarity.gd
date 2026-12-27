class_name UnitRarity
extends RefCounted
## Character rarity = the unit's tier (UnitData.recruit_tokens, 1-5): 일반, 고급, 희귀, 영웅, 전설.
## Recruiting costs PRICES[tier] tokens (0.99.40: 2 / 3 / 5 / 7 / 15). Cards show the tier as a
## border in the grade's colour (일반 included), a wash of it from 고급 up, one ◆ per token and
## a light running round the border for 전설.
const NAMES = ["", "일반", "고급", "희귀", "영웅", "전설"]
const PRICES = [0, 2, 3, 5, 7, 15]
const COLORS = [Color.WHITE, Color("aab4c8"), Color("6fd58a"), Color("5fb0ff"), Color("b884ff"), Color("ffc34a")]
const BORDER_ALPHA = [0.0, .6, .65, .75, .85, .95]
const WASH_ALPHA = [0.0, 0.0, .07, .1, .14, .16]
static var _tiers: Dictionary = {}
## 0.116.151: 보스 (red) and 소환수 (white) are shown as grades of their own; their tier (1-5) still
## drives the game rules. GRADE_BOSS / GRADE_SUMMON are their display keys (grade()).
const GRADE_BOSS: int = 6
const GRADE_SUMMON: int = 7
const SPECIAL_NAMES = {GRADE_BOSS: "보스", GRADE_SUMMON: "소환수"}
const SPECIAL_COLORS = {GRADE_BOSS: Color("ff4d4d"), GRADE_SUMMON: Color("f4f6fa")}
## The display grade: GRADE_BOSS, GRADE_SUMMON, else the tier.
static func grade(type_id: int) -> int:
	if type_id in CharacterCatalog.BOSS_TYPES:return GRADE_BOSS
	if type_id in CharacterCatalog.SUMMON_TYPES:return GRADE_SUMMON
	return tier(type_id)

static func tier(type_id: int) -> int:
	if not _tiers.has(type_id):
		var data: UnitData = CharacterCatalog.all().get(type_id)
		_tiers[type_id] = clampi(data.recruit_tokens, 1, 5) if data != null else 1
	return _tiers[type_id]
static func color(type_id: int) -> Color:var g: int = grade(type_id);return SPECIAL_COLORS[g] if SPECIAL_COLORS.has(g) else COLORS[g]
static func label(type_id: int) -> String:var g: int = grade(type_id);return SPECIAL_NAMES[g] if SPECIAL_NAMES.has(g) else NAMES[g]
## Recruit price in tokens.
static func price(type_id: int) -> int:return PRICES[tier(type_id)]
## Sort rank: 일반 → 전설 (desc: 전설 → 일반), then 보스, then 소환수.
static func rank(type_id: int, desc: bool = false) -> int:
	var g: int = grade(type_id)
	return g if g > 5 or not desc else 6 - g
## Unit types in grade order (rank), then type id.
static func sorted(types: Array, desc: bool = false) -> Array:
	var out: Array = types.duplicate();out.sort_custom(func(a, b):return [rank(a, desc), a] < [rank(b, desc), b]);return out

## Wash, band and border over a card face (`rect` inside the card's own border).
static func draw_frame(c: CanvasItem, rect: Rect2, type_id: int, radius: float, dim: bool = false, border: bool = true) -> void:
	var g: int = grade(type_id)
	if g == GRADE_BOSS:draw_grade(c, rect, color(type_id), .95 if border else 0.0, .14, true, Color(1, .6, .55), radius, dim);return
	if g == GRADE_SUMMON:draw_grade(c, rect, color(type_id), .8 if border else 0.0, .06, false, Color(0, 0, 0, 0), radius, dim);return
	var t: int = g
	draw_grade(c, rect, COLORS[t], BORDER_ALPHA[t] if border else 0.0, WASH_ALPHA[t], t >= 4, Color(1, .92, .6) if t == 5 else Color(0, 0, 0, 0), radius, dim)
## Item grade frame (ItemTuning.FRAME), drawn the same way as a unit's rarity.
static func draw_item_frame(c: CanvasItem, rect: Rect2, grade: StringName, radius: float, dim: bool = false) -> void:
	var f: Dictionary = ItemTuning.FRAME.get(grade, ItemTuning.FRAME[&"common"])
	draw_grade(c, rect, ItemTuning.GRADE_COLORS.get(grade, Color.WHITE), f.border, f.wash, f.thick, f.glint, radius, dim)
## Wash from the top, the border (2px for every grade) and, for the top grades, a
## short light travelling round the border.
static func draw_grade(c: CanvasItem, rect: Rect2, col: Color, border_alpha: float, wash_alpha: float, thick: bool, glint: Color, radius: float, dim: bool = false) -> void:
	var a: float = .45 if dim else 1.0
	if wash_alpha > 0:_wash(c, rect, radius, Color(col, wash_alpha * a))
	if border_alpha > 0:
		# Every grade the same 2px rim, fading down into a darker partner of its colour.
		var rim: Array = ArenaUI.rim_line(rect, radius, 2, Color(col, border_alpha * a))
		c.draw_polyline_colors(rim[0], rim[1], 2.0, true)
	if glint.a > 0 and not dim:
		var head: float = Time.get_ticks_msec() / 1000.0 * .3;var points := PackedVector2Array();var colors := PackedColorArray()
		for i in range(11):
			var k: float = i / 10.0
			points.append(Motion.perimeter_point(rect, radius, head - .12 * (1 - k)));colors.append(Color(glint, k * k * .9))
		c.draw_polyline_colors(points, colors, 2, true)

## Colour fading down from the top edge over the upper 45% of the face, following its rounded corners.
static func _wash(c: CanvasItem, rect: Rect2, radius: float, col: Color) -> void:
	var points := PackedVector2Array();var colors := PackedColorArray();var r: float = maxf(1, radius - 1)
	var bottom: float = rect.position.y + rect.size.y * .45
	points.append(Vector2(rect.position.x + 1, bottom));colors.append(Color(col, 0))
	for i in range(7):
		points.append(rect.position + Vector2(r + 1, r + 1) + Vector2.from_angle(PI + PI * .5 * i / 6) * r);colors.append(col)
	for i in range(7):
		points.append(Vector2(rect.end.x - r - 1, rect.position.y + r + 1) + Vector2.from_angle(PI * 1.5 + PI * .5 * i / 6) * r);colors.append(col)
	points.append(Vector2(rect.end.x - 1, bottom));colors.append(Color(col, 0))
	c.draw_polygon(points, colors)

## One ◆ per token from `at` (the first diamond's centre), left to right or along `step`.
static func draw_pips(c: CanvasItem, at: Vector2, type_id: int, size: float = 3.5, dim: bool = false, step: Vector2 = Vector2.RIGHT) -> void:
	var t: int = tier(type_id);var col: Color = Color(color(type_id), .5 if dim else 1.0)
	for i in range(t):
		var p: Vector2 = at + step * i * size * 2.3
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -size), p + Vector2(size * .8, 0), p + Vector2(0, size), p + Vector2(-size * .8, 0)]), col)

## Width of draw_pips for centring.
static func pips_width(type_id: int, size: float = 3.5) -> float:return (tier(type_id) - 1) * size * 2.3 + size * 1.6
