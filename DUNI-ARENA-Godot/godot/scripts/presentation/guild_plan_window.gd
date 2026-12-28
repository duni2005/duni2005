class_name GuildPlanWindow
extends Control
## 길드 계획: try out a guild before gathering it. On top the planned units (SLOTS) and their
## synergies with counts; under them every unit by grade, with a synergy 필터. A tap on a unit
## puts it in the plan or takes it out; a tap on a slot takes it out.
## A planned unit shows dimmed with a check in the list. The plan lives in RunState.guild_plan;
## the recruit room makes planned candidates glow gold and owned ones white (Glow).

signal closed

const SLOTS: int = 10
const PLANNED := Color("ffd34a")

var guild: GuildManager
var filters: Array[StringName] = []
var slots_grid: GridContainer
var synergy_flow: HBoxContainer
var unit_grid: GridContainer
var filter_button: Button
var count_label: Label
var filter_layer: Control
var cell_side: float = 50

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
	var icon := TextureRect.new();icon.texture = ArenaIcon.texture("guild_plan");icon.custom_minimum_size = Vector2(30, 30);icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.mouse_filter = Control.MOUSE_FILTER_IGNORE;column.add_child(icon)
	var label := Label.new();label.text = "길드 계획";label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;label.add_theme_font_size_override("font_size", 11);label.mouse_filter = Control.MOUSE_FILTER_IGNORE;column.add_child(label)
	ArenaUI.bind(b, callback)
	return b

## A recruit candidate's highlight over its card, in the card's own shape: a pulsing rim with a
## soft outer glow, light spilling past the top and bottom edges and motes rising along the
## sides. Nothing reaches more than REACH px past the card (the room leaves that much room, so
## no clipping parent cuts it). Gold when planned, white when owned. Nothing is drawn over the card's middle, so the
## name, icon and text stay clear.
class Glow extends Control:
	const MOTES: int = 14
	const REACH: float = 9
	var t: float = 0
	var col: Color
	func _init(rim: Color = PLANNED) -> void:col = rim;name = "PlanGlow";mouse_filter = Control.MOUSE_FILTER_IGNORE;set_anchors_preset(Control.PRESET_FULL_RECT)
	func _process(dt: float) -> void:t += dt;queue_redraw()
	func _draw() -> void:
		var pulse: float = .7 + .3 * sin(t * 3.2);var r: int = ArenaUI.RADIUS_CARD;var card := Rect2(Vector2.ONE, size - Vector2.ONE * 2)
		var bright: Color = col.lightened(.25)
		# Outer glow: rounded rings in the card's shape, fading outwards.
		for i in range(5):
			var grow: float = 1.5 + i * 1.6
			draw_style_box(GuildPlanWindow.frame(Color(0, 0, 0, 0), Color(col, (.42 - i * .075) * pulse), int(r + grow), 2), card.grow(grow))
		# Light spilling out past the top and bottom edges.
		var spill: float = REACH;var inset: float = r
		for edge in [0, 1]:
			var y0: float = card.position.y if edge == 0 else card.end.y;var y1: float = y0 - spill if edge == 0 else y0 + spill
			draw_polygon(PackedVector2Array([Vector2(card.position.x + inset, y0), Vector2(card.end.x - inset, y0), Vector2(card.end.x - inset * .4, y1), Vector2(card.position.x + inset * .4, y1)]),
				PackedColorArray([Color(col, .75 * pulse), Color(col, .75 * pulse), Color(col, 0), Color(col, 0)]))
		# The rim itself, bright, with a thin white core.
		draw_style_box(GuildPlanWindow.frame(Color(0, 0, 0, 0), Color(bright, .95), r, 3), card)
		draw_style_box(GuildPlanWindow.frame(Color(0, 0, 0, 0), Color(1, 1, 1, .35 * pulse), r, 1), card.grow(-1))
		# Motes rising along both sides, and a few twinkling past the top and bottom.
		for i in range(MOTES):
			var phase: float = fposmod(t * (.32 + .05 * (i % 4)) + i * .618, 1.0)
			var side: float = card.position.x + (-2 + 6 * fposmod(i * .37, 1.0) if i % 2 == 0 else card.size.x + 2 - 6 * fposmod(i * .37, 1.0))
			var p := Vector2(side + sin(t * 2 + i) * 1.5, card.end.y + 3 - phase * (card.size.y + 6))
			var a: float = sin(phase * PI) * .9;var k: float = 1.4 + (i % 3) * .6
			draw_circle(p, k * 2.6, Color(col, a * .25));draw_circle(p, k, Color(bright, a))
		for i in range(6):
			var tw: float = .5 + .5 * sin(t * 4 + i * 1.7);var top: bool = i < 3
			var p := Vector2(card.position.x + card.size.x * (.25 + .25 * (i % 3)), card.position.y - 4 if top else card.end.y + 4)
			var k: float = 2.2 * tw
			draw_line(p - Vector2(k * 2, 0), p + Vector2(k * 2, 0), Color(1, 1, 1, .8 * tw), 1.2, true);draw_line(p - Vector2(0, k * 2), p + Vector2(0, k * 2), Color(1, 1, 1, .8 * tw), 1.2, true)
			draw_circle(p, k, Color(bright, .7 * tw))

