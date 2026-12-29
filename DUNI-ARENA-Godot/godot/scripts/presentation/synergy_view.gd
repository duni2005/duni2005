class_name SynergyView
extends RefCounted
## 시너지 on screen: a tappable chip (emblem + name), the description sheet it opens, and the
## deployment tracker down the right edge of the screen (lit emblems with counts, like an auto
## battler's trait list).

## Emblem + name; tapping it opens the synergy's description.
class Chip extends Control:
	var key: StringName
	var count: int = -1
	var font_size: int = 12
	func _init(synergy: StringName, size_px: int = 12) -> void:
		key = synergy;font_size = size_px;mouse_filter = Control.MOUSE_FILTER_STOP;mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var h: float = font_size + 10;var w: float = h + 6 + ArenaUI.heading_font().get_string_size(SynergyCatalog.name_of(key), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 10
		custom_minimum_size = Vector2(w, h);tooltip_text = "시너지 · " + SynergyCatalog.name_of(key)
	func _draw() -> void:
		var col: Color = SynergyCatalog.color_of(key);var h: float = size.y
		draw_style_box(ArenaUI.box(Color(col, .12), Color(col, .55)), Rect2(Vector2(h * .5, 2), Vector2(size.x - h * .5, h - 4)))
		SynergyCatalog.draw_badge(self, Vector2(h * .5, h * .5), h * .5, key, true)
		draw_string(ArenaUI.heading_font(), Vector2(h + 6, h * .5 + font_size * .36), SynergyCatalog.name_of(key), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col.lightened(.3))
	func _gui_input(event: InputEvent) -> void:
		if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT or event is InputEventScreenTouch) and not event.pressed:
			accept_event();SynergyView.open_detail(self, key, count)

## The run on screen (set by the deployment screen), for the run-long synergy lines.
static var run: RunState = null
## 칠흑's offering circle on the deployment field (board space): a slow-turning rune ring.
static func draw_offering(canvas: CanvasItem, at: Vector2, radius: float, time: float) -> void:
	var col := Color("8d7ad0")
	canvas.draw_circle(at, radius, Color(Color("1a1026"), .55))
	VfxArt.glow(canvas, at, radius * 1.4, col, .25 + .08 * sin(time * 2))
	canvas.draw_arc(at, radius, 0, TAU, 48, Color(col, .9), 3, true);canvas.draw_arc(at, radius * .72, 0, TAU, 40, Color(col, .6), 1.5, true)
	for i in range(6):
		var a: float = time * .6 + i * TAU / 6;var p: Vector2 = at + Vector2.from_angle(a) * radius * .86
		canvas.draw_colored_polygon(PackedVector2Array([p + Vector2.from_angle(a) * 6, p + Vector2.from_angle(a + PI / 2) * 4, p - Vector2.from_angle(a) * 6, p - Vector2.from_angle(a + PI / 2) * 4]), Color("cbb8ff"))
	var star := PackedVector2Array()
	for i in range(6):star.append(at + Vector2.from_angle(-time * .4 + i * TAU * 2 / 5) * radius * .62)
	canvas.draw_polyline(star, Color(col, .7), 1.5, true)
	var font: Font = ArenaUI.heading_font();var label: String = "재물";var w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	canvas.draw_string(font, at + Vector2(-w * .5, radius + 18), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("cbb8ff"))
## A small emblem with its count (custom battle team rows); tapping opens the sheet.
class Mini extends Control:
	var row: Dictionary
	func _init(data: Dictionary) -> void:
		row = data;custom_minimum_size = Vector2(40, 22);mouse_filter = Control.MOUSE_FILTER_STOP;mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = "%s %d단계 · %d명" % [SynergyCatalog.name_of(row.key), row.tier, row.count]
	func _draw() -> void:
		SynergyCatalog.draw_badge(self, Vector2(11, 11), 10, row.key, row.tier > 0, 10)
		draw_string(ArenaUI.heading_font(), Vector2(24, 16), str(row.count), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, SynergyCatalog.color_of(row.key).lightened(.3))
	## A tap opens the synergy's sheet; a drag (the row scrolling) does not.
	var press_at: Vector2 = Vector2.INF
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT or event is InputEventScreenTouch:
			var at: Vector2 = get_global_transform_with_canvas() * event.position
			if event.pressed:press_at = at;return
			if press_at.distance_to(at) < 12:accept_event();SynergyView.open_detail(self, row.key, row.count)
			press_at = Vector2.INF
