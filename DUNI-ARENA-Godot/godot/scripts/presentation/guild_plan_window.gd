class_name GuildPlanWindow
extends Control
## 길드 계획: try out a guild before gathering it. On top the planned units (SLOTS) and their
## synergies with counts; under them every unit by grade, with a synergy 필터. A tap on a unit
## puts it in the plan or takes it out; a tap on a slot takes it out.
## In the list a unit the guild has is rimmed white, a planned one gold. The plan lives in
## RunState.guild_plan, and the recruit room makes planned candidates glow (Glow).

signal closed

const SLOTS: int = 10
const PLANNED := Color("ffd34a")
const OWNED := Color("f4f6fa")

var guild: GuildManager
var filters: Array[StringName] = []
var slots_grid: GridContainer
var synergy_flow: HFlowContainer
var unit_grid: GridContainer
var filter_button: Button
var count_label: Label
var filter_layer: Control

## Opens the window over everything (its own CanvasLayer); `closed` fires when it shuts.
static func open(tree: SceneTree, guild_manager: GuildManager) -> GuildPlanWindow:
	var layer := CanvasLayer.new();layer.layer = 80;tree.root.add_child(layer)
	var window := GuildPlanWindow.new();window.guild = guild_manager;layer.add_child(window)
	window.closed.connect(layer.queue_free)
	return window

## The 길드 계획 button: its icon with the name under it.
static func button(callback: Callable) -> Button:
	var b := Button.new();b.name = "GuildPlan";b.tooltip_text = "길드 계획";b.custom_minimum_size = Vector2(64, 62);ArenaUI.secondary(b)
	var column := VBoxContainer.new();column.set_anchors_preset(Control.PRESET_FULL_RECT);column.alignment = BoxContainer.ALIGNMENT_CENTER;column.add_theme_constant_override("separation", 0);column.mouse_filter = Control.MOUSE_FILTER_IGNORE;b.add_child(column)
	var icon := TextureRect.new();icon.texture = ArenaIcon.texture("book");icon.custom_minimum_size = Vector2(30, 30);icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.mouse_filter = Control.MOUSE_FILTER_IGNORE;column.add_child(icon)
	var label := Label.new();label.text = "길드 계획";label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;label.add_theme_font_size_override("font_size", 11);label.mouse_filter = Control.MOUSE_FILTER_IGNORE;column.add_child(label)
	ArenaUI.bind(b, callback)
	return b

## A planned candidate's pulsing gold rim, laid over its card.
class Glow extends Control:
	var t: float = 0
	func _init() -> void:name = "PlanGlow";mouse_filter = Control.MOUSE_FILTER_IGNORE;set_anchors_preset(Control.PRESET_FULL_RECT)
	func _process(dt: float) -> void:t += dt;queue_redraw()
	func _draw() -> void:
		var pulse: float = .55 + .45 * sin(t * 4)
		for i in range(4):draw_style_box(GuildPlanWindow.frame(Color(0, 0, 0, 0), Color(PLANNED, (.5 - i * .11) * pulse), 4 + i * 3), Rect2(Vector2(-i * 3, -i * 3), size + Vector2(i * 6, i * 6)))
		draw_style_box(GuildPlanWindow.frame(Color(0, 0, 0, 0), Color(PLANNED, .95), 3), Rect2(Vector2.ZERO, size))

## A rounded box: fill, border, corner radius and border width.
static func frame(fill: Color, border: Color, radius: int = 10, width: int = 2) -> StyleBoxFlat:
	var box: StyleBoxFlat = ArenaUI.box(fill, border);box.set_corner_radius_all(radius);box.set_border_width_all(width);return box
