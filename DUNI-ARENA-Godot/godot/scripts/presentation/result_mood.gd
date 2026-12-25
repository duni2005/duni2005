class_name ResultMood
## Result page background: a soft gradient from the top and particles falling from the sky.
## "gold" (전투 승리, 예측 성공): light gold, glinting gold flecks. "red" (패배, 실패, 후퇴): red,
## dark red embers drifting down. Any other mood draws nothing.

static func paint(c: CanvasItem, rect: Rect2, mood: String, age: float, radius: float = 12) -> void:
	if mood != "gold" and mood != "red":return
	# (a page not laid out yet has no shape to fill)
	if rect.size.x < 2 * radius + 4 or rect.size.y < 2 * radius + 4:return
	var gold: bool = mood == "gold"
	var tint: Color = Color("ffd76a") if gold else Color("d0303a")
	# Gradient: strongest at the top, fading down, in the page's own rounded shape (a convex
	# outline with a colour linear in y, so the fill is an exact gradient).
	var top: Color = Color(tint, .22 if gold else .26);var low: Color = Color(tint, .03)
	var shape := PackedVector2Array();var colors := PackedColorArray()
	for k in range(96):
		var q: Vector2 = Motion.perimeter_point(rect, radius, k / 96.0);shape.append(q)
		colors.append(top.lerp(low, clampf((q.y - rect.position.y) / maxf(1, rect.size.y), 0, 1)))
	c.draw_polygon(shape, colors)
	# Particles: each has its own lane, speed, size and start, so they never fall in step.
	var count: int = clampi(int(rect.size.x * rect.size.y / 6000), 24, 70)
	for i in range(count):
		var h1: float = fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
		var h2: float = fposmod(sin(i * 78.233) * 12543.123, 1.0)
		var h3: float = fposmod(sin(i * 39.425) * 9631.77, 1.0)
		var speed: float = (38 + h2 * 46) if gold else (22 + h2 * 30)
		var travel: float = rect.size.y + 20
		var y: float = fposmod(h3 * travel + age * speed, travel) - 10
		var x: float = rect.position.x + h1 * rect.size.x + sin(age * (.8 + h2) + i) * (10 if gold else 16)
		var p: Vector2 = Vector2(x, rect.position.y + y)
		# Fade in at the top and out near the bottom.
		var k: float = clampf(y / 40, 0, 1) * clampf((travel - y) / 80, 0, 1)
		var r: float = 1.4 + h1 * 2.2
		if gold:
			var glint: float = .55 + .45 * sin(age * (3 + h3 * 3) + i * 1.7)
			var col: Color = Color("ffe08a").lerp(Color("fff6d0"), h2)
			c.draw_circle(p, r * 2.6, Color(col, .12 * k * glint))
			var s: float = r * (1.1 + .5 * glint)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 1.6), p + Vector2(s, 0), p + Vector2(0, s * 1.6), p - Vector2(s, 0)]), Color(col, .85 * k * glint))
		else:
			var col: Color = Color("8a1820").lerp(Color("c23a32"), h2)
			c.draw_circle(p, r * 2.4, Color(col, .14 * k))
			c.draw_circle(p, r, Color(col, .8 * k))
