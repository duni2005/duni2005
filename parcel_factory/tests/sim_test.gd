extends Node
## 시뮬레이션 단위 테스트. 화면 없이 Factory.step()만 돌려서 분당 수치를 재요.
## 실행: godot --headless --path . res://tests/sim_test.tscn
## 끝나면 결과를 출력하고, 하나라도 실패하면 종료 코드 1로 끝나요.

const Demo := preload("res://scripts/demo.gd")
const DemoFactory := preload("res://scripts/demo_factory.gd")

const WARMUP_SEC := 10.0      # 줄이 꽉 찰 때까지 기다리는 시간
const MEASURE_SEC := 300.0    # 이 시간 동안 센 개수를 분당으로 바꿔요
const TOLERANCE := 0.5        # 분당 허용 오차
const DEMO_SEC := 120.0       # 예시 공장을 돌려 보는 시간
const DEMO_FACTORY_SEC := 900.0   # 쓰레기 더미 공장: 버퍼가 차고 택배가 몇 개 나올 만큼
const CYCLES := 60            # 설비 속도는 레시피를 이만큼 돌리는 데 걸린 시간으로 재요
const PILE_SEC := 60.0        # 쓰레기 더미 출구를 지켜보는 시간
const WATCHDOG_SEC := 10.0    # 스크립트 오류로 멈추면 이 시간 뒤 실패로 끝내요

var _fails := 0


func _ready() -> void:
	get_tree().create_timer(WATCHDOG_SEC).timeout.connect(func() -> void: get_tree().quit(2))
	print("=== 시뮬레이션 테스트 ===")
	_test_rail_mk1()
	_test_disassembler_paper()
	_test_half_power()
	_test_room_rules()
	_test_trash_pile()
	_test_inventory()
	_test_hand_actions()
	_test_deconstruct()
	_test_placement()
	_test_move()
	_test_deconstruct_many()
	_test_status()
	_test_day()
	_test_wallet_grade()
	_test_breakdown_delivery()
	_test_nav_grid()
	_test_group_move_blocked()
	_test_save_rail_items()
	_test_requests()
	_test_floor_items()
	_test_demos()
	_test_demo_factory()
	_test_logistics_rules()
	_test_hand_bench()
	_test_staff_roster()
	_test_save_roundtrip()
	print("=== 결과: %s (실패 %d) ===" % ["통과" if _fails == 0 else "실패", _fails])
	get_tree().quit(1 if _fails > 0 else 0)


# ---------- 도우미 ----------

func _check(label: String, ok: bool, detail: String) -> void:
	print("[%s] %s — %s" % ["통과" if ok else "실패", label, detail])
	if not ok:
		_fails += 1


func _new_factory() -> Factory:
	var f := Factory.new()
	add_child(f)
	f.paused = true   # _process로 따로 돌지 않게, step()만 써요
	return f


func _new_room_factory() -> Factory:
	## 큰방 + 지형 설비(쓰레기 더미·물 샘)
	var f := _new_factory()
	f.room = Room.new()
	f.room.build_fixed(f)
	return f


func _run(f: Factory, sec: float) -> void:
	var n := int(round(sec / Factory.DT))
	for i in n:
		f.step(Factory.DT)


func _set_recipe(m: Machine, out_name: String, in_name: String) -> void:
	for r in m.available_recipes():
		if r["out"].has(out_name) and r["in"].has(in_name):
			m.set_recipe(r)
			return


func _per_minute(f: Factory, counter: Callable) -> float:
	_run(f, WARMUP_SEC)
	var a: int = counter.call()
	_run(f, MEASURE_SEC)
	var b: int = counter.call()
	return float(b - a) * 60.0 / MEASURE_SEC


## 레시피가 막 끝난 순간부터 CYCLES번 더 끝날 때까지의 시간으로 분당 결과물을 계산해요.
## 결과물이 실제로 레일을 타고 소각기까지 갔는지도 같이 봐요.
func _machine_rate(f: Factory, m: Machine, sink: VoidSink, out_name: String) -> Dictionary:
	_run(f, WARMUP_SEC)
	var k0 := m.made
	while m.made == k0:
		f.step(Factory.DT)
	var t0 := f.sim_time
	var k1 := m.made
	var s0: int = sink.counts.get(out_name, 0)
	while m.made < k1 + CYCLES:
		f.step(Factory.DT)
	var elapsed := f.sim_time - t0
	var made_items := CYCLES * int(m.recipe["out"][out_name])
	var arrived: int = int(sink.counts.get(out_name, 0)) - s0
	var rate := float(made_items) * 60.0 / elapsed
	# 출력 버퍼(최대 4개)만큼은 아직 레일 위에 있을 수 있어요
	return {"rate": rate, "flow_ok": made_items - arrived <= m.output_cap(), "arrived": arrived}


## 무한 공급기(나뭇가지) → 레일 → 분해기 → 레일 → 소각기, 바이오 발전기로 전력.
## extra_machines만큼 같은 전력망에 분해기를 더 놓아 수요를 늘려요.
func _build_paper_rig(f: Factory, extra_machines: int) -> Dictionary:
	var src: InfiniteSource = f.place("무한 공급기", Vector2i(0, 0), 0)
	src.item_id = "나뭇가지"
	src.per_sec = 4.0
	f.place("레일 Mk3", Vector2i(1, 0), 0)
	var m: Machine = f.place("분해기", Vector2i(2, 0), 0)
	_set_recipe(m, "종이", "나뭇가지")
	f.place("레일 Mk3", Vector2i(4, 0), 0)
	var sink: VoidSink = f.place("소각기", Vector2i(5, 0), 0)
	var fuel: InfiniteSource = f.place("무한 공급기", Vector2i(1, 3), 0)
	fuel.item_id = "유기물"
	fuel.per_sec = 1.0
	var gen: Generator = f.place("바이오 발전기", Vector2i(2, 3), 0)
	for y in range(1, 7):
		f.place("전선", Vector2i(2, y), 0)
	for k in extra_machines:
		var x := 2 + 3 * (k + 1)
		var e: Machine = f.place("분해기", Vector2i(x, 6), 0)
		_set_recipe(e, "종이", "나뭇가지")
		for dx in 3:
			f.place("전선", Vector2i(x - dx, 6), 0)
	return {"machine": m, "sink": sink, "gen": gen}


# ---------- 테스트 ----------

func _test_rail_mk1() -> void:
	var f := _new_factory()
	var src: InfiniteSource = f.place("무한 공급기", Vector2i(0, 0), 0)
	src.item_id = "바위"
	src.per_sec = 4.0
	for x in range(1, 11):
		f.place("레일 Mk1", Vector2i(x, 0), 0)
	var sink: VoidSink = f.place("소각기", Vector2i(11, 0), 0)
	var rate := _per_minute(f, func() -> int: return sink.total)
	var want: float = 60.0 * float(DB.buildings["레일 Mk1"]["speed"])
	_check("레일 Mk1 1분 = 60개", absf(rate - want) <= TOLERANCE and is_equal_approx(want, 60.0), "분당 %.2f개 (기대 %d)" % [rate, int(want)])
	f.free()


func _test_disassembler_paper() -> void:
	var f := _new_factory()
	var rig := _build_paper_rig(f, 0)
	var m: Machine = rig["machine"]
	var res := _machine_rate(f, m, rig["sink"], "종이")
	var rate: float = res["rate"]
	var want: float = float(m.recipe["out"]["종이"]) * 60.0 / float(m.recipe["t"])
	_check("분해기 나뭇가지→종이 분당 60", absf(rate - want) <= TOLERANCE and is_equal_approx(want, 60.0) and res["flow_ok"], "분당 %.2f개 (기대 %d, 전력 %d%%, 소각기 도착 %d개)" % [rate, int(want), int(m.power_mult() * 100.0), res["arrived"]])
	f.free()


func _test_half_power() -> void:
	# 바이오 발전기 공급 ÷ 분해기 전력 × 2 = 필요한 분해기 수 (JSON 수치 기준)
	var gen_supply: float = DB.buildings["바이오 발전기"]["gen"]
	var per_machine: float = DB.buildings["분해기"]["power"]
	var total := int(round(gen_supply * 2.0 / per_machine))
	var f := _new_factory()
	var rig := _build_paper_rig(f, total - 1)
	var m: Machine = rig["machine"]
	var res := _machine_rate(f, m, rig["sink"], "종이")
	var rate: float = res["rate"]
	var full: float = float(m.recipe["out"]["종이"]) * 60.0 / float(m.recipe["t"])
	var sat: float = m.power_mult()
	_check("전력 50% 부족 시 속도 절반", is_equal_approx(sat, 0.5) and absf(rate - full * 0.5) <= TOLERANCE and res["flow_ok"], "충족률 %d%% · 분당 %.2f개 (기대 %.0f, 분해기 %d대)" % [int(sat * 100.0), rate, full * 0.5, total])
	f.free()


func _test_room_rules() -> void:
	var f := _new_room_factory()
	var rail: Dictionary = DB.buildings["레일 Mk1"]
	var door_y := f.room.door_rect().position.y + 2
	var corridor: Rect2i = f.room.corridor_rects()[0]
	var blocked := {
		"벽": Vector2i(-1, 5),
		"정문": Vector2i(Room.W, door_y),
		"정문 앞 통로": Vector2i(Room.W - 1, door_y),
		"복도": corridor.position,
		"방 밖": Vector2i(-5, -5),
		"쓰레기 더미 위": Vector2i(2, 10),
	}
	var wrong := []
	for k in blocked:
		if f.can_place(rail, blocked[k], 0):
			wrong.append(k)
	f.place("전선", Vector2i(-1, 5), 0)
	if f.wires.has(Vector2i(-1, 5)):
		wrong.append("벽 위 전선")
	var floor_ok := f.can_place(rail, Vector2i(20, 20), 0)
	_check("큰방: 벽·정문·통로·복도·방 밖 설치 불가", wrong.is_empty() and floor_ok, "막혀야 하는데 놓인 곳: %s · 바닥 설치 %s" % [str(wrong), "가능" if floor_ok else "불가"])
	var pile_kept := not f.remove_at(Vector2i(1, 1))
	f.creative = true
	var creative_ok := f.can_place(rail, Vector2i(-1, 5), 0) and f.can_place(rail, Vector2i(-5, -5), 0) and f.can_place(rail, Vector2i(Room.W - 1, door_y), 0)
	_check("크리에이티브: 켜면 어디든 설치 · 끄면 더미 철거 불가", pile_kept and creative_ok, "더미 남음 %s · 크리에이티브 벽/밖/통로 설치 %s" % [str(pile_kept), str(creative_ok)])
	f.free()


