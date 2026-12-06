class_name TutorialDialogueBox
extends PanelContainer
## Dialogue window: the speaker's portrait, title (small, above the name) and name, and the line
## typed out letter by letter. A tap anywhere on the screen counts (the overlay passes them on),
## from a second after the line appears: while typing it shows the whole line, on a finished line
## it sends `advanced` (only when the step advances on a tap; ▼ blinks while it waits). Without a
## speaker the line is a system notice: no portrait or name, centred, in a plainer frame.
signal advanced
const CHARS_PER_SECOND: float = 38
const TAP_DELAY: float = 1.0
var portrait: TextureRect
var portrait_frame: PanelContainer
var name_label: Label
var title_label: Label
var head: VBoxContainer
var body: Label
var next_mark: Label
var typing: float = -1
var tap_advance: bool = true
var age: float = 0
var line_age: float = 0
var last_tap: int = -1000
## The highlighted rect: the box sits just above it (just below it when it is high on the screen).
var near := Rect2()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP;visible = false
	var row := HBoxContainer.new();row.add_theme_constant_override("separation", 12);add_child(row)
	portrait_frame = PanelContainer.new();portrait_frame.custom_minimum_size = Vector2(76, 76);portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var frame_style: StyleBoxFlat = ArenaUI.box(Color("0b1120"), ArenaUI.GOLD);frame_style.set_corner_radius_all(38);frame_style.set_border_width_all(2);portrait_frame.add_theme_stylebox_override("panel", frame_style);row.add_child(portrait_frame)
	portrait = TextureRect.new();portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE;portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED;portrait.custom_minimum_size = Vector2(72, 72);portrait_frame.add_child(portrait)
	var column := VBoxContainer.new();column.size_flags_horizontal = Control.SIZE_EXPAND_FILL;column.add_theme_constant_override("separation", 4);row.add_child(column)
	head = VBoxContainer.new();head.add_theme_constant_override("separation", 0);column.add_child(head)
	title_label = Label.new();title_label.add_theme_font_size_override("font_size", 11);title_label.add_theme_color_override("font_color", ArenaUI.MUTED);head.add_child(title_label)
	name_label = Label.new();name_label.add_theme_font_override("font", ArenaUI.heading_font());name_label.add_theme_font_size_override("font_size", 17);name_label.add_theme_color_override("font_color", ArenaUI.GOLD);head.add_child(name_label)
	body = Label.new();body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;body.add_theme_font_size_override("font_size", 15);body.custom_minimum_size.y = 44;body.size_flags_vertical = Control.SIZE_EXPAND_FILL;column.add_child(body)
	next_mark = Label.new();next_mark.text = "▼";next_mark.add_theme_font_size_override("font_size", 13);next_mark.add_theme_color_override("font_color", ArenaUI.GOLD);next_mark.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT);next_mark.offset_left = -14;next_mark.offset_top = -18;next_mark.offset_right = 4;next_mark.offset_bottom = 2;next_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(next_mark) # over the line's lower right corner, outside any layout
	get_viewport().size_changed.connect(_layout)

## Shows one line. `speaker`: {name, title, portrait} or empty for a system notice.
func show_line(speaker: Dictionary, text: String, advance_on_tap: bool) -> void:
	var system: bool = speaker.is_empty()
	portrait_frame.visible = not system;head.visible = not system
	if not system:
		name_label.text = String(speaker.get("name", ""));title_label.text = String(speaker.get("title", ""));title_label.visible = not title_label.text.is_empty()
		var path: String = String(speaker.get("portrait", ""))
		portrait.texture = load(path) if not path.is_empty() and ResourceLoader.exists(path) else null
	body.text = text;body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if system else HORIZONTAL_ALIGNMENT_LEFT
	var style: StyleBoxFlat = ArenaUI.window_style()
	# The screen round the box darkens a little.
	style.shadow_color = Color(0, .01, .05, .55);style.shadow_size = 90;style.shadow_offset = Vector2.ZERO
	if system:style.bg_color = Color("101a33", .96);style.border_color = Color("8fa3d1", .7)
	add_theme_stylebox_override("panel", style)
	tap_advance = advance_on_tap;typing = 0;body.visible_characters = 0;line_age = 0
	if not visible:
		visible = true;modulate.a = 0;create_tween().tween_property(self, "modulate:a", 1.0, .18)
	_layout()

func close() -> void:visible = false;typing = -1

func finished_typing() -> bool:return typing < 0

func _process(dt: float) -> void:
	if not visible:return
	age += dt;line_age += dt
	if typing >= 0:
		typing += dt * CHARS_PER_SECOND;body.visible_characters = int(typing)
		if typing >= body.get_total_character_count():typing = -1;body.visible_characters = -1
	next_mark.visible = typing < 0 and tap_advance and line_age >= TAP_DELAY and fmod(age, .9) < .6
	_layout()

func _gui_input(event: InputEvent) -> void:
	var tapped: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT or event is InputEventScreenTouch and event.pressed
	if not tapped:return
	accept_event();tap()

## A tap on the screen. One touch arrives as a touch and as a mouse click: the second is dropped.
func tap() -> void:
	if not visible or line_age < TAP_DELAY or Time.get_ticks_msec() - last_tap < 250:return
	last_tap = Time.get_ticks_msec()
	if typing >= 0:typing = -1;body.visible_characters = -1
	elif tap_advance:advanced.emit()

func _layout() -> void:
	var view: Vector2 = get_viewport_rect().size
	var w: float = minf(560, view.x - 24)
	size = Vector2(w, 0);size = Vector2(w, get_combined_minimum_size().y)
	# Up from the bottom edge: its lower edge at most three quarters down the screen.
	var low: float = view.y * .75 - size.y
	var y: float = low
	if near.size.x > 0:
		y = near.position.y - size.y - 16 if near.get_center().y > view.y * .5 else near.end.y + 16
		y = clampf(y, 8, maxf(low, near.end.y + 16))
	position = Vector2((view.x - w) * .5, y)
