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
## A row of chips for a unit's synergies.
static func chips(type_id: int, size_px: int = 12) -> HFlowContainer:
	var row := HFlowContainer.new();row.add_theme_constant_override("h_separation", 6);row.add_theme_constant_override("v_separation", 4)
	for key in SynergyCatalog.of(type_id):row.add_child(Chip.new(key, size_px))
	return row

## The description sheet: emblem, name, text, each step (the reached ones lit when `count` is
## given) and the units that have it. Closes on ✕ or the backdrop.
static func open_detail(host: Node, key: StringName, count: int = -1) -> Control:
	var sheet := Control.new();sheet.name = "SynergyDetail";sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);sheet.mouse_filter = Control.MOUSE_FILTER_STOP;sheet.z_index = 60
	host.get_window().add_child(sheet)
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
	var title := Label.new();title.text = SynergyCatalog.name_of(key) + " 시너지";title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 20);title.add_theme_color_override("font_color", col.lightened(.3));names.add_child(title)
	var units: Array = CharacterCatalog.playable().filter(func(t):return key in SynergyCatalog.of(t))
	var sub := Label.new();sub.text = ("출전 %d종 · " % count if count >= 0 else "") + "보유 유닛 %d종" % units.size();sub.add_theme_font_size_override("font_size", 12);sub.add_theme_color_override("font_color", ArenaUI.MUTED);names.add_child(sub)
	var close := ArenaUI.nav_button("close", sheet.queue_free);close.custom_minimum_size = Vector2(40, 40);head.add_child(close)
	var text := Label.new();text.text = _text(key);text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;text.add_theme_font_size_override("font_size", 13);text.add_theme_color_override("font_color", Color("dfe5f5"));box.add_child(text)
	# 빛의 시련: this floor's trial and its progress.
	if key == SynergyCatalog.LIGHT and run != null and not SynergyCatalog.light_trial(run).is_empty():
		var trial: Dictionary = SynergyCatalog.light_trial(run)
		var task := Label.new();task.text = "%d층 빛의 시련 · %s%s" % [int(trial.floor) + 1, SynergyCatalog.light_text(trial), " · 완수" if trial.done else ""];task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		task.add_theme_font_size_override("font_size", 12);task.add_theme_color_override("font_color", Color("ffe27a"));box.add_child(task)
	if run != null:
		var note: String = {SynergyCatalog.CITY: "모인 월급 %d" % SynergyCatalog.salary(run), SynergyCatalog.JET: "재물 스택 %d" % int(run.synergy_state.get("offerings", 0)), SynergyCatalog.MAGIC: "마법 토큰 %d" % SynergyCatalog.magic_tokens(run)}.get(key, "")
		if not note.is_empty():
			var now := Label.new();now.text = note;now.add_theme_font_size_override("font_size", 12);now.add_theme_color_override("font_color", SynergyCatalog.color_of(key).lightened(.3));box.add_child(now)
	var later: String = SynergyCatalog.DEFS[key].get("later", "") if SynergyCatalog.DEFS.has(key) else ""
	if not later.is_empty():
		var soon := Label.new();soon.text = "준비 중 · " + later;soon.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;soon.add_theme_font_size_override("font_size", 11);soon.add_theme_color_override("font_color", Color(ArenaUI.MUTED, .8));box.add_child(soon)
	var reached: int = SynergyCatalog.tier(key, count) if count >= 0 else 0
	var steps: Array = SynergyCatalog.steps(key)
	for i in range(steps.size()):
		var row := Label.new();var lit: bool = i < reached
		row.text = "%s (%d) %s" % ["●" if lit else "○", int(steps[i]), SynergyCatalog.step_text(key, i + 1)]
		row.add_theme_font_size_override("font_size", 14);row.add_theme_color_override("font_color", col.lightened(.35) if lit else ArenaUI.MUTED);box.add_child(row)
	# The units that have it: icons, up to two rows; the rest as "+N".
	var faces := HFlowContainer.new();faces.add_theme_constant_override("h_separation", 4);faces.add_theme_constant_override("v_separation", 4);box.add_child(faces)
	var shown: int = mini(units.size(), 16)
	for i in range(shown):
		var t: int = units[i];var face := Control.new();face.custom_minimum_size = Vector2(28, 28);face.tooltip_text = CharacterCatalog.all()[t].display_name
		face.draw.connect(func():UnitIcon.draw(face, Rect2(Vector2.ZERO, Vector2(28, 28)), t));faces.add_child(face)
	if units.size() > shown:
		var more := Label.new();more.text = "+%d" % (units.size() - shown);more.add_theme_font_size_override("font_size", 12);more.add_theme_color_override("font_color", ArenaUI.MUTED);faces.add_child(more)
	var place := func():
		var view: Vector2 = sheet.get_viewport_rect().size;var w: float = minf(420, view.x - 24)
		panel.size = Vector2(w, 0);panel.reset_size();panel.size.x = w;panel.position = (view - panel.size) * .5
	panel.minimum_size_changed.connect(func():place.call_deferred());place.call_deferred()
	if UiMotion.enabled:panel.modulate.a = 0;sheet.create_tween().tween_property(panel, "modulate:a", 1.0, .16)
	return sheet
static func _text(key: StringName) -> String:return SynergyCatalog.DEFS[key].text if SynergyCatalog.DEFS.has(key) else ""

## The deployment screen's synergy list, down the right edge: every synergy of the placed units,
## active ones lit with their count; on a wide screen also the name and the steps. Tapping one
## opens its description with the current count.
## More synergies than fit down `height` wrap into more columns (growing to the left).
class Tracker extends GridContainer:
	var rows: Array = []
	var signature: String = "-"
	var wide: bool = false
	func _init() -> void:
		name = "SynergyTracker";mouse_filter = Control.MOUSE_FILTER_IGNORE;add_theme_constant_override("h_separation", 4);add_theme_constant_override("v_separation", 4);z_index = 5
	## `types`: the unit types placed now; `height`: the room down the screen.
	func show_types(types: Array, wide_view: bool, height: float = 1e6) -> void:
		var next: Array = SynergyCatalog.summary(types);var per_column: int = maxi(1, floori((height + 4) / ((38 if wide_view else 50) + 4)))
		var sig: String = str(next) + str(wide_view) + str(per_column)
		if sig == signature:return
		signature = sig;rows = next;wide = wide_view
		columns = maxi(1, ceili(rows.size() / float(per_column)))
		for child in get_children():remove_child(child);child.queue_free()
		for row in rows:add_child(Entry.new(row, wide))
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
