extends Control
## 화면 가장자리 화살표: 화면 밖 사건이 있는 쪽을 가리켜요 (노랑 = 고장, 빨강 = 화재 — 화재는 22단계에서 붙어요).
## markers(): [{pos: 월드 위치(px), col: 팔레트 번호}]. 지금은 고장 난 설비만. 시뮬레이션은 읽기만 해요.

const PAD := 48.0               # 화면 가장자리에서 이만큼 안쪽
const SIZE := 24.0
const BLINK_HZ := 2.0
const TILE := 32.0

var main = null
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func markers() -> Array:
	var out := []
	for b in main.factory.buildings:
		if b.broken:
			out.append({"pos": (Vector2(b.pos) + Vector2(b.size) * 0.5) * TILE, "col": Palette.YELLOW})
	return out


func _process(dt: float) -> void:
	_t += dt
	queue_redraw()


func _draw() -> void:
	var xf: Transform2D = main.get_viewport().get_canvas_transform()
	var vp: Rect2 = main.get_viewport().get_visible_rect()
	var inv := get_global_transform().affine_inverse()
	var area := Rect2(Vector2.ZERO, size).grow(-PAD)
	var c := area.get_center()
	var on := int(_t * BLINK_HZ * 2.0) % 2 == 0
	for m in markers():
		var sp: Vector2 = xf * m["pos"]
		if vp.has_point(sp):
			continue   # 화면 안이면 화살표 없음
		var lp: Vector2 = inv * sp
		var d := (lp - c).normalized()
		# 가운데에서 그 방향으로 나가다 테두리 사각형에 닿는 점
		var tx := INF if is_zero_approx(d.x) else ((area.end.x if d.x > 0 else area.position.x) - c.x) / d.x
		var ty := INF if is_zero_approx(d.y) else ((area.end.y if d.y > 0 else area.position.y) - c.y) / d.y
		var p := c + d * minf(tx, ty)
		var side := Vector2(-d.y, d.x)
		var tri := PackedVector2Array([p + d * SIZE, p - d * SIZE * 0.4 + side * SIZE * 0.8, p - d * SIZE * 0.4 - side * SIZE * 0.8])
		var col := Palette.c(m["col"])
		if not on:
			col = col.darkened(0.35)
		draw_colored_polygon(tri, Palette.c(Palette.INK))
		var g := (tri[0] + tri[1] + tri[2]) / 3.0   # 검은 테두리 안쪽에 색 삼각형
		draw_colored_polygon(PackedVector2Array([g + (tri[0] - g) * 0.68, g + (tri[1] - g) * 0.68, g + (tri[2] - g) * 0.68]), col)
