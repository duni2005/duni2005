class_name AltarRite
extends Control
## 제단의 힘을 받기. The screen dims over the altar picture with the unit standing on it; light
## pours down, a pool of light gathers under it and motes drift in while the chance shows. Then:
## success: a warm flash, a bloom opening out and rising sparkles, "Lv.n → Lv.n+1"; failure: the
## light drains to violet, a short shudder, soft curse smoke and the 제단의 저주 sign fading in over
## the dimmed unit, "Lv.n → Lv.n-5". Light, glow and particles only (no drawn shapes). A tap first skips to the verdict,
## then closes it; `finished` fires once. The outcome is decided before it opens
## (TowerContentService.altar()).
signal finished
const ART := preload("res://assets/ui/events/altar.png")
const INTRO: float = .5
const REVEAL: float = 2.4
const DONE: float = 3.4
const GOLD := Color("ffd36b")
const CURSE := Color("c77dff")
const BLOOD := Color("ff5f7a")

var outcome: Dictionary = {}
var age: float = 0
var closing_at: float = -1
var motes: Array[Dictionary] = []
var bursts: Array[Dictionary] = []
var revealed: bool = false
var _done: bool = false

static func open(tree: SceneTree, result: Dictionary) -> AltarRite:
	var layer := CanvasLayer.new();layer.layer = 90;tree.root.add_child(layer)
	var rite := AltarRite.new();rite.outcome = result;rite.set_anchors_preset(Control.PRESET_FULL_RECT);layer.add_child(rite)
	rite.finished.connect(layer.queue_free)
	return rite

func won() -> bool:return bool(outcome.get("success", false))
func _ready() -> void:mouse_filter = Control.MOUSE_FILTER_STOP

## The altar picture: a square in the upper middle.
func art_rect() -> Rect2:
	var side: float = minf(minf(size.x * .86, size.y * .5), 520)
	return Rect2(Vector2((size.x - side) * .5, size.y * .42 - side * .5), Vector2(side, side))
func unit_point() -> Vector2:var r: Rect2 = art_rect();return r.position + Vector2(r.size.x * .5, r.size.y * .5)
func unit_side() -> float:return art_rect().size.x * .34

func _process(dt: float) -> void:
	age += dt
	var at: Vector2 = unit_point();var side: float = art_rect().size.x
	# Charging: motes drawn in towards the unit.
	if age > INTRO and age < REVEAL and motes.size() < 90:
		for i in range(3):
			var from: Vector2 = at + Vector2.from_angle(randf() * TAU) * side * randf_range(.45, .7)
			motes.append({"p": from, "v": Vector2.ZERO, "life": randf_range(.6, 1.0), "max": 1.0, "col": GOLD.lerp(Color.WHITE, randf() * .5), "r": randf_range(2, 4.5), "pull": true})
	if age >= REVEAL and not revealed:_reveal()
	for list in [motes, bursts]:
		for p in list:
			p.life -= dt
			if p.get("pull", false):p.v = p.v.lerp((at - p.p) * 3.2, minf(1, dt * 6))
			else:p.v += Vector2(0, p.get("g", 0)) * dt;p.v *= 1 - p.get("drag", 1.2) * dt
			p.p += p.v * dt
		list.assign(list.filter(func(p):return p.life > 0))
	if closing_at >= 0 and age - closing_at >= .3 and not _done:_done = true;finished.emit()
	queue_redraw()

func _reveal() -> void:
	revealed = true;motes.clear()
	var at: Vector2 = unit_point();var side: float = art_rect().size.x
	if won():
		for i in range(40):
			var d := Vector2.from_angle(randf() * TAU)
			bursts.append({"p": at + d * side * .05, "v": d * randf_range(90, 300) * side / 400 + Vector2(0, -40), "life": randf_range(1.0, 1.8), "max": 1.8, "col": GOLD.lerp(Color.WHITE, randf() * .6), "r": randf_range(3, 6), "star": randf() < .35, "drag": 1.8, "g": -30})
	else:
		for i in range(26):
			var x: float = randf_range(-1, 1)
			bursts.append({"p": at + Vector2(x * side * .2, side * .12), "v": Vector2(x * 30, randf_range(-90, -40)) * side / 400, "life": randf_range(1.2, 2.2), "max": 2.2, "col": CURSE.lerp(Color("3a1452"), randf() * .5), "r": randf_range(12, 24), "smoke": true, "drag": .8})

func _gui_input(event: InputEvent) -> void:
	accept_event()
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):return
	if age < REVEAL:age = REVEAL;return
	if age >= REVEAL + .6 and closing_at < 0:closing_at = age

