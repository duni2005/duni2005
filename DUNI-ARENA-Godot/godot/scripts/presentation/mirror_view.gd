class_name MirrorView
## 멀티 대전 guest's mirrored battle picture: text and HP bars are drawn the right way round,
## flipped back around their own spot.
static var on: bool = false
## The battle's arena → screen transform this frame.
static var view: Transform2D = Transform2D.IDENTITY

## `parent` flipped back around x (unchanged when the picture is not mirrored).
static func upright(parent: Transform2D, x: float) -> Transform2D:
	return parent * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(2 * x, 0)) if on else parent
## Draw the next text around x the right way round; end() goes back to the arena transform.
static func begin(c: CanvasItem, x: float) -> void:
	if on:c.draw_set_transform_matrix(upright(view, x))
static func end(c: CanvasItem) -> void:
	if on:c.draw_set_transform_matrix(view)