static func plan(guild_manager: GuildManager) -> Array[int]:return guild_manager.state.guild_plan
func owned() -> Dictionary:
	var out: Dictionary = {}
	for m in guild.all_members():out[m.unit_type_id] = true
	return out

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter = Control.MOUSE_FILTER_STOP
	var view: Vector2 = get_viewport_rect().size;var wide: bool = view.x >= 800
	var shade := ColorRect.new();shade.color = Color(0, 0, 0, .7);shade.set_anchors_preset(Control.PRESET_FULL_RECT);add_child(shade)
	var panel := PanelContainer.new();panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);var m: float = 8 if view.x < 500 else 24
	panel.offset_left = m;panel.offset_right = -m;panel.offset_top = m;panel.offset_bottom = -m
	var style: StyleBoxFlat = GuildPlanWindow.frame(ArenaUI.PANEL, ArenaUI.WINDOW_RIM, 14);style.content_margin_left = 10;style.content_margin_right = 10;style.content_margin_top = 8;style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style);add_child(panel)
	var column := VBoxContainer.new();column.add_theme_constant_override("separation", 8);panel.add_child(column)
	# Header: title, 모두 지우기, ✕.
	var head := HBoxContainer.new();head.add_theme_constant_override("separation", 8);column.add_child(head)
	var title := Label.new();title.text = "길드 계획";title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 18);title.size_flags_horizontal = Control.SIZE_EXPAND_FILL;head.add_child(title)
	count_label = Label.new();count_label.add_theme_font_size_override("font_size", 13);count_label.add_theme_color_override("font_color", ArenaUI.MUTED);head.add_child(count_label)
	var clear := Button.new();clear.text = "모두 지우기";clear.custom_minimum_size = Vector2(96, 36);ArenaUI.quiet(clear);clear.add_theme_font_size_override("font_size", 12);head.add_child(clear)
	ArenaUI.bind(clear, func():plan(guild).clear();refresh())
	var close: ArenaCard = ArenaUI.nav_button("close", func():closed.emit());head.add_child(close)
	# Top: the slots, then the synergies they make.
	slots_grid = GridContainer.new();slots_grid.columns = SLOTS if wide else 5;slots_grid.add_theme_constant_override("h_separation", 6);slots_grid.add_theme_constant_override("v_separation", 6)
	var slots_center := CenterContainer.new();slots_center.add_child(slots_grid);column.add_child(slots_center)
	synergy_flow = HFlowContainer.new();synergy_flow.add_theme_constant_override("h_separation", 4);synergy_flow.add_theme_constant_override("v_separation", 4);synergy_flow.custom_minimum_size.y = 50;column.add_child(synergy_flow)
	column.add_child(HSeparator.new())
	# Bottom: 필터 and the unit list (the one part that scrolls).
	var bar := HBoxContainer.new();bar.add_theme_constant_override("separation", 8);column.add_child(bar)
	filter_button = Button.new();filter_button.custom_minimum_size = Vector2(96, 36);filter_button.add_theme_font_size_override("font_size", 13);ArenaUI.secondary(filter_button);bar.add_child(filter_button)
	ArenaUI.bind(filter_button, _open_filter)
	var hint := Label.new();hint.text = "흰 테두리: 보유 · 금색: 계획";hint.add_theme_font_size_override("font_size", 11);hint.add_theme_color_override("font_color", ArenaUI.MUTED);hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL;hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT;hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER;bar.add_child(hint)
	var scroll := ScrollContainer.new();scroll.name = "UnitList";scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL;column.add_child(scroll)
	unit_grid = GridContainer.new();unit_grid.add_theme_constant_override("h_separation", 6);unit_grid.add_theme_constant_override("v_separation", 6);unit_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unit_grid.columns = maxi(4, int((view.x - m * 2 - 22) / 64));scroll.add_child(unit_grid)
	ArenaUI.on_back(self, func():closed.emit() if filter_layer == null else _close_filter())
	refresh()

