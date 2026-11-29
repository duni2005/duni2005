extends Node2D
## 직원(아르바이트) 몸 묶음: 길 찾기 격자(nav), 출하대·고장 설비 찾기, 정비 맡기(같은 설비를 둘이 고치지 않게).
## 누가 언제 오고 가는지는 직원 명부(factory.staff, StaffRoster)가 정하고, 여기는 그 신호대로 몸을 움직여요:
##   arrived → 정문 안쪽에서 한 명씩 arrive_gap초 간격으로 들어와 일해요 · left_work(18:00)·fired → 정문으로 나가요
## 직원은 정문 안쪽(사물함은 아직 없어요)에서 생겨요. 배달 직원 수를 factory.courier_count에 알려
## 출하대 자동 배달을 꺼요. 설비가 설치·철거·이동되면(factory.cells_changed) 길 위가 바뀐 직원만 다시 길을 찾아요.

const Worker := preload("res://scripts/workers/worker.gd")
const NavGrid := preload("res://scripts/workers/nav_grid.gd")
const TILE := 32.0
const PICK_RADIUS := 18.0     # 직원 탭 판정 (px, 몸 중심 기준)

var factory: Factory = null
var nav = null                # nav_grid.gd
var workers: Array = []
var _claims := {}             # 고장 설비 -> 고치러 가는 직원
var roster = null             # factory.staff (StaffRoster)
var _arrivals: Array = []     # 정문에서 들어올 차례를 기다리는 명부 줄
var _arrive_t := 0.0


func _ready() -> void:
	nav = NavGrid.new()
	nav.setup(factory)
	factory.cells_changed.connect(_on_cells_changed)
	roster = factory.staff
	roster.arrived.connect(_on_arrived)
	roster.left_work.connect(_on_left_work)
	roster.fired.connect(_on_fired)
	roster.changed.connect(_sync)


func hire(def_name: String):
	## 디버그·테스트용: 돈 없이 시험용 직원을 명부에 넣고 바로 정문에 세워요 (밤이면 null)
	var e: Dictionary = roster.add_test(def_name)
	_arrivals.erase(e)
	if e["status"] != "work":
		return null
	return spawn(e)


func spawn(e: Dictionary):
	## 명부의 한 명을 정문 안쪽에 세워요
	var w = Worker.new()
	w.factory = factory
	w.manager = self
	w.setup(DB.workers[e["kind"]])
	w.staff_id = int(e["id"])
	w.title = str(e["name"])
	w.face = int(e["face"])
	w.position = (Vector2(spawn_cell()) + Vector2(0.5, 0.5)) * TILE
	workers.append(w)
	add_child(w)
	_count_couriers()
	return w


func worker_of(staff_id: int):
	for w in workers:
		if w.staff_id == staff_id:
			return w
	return null


func remove(w) -> void:
	## 정문 밖으로 나갔어요 (퇴근·해고)
	release(w)
	workers.erase(w)
	w.queue_free()
	_count_couriers()


func _physics_process(dt: float) -> void:
	if _arrivals.is_empty() or factory.paused or factory.is_night():
		return
	_arrive_t -= dt * maxf(1.0, factory.speed)
	if _arrive_t <= 0.0:
		_arrive_t = float(DB.staff.get("arrive_gap", 0.5))
		var e: Dictionary = _arrivals.pop_front()
		if worker_of(int(e["id"])) == null and roster.get_entry(int(e["id"])) != null:
			spawn(e)


func _on_arrived(e: Dictionary) -> void:
	if worker_of(int(e["id"])) == null and not _arrivals.has(e):
		if _arrivals.is_empty():
			_arrive_t = 0.0   # 첫 사람은 바로
		_arrivals.append(e)


func _on_left_work() -> void:
	_arrivals.clear()
	for w in workers.duplicate():
		if w.state != w.S.GO_HOME:
			w.go_home()


func _on_fired(e: Dictionary) -> void:
	_arrivals.erase(e)
	var w = worker_of(int(e["id"]))
	if w != null and w.state != w.S.GO_HOME:
		w.go_home()


