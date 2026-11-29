extends RefCounted
## '진짜 공장' 예시: 무한 공급기·소각기 없이 엄청난 쓰레기 더미에서 시작해요.
## 지급 설비(작업 컴퓨터 · 출하대)를 그대로 써서, 컴퓨터에서 출력한 1등급 요청서가 택배가 되어 출하대까지 가요.
##
## 출구는 (4,5) 한 곳, 쓰레기 더미는 처음 그대로 Lv1(30개/분)이에요.
## (출구 두 곳이 같은 속도로 번갈아 꺼내면, 더미의 10개 순서 때문에 출구마다 늘 같은 절반의 품목만 받아요)
##
##  위쪽 (출구 → 맨 윗줄 y=0을 따라 동쪽으로)
##   ① 전력소: 먹다 남은 음식 → 분해기(유기물) → 분배기 2개 → 바이오 발전기 4대
##   ② 종이 라인: 나뭇가지 → 분배기 → (나뭇가지 감지기 줄 / 분해기 → 종이)
##                종이 → 분배기 → 가공기(작은 택배 박스) · 제작기(박스 테이프) · 종이 감지기 줄
##   ③ 접착제 라인: 쓰레기 → 분해기(고무) → 가공기(접착제) → 제작기
##  가운데 (맨 윗줄의 나머지 → x=30에서 레일 교차로 4개로 위쪽 줄과 엇갈려 아래로)
##   ④ 원재료 분류: 장난감 · 바위 · 헌옷을 한 줄씩 감지기로, 나머지는 맨 아래 큰 창고로
##  오른쪽
##   ⑤ 요청 포장 루프: 작업 컴퓨터 → (교차로) → 요청 결합기 → 병합기 → 감지기 5개 → 완료 판정기
##      → 덜 찬 박스는 루프로 다시, 다 찬 박스는 포장기 → 출하대
## 분기마다 '넘침' 분류기가 있어서, 갈래가 꽉 차면 그 물건은 병합기로 큰 줄에 돌아가 맨 아래 창고에 쌓여요.
## 그래서 한 갈래가 막혀도 전력소·종이 라인이 멈추지 않아요 (맨 아래 창고가 꽉 차면 비워 주세요).

const R := 0   # →
const D := 1   # ↓
const L := 2   # ←
const U := 3   # ↑
const STARTER_FUEL := 10   # 발전기에 손으로 넣어 둔 시동 연료 (분해기가 돌 때까지)


static func _put(f, n: String, p: Vector2i, r: int):
	var b = f.place(n, p, r)
	if b == null and n != "전선":
		push_warning("예시 공장: %s을(를) %s에 놓지 못했어요" % [n, str(p)])
	return b


static func _run(f, a: Vector2i, b: Vector2i, r: int, n := "레일 Mk1") -> void:
	## a에서 b까지 (가로나 세로 한 줄) 같은 방향 레일
	## 이미 설비(분류기 등)가 있는 칸은 건너뛰어요
	var d := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
	var c := a
	while true:
		if f.get_at(c) == null:
			_put(f, n, c, r)
		if c == b:
			break
		c += d


static func _wire(f, a: Vector2i, b: Vector2i) -> void:
	var d := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
	var c := a
	_put(f, "전선", c, 0)
	while c != b:
		c += d
		_put(f, "전선", c, 0)


static func _sorter(f, p: Vector2i, r: int, item: String, side_right: bool, mode := "filter"):
	var s = _put(f, "분류기", p, r)
	s.filter_item = item
	s.side_right = side_right
	s.mode = mode
	return s


static func _store(f, a: Vector2i, b: Vector2i) -> void:
	for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
		for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
			_put(f, "창고 블록", Vector2i(x, y), 0)


static func _machine(f, n: String, p: Vector2i, out_name: String, in_name := ""):
	var m = _put(f, n, p, 0)
	for r in m.available_recipes():
		if r["out"].has(out_name) and (in_name == "" or r["in"].has(in_name)):
			m.set_recipe(r)
			break
	return m


static func build(f) -> void:
	# 레일 교차로: 가로 줄과 세로 줄이 한 칸에서 엇갈리는 곳 (줄을 깔기 전에 먼저 놓아요)
	for c in [Vector2i(30, 7), Vector2i(30, 8), Vector2i(30, 9), Vector2i(30, 10), Vector2i(43, 9)]:
		_put(f, "레일 교차로", c, 0)
	_top_line(f)
	_raw_rows(f)
	_request_loop(f)
	_wires(f)


