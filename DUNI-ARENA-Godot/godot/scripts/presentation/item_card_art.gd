class_name ItemCardArt
extends RefCounted
## An item drawn as a card (the shop and inventory details), in the strategy card's style
## (CardFace): the name plate at the top centre, the item icon in the picture, the grade in the
## centre band ("◆◆ 희귀", "소모품"), the effect below, and a 대가 line in red when it has one.
## The frame takes the grade colour (a fully enhanced item: gold).
static func draw(c: CanvasItem, rect: Rect2, kind: StringName, data: ItemData, grade_color: Color = Color(0, 0, 0, 0)) -> void:
	if data == null:return
	var w: float = rect.size.x;var h: float = rect.size.y
	var col: Color = grade_color if grade_color.a > 0 else Color("c9b48a") if data.consumable else ItemCatalog.grade_color(kind)
	CardFace.frame(c, rect, Color("12161f").lerp(col, .09), col, false, false)
	var inset: float = maxf(3, w * .06)
	var plate := Rect2(rect.position + Vector2(inset * .7, h * .035), Vector2(w - inset * 1.4, h * .085))
	var pic := Rect2(Vector2(rect.position.x + inset, plate.end.y + h * .02), Vector2(w - inset * 2, h * .34))
	var band := Rect2(Vector2(rect.position.x + inset * .6, pic.end.y + h * .015), Vector2(w - inset * 1.2, h * .07))
	CardFace.picture(c, pic, String(kind), Color("0a0d14").lerp(col, .12), col, false)
	CardFace.plate(c, plate, data.display_name, col, false)
	var rank: int = ItemCatalog.grade_rank(kind)
	CardFace.band(c, band, "소모품" if data.consumable else "%s %s" % ["◆".repeat(maxi(1, rank + 1)), ItemCatalog.grade_name(kind)], col, false)
	var cost: String = ItemCatalog.cost_text(kind)
	# One line per stat; each effect in its own box: its [이름] in the grade colour, then its text.
	var lines: Array = []
	var parts: Dictionary = ItemCatalog.sections(data)
	for t in parts.stats:lines.append([t, Color(0, 0, 0, 0)])
	for i in range(parts.effects.size()):
		lines.append([parts.effects[i][0], col.lightened(.35), i + 1]);lines.append([parts.effects[i][1], Color(0, 0, 0, 0), i + 1])
	if not cost.is_empty():lines.append([cost, ArenaUI.COST_RED])
	var body := Rect2(Vector2(rect.position.x + inset * 1.2, band.end.y + h * .025), Vector2(w - inset * 2.4, rect.end.y - band.end.y - h * .06))
	CardFace.text(c, body, lines, int(clampf(w * .068, 9, 17)), Color("c6cddd"), col.lightened(.35))

## The description as controls (codex detail): the stat lines, then each effect in its own box —
## its [이름] in the grade colour over its text (docs/rules/DESCRIPTION_RULES.md).
static func details(data: ItemData, font_size: int, col: Color, base: Color = Color("dfe6f6")) -> VBoxContainer:
	var column := VBoxContainer.new();column.add_theme_constant_override("separation", 6)
	var parts: Dictionary = ItemCatalog.sections(data)
	if not parts.stats.is_empty():column.add_child(Keywords.label("\n".join(parts.stats), font_size, base))
	for e in parts.effects:
		var panel := PanelContainer.new();panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new();style.bg_color = Color(0, 0, 0, .32);style.border_color = Color(col, .35);style.set_border_width_all(1);style.set_corner_radius_all(6)
		style.content_margin_left = 8;style.content_margin_right = 8;style.content_margin_top = 5;style.content_margin_bottom = 6
		panel.add_theme_stylebox_override("panel", style)
		var inner := VBoxContainer.new();inner.add_theme_constant_override("separation", 1);panel.add_child(inner)
		var title := Label.new();title.text = e[0];title.add_theme_font_size_override("font_size", font_size);title.add_theme_color_override("font_color", col.lightened(.35));inner.add_child(title)
		inner.add_child(Keywords.label(e[1], font_size, base))
		column.add_child(panel)
	return column
