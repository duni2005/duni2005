class_name ArtifactWindow
extends Control
## 아티팩트: the run's artifacts as an inventory (owned first, then empty cells), the picked one
## told in full below (icon, name, grade, effect, story). Opened from the 아티팩트 button beside
## 길드 관리 on the map, room and battle screens.

signal closed

const MIN_CELLS: int = 12

var run: RunState
var picked: String = ""
var grid: GridContainer
var detail: VBoxContainer
var count_label: Label

static func open(tree: SceneTree, state: RunState) -> ArtifactWindow:
	var layer := CanvasLayer.new();layer.layer = 80;tree.root.add_child(layer)
	var window := ArtifactWindow.new();window.run = state;layer.add_child(window)
	window.closed.connect(layer.queue_free)
	return window

## The top bar's 아티팩트 button (round, as 길드 관리 and 메뉴), with the user's 아티팩트 art.
static func button(state_of: Callable) -> ArenaCard:
	var b: ArenaCard = ArenaUI.nav_button("artifact", func():ArtifactWindow.open(Engine.get_main_loop(), state_of.call()))
	b.name = "Artifacts";b.text = "아티팩트";b.tooltip_text = "아티팩트";return b

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter = Control.MOUSE_FILTER_STOP;add_to_group(DragScroll.MODAL)
	var view: Vector2 = get_viewport_rect().size
	var shade := ColorRect.new();shade.color = Color(0, 0, 0, .7);shade.set_anchors_preset(Control.PRESET_FULL_RECT);add_child(shade)
	shade.gui_input.connect(func(e):if e is InputEventMouseButton and e.pressed:closed.emit())
	var panel := PanelContainer.new();add_child(panel)
	var w: float = minf(view.x - 16, 460);var h: float = minf(view.y - maxf(16, view.y * .12), 620)
	panel.position = (view - Vector2(w, h)) * .5;panel.size = Vector2(w, h)
	var style: StyleBoxFlat = ArenaUI.box(ArenaUI.PANEL, ArenaUI.WINDOW_RIM);style.set_corner_radius_all(14);style.set_border_width_all(2)
	style.content_margin_left = 12;style.content_margin_right = 12;style.content_margin_top = 10;style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", ArenaUI.frame(style))
	var column := VBoxContainer.new();column.add_theme_constant_override("separation", 10);panel.add_child(column)
	var head := HBoxContainer.new();head.add_theme_constant_override("separation", 8);column.add_child(head)
	var title := Label.new();title.text = "아티팩트";title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 18);head.add_child(title)
	ArenaUI.line_band_behind(title)
	count_label = Label.new();count_label.add_theme_font_size_override("font_size", 13);count_label.add_theme_color_override("font_color", ArenaUI.MUTED);count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL;count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT;head.add_child(count_label)
	head.add_child(ArenaUI.nav_button("close", func():closed.emit()))
	# The inventory: the one part that scrolls.
	var scroll := ScrollContainer.new();scroll.name = "ArtifactList";scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER;scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL;column.add_child(scroll)
	grid = GridContainer.new();grid.columns = 4 if w < 420 else 5;grid.add_theme_constant_override("h_separation", 8);grid.add_theme_constant_override("v_separation", 8);grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL;scroll.add_child(grid)
	var box := PanelContainer.new();var inner: StyleBoxFlat = ArenaUI.box(Color(0, 0, 0, .28), Color(0, 0, 0, 0));inner.set_corner_radius_all(12);inner.set_content_margin_all(12);box.add_theme_stylebox_override("panel", inner);column.add_child(box)
	detail = VBoxContainer.new();detail.add_theme_constant_override("separation", 6);detail.custom_minimum_size.y = 150;box.add_child(detail)
	ArenaUI.on_back(self, func():closed.emit())
	var owned: Array = run.artifacts if run != null else []
	if not owned.is_empty():picked = owned[0]
	refresh()