## Grey for synergies not yet on (no step reached).
static var _grey: ShaderMaterial
static func grey() -> ShaderMaterial:
	if _grey == null:
		var shader := Shader.new();shader.code = "shader_type canvas_item;\nvoid fragment(){vec4 c=texture(TEXTURE,UV)*COLOR;float g=dot(c.rgb,vec3(.3,.59,.11))*.8;COLOR=vec4(vec3(g),c.a);}"
		_grey = ShaderMaterial.new();_grey.shader = shader
	return _grey
## A rounded box: fill, border, corner radius and border width.
static func frame(fill: Color, border: Color, radius: int = 10, width: int = 2) -> StyleBoxFlat:
	var box: StyleBoxFlat = ArenaUI.box(fill, border);box.set_corner_radius_all(radius);box.set_border_width_all(width);return box
static func plan(guild_manager: GuildManager) -> Array[int]:return guild_manager.state.guild_plan

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter = Control.MOUSE_FILTER_STOP;add_to_group(DragScroll.MODAL)
	var view: Vector2 = get_viewport_rect().size;var wide: bool = view.x >= 800
	var shade := ColorRect.new();shade.color = Color(0, 0, 0, .7);shade.set_anchors_preset(Control.PRESET_FULL_RECT);add_child(shade)
	var panel := PanelContainer.new();panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);var m: float = 8 if view.x < 500 else 24
	# Pulled in from the top and bottom so it reads as a window, not the whole screen.
	var v: float = maxf(m, view.y * .06)
	panel.offset_left = m;panel.offset_right = -m;panel.offset_top = v;panel.offset_bottom = -v
	var style: StyleBoxFlat = GuildPlanWindow.frame(ArenaUI.PANEL, ArenaUI.WINDOW_RIM, 14);style.content_margin_left = 10;style.content_margin_right = 10;style.content_margin_top = 8;style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style);add_child(panel)
	var column := VBoxContainer.new();column.add_theme_constant_override("separation", 8);panel.add_child(column)
	# Header: title, 모두 지우기, ✕.
	var head := HBoxContainer.new();head.add_theme_constant_override("separation", 8);column.add_child(_backed(head))
	var title := Label.new();title.text = "길드 계획";title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 18);title.size_flags_horizontal = Control.SIZE_EXPAND_FILL;head.add_child(title)
	count_label = Label.new();count_label.add_theme_font_size_override("font_size", 13);count_label.add_theme_color_override("font_color", ArenaUI.MUTED);head.add_child(count_label)
	var clear := Button.new();clear.text = "모두 지우기";clear.custom_minimum_size = Vector2(96, 36);ArenaUI.quiet(clear);clear.add_theme_font_size_override("font_size", 12);head.add_child(clear)
	ArenaUI.bind(clear, func():plan(guild).clear();refresh())
	var close: ArenaCard = ArenaUI.nav_button("close", func():closed.emit());head.add_child(close)
	# Top: the slots, then the synergies they make.
	slots_grid = GridContainer.new();slots_grid.columns = SLOTS if wide else 5;slots_grid.add_theme_constant_override("h_separation", 6);slots_grid.add_theme_constant_override("v_separation", 6)
	var slots_center := CenterContainer.new();slots_center.add_child(slots_grid);column.add_child(slots_center)
	# The plan's synergies in one row that scrolls sideways (lit first; the rest grey).
	var synergy_scroll := ScrollContainer.new();synergy_scroll.name = "PlanSynergies";synergy_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;synergy_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER;synergy_scroll.custom_minimum_size.y = 58;column.add_child(_backed(synergy_scroll))
	synergy_flow = HBoxContainer.new();synergy_flow.add_theme_constant_override("separation", 4);synergy_scroll.add_child(synergy_flow)
	column.add_child(HSeparator.new())
	# Bottom: 필터 and the unit list (the one part that scrolls).
	var bar := HBoxContainer.new();bar.add_theme_constant_override("separation", 8);column.add_child(bar)
	filter_button = Button.new();filter_button.custom_minimum_size = Vector2(64, 28);filter_button.add_theme_font_size_override("font_size", 12);ArenaUI.secondary(filter_button);bar.add_child(filter_button)
	ArenaUI.bind(filter_button, _open_filter)
	var hint := Label.new();hint.text = "눌러서 계획에 넣기 · 빼기";hint.add_theme_font_size_override("font_size", 11);hint.add_theme_color_override("font_color", ArenaUI.MUTED);hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL;hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT;hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER;bar.add_child(hint)
	var scroll := ScrollContainer.new();scroll.name = "UnitList";scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER;scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL;column.add_child(scroll)
	unit_grid = GridContainer.new();unit_grid.add_theme_constant_override("h_separation", 6);unit_grid.add_theme_constant_override("v_separation", 6);unit_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Cards like the recruit room's (name, icon, synergies): four a row on a phone; wider screens
	# fit more at the same size.
	var room: float = view.x - m * 2 - 30;unit_grid.columns = 4 if view.x < 500 else int((room + 6) / 104)
	cell_side = minf(98, floorf((room - 6 * (unit_grid.columns - 1)) / unit_grid.columns));scroll.add_child(unit_grid)
	ArenaUI.on_back(self, func():closed.emit() if filter_layer == null else _close_filter())
	refresh()

