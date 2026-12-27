class_name TutorialOverlay
extends CanvasLayer
## The tutorial's screen layer, above everything the game draws:
## - Blocker: swallows every touch except inside the allowed rects (the step's targets), so only
##   those reach the game underneath; locked rects stay blocked even inside an allowed one.
## - Dim: darkens the screen with soft round-cornered holes over the highlighted targets (up to 4).
## - Marker: a pulsing frame round each highlight and, while the player must act, a bouncing pointer
##   (or a finger dragging the target up);
##   also the burst of light when hidden UI is revealed.
## - the dialogue box and the goal window.
## - Finale: the "튜토리얼 완료!" banner with its light and sparks.
const LAYER: int = 2000
const DIM_SHADER := """
shader_type canvas_item;
uniform vec2 area = vec2(1.0);
uniform vec4 holes[4];
uniform int hole_count = 0;
uniform float radius = 12.0;
uniform float dim = 0.0;
void fragment() {
	vec2 p = UV * area;
	float a = dim;
	for (int i = 0; i < hole_count; i++) {
		vec4 hole = holes[i];
		vec2 h = hole.zw * 0.5;
		vec2 q = abs(p - (hole.xy + h)) - h + radius;
		float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
		a *= smoothstep(0.0, 8.0, d);
	}
	COLOR = vec4(0.0, 0.01, 0.05, a);
}
"""
var blocker: Blocker
var dim_rect: ColorRect
var marker: Marker
var dialogue: TutorialDialogueBox
var goal: TutorialGoalPanel
var finale: Finale
var dim_amount: float = 0
var dim_target: float = 0

## Input gate: takes every touch that is not inside an allowed rect.
class Blocker extends Control:
	signal tapped
	var allow: Array[Rect2] = []
	var locks: Array[Rect2] = []
	func _ready() -> void:mouse_filter = Control.MOUSE_FILTER_STOP;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	func _has_point(point: Vector2) -> bool:
		for r in locks:
			if r.has_point(point):return true
		for r in allow:
			if r.has_point(point):return false
		return true
	func _gui_input(event: InputEvent) -> void:
		accept_event()
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT or event is InputEventScreenTouch and event.pressed:tapped.emit()
	## While nothing may be touched, no list scrolls either (DragScroll obeys the topmost modal).
	func set_modal(on: bool) -> void:
		if on and not is_in_group(DragScroll.MODAL):add_to_group(DragScroll.MODAL)
		elif not on and is_in_group(DragScroll.MODAL):remove_from_group(DragScroll.MODAL)