## Redraws the slots, the synergies, 필터's count and the list.
func refresh() -> void:
	var planned: Array[int] = plan(guild);var have: Dictionary = owned()
	count_label.text = "%d/%d" % [planned.size(), SLOTS]
	for child in slots_grid.get_children():slots_grid.remove_child(child);child.queue_free()
	var slot_size: float = 58 if slots_grid.columns == SLOTS else minf(62, (get_viewport_rect().size.x - 60) / 5.0)
	for i in range(SLOTS):
		var type: int = planned[i] if i < planned.size() else -1
		var cell := UnitCell.new(type, slot_size, OWNED if have.has(type) else Color(0, 0, 0, 0), true);slots_grid.add_child(cell)
		if type >= 0:cell.tapped.connect(func():plan(guild).erase(type);refresh())
	for child in synergy_flow.get_children():synergy_flow.remove_child(child);child.queue_free()
	var rows: Array = SynergyCatalog.summary(planned)
	if rows.is_empty():
		var none := Label.new();none.text = "아래 목록에서 유닛을 눌러 계획에 넣으세요";none.add_theme_font_size_override("font_size", 12);none.add_theme_color_override("font_color", ArenaUI.MUTED);synergy_flow.add_child(none)
	for row in rows:synergy_flow.add_child(SynergyView.Entry.new(row, false))
	filter_button.text = "필터" if filters.is_empty() else "필터 %d" % filters.size()
	ArenaUI.quiet(filter_button, not filters.is_empty())
	for child in unit_grid.get_children():unit_grid.remove_child(child);child.queue_free()
	for type in UnitRarity.sorted(CharacterCatalog.playable()):
		if not filters.is_empty() and not SynergyCatalog.of(type).any(func(k):return k in filters):continue
		var rim: Color = PLANNED if type in planned else OWNED if have.has(type) else Color(0, 0, 0, 0)
		var cell := UnitCell.new(type, 58, rim, false);unit_grid.add_child(cell)
		cell.tapped.connect(_toggle.bind(type))

func _toggle(type: int) -> void:
	var planned: Array[int] = plan(guild)
	if type in planned:planned.erase(type)
	elif planned.size() >= SLOTS:ArenaToast.show_text(get_tree(), "계획은 %d명까지 넣을 수 있습니다" % SLOTS);return
	else:planned.append(type)
	refresh()

## 필터: every synergy as a chip; a tap lights it or puts it out. The list keeps the units with
## any lit synergy.
func _open_filter() -> void:
	filter_layer = Control.new();filter_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(filter_layer)
	var shade := ColorRect.new();shade.color = Color(0, 0, 0, .6);shade.set_anchors_preset(Control.PRESET_FULL_RECT);filter_layer.add_child(shade)
	shade.gui_input.connect(func(e):if e is InputEventMouseButton and e.pressed:_close_filter())
	var view: Vector2 = get_viewport_rect().size
	var panel := PanelContainer.new();var w: float = minf(view.x - 16, 720);panel.position = Vector2((view.x - w) * .5, 0);panel.custom_minimum_size.x = w
	var style: StyleBoxFlat = GuildPlanWindow.frame(ArenaUI.SURFACE, ArenaUI.WINDOW_RIM, 12);style.content_margin_left = 10;style.content_margin_right = 10;style.content_margin_top = 8;style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style);filter_layer.add_child(panel)
	var column := VBoxContainer.new();column.add_theme_constant_override("separation", 8);panel.add_child(column)
	var head := HBoxContainer.new();column.add_child(head)
	var title := Label.new();title.text = "시너지 필터";title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 16);title.size_flags_horizontal = Control.SIZE_EXPAND_FILL;head.add_child(title)
	var off := Button.new();off.text = "모두 끄기";off.custom_minimum_size = Vector2(84, 34);off.add_theme_font_size_override("font_size", 12);ArenaUI.quiet(off);head.add_child(off)
	var done := Button.new();done.text = "확인";done.custom_minimum_size = Vector2(70, 34);ArenaUI.primary(done);head.add_child(done)
	var flow := HFlowContainer.new();flow.add_theme_constant_override("h_separation", 4);flow.add_theme_constant_override("v_separation", 4);column.add_child(flow)
	var size_px: int = 10 if view.x < 500 else 13
	for key in SynergyCatalog.ORDER:
		var chip := FilterChip.new(key, size_px, key in filters);flow.add_child(chip)
		chip.tapped.connect(func():
			if key in filters:filters.erase(key)
			else:filters.append(key)
			chip.lit = key in filters;chip.queue_redraw();refresh())
	ArenaUI.bind(off, func():
		filters.clear()
		for chip in flow.get_children():chip.lit = false;chip.queue_redraw()
		refresh())
	ArenaUI.bind(done, _close_filter)
	panel.reset_size();panel.position.y = maxf(8, (view.y - panel.get_combined_minimum_size().y) * .5)