func _sync() -> void:
	## 명부에서 사라진 직원(새 큰방·떠남)의 몸은 치워요 (해고·퇴근으로 걸어 나가는 중이면 그대로)
	for w in workers.duplicate():
		if roster.get_entry(w.staff_id) == null and w.state != w.S.GO_HOME:
			remove(w)
	_arrivals = _arrivals.filter(func(e) -> bool: return roster.get_entry(int(e["id"])) != null)


func to_save() -> Array:
	var out := []
	for w in workers:
		out.append(w.to_save())
	return out


func load_save(list) -> void:
	## 지금 직원을 모두 내보내고 저장된 직원으로 바꿔요
	## 명부(factory.staff)는 공장 저장에서 먼저 불러와 있어요. 예전 저장(명부 번호 없음)의 직원은 시험용으로 이어 받아요
	for w in workers:
		w.queue_free()
	workers.clear()
	_claims.clear()
	_arrivals.clear()
	if list is Array:
		for d in list:
			if not (d is Dictionary and DB.workers.has(str(d.get("def", "")))):
				continue
			var w = null
			var e = roster.get_entry(int(d.get("staff", -1)))
			if e != null:
				if e["status"] == "work" and worker_of(int(e["id"])) == null:
					w = spawn(e)
			else:
				w = hire(str(d["def"]))
			if w != null:
				w.load_save(d)
	# 출근했는데 아직 정문에 안 들어온 사람
	for e in roster.working():
		if worker_of(int(e["id"])) == null:
			_on_arrived(e)
	_count_couriers()


func _count_couriers() -> void:
	var n := 0
	for w in workers:
		if w.job == "delivery":
			n += 1
	factory.courier_count = n


func spawn_cell() -> Vector2i:
	## 정문 안쪽 가운데 (통로 칸)
	var d: Rect2i = factory.room.door_rect()
	return Vector2i(d.position.x - 1, d.position.y + int(d.size.y / 2.0))


func exit_cell(from: Vector2i) -> Vector2i:
	## 정문으로 나가는 칸: 정문 바로 안쪽, 지금 줄과 가장 가까운 칸
	var d: Rect2i = factory.room.door_rect()
	return Vector2i(d.position.x - 1, clampi(from.y, d.position.y, d.end.y - 1))


func find_shelf(w, with_parcels: bool):
	## 가장 가까운 출하대(·출하 도크). with_parcels면 택배가 있는 것만
	var best = null
	var bd := INF
	var me: Vector2 = w.position / TILE
	for b in factory.buildings:
		if not (b is Shelf) or (with_parcels and b.stack.is_empty()):
			continue
		var d := me.distance_to(Vector2(b.pos) + Vector2(b.size) * 0.5)
		if d < bd:
			bd = d
			best = b
	return best


func claim_broken(w):
	## 담당 구역 안 가장 가까운 고장 설비 (다른 정비 직원이 맡지 않은 것)를 맡아요
	var best = null
	var bd := INF
	var me: Vector2 = w.position / TILE
	for b in factory.buildings:
		if not b.broken or (_claims.has(b) and _claims[b] != w):
			continue
		if not w.zone.intersects(Rect2i(b.pos, b.size)):
			continue
		var d := me.distance_to(Vector2(b.pos) + Vector2(b.size) * 0.5)
		if d < bd:
			bd = d
			best = b
	if best != null:
		_claims[best] = w
	return best


func release(w) -> void:
	for b in _claims.keys():
		if _claims[b] == w:
			_claims.erase(b)


func worker_at(world_pos: Vector2):
	for w in workers:
		if w.visible and Rect2(w.position + Vector2(-PICK_RADIUS, -44), Vector2(PICK_RADIUS * 2.0, 50)).has_point(world_pos):
			return w
	return null


func _on_cells_changed(cells: Array) -> void:
	for w in workers:
		if cells.is_empty() or w.path_has(cells):
			w.repath()