## Pulsing frames round the highlights, the pointer that bounces towards the first, and reveal bursts.
class Marker extends Control:
	var targets: Array[Rect2] = []
	var target := Rect2() # the first one
	var pointer: bool = false
	var age: float = 0
	var bursts: Array = [] # [rect, age]
	var breaks: Array = [] # [rect, age]: a padlock that shakes, splits and falls away
	var shut: Array[Rect2] = [] # a step's locked targets, darkened inside its highlight
	var done: Array[Rect2] = [] # a multi-target step's finished targets: a check on each
	var hint: String = "" # "drag_up": a finger drags up over the target instead of the pointer
	func _ready() -> void:mouse_filter = Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	func _process(dt: float) -> void:
		age += dt
		for b in bursts:b[1] += dt
		bursts = bursts.filter(func(b):return b[1] < .9)
		for b in breaks:b[1] += dt
		breaks = breaks.filter(func(b):return b[1] < 1.3)
		if target.size.x > 0 or not bursts.is_empty() or not breaks.is_empty():queue_redraw()
	func _draw() -> void:
		for b in breaks:
			var t: float = b[1];var c: Vector2 = b[0].get_center()
			if t > .55:
				var k: float = (t - .55) / .75;var glow: Rect2 = b[0].grow(6 + 10 * k)
				var style := StyleBoxFlat.new();style.bg_color = Color(1, .93, .62, .3 * (1 - k));style.border_color = Color(ArenaUI.GOLD, 1 - k);style.set_border_width_all(3);style.set_corner_radius_all(16)
				draw_style_box(style, glow)
			var shake: float = sin(t * 60) * 3 * clampf(t / .55, 0, 1) if t < .55 else 0.0
			var split: float = maxf(0, t - .55);var fade: float = clampf(1 - split / .6, 0, 1)
			if fade <= 0:continue
			for side in [-1, 1]:
				var o: Vector2 = c + Vector2(shake + side * split * 90, split * split * 260);var a: float = side * split * 2.2
				draw_set_transform(o, a)
				draw_rect(Rect2(Vector2(-13 if side < 0 else 0, -2), Vector2(13, 22)), Color("d9a93c", fade))
				draw_arc(Vector2(0, -2), 9, PI if side < 0 else PI * 1.5, PI * 1.5 if side < 0 else TAU, 8, Color("e8edf7", fade), 4)
				draw_set_transform(Vector2.ZERO)
		for b in bursts:
			var k: float = b[1] / .9;var c: Vector2 = b[0].get_center();var r: float = maxf(b[0].size.x, b[0].size.y) * (.5 + k * 1.1)
			draw_circle(c, r * .8, Color(1, .93, .62, .35 * (1 - k)));draw_arc(c, r, 0, TAU, 48, Color(ArenaUI.GOLD, 1 - k), 4 * (1 - k) + 1, true)
			for i in range(8):
				var d: Vector2 = Vector2.from_angle(i * TAU / 8 + .4);draw_line(c + d * r * .7, c + d * r * (1.05 + .25 * k), Color(1, .95, .7, 1 - k), 2.5, true)
		for r in shut:
			var dark := StyleBoxFlat.new();dark.bg_color = Color(.02, .03, .08, .62);dark.set_corner_radius_all(10);draw_style_box(dark, r)
		for r in done:
			var c: Vector2 = r.get_center();var rad: float = clampf(minf(r.size.x, r.size.y) * .22, 14, 26)
			draw_circle(c, rad + 3, Color(0, 0, 0, .45));draw_circle(c, rad, Color("2f9e5b"));draw_arc(c, rad, 0, TAU, 32, Color("bff2cf"), 2, true)
			draw_polyline(PackedVector2Array([c + Vector2(-.45, 0) * rad, c + Vector2(-.12, .34) * rad, c + Vector2(.48, -.36) * rad]), Color.WHITE, maxf(3, rad * .18), true)
		if target.size.x <= 0:return
		var pulse: float = .5 + .5 * sin(age * 5.5)
		for t in targets:
			var frame: Rect2 = t.grow(4 + 5 * pulse)
			var style := StyleBoxFlat.new();style.bg_color = Color(0, 0, 0, 0);style.border_color = Color(ArenaUI.GOLD, .55 + .45 * pulse);style.set_border_width_all(3);style.set_corner_radius_all(14)
			draw_style_box(style, frame)
			var glow := StyleBoxFlat.new();glow.bg_color = Color(0, 0, 0, 0);glow.border_color = Color(ArenaUI.GOLD, .18 * (1 - pulse));glow.set_border_width_all(2);glow.set_corner_radius_all(18)
			draw_style_box(glow, frame.grow(6 + 8 * pulse))
		if not pointer:return
		if hint == "drag_up":_draw_drag_up();return
		# The pointer sits above the target (below it when the target is near the top) and taps towards it.
		var below: bool = target.position.y < 110
		var dir: float = -1.0 if below else 1.0
		var bounce: float = absf(sin(age * 4.2)) * 12
		var tip := Vector2(target.get_center().x, (target.end.y + 10 if below else target.position.y - 10) - dir * bounce)
		var head: float = 17;var body: float = 26
		var pts := PackedVector2Array([tip, tip + Vector2(-head, -dir * head), tip + Vector2(-head * .42, -dir * head), tip + Vector2(-head * .42, -dir * (head + body)), tip + Vector2(head * .42, -dir * (head + body)), tip + Vector2(head * .42, -dir * head), tip + Vector2(head, -dir * head)])
		var shadow := PackedVector2Array();for p in pts:shadow.append(p + Vector2(2, 3))
		draw_colored_polygon(shadow, Color(0, 0, 0, .35));draw_colored_polygon(pts, Color("fff6d8"))
		pts.append(pts[0]);draw_polyline(pts, Color("1f2342"), 2.5, true)
	## A fingertip that presses on the card and drags it up, again and again, with an up arrow.
	func _draw_drag_up() -> void:
		var k: float = fmod(age, 1.4) / 1.4;var c: Vector2 = target.get_center()
		var rise: float = minf(target.size.y * 1.1, 120);var move: float = clampf((k - .2) / .55, 0, 1);move = move * move * (3 - 2 * move)
		var fade: float = clampf(k / .12, 0, 1) * clampf((1 - k) / .15, 0, 1)
		var tip: Vector2 = c + Vector2(0, target.size.y * .15 - rise * move)
		# The up arrow beside the path.
		var x: float = target.end.x + 16 if target.end.x + 40 < size.x else target.position.x - 16
		var top: Vector2 = Vector2(x, c.y - rise - 6);var bottom: Vector2 = Vector2(x, c.y + 10)
		draw_line(bottom, top + Vector2(0, 8), Color(ArenaUI.GOLD, .9), 5, true)
		draw_primitive(PackedVector2Array([top, top + Vector2(-11, 14), top + Vector2(11, 14)]),PackedColorArray([ Color(ArenaUI.GOLD, .95)]),PackedVector2Array())
		# The trail and the fingertip (a round pad on a short finger).
		if move > 0:draw_line(c + Vector2(0, target.size.y * .15), tip, Color(1, 1, 1, .35 * fade), 10, true)
		draw_circle(tip + Vector2(2, 3), 16, Color(0, 0, 0, .3 * fade))
		draw_rect(Rect2(tip + Vector2(-10, 0), Vector2(20, 34)), Color("fff6d8", fade))
		draw_circle(tip, 14, Color("fff6d8", fade));draw_arc(tip, 14, PI, TAU, 16, Color("1f2342", fade), 2.5, true)
		draw_line(tip + Vector2(-10, 0), tip + Vector2(-10, 34), Color("1f2342", fade), 2.5, true);draw_line(tip + Vector2(10, 0), tip + Vector2(10, 34), Color("1f2342", fade), 2.5, true)
		if move < .05 and k < .3:draw_arc(tip, 18 + 10 * k / .3, 0, TAU, 24, Color(1, 1, 1, .6 * (1 - k / .3)), 2, true)

