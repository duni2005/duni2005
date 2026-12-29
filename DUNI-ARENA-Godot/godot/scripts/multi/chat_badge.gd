class_name ChatBadge
extends Button
## A player's round icon in 멀티 대전 (the unit picked as its icon, blue ring: me, red: the
## opponent; its name on a plate at the bottom) with the chat bubble of
## that player's last line above it (below with `below`), kept on screen on the `align` side.
const SHOW_TIME: float = 3
var game: MultiMatch
var player: int = 0
var mine: bool = false
var below: bool = false
## -1: the bubble starts at the icon's left edge; 1: it ends at the right edge.
var align: int = -1
var line: String = ""
var left: float = 0
var bubble: Control
var side: float = 60

static func make(match_game: MultiMatch, index: int, own: bool, under: bool, edge: int, tap: Callable, width: float = 60) -> ChatBadge:
	var badge := ChatBadge.new();badge.game = match_game;badge.player = index;badge.mine = own
	badge.below = under;badge.align = edge;badge.side = width
	if tap.is_valid():ArenaUI.bind(badge, tap)
	else:badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return badge

func _ready() -> void:
	flat = true;focus_mode = Control.FOCUS_NONE;custom_minimum_size = Vector2(side, side)
	tooltip_text = "나" if mine else "상대"
	bubble = Control.new();bubble.top_level = true;bubble.z_index = 50;bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE;bubble.draw.connect(_draw_bubble);add_child(bubble);bubble.hide()
	game.said.connect(_said);game.profile_changed.connect(queue_redraw)
	set_process(false)

func _said(index: int, chat: int) -> void:
	if index != player:return
	line = MultiMatch.CHAT[chat];left = SHOW_TIME;bubble.show();set_process(true);_place();bubble.queue_redraw()

func _process(dt: float) -> void:
	left -= dt
	if left <= 0:bubble.hide();set_process(false);return
	_place()

func _tone() -> Color:return ArenaUI.INFO if mine else ArenaUI.DANGER

func _place() -> void:
	var font: Font = get_theme_default_font()
	var box := Vector2(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 28, 36)
	var at: Rect2 = get_global_rect();var view: Vector2 = get_viewport_rect().size
	var x: float = at.position.x if align < 0 else at.end.x - box.x
	x = clampf(x, 4, maxf(4, view.x - box.x - 4))
	var y: float = at.end.y + 8 if below else at.position.y - box.y - 8
	bubble.position = Vector2(x, y);bubble.size = box
	# A short pop as the bubble comes in, then a fade at the end.
	var pop: float = clampf((SHOW_TIME - left) / .12, 0, 1)
	bubble.pivot_offset = Vector2(at.get_center().x - x, box.y if not below else 0);bubble.scale = Vector2.ONE * lerpf(.85, 1, pop)
	bubble.modulate.a = clampf(left / .3, 0, 1) * pop
	bubble.queue_redraw()

func _draw_bubble() -> void:
	var box: Vector2 = bubble.size
	var style := StyleBoxFlat.new();style.bg_color = Color("1b2438");style.border_color = _tone();style.set_border_width_all(2);style.set_corner_radius_all(12)
	bubble.draw_style_box(style, Rect2(Vector2.ZERO, box))
	# The tail points at the icon.
	var tip_x: float = clampf(get_global_rect().get_center().x - bubble.position.x, 14, box.x - 14)
	var edge: float = 0.0 if below else box.y;var out: float = -7.0 if below else 7.0
	var tail := PackedVector2Array([Vector2(tip_x - 7, edge - out * .3), Vector2(tip_x, edge + out), Vector2(tip_x + 7, edge - out * .3)])
	bubble.draw_colored_polygon(tail, style.bg_color)
	bubble.draw_polyline(PackedVector2Array([Vector2(tip_x - 7, edge), Vector2(tip_x, edge + out), Vector2(tip_x + 7, edge)]), _tone(), 2, true)
	bubble.draw_string(get_theme_default_font(), Vector2(0, box.y * .5 + 5), line, HORIZONTAL_ALIGNMENT_CENTER, box.x, 14, ArenaUI.TEXT)

## A player's icon in `rect`: its unit with a blue (me) or red ring, or the plain mark.
static func paint(canvas: CanvasItem, rect: Rect2, profile: Dictionary, own: bool, tint: Color = Color.WHITE) -> void:
	var tone: Color = ArenaUI.INFO if own else ArenaUI.DANGER;var icon: int = int(profile.icon)
	if icon >= 0:UnitIcon.draw_team(canvas, rect, icon, tone, tint.a);return
	var c: Vector2 = rect.get_center();var r: float = minf(rect.size.x, rect.size.y) * .5
	canvas.draw_circle(c, r, Color("1b2438", tint.a));canvas.draw_arc(c, r - 1, 0, TAU, 48, Color(tone, tint.a), 2, true)
	ArenaIcon.draw(canvas, c, "heroBadge" if own else "miniboss", r * 1.1, tint)

## 봇: a small tag on the icon's top right.
static func bot_tag(canvas: CanvasItem, rect: Rect2, alpha: float = 1.0) -> void:
	var font: Font = canvas.get_theme_default_font() if canvas is Control else ThemeDB.fallback_font;var h: float = clampf(rect.size.y * .3, 13, 17);var fs: int = int(h * .68)
	var w: float = font.get_string_size("봇", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 8
	var at := Rect2(Vector2(rect.end.x - w * .8, rect.position.y - h * .15), Vector2(w, h))
	var style := StyleBoxFlat.new();style.bg_color = Color("5a6378", alpha);style.border_color = Color("131a2b", alpha);style.set_border_width_all(1);style.set_corner_radius_all(int(h * .5))
	canvas.draw_style_box(style, at)
	canvas.draw_string(font, Vector2(at.position.x, at.position.y + h * .5 + fs * .36), "봇", HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color(1, 1, 1, alpha))

func _draw() -> void:
	var c: Vector2 = size * .5;var r: float = minf(size.x, size.y) * .5 - 2
	var profile: Dictionary = game.profiles[player]
	paint(self, Rect2(c - Vector2.ONE * r, Vector2.ONE * r * 2), profile, mine, Color(1, 1, 1, .6 if is_pressed() else 1.0))
	if game.is_bot(player):bot_tag(self, Rect2(c - Vector2.ONE * r, Vector2.ONE * r * 2))
	var name: String = game.name_of(player)
	if name.is_empty() or size.y < 56:return
	# The name on a small plate over the icon's bottom edge.
	var font: Font = get_theme_default_font()
	var plate := Vector2(minf(font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 12, size.x + 20), 17)
	var at := Rect2(Vector2(c.x - plate.x * .5, size.y - plate.y + 3), plate)
	var style := StyleBoxFlat.new();style.bg_color = Color("131a2b");style.border_color = _tone();style.set_border_width_all(2);style.set_corner_radius_all(8)
	draw_style_box(style, at)
	draw_string(font, Vector2(at.position.x, at.position.y + 12.5), name, HORIZONTAL_ALIGNMENT_CENTER, at.size.x, 11, ArenaUI.TEXT)
