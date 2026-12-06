class_name TutorialGoalPanel
extends PanelContainer
## Goal window at the top of the screen: slides in with the goal and its count ("0/4"). The count
## pops when it changes. When the goal is met a check appears, the window glows and sparks fly
## (a sound would play here), then after about a second it slides away and `completed_shown`
## fires. It can also be closed while unmet.
signal completed_shown
## Top edge: under the screen's title row (the manager moves it below a page's wallet).
var top: float = 66
var text_label: Label
var count_label: Label
var check: Control
var fx: Control
var goal_value: int = 1
var value: int = 0
var done_age: float = -1
var sparks: Array = [] # [position, velocity, life]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE;visible = false
	var style: StyleBoxFlat = ArenaUI.window_style();add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new();row.add_theme_constant_override("separation", 10);row.mouse_filter = Control.MOUSE_FILTER_IGNORE;add_child(row)
	check = Control.new();check.custom_minimum_size = Vector2(26, 26);check.mouse_filter = Control.MOUSE_FILTER_IGNORE;check.draw.connect(_draw_check);row.add_child(check)
	text_label = Label.new();text_label.add_theme_font_override("font", ArenaUI.heading_font());text_label.add_theme_font_size_override("font_size", 16);text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL;row.add_child(text_label)
	count_label = Label.new();count_label.add_theme_font_override("font", ArenaUI.heading_font());count_label.add_theme_font_size_override("font_size", 18);count_label.add_theme_color_override("font_color", ArenaUI.GOLD);row.add_child(count_label)
	fx = Control.new();fx.mouse_filter = Control.MOUSE_FILTER_IGNORE;fx.draw.connect(_draw_fx);fx.top_level = true;add_child(fx)

func open(text: String, goal: int, start: int = 0) -> void:
	goal_value = maxi(1, goal);value = start;done_age = -1;sparks.clear()
	text_label.text = text;count_label.text = "%d/%d" % [value, goal_value];check.queue_redraw()
	visible = true;_layout();var rest: float = position.y;position.y = -size.y - 10
	create_tween().tween_property(self, "position:y", rest, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func set_value(v: int) -> void:
	v = clampi(v, 0, goal_value)
	if v == value or not visible:return
	value = v;count_label.text = "%d/%d" % [value, goal_value]
	count_label.pivot_offset = count_label.size * .5;count_label.scale = Vector2.ONE * 1.45
	create_tween().tween_property(count_label, "scale", Vector2.ONE, .25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func is_met() -> bool:return value >= goal_value

## The goal is met: check, glow and sparks, then the window leaves (about 1 s).
func complete() -> void:
	if done_age >= 0:return
	done_age = 0;_sfx("goal_complete")
	var center: Vector2 = global_position + size * .5
	for i in range(18):
		var a: float = i * TAU / 18 + randf_range(-.15, .15)
		sparks.append([center + Vector2.from_angle(a) * size.x * .25, Vector2.from_angle(a) * randf_range(90, 200), randf_range(.5, .8)])
	var t := create_tween();t.tween_interval(1.0)
	t.tween_property(self, "position:y", -size.y - 10, .28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_callback(func():visible = false;completed_shown.emit())

## Closes the window without the completion show.
func close() -> void:
	if not visible or done_age >= 0:return
	var t := create_tween();t.tween_property(self, "position:y", -size.y - 10, .25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_callback(func():visible = false)

## Sound hook: no effect sounds are wired in yet.
func _sfx(_name: String) -> void:pass

func _process(dt: float) -> void:
	if not visible:return
	if done_age >= 0:
		done_age += dt
		for s in sparks:s[0] += s[1] * dt;s[1] *= .92;s[2] -= dt
		sparks = sparks.filter(func(s):return s[2] > 0)
		check.queue_redraw();fx.queue_redraw()
		var glow: float = maxf(0, 1 - done_age * 1.4)
		var style: StyleBoxFlat = get_theme_stylebox("panel");style.border_color = ArenaUI.GOLD.lerp(Color("8fa3d1"), 1 - glow);style.shadow_color = Color(ArenaUI.GOLD, .5 * glow);style.shadow_size = int(14 * glow)
	if done_age < 0:_layout_x()

func _layout() -> void:
	var view: Vector2 = get_viewport_rect().size;var w: float = minf(340, view.x - 120) # clear of the synergy tracker on the right
	size = Vector2(w, 0);size = Vector2(w, get_combined_minimum_size().y);position = Vector2((view.x - w) * .5, top)
func _layout_x() -> void:
	var view: Vector2 = get_viewport_rect().size;position.x = (view.x - size.x) * .5

func _draw_check() -> void:
	var c: Vector2 = check.size * .5;var r: float = 11
	var met: bool = done_age >= 0
	check.draw_circle(c, r, Color("12301f") if met else Color("1b2644"));check.draw_arc(c, r, 0, TAU, 24, ArenaUI.HP if met else Color("8fa3d1", .7), 2, true)
	if met:
		var k: float = clampf(done_age / .25, 0, 1)
		var a: Vector2 = c + Vector2(-5, 0);var b: Vector2 = c + Vector2(-1.5, 4);var e: Vector2 = c + Vector2(5.5, -4.5)
		var pts := PackedVector2Array([a, b.lerp(a, 1 - minf(1, k * 2))])
		if k > .5:pts.append(b.lerp(e, (k - .5) * 2))
		check.draw_polyline(pts, ArenaUI.HP, 2.6, true)

func _draw_fx() -> void:
	for s in sparks:fx.draw_circle(s[0], 2.4 * clampf(s[2] / .5, 0, 1) + .6, Color(ArenaUI.GOLD.lightened(.3), clampf(s[2] / .5, 0, 1)))