## 튜토리얼 완료: the screen darkens, rays turn behind the banner, sparks burst and fall; `ready`
## once it may be tapped away (about 2 s).
class Finale extends Control:
	const READY: float = 2.0
	var age: float = -1
	var sparks: Array = [] # [position, velocity, life, colour]
	var label: Label
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);visible = false
		label = Label.new();label.text = "튜토리얼 완료!";label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font", ArenaUI.heading_font());label.add_theme_font_size_override("font_size", 34);label.add_theme_color_override("font_color", ArenaUI.GOLD.lightened(.25))
		label.add_theme_color_override("font_outline_color", Color("2a1c05"));label.add_theme_constant_override("outline_size", 8);label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(label)
	func play() -> void:
		age = 0;visible = true;sparks.clear();_sfx("tutorial_complete");_burst(46)
	func is_ready() -> bool:return age >= READY
	func stop() -> void:visible = false;age = -1
	## Sound hook: no effect sounds are wired in yet.
	func _sfx(_name: String) -> void:pass
	func _burst(n: int) -> void:
		var c: Vector2 = size * .5
		for i in range(n):
			var a: float = randf() * TAU;var colour: Color = [ArenaUI.GOLD, Color("fff3c4"), Color("8fe3ff"), Color("ffb4d8")][i % 4]
			sparks.append([c + Vector2.from_angle(a) * 30, Vector2.from_angle(a) * randf_range(160, 420), randf_range(.9, 1.6), colour])
	func _process(dt: float) -> void:
		if age < 0:return
		var was: float = age;age += dt
		if was < .9 and age >= .9:_burst(24)
		for s in sparks:s[0] += s[1] * dt;s[1] = s[1] * .95 + Vector2(0, 220) * dt;s[2] -= dt
		sparks = sparks.filter(func(s):return s[2] > 0)
		# The banner drops in with a bounce, then breathes.
		var pop: float = clampf(age / .45, 0, 1);var k: float = 1 + 1.70158 * pow(pop - 1, 3) + 0.70158 * pow(pop - 1, 2) if pop < 1 else 1.0
		label.pivot_offset = label.size * .5;label.scale = Vector2.ONE * (k + .04 * sin(age * 3) * clampf(age - .45, 0, 1))
		label.modulate.a = pop
		queue_redraw()
	func _draw() -> void:
		var c: Vector2 = size * .5;var fade: float = clampf(age / .4, 0, 1)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, .01, .05, .6 * fade))
		var r: float = minf(size.x, size.y) * .62
		for i in range(14):
			var a: float = age * .35 + i * TAU / 14
			draw_primitive(PackedVector2Array([c, c + Vector2.from_angle(a - .07) * r, c + Vector2.from_angle(a + .07) * r]),PackedColorArray([ Color(1, .9, .55, .12 * fade)]),PackedVector2Array())
		var glow: float = .5 + .5 * sin(age * 4)
		for j in range(4):draw_circle(c, 70 + j * 26 + 10 * glow, Color(1, .85, .4, (.10 - j * .02) * fade))
		var band := Rect2(c - Vector2(minf(size.x - 32, 360) * .5, 40), Vector2(minf(size.x - 32, 360), 80))
		var style := StyleBoxFlat.new();style.bg_color = Color("1b2644", .92 * fade);style.border_color = Color(ArenaUI.GOLD, fade);style.set_border_width_all(3);style.set_corner_radius_all(18)
		style.shadow_color = Color(ArenaUI.GOLD, .45 * glow * fade);style.shadow_size = 18;draw_style_box(style, band)
		for s in sparks:draw_circle(s[0], 3.2 * clampf(s[2] / .6, 0, 1) + .8, Color(s[3], clampf(s[2] / .6, 0, 1)))
		if is_ready():draw_arc(Vector2(c.x, band.end.y + 46), 12 + 6 * glow, 0, TAU, 28, Color(1, 1, 1, .35 + .35 * glow), 2.5, true)

