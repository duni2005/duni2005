extends Control
## 돈 연출 (화면 전체, 입력은 받지 않아요).
##   들어올 때 gain(): 출처에서 동전 도트 5~12개가 날아와 돈 칸에 빨려 들어가고(첫 동전이 닿으면 arrived),
##                     초록 '+₩20,000'이 돈 칸 옆에서 떠올라요.
##   나갈 때 lose(): 돈 칸에서 동전이 튀어나가 떨어지며 사라지고 빨간 '−₩8,000'.
##   금액이 크면 동전이 많아지되 최대 MAX_COINS개. 좌표는 모두 이 Control 안 좌표.

signal arrived

const MIN_COINS := 5
const MAX_COINS := 12
const FLY_SEC := 0.55
const STAGGER := 0.05
const OUT_SEC := 0.6
const TEXT_SEC := 1.1
const COIN := 32.0               # 16×16 동전 2배
const GRAVITY := 900.0

var _coins: Array = []           # {mode, from, ctrl, to, t, delay, vel, p}
var _texts: Array = []           # {p, text, col, t}
var _tex: AtlasTexture


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_tex = preload("res://scripts/view/money_panel.gd").icon16("coin")


static func coin_count(amount: int) -> int:
	## 1,000원 이하 5개, 두 배마다 1개씩 더, 최대 12개
	var a := maxf(1.0, absf(amount) / 1000.0)
	return clampi(MIN_COINS + int(log(a) / log(2.0)), MIN_COINS, MAX_COINS)


func gain(from: Vector2, to: Vector2, amount: int, label_at: Vector2) -> void:
	var n := coin_count(amount)
	for i in n:
		var jitter := Vector2(randf_range(-40, 40), randf_range(-30, 30))
		var a := from + jitter
		var ctrl := a.lerp(to, 0.5) + Vector2(randf_range(-80, 80), -randf_range(80, 180))
		_coins.append({"mode": "in", "from": a, "ctrl": ctrl, "to": to, "t": 0.0, "delay": i * STAGGER, "p": a, "first": i == 0})
	_texts.append({"p": label_at, "text": "+" + _won(amount), "col": Palette.c(Palette.LIME), "t": -FLY_SEC})


func lose(from: Vector2, amount: int, label_at: Vector2) -> void:
	var n := coin_count(amount)
	for i in n:
		var v := Vector2(randf_range(-160, 220), -randf_range(220, 420))
		_coins.append({"mode": "out", "p": from, "vel": v, "t": 0.0, "delay": i * STAGGER * 0.5})
	_texts.append({"p": label_at, "text": "−" + _won(amount), "col": Palette.c(Palette.RED), "t": 0.0})


func busy() -> bool:
	return not _coins.is_empty() or not _texts.is_empty()


func _won(amount: int) -> String:
	return preload("res://scripts/view/money_panel.gd").text_of(absi(amount)).replace(" ", "")


func _process(dt: float) -> void:
	if _coins.is_empty() and _texts.is_empty():
		return
	for c in _coins:
		c["t"] += dt
		var t: float = c["t"] - c["delay"]
		if t < 0.0:
			continue
		if c["mode"] == "in":
			var k := clampf(t / FLY_SEC, 0.0, 1.0)
			k = k * k   # 빨려 들어가듯 점점 빨리
			var a: Vector2 = c["from"]
			var b: Vector2 = c["ctrl"]
			var e: Vector2 = c["to"]
			c["p"] = a.lerp(b, k).lerp(b.lerp(e, k), k)
			if t >= FLY_SEC and c.get("first", false):
				c["first"] = false
				arrived.emit()
		else:
			var v: Vector2 = c["vel"]
			v.y += GRAVITY * dt
			c["vel"] = v
			c["p"] += v * dt
	_coins = _coins.filter(func(c) -> bool: return c["t"] - c["delay"] < (FLY_SEC if c["mode"] == "in" else OUT_SEC))
	for tx in _texts:
		tx["t"] += dt
	_texts = _texts.filter(func(tx) -> bool: return tx["t"] < TEXT_SEC)
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	for c in _coins:
		var t: float = c["t"] - c["delay"]
		if t < 0.0:
			continue
		var a := 1.0
		if c["mode"] == "out":
			a = 1.0 - clampf(t / OUT_SEC, 0.0, 1.0)
		var p: Vector2 = c["p"]
		draw_texture_rect(_tex, Rect2(p - Vector2(COIN, COIN) * 0.5, Vector2(COIN, COIN)), false, Color(1, 1, 1, a))
	for tx in _texts:
		var t: float = tx["t"]
		if t < 0.0:
			continue
		var k := clampf(t / TEXT_SEC, 0.0, 1.0)
		var p: Vector2 = tx["p"] - Vector2(0, 50.0 * k)
		var col: Color = tx["col"]
		col.a = 1.0 - clampf((k - 0.6) / 0.4, 0.0, 1.0)
		draw_string_outline(font, p, tx["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 6, Color(Palette.c(Palette.INK), col.a))
		draw_string(font, p, tx["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, col)