static func _top_line(f) -> void:
	# 출구 (4,5) → 위로 → 맨 윗줄 y=0을 따라 동쪽으로
	_put(f, "출구", Vector2i(4, 5), R)
	_run(f, Vector2i(5, 5), Vector2i(5, 1), U)

	# ① 전력소
	_sorter(f, Vector2i(6, 0), R, "먹다 남은 음식", true)
	_sorter(f, Vector2i(6, 1), D, "", false, "overflow")   # 넘치면 옆(동쪽) → 큰 줄로 돌아가요
	_put(f, "레일 Mk1", Vector2i(7, 1), U)
	_put(f, "병합기", Vector2i(7, 0), R)                       # 이어진 레일엔 옆으로 못 넣어요 → 병합기
	_run(f, Vector2i(6, 2), Vector2i(6, 3), D)
	_machine(f, "분해기", Vector2i(6, 4), "유기물")
	_put(f, "레일 Mk1", Vector2i(8, 5), R)
	_put(f, "분배기", Vector2i(9, 5), R)
	_put(f, "레일 Mk1", Vector2i(10, 5), R)
	_put(f, "분배기", Vector2i(11, 5), R)
	for p in [Vector2i(9, 3), Vector2i(9, 6), Vector2i(11, 3), Vector2i(11, 6)]:
		var g = _put(f, "바이오 발전기", p, 0)
		if g != null:
			g.fuel = STARTER_FUEL

	# ② 나뭇가지 → 감지기 줄 / 종이
	_sorter(f, Vector2i(14, 0), R, "나뭇가지", true)
	_sorter(f, Vector2i(14, 1), D, "", false, "overflow")
	_put(f, "레일 Mk1", Vector2i(15, 1), U)
	_put(f, "병합기", Vector2i(15, 0), R)
	_put(f, "분배기", Vector2i(14, 2), D)
	_run(f, Vector2i(13, 2), Vector2i(13, 9), D)          # 나뭇가지 줄: 아래로
	_run(f, Vector2i(13, 10), Vector2i(34, 10), R)
	_run(f, Vector2i(35, 10), Vector2i(35, 13), D)
	_run(f, Vector2i(35, 14), Vector2i(40, 14), R)
	_machine(f, "분해기", Vector2i(14, 3), "종이", "나뭇가지")
	_put(f, "레일 Mk1", Vector2i(16, 4), R)
	_put(f, "분배기", Vector2i(17, 4), R)
	# 종이 → 감지기 줄
	_run(f, Vector2i(17, 5), Vector2i(17, 8), D)
	_run(f, Vector2i(17, 9), Vector2i(36, 9), R)
	_run(f, Vector2i(37, 9), Vector2i(37, 11), D)
	_run(f, Vector2i(37, 12), Vector2i(40, 12), R)
	# 종이 → 가공기(박스) → 요청 결합기
	_machine(f, "가공기", Vector2i(18, 4), "작은 택배 박스")
	_run(f, Vector2i(18, 6), Vector2i(18, 7), D)
	_run(f, Vector2i(18, 8), Vector2i(39, 8), R)
	_put(f, "레일 Mk1", Vector2i(40, 8), D)
	_put(f, "레일 Mk1", Vector2i(40, 9), R)
	# 종이 → 제작기(테이프) → 포장기
	_put(f, "레일 Mk1", Vector2i(17, 3), U)
	_put(f, "레일 Mk1", Vector2i(17, 2), R)
	_machine(f, "제작기", Vector2i(18, 1), "박스 테이프", "종이")
	_put(f, "레일 Mk1", Vector2i(20, 2), R)
	_run(f, Vector2i(21, 2), Vector2i(21, 6), D)
	_run(f, Vector2i(21, 7), Vector2i(42, 7), R)
	_run(f, Vector2i(43, 7), Vector2i(43, 23), D)
	_run(f, Vector2i(43, 24), Vector2i(42, 24), L)

	# ③ 쓰레기 → 고무 → 접착제 → 제작기
	_sorter(f, Vector2i(24, 0), R, "쓰레기", true)
	_sorter(f, Vector2i(24, 1), D, "", false, "overflow")
	_put(f, "레일 Mk1", Vector2i(25, 1), U)
	_put(f, "병합기", Vector2i(25, 0), R)
	_run(f, Vector2i(24, 2), Vector2i(24, 3), D)
	_put(f, "레일 Mk1", Vector2i(24, 4), L)
	_machine(f, "분해기", Vector2i(22, 4), "고무", "쓰레기")
	_put(f, "레일 Mk1", Vector2i(22, 3), U)
	_machine(f, "가공기", Vector2i(22, 1), "접착제")
	_run(f, Vector2i(21, 1), Vector2i(20, 1), L)

	# 맨 윗줄 (분류기 3개 사이를 이어요) → x=30에서 아래로
	_run(f, Vector2i(5, 0), Vector2i(29, 0), R)


