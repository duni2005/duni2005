class_name CardShine
extends Node
## Keeps a canvas that draws strategy cards redrawing while their rim light runs (StrategyCardArt
## draws a light once round each card's coloured rim every PERIOD seconds, taking RUN seconds).
## Each canvas has its own phase, so cards on different canvases do not shine in step.
const PERIOD: float = 3.6
const RUN: float = 1.3

## 0..1 while the light runs on canvas `c`, else -1.
static func phase(c: Object) -> float:
	if not UiMotion.enabled:return -1.0
	var t: float = fposmod(Time.get_ticks_msec() / 1000.0 + (c.get_instance_id() % 97) * .137, PERIOD)
	return t / RUN if t < RUN else -1.0

func _process(_dt: float) -> void:
	var c := get_parent() as CanvasItem
	if c == null or not c.is_visible_in_tree():return
	# One more redraw right after the run ends clears the light.
	if phase(c) >= 0 or fposmod(Time.get_ticks_msec() / 1000.0 + (c.get_instance_id() % 97) * .137, PERIOD) < RUN + .1:c.queue_redraw()