## 검투사's 검의 왕 spot on the deployment field (board space): a golden ring of blades.
## 감시탑: the back row (left) and front row (right) of the deployment zone, split by a dashed line.
static func draw_tower_line(canvas: CanvasItem, x: float) -> void:
	var col := Color("dfe6f2")
	for y in range(48, 752, 24):canvas.draw_line(Vector2(x, y), Vector2(x, y + 12), Color(col, .8), 4, true)
	var font: Font = ArenaUI.heading_font()
	canvas.draw_string(font, Vector2(x - 166, 76), "후열", HORIZONTAL_ALIGNMENT_CENTER, 156, 30, Color(col, .9))
	canvas.draw_string(font, Vector2(x + 10, 76), "앞열", HORIZONTAL_ALIGNMENT_CENTER, 156, 30, Color(col, .9))
static func draw_king_spot(canvas: CanvasItem, at: Vector2, radius: float, time: float) -> void:
	var col := Color("ffd36b")
	canvas.draw_circle(at, radius, Color(Color("3a2a10"), .45))
	VfxArt.glow(canvas, at, radius * 1.3, col, .22 + .08 * sin(time * 2.5))
	canvas.draw_arc(at, radius, 0, TAU, 48, Color(col, .95), 3, true)
	for i in range(8):
		var a: float = i * TAU / 8 + time * .3;var p: Vector2 = at + Vector2.from_angle(a) * radius
		canvas.draw_line(p, p + Vector2.from_angle(a) * 10, Color("fff3c0"), 2.5, true)
	# A crown in the middle.
	var crown := PackedVector2Array([at + Vector2(-16, 8), at + Vector2(-16, -6), at + Vector2(-8, 2), at + Vector2(0, -12), at + Vector2(8, 2), at + Vector2(16, -6), at + Vector2(16, 8)])
	canvas.draw_colored_polygon(crown, Color(col, .85))
	var font: Font = ArenaUI.heading_font();var label: String = "검의 왕";var w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	canvas.draw_string(font, at + Vector2(-w * .5, radius + 18), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ffe6a0"))
## A row of chips for a unit's synergies.
static func chips(type_id: int, size_px: int = 12) -> HFlowContainer:
	var row := HFlowContainer.new();row.add_theme_constant_override("h_separation", 6);row.add_theme_constant_override("v_separation", 4)
	for key in SynergyCatalog.of(type_id):row.add_child(Chip.new(key, size_px))
	return row

## The description sheet: emblem, name, text, each step (the reached ones lit when `count` is
## given) and the units that have it. Closes on ✕ or the backdrop.
static func open_detail(host: Node, key: StringName, count: int = -1) -> Control:
	# A phone tap arrives as a touch and as the mouse click made from it: one sheet only.
	# Over the host's own layer (a window on a CanvasLayer, as 길드 계획) or else the whole window.
	var parent: Node = host.get_window();var up: Node = host.get_parent()
	while up != null and up != parent:
		if up is CanvasLayer:parent = up;break
		up = up.get_parent()
	var open: Node = parent.get_node_or_null("SynergyDetail")
	if open != null and not open.is_queued_for_deletion():return open
	var sheet := Control.new();sheet.name = "SynergyDetail";sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);sheet.mouse_filter = Control.MOUSE_FILTER_STOP;sheet.z_index = 60
	parent.add_child(sheet)
	sheet.add_to_group(DragScroll.MODAL)
	var backdrop := ColorRect.new();backdrop.color = Color(0, 0, .02, .6);backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);sheet.add_child(backdrop)
	backdrop.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:sheet.queue_free())
	var col: Color = SynergyCatalog.color_of(key)
	var panel := PanelContainer.new();var style: StyleBoxFlat = ArenaUI.window_style();style.border_color = col.darkened(.2);panel.add_theme_stylebox_override("panel", style);sheet.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:margin.add_theme_constant_override("margin_" + side, 14)
	panel.add_child(margin)
	var box := VBoxContainer.new();box.add_theme_constant_override("separation", 8);margin.add_child(box)
	var head := HBoxContainer.new();head.add_theme_constant_override("separation", 10);box.add_child(head)
	var emblem := Control.new();emblem.custom_minimum_size = Vector2(52, 52);emblem.draw.connect(func():SynergyCatalog.draw_badge(emblem, Vector2(26, 26), 25, key, count < 0 or SynergyCatalog.tier(key, count) > 0, 22));head.add_child(emblem)
	var names := VBoxContainer.new();names.size_flags_horizontal = Control.SIZE_EXPAND_FILL;names.alignment = BoxContainer.ALIGNMENT_CENTER;head.add_child(names)
	var title := Label.new();title.text = SynergyCatalog.name_of(key) + (" 메인 시너지" if SynergyCatalog.is_main(key) else " 서브 시너지");title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 20);title.add_theme_color_override("font_color", col.lightened(.3));names.add_child(title)
	var units: Array = UnitRarity.sorted(CharacterCatalog.playable().filter(func(t):return key in SynergyCatalog.of(t)))
	var steps: Array = SynergyCatalog.steps(key);var reached: int = SynergyCatalog.tier(key, count) if count >= 0 else 0
	var sub := Label.new();sub.add_theme_font_size_override("font_size", 11);sub.add_theme_color_override("font_color", ArenaUI.MUTED);names.add_child(sub)
	if count < 0:sub.text = "유닛 %d종 · 단계 %s명" % [units.size(), " / ".join(steps.map(func(n):return str(n)))]
	elif reached >= steps.size():sub.text = "출전 %d명 · 최고 단계" % count
	else:sub.text = "출전 %d명 · 다음 단계까지 %d명" % [count, int(steps[reached]) - count]
	var close := ArenaUI.nav_button("close", sheet.queue_free);close.custom_minimum_size = Vector2(40, 40);head.add_child(close)
	# The step track: a marker per step, filled up to the deployed count.
	if count >= 0:box.add_child(_track(key, count))
	box.add_child(describe(key, 13))
	# The run's own state of it (신성, 월급, 재물, 마법 토큰).
	var state: String = ""
	if run != null:
		if key == SynergyCatalog.LIGHT and run.tower != null:state = "신성 %d" % SynergyCatalog.divinity(run)
		else:state = {SynergyCatalog.CITY: "일당 %d · 피로 %d" % [SynergyCatalog.salary(run), SynergyCatalog.fatigue(run)], SynergyCatalog.JET: "재물 스택 %d" % int(run.synergy_state.get("offerings", 0)), SynergyCatalog.MAGIC: "마법 토큰 %d개" % SynergyCatalog.magic_tokens(run)}.get(key, "")
	if not state.is_empty():
		var chip := PanelContainer.new();var chip_style: StyleBoxFlat = ArenaUI.box(Color(col, .14), Color(col, .6));chip_style.content_margin_left = 8;chip_style.content_margin_right = 8;chip_style.content_margin_top = 3;chip_style.content_margin_bottom = 3;chip.add_theme_stylebox_override("panel", chip_style);box.add_child(chip)
		var now := Label.new();now.text = state;now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;now.add_theme_font_size_override("font_size", 12);now.add_theme_color_override("font_color", col.lightened(.35));chip.add_child(now)
	if key == SynergyCatalog.CITY:
		var more := Button.new();more.name = "ListButton";more.text = "일당 보상 보기";more.focus_mode = Control.FOCUS_NONE
		more.custom_minimum_size = Vector2(0, 48);more.add_theme_font_size_override("font_size", 14);ArenaUI.secondary(more);box.add_child(more)
		more.pressed.connect(func():_open_list(sheet, key))
	var later: String = SynergyCatalog.DEFS[key].get("later", "") if SynergyCatalog.DEFS.has(key) else ""
	if not later.is_empty():
		var soon := Label.new();soon.text = "준비 중 · " + later;soon.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;soon.add_theme_font_size_override("font_size", 11);soon.add_theme_color_override("font_color", Color(ArenaUI.MUTED, .8));box.add_child(soon)
	_section(box, "단계별 효과", col)
	box.add_child(step_rows(key, reached))
	_section(box, "유닛", col)
	var faces := HFlowContainer.new();faces.add_theme_constant_override("h_separation", 6);faces.add_theme_constant_override("v_separation", 4);box.add_child(faces)
	for t in units:
		var cell := VBoxContainer.new();cell.add_theme_constant_override("separation", 1);cell.custom_minimum_size.x = 52;faces.add_child(cell)
		var face := Control.new();face.custom_minimum_size = Vector2(30, 30);face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER;var tt: int = t
		face.draw.connect(func():UnitIcon.draw(face, Rect2(Vector2.ZERO, Vector2(30, 30)), tt));cell.add_child(face)
		var nm := Label.new();nm.text = CharacterCatalog.all()[t].display_name;nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;nm.clip_text = true;nm.custom_minimum_size.x = 52;nm.add_theme_font_size_override("font_size", 9);nm.add_theme_color_override("font_color", ArenaUI.MUTED);cell.add_child(nm)
	var place := func():
		var view: Vector2 = sheet.get_viewport_rect().size;var w: float = minf(420, view.x - 24)
		panel.size = Vector2(w, 0);panel.reset_size();panel.size.x = w;panel.position = (view - panel.size) * .5
	panel.minimum_size_changed.connect(func():place.call_deferred());place.call_deferred()
	if UiMotion.enabled:panel.modulate.a = 0;sheet.create_tween().tween_property(panel, "modulate:a", 1.0, .16)
	return sheet
