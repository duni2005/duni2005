class_name Conveyor
extends Building
## 레일 계열(1칸, 방향 있음)의 바탕.
## 한 칸에 물건 1개. progress가 0→1로 차면 앞 칸에 넘기려고 시도해요.
## 앞이 막히면 그 자리에서 기다려요 (역압).
## 들어오는 쪽은 한 곳뿐이에요 (사티스팩토리·엔드필드처럼 옆에서 끼워 넣기 없음):
##   뒤 칸에서 들어오는 게 있으면 뒤, 없고 옆 한쪽에서만 레일이 들어오면 그 옆(꺾인 레일), 그 밖엔 뒤.
##   이미 이어진 레일에 다른 줄을 합치려면 병합기를 써요.

var item: Item = null
var progress := 0.0
var speed := 1.0     # 칸/초
var in_cell := Vector2i.ZERO   # 물건을 받는 단 한 칸 (refresh_links가 정해요)
var _in_known := false


func _init_state() -> void:
	speed = float(def.get("speed", 1.0))


func is_conveyor() -> bool:
	return true


func accepts_auto_output() -> bool:
	return true


func accepts_from(from_cell: Vector2i) -> bool:
	## 기본: 들어오는 쪽(in_cell) 한 곳에서만 받아요
	if not _in_known:
		in_cell = find_in_cell()
		_in_known = true
	return from_cell == in_cell


func out_cells() -> Array:
	## 이 장치가 물건을 내보내는 칸들 (레일은 앞 한 칸, 분배기·분류기·판정기는 옆도)
	return [front_cell()]


func refresh_links() -> void:
	super.refresh_links()
	in_cell = find_in_cell()
	_in_known = true


func find_in_cell() -> Vector2i:
	## 뒤 칸이 이 칸으로 내보내면 뒤. 아니면 옆 한쪽 레일만 이 칸을 가리킬 때 그 옆(꺾임). 그 밖엔 뒤
	## (그리기의 꺾인 레일 판정 building_layer._curve_side와 같은 규칙이에요)
	var back := back_cell()
	if _feeds_me(back, true):
		return back
	var lf := _feeds_me(left_cell(), false)
	var rf := _feeds_me(right_cell(), false)
	if lf != rf:
		return left_cell() if lf else right_cell()
	return back


func _feeds_me(c: Vector2i, allow_building: bool) -> bool:
	var n = factory.get_at(c) if factory != null else null
	if n == null or n == self:
		return false
	if n.is_conveyor():
		return n.size == Vector2i.ONE and n.out_cells().has(pos)
	return allow_building and n.pushes_items()   # 뒤에 붙은 설비·더미·교차로처럼 내보내는 것만 (창고·작업대는 아니에요)


func try_insert(it: Item, from_cell: Vector2i) -> bool:
	if item != null or not accepts_from(from_cell):
		return false
	item = it
	progress = 0.0
	return true


func move_speed() -> float:
	return speed


func tick(dt: float) -> void:
	if item == null:
		return
	if progress < 1.0:
		progress = minf(1.0, progress + move_speed() * dt)
	if progress >= 1.0:
		if deliver():
			item = null
			progress = 0.0


func deliver() -> bool:
	## 앞 칸으로 넘기기. 다른 출력 규칙이 있으면 덮어써요
	return push_to(front_cell(), item)


func info() -> String:
	var s := super.info()
	s += "\n물건: " + (item.describe() if item != null else "없음")
	return s


func is_blocked() -> bool:
	## 물건이 끝까지 왔는데 앞이 막혀 기다리는 중
	return item != null and progress >= 1.0


func is_active() -> bool:
	return item != null and not is_blocked()


func contents() -> Array:
	var out := []
	if item != null:
		out.append(item)
	return out
