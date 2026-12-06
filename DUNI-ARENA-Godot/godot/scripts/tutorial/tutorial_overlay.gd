class_name TutorialOverlay
extends CanvasLayer
## The tutorial's screen layer, above everything the game draws:
## - Blocker: swallows every touch except inside the allowed rects (the step's targets), so only
##   those reach the game underneath; locked rects stay blocked even inside an allowed one.
## - Dim: darkens the screen with a soft round-cornered hole over the highlighted target.
## - Marker: a pulsing frame round the highlight and, while the player must act, a bouncing pointer.
## - the dialogue box and the goal window.
const LAYER: int = 2000
const DIM_SHADER := """
shader_type canvas_item;
uniform vec2 area = vec2(1.0);
uniform vec4 hole = vec4(0.0);
uniform float radius = 12.0;
uniform float dim = 0.0;
void fragment() {
	vec2 p = UV * area;
	float a = dim;
	if (hole.z > 0.0) {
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

## Pulsing frame round the highlight, and the pointer that bounces towards it.
class Marker extends Control:
	var target := Rect2()
	var pointer: bool = false
	var age: float = 0
	func _ready() -> void:mouse_filter = Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	func _process(dt: float) -> void:
		age += dt
		if target.size.x > 0:queue_redraw()
	func _draw() -> void:
		if target.size.x <= 0:return
		var pulse: float = .5 + .5 * sin(age * 5.5)
		var frame: Rect2 = target.grow(4 + 5 * pulse)
		var style := StyleBoxFlat.new();style.bg_color = Color(0, 0, 0, 0);style.border_color = Color(ArenaUI.GOLD, .55 + .45 * pulse);style.set_border_width_all(3);style.set_corner_radius_all(14)
		draw_style_box(style, frame)
		var glow := StyleBoxFlat.new();glow.bg_color = Color(0, 0, 0, 0);glow.border_color = Color(ArenaUI.GOLD, .18 * (1 - pulse));glow.set_border_width_all(2);glow.set_corner_radius_all(18)
		draw_style_box(glow, frame.grow(6 + 8 * pulse))
		if not pointer:return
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

func _ready() -> void:
	layer = LAYER
	dim_rect = ColorRect.new();dim_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE;dim_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new();mat.shader = Shader.new();mat.shader.code = DIM_SHADER;dim_rect.material = mat;add_child(dim_rect)
	blocker = Blocker.new();add_child(blocker)
	marker = Marker.new();add_child(marker)
	goal = TutorialGoalPanel.new();add_child(goal)
	dialogue = TutorialDialogueBox.new();add_child(dialogue)
	blocker.tapped.connect(dialogue.tap)

func _process(dt: float) -> void:
	dim_amount = move_toward(dim_amount, dim_target, dt * 3.5)
	var mat: ShaderMaterial = dim_rect.material
	mat.set_shader_parameter("area", dim_rect.size);mat.set_shader_parameter("dim", dim_amount * .62)
	var hole: Rect2 = marker.target.grow(6) if marker.target.size.x > 0 else Rect2()
	mat.set_shader_parameter("hole", Vector4(hole.position.x, hole.position.y, hole.size.x, hole.size.y))
	# The dialogue box sits next to what it talks about.
	dialogue.near = marker.target

## The highlighted target this frame (empty: none); `dimmed` darkens the rest of the screen.
func set_highlight(rect: Rect2, dimmed: bool, pointer: bool) -> void:
	marker.target = rect;marker.pointer = pointer and rect.size.x > 0
	dim_target = 1.0 if dimmed and rect.size.x > 0 else 0.0
	if rect.size.x <= 0:marker.queue_redraw()

func set_input(allow: Array[Rect2], locks: Array[Rect2]) -> void:
	blocker.allow = allow;blocker.locks = locks;blocker.set_modal(allow.is_empty())
