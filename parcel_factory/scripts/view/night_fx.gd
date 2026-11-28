extends Node2D
## 밤 화면: 큰방 전체를 어둡게(CanvasModulate 색조), 천장 형광등 끄기, 작업 컴퓨터 화면만 은은하게 빛나게(PointLight2D).
## 낮/밤이 바뀌면 FADE_SEC 동안 천천히. 시뮬레이션 상태는 읽기만 해요 (factory.is_night()).

const DAY_COLOR := Color(1, 1, 1)
const NIGHT_COLOR := Color(0.32, 0.36, 0.55)   # 어두운 푸른 밤
const FADE_SEC := 1.2
const GLOW_ON := "작업 컴퓨터"
const GLOW_SIZE := 5.0                          # 빛 웅덩이 지름 (칸)
const GLOW_COLOR := Color(0.55, 0.9, 1.0)
const GLOW_ENERGY := 1.1
const TILE := 32.0

var world = null
var _mod: CanvasModulate
var _k := 0.0                                   # 0 = 낮, 1 = 밤
var _glows: Array = []
var _rev := -1
var _tex: GradientTexture2D


func _ready() -> void:
	_mod = CanvasModulate.new()
	_mod.color = DAY_COLOR
	add_child(_mod)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	_tex = GradientTexture2D.new()
	_tex.gradient = g
	_tex.fill = GradientTexture2D.FILL_RADIAL
	_tex.fill_from = Vector2(0.5, 0.5)
	_tex.fill_to = Vector2(1.0, 0.5)
	_tex.width = 64
	_tex.height = 64


func _process(dt: float) -> void:
	var f: Factory = world.factory
	var want := 1.0 if f.is_night() else 0.0
	if f.revision != _rev:
		_rev = f.revision
		_sync_glows(f)
	if is_equal_approx(_k, want):
		return
	_k = move_toward(_k, want, dt / FADE_SEC)
	_mod.color = DAY_COLOR.lerp(NIGHT_COLOR, _k)
	world.lights.modulate.a = 1.0 - _k   # 천장 형광등
	for l in _glows:
		l.energy = GLOW_ENERGY * _k
		l.visible = _k > 0.0


func _sync_glows(f: Factory) -> void:
	## 작업 컴퓨터마다 빛 하나 (설치·철거·이동 때만 다시)
	for l in _glows:
		l.queue_free()
	_glows.clear()
	for b in f.buildings:
		if b.name != GLOW_ON:
			continue
		var l := PointLight2D.new()
		l.texture = _tex
		l.texture_scale = GLOW_SIZE * TILE / 64.0
		l.color = GLOW_COLOR
		l.energy = GLOW_ENERGY * _k
		l.visible = _k > 0.0
		l.position = (Vector2(b.pos) + Vector2(b.size) * 0.5) * TILE
		add_child(l)
		_glows.append(l)
