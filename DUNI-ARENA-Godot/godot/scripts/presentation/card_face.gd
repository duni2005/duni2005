class_name CardFace
extends RefCounted
## Drawing parts shared by the strategy card (StrategyCardArt) and the item card (ItemCardArt):
## a clean frame, the name plate at the top centre, the picture window, the centred band line
## and the body text that shrinks until it fits its box. Numbers in the body are drawn in the
## accent colour. Every size is a fraction of the card, so one layout serves small and large.

## The card body and frame: a metal rim in the card colour (light at the top, deep at the
## bottom) round a dark body with a soft top light. hot: a soft light round a held card.
static func frame(c: CanvasItem, r: Rect2, body: Color, rim: Color, dim: bool, hot: bool) -> void:
	var w: float = r.size.x;var radius: float = maxf(5, w * .07)
	for i in range(3):fill(c, Rect2(r.position + Vector2(0, maxf(2, w * .02) + i), r.size).grow(1 - i), radius + 1, Color(0, 0, 0, .18), Color(0, 0, 0, .32))
	if hot:VfxArt.glow(c, r.get_center(), w * .9, rim.lightened(.3), .26)
	var lit: Color = rim.lightened(.4) if hot else rim.lightened(.18)
	var a: float = .5 if dim else 1.0
	fill(c, r, radius, Color(lit.darkened(.35 if dim else 0), 1), Color(rim.darkened(.6 if dim else .45), 1))
	var b: float = maxf(2, w * (.04 if hot else .03))
	var inner: Rect2 = r.grow(-b)
	fill(c, inner, radius - b * .7, body.lightened(.06).darkened(.3 if dim else 0), body.darkened(.55 if dim else .35))
	outline(c, inner, radius - b * .7, Color(0, 0, 0, .55), 1)
	outline(c, r, radius, Color(0, 0, 0, .7 * a), 1)
	# The top light: a soft glaze on the upper third.
	var top := Rect2(inner.position, Vector2(inner.size.x, inner.size.y * .35))
	fill(c, top.grow(-1), radius - b, Color(1, 1, 1, .07 * a), Color(1, 1, 1, 0))

## The name plate: a dark ribbon fading out at both ends, a thin line in the card colour under it
## and the name centred (shrunk to fit, never under 12).
static func plate(c: CanvasItem, r: Rect2, title: String, col: Color, dim: bool) -> void:
	_ribbon(c, r, Color(0, 0, 0, .6 if not dim else .4))
	_ribbon(c, Rect2(Vector2(r.position.x, r.end.y - 1), Vector2(r.size.x, maxf(1, r.size.y * .07))), Color(col.lightened(.2), .9 if not dim else .35))
	var font: Font = ArenaUI.heading_font()
	# Never under 12 (UI rules 3): a name that still does not fit ends in "…".
	var size: int = int(clampf(r.size.y * .6, 12, 22))
	var tw: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if tw > r.size.x - 6:size = maxi(12, int(size * (r.size.x - 6) / tw))
	while title.length() > 1 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > r.size.x - 4:title = title.left(title.length() - 2) + "…"
	var at := Vector2(r.position.x, r.get_center().y + size * .36)
	c.draw_string(font, at + Vector2(0, 1), title, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size, Color(0, 0, 0, .7))
	c.draw_string(font, at, title, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size, Color(1, .97, .9, .55 if dim else 1.0))

## The picture window: a texture when given, else the icon lit in `glow` on a radial ground
## (`top` in the middle, `bottom` at the edge), darker towards the bottom, with a thin rim.
static func picture(c: CanvasItem, r: Rect2, icon: String, top: Color, bottom: Color, glow: Color, dim: bool, tex: Texture2D = null) -> void:
	var radius: float = maxf(3, r.size.x * .06)
	if dim:top = top.darkened(.45);bottom = bottom.darkened(.45)
	if tex != null:
		fill(c, r, radius, bottom, bottom);c.draw_texture_rect(tex, r.grow(-1), false, Color(1, 1, 1, .5 if dim else 1))
	else:
		var pts: PackedVector2Array = round_points(r, radius)
		var mid: Vector2 = r.get_center() - Vector2(0, r.size.y * .08)
		var far: float = (r.size * .5).length()
		for i in range(pts.size()):
			var p: Vector2 = pts[i];var q: Vector2 = pts[(i + 1) % pts.size()]
			c.draw_polygon(PackedVector2Array([mid, p, q]), PackedColorArray([top, top.lerp(bottom, clampf(p.distance_to(mid) / far, 0, 1)), top.lerp(bottom, clampf(q.distance_to(mid) / far, 0, 1))]))
		VfxArt.glow(c, mid, r.size.x * .42, glow, .1 if dim else .3)
		ArenaIcon.draw(c, r.get_center(), icon, minf(r.size.y * .7, r.size.x * .62), Color(1, 1, 1, .4 if dim else 1))
	# A shade along the bottom and a thin rim lit at the top.
	var low := Rect2(Vector2(r.position.x, r.position.y + r.size.y * .72), Vector2(r.size.x, r.size.y * .28))
	fill(c, low, minf(radius, low.size.y * .5), Color(0, 0, 0, 0), Color(0, 0, 0, .4))
	outline(c, r, radius, Color(glow, .3 if not dim else .12), 1)
	c.draw_line(r.position + Vector2(radius, .5), Vector2(r.end.x - radius, r.position.y + .5), Color(1, 1, 1, .18 if not dim else .06), 1)