## Redraws the slots, the synergies, 필터's count and the list.
func refresh() -> void:
	var planned: Array[int] = plan(guild)
	count_label.text = "%d/%d" % [planned.size(), SLOTS]
	for child in slots_grid.get_children():slots_grid.remove_child(child);child.queue_free()
	var slot_size: float = 58 if slots_grid.columns == SLOTS else minf(62, (get_viewport_rect().size.x - 60) / 5.0)
	for i in range(SLOTS):
		var type: int = planned[i] if i < planned.size() else -1
		var cell := UnitCell.new(type, slot_size, false);slots_grid.add_child(cell)
		if type >= 0:cell.tapped.connect(func():plan(guild).erase(type);refresh())
	for child in synergy_flow.get_children():synergy_flow.remove_child(child);child.queue_free()
	var rows: Array = SynergyCatalog.summary(planned)
	if rows.is_empty():
		var none := Label.new();none.text = "아래 목록에서 유닛을 눌러 계획에 넣으세요";none.add_theme_font_size_override("font_size", 12);none.add_theme_color_override("font_color", ArenaUI.MUTED);synergy_flow.add_child(none)
	for row in rows:
		var entry := SynergyView.Entry.new(row, false);synergy_flow.add_child(entry)
		if row.tier <= 0:entry.material = grey()
	filter_button.text = "필터" if filters.is_empty() else "필터 %d" % filters.size()
	ArenaUI.quiet(filter_button, not filters.is_empty())
	for child in unit_grid.get_children():unit_grid.remove_child(child);child.queue_free()
	for type in UnitRarity.sorted(CharacterCatalog.playable()):
		if not filters.is_empty() and not SynergyCatalog.of(type).any(func(k):return k in filters):continue
		var cell := UnitCard.new(type, cell_side, type in planned);unit_grid.add_child(cell)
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
	filter_layer = Control.new();filter_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);filter_layer.add_to_group(DragScroll.MODAL);add_child(filter_layer)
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
			chip.set_lit(key in filters);refresh())
	ArenaUI.bind(off, func():
		filters.clear()
		for chip in flow.get_children():chip.set_lit(false)
		refresh())
	ArenaUI.bind(done, _close_filter)
	panel.reset_size();panel.position.y = maxf(8, (view.y - panel.get_combined_minimum_size().y) * .5)
