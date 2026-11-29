extends Node
## 플레이어 테스트: 실제 main 씬에서 물리 프레임을 돌려 이동·충돌·상호작용을 확인해요.
## 실행: godot --headless --path . res://tests/player_test.tscn
## (저장 파일은 건드리지 않고, 시작할 때 큰방을 새로 깔아요)

const TILE := 32.0
const PHYS_FPS := 60.0
const WATCHDOG_SEC := 420.0
const TEST_SAVE := "user://player_test_save.json"   # 진짜 저장 파일은 건드리지 않아요
const FloatJoystick := preload("res://scripts/view/float_joystick.gd")

var _fails := 0
var main
var player
var f: Factory


func _ready() -> void:
	get_tree().create_timer(WATCHDOG_SEC).timeout.connect(func() -> void: get_tree().quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(3)
	main.new_room(false)
	main.set_process(false)   # 키보드·조이스틱 입력 대신 테스트가 move_input을 직접 넣어요
	main.save_path = TEST_SAVE
	player = main.player
	f = main.factory
	player.inventory.clear()
	print("=== 플레이어 테스트 ===")
	await _test_speed()
	await _test_collision()
	await _test_rummage_insert_take()
	await _test_info_window()
	await _test_deconstruct()
	await _test_attack()
	await _test_drop_pickup()
	await _test_build()
	await _test_edit_modes()
	await _test_range_select()
	await _test_feel()
	await _test_day_hud()
	await _test_hud15()
	await _test_mobile_ui()
	_test_exit_autorot()
	await _test_hand_pack_flow()
	await _test_staff_day()
	await _test_computer()
	await _test_request_flow()
	await _test_workers()
	await _test_repair_worker()
	await _test_courier3()
	await _test_rail_plan()
	await _test_courier_minute()
	await _test_save_load()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	print("=== 결과: %s (실패 %d) ===" % ["통과" if _fails == 0 else "실패", _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _check(label: String, ok: bool, detail: String) -> void:
	print("[%s] %s — %s" % ["통과" if ok else "실패", label, detail])
	if not ok:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _put(cell: Vector2) -> void:
	player.position = cell * TILE
	player.velocity = Vector2.ZERO
	player.move_input = Vector2.ZERO
	player.run = false
	await _frames(2)


func _walk(dir: Vector2, sec: float, run := false) -> void:
	player.move_input = dir
	player.run = run
	await _frames(int(sec * PHYS_FPS))
	player.move_input = Vector2.ZERO
	player.run = false
	await _frames(int(0.2 * PHYS_FPS))


func _test_speed() -> void:
	await _put(Vector2(20.5, 30.5))
	var x0: float = player.position.x
	await _walk(Vector2.RIGHT, 1.0)
	var walk: float = (player.position.x - x0) / TILE
	await _put(Vector2(20.5, 32.5))
	x0 = player.position.x
	await _walk(Vector2.RIGHT, 1.0, true)
	var run: float = (player.position.x - x0) / TILE
	await _put(Vector2(20.5, 30.5))
	var p0: Vector2 = player.position
	await _walk(Vector2(1, 1).normalized(), 1.0)
	var diag: float = (player.position - p0).length() / TILE
	# 가속·감속(0.08초)만큼 조금 덜·더 가요
	_check("이동: 걷기 2칸/초 · 달리기 3칸/초 · 대각선 보정", absf(walk - 2.0) < 0.15 and absf(run - 3.0) < 0.2 and absf(diag - 2.0) < 0.15,
		"걷기 %.2f · 달리기 %.2f · 대각선 %.2f칸" % [walk, run, diag])


func _test_collision() -> void:
	# 설비에 막혀요
	var m = f.place("분해기", Vector2i(24, 30), 0)
	await _put(Vector2(21.5, 31.0))
	await _walk(Vector2.RIGHT, 2.0)
	var stop_x: float = player.position.x / TILE
	var blocked: bool = stop_x < 24.0
	# 레일 위는 걸어 다녀요
	for x in range(22, 28):
		f.place("레일 Mk1", Vector2i(x, 34), 0)
	await _put(Vector2(21.5, 34.5))
	await _walk(Vector2.RIGHT, 2.5)
	var over_rail: bool = player.position.x / TILE > 25.5
	# 벽에 막혀요
	await _put(Vector2(30.5, 2.5))
	await _walk(Vector2.UP, 3.0)
	var wall_ok: bool = player.position.y > 0.0
	_check("충돌: 설비·벽은 막히고 레일 위는 걸어감", blocked and over_rail and wall_ok,
		"설비 앞에서 멈춤 x=%.2f(설비 24) · 레일 건넘 %s · 벽 앞 y=%.2f" % [stop_x, str(over_rail), player.position.y / TILE])
	f.remove_at(m.pos)
	for x in range(22, 28):
		f.remove_at(Vector2i(x, 34))


func _test_rummage_insert_take() -> void:
	# 쓰레기 더미 오른쪽에 서서 왼쪽을 보고 탭 → 3초 뒤 가방에
	await _put(Vector2(5.0, 12.5))
	await _walk(Vector2.LEFT, 0.1)
	var t = player.target
	player.action_press()
	await _frames(2)
	player.action_release()
	var busy: bool = player.action == "rummage"
	await _frames(int(3.3 * PHYS_FPS))
	var got: int = player.inventory.total()
	_check("더미 뒤지기: 탭 → 3초 → 3~5개", t is ItemPile and busy and got >= 3 and got <= 5,
		"대상 %s · 뒤지는 중 %s · 가방 %d개" % [t.name if t != null else "없음", str(busy), got])


func _hud():
	return main.hud


func _test_info_window() -> void:
	# 3칸 안 분해기를 탭 → 정보창 + 인벤토리(주고받기)가 함께 열려요
	var hud = _hud()
	player.inventory.clear()
	player.inventory.add("나뭇가지", 10)
	player.inventory.add("종이", 3)
	var m = f.place("분해기", Vector2i(10, 20), 0)
	for r in m.available_recipes():
		if r["out"].has("종이") and r["in"].has("나뭇가지"):
			m.set_recipe(r)
	await _put(Vector2(8.5, 21.0))
	await _walk(Vector2.RIGHT, 0.05)
	player.action_press()
	await _frames(2)
	player.action_release()
	await _frames(2)
	var opened: bool = hud.info_open() and hud.info.building == m and hud.inventory_panel.visible and hud.inventory_panel.transfer == hud.info
	var hidden: bool = not hud.bottom_box.visible and not hud.action_btn.visible
	# 넣을 수 없는 아이템은 흐리게
	var twig_slot: int = hud.inventory_panel.slot_of("나뭇가지")
	var paper_slot: int = hud.inventory_panel.slot_of("종이")
	var dim_ok: bool = hud.inventory_panel.slot_node(paper_slot).dim and not hud.inventory_panel.slot_node(twig_slot).dim
	# 인벤토리 탭 = 1개, 꾹 = 넣을 수 있는 만큼
	hud.info.give(twig_slot, "one")
	var one: bool = int(m.inputs.get("나뭇가지", 0)) == 1 and player.inventory.count("나뭇가지") == 9
	hud.info.give(twig_slot, "all")
	var cap: int = m.input_cap("나뭇가지")
	var all_ok: bool = int(m.inputs.get("나뭇가지", 0)) == cap and player.inventory.count("나뭇가지") == 10 - cap
	# 종이를 꺼내요 (분해기가 돌아 종이가 나올 때까지 기다리지 않고 출력 칸을 채워 둬요)
	m.outputs["종이"] = 4
	await _frames(int(0.2 * PHYS_FPS))
	var out_i := -1
	var slots: Array = m.get_slots()
	for i in slots.size():
		if slots[i]["kind"] == "out":
			out_i = i
	hud.info.take(out_i, "one")
	var took_one: bool = player.inventory.count("종이") == 4
	hud.info.take(out_i, "all")
	var took_all: bool = player.inventory.count("종이") == 7 and int(m.outputs["종이"]) == 0
	_check("정보창: 탭 → 두 창 · 흐림 · 탭 1개/꾹 전부 넣기 · 종이 꺼내기", opened and hidden and dim_ok and one and all_ok and took_one and took_all,
		"열림 %s · HUD 숨김 %s · 흐림 %s · 1개 %s · 전부 %s · 꺼냄 1 %s · 전부 %s" % [str(opened), str(hidden), str(dim_ok), str(one), str(all_ok), str(took_one), str(took_all)])
	# 바깥 탭으로 닫기 → HUD 돌아와요
	hud._on_backdrop_input(_press_event())
	await _frames(2)
	var closed: bool = not hud.info_open() and not hud.inventory_panel.visible and hud.bottom_box.visible
	# 3칸 밖 설비 탭 → 안 열리고 테두리만 깜빡
	await _put(Vector2(20.5, 21.0))
	main._tap(main.get_viewport().get_canvas_transform() * ((Vector2(m.pos) + Vector2(1, 1)) * TILE))
	await _frames(2)
	var far_ok: bool = not hud.info_open() and player.blink_target == m
	# 들고 꾹 = 빠른 넣기 (정보창 없이)
	await _put(Vector2(8.5, 21.0))
	await _walk(Vector2.RIGHT, 0.05)
	m.inputs["나뭇가지"] = 0
	player.hotbar = -1
	for i in Inventory.HOTBAR:
		if player.inventory.id_at(i) == "나뭇가지":
			player.select_hotbar(i)
	player.action_press()
	await _frames(int(0.5 * PHYS_FPS))
	player.action_release()
	await _frames(2)
	var quick: bool = int(m.inputs.get("나뭇가지", 0)) == cap and not hud.info_open()
	_check("정보창 닫기 · 3칸 밖은 깜빡임만 · 들고 꾹 = 빠른 넣기", closed and far_ok and quick,
		"바깥 탭 닫힘 %s · 멀면 안 열림 %s · 빠른 넣기 %s" % [str(closed), str(far_ok), str(quick)])
	player.hotbar = -1
	_info_machine = m


var _info_machine = null


func _press_event() -> InputEvent:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	return e


func _test_deconstruct() -> void:
	# 정보창의 [철거(꾹)] → 재료와 내용물이 바닥에 쏟아져요
	var hud = _hud()
	var m = _info_machine
	var drops0: int = f.floor_items.drops.size()
	hud.open_info(m)
	await _frames(2)
	hud.info._on_deconstruct()
	await _frames(2)
	var gone: bool = not f.buildings.has(m) and not hud.info_open()
	var mats := 0
	for d in f.floor_items.drops:
		if d["id"] == "나무 판자":
			mats += int(d["n"])
	# 지급 설비는 철거 버튼이 회색
	var pc = f.get_at(Room.GIVEN[0]["pos"])
	hud.open_info(pc)
	await _frames(2)
	var grey: bool = hud.info._decon_btn.disabled
	hud.close_info()
	_check("철거: 정보창 버튼 → 재료·내용물이 바닥에 · 지급 설비는 회색", gone and mats > 0 and f.floor_items.drops.size() > drops0 and grey,
		"철거됨 %s · 나무 판자 %d · 바닥 무더기 %d→%d · 지급 설비 회색 %s" % [str(gone), mats, drops0, f.floor_items.drops.size(), str(grey)])


func _test_attack() -> void:
	await _put(Vector2(25.5, 25.5))
	await _frames(2)
	var no_target: bool = player.target == null
	player.action_press()
	await _frames(int(0.45 * PHYS_FPS))
	var swinging: bool = player.action == "attack" and player.hitbox.monitoring
	player.action_release()
	await _frames(int(0.5 * PHYS_FPS))
	_check("공격: 맨손 꾹 → 휘두르기 + 판정 상자", no_target and swinging and player.action == "" and player.hp == 100,
		"대상 없음 %s · 휘두르는 중 %s · HP %d" % [str(no_target), str(swinging), player.hp])


func _floor_count(id: String) -> int:
	var n := 0
	for d in f.floor_items.drops:
		if d["id"] == id:
			n += int(d["n"])
	return n


func _test_drop_pickup() -> void:
	player.inventory.clear()
	player.inventory.add("바위", 10)
	await _put(Vector2(20.5, 25.5))
	await _walk(Vector2.RIGHT, 0.05)
	player.drop_slot(0)
	await _frames(int(0.5 * PHYS_FPS))
	var on_floor: bool = _floor_count("바위") == 10 and player.inventory.count("바위") == 0
	# 멀어졌다가 다시 다가가면 끌려와 주워져요
	await _walk(Vector2.LEFT, 1.0)
	await _walk(Vector2.RIGHT, 1.8)   # 버린 자리(앞 1.4칸 ± 흩어짐)를 지나가요
	await _frames(int(0.5 * PHYS_FPS))
	var repicked: bool = player.inventory.count("바위") == 10 and _floor_count("바위") == 0
	# 가방이 가득이면 그대로 남아요
	player.inventory.add("나사", Inventory.SLOTS * Inventory.STACK_ITEM)
	f.floor_items.spawn("종이", 2, player.position / TILE, 0.0, false)
	await _frames(int(1.0 * PHYS_FPS))
	var stays: bool = _floor_count("종이") == 2
	_check("버리기·다시 줍기: 앞에 버림 → 다가가면 끌려와 주움 · 가득이면 남음", on_floor and repicked and stays,
		"바닥에 %s · 다시 주움 %s · 가득이면 남음 %s" % [str(on_floor), str(repicked), str(stays)])
	player.inventory.clear()


func _test_save_load() -> void:
	player.inventory.clear()
	player.inventory.add("[설비] 레일 Mk1", 130)
	player.inventory.add("나무 판자", 20)
	player.select_hotbar(1)
	f.floor_items.spawn("바위", 3, Vector2(30.5, 30.5), 0.0, false)
	await _put(Vector2(33.5, 31.5))
	var drops_before: int = f.floor_items.drops.size()
	# 레일 위 물건 · 직원(밖에서 배달 중 + 정비 구역) · 시계
	var rail = f.place("레일 Mk1", Vector2i(30, 33), 0)
	var box := Item.new("작은 택배 박스")
	box.contents = ["종이"]
	rail.item = box
	var cw = main.workers.hire("배달 아르바이트")
	cw.carried = [Item.new("택배"), Item.new("택배")]
	cw.state = cw.S.OUTSIDE
	cw.visible = false
	cw.outside_t = 20.0
	var cw_title: String = cw.title
	var rw = main.workers.hire("초보 정비 아르바이트")
	rw.zone = Rect2i(5, 6, 7, 8)
	rw.today = 3
	f.sim_time = 600.0
	main._autosave_t = main.AUTOSAVE_SEC - 0.01
	main.set_process(true)   # 1분 자동 저장이 도는지
	await _frames(2)
	main.set_process(false)
	var autosaved: bool = main._autosave_t < 1.0 and FileAccess.file_exists(TEST_SAVE)
	main.save_game()
	# 다 지우고 불러오기
	main.new_room(false)
	player.inventory.clear()
	player.select_hotbar(1)
	main.load_game()
	await _frames(2)
	var inv_ok: bool = player.inventory.count("[설비] 레일 Mk1") == 130 and player.inventory.count("나무 판자") == 20 and player.hotbar == 1
	var floor_ok: bool = f.floor_items.drops.size() == drops_before and _floor_count("바위") >= 3
	var pos_ok: bool = (player.position / TILE).distance_to(Vector2(33.5, 31.5)) < 0.1
	var r2 = f.get_at(Vector2i(30, 33))
	var rail_ok: bool = r2 != null and r2.item != null and r2.item.id == "작은 택배 박스" and r2.item.contents == ["종이"]
	var ws: Array = main.workers.workers
	var workers_ok: bool = ws.size() == 2 and ws[0].title == cw_title and ws[0].state == ws[0].S.OUTSIDE and not ws[0].visible \
		and ws[0].carried.size() == 2 and ws[1].zone == Rect2i(5, 6, 7, 8) and ws[1].today == 3 and f.courier_count == 1
	var clock_ok: bool = GameClock.text(f.sim_time) == GameClock.text(600.0)
	_check("저장 → 불러오기: 인벤토리·핫바·바닥 아이템·위치·레일 위 물건·직원·시계 · 1분 자동 저장", inv_ok and floor_ok and pos_ok and rail_ok and workers_ok and clock_ok and autosaved,
		"인벤토리 %s · 바닥 %s · 위치 %s · 레일 물건 %s · 직원 %s · 시계 %s · 자동 저장 %s" % [str(inv_ok), str(floor_ok), str(pos_ok), str(rail_ok), str(workers_ok), str(clock_ok), str(autosaved)])
	_clear_workers()


func _hold_build() -> void:
	## 상호작용 버튼 꾹 → 설치 모드 (설비 아이템을 든 상태)
	player.action_press()
	await _frames(int(0.5 * PHYS_FPS))


func _release_build(cancel := false) -> void:
	main.build.release(cancel)
	player.action_release()
	await _frames(3)


func _select(id: String) -> void:
	player.hotbar = -1
	for i in Inventory.HOTBAR:
		if player.inventory.id_at(i) == id:
			player.select_hotbar(i)
			return


func _test_build() -> void:
	var b = main.build
	player.inventory.clear()
	player.inventory.add("[설비] 분해기", 2)
	_select("[설비] 분해기")
	await _put(Vector2(20.5, 30.5))
	await _walk(Vector2.RIGHT, 0.05)
	# 꾹 → 설치 모드, 오른쪽으로 2칸만큼 끌기 → 미리보기가 앞 2칸 + 2칸
	await _hold_build()
	var started: bool = b.active
	b.drag(Vector2(b.DRAG_PX_PER_CELL * 2, 0))
	await _frames(2)
	var aim: Vector2i = b.aim
	var aim_ok: bool = aim == player.cell() + Vector2i(b.AHEAD + 2, 0)
	var ghost_ok: bool = main.view.ghost.get("ok", false)
	await _release_build()
	var built: bool = f.get_at(aim) != null and f.get_at(aim).name == "분해기" and player.inventory.count("[설비] 분해기") == 1
	# 취소: 버튼 가운데로 되돌아와 떼기
	var count0: int = f.buildings.size()
	await _hold_build()
	b.drag(Vector2(0, b.DRAG_PX_PER_CELL * 2))
	await _frames(2)
	await _release_build(true)
	var cancelled: bool = f.buildings.size() == count0 and player.inventory.count("[설비] 분해기") == 1
	# 막힘: 벽 쪽
	await _put(Vector2(30.5, 1.5))
	await _walk(Vector2.UP, 0.05)
	await _hold_build()
	await _frames(2)
	var wall_reason: String = main.view.ghost.get("reason", "")
	await _release_build()
	var wall_ok: bool = wall_reason == "벽" and player.inventory.count("[설비] 분해기") == 1
	# 거리: 8칸 넘게 끌면 빨강
	await _hold_build()
	b.drag(Vector2(b.DRAG_PX_PER_CELL * 12, b.DRAG_PX_PER_CELL * 10))
	await _frames(2)
	var far_reason: String = main.view.ghost.get("reason", "")
	await _release_build(true)
	_check("설치: 꾹 → 끌어서 조준 → 떼면 설치(1개 차감) · 취소 · 벽·거리는 빨강", started and aim_ok and ghost_ok and built and cancelled and wall_ok and far_reason == "거리",
		"설치 모드 %s · 조준 %s · 초록 %s · 설치 %s · 취소 %s · 벽 '%s' · 거리 '%s'" % [str(started), str(aim_ok), str(ghost_ok), str(built), str(cancelled), wall_reason, far_reason])
	# 레일 두 점: A (20,25) → B (24,27) = ㄱ자 7칸
	player.inventory.clear()
	player.inventory.add("[설비] 레일 Mk1", 30)
	_select("[설비] 레일 Mk1")
	await _put(Vector2(22.5, 24.0))
	var a := Vector2i(20, 25)
	var bb := Vector2i(24, 27)
	await _hold_build()
	b._world_aim = a
	await _frames(2)
	await _release_build()
	var anchored: bool = b.anchor == a and f.get_at(a) != null
	await _hold_build()
	b._world_aim = bb
	await _frames(2)
	var path_n: int = main.view.ghost.get("cells", []).size()
	await _release_build()
	var corner = f.get_at(Vector2i(24, 25))
	var rails_ok: bool = path_n == 7 and f.get_at(a).rot == 0 and corner != null and corner.rot == 1 and f.get_at(bb) != null and f.get_at(bb).rot == 1
	var used: int = 30 - player.inventory.count("[설비] 레일 Mk1")
	var chained: bool = b.anchor == bb
	# 개수 부족: 2개만 남기고 5칸 더 → 빨강 + 'N개 필요 / M개 있음'
	player.inventory.remove("[설비] 레일 Mk1", player.inventory.count("[설비] 레일 Mk1") - 2)
	await _hold_build()
	b._world_aim = bb + Vector2i(5, 0)
	await _frames(2)
	var short_reason: String = main.view.ghost.get("reason", "")
	await _release_build()
	var not_placed: bool = f.get_at(bb + Vector2i(5, 0)) == null and player.inventory.count("[설비] 레일 Mk1") == 2
	# B = A: 그 칸만, A 고정 해제
	await _hold_build()
	b._world_aim = bb
	await _frames(2)
	await _release_build()
	var released: bool = b.anchor == null
	_check("레일 두 점: A → B ㄱ자 · 방향 자동 · 이어 깔기 · 개수 부족 빨강 · B=A면 고정 해제",
		anchored and rails_ok and used == 7 and chained and short_reason.find("필요") >= 0 and not_placed and released,
		"A 고정 %s · 경로 %d칸 · 방향 %s · 쓴 레일 %d · B가 새 A %s · 부족 '%s' · 안 깔림 %s · 해제 %s" % [str(anchored), path_n, str(rails_ok), used, str(chained), short_reason, str(not_placed), str(released)])
	player.hotbar = -1


# ---------- 9단계: 이동·철거 모드 · 범위 선택 (진짜 터치 이벤트를 main에 넣어요) ----------

func _look() -> void:
	## main._process를 꺼 둬서 카메라를 직접 플레이어에게
	main.cam.position = player.position
	await _frames(2)


func _sp(cell: Vector2) -> Vector2:
	return main.get_viewport().get_canvas_transform() * (cell * TILE)


func _touch(i: int, cell: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = _sp(cell)
	e.pressed = down
	main._on_touch(e)


func _drag_to(i: int, cell: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = _sp(cell)
	main._on_drag(e)


func _hold_at(cell: Vector2, sec: float) -> void:
	_touch(0, cell, true)
	await _frames(int(sec * PHYS_FPS))


func _twig_machine():
	var m = f.place("분해기", Vector2i(23, 30), 0)
	for r in m.available_recipes():
		if r["out"].has("종이") and r["in"].has("나뭇가지"):
			m.set_recipe(r)
	return m


func _test_edit_modes() -> void:
	main.new_room(false)
	var ed = main.edit
	await _put(Vector2(21.5, 30.5))
	await _look()
	# 철거 모드: 탭 = 안내만 · 중간에 떼면 취소 · 0.6초 다 차면 재료·내용물이 그 자리에
	var m = _twig_machine()
	f.player_insert(m, "나뭇가지", 2)
	main.play_mode.set_mode(PlayMode.Mode.DECONSTRUCT)
	await _hold_at(Vector2(23.5, 30.5), 0.05)
	_touch(0, Vector2(23.5, 30.5), false)
	await _frames(2)
	var tap_hint: bool = ed.hint.get("text", "") == "꾹 눌러서 철거" and not main.hud.info_open() and f.buildings.has(m)
	await _hold_at(Vector2(23.5, 30.5), 0.6)
	var gauging: bool = ed.state == "gauge"
	_touch(0, Vector2(23.5, 30.5), false)
	await _frames(2)
	var early_kept: bool = f.buildings.has(m)
	await _hold_at(Vector2(23.5, 30.5), 1.2)
	_touch(0, Vector2(23.5, 30.5), false)
	await _frames(2)
	var twigs := 0
	for d in f.floor_items.drops:
		if d["id"] == "나뭇가지" and d["pos"].distance_to(Vector2(24, 31)) < 1.5:
			twigs += int(d["n"])
	var decon_ok: bool = not f.buildings.has(m) and twigs == 2 and _floor_count("나무 판자") > 0
	_check("철거 모드: 탭 = 안내 · 게이지 중 떼면 취소 · 다 차면 재료·내용물이 그 자리에", tap_hint and gauging and early_kept and decon_ok,
		"안내 %s · 게이지 %s · 취소 %s · 철거 %s(나뭇가지 %d)" % [str(tap_hint), str(gauging), str(early_kept), str(decon_ok), twigs])
	# 이동 모드: 꾹 → 끌어서 놓기 = 내용물 유지 / 막힌 곳 = 제자리로
	f.floor_items.clear()
	m = _twig_machine()
	var n_in: int = f.player_insert(m, "나뭇가지", 3)
	main.play_mode.set_mode(PlayMode.Mode.MOVE)
	await _hold_at(Vector2(23.5, 30.5), 0.5)
	var lifted: bool = ed.moving() and f.held.has(m)
	_drag_to(0, Vector2(25.5, 32.5))
	await _frames(3)
	var ghost_ok: bool = main.view.ghost.get("cells", []).size() == 1 and main.view.ghost["cells"][0]["pos"] == Vector2i(25, 32)
	_touch(0, Vector2(25.5, 32.5), false)
	await _frames(3)
	var moved: bool = m.pos == Vector2i(25, 32) and n_in > 0 and m.contents().size() == n_in and f.held.is_empty()
	f.place("창고 블록", Vector2i(28, 32), 0)
	await _hold_at(Vector2(25.5, 32.5), 0.5)
	_drag_to(0, Vector2(28.5, 32.5))
	await _frames(3)
	var red: bool = not main.view.ghost.get("cells", [{}])[0].get("ok", true) and main.view.ghost.get("reason", "") == "다른 설비"
	_touch(0, Vector2(28.5, 32.5), false)
	await _frames(int(0.3 * PHYS_FPS))
	var back: bool = m.pos == Vector2i(25, 32) and f.held.is_empty()
	# 상호작용 버튼 꾹 → 버튼을 끌어 조준 (40px = 1칸) → 떼면 놓기
	player.facing = 0
	await _put(Vector2(23.0, 33.0))
	await _frames(3)
	var hud = main.hud
	var target_ok: bool = player.shown_target() == m
	hud._on_action_down()
	await _frames(int(0.5 * PHYS_FPS))
	hud._on_action_dragged(Vector2(0, -80))
	await _frames(3)
	hud._on_action_released()
	await _frames(3)
	var btn_ok: bool = target_ok and m.pos == Vector2i(25, 30)
	_check("이동 모드: 꾹 → 끌어 놓기(내용물 유지) · 막히면 빨강 → 제자리 · 버튼 끌어 옮기기", lifted and ghost_ok and moved and red and back and btn_ok,
		"들기 %s · 미리보기 %s · 옮김 %s · 빨강 %s · 제자리 %s · 버튼 %s(대상 %s, %s)" % [str(lifted), str(ghost_ok), str(moved), str(red), str(back), str(btn_ok), str(target_ok), str(m.pos)])
	main.play_mode.set_mode(PlayMode.Mode.NORMAL)


func _test_range_select() -> void:
	main.new_room(false)
	var ed = main.edit
	await _put(Vector2(31.5, 23.5))   # 레일 줄이 화면 가운데 아래쪽 (위쪽엔 선택 바가 떠요)
	await _look()
	var rails := []
	for x in 5:
		rails.append(f.place("레일 Mk1", Vector2i(29 + x, 28), 0))
	rails[1].item = Item.new("종이")
	# 빈 칸 꾹 → 끌기 → 놓기 = 레일 5개 선택
	await _hold_at(Vector2(28.5, 27.5), 0.5)
	var selecting: bool = ed.state == "select"
	_drag_to(0, Vector2(33.5, 28.5))
	await _frames(3)
	_touch(0, Vector2(33.5, 28.5), false)
	await _frames(int(0.15 * PHYS_FPS))
	var picked: bool = ed.sel.size() == 5 and main.hud.sel_bar.visible and main.hud.sel_label.text == "설비 5개 선택됨"
	# 선택 안 된 빈 곳 탭 = 해제
	await _hold_at(Vector2(30.5, 32.5), 0.05)
	_touch(0, Vector2(30.5, 32.5), false)
	await _frames(2)
	var cleared: bool = ed.sel.is_empty()
	await _hold_at(Vector2(28.5, 27.5), 0.5)
	_drag_to(0, Vector2(33.5, 28.5))
	await _frames(2)
	_touch(0, Vector2(33.5, 28.5), false)
	await _frames(2)
	# 이동 모드: 선택된 레일 하나를 꾹 → 줄 전체가 같이 (물건도)
	main.play_mode.set_mode(PlayMode.Mode.MOVE)
	await _hold_at(Vector2(30.5, 28.5), 0.5)
	_drag_to(0, Vector2(30.5, 26.5))
	await _frames(3)
	_touch(0, Vector2(30.5, 26.5), false)
	await _frames(3)
	var all_moved := true
	for i in rails.size():
		if rails[i].pos != Vector2i(29 + i, 26):
			all_moved = false
	var carried := 0   # 종이는 레일을 타고 계속 가요: 줄 어딘가에 그대로 있어야 해요
	for r in rails:
		if r.item != null:
			carried += 1
	all_moved = all_moved and carried == 1
	# 철거 모드: 선택된 것 하나를 꾹 → 게이지 옆 '5개 철거' → 전부
	main.play_mode.set_mode(PlayMode.Mode.DECONSTRUCT)
	await _hold_at(Vector2(31.5, 26.5), 0.5)
	var many: bool = ed.state == "gauge" and ed.gauge_list.size() == 5
	await _frames(int(0.6 * PHYS_FPS))
	_touch(0, Vector2(31.5, 26.5), false)
	await _frames(2)
	var gone := true
	for r in rails:
		if f.buildings.has(r):
			gone = false
	var spilled: bool = _floor_count("[설비] 레일 Mk1") == 5 and _floor_count("종이") == 1 and ed.sel.is_empty() and not main.hud.sel_bar.visible
	_check("범위 선택: 빈 칸 꾹-끌기 · 바깥 탭 해제 · 레일 줄 통째로 옮기기(물건 같이) · 통째로 철거",
		selecting and picked and cleared and all_moved and many and gone and spilled,
		"선택 중 %s · 5개 %s(%d) · 해제 %s · 옮김 %s · 게이지 %s · 철거 %s · 쏟음 %s" % [str(selecting), str(picked), ed.sel.size(), str(cleared), str(all_moved), str(many), str(gone), str(spilled)])
	main.play_mode.set_mode(PlayMode.Mode.NORMAL)


# ---------- 10단계: 손에 붙는 조작감 ----------

func _cam(sec: float) -> void:
	## main._process를 꺼 둬서 카메라만 직접 돌려요
	var n := int(sec * PHYS_FPS)
	for i in n:
		main.update_camera(1.0 / PHYS_FPS)
		await get_tree().physics_frame


func _test_feel() -> void:
	main.new_room(false)
	var ed = main.edit
	var hud = main.hud
	await _put(Vector2(25.5, 30.5))
	main.snap_camera()
	await _frames(2)
	# 데드존: 0.5칸 움직여도 카메라는 그대로 · 위치는 화면 픽셀에 맞춰 반올림
	var c0: Vector2 = main.cam.position
	player.position += Vector2(16, 0)
	await _cam(0.5)
	var dead_ok: bool = main.cam.position.distance_to(c0) < 1.0
	player.position += Vector2(48, 0)
	await _cam(1.0)
	var follow_ok: bool = main.cam.position.x > c0.x + 30.0
	var z: float = main.cam.zoom.x
	var px: Vector2 = main.cam.position * z
	var round_ok: bool = absf(px.x - roundf(px.x)) < 0.01 and absf(px.y - roundf(px.y)) < 0.01
	main.snap_camera()
	# 꾹 게이지: 누르는 동안 차고 · 12px 넘게 끌면 둘러보기(꾹 아님) · 떼고 1.5초 뒤 돌아와요
	_touch(0, Vector2(25.5, 27.5), true)
	await _frames(int(0.2 * PHYS_FPS))
	var ring: float = ed.press_progress()
	var ring_ok: bool = ring > 0.3 and ring < 1.0
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = _sp(Vector2(25.5, 27.5)) + Vector2(120, 0)
	main._on_drag(e)
	await _frames(int(0.4 * PHYS_FPS))
	var panned: bool = main.cam_pan.x < -20.0 and ed.state == "" and ed.press_progress() < 0.0
	_touch(0, Vector2(25.5, 27.5), false)
	await _cam(1.0)
	var stays: bool = main.cam_pan.length() > 20.0
	await _cam(1.5)
	var back: bool = main.cam_pan.length() < 10.0
	_check("카메라: 데드존 1칸 · 픽셀 반올림 · 꾹 게이지 · 끌면 둘러보기 · 1.5초 뒤 복귀",
		dead_ok and follow_ok and round_ok and ring_ok and panned and stays and back,
		"데드존 %s · 따라감 %s · 반올림 %s · 게이지 %.2f · 둘러보기 %s(%s) · 1초 뒤 그대로 %s · 돌아옴 %s" % [str(dead_ok), str(follow_ok), str(round_ok), ring, str(panned), str(main.cam_pan), str(stays), str(back)])
	# 확대 0.5~3배 · 저장
	main._zoom_at(100.0, Vector2.ZERO)
	var zmax: float = main.cam.zoom.x
	main._zoom_at(0.0001, Vector2.ZERO)
	var zmin: float = main.cam.zoom.x
	main._zoom_at(2.0, Vector2.ZERO)
	await _cam(0.7)
	var saved: bool = is_equal_approx(hud.settings.zoom, 1.0)
	main._zoom_at(1.6, Vector2.ZERO)
	await _cam(0.7)
	_check("확대·축소 0.5~3배 · 설정에 저장", is_equal_approx(zmax, 3.0) and is_equal_approx(zmin, 0.5) and saved,
		"최대 %.2f · 최소 %.2f · 저장 %.2f" % [zmax, zmin, hud.settings.zoom])
	# 대상 고정 0.15초: 다른 쪽을 바라봐도 바로 안 바뀌어요
	var a = f.place("창고 블록", Vector2i(27, 30), 0)
	var b = f.place("창고 블록", Vector2i(23, 30), 0)
	await _put(Vector2(25.5, 30.5))
	player.use_aim = false
	player.facing = 0
	await _frames(int(0.3 * PHYS_FPS))
	var first_ok: bool = player.target == a
	player.facing = 2
	await _frames(int(0.05 * PHYS_FPS))
	var held_on: bool = player.target == a
	await _frames(int(0.2 * PHYS_FPS))
	var switched: bool = player.target == b
	_check("대상 고정 0.15초", first_ok and held_on and switched, "처음 %s · 0.05초 뒤 그대로 %s · 0.25초 뒤 바뀜 %s" % [str(first_ok), str(held_on), str(switched)])
	# 연속 설치: 창고 블록을 들고 버튼 꾹 → 3칸 끌기 = 지나간 칸마다 (떼도 더 안 놓아요)
	f.remove_at(a.pos)
	f.remove_at(b.pos)
	hud.settings.build_continuous = true
	player.inventory.clear()
	player.inventory.add("[설비] 창고 블록", 10)
	_select("[설비] 창고 블록")
	player.facing = 1
	await _frames(2)
	var n0: int = f.buildings.size()
	await _hold_build()
	for k in 4:
		main.build.drag(Vector2(40.0 * k, 0))
		await _frames(3)
	await _release_build()
	var placed: int = f.buildings.size() - n0
	var cont_ok: bool = placed == 4 and player.inventory.count("[설비] 창고 블록") == 6
	hud.settings.build_continuous = false
	await _hold_build()
	main.build.drag(Vector2(0, 80))
	await _frames(3)
	await _release_build()
	var single_ok: bool = f.buildings.size() - n0 == 5
	_check("연속 설치: 켜면 끄는 칸마다 · 끄면 한 개만", cont_ok and single_ok, "연속 %d개 · 끈 뒤 한 개 %s" % [placed, str(single_ok)])
	# 설비 아이템을 들고 월드의 설비를 꾹 = 설치 모드가 아니에요 (설치는 버튼으로만)
	await _hold_at(Vector2(25.5, 32.5), 0.5)
	var not_build: bool = not main.build.active
	_touch(0, Vector2(25.5, 32.5), false)
	await _frames(2)
	player.hotbar = -1
	# 코너 보정: 1칸 틈 옆 모서리에 살짝 어긋나게 걸어 들어가도 미끄러져 지나가요
	main.new_room(false)
	f.place("창고 블록", Vector2i(30, 20), 0)
	f.place("창고 블록", Vector2i(30, 22), 0)
	await _frames(2)
	await _put(Vector2(28.5, 21.5 - 0.62))
	await _walk(Vector2.RIGHT, 1.6)
	var through: bool = player.position.x / TILE > 31.2
	_check("코너 보정 · 월드 꾹은 설치 모드 아님", through and not_build, "틈 통과 %s (x %.2f) · 설치 모드 아님 %s" % [str(through), player.position.x / TILE, str(not_build)])


func _test_day_hud() -> void:
	## 18:00 → 밤: 시계 '밤' · 속도·일시정지 잠김 · 화면 어둡게 / 디버그 시간·돈·등급 / 저장 → 불러오기 그대로
	var hud = main.hud
	main.new_room(false)
	f.paused = false
	f.record_shipment(null, true)
	f.record_shipment(null, false)
	f.sim_time = GameClock.DAY_REAL_SEC - 0.05
	await _frames(int(1.8 * PHYS_FPS))
	var mod: CanvasModulate = null
	for n in main.view.get_children():
		for c in n.get_children():
			if c is CanvasModulate:
				mod = c
	var night_ok: bool = f.is_night() and hud.clock_label.text == "D-1 · 밤" and hud.pause_btn.disabled and hud.speed_btn.disabled \
		and hud.ship_label.text == "배달 1 · 오배송 1" and mod != null and mod.color.v < 0.7
	main.debug_time("day")
	await _frames(int(1.6 * PHYS_FPS))
	var day2: bool = f.day == 2 and not f.is_night() and hud.clock_label.text.begins_with("D-2 · 09:0") and not hud.pause_btn.disabled and mod.color.v > 0.95
	main.debug_time("1759")
	var t1759: bool = GameClock.text(f.sim_time) == "17:59"
	main.debug_time("hour")
	var to_night: bool = f.is_night()
	main.debug_time("day")
	main.debug_time("hour")
	var plus_hour: bool = GameClock.text(f.sim_time) == "10:00" and f.day == 3
	main.debug_money(100000)
	var rich: bool = f.wallet.money == 150000
	main.debug_money(-100000)
	main.debug_money(-100000)
	var floor0: bool = f.wallet.money == 0
	main.debug_money(100000)
	main.debug_grade()
	main.debug_grade()
	var g3: bool = f.grade == 3
	main.debug_seed()
	var seeded: bool = f.seed_fixed
	main.save_game()
	main.new_room(false)
	var reset: bool = f.day == 1 and f.wallet.money == 50000 and f.grade == 1
	main.load_game()
	await _frames(2)
	var loaded: bool = f.day == 3 and GameClock.text(f.sim_time) == "10:00" and f.wallet.money == 100000 and f.grade == 3 and f.seed_fixed and not f.is_night()
	main.debug_seed()
	f.paused = true
	_check("밤 화면 · 디버그 시간(+1시간·17:59·바로 밤/낮)·돈·등급·시드 · 저장 → 불러오기 날짜·시간·돈·등급 그대로",
		night_ok and day2 and t1759 and to_night and plus_hour and rich and floor0 and g3 and seeded and reset and loaded,
		"밤 %s · 다음 날 %s · 17:59 %s · +1시간→밤 %s · +1시간 %s · 돈 %s/%s · 등급 %s · 시드 %s · 새 게임 %s · 불러오기 %s" % [str(night_ok), str(day2), str(t1759), str(to_night), str(plus_hour), str(rich), str(floor0), str(g3), str(seeded), str(reset), str(loaded)])

var _feed: Shelf = null   # 이 출하대를 시험 택배로 계속 채워요 (_physics_process)


func _test_parcel() -> Item:
	## 시험 요청서 택배 (디버그 '주문 설정'과 같은 길: 출하대가 받아요). 진짜 요청은 17단계 테스트에서 따로
	var p := Item.new("택배")
	p.request = {"items": {}, "fragile": false, "gift": false, "test": true}
	return p


func _physics_process(_dt: float) -> void:
	if _feed != null and f != null and f.buildings.has(_feed):
		while _feed.stack.size() < 8:
			_feed.stack.append(_test_parcel())


func _parcel_line() -> Shelf:
	## 지급 출하대(정문 옆)를 시험 택배로 계속 채워요 (17단계부터 출하대는 요청의 택배만 받아서)
	_feed = f.get_at(Vector2i(46, 19))
	return _feed


func _clear_workers() -> void:
	_feed = null
	f.staff.staff.clear()   # 명부도 비워요 (시험용 직원이 다음 테스트에 남지 않게)
	f.staff.changed.emit()
	main.workers._arrivals.clear()
	for w in main.workers.workers:
		w.queue_free()
	main.workers.workers.clear()
	main.workers._count_couriers()


func _deliveries_in(sec: float) -> int:
	var n0: int = f.today_ok + f.today_bad
	await _frames(int(sec * PHYS_FPS))
	return f.today_ok + f.today_bad - n0


func _test_workers() -> void:
	main.new_room(false)
	_clear_workers()
	f.paused = false
	f.speed = 4.0
	var shelf := _parcel_line()
	await _put(Vector2(30.5, 30.5))
	# 1명: 출하대 → 정문 → 밖(사라짐) → 다시 들어옴. 출하대 자동 배달은 꺼져요
	var w = main.workers.hire("초보 배달 아르바이트")
	w.round_trip = 8.0
	var went_out := false
	var carried := false
	var n0: int = f.today_ok + f.today_bad
	for i in int(7.0 * PHYS_FPS):
		await get_tree().physics_frame
		went_out = went_out or not w.visible
		carried = carried or not w.carried.is_empty()
	var one: int = f.today_ok + f.today_bad - n0
	var auto_off: bool = f.courier_count == 1 and shelf.shipped == 0
	# 2명이면 처리량이 늘어요
	var w2 = main.workers.hire("초보 배달 아르바이트")
	w2.round_trip = 8.0
	await _frames(int(2.0 * PHYS_FPS))
	var two: int = await _deliveries_in(7.0)
	var more: bool = one >= 2 and two >= int(one * 1.6)
	# 직원 탭 → 작은 정보창 (거리 제한 없음)
	f.paused = true
	await _frames(2)
	var vis = w if w.visible else w2
	await _look()
	_touch(0, vis.position / TILE - Vector2(0, 0.6), true)
	await _frames(3)
	_touch(0, vis.position / TILE - Vector2(0, 0.6), false)
	await _frames(3)
	var panel: bool = main.hud.worker_panel.visible and main.hud.worker_shown == vis and main.hud._worker_labels[3].text.begins_with("오늘 배달")
	main.hud.close_worker()
	f.paused = false
	_check("배달 아르바이트: 출하대 → 정문 → 밖 · 자동 배달 꺼짐 · 2명이면 처리량 늘어남 · 탭하면 정보창",
		went_out and carried and auto_off and more and panel,
		"밖으로 %s · 들고 감 %s · 자동 꺼짐 %s · 1명 %d개 → 2명 %d개 · 정보창 %s" % [str(went_out), str(carried), str(auto_off), one, two, str(panel)])
	# 길이 막히면: 출하대를 창고 블록으로 둘러싸요 → 1초마다 다시, 3번 실패하면 말풍선
	f.remove_at(Vector2i(44, 19))
	f.remove_at(Vector2i(45, 19))
	_feed = null   # 이제 출하대를 채우지 않아요 (직원이 막힌 출하대로 가게)
	shelf.stack.clear()
	var s2: Shelf = f.place("출하대", Vector2i(20, 20), 0)
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		f.place("창고 블록", Vector2i(20, 20) + d, 0)
	for i in 3:
		s2.try_insert(_test_parcel(), Vector2i(19, 20))
	await _frames(int(3.0 * PHYS_FPS))
	var bubble: bool = (w.blocked and w.state_text() == "길이 막혔어요") or (w2.blocked and w2.state_text() == "길이 막혔어요")
	# 막힌 걸 치우면 다시 가요
	f.remove_at(Vector2i(19, 20))
	await _frames(int(5.0 * PHYS_FPS))
	var unblocked: bool = not w.blocked and not w2.blocked and s2.stack.size() < 3
	_check("길이 막히면 1초마다 다시 · 3번 실패 말풍선 · 뚫리면 다시 가요", bubble and unblocked, "말풍선 %s · 다시 감 %s (남은 택배 %d)" % [str(bubble), str(unblocked), s2.stack.size()])
	_clear_workers()
	f.speed = 1.0
	f.paused = true


func _test_repair_worker() -> void:
	main.new_room(false)
	_clear_workers()
	f.paused = false
	f.speed = 4.0
	var near = f.place("분해기", Vector2i(30, 24), 0)
	var far = f.place("분해기", Vector2i(10, 30), 0)
	var w = main.workers.hire("초보 정비 아르바이트")
	w.zone = Rect2i(25, 15, 20, 20)   # 담당 구역: near만
	near.broken = true
	far.broken = true
	var info_broken: bool = main.hud.info._status(near)[2] == "고장"
	var went := false
	for i in int(5.0 * PHYS_FPS):
		await get_tree().physics_frame
		went = went or w.state == w.S.REPAIR
		if not near.broken:
			break
	var fixed: bool = not near.broken and w.today == 1
	await _frames(int(1.0 * PHYS_FPS))
	var zone_ok: bool = far.broken and w.state != w.S.GO_REPAIR
	_check("정비 아르바이트: 담당 구역 안 고장 설비로 가서 8초 수리 · 구역 밖은 안 가요 · 정보창 '고장'",
		went and fixed and zone_ok and info_broken, "수리 중 봄 %s · 고침 %s · 구역 밖 그대로 %s · 정보창 %s" % [str(went), str(fixed), str(zone_ok), str(info_broken)])
	_clear_workers()
	f.speed = 1.0
	f.paused = true


func _test_courier3() -> void:
	## 배달 아르바이트: 한 번에 최대 3개 · 가던 출하대가 옮겨지면 다시 찾아요
	main.new_room(false)
	_clear_workers()
	f.paused = false
	f.speed = 4.0
	var a: Shelf = f.get_at(Vector2i(46, 19))
	var b: Shelf = f.place("출하대", Vector2i(30, 30), 0)
	for i in 5:
		b.try_insert(_test_parcel(), Vector2i(29, 30))
	var w = main.workers.hire("배달 아르바이트")
	await _frames(int(0.3 * PHYS_FPS))
	var aimed: bool = w.target == b and w.state == w.S.GO_PICK
	f.move_buildings([b], Vector2i(-6, 0), 0)   # 가는 중에 옮겨요
	var max_carry := 0
	for i in int(6.0 * PHYS_FPS):
		await get_tree().physics_frame
		max_carry = maxi(max_carry, w.carried.size())
	var three: bool = max_carry == 3 and b.stack.size() == 2 and a.stack.is_empty()
	_check("배달 아르바이트: 한 번에 3개 · 출하대를 옮기면 다시 찾아감", aimed and three,
		"처음 목표 %s · 최대 %d개 · 남은 택배 %d" % [str(aimed), max_carry, b.stack.size()])
	_clear_workers()
	f.speed = 1.0
	f.paused = true


func _test_rail_plan() -> void:
	## 두 점 레일 경로: 직선 · ㄱ자(꺾는 칸 방향) · 막힘(경로 전체 빨강) · 개수 부족
	main.new_room(false)
	var b = main.build
	player.inventory.clear()
	player.inventory.add("[설비] 레일 Mk1", 30)
	_select("[설비] 레일 Mk1")
	await _put(Vector2(21.5, 21.5))
	b.anchor = Vector2i(18, 20)
	b.corner_flip = false
	var straight: Dictionary = b.make_plan("레일 Mk1", Vector2i(24, 20))
	var s_ok: bool = straight["ok"] and straight["cells"].size() == 7 and straight["label"] == "7칸"
	for e in straight["cells"]:
		s_ok = s_ok and e["rot"] == 0
	var bend: Dictionary = b.make_plan("레일 Mk1", Vector2i(22, 23))
	var cells: Array = bend["cells"]
	var corner_i := 4   # (18,20)→(22,20) 다음 아래로
	var l_ok: bool = bend["ok"] and cells.size() == 8 and cells[0]["rot"] == 0 and cells[corner_i]["pos"] == Vector2i(22, 20) \
		and cells[corner_i]["rot"] == 1 and cells[-1]["rot"] == 1
	b.corner_flip = true
	var flipped: Dictionary = b.make_plan("레일 Mk1", Vector2i(22, 23))
	var f_ok: bool = flipped["cells"][3]["pos"] == Vector2i(18, 23)   # 아래 먼저
	b.corner_flip = false
	f.place("창고 블록", Vector2i(21, 20), 0)
	var blocked: Dictionary = b.make_plan("레일 Mk1", Vector2i(24, 20))
	var b_ok: bool = not blocked["ok"] and blocked["reason"] == "다른 설비" and not blocked["cells"][3]["ok"]
	player.inventory.clear()
	player.inventory.add("[설비] 레일 Mk1", 3)
	_select("[설비] 레일 Mk1")
	var short: Dictionary = b.make_plan("레일 Mk1", Vector2i(18, 25))
	var n_ok: bool = not short["ok"] and short["reason"] == "레일 Mk1 6개 필요 / 3개 있음"   # A 칸에도 아직 레일이 없어요
	for e in short["cells"]:
		n_ok = n_ok and not e["ok"]
	b.anchor = null
	player.hotbar = -1
	_check("두 점 레일 경로: 직선 · ㄱ자 · 꺾는 순서 바꾸기 · 막힘 · 개수 부족", s_ok and l_ok and f_ok and b_ok and n_ok,
		"직선 %s · ㄱ자 %s · 바꾸기 %s · 막힘 %s(%s) · 부족 %s(%s)" % [str(s_ok), str(l_ok), str(f_ok), str(b_ok), blocked["reason"], str(n_ok), short["reason"]])


func _test_courier_minute() -> void:
	## 초보 배달 아르바이트 1명 1분 처리량: 왕복 45초(기획서) → 분당 60/45 ≈ 1.33개
	main.new_room(false)
	_clear_workers()
	f.paused = false
	f.speed = 8.0
	_parcel_line()
	var w = main.workers.hire("초보 배달 아르바이트")
	# 배달 순간들의 간격(꾸준히 돌 때)으로 잽니다: 첫 배달까지는 출발 위치에 따라 달라서 빼요
	var times := []
	var on_ship := func(_p, _ok) -> void: times.append(f.sim_time)
	f.shipment.connect(on_ship)
	var t0: float = f.sim_time
	while times.size() < 4 and f.sim_time - t0 < 400.0:
		await get_tree().physics_frame
	f.shipment.disconnect(on_ship)
	var interval: float = (times[-1] - times[0]) / maxf(1.0, times.size() - 1.0) if times.size() >= 2 else 999.0
	var per_min: float = 60.0 / interval
	var want: float = 60.0 / float(w.round_trip)
	_check("배달 직원 1명 1분 처리량 (왕복 45초)", times.size() == 4 and absf(interval - w.round_trip) <= 3.0,
		"배달 간격 %.1f초 → 분당 %.2f개 (기획 %.2f개, 하루 9시간 = 20분이면 %d개) · 배달 %d번 · 직원 상태 %d 막힘 %s · 밤 %s" % [interval, per_min, want, int(GameClock.DAY_REAL_SEC / interval), times.size(), w.state, str(w.blocked), str(f.is_night())])
	_clear_workers()
	f.speed = 1.0
	f.paused = true


# ---------- 15단계: 픽셀 HUD · 돈 · 직원 아이콘 · 공격 모드 ----------

func _ui_k() -> Vector2:
	return Vector2(DisplayServer.window_get_size()) / main.get_viewport().get_visible_rect().size


func _ui_touch(i: int, p: Vector2, down: bool) -> void:
	## 화면(UI) 좌표로 진짜 터치 (Godot가 첫 손가락은 마우스도 흉내 내요)
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p * _ui_k()
	e.pressed = down
	e.device = 0
	Input.parse_input_event(e)


func _ui_drag(i: int, p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p * _ui_k()
	e.relative = rel * _ui_k()
	e.device = 0
	Input.parse_input_event(e)


func _requests_printed() -> int:
	var n := 0
	for r in f.requests.requests:
		if r["state"] == "printed":
			n += 1
	return n


func _test_mobile_ui() -> void:
	var hud = main.hud
	hud.set_touch_mode(true)
	await _frames(int(hud.GUARD_MAX * PHYS_FPS) + 2)   # 앞 테스트에서 닫은 창의 보호막이 풀릴 때까지
	var pre := "보호막 %s · 조이스틱 %s · 핫바 줄 %s" % [hud.guarding(), hud.joystick.is_visible_in_tree(), hud.bottom_box.visible]
	# 조이스틱: 반쯤 밀어도 충분히 빠르게 (예전 제곱 곡선은 18%)
	var js: Control = hud.joystick
	var jr: Rect2 = js.get_global_rect()
	var jc: Vector2 = jr.position + jr.size * Vector2(0.5, 0.6)
	_ui_touch(0, jc, true)
	await _frames(2)
	var half: float = FloatJoystick.RADIUS * 0.5 * hud.root.scale.x
	_ui_drag(0, jc + Vector2(half, 0), Vector2(half, 0))
	await _frames(2)
	var tilt: float = js.vector.length()
	# 조이스틱을 잡은 채 두 번째 손가락으로 핫바 · 모드 버튼
	player.select_hotbar(0)
	var slot: Control = hud.hotbar.get_child(3)
	_ui_touch(1, slot.get_global_rect().get_center(), true)
	await _frames(2)
	_ui_touch(1, slot.get_global_rect().get_center(), false)
	await _frames(2)
	var hot: int = player.hotbar
	var mb: Control = hud.mode_bar.buttons[PlayMode.Mode.MOVE]
	_ui_touch(1, mb.get_global_rect().get_center(), true)
	await _frames(2)
	_ui_touch(1, mb.get_global_rect().get_center(), false)
	await _frames(2)
	var mode: int = main.play_mode.mode
	main.play_mode.set_mode(PlayMode.Mode.NORMAL)
	_ui_touch(0, jc, false)
	await _frames(2)
	_check("모바일: 조이스틱 반쯤 = 빠르게 · 걸으면서 핫바·모드 버튼", tilt > 0.7 and hot == 3 and mode == PlayMode.Mode.MOVE, "반쯤 밀기 %.2f · 핫바 %d · 모드 %d (%s)" % [tilt, hot, mode, pre])
	# 정보창 바깥(핫바 칸 위)을 탭해 닫아도 핫바가 같이 눌리지 않아요
	var m = f.place("분해기", Vector2i(30, 30), 0)
	if player.hotbar != 0:
		player.select_hotbar(0)
	var p5: Vector2 = (hud.hotbar.get_child(5) as Control).get_global_rect().get_center()
	hud.open_info(m)
	await _frames(2)
	_ui_touch(0, p5, true)
	await _frames(2)
	_ui_touch(0, p5, false)
	await _frames(20)
	_check("모바일: 창 바깥 탭으로 닫을 때 아래 핫바가 같이 안 눌림", not hud.info_open() and player.hotbar == 0 and not hud.guarding(), "열림 %s · 핫바 %d · 보호막 %s" % [hud.info_open(), player.hotbar, hud.guarding()])
	f.remove_at(Vector2i(30, 30))
	# 목록: 버튼 위에서 끌어도 넘어가고 그 버튼은 안 눌려요, 그냥 탭은 눌려요
	hud.computer.open()
	hud.computer.open_app("delivery")
	await _frames(10)
	var sc: ScrollContainer = null
	for n in hud.computer.find_children("*", "ScrollContainer", true, false):
		if n.is_visible_in_tree():
			sc = n
	var btn: Button = null
	for n in hud.computer.find_children("*", "Button", true, false):
		if n.text == "출력" and n.is_visible_in_tree() and sc.get_global_rect().has_point(n.get_global_rect().get_center()):
			btn = n
			break
	var bp: Vector2 = btn.get_global_rect().get_center()
	var pr0: int = _requests_printed()
	var y0: int = sc.scroll_vertical
	_ui_touch(0, bp, true)
	await _frames(2)
	for i in 10:
		_ui_drag(0, bp - Vector2(0, 20 * (i + 1)), Vector2(0, -20))
		await _frames(1)
	_ui_touch(0, bp - Vector2(0, 200), false)
	await _frames(20)
	var pr1: int = _requests_printed()
	var y1: int = sc.scroll_vertical
	var b2: Button = null
	for n in hud.computer.find_children("*", "Button", true, false):
		if n.text == "출력" and n.is_visible_in_tree() and sc.get_global_rect().has_point(n.get_global_rect().get_center()):
			b2 = n
			break
	_ui_touch(0, b2.get_global_rect().get_center(), true)
	await _frames(2)
	_ui_touch(0, b2.get_global_rect().get_center(), false)
	await _frames(5)
	var pr2: int = _requests_printed()
	hud.computer.close()
	await _frames(20)
	_check("모바일: 목록은 버튼 위에서 끌어도 넘어감 · 탭은 그대로", y1 > y0 and pr1 == pr0 and pr2 == pr1 + 1, "스크롤 %d → %d · 끌기 출력 %d → %d · 탭 출력 %d" % [y0, y1, pr0, pr1, pr2])


func _test_exit_autorot() -> void:
	## 설치 방향을 돌려 둔 채 더미 출구 자리·창고 옆에 출구를 놓아도 저절로 꺼낼 곳을 등지게 돌아가요
	var b = main.build
	var at_pile: int = b.auto_rot("출구", Vector2i(4, 15), 2)
	f.place("창고 블록", Vector2i(30, 31), 0)
	var at_store: int = b.auto_rot("출구", Vector2i(31, 31), 1)       # 창고가 왼쪽 → 오른쪽(0)을 봐요
	var keep: int = b.auto_rot("레일 Mk1", Vector2i(31, 31), 1)
	var entrance: int = b.auto_rot("입구", Vector2i(29, 31), 3)       # 창고가 오른쪽 → 오른쪽(0)을 봐요
	f.remove_at(Vector2i(30, 31))
	_check("출구·입구 자동 방향: 더미 출구 자리 · 창고 옆 (레일은 그대로)", at_pile == 0 and at_store == 0 and keep == 1 and entrance == 0, "더미 %d · 창고 %d · 레일 %d · 입구 %d" % [at_pile, at_store, keep, entrance])


func _slot_of(id: String) -> int:
	for i in Inventory.SLOTS:
		if player.inventory.id_at(i) == id:
			return i
	return -1


func _bench_give(bp, id: String, mode := "one") -> void:
	## 작업대 창에서 가방 칸 탭(꾹 = all) → 손 작업이 끝날 때까지 (반복이면 다음 단계까지)
	bp.give(_slot_of(id), mode)
	for i in int(60.0 * PHYS_FPS):
		await get_tree().physics_frame
		if not player.is_working():
			break


func _test_hand_pack_flow() -> void:
	## 완료 기준: 설비 없이 작업대만으로 요청서 출력 → 박스 → 담기 → 포장 → 출하대 → 배달 완료 (1개에 1분 남짓)
	var hud = main.hud
	var inv: Inventory = player.inventory
	var rb = f.requests
	inv.clear()
	f.paused = false
	f.speed = 1.0
	var r = null
	for q in rb.requests:
		if q["state"] == "waiting":
			r = q
			break
	rb.print_to = "inventory"
	rb.print_sheet(r["id"])
	rb.print_to = "computer"
	inv.add("작은 택배 박스", 1)
	inv.add("박스 테이프", 2)
	for n in r["items"]:
		inv.add(n, int(r["items"][n]))
	var bench: HandBench = f.get_at(Room.WORKBENCH_RECT.position)
	_put(Vector2(44.5, 23.2))
	player.facing = 1
	hud.open_bench(bench)
	await _frames(3)
	var bp = hud.bench_panel
	Engine.time_scale = 4.0
	# 움직이면 그 단계만 취소 · 재료 그대로
	bp.give(_slot_of("작은 택배 박스"), "one")
	await _frames(20)
	player.move_input = Vector2(1, 0)
	await _frames(3)
	player.move_input = Vector2.ZERO
	_put(Vector2(44.5, 23.2))
	var cancelled: bool = not player.is_working() and bench.box == null and inv.count("작은 택배 박스") == 1
	var dims_box: bool = bp.can_accept("작은 택배 박스") and not bp.can_accept("박스 테이프") and not bp.can_accept("요청서")
	var game_sec := 0.0
	await _bench_give(bp, "작은 택배 박스")
	game_sec += DB.pack_sec("unfold")
	await _bench_give(bp, "요청서")
	game_sec += DB.pack_sec("sheet")
	var first: String = r["items"].keys()[0]
	var dims_items: bool = bp.can_accept(first) and not bp.can_accept("박스 테이프") and not bp.can_accept("작은 택배 박스")
	for n in r["items"]:
		await _bench_give(bp, n, "all")   # 꾹 = 필요한 만큼 연속
		game_sec += DB.pack_sec("item") * int(r["items"][n])
	var full: bool = bench.box != null and bench.box.request_done()
	bp._on_seal()
	for i in int(60.0 * PHYS_FPS):
		await get_tree().physics_frame
		if not player.is_working():
			break
	game_sec += DB.pack_sec("seal")
	bp._take_result()
	Engine.time_scale = 1.0
	hud.close_info()
	await _frames(2)
	var parcel_ok: bool = inv.count("택배") == 1 and inv.count("박스 테이프") == 0
	# 출하대 정보창에서 가방의 택배를 탭해 올려요
	var shelf: Shelf = f.get_at(Vector2i(46, 19))
	_put(Vector2(46.5, 18.2))
	hud.open_info(shelf)
	await _frames(2)
	hud.info.give(_slot_of("택배"), "one")
	hud.close_info()
	var on_shelf: bool = shelf.stack.size() == 1 or r["state"] == "shipping" or r["state"] == "done"
	for i in int(6.0 * PHYS_FPS):
		await get_tree().physics_frame
		if r["state"] == "done":
			break
	_check("작업대 손 포장 → 출하대 → 배달 완료 (설비 없이, 1개 손 시간 %d초)" % int(game_sec),
		cancelled and dims_box and dims_items and full and parcel_ok and on_shelf and r["state"] == "done" and game_sec <= 70.0,
		"움직이면 취소·재료 그대로 %s · 흐림(박스 단계 %s · 담기 단계 %s) · 다 참 %s · 택배 %s · 출하대 %s · 상태 %s" % [cancelled, dims_box, dims_items, full, parcel_ok, on_shelf, r["state"]])


func _test_staff_day() -> void:
	## 완료 기준: 1일차 앱에서 초보 배달 2명 고용 → 정문으로 들어와 일함 → 18:00 퇴근 → 밤에 1명만 수당 → 다음 날 그 1명만 출근, 1명 결근
	_clear_workers()
	var hud = main.hud
	var st: StaffRoster = f.staff
	if f.is_night():
		main.debug_time("day")
	f.paused = false
	f.speed = 4.0
	f.wallet.add(100000, "테스트")
	while st.applicants.filter(func(a) -> bool: return a["kind"] == "초보 배달 아르바이트").size() < 2:
		st._roll_applicants()
	var couriers: Array = st.applicants.filter(func(a) -> bool: return a["kind"] == "초보 배달 아르바이트")
	var money0: int = f.wallet.money
	hud.open_computer()
	hud.computer.open_app("jobs")
	await _frames(5)
	var app = hud.computer.windows["jobs"]
	app._on_hire(int(couriers[0]["id"]))
	app._on_hire(int(couriers[1]["id"]))
	var cost: int = int(couriers[0]["hire"]) + int(couriers[1]["hire"])
	hud.computer.close()
	_parcel_line()
	var at_door := false
	for i in int(3.0 * PHYS_FPS):
		await get_tree().physics_frame
		if main.workers.workers.size() == 2:
			break
	var door: Vector2i = main.workers.spawn_cell()
	for w in main.workers.workers:
		at_door = at_door or w.cell().distance_to(door) <= 3.0
	var entered: bool = main.workers.workers.size() == 2 and f.wallet.money == money0 - cost
	# 일해요: 출하대 택배를 배달
	for i in int(12.0 * PHYS_FPS):
		await get_tree().physics_frame
	var worked: int = int(st.staff[0]["today"]) + int(st.staff[1]["today"])
	var busy := false
	for w in main.workers.workers:
		busy = busy or w.state != w.S.IDLE
	# 18:00: 모두 정문으로 나가요
	_feed = null
	main.debug_time("night")
	var gone := false
	for i in int(20.0 * PHYS_FPS):
		await get_tree().physics_frame
		if main.workers.workers.is_empty():
			gone = true
			break
	var off: bool = st.staff.all(func(e) -> bool: return e["status"] == "off")
	# 밤: 첫 직원만 수당 (앱 버튼)
	var a_id: int = int(st.staff[0]["id"])
	var b_id: int = int(st.staff[1]["id"])
	hud.open_computer()
	hud.computer.open_app("jobs")
	await _frames(5)
	app = hud.computer.windows["jobs"]
	app._set_tab("staff")
	var m1: int = f.wallet.money
	app._on_pay(a_id)
	var paid: bool = f.wallet.money == m1 - st.wage_of(st.get_entry(a_id)) and st.get_entry(a_id)["paid"]
	hud.computer.close()
	# 다음 날 09:00: 받은 사람만 출근
	main.debug_time("day")
	for i in int(3.0 * PHYS_FPS):
		await get_tree().physics_frame
	var ws: Array = main.workers.workers
	var next_ok: bool = ws.size() == 1 and ws[0].staff_id == a_id and st.get_entry(a_id)["status"] == "work" and st.get_entry(b_id)["status"] == "absent"
	_check("직원: 앱에서 초보 배달 2명 고용 → 정문으로 들어와 일함 → 18:00 퇴근 → 밤 수당 1명 → 다음 날 1명 출근 · 1명 결근",
		entered and at_door and (worked > 0 or busy) and gone and off and paid and next_ok,
		"들어옴 %s(정문 %s) · 일함 %d건(움직임 %s) · 퇴근 %s(명부 %s) · 수당 %s · 다음 날 %s" % [entered, at_door, worked, busy, gone, off, paid, next_ok])
	f.speed = 1.0
	_clear_workers()


func _card_count(app) -> int:
	## 앱 목록 카드 수 (카드는 1열/2열 격자 안에 있어요)
	var n := 0
	for c in app.cards.get_children():
		n += c.get_child_count() if c is GridContainer else 1
	return n


func _test_hud15() -> void:
	var hud = main.hud
	main.new_room(false)
	_clear_workers()
	var w: Wallet = f.wallet
	# 돈: 숫자가 0.5초 굴러가고, 들어오면 동전이 날아오고(5~12개), 중간에 또 바뀌면 이어서
	var counts_ok: bool = hud.coin_fx.coin_count(500) == 5 and hud.coin_fx.coin_count(20000) == 9 and hud.coin_fx.coin_count(100000000) == 12
	w.add(20000, "테스트", Vector2(20, 20) * TILE)
	await _frames(int(0.15 * PHYS_FPS))
	var rolling: bool = hud.money_panel._label.text != "₩ 70,000" and hud.coin_fx.busy()
	w.spend(8000, "테스트")   # 굴러가는 중에 또
	await _frames(int(0.8 * PHYS_FPS))
	var landed: bool = hud.money_panel._label.text == "₩ 62,000"
	await _frames(int(1.2 * PHYS_FPS))
	var done: bool = not hud.coin_fx.busy()
	# 직원 아이콘 줄: 배지 · 막힘(!) · 탭 = 카메라 이동 + 카드 · 8명 넘으면 '+N'
	var a = main.workers.hire("초보 배달 아르바이트")
	var r = main.workers.hire("초보 정비 아르바이트")
	r.blocked = true
	await _frames(3)
	var badges: bool = a.badge() == a.Badge.IDLE and r.badge() == r.Badge.PROBLEM and hud.worker_row.visible
	hud.worker_row.picked.emit(r)
	await _frames(2)
	var card: bool = hud.worker_panel.visible and hud.worker_shown == r and main.cam_pan.distance_to(r.position - player.position) < 1.0
	hud.close_worker()
	for i in 9:
		main.workers.hire("초보 배달 아르바이트")
	await _frames(3)
	var more: bool = hud.worker_row.custom_minimum_size.x > 8 * hud.worker_row.TILE
	_clear_workers()
	# 공격 모드: V · 주황 테두리 · 상호작용 버튼에 든 아이템 그림
	player.inventory.clear()
	player.inventory.add("나사", 5)
	_select("나사")
	var ev := InputEventAction.new()
	ev.action = "mode_attack"
	ev.pressed = true
	main._handle_actions(ev)
	await _frames(3)
	var attack: bool = main.play_mode.mode == PlayMode.Mode.ATTACK and hud.border.color_of(PlayMode.Mode.ATTACK) == Palette.c(Palette.ORANGE) \
		and hud.action_btn.icon_kind == "item:나사" and (hud.mode_bar.buttons[PlayMode.Mode.ATTACK].get_theme_stylebox("normal") as StyleBoxFlat).bg_color == Palette.c(Palette.ORANGE)
	main.play_mode.set_mode(PlayMode.Mode.NORMAL)
	player.hotbar = -1
	# 크기 기준: 상호작용 176 · 모드 104 · 회전 104 · 핫바 칸·가방 80(화면을 덜 가리게) · 그 밖 버튼 88 이상 · 모드 버튼 사이 12 이상 · 글씨 20 이상
	var sizes: bool = is_equal_approx(hud.action_btn.size.x, 176.0) and is_equal_approx(hud.rotate_btn.custom_minimum_size.x, 104.0) \
		and hud.hotbar._slots[0].custom_minimum_size.x == 80.0
	for m in hud.mode_bar.buttons:
		sizes = sizes and hud.mode_bar.buttons[m].size.x >= 104.0
	var gaps := true
	var mb: Array = hud.mode_bar.buttons.values()
	for i in mb.size():
		for j in range(i + 1, mb.size()):   # 둥근 버튼: 가운데 사이 거리 ≥ 지름 + 12
			gaps = gaps and mb[i].get_rect().get_center().distance_to(mb[j].get_rect().get_center()) >= 104.0 + 12.0 - 0.01
	var small_btn := []
	var small_font := []
	var stack: Array = [hud.root]
	while not stack.is_empty():
		var n = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var min_btn := 80.0 if n.get_parent() == hud.hotbar else 88.0
		if n is Button and n.is_visible_in_tree() and (n.size.x < min_btn or n.size.y < min_btn):
			small_btn.append(n.text)
		if n is Label and n.is_visible_in_tree() and n.get_theme_font_size("font_size") < 20:
			small_font.append(n.text)
	var theme_ok: bool = hud.root.theme.default_font_size == 24 and hud.root.theme.has_stylebox("pressed", "Button") and ResourceLoader.exists("res://assets/ui/pixel_theme.tres")
	_check("15단계 HUD: 돈 굴러가기·동전 연출 · 직원 배지·카드·'+N' · 공격 모드(V·주황·아이템) · 크기 기준(버튼·간격·글씨) · 픽셀 테마",
		counts_ok and rolling and landed and done and badges and card and more and attack and sizes and gaps and small_btn.is_empty() and small_font.is_empty() and theme_ok,
		"동전 수 %s · 굴러감 %s · 마지막 값 %s · 끝 %s · 배지 %s · 카드 %s · +N %s · 공격 %s · 크기 %s · 간격 %s · 작은 버튼 %s · 작은 글씨 %s · 테마 %s" % [str(counts_ok), str(rolling), str(landed), str(done), str(badges), str(card), str(more), str(attack), str(sizes), str(gaps), str(small_btn), str(small_font), str(theme_ok)])


# ---------- 16단계: 게임 속 컴퓨터 ----------

func _test_computer() -> void:
	var hud = main.hud
	main.new_room(false)
	f.paused = false
	f.speed = 1.0
	var pc = f.get_at(Room.GIVEN[0]["pos"])
	await _put(Vector2(pc.pos) + Vector2(-0.6, 0.5))
	player.action_press(pc)
	await _frames(2)
	player.action_release()
	await _frames(3)
	var c = hud.computer
	var opened: bool = hud.computer_open() and not hud.info_open() and hud.is_over_ui(Vector2(400, 400))
	# 플레이어는 멈추고, 게임 시간은 흘러요 (작업표시줄 시계)
	Input.action_press("move_right")
	main._process(0.016)
	var stopped: bool = player.move_input == Vector2.ZERO
	Input.action_release("move_right")
	var t0: float = f.sim_time
	await _frames(int(0.6 * PHYS_FPS))
	var flows: bool = f.sim_time > t0 and c._clock.text.begins_with("D-1 · 09:0")
	# 낮: 정산·시험 가동 흑백(달), 준비 중 앱 흑백(자물쇠), 배달 요청·아르바이트 컬러
	var day_ok: bool = c.reason(c.app_def("settle")) == "밤에 열려요" and c.reason(c.app_def("testrun")) == "밤에 열려요" \
		and c.reason(c.app_def("shop")) == "준비 중" and c.reason(c.app_def("delivery")) == "" and c.reason(c.app_def("jobs")) == "" \
		and c._icons["settle"]._icon.material != null and c._icons["delivery"]._icon.material == null
	c.open_app("settle")
	await _frames(2)
	var refused: bool = not c.windows.has("settle") and c._bubble.visible and c._bubble_label.text == "밤에 열려요"
	# 앱 열기·탭·닫기 (브라우저 창: 가상 주소)
	c.open_app("delivery")
	c.open_app("jobs")
	await _frames(3)
	var apps_ok: bool = c.windows.size() == 2 and c.active == "jobs" and c.windows["jobs"].url_label.text.begins_with("http://") \
		and c._tab_btns.size() == 2 and c.windows["delivery"].cards.get_child_count() >= 1
	c.windows["jobs"].closed.emit("jobs")
	await _frames(2)
	var closed_one: bool = not c.windows.has("jobs") and c.active == "delivery"
	# 밤: 정산·시험 가동 컬러 + 정산 '!' 배지 → 정산을 마치면 다시 막혀요
	main.debug_time("night")
	await _frames(int(0.4 * PHYS_FPS))
	var night_ok: bool = c.reason(c.app_def("settle")) == "" and c.reason(c.app_def("testrun")) == "" and c.badge(c.app_def("settle")) == "!" \
		and c._icons["settle"]._icon.material == null
	c.open_app("settle")
	var settle_open: bool = c.windows.has("settle")
	f.day_cycle.settle()
	var after: bool = c.reason(c.app_def("settle")) == "오늘 정산을 마쳤어요" and c.badge(c.app_def("settle")) == ""
	# 닫기: Esc(취소) · 안드로이드 뒤로 가기 · 전원
	main.cancel()
	var esc_closed: bool = not hud.computer_open() and c.windows.is_empty()
	hud.open_computer()
	main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	var back_closed: bool = not hud.computer_open()
	main.debug_time("day")
	f.paused = true
	_check("게임 속 컴퓨터: 작업 컴퓨터 탭 → 바탕화면 · 플레이어 멈춤·시간 흐름 · 낮 흑백/밤 컬러 · 이유 말풍선 · 앱 열고 닫기·탭 · 정산 배지 · Esc·뒤로 가기로 닫기",
		opened and stopped and flows and day_ok and refused and apps_ok and closed_one and night_ok and settle_open and after and esc_closed and back_closed,
		"열림 %s · 멈춤 %s · 시간 %s · 낮 %s · 말풍선 %s · 앱 %s · 하나 닫기 %s · 밤 %s · 정산 열림 %s · 정산 후 %s · Esc %s · 뒤로 %s" % [str(opened), str(stopped), str(flows), str(day_ok), str(refused), str(apps_ok), str(closed_one), str(night_ok), str(settle_open), str(after), str(esc_closed), str(back_closed)])


# ---------- 17단계: 배달 요청 흐름 ----------

func _test_request_flow() -> void:
	## 1일차 09:00 필수 40 + 일반 30이 앱에 · 출력한 요청서로 만든 택배를 출하대에 → 배달 직원 → 완료 · 미정산 금액 · 18:00 소멸
	var hud = main.hud
	main.new_room(false)
	_clear_workers()
	var rb: RequestBoard = f.requests
	hud.open_computer()
	var c = hud.computer
	var badge_ok: bool = c.badge(c.app_def("delivery")) == "70"
	c.open_app("delivery")
	await _frames(int(0.7 * PHYS_FPS))
	var app = c.windows["delivery"]
	var listed: bool = _card_count(app) == 70 and app._summary.text.contains("받은 요청 30 / 60") and app._summary.text.contains("필수 0 / 40")
	# 출력(내 인벤토리) → 요청서로 택배 만들기 → 출하대(지급, 정문 옆)
	player.inventory.clear()
	rb.print_to = "inventory"
	var r: Dictionary = rb.requests[45]
	var n_cards: int = _card_count(app)
	rb.print_sheet(r["id"])   # 카드의 [출력] 버튼과 같아요
	await _frames(int(0.7 * PHYS_FPS))
	var sheet: Item = null
	for sl in player.inventory.slots:
		if sl != null and sl["item"] != null and sl["item"].id == "요청서":
			sheet = sl["item"]
	var printed: bool = sheet != null and r["state"] == "printed" and rb.locate(r["id"]) == "인벤토리"
	hud.close_computer()
	var parcel := Item.new("택배")
	parcel.request = sheet.request.duplicate(true)
	for n in r["items"]:
		for i in int(r["items"][n]):
			parcel.contents.append(n)
	player.inventory.remove("요청서", 1)   # 요청서는 결합기가 박스에 붙이며 써요
	var shelf: Shelf = f.get_at(Vector2i(46, 19))
	var onto: bool = shelf.try_insert(parcel, Vector2i(45, 19)) and rb.locate(r["id"]) == "출하대"
	f.paused = false
	f.speed = 4.0
	var w = main.workers.hire("초보 배달 아르바이트")
	w.round_trip = 8.0
	var saw_shipping := false
	for i in int(5.0 * PHYS_FPS):
		await get_tree().physics_frame
		saw_shipping = saw_shipping or r["state"] == "shipping"
		if r["state"] == "done":
			break
	var done: bool = saw_shipping and r["state"] == "done" and rb.unsettled == r["paid"] and r["paid"] > 0 and f.wallet.money == Wallet.START_MONEY
	_clear_workers()
	# 18:00: 최대치 60을 넘은 일반 요청이 소멸 (낮엔 '오늘 밤 소멸' 표시 대상)
	for i in 35:
		rb.requests.append(rb._make("normal", f.grade_info()))
	var doomed_n: int = rb.doomed().size()
	main.debug_time("1759")
	await _frames(int(1.5 * PHYS_FPS))
	var expired := 0
	for e in rb.requests:
		if e["state"] == "expired":
			expired += 1
	# 완료한 #46은 일반 요청이라 열린 일반 = 29 + 35 = 64 → 60을 넘은 4개 소멸
	var night_ok: bool = f.is_night() and doomed_n == 4 and expired == 4 and rb.open_normal().size() == 60
	main.debug_time("day")
	f.speed = 1.0
	f.paused = true
	_check("배달 요청 흐름: 1일차 필수 40 + 일반 30이 앱에 · 출력(인벤토리) · 택배를 출하대에 → 배달 직원 → 배송 중 → 완료 · 미정산 금액 · 18:00 소멸",
		badge_ok and listed and printed and onto and done and night_ok,
		"배지 %s · 앱 목록 %s(%d장) · 출력 %s · 출하대 %s · 완료 %s(미정산 %d) · 소멸 %s(%d)" % [str(badge_ok), str(listed), n_cards, str(printed), str(onto), str(done), rb.unsettled, str(night_ok), expired])

