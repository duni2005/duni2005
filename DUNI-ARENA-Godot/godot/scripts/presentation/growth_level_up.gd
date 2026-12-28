class_name GrowthLevelUp
extends CanvasLayer
## Guild growth level up (출정 가능 수, 길드 인원 한도, 모집 강화): the screen dims, the growth's
## icon pops up in the middle with light rings, then "레벨 업!", its name and what changed.
## A tap skips it; it also closes by itself after SHOW seconds.
const SHOW: float = 1.9
const FADE: float = .22
var icon: Texture2D
var title: String
var detail: String
var t: float = 0
var closing: float = -1
var view: Control

## Opens over everything; one at a time (a newer one replaces the one still up).
static func open(tree: SceneTree, icon_kind: String, growth_name: String, change: String) -> GrowthLevelUp:
	for old in tree.root.get_children():
		if old is GrowthLevelUp:old.queue_free()
	var show := GrowthLevelUp.new();show.icon = ArenaIcon.texture(icon_kind);show.title = growth_name;show.detail = change
	tree.root.add_child(show);return show

func _ready() -> void:
	layer = 95
	view = Control.new();view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);view.mouse_filter = Control.MOUSE_FILTER_STOP;add_child(view)
	view.draw.connect(_paint);view.gui_input.connect(_input_on_view)
	if not UiMotion.enabled:t = .9

## Mouse only: a phone's touch also arrives as an emulated click.
func _input_on_view(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:skip()
func skip() -> void:
	if closing < 0:closing = 0

func _process(dt: float) -> void:
	t += dt
	if t >= SHOW:skip()
	if closing >= 0:
		closing += dt
		if closing >= FADE:queue_free();return
	view.queue_redraw()

func _paint() -> void:
	var size: Vector2 = view.size;var c := Vector2(size.x * .5, size.y * .42)
	var fade: float = clampf(t / FADE, 0, 1) * (1.0 - clampf(closing / FADE, 0, 1) if closing >= 0 else 1.0)
	view.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .72 * fade))
	# The icon pops in (overshoot, then settles) and breathes.
	var k: float = clampf(t / .45, 0, 1);var pop: float = 1 + 1.70158 * pow(k - 1, 3) + .70158 * pow(k - 1, 2) if k < 1 else 1.0
	var s: float = (96 * pop + 4 * sin(t * 5) * float(k >= 1)) * fade
	# Light rings spreading from it, and a soft glow behind.
	for i in range(3):
		var ring: float = fposmod(t * .9 + i / 3.0, 1.0)
		view.draw_arc(c, 50 + ring * 90, 0, TAU, 64, Color(ArenaUI.GOLD, (1 - ring) * .55 * fade), 3 - ring * 2, true)
	VfxArt.glow(view, c, 110 * fade, Color(ArenaUI.GOLD, .55 * fade), .5)
	if icon != null and s > 1:view.draw_texture_rect(icon, Rect2(c - Vector2(s, s) * .5, Vector2(s, s)), false, Color(1, 1, 1, fade))
	# The text rises in after the icon.
	var tk: float = clampf((t - .25) / .35, 0, 1) * fade;var rise: float = (1 - tk) * 14;var font: Font = ArenaUI.heading_font()
	var y: float = c.y + 80 + rise
	_centered(font, "레벨 업!", y, 34, Color(ArenaUI.GOLD, tk), size.x)
	_centered(font, title, y + 32, 18, Color(1, 1, 1, tk), size.x)
	_centered(view.get_theme_default_font(), detail, y + 56, 15, Color(ArenaUI.TEXT, tk), size.x)
	_centered(view.get_theme_default_font(), "터치하여 넘기기", size.y - 40, 12, Color(ArenaUI.MUTED, tk * .8), size.x)
func _centered(font: Font, text: String, y: float, fs: int, col: Color, width: float) -> void:
	view.draw_string_outline(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, width, fs, 6, Color(0, 0, 0, col.a * .8))
	view.draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, width, fs, col)