## Shapes used by the cards: a rounded rect as a polygon, filled with a top-to-bottom gradient.
static func round_points(r: Rect2, radius: float, steps: int = 5) -> PackedVector2Array:
	radius = clampf(radius, 0, minf(r.size.x, r.size.y) * .5)
	var pts := PackedVector2Array()
	var corners: Array = [[r.position + Vector2(radius, radius), PI], [Vector2(r.end.x - radius, r.position.y + radius), PI * 1.5], [r.end - Vector2(radius, radius), 0.0], [Vector2(r.position.x + radius, r.end.y - radius), PI * .5]]
	for k in corners:
		for i in range(steps + 1):pts.append(k[0] + Vector2.from_angle(k[1] + PI * .5 * i / steps) * radius)
	return pts
static func fill(c: CanvasItem, r: Rect2, radius: float, top: Color, bottom: Color) -> void:
	if r.size.x <= 0 or r.size.y <= 0:return
	var pts: PackedVector2Array = round_points(r, radius);var cols := PackedColorArray()
	for p in pts:cols.append(top.lerp(bottom, (p.y - r.position.y) / r.size.y))
	c.draw_polygon(pts, cols)
static func outline(c: CanvasItem, r: Rect2, radius: float, col: Color, width: float) -> void:
	var pts: PackedVector2Array = round_points(r.grow(-width * .5), radius);pts.append(pts[0])
	c.draw_polyline(pts, col, width, true)
## A strip strongest in the middle, fading out at both ends.
static func _ribbon(c: CanvasItem, r: Rect2, col: Color) -> void:
	var m: float = r.get_center().x;var clear := Color(col, 0)
	c.draw_polygon(PackedVector2Array([r.position, Vector2(m, r.position.y), Vector2(m, r.end.y), Vector2(r.position.x, r.end.y)]), PackedColorArray([clear, col, col, clear]))
	c.draw_polygon(PackedVector2Array([Vector2(m, r.position.y), Vector2(r.end.x, r.position.y), r.end, Vector2(m, r.end.y)]), PackedColorArray([col, clear, clear, col]))

## The band between picture and text: one centred line between two thin rules.
static func band(c: CanvasItem, r: Rect2, text: String, col: Color, dim: bool) -> void:
	var font: Font = ArenaUI.get_theme().default_font
	var size: int = int(clampf(r.size.y * .62, 7, 15))
	var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if tw > r.size.x - 4:size = maxi(6, int(size * (r.size.x - 4) / tw));tw = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var a: float = .5 if dim else 1.0
	var y: float = r.get_center().y;var gap: float = tw * .5 + 5
	if gap < r.size.x * .5 - 6:
		var line := Color(col, .55 * a)
		c.draw_polygon(PackedVector2Array([Vector2(r.position.x + 3, y - .6), Vector2(r.get_center().x - gap, y - .6), Vector2(r.get_center().x - gap, y + .6), Vector2(r.position.x + 3, y + .6)]), PackedColorArray([Color(line, 0), line, line, Color(line, 0)]))
		c.draw_polygon(PackedVector2Array([Vector2(r.get_center().x + gap, y - .6), Vector2(r.end.x - 3, y - .6), Vector2(r.end.x - 3, y + .6), Vector2(r.get_center().x + gap, y + .6)]), PackedColorArray([line, Color(line, 0), Color(line, 0), line]))
	c.draw_string(font, Vector2(r.position.x, y + size * .36), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size, Color(col.lightened(.25), a))

## Wrapped, centred text in rect. lines: [text, color] (a line's colour; numbers in the plain
## lines take `acc`). The size steps down from `size` until every line fits (never cut).
static func text(c: CanvasItem, rect: Rect2, lines: Array, size: int, base: Color, acc: Color, min_size: int = 7) -> void:
	var font: Font = ArenaUI.get_theme().default_font
	var s: int = size;var rows: Array = []
	while true:
		rows = _wrap(font, lines, rect.size.x, s)
		if rows.size() * s * 1.32 <= rect.size.y + s * .32 or s <= min_size:break
		s -= 1
	var line_h: float = s * 1.32
	var y: float = rect.position.y + (rect.size.y - rows.size() * line_h) * .5 + s
	var re := RegEx.new();re.compile("[0-9]+(\\.[0-9]+)?(%p|%|초|G|승)?")
	for row in rows:
		var x: float = rect.position.x + (rect.size.x - float(row.width)) * .5
		var col: Color = row.color
		if col.a > 0:
			c.draw_string(font, Vector2(x, y), row.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)
		else:
			var at: int = 0;var t: String = row.text
			for m in re.search_all(t):
				if m.get_start() > at:x = _piece(c, font, x, y, t.substr(at, m.get_start() - at), s, base)
				x = _piece(c, font, x, y, m.get_string(), s, acc);at = m.get_end()
			if at < t.length():_piece(c, font, x, y, t.substr(at), s, base)
		y += line_h
## Rows {text, width, color}: words joined by spaces, a word too wide broken by characters.
static func _wrap(font: Font, lines: Array, width: float, s: int) -> Array:
	var rows: Array = []
	for line in lines:
		var row: String = ""
		for word in str(line[0]).split(" ", false):
			var next: String = word if row.is_empty() else row + " " + word
			if font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x <= width:row = next;continue
			if not row.is_empty():rows.append(_row(font, row, s, line[1]));row = ""
			while font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > width and word.length() > 1:
				var n: int = word.length() - 1
				while n > 1 and font.get_string_size(word.substr(0, n), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > width:n -= 1
				rows.append(_row(font, word.substr(0, n), s, line[1]));word = word.substr(n)
			row = word
		if not row.is_empty():rows.append(_row(font, row, s, line[1]))
	return rows
static func _row(font: Font, t: String, s: int, col: Color) -> Dictionary:
	return {"text": t, "width": font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x, "color": col}
static func _piece(c: CanvasItem, font: Font, x: float, y: float, t: String, s: int, col: Color) -> float:
	c.draw_string(font, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)
	return x + font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