func _draw() -> void:
	var fade: float = clampf(age / INTRO, 0, 1);var out: float = 1 - clampf((age - closing_at) / .3, 0, 1) if closing_at >= 0 else 1.0
	var alpha: float = fade * out
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.06, .9 * alpha))
	var t: float = age - REVEAL
	# A failure gives a short, small shudder.
	var shake := Vector2.ZERO
	if revealed and not won() and t < .4:shake = Vector2(sin(age * 83), cos(age * 71)) * 5 * (1 - t / .4)
	draw_set_transform(shake)
	var r: Rect2 = art_rect();var at: Vector2 = unit_point();var side: float = r.size.x;var us: float = unit_side()
	var charge: float = clampf((age - INTRO) / (REVEAL - INTRO), 0, 1)
	# The light: gold while it gathers and on success, draining to violet on failure.
	var drain: float = clampf(t / .5, 0, 1) if revealed and not won() else 0.0
	var light: Color = GOLD.lerp(CURSE, drain)
	draw_texture_rect(ART, r, false, Color(1, 1, 1, alpha))
	draw_rect(r, Color(0.03, 0.02, 0.08, (.35 + .25 * charge + .2 * drain) * alpha))
	var beat: float = .5 + .5 * sin(age * (3 + 6 * charge))
	var fall: float = 1.0 if not revealed else maxf(0, 1 - t / 1.0)
	# A soft column of light from above and a pool of it on the altar floor.
	VfxArt.glow(self, Vector2(at.x, r.position.y + side * .22), side * .22, light, (.2 + .4 * charge + .1 * beat) * alpha * fall, 2.4)
	VfxArt.glow(self, at + Vector2(0, us * .62), us * 1.1, light, (.25 + .35 * charge) * alpha * (1 - drain * .5), .3)
	VfxArt.glow(self, at, us * (1.0 + .5 * charge), light, (.3 + .3 * charge + .1 * beat) * alpha * (1 - drain * .4))
	if revealed and won():_draw_success(at, us, side, t, alpha)
	# The unit; a little pop on success, sinking into shadow on failure.
	var pop: float = 1.0
	if revealed and won():pop = 1 + .14 * sin(clampf(t / .4, 0, 1) * PI)
	var hover: float = sin(age * 2.2) * us * .03 * (1.0 if not revealed else 0.0)
	var ur := Rect2(at - Vector2.ONE * us * .5 * pop + Vector2(0, hover), Vector2.ONE * us * pop)
	UnitIcon.draw(self, ur, int(outcome.get("unit_type", 0)), alpha)
	if drain > 0:VfxArt.glow(self, at, us * .62, Color(.12, .02, .2), .65 * drain * alpha)
	for p in motes:VfxArt.glow(self, p.p, p.r * 2.5, p.col, clampf(p.life, 0, 1) * alpha)
	for p in bursts:
		var life: float = clampf(p.life / p.max, 0, 1)
		if p.get("star", false):VfxArt.star(self, p.p, p.r * 1.4, p.col, life * alpha, age * 2)
		elif p.get("smoke", false):VfxArt.glow(self, p.p, p.r * (2 - life), p.col, .45 * life * alpha)
		else:VfxArt.glow(self, p.p, p.r * 2, p.col, life * alpha)
	if revealed and not won():_draw_failure(at, us, side, t, alpha)
	draw_set_transform(Vector2.ZERO)
	# The verdict lands with a soft flash: warm white, or a dim violet.
	if revealed and t < .45:draw_rect(Rect2(Vector2.ZERO, size), (Color(1, .97, .85) if won() else Color(.35, .05, .4)) * Color(1, 1, 1, (.55 if won() else .4) * (1 - t / .45) * alpha))
	_draw_text(r, t, alpha)

## A bloom that opens out and fades, a soft halo spreading past the picture.
func _draw_success(at: Vector2, us: float, side: float, t: float, alpha: float) -> void:
	var w: float = clampf(t / .9, 0, 1)
	VfxArt.glow(self, at, us * (1 + 2.4 * w), GOLD.lerp(Color.WHITE, .5), .55 * (1 - w) * alpha)
	VfxArt.glow(self, at, us * (.8 + .3 * sin(age * 3)), Color("fff2c0"), (.35 + .15 * sin(age * 3)) * alpha)

## The 제단의 저주 sign fades in above the dimmed unit on a violet glow.
func _draw_failure(at: Vector2, us: float, side: float, t: float, alpha: float) -> void:
	var show: float = clampf((t - .3) / .5, 0, 1)
	if show <= 0:return
	var sign_at := at + Vector2(0, -us * (.95 + .08 * (1 - show) + .03 * sin(age * 2)))
	VfxArt.glow(self, sign_at, us * .6, CURSE, (.45 + .15 * sin(age * 3)) * alpha * show)
	ArenaIcon.draw(self, sign_at, "altarCurse", us * .62, Color(1, 1, 1, alpha * show))

func _draw_text(r: Rect2, t: float, alpha: float) -> void:
	var font: Font = ArenaUI.heading_font();var body: Font = get_theme_default_font()
	var y: float = r.end.y + 44
	if not revealed:
		_centered(font, "제단의 힘을 받는 중...", r.position.y - 18, 22, Color("f0e2b0", alpha))
		_centered(font, "성공 확률 %d%%" % int(outcome.get("chance", 0)), y, 26, Color(GOLD, alpha * (.7 + .3 * sin(age * 6))))
		return
	var show: float = clampf(t / .3, 0, 1) * alpha
	var before: int = int(outcome.get("level_before", 0));var after: int = int(outcome.get("level", before))
	if won():
		_centered(font, "성공!", y, 40 + 8 * maxf(0, 1 - t / .3), Color(GOLD, show))
		_centered(font, "Lv.%d → Lv.%d" % [before, after], y + 40, 24, Color(Color("fff2c0"), show))
		_centered(body, "다음 성공 확률 %d%%" % int(outcome.get("next_chance", 0)), y + 72, 17, Color(Color("d8c8a0"), show))
	else:
		_centered(font, "실패...", y, 40, Color(BLOOD, show))
		_centered(font, "Lv.%d → Lv.%d" % [before, after], y + 40, 24, Color(Color("ffc0cc"), show))
		_centered(body, "제단의 저주 · 받는 피해 +10% (영구)", y + 72, 17, Color(CURSE.lightened(.3), show))
	if t > .8:_centered(body, "눌러서 계속", size.y - 36, 14, Color(1, 1, 1, .5 * alpha * (.6 + .4 * sin(age * 3))))

func _centered(font: Font, text: String, y: float, font_size: float, col: Color) -> void:
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(font_size)).x
	draw_string(font, Vector2((size.x - w) * .5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(font_size), col)