static func _raw_rows(f) -> void:
	# ④ 맨 윗줄 나머지 → x=30을 따라 아래로. 테이프·박스·종이·나뭇가지 줄(y=7~10)과는 레일 교차로로 엇갈려요
	#   (교차로는 build()가 위쪽 줄보다 먼저 놓아요)
	for row in [[16, "장난감"], [18, "바위"], [20, "헌옷"]]:
		var y: int = row[0]
		_sorter(f, Vector2i(30, y), D, row[1], false)              # 고른 품목 → 동쪽 줄
		_sorter(f, Vector2i(31, y), R, "", true, "overflow")       # 줄이 꽉 차면 아래로 → 다시 x=30 줄
		_put(f, "레일 Mk1", Vector2i(31, y + 1), L)
		_put(f, "병합기", Vector2i(30, y + 1), D)                 # 넘친 물건이 x=30 줄로 돌아오는 곳
		_run(f, Vector2i(32, y), Vector2i(40, y), R)
	_run(f, Vector2i(30, 0), Vector2i(30, 33), D)
	# 나머지 → 맨 아래 큰 창고 (126칸 · 2520개)
	_put(f, "레일 Mk1", Vector2i(30, 34), L)
	_store(f, Vector2i(9, 34), Vector2i(29, 39))


static func _request_loop(f) -> void:
	# ⑤ 작업 컴퓨터(44,11) 위쪽 출력 → 교차로(43,9)에서 테이프 줄과 엇갈려 결합기로
	_put(f, "레일 Mk1", Vector2i(45, 10), U)
	_run(f, Vector2i(45, 9), Vector2i(44, 9), L)
	_put(f, "레일 Mk1", Vector2i(42, 9), L)
	_put(f, "요청 결합기", Vector2i(41, 9), D)
	_put(f, "병합기", Vector2i(41, 10), D)
	_put(f, "레일 Mk1", Vector2i(41, 11), D)
	var picks := ["종이", "나뭇가지", "장난감", "바위", "헌옷"]
	for i in picks.size():
		var y := 12 + i * 2
		var d = _put(f, "요청 감지기", Vector2i(41, y), D)
		d.selected = picks[i]
		_put(f, "레일 Mk1", Vector2i(41, y + 1), D)
	_put(f, "완료 판정기", Vector2i(41, 22), D)
	# 덜 찬 박스: 다시 병합기로
	_put(f, "레일 Mk1", Vector2i(41, 23), R)
	_run(f, Vector2i(42, 23), Vector2i(42, 11), U)
	_put(f, "레일 Mk1", Vector2i(42, 10), L)
	# 다 찬 박스 → 포장기 → 출하대
	_run(f, Vector2i(40, 22), Vector2i(40, 23), D)
	_put(f, "포장기", Vector2i(40, 24), 0)
	_put(f, "레일 Mk1", Vector2i(41, 26), D)
	_run(f, Vector2i(41, 27), Vector2i(46, 27), R)
	_run(f, Vector2i(47, 27), Vector2i(47, 20), U)
	_put(f, "레일 Mk1", Vector2i(47, 19), L)


static func _wires(f) -> void:
	_wire(f, Vector2i(6, 4), Vector2i(41, 4))
	_wire(f, Vector2i(9, 4), Vector2i(9, 6))
	_wire(f, Vector2i(11, 4), Vector2i(11, 6))
	_wire(f, Vector2i(19, 4), Vector2i(19, 2))
	_wire(f, Vector2i(22, 4), Vector2i(22, 2))
	_wire(f, Vector2i(41, 4), Vector2i(41, 25))
