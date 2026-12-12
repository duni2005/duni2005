class_name LightTrialButton
extends Button
## 빛의 시련: shown while the floor's trials are open (map and battle screens); the badge carries
## the trials done. A tap opens the floor's trials.
## Returns the run shown (the map's guild can change with a new run).
var source: Callable
var run: RunState
var _clock: float = 0.0
var _done: String = ""
func _init(get_run: Callable = Callable()) -> void:
	source = get_run;flat = true;custom_minimum_size = Vector2(44, 44);focus_mode = Control.FOCUS_NONE;tooltip_text = "빛의 시련"
	ArenaUI.bind(self, func():LightTrialButton.open_sheet(self, run))
	_refresh()
func _process(delta: float) -> void:
	_clock -= delta
	if _clock <= 0:_clock = .25;_refresh()
func _refresh() -> void:
	if source.is_valid():run = source.call()
	var open: bool = SynergyCatalog.light_open(run)
	if visible != open:visible = open
	if not open:return
	var trials: Array = SynergyCatalog.light_trials(run).trials
	var done: String = "%d/%d" % [trials.filter(func(t):return t.done).size(), trials.size()]
	if done != _done:_done = done;queue_redraw()
func _draw() -> void:
	SynergyCatalog.draw_badge(self, size * .5 - Vector2(0, 4), 16, SynergyCatalog.LIGHT, true, 14)
	var f: Font = ArenaUI.heading_font();var w: float = f.get_string_size(_done, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string_outline(f, Vector2((size.x - w) * .5, size.y - 1), _done, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color("0b1020"))
	draw_string(f, Vector2((size.x - w) * .5, size.y - 1), _done, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("fff3c0"))
## The floor's trials: level, task and progress each; 신성 so far.
static func open_sheet(host: Node, run: RunState) -> Control:
	var open: Node = host.get_window().get_node_or_null("LightTrials")
	if open != null and not open.is_queued_for_deletion():return open
	var sheet := Control.new();sheet.name = "LightTrials";sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);sheet.mouse_filter = Control.MOUSE_FILTER_STOP;sheet.z_index = 60
	host.get_window().add_child(sheet);sheet.add_to_group(DragScroll.MODAL)
	var backdrop := ColorRect.new();backdrop.color = Color(0, 0, .02, .6);backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);sheet.add_child(backdrop)
	backdrop.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:sheet.queue_free())
	var col: Color = SynergyCatalog.color_of(SynergyCatalog.LIGHT)
	var panel := PanelContainer.new();var style: StyleBoxFlat = ArenaUI.window_style();style.border_color = col.darkened(.2);panel.add_theme_stylebox_override("panel", style);sheet.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:margin.add_theme_constant_override("margin_" + side, 14)
	panel.add_child(margin)
	var box := VBoxContainer.new();box.add_theme_constant_override("separation", 8);margin.add_child(box)
	var state: Dictionary = SynergyCatalog.light_trials(run)
	var head := HBoxContainer.new();head.add_theme_constant_override("separation", 10);box.add_child(head)
	var emblem := Control.new();emblem.custom_minimum_size = Vector2(44, 44);emblem.draw.connect(func():SynergyCatalog.draw_badge(emblem, Vector2(22, 22), 21, SynergyCatalog.LIGHT, true, 18));head.add_child(emblem)
	var names := VBoxContainer.new();names.size_flags_horizontal = Control.SIZE_EXPAND_FILL;names.alignment = BoxContainer.ALIGNMENT_CENTER;head.add_child(names)
	var title := Label.new();title.text = "%d층 빛의 시련" % (int(state.floor) + 1);title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 20);title.add_theme_color_override("font_color", col.lightened(.3));names.add_child(title)
	var sub := Label.new();sub.text = "신성 %d · 공격력 +%d%%" % [SynergyCatalog.divinity(run), roundi(SynergyCatalog.DIVINITY_ATTACK * 100 * SynergyCatalog.divinity(run))];sub.add_theme_font_size_override("font_size", 11);sub.add_theme_color_override("font_color", ArenaUI.MUTED);names.add_child(sub)
	var close := ArenaUI.nav_button("close", sheet.queue_free);close.custom_minimum_size = Vector2(40, 40);head.add_child(close)
	for trial in state.trials:
		var row := HBoxContainer.new();row.add_theme_constant_override("separation", 8);box.add_child(row)
		var level: int = int(trial.level);var done: bool = trial.done
		var chip := Label.new();chip.text = "%s · 신성 %d" % [SynergyCatalog.LIGHT_LEVELS[level], int(SynergyCatalog.DIVINITY[level])];chip.custom_minimum_size.x = 112;chip.add_theme_font_size_override("font_size", 11)
		chip.add_theme_color_override("font_color", [Color("9fe0a8"), Color("ffc46a"), Color("ff7a7a")][level]);row.add_child(chip)
		var line := Label.new();line.text = ("✓ " if done else "") + SynergyCatalog.light_text(trial);line.size_flags_horizontal = Control.SIZE_EXPAND_FILL;line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_size_override("font_size", 13);line.add_theme_color_override("font_color", col.lightened(.4) if done else Color("dfe5f5"));row.add_child(line)
	var place := func():
		var view: Vector2 = sheet.get_viewport_rect().size;var w: float = minf(420, view.x - 24)
		panel.size = Vector2(w, 0);panel.reset_size();panel.size.x = w;panel.position = (view - panel.size) * .5
	panel.minimum_size_changed.connect(func():place.call_deferred());place.call_deferred()
	return sheet