func _test_trash_pile() -> void:
	var f := _new_room_factory()
	var pile: ItemPile = f.get_at(Room.PILE_POS)
	var slots: Array = pile.exit_slots()
	var slot: Vector2i = slots[0]
	var bad := slot + Vector2i(0, 2)
	var bad_exit = f.place("출구", bad, 0)
	f.place("출구", slot, 0)
	f.place("레일 Mk1", slot + Vector2i(1, 0), 0)
	var sink: VoidSink = f.place("소각기", slot + Vector2i(2, 0), 0)
	# 출구 자리가 아닌 곳의 바깥쪽 레일로는 자동 출력되지 않아야 해요
	f.place("레일 Mk1", bad, 0)
	var sink2: VoidSink = f.place("소각기", bad + Vector2i(1, 0), 0)
	_run(f, PILE_SEC)
	var mix: Dictionary = DB.piles[pile.pile_type]
	var only_raw := true
	for k in sink.counts:
		if not mix.has(k):
			only_raw = false
	_check("쓰레기 더미 → 출구 자리에서 원재료", sink.total > 0 and only_raw and pile.level == 1 and slots.size() == int(pile.def["exit_slots"]), "출구 자리 %d곳 · %d초 동안 %d개 %s · Lv%d" % [slots.size(), int(PILE_SEC), sink.total, str(sink.counts.keys()), pile.level])
	_check("쓰레기 더미: 출구 자리 밖은 막힘", bad_exit == null and sink2.total == 0, "자리 밖 출구 %s · 자리 밖 레일로 나온 수 %d" % ["못 놓음" if bad_exit == null else "놓임", sink2.total])
	var inv := Inventory.new()
	var got: Array = f.hand_pull(pile, pile.pos, inv)
	var r := pile.hand_pull_range()
	_check("쓰레기 더미: 손으로 뒤지면 3~5개 → 가방", got.size() >= r.x and got.size() <= r.y and r == Vector2i(3, 5) and inv.total() == got.size(), "%d개 (범위 %d~%d) · 가방 %d개" % [got.size(), r.x, r.y, inv.total()])
	f.free()


func _test_inventory() -> void:
	var inv := Inventory.new()
	# 쌓기: 일반 50 · 설비 20 · 레일·전선·파이프 100, 넘치면 못 넣은 수를 돌려줘요
	var left := inv.add("종이", 120)
	var paper_ok := left == 0 and inv.used_slots() == 3 and inv.count("종이") == 120
	inv.add("[설비] 포장기", 25)
	inv.add("[설비] 레일 Mk1", 150)
	var stack_ok: bool = inv.used_slots() == 3 + 2 + 2 and inv.slots[3]["n"] == 20 and inv.slots[5]["n"] == 100
	# 핫바부터 채워요
	var hotbar_first := inv.id_at(0) == "종이" and inv.id_at(Inventory.HOTBAR - 1) == ""
	# 내용물이 있는 박스는 1칸 1개
	var box := Item.new("작은 택배 박스")
	box.contents = ["장난감"]
	inv.add(box, 1)
	inv.add(box, 1)
	var unique_ok := inv.count("작은 택배 박스") == 2 and inv.used_slots() == 9
	# 빼기: 고른 칸부터
	var got := inv.remove("종이", 60, 2)
	var remove_ok := got.size() == 60 and inv.count("종이") == 60 and inv.id_at(2) == ""
	# 가득 차면 못 넣은 수
	var full := Inventory.new()
	var rest := full.add("나사", Inventory.SLOTS * Inventory.STACK_ITEM + 7)
	var full_ok := rest == 7 and not full.can_accept("바위") and full.can_accept("나사") == false
	_check("인벤토리: 쌓기 50·20·100, 핫바 먼저, 박스 1칸 1개, 가득이면 남은 수", paper_ok and stack_ok and hotbar_first and unique_ok and remove_ok and full_ok,
		"종이 %s · 설비/레일 %s · 핫바 먼저 %s · 박스 %s · 빼기 %s · 가득 %s" % [str(paper_ok), str(stack_ok), str(hotbar_first), str(unique_ok), str(remove_ok), str(full_ok)])
	# 가방 정리: 옮기기·합치기·바꾸기·반 나누기·빠른 이동
	var g := Inventory.new()
	g.add("바위", 30)                    # 0칸
	g.move_slot(0, 12)                   # 가방 칸으로 옮기기
	var moved := g.id_at(0) == "" and g.id_at(12) == "바위"
	g.add("바위", 30)                    # 12칸 50, 0칸 10
	g.move_slot(0, 12)                   # 가득이라 합쳐지지 않아요 → 그대로
	var merge_full: bool = g.slots[12]["n"] == 50 and g.slots[0]["n"] == 10
	g.add("종이", 5)
	g.move_slot(1, 0)                    # 다른 물건 → 자리 바꾸기
	var swapped := g.id_at(0) == "종이" and g.id_at(1) == "바위"
	var e := g.split_slot(12)
	var split_ok: bool = e >= Inventory.HOTBAR and g.slots[12]["n"] == 25 and g.slots[e]["n"] == 25
	g.quick_move(0)                      # 핫바 → 가방
	var quick_ok := g.id_at(0) == "" and g.count("종이") == 5
	_check("가방 정리: 옮기기·합치기·바꾸기·반 나누기·빠른 이동", moved and merge_full and swapped and split_ok and quick_ok,
		"옮기기 %s · 가득 합치기 %s · 바꾸기 %s · 반 나누기 %s · 빠른 이동 %s" % [str(moved), str(merge_full), str(swapped), str(split_ok), str(quick_ok)])
	# 제작법 '×4'는 4개 지급
	var four := false
	for r in DB.recipes_by_machine.get("설비 제작대", []):
		if r["out"].has("[설비] 레일 Mk1"):
			four = int(r["out"]["[설비] 레일 Mk1"]) == 4
	_check("설비 아이템 이름: '[설비] 레일 Mk1 ×4' → [설비] 레일 Mk1 4개", four, str(four))


func _test_hand_actions() -> void:
	var f := _new_room_factory()
	var inv := Inventory.new()
	# 레일 위 물건 줍기
	var rail: Conveyor = f.place("레일 Mk1", Vector2i(10, 10), 0)
	rail.item = Item.new("바위")
	var picked := f.pick_item(rail, inv) and rail.item == null and inv.count("바위") == 1
	# 정보창 칸: 분해기(나뭇가지→종이) = 입력 칸 1 + 출력 칸 1
	var m: Machine = f.place("분해기", Vector2i(12, 12), 0)
	_set_recipe(m, "종이", "나뭇가지")
	var slots := m.get_slots()
	var slots_ok: bool = slots.size() == 2 and slots[0]["kind"] == "in" and slots[0]["item_id"] == "나뭇가지" and slots[1]["kind"] == "out" and slots[1]["item_id"] == "종이"
	# 넣기: 맞는 재료는 보관 한도까지, 안 맞는 건 0개
	var put := f.player_insert(m, "나뭇가지", 10)
	var bad := f.player_insert(m, "종이", 1)
	var accepts_ok: bool = m.accepts("나뭇가지") and not m.accepts("종이")
	# 꺼내기: 출력 칸에서 종이
	m.outputs["종이"] = 3
	var got := f.player_extract(m, 1, 2)
	var take_ok: bool = got.size() == 2 and got[0].id == "종이" and int(m.outputs["종이"]) == 1
	_check("손: 정보창 칸 · 넣기(한도까지) · 꺼내기", picked and slots_ok and put == m.input_cap("나뭇가지") and bad == 0 and accepts_ok and take_ok,
		"줍기 %s · 칸 %s · 넣은 수 %d(한도 %d) · 잘못 넣기 %d · 꺼냄 %d" % [str(picked), str(slots_ok), put, m.input_cap("나뭇가지"), bad, got.size()])
	# 레시피를 바꾸면 안 쓰이는 재료는 가방으로
	var twigs := int(m.inputs.get("나뭇가지", 0))
	var r2 = null
	for r in m.available_recipes():
		if r["in"].has("장난감"):
			r2 = r
	f.change_recipe(m, r2, inv)
	var recipe_ok: bool = inv.count("나뭇가지") == twigs and int(m.inputs.get("나뭇가지", 0)) == 0
	_check("레시피 바꾸기: 안 쓰이는 재료는 인벤토리로", recipe_ok, "돌려받은 나뭇가지 %d / %d" % [inv.count("나뭇가지"), twigs])
	f.free()