## 도시 보상 (the 월급 table) over the sheet.
static func _open_list(sheet: Control, key: StringName) -> void:
	if sheet.get_node_or_null("List") != null:return
	var col: Color = SynergyCatalog.color_of(key)
	var layer := Control.new();layer.name = "List";layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);layer.mouse_filter = Control.MOUSE_FILTER_STOP;sheet.add_child(layer)
	var dim := ColorRect.new();dim.color = Color(0, 0, .02, .5);dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);layer.add_child(dim)
	dim.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:layer.queue_free())
	var panel := PanelContainer.new();var style: StyleBoxFlat = ArenaUI.window_style();style.border_color = col.darkened(.2);panel.add_theme_stylebox_override("panel", style);layer.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:margin.add_theme_constant_override("margin_" + side, 14)
	panel.add_child(margin)
	var box := VBoxContainer.new();box.add_theme_constant_override("separation", 5);margin.add_child(box)
	var head := HBoxContainer.new();box.add_child(head)
	var title := Label.new();title.text = "일당 보상";title.size_flags_horizontal = Control.SIZE_EXPAND_FILL;title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 18);title.add_theme_color_override("font_color", col.lightened(.3));head.add_child(title)
	var close := ArenaUI.nav_button("close", layer.queue_free);close.custom_minimum_size = Vector2(40, 40);head.add_child(close)
	var row := func(left: String, right: String, lit: bool = false, dim_row: bool = false):
		var line := HBoxContainer.new();line.add_theme_constant_override("separation", 8);box.add_child(line)
		var a := Label.new();a.text = left;a.custom_minimum_size.x = 64 if key == SynergyCatalog.CITY else 0;a.add_theme_font_override("font", ArenaUI.heading_font());a.add_theme_font_size_override("font_size", 12);a.add_theme_color_override("font_color", col.lightened(.35) if lit else Color(col, .85));line.add_child(a)
		var b := Label.new();b.text = right;b.size_flags_horizontal = Control.SIZE_EXPAND_FILL;b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;b.add_theme_font_size_override("font_size", 12);b.add_theme_color_override("font_color", col.lightened(.45) if lit else (ArenaUI.MUTED if dim_row else Color("dfe5f5")));line.add_child(b)
	_note(box, "청산하면 모인 일당만큼 받습니다.")
	var stack: int = SynergyCatalog.salary(run) if run != null else 0
	var reached: int = SynergyCatalog.SALARY_PAY.find(SynergyCatalog.SALARY_PAY.filter(func(r):return stack >= int(r[0])).front()) if stack > 0 else -1
	for i in range(SynergyCatalog.SALARY_PAY.size()):
		var r: Array = SynergyCatalog.SALARY_PAY[i];var parts: Array = ["%s G" % ArenaUI.grouped(int(r[1]))]
		if int(r[2]) > 0:parts.append("토큰 %d" % int(r[2]))
		for pair in r[3]:parts.append("%s %d" % ["일반~영웅" if pair[0] == &"mixed" else ItemTuning.GRADE_NAMES[pair[0]], int(pair[1])])
		row.call("일당 %d+" % int(r[0]), " · ".join(parts), i == reached)
	var place := func():
		var view: Vector2 = layer.get_viewport_rect().size;var w: float = minf(400, view.x - 32)
		panel.size = Vector2(w, 0);panel.reset_size();panel.size.x = w;panel.position = (view - panel.size) * .5
	panel.minimum_size_changed.connect(func():place.call_deferred());place.call_deferred()