func _ready() -> void:
	layer = LAYER
	dim_rect = ColorRect.new();dim_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE;dim_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new();mat.shader = Shader.new();mat.shader.code = DIM_SHADER;dim_rect.material = mat;add_child(dim_rect)
	blocker = Blocker.new();add_child(blocker)
	marker = Marker.new();add_child(marker)
	goal = TutorialGoalPanel.new();add_child(goal)
	dialogue = TutorialDialogueBox.new();add_child(dialogue)
	finale = Finale.new();add_child(finale)
	blocker.tapped.connect(dialogue.tap)

func _process(dt: float) -> void:
	dim_amount = move_toward(dim_amount, dim_target, dt * 3.5)
	var mat: ShaderMaterial = dim_rect.material
	mat.set_shader_parameter("area", dim_rect.size);mat.set_shader_parameter("dim", dim_amount * .62)
	var holes := PackedVector4Array()
	for t in marker.targets.slice(0, 4):var h: Rect2 = t.grow(6);holes.append(Vector4(h.position.x, h.position.y, h.size.x, h.size.y))
	var count: int = holes.size()
	while holes.size() < 4:holes.append(Vector4.ZERO)
	mat.set_shader_parameter("holes", holes);mat.set_shader_parameter("hole_count", count)
	# The dialogue box sits next to what it talks about.
	dialogue.near = marker.target

## The highlighted targets this frame (none: empty); `dimmed` darkens the rest of the screen.
func set_highlight(rects: Array[Rect2], dimmed: bool, pointer: bool, hint: String = "") -> void:
	marker.targets = rects;marker.target = rects[0] if not rects.is_empty() else Rect2();marker.hint = hint
	var shown: bool = marker.target.size.x > 0
	marker.pointer = pointer and shown;dim_target = 1.0 if dimmed and shown else 0.0
	if not shown:marker.queue_redraw()

## A burst of light round UI that has just appeared.
func reveal(rect: Rect2) -> void:
	if rect.size.x > 0:marker.bursts.append([rect, 0.0])

## A room's padlock shakes and breaks, then the room glows (about 1.3 s).
func unlock(rect: Rect2) -> void:
	if rect.size.x > 0:marker.breaks.append([rect, 0.0])

## Free play: nothing is blocked.
func set_free(on: bool) -> void:
	blocker.visible = not on
	if on:blocker.set_modal(false)

## Targets a multi-target step has finished: a check on each.
func set_done(rects: Array[Rect2]) -> void:
	marker.done = rects
	if not rects.is_empty():marker.queue_redraw()

## Targets the step keeps shut: drawn dark over the highlight.
func set_shut(rects: Array[Rect2]) -> void:
	marker.shut = rects;marker.queue_redraw()

## `modal`: nothing of the step may be touched, so no list scrolls either.
func set_input(allow: Array[Rect2], locks: Array[Rect2], modal: bool) -> void:
	blocker.allow = allow;blocker.locks = locks;blocker.set_modal(modal)