func _test_deconstruct() -> void:
	var f := _new_room_factory()
	f.room.build_given(f)
	var center := Vector2(12.5, 12.5)
	# 분해기: 설비 제작대 재료 100% + 안의 재료
	var m: Machine = f.place("분해기", Vector2i(12, 12), 0)
	_set_recipe(m, "종이", "나뭇가지")
	f.player_insert(m, "나뭇가지", 2)
	var out := f.deconstruct(m)
	var need := {}
	for e in DB.build_materials("분해기"):
		need[e[0]] = e[1]
	var mats_ok := not need.is_empty() and not need.has("[설비] 분해기")
	for k in need:
		if _floor_count(f, k) != int(need[k]):
			mats_ok = false
	var inside_ok: bool = _floor_count(f, "나뭇가지") == 2 and not f.buildings.has(m)
	var near := true
	for d in f.floor_items.drops:
		if d["pos"].distance_to(center + Vector2(0.5, 0.5)) > 1.5:
			near = false
	# 레일: 재료 대신 설비 아이템 1개 · 크리에이티브 설비: 설비 아이템
	f.floor_items.clear()
	var rail: Conveyor = f.place("레일 Mk1", Vector2i(20, 20), 0)
	rail.item = Item.new("종이")
	f.deconstruct(rail)
	var rail_ok: bool = _floor_count(f, "[설비] 레일 Mk1") == 1 and _floor_count(f, "종이") == 1
	var src = f.place("무한 공급기", Vector2i(22, 20), 0)
	f.deconstruct(src)
	var creative_ok: bool = _floor_count(f, "[설비] 무한 공급기") == 1
	# 철거 불가: 지급 설비 · 쓰레기 더미
	var pc = f.get_at(Room.GIVEN[0]["pos"])
	var blocked: bool = f.deconstruct(pc).is_empty() and f.buildings.has(pc) and f.deconstruct(f.get_at(Room.PILE_POS)).is_empty()
	# 창고 블록 2개 묶음(용량 40)에 25개 → 하나 빼면 넘치는 5개만
	f.floor_items.clear()
	var s1: StorageBlock = f.place("창고 블록", Vector2i(30, 30), 0)
	f.place("창고 블록", Vector2i(31, 30), 0)
	f.step(Factory.DT)
	for i in 25:
		s1.try_insert(Item.new("유리"), Vector2i(29, 30))
	f.deconstruct(s1)
	var store_ok: bool = _floor_count(f, "유리") == 5
	_check("철거: 재료 100% + 내용물이 바닥에 · 레일은 1개 · 지급 설비 불가 · 창고는 넘치는 것만",
		mats_ok and inside_ok and near and rail_ok and creative_ok and blocked and store_ok,
		"재료 %s · 내용물 %s · 그 자리 %s · 레일 %s · 크리에이티브 %s · 지급/지형 불가 %s · 창고 넘침 %d" % [str(mats_ok), str(inside_ok), str(near), str(rail_ok), str(creative_ok), str(blocked), _floor_count(f, "유리")])
	f.free()


func _test_placement() -> void:
	var f := _new_room_factory()
	var inv := Inventory.new()
	var door_y: int = f.room.door_rect().position.y + 2
	var reasons := {
		"벽": f.place_reason("분해기", Vector2i(-1, 5), 0),
		"통로": f.place_reason("레일 Mk1", Vector2i(Room.W - 1, door_y), 0),
		"물 샘 위에만": f.place_reason("펌프", Vector2i(20, 20), 0),
		"": f.place_reason("분해기", Vector2i(20, 20), 0),
	}
	f.place("창고 블록", Vector2i(30, 30), 0)
	reasons["다른 설비"] = f.place_reason("분해기", Vector2i(29, 29), 0)
	var reason_ok := true
	for k in reasons:
		if reasons[k] != k:
			reason_ok = false
	# 인벤토리에서 1개 차감, 없으면 못 놓아요
	var no_item := not f.player_place("분해기", Vector2i(20, 20), 0, inv)
	inv.add("[설비] 분해기", 1)
	var placed := f.player_place("분해기", Vector2i(20, 20), 0, inv) and inv.count("[설비] 분해기") == 0 and f.get_at(Vector2i(20, 20)) != null
	# 같은 종류 레일 위는 방향만 덮어쓰기 (아이템 안 씀) · 파이프는 설비 밑에도
	inv.add("[설비] 레일 Mk1", 3)
	f.player_place("레일 Mk1", Vector2i(25, 20), 0, inv)
	var over: bool = f.player_place("레일 Mk1", Vector2i(25, 20), 1, inv) and f.get_at(Vector2i(25, 20)).rot == 1 and inv.count("[설비] 레일 Mk1") == 2
	inv.add("[설비] 파이프", 2)
	var under := f.place_reason("파이프", Vector2i(20, 20), 0) == "" and f.player_place("파이프", Vector2i(20, 20), 0, inv) and f.pipes.has(Vector2i(20, 20))
	var wall_pipe := f.place_reason("파이프", Vector2i(-1, 5), 0) == "벽"
	# 두 점 설치: 칸 목록대로
	inv.add("[설비] 레일 Mk1", 10)
	var cells := [{"pos": Vector2i(10, 30), "rot": 0}, {"pos": Vector2i(11, 30), "rot": 0}, {"pos": Vector2i(12, 30), "rot": 1}]
	var line: bool = f.place_line("레일 Mk1", cells, inv) == 3 and f.get_at(Vector2i(12, 30)).rot == 1
	_check("설치: 막힌 이유 · 인벤토리 차감 · 같은 레일 덮어쓰기 · 파이프는 설비 밑에도 · 두 점 설치",
		reason_ok and no_item and placed and over and under and wall_pipe and line,
		"이유 %s · 없으면 못 놓음 %s · 차감 %s · 덮어쓰기 %s · 설비 밑 파이프 %s · 벽 파이프 막힘 %s · 줄 %s" % [str(reasons), str(no_item), str(placed), str(over), str(under), str(wall_pipe), str(line)])
	f.free()


func _test_move() -> void:
	var f := _new_room_factory()
	f.room.build_given(f)
	# 분해기: 레시피·안의 재료 그대로, 방향도 같이 돌려요
	var m: Machine = f.place("분해기", Vector2i(12, 12), 0)
	_set_recipe(m, "종이", "나뭇가지")
	f.player_insert(m, "나뭇가지", 2)
	var recipe = m.recipe
	var moved: bool = f.move_buildings([m], Vector2i(3, 1), 1)
	var kept: bool = moved and m.pos == Vector2i(15, 13) and m.rot == 1 and m.recipe == recipe and m.contents().size() == 2 \
		and f.get_at(Vector2i(15, 13)) == m and f.get_at(Vector2i(12, 12)) == null
	# 막히면 아무것도 안 바뀌어요: 다른 설비 · 벽
	var other = f.place("창고 블록", Vector2i(20, 13), 0)
	var why: Array = f.move_check([m], Vector2i(5, 0), 0)
	var blocked: bool = not f.move_buildings([m], Vector2i(5, 0), 0) and m.pos == Vector2i(15, 13) and why[0] == "다른 설비"
	var wall: bool = not f.move_buildings([m], Vector2i(-20, 0), 0) and f.move_check([m], Vector2i(-20, 0), 0)[0] == "벽"
	# 지급 설비는 못 옮겨요
	var pc = f.get_at(Room.GIVEN[0]["pos"])
	var given_ok: bool = not f.move_buildings([pc], Vector2i(0, 2), 0) and f.get_at(Room.GIVEN[0]["pos"]) == pc
	# 레일 줄 묶음: 자기 자리와 겹쳐도 되고, 위의 물건도 같이 가요. 전선은 넣었을 때만
	var line := []
	for x in 5:
		line.append(f.place("레일 Mk1", Vector2i(10 + x, 25), 0))
	line[2].item = Item.new("종이")
	f.place("전선", Vector2i(11, 25), 0)
	f.place("파이프", Vector2i(12, 25), 0)
	var shift: bool = f.move_buildings(line + [{"layer": "pipe", "pos": Vector2i(12, 25)}], Vector2i(2, 0), 0)
	var group_ok: bool = shift and line[0].pos == Vector2i(12, 25) and line[2].item != null and f.get_at(Vector2i(14, 25)) == line[2] \
		and f.get_at(Vector2i(10, 25)) == null and f.wires.has(Vector2i(11, 25)) and f.pipes.has(Vector2i(14, 25)) and not f.pipes.has(Vector2i(12, 25))
	# 들린 설비는 멈춰요
	var r0: Conveyor = line[2]
	f.set_held(line)
	var p0: float = r0.progress
	_run(f, 0.2)
	var frozen: bool = is_equal_approx(r0.progress, p0)
	f.set_held([])
	_run(f, 0.2)
	var runs: bool = r0.progress != p0 or r0.item == null
	_check("옮기기: 내용물·레시피·방향 유지 · 막히면 그대로 · 지급 설비 불가 · 레일 묶음(물건 같이) · 들린 동안 멈춤",
		kept and blocked and wall and given_ok and group_ok and frozen and runs and other != null,
		"유지 %s · 다른 설비 %s(%s) · 벽 %s · 지급 %s · 묶음 %s · 멈춤 %s · 다시 돎 %s" % [str(kept), str(blocked), str(why), str(wall), str(given_ok), str(group_ok), str(frozen), str(runs)])
	f.free()


func _test_deconstruct_many() -> void:
	var f := _new_room_factory()
	# 창고 블록 3개 묶음(용량 60)에 50개 → 한 번에 셋 다 철거하면 50개 전부 + 재료가 각자 자리에
	var blocks := []
	for x in 3:
		blocks.append(f.place("창고 블록", Vector2i(30 + x, 30), 0))
	f.step(Factory.DT)
	for i in 50:
		blocks[0].try_insert(Item.new("유리"), Vector2i(29, 30))
	var rails := []
	for x in 4:
		rails.append(f.place("레일 Mk1", Vector2i(10 + x, 20), 0))
	f.place("전선", Vector2i(10, 21), 0)
	var out: Array = f.deconstruct_many(blocks + rails + [{"layer": "wire", "pos": Vector2i(10, 21)}])
	var mats := 0
	for e in DB.build_materials("창고 블록"):
		mats += int(e[1])
	var glass_ok: bool = _floor_count(f, "유리") == 50
	var all_gone: bool = f.buildings.size() == 1 and not f.wires.has(Vector2i(10, 21))   # 쓰레기 더미만
	var rail_ok: bool = _floor_count(f, "[설비] 레일 Mk1") == 4
	var count_ok: bool = out.size() == 50 + mats * 3 + 4 + _mat_total("전선")
	_check("여러 개 철거: 창고 묶음 내용물 전부 · 레일 · 전선 칸 · 각자 자리에",
		glass_ok and all_gone and rail_ok and count_ok,
		"유리 %d/50 · 남은 설비 %d · 레일 %d · 쏟은 수 %d" % [_floor_count(f, "유리"), f.buildings.size(), _floor_count(f, "[설비] 레일 Mk1"), out.size()])
	f.free()