func _close_filter() -> void:
	if filter_layer != null:filter_layer.queue_free();filter_layer = null

## One unit: its icon (grade rim), name under it and a highlight rim (`rim`, clear for none).
## An empty slot (type -1) is a dark socket.
class UnitCell extends Control:
	signal tapped
	var type: int
	var rim: Color
	var side: float
	var slot: bool
	var press_at: Vector2 = Vector2.INF
	func _init(unit_type: int, size_px: float, highlight: Color, is_slot: bool) -> void:
		type = unit_type;side = size_px;rim = highlight;slot = is_slot;custom_minimum_size = Vector2(size_px, size_px + 14)
		mouse_filter = Control.MOUSE_FILTER_PASS;mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if type >= 0 else Control.CURSOR_ARROW
		if type >= 0:tooltip_text = CharacterCatalog.all()[type].display_name
	func _draw() -> void:
		var r := Rect2(Vector2((size.x - side) * .5, 0), Vector2(side, side))
		draw_style_box(GuildPlanWindow.frame(Color("0b1020", .9), Color("3a4664", .8) if type < 0 else Color(0, 0, 0, 0), 10), r)
		if type < 0:return
		UnitIcon.draw(self, r.grow(-3), type)
		if rim.a > 0:draw_style_box(GuildPlanWindow.frame(Color(0, 0, 0, 0), rim, 10, 3), r)
		var font: Font = ArenaUI.heading_font();var name_text: String = CharacterCatalog.all()[type].display_name
		var fs: int = 10;var w: float = font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(maxf(0, (size.x - w) * .5), side + 11), name_text, HORIZONTAL_ALIGNMENT_LEFT, size.x, fs, rim if rim.a > 0 else ArenaUI.TEXT)
	## A tap (not a scroll drag) fires `tapped`.
	func _gui_input(event: InputEvent) -> void:
		if type < 0:return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT or event is InputEventScreenTouch:
			if event.pressed:press_at = event.position
			elif press_at.distance_to(event.position) < 12:press_at = Vector2.INF;tapped.emit()

## A synergy in the filter: emblem + name, bright when on.
class FilterChip extends Control:
	signal tapped
	var key: StringName
	var lit: bool
	var font_size: int
	func _init(synergy: StringName, size_px: int, on: bool) -> void:
		key = synergy;font_size = size_px;lit = on;mouse_filter = Control.MOUSE_FILTER_STOP;mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var h: float = font_size + 12;custom_minimum_size = Vector2(h + 2 + ArenaUI.heading_font().get_string_size(SynergyCatalog.name_of(key), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 6, h)
	func _draw() -> void:
		var col: Color = SynergyCatalog.color_of(key);var h: float = size.y
		draw_style_box(GuildPlanWindow.frame(Color(col, .35) if lit else Color("0b1020", .8), Color(col, .95) if lit else Color("3a4664", .8)), Rect2(Vector2.ZERO, size))
		SynergyCatalog.draw_badge(self, Vector2(h * .5 + 2, h * .5), h * .38, key, lit)
		draw_string(ArenaUI.heading_font(), Vector2(h, h * .5 + font_size * .36), SynergyCatalog.name_of(key), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE if lit else ArenaUI.MUTED)
	func _gui_input(event: InputEvent) -> void:
		if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT or event is InputEventScreenTouch) and not event.pressed:
			accept_event();tapped.emit()
