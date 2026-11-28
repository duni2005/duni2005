extends Control
## 핫바 바로 위 HP 바 + 스테미나 바 (숫자 같이, 굵은 픽셀 숫자). 스테미나는 아직 줄지 않아요(자리).
## 플레이어를 읽기만 해요.

const BAR := Vector2(280, 28)
const GAP := 24.0
const ICON := 32.0              # 16×16 하트·번개 2배
const FONT := 20

var player = null
var _shown := Vector2i(-1, -1)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2((ICON + 6.0 + BAR.x) * 2.0 + GAP, ICON)


func _process(_dt: float) -> void:
	var now := Vector2i(player.hp, player.stamina)
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	_bar(Vector2.ZERO, "heart", player.hp, player.HP_MAX, Palette.RED, Palette.RED_D, Palette.PINK)
	_bar(Vector2(ICON + 6.0 + BAR.x + GAP, 0), "bolt", player.stamina, player.STAMINA_MAX, Palette.YELLOW, Palette.BROWN, Palette.CREAM)


func _bar(at: Vector2, icon: String, v: int, vmax: int, col: int, back: int, hi: int) -> void:
	var font := get_theme_default_font()
	var ink := Palette.c(Palette.INK)
	draw_texture_rect_region(Art.tex("ui16"), Rect2(at, Vector2(ICON, ICON)), Rect2(SpriteGen.UI16.find(icon) * 16, 0, 16, 16))
	var r := Rect2(at + Vector2(ICON + 6.0, (ICON - BAR.y) * 0.5), BAR)
	draw_rect(r.grow(2), ink)
	draw_rect(r, Palette.c(back))
	var k := clampf(float(v) / float(maxi(1, vmax)), 0.0, 1.0)
	draw_rect(Rect2(r.position, Vector2(BAR.x * k, BAR.y)), Palette.c(col))
	draw_rect(Rect2(r.position, Vector2(BAR.x * k, 4)), Palette.c(hi))
	var t := "%d/%d" % [v, vmax]
	var p := r.position + Vector2(8, BAR.y - 6)
	draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT, 5, ink)
	draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT, Palette.c(Palette.PAPER))