func _mat_total(def_name: String) -> int:
	var n := 0
	for e in DB.build_materials(def_name):
		n += int(e[1])
	return n


const StatusIcons := preload("res://scripts/view/status_icons.gd")


func _test_status() -> void:
	## 상태 아이콘: 작동 중 · 출력 막힘 · 재료 부족 · 전력 없음 · 레시피 없음 · 물 부족 (월드·정보창이 같이 써요)
	var f := _new_factory()
	var rig := _build_paper_rig(f, 0)
	var m: Machine = rig["machine"]
	_run(f, 3.0)
	var running: bool = StatusIcons.classify(m)["icon"] == "check" and m.is_active() and StatusIcons.progress(m) >= 0.0
	# 소각기를 없애면 출력이 쌓여 막혀요
	f.remove_at(Vector2i(5, 0))
	f.remove_at(Vector2i(4, 0))
	_run(f, 30.0)
	var blocked: String = StatusIcons.classify(m)["icon"]
	var lone: Machine = f.place("분해기", Vector2i(20, 20), 0)
	var no_recipe: String = StatusIcons.classify(lone)["icon"]
	_set_recipe(lone, "종이", "나뭇가지")
	_run(f, 0.2)
	var no_power: String = StatusIcons.classify(lone)["icon"]
	for y in range(7, 21):
		f.place("전선", Vector2i(2, y), 0)
	for x in range(2, 21):
		f.place("전선", Vector2i(x, 20), 0)
	_run(f, 0.5)
	var starving: String = StatusIcons.classify(lone)["icon"]
	f.water[Vector2i(30, 30)] = true   # 물 샘 위 펌프, 파이프 없음
	var pump = f.place("펌프", Vector2i(30, 30), 0)
	_run(f, 0.2)
	var dry: String = StatusIcons.classify(pump)["icon"]
	var icons_ok := true
	for k in ["check", "empty", "blocked", "bolt_red", "bolt", "question", "drop"]:
		if SpriteGen.UI_ICONS.find(k) < 0:
			icons_ok = false
	_check("상태 아이콘: 작동 중 · 출력 막힘 · 레시피 없음 · 전력 없음 · 재료 부족 · 물 부족",
		running and blocked == "blocked" and no_recipe == "question" and no_power == "bolt_red" and starving == "empty" and dry == "drop" and icons_ok,
		"작동 %s · 막힘 %s · 레시피 %s · 전력 %s · 재료 %s · 물 %s · 아이콘 %s" % [str(running), blocked, no_recipe, no_power, starving, dry, str(icons_ok)])
	f.free()


func _test_day() -> void:
	## DayCycle: 09:00 → 20분(게임 시간) 뒤 18:00 밤 · 정시 신호 · 밤엔 공장 전체 멈춤 · 정산 + 다음 날 · 저장
	var f := _new_factory()
	var rig := _build_paper_rig(f, 0)
	var m: Machine = rig["machine"]
	var gen: Generator = rig["gen"]
	var c: DayCycle = f.day_cycle
	var hours := []
	var nights := []
	var days := []
	var settled := []
	c.hour_changed.connect(func(h) -> void: hours.append(h))
	c.night_started.connect(func(d) -> void: nights.append(d))
	c.day_started.connect(func(d) -> void: days.append(d))
	c.settlement_done.connect(func(d) -> void: settled.append(d))
	var start_ok: bool = c.day_index == 1 and GameClock.text(f.sim_time) == "09:00" and not f.is_night()
	var steps := int(round(GameClock.DAY_REAL_SEC / Factory.DT))
	for i in steps - 1:
		f.step(Factory.DT)
	var before_night: bool = not f.is_night() and GameClock.text(f.sim_time) == "17:59"
	f.step(Factory.DT)
	var night_ok: bool = f.is_night() and nights == [1] and hours == [10, 11, 12, 13, 14, 15, 16, 17, 18] and GameClock.text(f.sim_time) == "18:00"
	# 밤: _process를 돌려도 시계·기계·발전기·레일·전력이 그대로
	var rail: Conveyor = f.get_at(Vector2i(1, 0))
	var snap := [f.sim_time, m.progress, gen.burn_fraction(), rail.progress, rail.item]
	f.paused = false
	for i in 40:
		f._process(0.1)
	var frozen: bool = f.sim_time == snap[0] and m.progress == snap[1] and gen.burn_fraction() == snap[2] and rail.progress == snap[3] and rail.item == snap[4] \
		and m.power_mult() == 0.0 and f.power_nets[0]["supply"] == 0.0
	# 정산 전에는 다음 날 안 됨 → 정산 → 다음 날 09:00, 다시 가동
	var blocked: bool = not c.start_next_day()
	c.settle()
	var next: bool = c.start_next_day() and days == [2] and settled == [1] and c.day_index == 2 and GameClock.text(f.sim_time) == "09:00" and not f.is_night()
	f.step(Factory.DT)
	var runs_again: bool = m.power_mult() > 0.0
	# 저장: 밤·날짜·시각
	c.skip_to(15 * 60)
	var b := _new_factory()
	b.load_save(JSON.parse_string(JSON.stringify(f.to_save())))
	var saved_day: bool = b.day == 2 and GameClock.text(b.sim_time) == "15:00" and not b.is_night()
	c.start_night()
	var b2 := _new_factory()
	b2.load_save(JSON.parse_string(JSON.stringify(f.to_save())))
	var saved_night: bool = b2.is_night() and b2.day == 2
	_check("하루: 09:00 → 20분 뒤 18:00 밤 · 정시 신호 · 밤엔 공장 전체 멈춤 · 정산 후 다음 날 · 저장",
		start_ok and before_night and night_ok and frozen and blocked and next and runs_again and saved_day and saved_night,
		"시작 %s · 17:59 %s · 밤 %s(정시 %s) · 멈춤 %s · 정산 전 막힘 %s · 다음 날 %s · 다시 가동 %s · 저장 낮 %s 밤 %s" % [str(start_ok), str(before_night), str(night_ok), str(hours), str(frozen), str(blocked), str(next), str(runs_again), str(saved_day), str(saved_night)])
	f.free()
	b.free()
	b2.free()


func _test_wallet_grade() -> void:
	## 돈: 시작 50,000 · 모자라면 false(그대로) · 기록·신호 / 등급: 1~5, data/grades.json 값 / 저장
	var f := _new_factory()
	var w: Wallet = f.wallet
	var got := []
	w.money_changed.connect(func(d, r, p) -> void: got.append([d, r, p]))
	var start_ok: bool = w.money == Wallet.START_MONEY and Wallet.START_MONEY == 50000
	w.add(1200, "배달", Vector2(3, 4))
	var spent: bool = w.spend(51000, "설비")
	var over: bool = not w.spend(999999, "너무 비쌈") and w.money == 200
	var log_ok: bool = w.history.size() == 2 and w.history[0]["amount"] == 1200 and w.history[1]["amount"] == -51000 and w.history[1]["reason"] == "설비" and w.history[0]["day"] == 1
	var sig_ok: bool = got.size() == 2 and got[0] == [1200, "배달", Vector2(3, 4)] and got[1][0] == -51000
	var fields := ["daily_requests", "max_hold", "required_requests", "hire_limit", "workers", "events"]
	var grades_ok: bool = DB.grades.size() == 5
	for g in range(1, 6):
		for k in fields:
			grades_ok = grades_ok and DB.grades.has(g) and DB.grades[g].has(k)
	f.set_grade(9)
	var clamp_ok: bool = f.grade == 5 and f.grade_info()["grade"] == 5
	f.set_grade(3)
	var b := _new_factory()
	b.load_save(JSON.parse_string(JSON.stringify(f.to_save())))
	var saved: bool = b.wallet.money == 200 and b.wallet.history.size() == 2 and b.grade == 3
	f.clear_all()
	var reset: bool = f.wallet.money == 50000 and f.grade == 1 and f.day == 1
	_check("돈 · 공장 등급: 시작 50,000 · 모자라면 거절 · 기록·신호 · 등급 1~5 (data/grades.json) · 저장 · 새 게임 초기화",
		start_ok and spent and over and log_ok and sig_ok and grades_ok and clamp_ok and saved and reset,
		"시작 %s · 쓰기 %s · 거절 %s · 기록 %s · 신호 %s · 등급 값 %s · 범위 %s · 저장 %s · 초기화 %s" % [str(start_ok), str(spent), str(over), str(log_ok), str(sig_ok), str(grades_ok), str(clamp_ok), str(saved), str(reset)])
	f.free()
	b.free()