## A row on a slightly darker band (the header, the synergies).
static func _backed(node: Control) -> PanelContainer:
	var band := PanelContainer.new();var style: StyleBoxFlat = frame(Color(0, 0, 0, .28), Color(0, 0, 0, 0), 10, 0)
	style.content_margin_left = 8;style.content_margin_right = 8;style.content_margin_top = 4;style.content_margin_bottom = 4
	band.add_theme_stylebox_override("panel", style);band.add_child(node);return band
func _close_filter() -> void:
	if filter_layer != null:filter_layer.queue_free();filter_layer = null

## One unit: its icon (grade rim) and name under it; a planned one in the list is dimmed with a
## check. An empty slot (type -1) is a dark socket.
class UnitCell extends Control:
	signal tapped
	var type: int
	var side: float
	var planned: bool
	var press_at: Vector2 = Vector2.INF
	func _init(unit_type: int, size_px: float, in_plan: bool) -> void:
		type = unit_type;side = size_px;planned = in_plan;custom_minimum_size = Vector2(size_px, size_px + 13)
		mouse_filter = Control.MOUSE_FILTER_PASS;mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if type >= 0 else Control.CURSOR_ARROW
		if type >= 0:tooltip_text = CharacterCatalog.all()[type].display_name
	func _draw() -> void:
		var r := Rect2(Vector2((size.x - side) * .5, 0), Vector2(side, side))
		draw_style_box(GuildPlanWindow.frame(Color("0b1020", .9), Color(0, 0, 0, 0), 10, 0), r)
		if type < 0:return
		UnitIcon.draw(self, r.grow(-2), type, .35 if planned else 1.0)
		if planned:
			var c: Vector2 = r.get_center();var k: float = side * .2
			draw_circle(c, k * 1.3, Color(ArenaUI.SUCCESS, .9))
			draw_polyline(PackedVector2Array([c + Vector2(-k * .6, 0), c + Vector2(-k * .1, k * .5), c + Vector2(k * .7, -k * .5)]), Color("0b1020"), maxf(2, side * .06), true)
		var font: Font = ArenaUI.heading_font();var name_text: String = CharacterCatalog.all()[type].display_name
		var fs: int = 9 if side < 54 else 10;var w: float = font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(maxf(0, (size.x - w) * .5), side + 10), name_text, HORIZONTAL_ALIGNMENT_LEFT, size.x, fs, ArenaUI.MUTED if planned else ArenaUI.TEXT)
	## A tap (not a scroll drag) fires `tapped`.
	func _gui_input(event: InputEvent) -> void:
		if type < 0:return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:press_at = event.position
			elif press_at.distance_to(event.position) < 12:press_at = Vector2.INF;tapped.emit()

