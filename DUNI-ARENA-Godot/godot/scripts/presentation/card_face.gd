class_name CardFace
extends RefCounted
## Drawing parts shared by the strategy card (StrategyCardArt) and the item card (ItemCardArt):
## a clean frame, the name plate at the top centre, the picture window, the centred band line
## and the body text that shrinks until it fits its box. Numbers in the body are drawn in the
## accent colour. Every size is a fraction of the card, so one layout serves small and large.

## The card body and frame: a dark body with a touch of the card colour, a thin rim in the card
## colour and a faint second line inside it. hot (a held card): a brighter, thicker rim.
## wave (alpha > 0): that tone rises over the body in moving waves (CardWave; `offset` 0-1 picks
## the card's own stretch of it) and the rim fades down into a darker partner of its colour.
static func frame(c: CanvasItem, r: Rect2, body: Color, rim: Color, dim: bool, hot: bool, wave: Color = Color(0, 0, 0, 0), offset: float = 0) -> void:
	var w: float = r.size.x;var radius: float = maxf(4, w * .05)
	fill(c, Rect2(r.position + Vector2(0, maxf(2, w * .02)), r.size), radius, Color(0, 0, 0, .4), Color(0, 0, 0, .4))
	var face: Color = body.darkened(.3) if dim else body
	fill(c, r, radius, face, face)
	var tex: Texture2D = CardWave.texture() if wave.a > 0 else null
	if tex != null:
		var pts: PackedVector2Array = round_points(r.grow(-1), radius - 1);var uvs := PackedVector2Array();var cols := PackedColorArray()
		var tint: Color = Color(wave.r * 1.33, wave.g * 1.33, wave.b * 1.33, wave.a * (.45 if dim else 1.0))
		for p in pts:uvs.append(Vector2(offset * .5 + (p.x - r.position.x) / r.size.x * .5, (p.y - r.position.y) / r.size.y));cols.append(tint)
		c.draw_polygon(pts, cols, uvs, tex)
	var line: Color = rim.lightened(.15) if hot else rim.darkened(.2)
	var line_w: float = maxf(1.5, w * (.028 if hot else .014))
	if wave.a > 0:
		var edge: Array = ArenaUI.rim_line(r, radius, line_w, Color(rim.lightened(.1) if hot else rim, .4 if dim else 1.0))
		c.draw_polyline_colors(edge[0], edge[1], line_w, true)
	else:outline(c, r, radius, Color(line, .4 if dim else 1.0), line_w)
	var gap: float = maxf(3, w * .035)
	outline(c, r.grow(-gap), radius - gap * .6, Color(rim, .1 if dim else .2), 1)

## The name: centred (shrunk to fit, never under 12) over a short line in the card colour.
static func plate(c: CanvasItem, r: Rect2, title: String, col: Color, dim: bool) -> void:
	c.draw_rect(Rect2(Vector2(r.get_center().x - r.size.x * .2, r.end.y - 1), Vector2(r.size.x * .4, 1)), Color(col, .45 if not dim else .2))
	var font: Font = ArenaUI.heading_font()
	# Never under 12 (UI rules 3): a name that still does not fit ends in "…".
	var size: int = int(clampf(r.size.y * .6, 12, 22))
	var tw: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if tw > r.size.x - 6:size = maxi(12, int(size * (r.size.x - 6) / tw))
	while title.length() > 1 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > r.size.x - 4:title = title.left(title.length() - 2) + "…"
	c.draw_string(font, Vector2(r.position.x, r.get_center().y + size * .36), title, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size, Color("f1ece2", .5 if dim else 1.0))

## The picture window: a texture when given, else the icon, on a darker ground of the card colour.
static func picture(c: CanvasItem, r: Rect2, icon: String, ground: Color, rim: Color, dim: bool, tex: Texture2D = null) -> void:
	var radius: float = maxf(3, r.size.x * .04)
	fill(c, r, radius, ground.darkened(.4) if dim else ground, ground.darkened(.4) if dim else ground)
	if tex != null:c.draw_texture_rect(tex, r.grow(-1), false, Color(1, 1, 1, .5 if dim else 1))
	else:ArenaIcon.draw(c, r.get_center(), icon, minf(r.size.y * .7, r.size.x * .62), Color(1, 1, 1, .4 if dim else 1))
	outline(c, r, radius, Color(rim, .1 if dim else .22), 1)

## Shapes used by the cards: a rounded rect as a polygon (fill: top to bottom colour).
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
## The band between picture and text: one centred line between two thin rules.
static func band(c: CanvasItem, r: Rect2, text: String, col: Color, dim: bool) -> void:
	var font: Font = ArenaUI.get_theme().default_font
	var size: int = int(clampf(r.size.y * .62, 7, 15))
	var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if tw > r.size.x - 4:size = maxi(6, int(size * (r.size.x - 4) / tw));tw = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var a: float = .5 if dim else 1.0
	var y: float = r.get_center().y;var gap: float = tw * .5 + 5
	if gap < r.size.x * .5 - 6:
		c.draw_line(Vector2(r.position.x + 3, y), Vector2(r.get_center().x - gap, y), Color(col, .35 * a), 1)
		c.draw_line(Vector2(r.get_center().x + gap, y), Vector2(r.end.x - 3, y), Color(col, .35 * a), 1)
	c.draw_string(font, Vector2(r.position.x, y + size * .36), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size, Color(col.lightened(.25), a))

