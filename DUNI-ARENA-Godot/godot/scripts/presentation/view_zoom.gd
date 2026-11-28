class_name ViewZoom
extends RefCounted
## A player's zoom and pan over a view (pinch, wheel, drag), shared by the battle camera and the
## placing board. Everything is in the view's own units: `visible` is the part of it the screen
## shows (the board control can be taller than its square), `content` what may be looked at (the
## field and a little of its fringe). `center` is the view point shown at the middle of `visible`.
##
## Rules: the point under the fingers stays under them while zooming; zoomed in, the screen never
## leaves the content (the field keeps filling the screen's edges, no void slides in); a content
## smaller than the screen on an axis stays inside it. At zoom 1 the transform is the identity.
var zoom: float = 1
var center := Vector2(400, 400)
var visible := Rect2(0, 0, 800, 800)
var content := Rect2(0, 0, 800, 800)
var max_zoom: float = 2.5
## Seconds since the player last zoomed or panned.
var idle: float = 0

func transform() -> Transform2D:
	if zoom <= 1.001:return Transform2D.IDENTITY
	return Transform2D(0, Vector2.ONE * zoom, 0, visible.get_center() - center * zoom)
## The view point under `point` (a view-unit point on the screen).
func under(point: Vector2) -> Vector2:return center + (point - visible.get_center()) / zoom if zoom > 1.001 else point

func zoom_by(factor: float, point: Vector2) -> void:
	idle = 0
	var held: Vector2 = under(point)
	zoom = clampf(zoom * factor, 1, max_zoom)
	if zoom <= 1.001:reset();return
	center = held - (point - visible.get_center()) / zoom
	clamp_center()
func pan_by(delta: Vector2) -> void:
	idle = 0
	if zoom <= 1.001:return
	center -= delta / zoom
	clamp_center()
## Back toward `limit` (1: no zoom) at `rate`; the view eases back to the middle with it.
func relax(dt: float, limit: float = 1, rate: float = 6) -> void:
	if zoom <= limit + .001:return
	var k: float = 1 - exp(-dt * rate)
	var target: float = maxf(limit, lerpf(zoom, limit, k) - .002)
	if limit <= 1:center = center.lerp(visible.get_center(), clampf((zoom - target) / maxf(.001, zoom - 1), 0, 1))
	zoom = target
	if zoom <= 1.001:reset()
	else:clamp_center()
func reset() -> void:zoom = 1;center = visible.get_center()

## Keeps the screen on the content (see the class note).
func clamp_center() -> void:
	if zoom <= 1.001:return
	var half: Vector2 = visible.size * .5 / zoom
	for axis in range(2):
		var lo: float = content.position[axis] + half[axis];var hi: float = content.end[axis] - half[axis]
		center[axis] = clampf(center[axis], minf(lo, hi), maxf(lo, hi))
