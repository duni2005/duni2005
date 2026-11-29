class_name WorkComputer
extends Building
## 작업 컴퓨터: 배달 요청 앱에서 '컴퓨터 출력구'로 출력한 요청서가 buffer에 쌓였다가 나가요 (RequestBoard).
## 출구를 붙이거나, 둘레에 바깥쪽으로 향한 레일을 두면 나가요.
## 시험 요청서(디버그 '주문 설정'): printing을 켜면 주문 품목 목록에서 무작위 요청서를 1초에 1장 (request.test = 출하대가 받아요).

var order_items: Array = ["장난감", "나뭇가지", "바위"]
var max_kinds := 2
var max_total := 3
var gift := false
var printing := false          # 시험 요청서 자동 출력 (디버그 메뉴 → 작업 컴퓨터 주문 설정)
const BUFFER_MAX := 10
var buffer: Array = []
var _t := 0.0
var printed := 0
var _rng := RandomNumberGenerator.new()


func pushes_items() -> bool:
	return true


func _init_state() -> void:
	_rng.seed = 12345


func save_state() -> Dictionary:
	return {"orders": order_items.duplicate(), "max_kinds": max_kinds, "max_total": max_total, "gift": gift, "printing": printing}


func load_state(d: Dictionary) -> void:
	order_items.clear()
	for n in d.get("orders", []):
		order_items.append(str(n))
	max_kinds = int(d.get("max_kinds", max_kinds))
	max_total = int(d.get("max_total", max_total))
	gift = bool(d.get("gift", false))
	printing = bool(d.get("printing", false))


func make_request() -> Item:
	var p := Item.new("요청서")
	var items := {}
	if order_items.is_empty():
		return null
	var kinds := _rng.randi_range(1, mini(max_kinds, order_items.size()))
	var pool := order_items.duplicate()
	var total_left := max_total
	for i in kinds:
		if pool.is_empty() or total_left <= 0:
			break
		var idx := _rng.randi_range(0, pool.size() - 1)
		var n: String = pool[idx]
		pool.remove_at(idx)
		var c := _rng.randi_range(1, maxi(1, total_left - (kinds - i - 1)))
		items[n] = c
		total_left -= c
	var fr := false
	for n in items:
		if DB.is_fragile(n):
			fr = true
	p.request = {"items": items, "fragile": fr, "gift": gift, "test": true}
	return p


func tick(dt: float) -> void:
	if printing and buffer.size() < BUFFER_MAX:
		_t += dt
		if _t >= 1.0:
			_t = 0.0
			var p := make_request()
			if p != null:
				buffer.append(p)
				printed += 1
	pump_outputs(dt)
	status = ("시험 요청서 출력 중" if printing else "대기 %d장" % buffer.size())


func try_extract() -> Item:
	return null if buffer.is_empty() else buffer.pop_front()


func peek_output() -> Item:
	return null if buffer.is_empty() else buffer[0]


func pop_output() -> void:
	buffer.pop_front()


func info() -> String:
	return super.info() + "\n주문 품목: %s\n한 요청 최대 %d종 · %d개 · 선물용 %s\n대기 %d · 출력 %d" % [", ".join(order_items), max_kinds, max_total, "예" if gift else "아니오", buffer.size(), printed]


func is_active() -> bool:
	return printing


func has_output() -> bool:
	return not buffer.is_empty()


func contents() -> Array:
	var out := buffer.duplicate()
	return out


func get_slots() -> Array:
	return [Building.list_slot("out", buffer, 10, "요청서")]


func extract_slot(_index: int, n: int) -> Array:
	return Building.take_front(buffer, n)