func refresh() -> void:
	var owned: Array = run.artifacts if run != null else []
	count_label.text = "%d개 보유" % owned.size()
	for child in grid.get_children():grid.remove_child(child);child.queue_free()
	var side: float = floorf((size_of_grid() - 8 * (grid.columns - 1)) / grid.columns)
	for i in range(maxi(MIN_CELLS, ceili(owned.size() / float(grid.columns)) * grid.columns)):
		var cell := Cell.new();cell.id = owned[i] if i < owned.size() else "";cell.picked = cell.id == picked and not picked.is_empty();cell.custom_minimum_size = Vector2(side, side + 18)
		if not cell.id.is_empty():cell.tapped.connect(func():picked = cell.id;refresh())
		grid.add_child(cell)
	_show_detail()

func size_of_grid() -> float:return minf(get_viewport_rect().size.x - 16, 460) - 24

func _show_detail() -> void:
	for child in detail.get_children():detail.remove_child(child);child.queue_free()
	if picked.is_empty():
		var none := Label.new();none.text = "보유한 아티팩트가 없습니다.\n이벤트나 타워 진행 보상으로 얻을 수 있습니다.";none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		none.size_flags_vertical = Control.SIZE_EXPAND_FILL;none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;none.add_theme_font_size_override("font_size", 13);none.add_theme_color_override("font_color", ArenaUI.MUTED);detail.add_child(none);return
	var id := StringName(picked);var d: Dictionary = ArtifactCatalog.DEFS[id];var col: Color = ArtifactCatalog.color_of(id)
	var top := HBoxContainer.new();top.add_theme_constant_override("separation", 10);detail.add_child(top)
	var badge := Cell.new();badge.id = picked;badge.bare = true;badge.custom_minimum_size = Vector2(54, 54);top.add_child(badge)
	var names := VBoxContainer.new();names.add_theme_constant_override("separation", 2);names.alignment = BoxContainer.ALIGNMENT_CENTER;top.add_child(names)
	var name_label := Label.new();name_label.text = d.name;name_label.add_theme_font_override("font", ArenaUI.heading_font());name_label.add_theme_font_size_override("font_size", 17);name_label.add_theme_color_override("font_color", col.lightened(.2));names.add_child(name_label)
	var grade := Label.new();grade.text = ArtifactCatalog.GRADE_NAMES[d.grade];grade.add_theme_font_size_override("font_size", 12);grade.add_theme_color_override("font_color", col);names.add_child(grade)
	detail.add_child(Keywords.label(d.text, 13, Color("e6eaf5")))
	var story := Label.new();story.text = "\"%s\"" % d.flavor;story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;story.add_theme_font_size_override("font_size", 12);story.add_theme_color_override("font_color", Color(ArenaUI.MUTED, .9));detail.add_child(story)

## One inventory cell: the artifact's icon on a frame in its grade colour and its name below
## (empty cells: a dark square). `bare`: the icon frame alone (the detail box).
class Cell extends Control:
	signal tapped
	var id: String = ""
	var picked: bool = false
	var bare: bool = false
	var press_at: Vector2 = Vector2.INF
	func _ready() -> void:mouse_filter = Control.MOUSE_FILTER_STOP if not id.is_empty() and not bare else Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var side: float = size.x;var rect := Rect2(0, 0, side, side)
		var box := StyleBoxFlat.new();box.set_corner_radius_all(10);box.anti_aliasing = true
		if id.is_empty():
			box.bg_color = Color(0, 0, 0, .32);box.border_color = Color(1, 1, 1, .05);box.set_border_width_all(1);draw_style_box(box, rect);return
		var col: Color = ArtifactCatalog.color_of(StringName(id))
		box.bg_color = Color.from_hsv(col.h, col.s * .5, .16);box.border_color = col if picked or bare else Color(col, .55);box.set_border_width_all(3 if picked else 2)
		if picked:VfxArt.glow(self, rect.get_center(), side * .62, col, .25)
		draw_style_box(box, rect)
		ArenaIcon.draw(self, rect.get_center(), String(ArtifactCatalog.DEFS[StringName(id)].icon), side * .62, Color.WHITE)
		if bare:return
		var font: Font = ArenaUI.heading_font();var n: String = ArtifactCatalog.name_of(StringName(id));var fs: int = 11
		while fs > 8 and font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x:fs -= 1
		draw_string(font, Vector2(0, side + 14), n, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color("e6eaf5") if picked else Color("c3cadb"))
	## A tap (not a scroll drag), measured on the screen.
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:press_at = event.global_position
			elif press_at.distance_to(event.global_position) < 12:press_at = Vector2.INF;tapped.emit()
