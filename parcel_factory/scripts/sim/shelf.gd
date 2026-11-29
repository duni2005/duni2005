class_name Shelf
extends Building
## 출하대·출하 도크: 택배를 받아 쌓아 두고, 테스트용으로 일정 속도로 자동 배달해요.
## 배달 아르바이트가 1명이라도 있으면(factory.courier_count) 자동 배달은 꺼지고 직원이 집어 가요(factory.take_parcels).
## 배달할 때 요청이 맞는지 확인해 성공/오배송을 세요 (parcel_ok).

var stack: Array = []
var auto_deliver := true
var _t := 0.0
var shipped := 0
var shipped_ok := 0
var last_reject := ""            # 마지막으로 못 받은 이유 (정보창에 보여줘요)


func save_state() -> Dictionary:
	return {"auto_deliver": auto_deliver}


func load_state(d: Dictionary) -> void:
	auto_deliver = bool(d.get("auto_deliver", true))


func try_insert(it: Item, _from_cell: Vector2i) -> bool:
	## 유효한 요청의 택배만 (무효 요청서·이미 완료·소멸된 요청의 택배는 안 올라가요)
	if it.id != "택배" and it.id != "선물용 택배":
		return false
	var why: String = factory.requests.check_parcel(it)
	if why != "":
		last_reject = why
		return false
	if stack.size() >= int(def.get("cap", 10.0)):
		return false
	last_reject = ""
	stack.append(it)
	return true


static func parcel_ok(p: Item) -> bool:
	## 요청이 맞는 정상 배달인지 (선물 요청인데 선물 포장이 아니면 오배송)
	var ok := p.request_done()
	if p.has_request() and p.request.get("gift", false) and p.id != "선물용 택배":
		ok = false
	return ok


func tick(dt: float) -> void:
	if not auto_deliver or stack.is_empty() or factory.courier_count > 0:
		_t = 0.0
		return
	_t += dt
	var every := 1.0 / maxf(0.01, float(def.get("rate", 1.0)))
	if _t >= every:
		_t = 0.0
		var p: Item = stack.pop_front()
		shipped += 1
		shipped_ok += 1
		factory.deliver([p])   # 직원 없이 자동 배달 (테스트용): 바로 완료


func info() -> String:
	var s: String = super.info() + "\n쌓인 택배 %d/%d · 자동 배달 %s\n배달 %d" % [stack.size(), int(def.get("cap", 10.0)), "켬" if auto_deliver else "끔", shipped]
	if last_reject != "":
		s += "\n못 받음: " + last_reject
	return s


func contents() -> Array:
	var out := stack.duplicate()
	return out


func accepts(id: String) -> bool:
	return id == "택배" or id == "선물용 택배"


func get_slots() -> Array:
	return [Building.list_slot("store", stack, int(def.get("cap", 10.0)), "택배")]


func extract_slot(_index: int, n: int) -> Array:
	return Building.take_front(stack, n)
