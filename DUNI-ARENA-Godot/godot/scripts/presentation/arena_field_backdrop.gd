class_name ArenaFieldBackdrop
extends Control
## The field's surroundings painted behind a battle screen's UI, lined up with the board and the
## battle camera, so the scenery shows all around the square arena instead of the plain screen
## background. Sits just above the screen background and ignores input.
var board: DeploymentBoard
var light: FieldLight
var shade: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Sunlight over the scenery, then the screen's dark top and bottom edges over that.
	light = FieldLight.new();add_child(light)
	shade = Control.new();shade.mouse_filter = Control.MOUSE_FILTER_IGNORE;shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(shade)
	shade.draw.connect(_draw_shade)
	var background: Node = get_parent().get_node_or_null("PresentationBackground")
	get_parent().move_child.call_deferred(self, background.get_index() + 1 if background != null else 0)

func _process(_dt: float) -> void:
	queue_redraw();shade.queue_redraw()
	var shown: bool = is_instance_valid(board) and board.is_visible_in_tree() and board.board_rect().size.x >= 2
	light.visible = shown
	if shown:light.hole = _covered();light.set_view(_view(), _side())

## In battle the board paints an opaque floor over its square (CombatPresentation.draw_ground),
## so the scenery's light under it is never seen: that rect, in this control's space.
func _covered() -> Rect2:
	if board.editing or board.presentation == null or not is_instance_valid(board.presentation.battle):return Rect2()
	for item in [board, board.presentation, board.presentation.ground_layer]:
		if item == null or not item.is_visible_in_tree() or item.modulate.a < .999 or item.self_modulate.a < .999:return Rect2()
	var rect: Rect2 = board.board_rect();var at: Vector2 = board.global_position - global_position
	return Rect2(at + rect.position, Vector2.ONE * rect.size.x).intersection(Rect2(at, board.size))

func _side() -> float:return board.floor_side() if board.has_method("floor_side") else 800.0

## Arena space → this control, lined up with the board and the battle camera.
func _view() -> Transform2D:
	var rect: Rect2 = board.board_rect();var side: float = _side()
	var span: float = board.floor_span() if board.has_method("floor_span") else 800.0
	var view := Transform2D(0, Vector2.ONE * rect.size.x / span, 0, board.global_position - global_position + rect.position)
	if not board.editing and board.presentation != null and is_instance_valid(board.presentation.battle):view = view * board.presentation.camera.transform()
	elif board.editing and board.has_method("edit_transform"):
		# Placing: the zoomable board view, with the garden drawn at its own scale.
		view = Transform2D(0, Vector2.ONE * rect.size.x / ArenaMap.BOARD, 0, board.global_position - global_position + rect.position) * board.edit_transform() * Transform2D(0, Vector2.ONE * ArenaMap.BOARD / side, 0, Vector2.ZERO)
	return view

func _draw() -> void:
	if not is_instance_valid(board) or not board.is_visible_in_tree() or board.board_rect().size.x < 2:return
	draw_set_transform_matrix(_view())
	VisualShapes.arena(self, ArenaFloor.MARGIN, _side())

## The screen darkens towards its top and bottom edges, stopping at the visible field.
func _draw_shade() -> void:
	if not is_instance_valid(board) or not board.is_visible_in_tree():return
	var field := Rect2(board.global_position - global_position, board.size)
	# A zoomed placing view fills the screen past the board: the edges stop darkening with it.
	var zoomed: float = clampf((board.edit_zoom - 1) * 3, 0, 1) if board.editing and board.has_method("edit_transform") else 0.0
	if zoomed >= 1:return
	var dark := Color(.03, .05, .1, .85 * (1 - zoomed));var clear := Color(dark, 0)
	if field.position.y > 0:shade.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, field.position.y), Vector2(0, field.position.y)]), PackedColorArray([dark, dark, clear, clear]))
	if field.end.y < size.y:shade.draw_polygon(PackedVector2Array([Vector2(0, field.end.y), Vector2(size.x, field.end.y), size, Vector2(0, size.y)]), PackedColorArray([clear, clear, dark, dark]))
