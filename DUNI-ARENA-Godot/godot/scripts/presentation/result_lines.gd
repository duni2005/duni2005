class_name ResultLines
extends RefCounted
## Result and reward text, one item per line, each with its icon and colour:
## "(골드) 골드 +500" in gold, "(토큰) 토큰 +1" in blue, losses in red.
## Lines of the text are split at " · " into items.
const GOLD := Color("ffd257")
const TOKEN := Color("7cc4ff")
const LOSS := Color("ff8a8a")
const HEAL := Color("7dea9a")
const OTHER := Color("e6ecfa")

## The icon and colour of one item.
static func style(part: String) -> Array:
	var minus: bool = "-" in part and not "+" in part
	if part.ends_with("없음"):return ["", HEAL]
	if "토큰" in part:return ["gem", LOSS if minus else TOKEN]
	if "골드" in part or part.ends_with(" G") or part.ends_with("G 반환"):return ["gold", LOSS if minus else GOLD]
	if "사망" in part:return ["dead_unit", LOSS]
	if "손실" in part:return ["skull", LOSS]
	# 플레이어 HP (the result's own and the other players') has its heart; a unit's HP the green one.
	if "플레이어 HP" in part or part.begins_with("내 HP") or part.begins_with("상대 HP") or part.begins_with("분신 HP"):return ["player_hp", LOSS if minus else HEAL]
	if "HP" in part:return ["heart", LOSS if minus else HEAL]
	return ["", OTHER]

static func items(text: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for line in text.split("\n", false):
		for part in line.split(" · ", false):out.append(part.strip_edges())
	return out

## BBCode for a RichTextLabel: centred, `per_row` items a line.
static func bbcode(text: String, icon_px: int = 18, per_row: int = 1) -> String:
	var rows: PackedStringArray = []
	for part in items(text):
		var s: Array = style(part);var row: String = ""
		var tex: Texture2D = ArenaIcon.texture(s[0]) if s[0] != "" else null
		if tex != null:row += "[img width=%d height=%d]%s[/img] " % [icon_px, icon_px, tex.resource_path]
		rows.append(row + "[color=#%s]%s[/color]" % [Color(s[1]).to_html(false), part])
	var lines: PackedStringArray = []
	for i in range(0, rows.size(), per_row):lines.append("    ".join(rows.slice(i, i + per_row)))
	return "[center]" + "\n".join(lines) + "[/center]"

## A label that shows `text` that way.
static func label(font_size: int = 17) -> RichTextLabel:
	var r := RichTextLabel.new();r.bbcode_enabled = true;r.fit_content = true;r.scroll_active = false;r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.add_theme_font_override("normal_font", ArenaUI.heading_font());r.add_theme_font_size_override("normal_font_size", font_size)
	r.add_theme_constant_override("line_separation", 4);r.add_theme_color_override("font_outline_color", Color(0, 0, 0, .7));r.add_theme_constant_override("outline_size", 3)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE;r.custom_minimum_size.x = 220
	return r