func _test_breakdown_delivery() -> void:
	## 고장(멈춤·정보창 '고장'·저장·수리) · 배달 직원이 있으면 출하대 자동 배달 꺼짐 · 배달 순간 정상/오배송
	var f := _new_factory()
	var rig := _build_paper_rig(f, 0)
	var m: Machine = rig["machine"]
	_run(f, 2.0)
	m.broken = true
	var p0: float = m.progress
	_run(f, 2.0)
	var stopped: bool = is_equal_approx(m.progress, p0) and StatusIcons.classify(m)["icon"] == "broken" and StatusIcons.classify(m)["text"] == "고장"
	var b := _new_factory()
	b.load_save(JSON.parse_string(JSON.stringify(f.to_save())))
	var saved := false
	for e in b.buildings:
		if e.name == "분해기" and e.broken:
			saved = true
	f.repair(m)
	_run(f, 1.0)
	var fixed: bool = not m.broken and m.progress != p0
	var picked = f.break_random()
	var rand_ok: bool = picked != null and picked.broken and not picked.is_conveyor()
	# 출하대: 직원이 있으면 쌓이기만, 없으면 자동 배달
	var s: Shelf = f.place("출하대", Vector2i(30, 30), 0)
	for i in 3:
		var good := Item.new("택배")   # 요청대로 담긴 택배 = 정상
		good.request = {"items": {"종이": 1}, "test": true}   # 시험 요청서 (정상/오배송을 세는 길)
		good.contents = ["종이"]
		s.try_insert(good, Vector2i(29, 30))
	f.courier_count = 1
	_run(f, 5.0)
	var held: bool = s.stack.size() == 3 and s.shipped == 0
	var got: Array = f.take_parcels(s, 2)
	var bad := Item.new("택배")   # 요청과 내용물이 다름 = 오배송
	bad.request = {"items": {"종이": 2}, "test": true}
	got.append(bad)
	var ok_n := f.deliver(got)
	var counted: bool = ok_n == 2 and f.today_ok == 2 and f.today_bad == 1 and s.stack.size() == 1
	f.courier_count = 0
	_run(f, 3.0)
	var auto: bool = s.stack.is_empty()
	_check("고장 · 수리 · 저장 · 직원 배달(정상/오배송) · 직원이 있으면 자동 배달 꺼짐",
		stopped and saved and fixed and rand_ok and held and counted and auto,
		"멈춤 %s · 저장 %s · 수리 %s · 무작위 %s · 자동 꺼짐 %s · 집계 %s · 자동 다시 %s" % [str(stopped), str(saved), str(fixed), str(rand_ok), str(held), str(counted), str(auto)])
	f.free()
	b.free()


func _test_nav_grid() -> void:
	## 길 찾기 격자: 설비·벽 = 막힘, 레일 위 = 통과, 설치·철거·이동 때 그 칸만 갱신
	var f := _new_room_factory()
	var nav = load("res://scripts/workers/nav_grid.gd").new()
	nav.setup(f)
	var straight: Array = nav.path(Vector2i(10, 20), Vector2i(20, 20))
	var n0: int = nav.updates
	var wall := []
	for y in range(15, 26):
		wall.append(f.place("창고 블록", Vector2i(15, y), 0))
	var few: bool = nav.updates - n0 == 11
	var around: Array = nav.path(Vector2i(10, 20), Vector2i(20, 20))
	f.remove_at(Vector2i(15, 20))
	f.place("레일 Mk1", Vector2i(15, 20), 0)
	var through: Array = nav.path(Vector2i(10, 20), Vector2i(20, 20))
	var n1: int = nav.updates
	f.move_buildings([wall[0]], Vector2i(2, 0), 0)
	var moved_ok: bool = nav.updates - n1 == 2 and nav.walkable(Vector2i(15, 15)) and not nav.walkable(Vector2i(17, 15))
	var walls: bool = nav.path(Vector2i(10, 20), Vector2i(-1, 20)).is_empty() and not nav.walkable(Vector2i(Room.W, 20))
	_check("길 찾기: 설비 피해 돌아감 · 레일 위 통과 · 벽 막힘 · 바뀐 칸만 갱신",
		straight.size() == 10 and few and around.size() > 10 and through.size() == 10 and moved_ok and walls,
		"직선 %d칸 · 설치 갱신 %d칸 · 돌아감 %d칸 · 레일 통과 %d칸 · 이동 갱신 %s · 벽 %s" % [straight.size(), nav.updates - n0, around.size(), through.size(), str(moved_ok), str(walls)])
	f.free()


func _test_group_move_blocked() -> void:
	## 묶음 이동: 하나라도 막히면 전체 취소 (아무것도 안 바뀜) · 옮겨도 설정(분류기 필터) 유지
	var f := _new_room_factory()
	var group := []
	for x in 4:
		group.append(f.place("레일 Mk1", Vector2i(10 + x, 10), 0))
	var srt: Sorter = f.place("분류기", Vector2i(14, 10), 0)
	srt.filter_item = "장난감"
	group.append(srt)
	f.place("창고 블록", Vector2i(18, 12), 0)   # 맨 끝 칸(분류기)이 갈 자리를 막아요
	var before := []
	for b in group:
		before.append(b.pos)
	var moved: bool = f.move_buildings(group, Vector2i(4, 2), 0)
	var same := true
	for i in group.size():
		if group[i].pos != before[i] or f.get_at(before[i]) != group[i]:
			same = false
	var ok_move: bool = f.move_buildings(group, Vector2i(0, 3), 0)
	var kept: bool = ok_move and srt.pos == Vector2i(14, 13) and srt.filter_item == "장난감" and f.get_at(Vector2i(10, 13)) == group[0]
	_check("묶음 이동: 하나라도 막히면 전체 취소 · 옮기면 설정 유지", not moved and same and kept,
		"막힘 이동 %s · 그대로 %s · 옮김+필터 유지 %s" % [str(moved), str(same), str(kept)])
	f.free()


func _test_save_rail_items() -> void:
	## 저장 → 불러오기: 레일 위 물건(내용물·요청·진행 포함)
	var f := _new_room_factory()
	var r: Conveyor = f.place("레일 Mk1", Vector2i(20, 20), 0)
	var p := Item.new("택배")
	p.contents = ["종이", "종이"]
	p.request = {"items": {"종이": 2}, "fragile": false, "gift": false}
	r.item = p
	r.progress = 0.4
	var b := _new_room_factory()
	b.load_save(JSON.parse_string(JSON.stringify(f.to_save())))
	var r2: Conveyor = b.get_at(Vector2i(20, 20))
	var ok: bool = r2 != null and r2.item != null and r2.item.id == "택배" and r2.item.contents.size() == 2 and r2.item.request_done() and is_equal_approx(r2.progress, 0.4)
	_check("저장: 레일 위 물건 (내용물·요청·진행)", ok, "%s" % (r2.item.describe() if r2 != null and r2.item != null else "없음"))
	f.free()
	b.free()


func _parcel_for(r: Dictionary, sheet: Item, cushion := false) -> Item:
	## 요청서 → 박스(요청 붙음) → 내용물 채우기 → 포장된 택배
	var p := Item.new("택배")
	p.request = sheet.request.duplicate(true)
	for n in r["items"]:
		for i in int(r["items"][n]):
			p.contents.append(n)
	p.cushion = cushion
	return p


func _test_requests() -> void:
	## 배달 요청: 1일차 09:00 필수 40 + 일반 30 · 품목·개수 규칙 · 출력(인벤토리) · 다시 출력 = 예전 요청서 무효 ·
	## 포장기는 다 찬 요청 박스만 · 출하대는 유효한 요청의 택배만 · 배송 중 → 완료 · 보상 → 미정산 · 18:00 최대치 넘으면 소멸 · 저장
	var f := _new_room_factory()
	f.clear_all()   # 새 게임: 1일 09:00 → 첫날 요청
	f.room.build_fixed(f)
	f.room.build_given(f)
	var rb: RequestBoard = f.requests
	var inv := Inventory.new()
	rb.player_inv = inv
	rb.print_to = "inventory"
	var normal := 0
	var required := 0
	var rules := true
	for r in rb.requests:
		if r["kind"] == "required":
			required += 1
		else:
			normal += 1
		var total := 0
		for n in r["items"]:
			total += int(r["items"][n])
			rules = rules and rb.today_items.has(n)
		rules = rules and r["items"].size() == 1 and total >= 1 and total <= 3 and r["state"] == "waiting" and r["reward"] >= RequestBoard.BASE_FARE
	var counts: bool = required == 40 and normal == 30 and rb.today_items.size() == 3 and rb.required_progress() == Vector2i(0, 40)
	# 출력 → 인벤토리, 다시 출력 → 예전 요청서 '무효 요청서'
	var r: Dictionary = rb.requests[0]
	var where := rb.print_sheet(r["id"])
	var sheet1: Item = inv.slots[0]["item"] if inv.slots[0] != null else null
	var printed: bool = where == "인벤토리" and sheet1 != null and sheet1.id == "요청서" and r["state"] == "printed" and rb.print_sheet(r["id"]) == ""
	var box_old := _parcel_for(r, sheet1)
	rb.print_sheet(r["id"], true)
	var reprinted: bool = sheet1.id == "무효 요청서" and r["serial"] == 2 and rb.check_parcel(box_old) == "무효 요청서의 택배"
	var sheet2: Item = null
	for sl in inv.slots:
		if sl != null and sl["item"] != null and sl["item"].id == "요청서":
			sheet2 = sl["item"]
	# 포장기: 덜 찬 요청 박스는 안 받고, 다 찬 요청 박스는 받아요
	var packer: Packer = f.place("포장기", Vector2i(20, 20), 0)
	var half := Item.new("작은 택배 박스")
	half.request = sheet2.request.duplicate(true)
	var full := Item.new("작은 택배 박스")
	full.request = sheet2.request.duplicate(true)
	for n in r["items"]:
		for i in int(r["items"][n]):
			full.contents.append(n)
	var packer_ok: bool = not packer.try_insert(half, Vector2i(19, 20)) and packer.try_insert(full, Vector2i(19, 20))
	# 출하대: 유효한 택배만 · 직원 배송(나감 = 배송 중) → 완료 → 보상이 미정산 금액에
	var shelf: Shelf = f.place("출하대", Vector2i(25, 20), 0)
	var good := _parcel_for(r, sheet2)
	var wrong := _parcel_for(r, sheet2)
	wrong.contents.append("바위")
	var no_req := Item.new("택배")
	var shelf_ok: bool = not shelf.try_insert(box_old, Vector2i(24, 20)) and shelf.last_reject == "무효 요청서의 택배" \
		and not shelf.try_insert(wrong, Vector2i(24, 20)) and not shelf.try_insert(no_req, Vector2i(24, 20)) and shelf.try_insert(good, Vector2i(24, 20))
	f.courier_count = 1
	var taken: Array = f.take_parcels(shelf, 1)
	rb.mark_shipping(taken)
	var shipping: bool = r["state"] == "shipping" and rb.locate(r["id"]) == "배송 중"
	var before := rb.unsettled
	f.deliver(taken)
	var done: bool = r["state"] == "done" and rb.unsettled - before == r["paid"] and r["paid"] == rb.reward_of(r, true, false) and rb.today_done == 1 \
		and f.wallet.money == Wallet.START_MONEY and rb.check_parcel(_parcel_for(r, sheet2)) == "이미 완료된 요청"
	# 보상 계산: 기본 2,000 + 가치 × (혼합 3종 ×1.3 · 급송 ×1.5 · 선물 ×2), 깨지기 쉬운데 완충재 없으면 절반, 늦은 급송 0
	var test_r := {"items": {"장난감": 1, "종이": 1, "바위": 1}, "tags": ["urgent", "gift", "fragile"]}
	var v := DB.item_value("장난감") + DB.item_value("종이") + DB.item_value("바위")
	var want_full := int(round(2000.0 + v * 1.3 * 1.5 * 2.0))
	var reward_ok: bool = rb.reward_of(test_r, true, true) == want_full and rb.reward_of(test_r, true, false) == int(round(want_full * 0.5)) and rb.reward_of(test_r, false, true) == 0
	# 18:00: 최대치(60)를 넘은 일반 요청이 오래된 것부터 소멸 (필수는 그대로), 내일 품목 공개
	for i in 40:
		rb.requests.append(rb._make("normal", f.grade_info()))
	var open_before: int = rb.open_normal().size()
	var doomed: Array = rb.doomed()
	var oldest_normal = rb.open_normal()[0]
	f.day_cycle.start_night()
	var expired := 0
	for e in rb.requests:
		if e["state"] == "expired":
			expired += 1
	# 완료한 건 필수 요청이라 열린 일반 요청은 30 + 40 = 70 → 60을 넘은 10개 소멸
	var night_ok: bool = open_before == 70 and doomed.size() == 10 and expired == 10 and oldest_normal["state"] == "expired" \
		and rb.open_normal().size() == 60 and rb.required_progress().y == 40 and rb.tomorrow_items.size() == 3
	# 다음 날: 어제 공개한 품목이 오늘 품목, 새 일반 요청 30 (필수는 다시 안 와요)
	var tomorrow: Array = rb.tomorrow_items.duplicate()
	var n_before: int = rb.requests.size()
	f.day_cycle.settle()
	f.day_cycle.start_next_day()
	var day2: bool = rb.today_items == tomorrow and rb.requests.size() - n_before == 30
	# 저장
	var b := _new_factory()
	b.load_save(JSON.parse_string(JSON.stringify(f.to_save())))
	var saved: bool = b.requests.requests.size() == rb.requests.size() and b.requests.unsettled == rb.unsettled and b.requests.get_req(r["id"])["state"] == "done"
	_check("배달 요청: 1일차 필수 40 + 일반 30 · 품목·개수 · 출력·다시 출력(무효) · 포장기·출하대 판정 · 배송 중 → 완료 · 보상·미정산 · 18:00 소멸 · 다음 날 품목 · 저장",
		counts and rules and printed and reprinted and packer_ok and shelf_ok and shipping and done and reward_ok and night_ok and day2 and saved,
		"개수 %s(필수 %d·일반 %d) · 규칙 %s · 출력 %s · 다시 출력 %s · 포장기 %s · 출하대 %s · 배송 중 %s · 완료 %s · 보상식 %s · 소멸 %s · 다음 날 %s · 저장 %s" % [str(counts), required, normal, str(rules), str(printed), str(reprinted), str(packer_ok), str(shelf_ok), str(shipping), str(done), str(reward_ok), str(night_ok), str(day2), str(saved)])
	f.free()
	b.free()