static func _note(box: VBoxContainer, text: String) -> void:
	var note := Label.new();note.text = text;note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;note.add_theme_font_size_override("font_size", 11);note.add_theme_color_override("font_color", ArenaUI.MUTED);box.add_child(note)
## The description: the first paragraph as the summary, each "이름: 설명" paragraph as a tinted
## block with its name in the synergy colour, any other paragraph as a plain line.
static func describe(key: StringName, font_size: int = 13) -> VBoxContainer:
	var col: Color = SynergyCatalog.color_of(key)
	var out := VBoxContainer.new();out.add_theme_constant_override("separation", 6)
	var named := RegEx.create_from_string("^([^:.]{1,14}): (.+)$")
	var paragraphs: PackedStringArray = _text(key).split("\n", false)
	for i in range(paragraphs.size()):
		var m: RegExMatch = named.search(paragraphs[i]) if i > 0 else null
		if m == null:
			var line := Label.new();line.text = paragraphs[i];line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;line.add_theme_font_size_override("font_size", font_size if i == 0 else font_size - 1);line.add_theme_constant_override("line_spacing", 2)
			line.add_theme_color_override("font_color", Color("eef2fb") if i == 0 else Color("c3cbe0"));out.add_child(line);continue
		var block := PanelContainer.new();var style: StyleBoxFlat = ArenaUI.box(Color(col, .1), Color(col, .35));style.border_width_top = 0;style.border_width_right = 0;style.border_width_bottom = 0;style.border_width_left = 3
		style.set_corner_radius_all(4);style.content_margin_left = 10;style.content_margin_right = 8;style.content_margin_top = 5;style.content_margin_bottom = 6;block.add_theme_stylebox_override("panel", style);out.add_child(block)
		var inner := VBoxContainer.new();inner.add_theme_constant_override("separation", 2);block.add_child(inner)
		var name := Label.new();name.text = m.get_string(1);name.add_theme_font_override("font", ArenaUI.heading_font());name.add_theme_font_size_override("font_size", font_size);name.add_theme_color_override("font_color", col.lightened(.35));inner.add_child(name)
		var body := Label.new();body.text = m.get_string(2);body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;body.add_theme_font_size_override("font_size", font_size - 1);body.add_theme_constant_override("line_spacing", 2);body.add_theme_color_override("font_color", Color("c3cbe0"));inner.add_child(body)
	return out