## Wrapped, centred text in rect. lines: [text, color, box] (a line's colour; in the plain lines,
## colour alpha 0, game terms take their own colour and icon, other numbers Keywords.NUMBER, "(…)"
## and cooldowns Keywords.FAINT: Keywords.pieces). box > 0: the line sits in that rounded box (an
## item effect: its name and text), rimmed in `acc`. The size steps down from `size` until every
## line fits (never cut).
static func text(c: CanvasItem, rect: Rect2, lines: Array, size: int, base: Color, acc: Color, min_size: int = 7) -> void:
	var font: Font = ArenaUI.get_theme().default_font
	# A term and its value stay on one line (no-break spaces inside them).
	lines = lines.map(func(l):return [_glue(str(l[0])) if l[1].a == 0 else str(l[0]), l[1], int(l[2]) if l.size() > 2 else 0])
	var s: int = size;var rows: Array = [];var layout: Dictionary = {}
	while true:
		rows = _wrap(font, lines, rect.size.x, s)
		layout = _layout(rows, s)
		if float(layout.height) <= rect.size.y + s * .32 or s <= min_size:break
		s -= 1
	var top: float = rect.position.y + (rect.size.y - float(layout.height)) * .5
	for box in layout.boxes:
		var r := Rect2(Vector2(rect.position.x, top + box[0]), Vector2(rect.size.x, box[1] - box[0]))
		fill(c, r, maxf(3, s * .4), Color(0, 0, 0, .32 * base.a), Color(0, 0, 0, .32 * base.a))
		outline(c, r, maxf(3, s * .4), Color(acc, .3 * base.a), 1)
	for i in range(rows.size()):
		var row: Dictionary = rows[i]
		var x: float = rect.position.x + (rect.size.x - float(row.width)) * .5
		var y: float = top + float(layout.ys[i])
		var col: Color = row.color
		if col.a > 0:
			c.draw_string(font, Vector2(x, y), row.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, col);continue
		for part in Keywords.pieces(row.text, int(row.depth)):
			var tint: Color = Keywords.piece_color(part, base);tint.a = base.a
			if part.kind == "term":
				Keywords.draw_icon(c, Vector2(x + s * .5, y - s * .36), int(part.term), s, base.a);x += s * ICON_W
			elif part.kind == "cool":
				c.draw_texture_rect(Keywords.cooldown_icon(), Rect2(Vector2(x + s * .08, y - s * .86), Vector2.ONE * s * .9), false, tint);x += s * ICON_W
			x = _piece(c, font, x, y, str(part.text), s, tint)
## Row baselines (from the top) and the boxes [top, bottom] around boxed rows; the total height.
static func _layout(rows: Array, s: int) -> Dictionary:
	var line_h: float = s * 1.32;var pad: float = s * .4;var gap: float = s * .35
	var ys: Array = [];var boxes: Array = [];var y: float = 0;var prev: int = 0
	for row in rows:
		var b: int = int(row.box)
		if b != prev:
			if prev > 0:y += pad;boxes[-1][1] = y
			if b > 0 or prev > 0:y += gap if not ys.is_empty() else 0.0
			if b > 0:boxes.append([y, y]);y += pad
			prev = b
		ys.append(y + s);y += line_h
	if prev > 0:y += pad;boxes[-1][1] = y
	return {"ys": ys, "boxes": boxes, "height": y}
## Room an inline term icon takes, in font sizes.
const ICON_W: float = 1.1
const NBSP: String = "\u00a0"
static func _glue(t: String) -> String:
	var cool := RegEx.create_from_string(Keywords.COOLDOWN)
	var out: String = "";var at: int = 0
	# A cooldown is one word too.
	for m in cool.search_all(t):
		out += _glue_terms(t.substr(at, m.get_start() - at)) + m.get_string().replace(" ", NBSP);at = m.get_end()
	return out + _glue_terms(t.substr(at))
static func _glue_terms(t: String) -> String:
	var out: String = ""
	for part in Keywords.spans(t):out += str(part.text).replace(" ", NBSP) if int(part.term) >= 0 else str(part.text)
	return out
## Rows {text, width, color, box, depth}: words joined by spaces, a word too wide broken by
## characters. A boxed row is narrower by the box padding. depth: "(" open at the row's start.
static func _wrap(font: Font, lines: Array, width: float, s: int) -> Array:
	var rows: Array = []
	for line in lines:
		var row: String = "";var box: int = line[2];var depth: int = 0
		var w: float = width - (s * .8 if box > 0 else 0.0)
		for word in str(line[0]).split(" ", false):
			var next: String = word if row.is_empty() else row + " " + word
			if _width(font, next, s, line[1]) <= w:row = next;continue
			if not row.is_empty():rows.append(_row(font, row, s, line[1], box, depth));depth = Keywords.depth_after(row, depth);row = ""
			while font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > w and word.length() > 1:
				var n: int = word.length() - 1
				while n > 1 and font.get_string_size(word.substr(0, n), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > w:n -= 1
				rows.append(_row(font, word.substr(0, n), s, line[1], box, depth));depth = Keywords.depth_after(word.substr(0, n), depth);word = word.substr(n)
			row = word
		if not row.is_empty():rows.append(_row(font, row, s, line[1], box, depth))
	return rows
static func _row(font: Font, t: String, s: int, col: Color, box: int = 0, depth: int = 0) -> Dictionary:
	return {"text": t, "width": _width(font, t, s, col), "color": col, "box": box, "depth": depth}
## Text width plus the inline icons of its terms and cooldowns (plain lines only).
static func _width(font: Font, t: String, s: int, col: Color) -> float:
	if col.a != 0:return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	var w: float = 0
	for p in Keywords.pieces(t):
		w += font.get_string_size(str(p.text), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x + (s * ICON_W if p.kind in ["term", "cool"] else 0.0)
	return w
static func _piece(c: CanvasItem, font: Font, x: float, y: float, t: String, s: int, col: Color) -> float:
	c.draw_string(font, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)
	return x + font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