func _test_floor_items() -> void:
	var f := _new_room_factory()
	var fl := f.floor_items
	fl.spawn("바위", 3, Vector2(20.5, 20.5), 0.0, false)
	fl.spawn("바위", 2, Vector2(20.7, 20.2), 0.0, false)   # 같은 칸 → 합쳐져요
	fl.spawn("바위", 1, Vector2(22.5, 20.5), 0.0, false)   # 다른 칸
	var merged := fl.drops.size() == 2 and _floor_count(f, "바위") == 6
	var inv := Inventory.new()
	var left := f.pickup_drop(fl.drops[0], inv)
	var picked := left == 0 and inv.count("바위") == 5 and fl.drops.size() == 1
	var full := Inventory.new()
	full.add("나사", Inventory.SLOTS * Inventory.STACK_ITEM)
	var stays := f.pickup_drop(fl.drops[0], full) == 1 and fl.drops.size() == 1
	# 바닥 아이템은 시뮬레이션에 영향 없음: 레일 위에 놓아도 레일은 비어 있어요
	var rail: Conveyor = f.place("레일 Mk1", Vector2i(25, 20), 0)
	fl.spawn("종이", 1, Vector2(25.5, 20.5), 0.0, false)
	_run(f, 2.0)
	var no_sim := rail.item == null and _floor_count(f, "종이") == 1
	_check("바닥 아이템: 같은 칸 합치기 · 줍기 · 가득이면 남음 · 레일이 끌고 가지 않음", merged and picked and stays and no_sim,
		"합치기 %s · 줍기 %s · 가득이면 남음 %s · 시뮬레이션 영향 없음 %s" % [str(merged), str(picked), str(stays), str(no_sim)])
	f.free()


func _slot_of(inv: Inventory, id: String) -> int:
	for i in Inventory.SLOTS:
		if inv.id_at(i) == id:
			return i
	return -1


func _floor_count(f: Factory, id: String) -> int:
	var n := 0
	for d in f.floor_items.drops:
		if d["id"] == id:
			n += int(d["n"])
	return n


func _test_demos() -> void:
	# 예시는 큰방(지형 + 지급 설비) 안에 깔려야 해요
	var plain := _new_factory()
	Demo.build(plain)
	var want := plain.buildings.size()
	plain.free()
	var f := _new_room_factory()
	f.room.build_given(f)
	var n0 := f.buildings.size()
	Demo.build(f)
	_check("예시 공장이 큰방 안에 전부 깔림", f.buildings.size() - n0 == want, "%d / %d개" % [f.buildings.size() - n0, want])
	var o := Demo.ORIGIN
	_run(f, DEMO_SEC)
	# A: 창고에 박스
	var st: StorageBlock = f.get_at(Vector2i(11, 0) + o)
	var boxes := 0
	for it in st.group.items:
		if it.id == "작은 택배 박스":
			boxes += 1
	_check("예시 A 종이→박스 → 창고", boxes > 0, "창고의 작은 택배 박스 %d개" % boxes)
	# B: 출하대 정상 배달
	var sh: Shelf = f.get_at(Vector2i(9, 13) + o)
	_check("예시 B 요청 포장 → 정상 배달", sh.shipped_ok > 0 and sh.shipped_ok == sh.shipped, "배달 %d · 정상 %d" % [sh.shipped, sh.shipped_ok])
	# C: 옆 소각기에는 장난감만, 앞 소각기에는 장난감 없음
	var side: VoidSink = f.get_at(Vector2i(23, 2) + o)
	var front: VoidSink = f.get_at(Vector2i(25, 0) + o)
	var toys: int = side.counts.get("장난감", 0)
	_check("예시 C 분류기 장난감만 옆으로", toys > 0 and toys == side.total and not front.counts.has("장난감") and front.total > 0, "옆 %d개(장난감 %d) · 앞 %d개(장난감 %d)" % [side.total, toys, front.total, int(front.counts.get("장난감", 0))])
	# D: 창고에 물 양동이만
	var ws: StorageBlock = f.get_at(Vector2i(21, 7) + o)
	var filled := 0
	for it in ws.group.items:
		if it.id == "물 양동이":
			filled += 1
	_check("예시 D 주입기 양동이 → 물 양동이", filled > 0 and filled == ws.group.items.size(), "창고 %d개 중 물 양동이 %d개" % [ws.group.items.size(), filled])
	f.free()


func _test_demo_factory() -> void:
	# 쓰레기 더미 공장: 크리에이티브 설비 없이 더미 → 택배 → 출하대
	var f := _new_factory()
	f.room = Room.new()
	f.clear_all()   # 첫날 요청이 들어와요
	f.room.build_fixed(f)
	f.room.build_given(f)
	var n0 := f.buildings.size()
	DemoFactory.build(f)
	var creative := 0
	for b in f.buildings:
		if str(b.def.get("cat", "")) == "크리에이티브":
			creative += 1
	_check("쓰레기 더미 공장: 크리에이티브 설비 없음", creative == 0 and f.buildings.size() - n0 > 300, "설비 %d개 · 크리에이티브 %d개" % [f.buildings.size() - n0, creative])
	var pc = f.requests._computer()
	var min_sat := 1.0
	for i in int(DEMO_FACTORY_SEC / Factory.DT):
		f.step(Factory.DT)
		# 플레이어처럼 컴퓨터 출력구가 비면 다음 요청서를 출력해요
		if i % 20 == 0 and pc.buffer.size() < 3:
			var nx = f.requests.next_waiting()
			if nx != null:
				f.requests.print_sheet(nx["id"])
		# 첫 틱은 발전기가 시동 연료를 막 넣는 중이라 빼요
		for net in f.power_nets:
			if i >= 20:
				min_sat = minf(min_sat, float(net["sat"]))
	var sh: Shelf = f.get_at(Vector2i(46, 19))
	_check("쓰레기 더미 공장: 요청 택배 → 출하대 정상 배달", sh.shipped_ok >= 3 and sh.shipped_ok == sh.shipped, "배달 %d · 정상 %d (%d초)" % [sh.shipped, sh.shipped_ok, int(DEMO_FACTORY_SEC)])
	_check("쓰레기 더미 공장: 전력 내내 100%", min_sat >= 1.0, "최저 충족률 %d%%" % int(min_sat * 100.0))
	var st: StorageBlock = f.get_at(Vector2i(9, 34))
	_check("쓰레기 더미 공장: 남는 물건은 큰 창고로 (아직 여유)", st.group.items.size() > 0 and st.group.items.size() < st.group.cap, "%d / %d" % [st.group.items.size(), st.group.cap])
	f.free()