## One row per step: a pill with the units it needs (lit up to `reached`) and the step's effect.
static func step_rows(key: StringName, reached: int = 0, font_size: int = 13) -> VBoxContainer:
	var col: Color = SynergyCatalog.color_of(key);var steps: Array = SynergyCatalog.steps(key)
	var rows := VBoxContainer.new();rows.add_theme_constant_override("separation", 6)
	for i in range(steps.size()):
		var lit: bool = i < reached
		var row := HBoxContainer.new();row.add_theme_constant_override("separation", 8);rows.add_child(row)
		var pill := Control.new();pill.custom_minimum_size = Vector2(30, 22);pill.size_flags_vertical = Control.SIZE_SHRINK_BEGIN;var need: int = int(steps[i])
		pill.draw.connect(func():
			var b: StyleBoxFlat = ArenaUI.box(col.darkened(.15) if lit else Color("0d1322"), col.lightened(.2) if lit else Color(col, .45));b.set_corner_radius_all(11);pill.draw_style_box(b, Rect2(Vector2.ZERO, pill.size))
			var f: Font = ArenaUI.heading_font();var w: float = f.get_string_size(str(need), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			pill.draw_string(f, Vector2((pill.size.x - w) * .5, 16), str(need), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("0b1020") if lit else Color(col, .8)))
		row.add_child(pill)
		# The step's first effect on top; the rest (special effects) under it, smaller.
		var parts: PackedStringArray = SynergyCatalog.step_text(key, i + 1).split(" · ", true, 1)
		var lines := VBoxContainer.new();lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL;lines.add_theme_constant_override("separation", 0);row.add_child(lines)
		var line := Label.new();line.text = parts[0];line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_size_override("font_size", font_size);line.add_theme_color_override("font_color", col.lightened(.4) if lit else Color("dfe5f5"));lines.add_child(line)
		if parts.size() > 1:
			var more := Label.new();more.text = parts[1];more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			more.add_theme_font_size_override("font_size", font_size - 1);more.add_theme_color_override("font_color", col.lightened(.2) if lit else Color("98a2bc"));lines.add_child(more)
	return rows
## A small section heading with a rule.
static func _section(box: VBoxContainer, text: String, col: Color) -> void:
	var label := Label.new();label.text = text;label.add_theme_font_override("font", ArenaUI.heading_font());label.add_theme_font_size_override("font_size", 13);label.add_theme_color_override("font_color", col.lightened(.2))
	var rule := StyleBoxFlat.new();rule.bg_color = Color.TRANSPARENT;rule.border_color = Color(col, .3);rule.border_width_bottom = 1;rule.content_margin_top = 4;rule.content_margin_bottom = 2;label.add_theme_stylebox_override("normal", rule);box.add_child(label)
## The step track: markers at each step on a bar filled to `count`.
static func _track(key: StringName, count: int) -> Control:
	var track := Control.new();track.custom_minimum_size = Vector2(0, 26);var col: Color = SynergyCatalog.color_of(key);var steps: Array = SynergyCatalog.steps(key)
	track.draw.connect(func():
		var top: int = int(steps.back());var x0: float = 10;var x1: float = track.size.x - 10;var y: float = 13
		var at := func(n: float) -> float:return x0 + (x1 - x0) * clampf(n / float(top), 0, 1)
		track.draw_line(Vector2(x0, y), Vector2(x1, y), Color("26304a"), 6, true)
		track.draw_line(Vector2(x0, y), Vector2(at.call(count), y), col, 6, true)
		for need in steps:
			var p := Vector2(at.call(float(need)), y);var on: bool = count >= int(need)
			track.draw_circle(p, 8, col if on else Color("0d1322"));track.draw_arc(p, 8, 0, TAU, 20, col.lightened(.3) if on else Color(col, .5), 1.5, true)
			var f: Font = ArenaUI.heading_font();var w: float = f.get_string_size(str(need), HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
			track.draw_string(f, p + Vector2(-w * .5, 3.5), str(need), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("0b1020") if on else Color(col, .8)))
	return track
static func _text(key: StringName) -> String:return SynergyCatalog.DEFS[key].text if SynergyCatalog.DEFS.has(key) else ""

## The deployment screen's synergy list, down the right edge: every synergy of the placed units,
## active ones lit with their count; on a wide screen also the name and the steps. Tapping one
## opens its description with the current count.
## One column down the right edge, as many as fit; when there are more, an arrow under it opens
## every synergy (in more columns, growing to the left) and closes them again.
class Tracker extends VBoxContainer:
	var rows: Array = []
	var signature: String = "-"
	var wide: bool = false
	var expanded: bool = false
	var grid: GridContainer
	var toggle: Button
	var room_height: float = 1e6
	func _init() -> void:
		name = "SynergyTracker";mouse_filter = Control.MOUSE_FILTER_IGNORE;add_theme_constant_override("separation", 4);z_index = 5
		grid = GridContainer.new();grid.mouse_filter = Control.MOUSE_FILTER_IGNORE;grid.add_theme_constant_override("h_separation", 4);grid.add_theme_constant_override("v_separation", 4);add_child(grid)
		toggle = Button.new();toggle.name = "More";toggle.focus_mode = Control.FOCUS_NONE;toggle.custom_minimum_size = Vector2(44, 30);toggle.add_theme_font_size_override("font_size", 12);ArenaUI.quiet(toggle);add_child(toggle)
		toggle.pressed.connect(func():expanded = not expanded;signature = "-";show_types_rows(rows, wide, room_height))
	## `types`: the unit types placed now; `height`: the room down the screen.
	func show_types(types: Array, wide_view: bool, height: float = 1e6) -> void:
		show_types_rows(SynergyCatalog.summary(types, SynergyCatalog.trait_counts(SynergyView.run)), wide_view, height)
	func show_types_rows(next: Array, wide_view: bool, height: float) -> void:
		var entry_h: float = 38 if wide_view else 50
		var per_column: int = maxi(1, floori((height - 34 + 4) / (entry_h + 4)))
		var sig: String = str(next) + str(wide_view) + str(per_column) + str(expanded)
		if sig == signature:return
		signature = sig;rows = next;wide = wide_view;room_height = height
		var fits: bool = rows.size() <= maxi(1, floori((height + 4) / (entry_h + 4)))
		if fits:expanded = false
		var shown: Array = rows if expanded or fits else rows.slice(0, per_column)
		grid.columns = maxi(1, ceili(shown.size() / float(per_column))) if expanded else 1
		for child in grid.get_children():grid.remove_child(child);child.queue_free()
		for row in shown:grid.add_child(Entry.new(row, wide))
		toggle.visible = not fits
		toggle.text = "▲ 접기" if expanded else "▼ +%d" % (rows.size() - shown.size())
		toggle.custom_minimum_size.x = 170 if wide else 44
		if toggle.visible:toggle.size_flags_horizontal = Control.SIZE_SHRINK_END
class Entry extends Control:
	var row: Dictionary
	var wide: bool
	func _init(data: Dictionary, wide_view: bool) -> void:
		row = data;wide = wide_view;mouse_filter = Control.MOUSE_FILTER_STOP;mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		custom_minimum_size = Vector2(170, 38) if wide else Vector2(44, 50);tooltip_text = "%s · %d명" % [SynergyCatalog.name_of(row.key), row.count]
	func _draw() -> void:
		var key: StringName = row.key;var lit: bool = row.tier > 0;var col: Color = SynergyCatalog.color_of(key)
		draw_style_box(ArenaUI.box(Color("0b1020", .82), Color(col, .7) if lit else Color("3a4664", .8)), Rect2(Vector2.ZERO, size))
		var font: Font = ArenaUI.heading_font()
		if wide:
			SynergyCatalog.draw_badge(self, Vector2(19, size.y * .5), 15, key, lit, 13)
			draw_string(font, Vector2(40, 16), SynergyCatalog.name_of(key), HORIZONTAL_ALIGNMENT_LEFT, 90, 13, col.lightened(.3) if lit else ArenaUI.MUTED)
			# Steps: "2 › 4 › 6", the reached ones bright.
			var x: float = 40;var steps: Array = SynergyCatalog.steps(key)
			for i in range(steps.size()):
				var part: String = str(steps[i]) + (" ›" if i < steps.size() - 1 else "")
				draw_string(font, Vector2(x, 31), part, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE if i < row.tier else Color(ArenaUI.MUTED, .7))
				x += font.get_string_size(part + " ", HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			var count := str(row.count);draw_string(font, Vector2(size.x - 10 - font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x, size.y * .5 + 7), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col.lightened(.3) if lit else ArenaUI.MUTED)
		else:
			SynergyCatalog.draw_badge(self, Vector2(size.x * .5, 19), 15, key, lit, 13)
			# Count over the next step ("2/4"); the last step reached shows the count alone.
			var steps: Array = SynergyCatalog.steps(key);var goal: String = "/%d" % int(steps[mini(row.tier, steps.size() - 1)]) if row.tier < steps.size() else ""
			var text: String = str(row.count) + goal
			draw_string(font, Vector2((size.x - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x) * .5, size.y - 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col.lightened(.3) if lit else ArenaUI.MUTED)
	func _gui_input(event: InputEvent) -> void:
		if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT or event is InputEventScreenTouch) and not event.pressed:
			accept_event();SynergyView.open_detail(self, row.key, row.count)

## 도시의 영웅 일당: 청산 or 유지, asked when the next floor opens (대전: each even round). `done`
## gets the reward text ("" after 유지).
static func open_payday(parent: Node, run: RunState, rng: RandomNumberGenerator, pvp: bool, done: Callable = Callable()) -> Control:
	var col: Color = SynergyCatalog.color_of(SynergyCatalog.CITY);var stack: int = SynergyCatalog.salary(run)
	var sheet := Control.new();sheet.name = "Payday";sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);sheet.mouse_filter = Control.MOUSE_FILTER_STOP;parent.add_child(sheet)
	var dim := ColorRect.new();dim.color = Color(0, 0, .02, .6);dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);sheet.add_child(dim)
	var panel := PanelContainer.new();var style: StyleBoxFlat = ArenaUI.window_style();style.border_color = col.darkened(.2);panel.add_theme_stylebox_override("panel", style);sheet.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:margin.add_theme_constant_override("margin_" + side, 16)
	panel.add_child(margin)
	var box := VBoxContainer.new();box.add_theme_constant_override("separation", 8);margin.add_child(box)
	var title := Label.new();title.text = "일당 정산";title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 20);title.add_theme_color_override("font_color", col.lightened(.3));box.add_child(title)
	var row: Array = SynergyCatalog.SALARY_PAY[-1]
	for r in SynergyCatalog.SALARY_PAY:
		if stack >= int(r[0]):row = r;break
	var pay: int = SynergyCatalog.SALARY_PVP if pvp else 1
	var parts: Array = ["%s G" % ArenaUI.grouped(int(row[1]) * pay)]
	if int(row[2]) > 0:parts.append("토큰 %d" % (int(row[2]) * pay))
	for pair in row[3]:parts.append("%s %d" % ["일반~영웅" if pair[0] == &"mixed" else ItemTuning.GRADE_NAMES[pair[0]], int(pair[1])])
	var info := Label.new();info.text = "일당 %d · 피로 %d\n청산: %s\n유지: 일당을 모으고 피로 +1 (받는 피해 +%d%%), 다른 유닛이 확률로 일당 +1" % [stack, SynergyCatalog.fatigue(run), " · ".join(parts), 5 if pvp else 3]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;info.add_theme_font_size_override("font_size", 13);box.add_child(info)
	var buttons := HBoxContainer.new();buttons.add_theme_constant_override("separation", 10);box.add_child(buttons)
	var pick := func(cash: bool):
		var text: String = SynergyCatalog.cash_out(run, rng, pvp) if cash else ""
		if not cash:
			var gained: int = SynergyCatalog.keep_salary(run, rng)
			if gained > 0:text = "유지 · 유닛들이 일당 +%d" % gained
		sheet.queue_free()
		if done.is_valid():done.call(text)
	for pair in [["청산", true], ["유지", false]]:
		var b := Button.new();b.name = "Cash" if pair[1] else "Keep";b.text = pair[0];b.size_flags_horizontal = Control.SIZE_EXPAND_FILL;b.custom_minimum_size = Vector2(0, 48);b.focus_mode = Control.FOCUS_NONE
		if pair[1]:ArenaUI.primary(b)
		else:ArenaUI.secondary(b)
		b.pressed.connect(pick.bind(pair[1]));buttons.add_child(b)
	var place := func():
		var view: Vector2 = sheet.get_viewport_rect().size;var w: float = minf(380, view.x - 32)
		panel.size = Vector2(w, 0);panel.reset_size();panel.size.x = w;panel.position = (view - panel.size) * .5
	panel.minimum_size_changed.connect(func():place.call_deferred());place.call_deferred()
	return sheet
