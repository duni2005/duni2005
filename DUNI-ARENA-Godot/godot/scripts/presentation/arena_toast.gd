class_name ArenaToast
extends PanelContainer
## A short message pill above the bottom of the screen; it fades on its own. A new one replaces
## the last.

static var current: ArenaToast

static func show_text(tree: SceneTree, text: String) -> void:
	if tree == null or text.is_empty():return
	if is_instance_valid(current):current.queue_free()
	var layer := CanvasLayer.new();layer.layer = 1100;tree.root.add_child(layer)
	var toast := ArenaToast.new();current = toast;layer.add_child(toast)
	var face := ArenaUI.window_style(Color("4d5d92"), Color("1b2438", .96));face.set_corner_radius_all(ArenaUI.RADIUS_BUTTON);face.shadow_size = 8;face.shadow_offset = Vector2(0, 3)
	face.content_margin_left = 16;face.content_margin_right = 16;face.content_margin_top = 10;face.content_margin_bottom = 10
	toast.add_theme_stylebox_override("panel", ArenaUI.frame(face, .6));toast.mouse_filter = Control.MOUSE_FILTER_IGNORE;toast.theme = ArenaUI.get_theme()
	var label := Label.new();label.text = text;label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;label.add_theme_font_size_override("font_size", 14);toast.add_child(label)
	toast.tree_exited.connect(layer.queue_free)
	toast._place.call_deferred()

func _place() -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	reset_size();position = Vector2((view.x - size.x) * .5, view.y * .78 - size.y * .5)
	modulate.a = 0
	var t := create_tween();t.tween_property(self, "modulate:a", 1.0, .15);t.tween_interval(1.6);t.tween_property(self, "modulate:a", 0.0, .3);t.tween_callback(queue_free)