func _src(f: Factory, p: Vector2i, r: int, id: String) -> InfiniteSource:
	var s: InfiniteSource = f.place("무한 공급기", p, r)
	s.item_id = id
	return s


func _test_logistics_rules() -> void:
	# 1) 이미 이어진 레일엔 옆에서 레일로 넣을 수 없어요 → 그 자리를 병합기로 바꾸면 합쳐져요
	var f := _new_factory()
	_src(f, Vector2i(0, 0), 0, "바위")
	for x in range(1, 6):
		f.place("레일 Mk1", Vector2i(x, 0), 0)
	var sink: VoidSink = f.place("소각기", Vector2i(6, 0), 0)
	_src(f, Vector2i(3, 2), 3, "나뭇가지")
	f.place("레일 Mk1", Vector2i(3, 1), 3)   # (3,0) 레일의 옆을 가리켜요
	_run(f, 10.0)
	var side_blocked: bool = not sink.counts.has("나뭇가지") and sink.counts.get("바위", 0) > 0
	f.remove_at(Vector2i(3, 0))
	f.place("병합기", Vector2i(3, 0), 0)
	_run(f, 10.0)
	var merged: bool = sink.counts.get("나뭇가지", 0) > 0
	# 꺾인 레일(뒤가 비고 옆 한쪽에서만 들어옴)은 그대로 이어져요
	_src(f, Vector2i(0, 5), 0, "장난감")
	f.place("레일 Mk1", Vector2i(1, 5), 0)
	f.place("레일 Mk1", Vector2i(2, 5), 1)
	f.place("레일 Mk1", Vector2i(2, 6), 1)
	var sink2: VoidSink = f.place("소각기", Vector2i(2, 7), 0)
	_run(f, 6.0)
	_check("레일: 이어진 레일 옆 끼워 넣기 막힘 · 병합기로 합치기 · 꺾인 레일은 그대로", side_blocked and merged and sink2.total > 0, "옆 막힘 %s · 병합기 %s · 꺾임 %d개" % [side_blocked, merged, sink2.total])
	f.free()
	# 2) 분배기: 출력 칸의 레일은 분배기에서 멀어지는(입구가 분배기를 보는) 방향이어야 받아요
	f = _new_factory()
	_src(f, Vector2i(0, 0), 0, "바위").per_sec = 4.0
	f.place("레일 Mk1", Vector2i(1, 0), 0)
	f.place("분배기", Vector2i(2, 0), 0)
	f.place("레일 Mk1", Vector2i(3, 0), 0)            # 앞: 맞는 방향
	var s_front: VoidSink = f.place("소각기", Vector2i(4, 0), 0)
	f.place("레일 Mk1", Vector2i(2, 1), 3)            # 아래: 분배기를 향해 거꾸로 → 못 받아요
	var s_wrong: VoidSink = f.place("소각기", Vector2i(2, 2), 0)
	f.place("레일 Mk1", Vector2i(2, -1), 3)           # 위: 분배기에서 멀어지는 방향 → 받아요
	var s_up: VoidSink = f.place("소각기", Vector2i(2, -2), 0)
	_run(f, 10.0)
	_check("분배기: 방향이 맞는 레일로만 나눠요", s_front.total > 0 and s_up.total > 0 and s_wrong.total == 0, "앞 %d · 위 %d · 거꾸로 %d" % [s_front.total, s_up.total, s_wrong.total])
	f.free()
	# 3) 레일 교차로: 가로·세로 줄이 서로 막지 않고 맞은편으로 곧게 지나가요
	f = _new_factory()
	_src(f, Vector2i(0, 2), 0, "바위").per_sec = 2.0
	f.place("레일 Mk1", Vector2i(1, 2), 0)
	f.place("레일 교차로", Vector2i(2, 2), 0)
	f.place("레일 Mk1", Vector2i(3, 2), 0)
	var s_h: VoidSink = f.place("소각기", Vector2i(4, 2), 0)
	_src(f, Vector2i(2, 0), 1, "나뭇가지").per_sec = 2.0
	f.place("레일 Mk1", Vector2i(2, 1), 1)
	f.place("레일 Mk1", Vector2i(2, 3), 1)
	var s_v: VoidSink = f.place("소각기", Vector2i(2, 4), 0)
	_run(f, 20.0)
	var only_h: bool = s_h.total > 0 and s_h.counts.get("바위", 0) == s_h.total
	var only_v: bool = s_v.total > 0 and s_v.counts.get("나뭇가지", 0) == s_v.total
	# 1분 레일(60개/분)을 거의 그대로 지나가요
	_check("레일 교차로: 가로·세로 줄이 엇갈려 곧게 지나감", only_h and only_v and s_h.total >= 15 and s_v.total >= 15, "가로 %d(바위만 %s) · 세로 %d(나뭇가지만 %s)" % [s_h.total, only_h, s_v.total, only_v])
	f.free()
	# 4) 상자형 분류기: 뒤에서만 받아요
	f = _new_factory()
	var so: Sorter = f.place("분류기", Vector2i(5, 5), 0)
	var back_ok: bool = so.try_insert(Item.new("바위"), Vector2i(4, 5))
	so.item = null
	var side_no: bool = not so.try_insert(Item.new("바위"), Vector2i(5, 4))
	_check("분류기(상자): 뒤에서만 받고 옆에선 안 받아요", back_ok and side_no, "뒤 %s · 옆 거부 %s" % [back_ok, side_no])
	f.free()
	# 5) 더미 출구: 방향이 틀리면 이유를 알려 주고, 맞으면 물건이 나와요
	f = _new_room_factory()
	var bad: ExitPort = f.place("출구", Vector2i(4, 15), 2)
	var good: ExitPort = f.place("출구", Vector2i(4, 25), 0)
	for x in range(5, 8):
		f.place("레일 Mk1", Vector2i(x, 25), 0)
	_run(f, 6.0)
	var out := 0
	for x in range(5, 8):
		if f.get_at(Vector2i(x, 25)).item != null:
			out += 1
	_check("더미 출구: 거꾸로 놓으면 '뒤에 꺼낼 곳이 없어요', 바로 놓으면 나와요", bad.status.begins_with("뒤에 꺼낼 곳") and bad.item == null and good.item != null and out > 0, "거꾸로 '%s' · 바로 놓은 줄 물건 %d" % [bad.status, out])
	f.free()


func _test_hand_bench() -> void:
	# 작업대: 지급(철거 가능) · 박스 → 요청서 → 필요한 물건만 → 포장 → 출하대가 받는 택배 / 판매용 / 포장기 봉하기 / 손 레시피
	var f := _new_factory()
	f.room = Room.new()
	f.clear_all()
	f.room.build_fixed(f)
	f.room.build_given(f)
	var bench: HandBench = f.get_at(Room.WORKBENCH_RECT.position)
	var mats: Array = DB.build_materials("작업대")
	var given_ok: bool = bench != null and not bench.given and f.can_deconstruct(bench) and str(mats) == str([["나무 판자", 4], ["나사", 4]])
	var inv := Inventory.new()
	f.requests.player_inv = inv
	f.requests.print_to = "inventory"
	var r: Dictionary = f.requests.requests[0]
	f.requests.print_sheet(r["id"])
	var sheet: Item = inv.item_at(0)
	var want: Dictionary = r["items"]
	var first: String = want.keys()[0]
	var not_before: bool = not bench.wants_item(first)                  # 박스·요청서 전엔 못 담아요
	var placed := bench.place_box(Item.new("작은 택배 박스"))
	var attached := bench.attach(sheet)
	var stranger := "가전" if not want.has("가전") else "쓰레기"
	var rejects_other: bool = not bench.wants_item(stranger) and not bench.add_item(stranger)
	var sealed_early: bool = bench.can_seal()
	for n in want:
		for k in int(want[n]):
			bench.add_item(n)
	var no_more: bool = not bench.wants_item(first)                     # 다 찬 물건은 더 못 담아요
	var sealed := bench.seal()
	var parcel := bench.take_result()
	var why: String = f.requests.check_parcel(parcel)
	var sh: Shelf = f.get_at(Vector2i(46, 19))
	var on_shelf := sh.try_insert(parcel, Vector2i(45, 19))
	_check("작업대 손 포장: 박스 → 요청서 → 필요한 물건만 → 포장 → 출하대가 받아요", given_ok and not_before and placed and attached and rejects_other and not sealed_early and no_more and sealed and parcel.id == "택배" and why == "" and on_shelf,
		"지급·철거 %s · 순서 %s · 엉뚱한 물건 거절 %s · 덜 찬 포장 막힘 %s · 다 참 %s · 택배 %s · 출하대 '%s' %s" % [given_ok, not_before and placed and attached, rejects_other, not sealed_early, no_more, parcel.id, why, on_shelf])
	# 판매용: 요청서 없이 같은 온전한 물건 4개 (다른 물건은 못 섞어요)
	bench.place_box(Item.new("작은 택배 박스"))
	var raw_no: bool = not bench.wants_item("장난감")                    # 온전하지 않은 물건은 판매용이 안 돼요
	bench.add_item("온전한 장난감")
	var mix_no: bool = not bench.wants_item("온전한 옷")
	for k in 3:
		bench.add_item("온전한 장난감")
	var sale_sec := bench.seal_sec()
	bench.seal()
	var sale: Item = bench.take_result()
	_check("작업대 판매용 포장: 같은 온전한 물건 4개 → 판매용 (섞기·원재료 불가, 20초)", raw_no and mix_no and sale != null and sale.id == "판매용 장난감" and is_equal_approx(sale_sec, 20.0), "원재료 거절 %s · 섞기 거절 %s · 결과 %s · %d초" % [raw_no, mix_no, sale.id if sale != null else "없음", int(sale_sec)])
	# 손으로 다 담은 박스 → 2등급 포장기는 봉하기만
	var r2: Dictionary = f.requests.requests[1]
	f.requests.print_sheet(r2["id"])
	var sheet2: Item = null
	for i in Inventory.SLOTS:
		var it: Item = inv.item_at(i)
		if it != null and it.has_request() and int(it.request["id"]) == int(r2["id"]):
			sheet2 = it
	bench.place_box(Item.new("작은 택배 박스"))
	bench.attach(sheet2)
	for n in r2["items"]:
		for k in int(r2["items"][n]):
			bench.add_item(n)
	var filled: Item = bench.take_box()
	var pk: Packer = f.place("포장기", Vector2i(20, 20), 0)
	var half := Item.new("작은 택배 박스")
	half.request = filled.request.duplicate(true)
	_check("포장기: 손으로 다 담은 박스는 받고, 덜 찬 박스는 안 받아요 (기존 규칙)", pk.try_insert(filled, Vector2i(19, 20)) and not pk.try_insert(half, Vector2i(19, 20)), "다 담은 박스 받음 · 빈 요청 박스 거절")
	# 손 레시피 (부록 C-3 임시값): 설비 시간 × 4, 테이프 16초, 쇠파이프
	var tape_t := -1.0
	var pipe := false
	for hr in DB.hand_recipes:
		if hr["out"].has("박스 테이프"):
			tape_t = hr["t"]
		if hr["out"].has("쇠파이프"):
			pipe = true
	_check("손 제작 레시피: 테이프 16초 · 쇠파이프 · 설비 시간 × 4", is_equal_approx(tape_t, 16.0) and pipe and DB.hand_recipes.size() >= 10, "테이프 %.0f초 · 쇠파이프 %s · %d개" % [tape_t, pipe, DB.hand_recipes.size()])
	# 설비 제작대 손으로 돌리기: 전력 없이 한 번
	var wb: Machine = f.place("설비 제작대", Vector2i(20, 30), 0)
	for rr in wb.available_recipes():
		if rr["out"].has("[설비] 작업대"):
			wb.set_recipe(rr)
	var before: String = wb.can_hand_cycle()
	f.player_insert(wb, "나무 판자", 4)
	f.player_insert(wb, "나사", 4)
	var ok := wb.hand_cycle()
	_check("설비 제작대 손으로 돌리기: 재료를 쓰고 결과물 (전력 없이)", before != "" and ok and wb.outputs.get("[설비] 작업대", 0) == 1 and wb.power_mult() == 0.0, "재료 전 '%s' · 만듦 %s" % [before, ok])
	f.free()


