extends Node
## 목록 끌어서 넘기기: ScrollContainer 밑에 붙이면, 목록 안의 버튼·칸 위를 누르고 끌어도 목록이 넘어가요 (손을 떼면 관성).
## Godot 기본 ScrollContainer는 버튼이 입력을 먹어서 버튼 위에서 시작한 끌기로는 안 넘어가요 → 여기서 _input으로 직접 받아요.
## 끌기가 시작되면 누르고 있던 버튼은 잠깐 막아서(disabled) 손을 뗄 때 눌리지 않게 해요.
## 진짜 터치와 PC 마우스만 받고, 흉내 낸 입력(DEVICE_ID_EMULATION)은 버려요 (두 번 움직이지 않게).
##   DragScroll.attach(scroll_container)

const START_PX := 14.0        # 이만큼 움직이면 '탭'이 아니라 '끌기'
const FRICTION := 6.0         # 관성 줄어드는 빠르기 (1/초)
const MIN_FLING := 60.0       # 이보다 느리면 관성 없이 멈춰요 (px/초)
const UNBLOCK_SEC := 0.1      # 손을 뗀 뒤 막아 둔 버튼을 풀기까지

var sc: ScrollContainer
var _ptr := -3                # 잡은 포인터 (-3 = 없음, -1 = 마우스, 0~ = 손가락)
var _start := Vector2.ZERO
var _last := Vector2.ZERO
var _scroll0 := Vector2.ZERO
var _dragging := false
var _vel := Vector2.ZERO      # 관성 속도 (스크롤 px/초)
var _last_t := 0
var _blocked: Array = []      # 끌기 동안 막아 둔 버튼


static func attach(s: ScrollContainer) -> void:
	s.scroll_deadzone = 100000   # 기본 터치 끌기는 끄고 이쪽만 써요 (둘이 같이 움직이지 않게)
	var d := new()
	d.sc = s
	s.add_child(d, false, Node.INTERNAL_MODE_BACK)


func _input(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		_press(t.index, t.position, t.pressed)
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := e as InputEventMouseButton
		_press(-1, mb.position, mb.pressed)
	elif e is InputEventScreenDrag and (e as InputEventScreenDrag).index == _ptr:
		_move((e as InputEventScreenDrag).position)
	elif e is InputEventMouseMotion and _ptr == -1:
		_move((e as InputEventMouseMotion).position)


func _press(idx: int, p: Vector2, down: bool) -> void:
	if down:
		if _ptr == -3 and sc.is_visible_in_tree() and sc.get_global_rect().has_point(p) and _can_scroll():
			_ptr = idx
			_start = p
			_last = p
			_last_t = Time.get_ticks_msec()
			_scroll0 = Vector2(sc.scroll_horizontal, sc.scroll_vertical)
			_dragging = false
			_vel = Vector2.ZERO
	elif idx == _ptr:
		_ptr = -3
		if _dragging:
			_dragging = false
			# 이번 '떼기'(진짜 터치 → 흉내 낸 마우스 순서)가 버튼에 다 닿은 다음에 풀어요
			get_tree().create_timer(UNBLOCK_SEC).timeout.connect(_unblock)
			if _vel.length() < MIN_FLING:
				_vel = Vector2.ZERO


func _move(p: Vector2) -> void:
	var k := sc.get_global_transform().get_scale()
	var d := (p - _start) / k
	if not _dragging:
		if d.length() < START_PX:
			return
		_dragging = true
		_block_under(_start)
		_start = p   # 끌기가 시작된 자리부터 움직여요 (갑자기 튀지 않게)
		_scroll0 = Vector2(sc.scroll_horizontal, sc.scroll_vertical)
		d = Vector2.ZERO
	var now := Time.get_ticks_msec()
	var dt := maxf(0.001, (now - _last_t) / 1000.0)
	var step := -(p - _last) / k / dt
	_vel = _vel.lerp(step, 0.5)
	_last = p
	_last_t = now
	_set_scroll(_scroll0 - d)


func _process(dt: float) -> void:
	if _ptr != -3 or _vel == Vector2.ZERO:
		return
	_set_scroll(Vector2(sc.scroll_horizontal, sc.scroll_vertical) + _vel * dt)
	_vel *= maxf(0.0, 1.0 - FRICTION * dt)
	if _vel.length() < MIN_FLING:
		_vel = Vector2.ZERO


func _set_scroll(v: Vector2) -> void:
	if sc.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		sc.scroll_horizontal = int(round(v.x))
	if sc.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		sc.scroll_vertical = int(round(v.y))


func _can_scroll() -> bool:
	## 내용이 칸보다 커서 실제로 넘길 게 있을 때만
	var vb := sc.get_v_scroll_bar()
	var hb := sc.get_h_scroll_bar()
	return (vb != null and vb.max_value > vb.page + 0.5) or (hb != null and hb.max_value > hb.page + 0.5)


func _block_under(p: Vector2) -> void:
	## 끌기를 시작한 자리의 버튼·칸이 손을 뗄 때 눌리지 않게
	for c in _controls_at(sc, p):
		if c is BaseButton and not c.disabled:
			c.disabled = true
			_blocked.append(c)
		elif c.has_method("cancel_press"):
			c.cancel_press()


func _unblock() -> void:
	for c in _blocked:
		if is_instance_valid(c):
			c.disabled = false
	_blocked.clear()


static func _controls_at(n: Node, p: Vector2) -> Array:
	var out := []
	for ch in n.get_children():
		if ch is Control and (ch as Control).is_visible_in_tree():
			if (ch as Control).get_global_rect().has_point(p):
				out.append(ch)
			out.append_array(_controls_at(ch, p))
	return out