## A unit in the list, as a recruit card: grade frame, name, icon and its synergies (badge and
## name in the synergy's colour). A planned one is dimmed with a check.
class UnitCard extends Control:
	signal tapped
	var type: int
	var planned: bool
	var press_at: Vector2 = Vector2.INF
	func _init(unit_type: int, width: float, in_plan: bool) -> void:
		type = unit_type;planned = in_plan;custom_minimum_size = Vector2(width, width * .62 + 30 + 18 * SynergyCatalog.of(type).size() + 6)
		mouse_filter = Control.MOUSE_FILTER_PASS;mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND;tooltip_text = CharacterCatalog.all()[type].display_name
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size);var font: Font = ArenaUI.heading_font()
		UnitRarity.draw_frame(self, r, type, 10, planned)
		var name_text: String = CharacterCatalog.all()[type].display_name;var fs: int = 12 if size.x >= 80 else 11
		while fs > 8 and font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 8:fs -= 1
		draw_string(font, Vector2(4, 17), name_text, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, fs, ArenaUI.MUTED if planned else ArenaUI.TEXT)
		var icon: float = size.x * .62;var at := Rect2(Vector2((size.x - icon) * .5, 24), Vector2(icon, icon))
		UnitIcon.draw(self, at, type, .35 if planned else 1.0)
		var y: float = at.end.y + 6 + 9
		for key in SynergyCatalog.of(type):
			var col: Color = SynergyCatalog.color_of(key);var label: String = SynergyCatalog.name_of(key);var ls: int = 10
			while ls > 7 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, ls).x > size.x - 26:ls -= 1
			SynergyCatalog.draw_badge(self, Vector2(12, y), 7.5, key, true)
			draw_string(font, Vector2(22, y + ls * .36), label, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, ls, Color(col.lightened(.35), .45 if planned else 1.0))
			y += 18
		if planned:
			var c: Vector2 = at.get_center();var k: float = icon * .2
			draw_circle(c, k * 1.3, Color(ArenaUI.SUCCESS, .9))
			draw_polyline(PackedVector2Array([c + Vector2(-k * .6, 0), c + Vector2(-k * .1, k * .5), c + Vector2(k * .7, -k * .5)]), Color("0b1020"), maxf(2, icon * .06), true)
	## A tap (not a scroll drag) fires `tapped` (mouse only: a touch also arrives as a click).
	## Measured on the screen: while the list scrolls the card moves with the finger, so its own
	## position under the finger barely changes.
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:press_at = event.global_position
			elif press_at.distance_to(event.global_position) < 12:press_at = Vector2.INF;tapped.emit()

## A synergy in the filter: emblem + name, bright when on; a sub synergy that is off is grey.
class FilterChip extends Control:
	signal tapped
	var key: StringName
	var lit: bool
	var font_size: int
	func _init(synergy: StringName, size_px: int, on: bool) -> void:
		key = synergy;font_size = size_px;lit = on;mouse_filter = Control.MOUSE_FILTER_STOP;mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		set_lit(on)
		var h: float = font_size + 12;custom_minimum_size = Vector2(h + 2 + ArenaUI.heading_font().get_string_size(SynergyCatalog.name_of(key), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 6, h)
	func _draw() -> void:
		var col: Color = SynergyCatalog.color_of(key);var h: float = size.y
		draw_style_box(GuildPlanWindow.frame(Color(col, .35) if lit else Color("0b1020", .8), Color(col, .95) if lit else Color("3a4664", .8)), Rect2(Vector2.ZERO, size))
		SynergyCatalog.draw_badge(self, Vector2(h * .5 + 2, h * .5), h * .38, key, lit)
		draw_string(ArenaUI.heading_font(), Vector2(h, h * .5 + font_size * .36), SynergyCatalog.name_of(key), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE if lit else ArenaUI.MUTED)
	func set_lit(on: bool) -> void:
		lit = on;material = null if lit or SynergyCatalog.is_main(key) else GuildPlanWindow.grey();queue_redraw()
	## Mouse only: a phone's touch also arrives as an emulated mouse click, so taking both would
	## turn the chip on and straight back off.
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			accept_event();tapped.emit()