func _next_day(f: Factory) -> void:
	f.day_cycle.settle()
	f.day_cycle.start_next_day()


func _test_staff_roster() -> void:
	# 직원 명부: 지원자 · 고용비 · 인원 제한 · 18:00 퇴근 · 밤 수당 · 결근 · 떠남 · 밤 고용 · 해고 · 저장
	var f := _new_factory()
	f.room = Room.new()
	f.clear_all()
	var st: StaffRoster = f.staff
	var kinds := {}
	for a in st.applicants:
		kinds[a["kind"]] = int(kinds.get(a["kind"], 0)) + 1
	var apps_ok: bool = kinds.size() == st.open_kinds().size() and st.open_kinds().has("초보 배달 아르바이트") and not st.open_kinds().has("배달 아르바이트") \
		and kinds.values().all(func(n) -> bool: return n >= 2 and n <= 3) and not st.coming_soon().is_empty()
	var log := {"arrived": [], "left": 0, "quit": [], "fired": []}
	st.arrived.connect(func(e) -> void: log["arrived"].append(e["id"]))
	st.left_work.connect(func() -> void: log["left"] += 1)
	st.quit.connect(func(e) -> void: log["quit"].append(e["id"]))
	st.fired.connect(func(e) -> void: log["fired"].append(e["id"]))
	# 1일차 낮: 초보 배달 2명 고용 → 바로 출근, 3번째는 인원 꽉 참
	var couriers: Array = st.applicants.filter(func(a) -> bool: return a["kind"] == "초보 배달 아르바이트")
	var money0: int = f.wallet.money
	var cost: int = int(couriers[0]["hire"]) + int(couriers[1]["hire"])
	var r1 := st.hire(int(couriers[0]["id"]))
	var r2 := st.hire(int(couriers[1]["id"]))
	var third: Dictionary = st.applicants[0]
	var full_reason := st.hire_reason(third)
	var hired_ok: bool = r1 == "" and r2 == "" and f.wallet.money == money0 - cost and st.count() == 2 and log["arrived"].size() == 2 and full_reason.begins_with("고용 가능 인원")
	var a_id: int = int(st.staff[0]["id"])
	var b_id: int = int(st.staff[1]["id"])
	# 낮엔 수당을 못 줘요
	var day_pay := st.pay(a_id)
	# 18:00: 모두 퇴근, A만 수당
	f.day_cycle.start_night()
	var owed: int = st.owed_total()
	var m1: int = f.wallet.money
	var pay_ok := st.pay(a_id) == "" and f.wallet.money == m1 - st.wage_of(st.get_entry(a_id)) and st.pay(a_id) != ""
	var night_ok: bool = log["left"] == 1 and st.staff.all(func(e) -> bool: return e["status"] == "off") and owed == st.wage_of(st.staff[0]) * 2 and day_pay != ""
	# 2일차: A 출근 · B 결근(1번 못 받음)
	log["arrived"].clear()
	_next_day(f)
	var a: Dictionary = st.get_entry(a_id)
	var b: Dictionary = st.get_entry(b_id)
	var day2_ok: bool = a["status"] == "work" and b["status"] == "absent" and int(b["unpaid"]) == 1 and log["arrived"] == [a_id]
	# 2일차 밤 아무도 안 줌 → 3일차: B는 떠나고(2번 연속), A는 결근
	f.day_cycle.start_night()
	_next_day(f)
	var day3_ok: bool = st.get_entry(b_id) == null and log["quit"] == [b_id] and st.get_entry(a_id)["status"] == "absent"
	# 밤 고용 → 다음 날 수당 없이 출근 · 해고
	f.day_cycle.start_night()
	f.wallet.add(100000, "테스트")
	var night_app = null
	for x in st.applicants:
		if st.hire_reason(x) == "":
			night_app = x
			break
	var nh := st.hire(int(night_app["id"]))
	var nid: int = int(night_app["id"])
	var fresh_ok: bool = nh == "" and st.get_entry(nid)["status"] == "off" and not st.owes(st.get_entry(nid))
	st.pay(a_id)
	_next_day(f)
	var next_ok: bool = st.get_entry(nid)["status"] == "work" and st.get_entry(a_id)["status"] == "work"
	# 저장 → 불러오기
	var saved: Dictionary = st.to_save()
	var g := _new_factory()
	g.room = Room.new()
	g.clear_all()
	g.staff.load_save(saved)
	var save_ok: bool = g.staff.staff.size() == st.staff.size() and g.staff.get_entry(nid)["name"] == st.get_entry(nid)["name"]
	g.free()
	st.fire(nid)
	var fire_ok: bool = st.get_entry(nid) == null and log["fired"] == [nid]
	_check("직원 명부: 지원자(열린 종류 2~3명) · 고용비·인원 제한 · 18:00 퇴근 · 밤 수당 · 결근 · 2번 연속이면 떠남 · 밤 고용 · 해고 · 저장",
		apps_ok and hired_ok and night_ok and pay_ok and day2_ok and day3_ok and fresh_ok and next_ok and save_ok and fire_ok,
		"지원자 %s %s · 고용 %s('%s') · 밤 %s · 수당 %s · 2일 %s · 3일 %s · 밤 고용 %s · 다음 날 %s · 저장 %s · 해고 %s" % [apps_ok, str(kinds), hired_ok, full_reason, night_ok, pay_ok, day2_ok, day3_ok, fresh_ok, next_ok, save_ok, fire_ok])
	f.free()


func _test_save_roundtrip() -> void:
	var a := _new_room_factory()
	a.room.build_given(a)
	Demo.build(a)
	var so: Sorter = a.get_at(Vector2i(23, 0) + Demo.ORIGIN)
	so.mode = "inverse"
	a.floor_items.spawn("바위", 4, Vector2(30.5, 30.5), 0.0, false)
	var box := Item.new("작은 택배 박스")
	box.request = {"items": {"장난감": 2}, "fragile": false, "gift": false}
	a.floor_items.spawn(box, 1, Vector2(31.5, 30.5), 0.0, false)
	var text := JSON.stringify(a.to_save())
	var b := _new_factory()
	b.room = Room.new()
	var parsed = JSON.parse_string(text)
	var ok: bool = b.load_save(parsed)
	var same: bool = ok and JSON.stringify(b.to_save()) == text
	var floor_ok := b.floor_items.drops.size() == 2 and b.floor_items.drops[1]["item"] != null and int(b.floor_items.drops[1]["item"].request["items"]["장난감"]) == 2
	# 인벤토리 저장
	var inv := Inventory.new()
	inv.add("[설비] 레일 Mk1", 130)
	inv.add(box, 1)
	var inv2 := Inventory.new()
	inv2.load_save(JSON.parse_string(JSON.stringify(inv.to_save())))
	var inv_ok := JSON.stringify(inv2.to_save()) == JSON.stringify(inv.to_save()) and inv2.count("[설비] 레일 Mk1") == 130
	_check("저장 → 불러오기 그대로 (바닥 아이템·인벤토리 포함)", same and floor_ok and inv_ok, "설비 %d / %d · 전선 %d / %d · 파이프 %d / %d · 바닥 %s · 인벤토리 %s" % [b.buildings.size(), a.buildings.size(), b.wires.size(), a.wires.size(), b.pipes.size(), a.pipes.size(), str(floor_ok), str(inv_ok)])
	a.free()
	b.free()
