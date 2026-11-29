extends Node2D
## 샌드박스 메인: 공장·화면·카메라·UI를 만들고 터치 입력을 처리해요.
## 조작 (플레이어 중심: 상호작용은 플레이어 주변 REACH칸, 설치·철거는 BUILD_RANGE칸 안에서)
##   이동            : WASD·방향키 / 왼쪽 아래 조이스틱 (Shift 또는 끝까지 밀면 달리기)
##   상호작용        : F · 오른쪽 아래 버튼 = 지금 대상 / 설비를 직접 탭(마우스 왼쪽) = 그 설비
##                    짧게 = 탭, 길게 = 꾹 (자세한 건 scripts/player/player.gd)
##   두 손가락·휠     : 확대·축소 0.5~3배 (설정에 저장). 카메라는 플레이어를 따라가요(데드존 1칸, 달리면 앞을 1.5칸)
##   둘러보기        : 조이스틱 영역 밖 월드를 누르자마자 끌기 (PC는 마우스 가운데 버튼). 떼고 1.5초 뒤 플레이어에게
##   설치 도구(메뉴 → 디버그 → 설치 팔레트): 탭 = 놓기, 레일·전선·파이프는 끌어서 깔기
##   모드: Z 일반 / V 공격 / X 이동 / C 철거 (오른쪽 아래 묶음 버튼과 같아요). 이동·철거·범위 선택은 scripts/player/edit_controller.gd
##   빈 칸 꾹 → 끌기 = 범위 선택 (모든 모드). Delete = 선택 철거 (조작 표: docs/CONTROLS.md)
##   PC(키보드·마우스)일 때는 마우스를 올린 칸이 상호작용 대상, 터치일 때는 바라보는 방향의 대상
## 키보드·마우스는 InputMap 액션(project.godot)으로 받아요.
##   move_* 이동 · run 달리기 · interact 상호작용 · cancel 취소 · rotate 회전
##   hotbar_1~9 핫바 고르기 · inventory 가방 · zoom_in/out(휠) 확대·축소 · mode_* 모드
##   debug 디버그 오버레이 · save_game 저장 (Ctrl+S)

const TILE := 32.0
const CAM_FOLLOW := 8.0         # 카메라가 플레이어를 따라가는 빠르기 (클수록 바짝)
const BUILD_RANGE := 8.0        # 설치·철거·이동 거리 (칸, 크리에이티브면 무제한)
const PLAYER_START := Vector2(40.5, 20.5)   # 처음 서 있는 칸 (정문 안쪽)
const Player := preload("res://scripts/player/player.gd")
const WorldCollision := preload("res://scripts/player/world_collision.gd")
const TargetMarker := preload("res://scripts/player/target_marker.gd")
const DropLayer := preload("res://scripts/view/drop_layer.gd")
const BuildController := preload("res://scripts/player/build_controller.gd")
const DustFx := preload("res://scripts/view/dust_fx.gd")
const EditController := preload("res://scripts/player/edit_controller.gd")
const EditLayer := preload("res://scripts/view/edit_layer.gd")
const WorkerManager := preload("res://scripts/workers/worker_manager.gd")
## 새 게임 시작 지급품 [이름, 개수]
const STARTER_KIT := [
	["나무 판자", 20], ["나사", 40], ["[설비] 레일 Mk1", 100],
	["[설비] 전선", 50], ["박스 테이프", 20], ["작은 택배 박스", 40],
]
const ZOOM_STEP := 1.1          # 휠 한 칸 확대 배율
const ZOOM_MIN := 0.5
const ZOOM_MAX := 3.0
const CAM_DEADZONE := 1.0       # 플레이어가 이만큼(칸) 움직여야 카메라가 따라가요
const LOOK_AHEAD := 1.5         # 달릴 때 진행 방향으로 앞을 보여주는 거리 (칸)
const LOOK_AHEAD_SPEED := 3.0   # 앞보기가 따라가는 빠르기
const LOOK_RETURN_SEC := 1.5    # 둘러보기·가장자리 이동 뒤 플레이어에게 돌아가기까지
const EDGE := 0.15              # 화면 가장자리 15%
const EDGE_PAN_CELLS := 6.0     # 가장자리에 닿았을 때 카메라 이동 (칸/초, 천천히)
const ZOOM_SAVE_SEC := 0.5      # 확대를 멈추고 이만큼 지나면 설정에 저장
const AUTOSAVE_SEC := 60.0      # 자동 저장 간격 (실제 시간)
const Sfx := preload("res://scripts/view/sfx.gd")
const DRAG_THRESHOLD := 14.0    # 이만큼 움직여야 탭이 아니라 끌기로 봐요
const SAVE_PATH := "user://save.json"
const CAM_START_ZOOM := 1.6     # 처음 확대 배율 (카메라가 플레이어를 따라가요)
const HUD := preload("res://scripts/view/hud.gd")
const WorldView := preload("res://scripts/view/world_view.gd")
const Demo := preload("res://scripts/demo.gd")
const DemoFactory := preload("res://scripts/demo_factory.gd")

var factory: Factory
var view
var cam: Camera2D
var hud
var player       # scripts/player/player.gd
var play_mode := PlayMode.new()   # 일반·이동·철거 모드는 여기 한 곳에서만
var build        # scripts/player/build_controller.gd (설비 아이템 설치)
var dust         # 설치 먼지 효과
var edit         # scripts/player/edit_controller.gd (이동·철거·범위 선택)
var workers      # scripts/workers/worker_manager.gd (아르바이트 직원)
var cam_pan := Vector2.ZERO      # 둘러보기·가장자리로 민 카메라 (LOOK_RETURN_SEC 뒤 돌아와요)
var cam_pan_hold := false        # 둘러보기 손가락을 누르고 있는 동안 돌아오지 않아요
var sfx                          # scripts/view/sfx.gd (효과음 자리)
var _cam_focus := Vector2.ZERO   # 데드존을 지난 따라가기 점
var _cam_smooth := Vector2.ZERO  # 반올림 전 카메라 위치
var _look := Vector2.ZERO        # 앞보기
var _pan_idle := 0.0
var _zoom_save_t := -1.0
var _mid_drag := false           # PC: 가운데 버튼 둘러보기
var _autosave_t := 0.0
var _save_task := -1              # 자동 저장: 글로 바꾸고 쓰는 건 다른 스레드에서 (게임이 멈칫하지 않게)
var save_path := SAVE_PATH   # 테스트는 다른 파일을 써요

var tool: String = "view"          # view / build
var build_def: String = "레일 Mk1"
var rot: int = 0

var _touches := {}
var _drag_start := Vector2.ZERO
var _moved := false
var _multi := false
var _last_cell := Vector2i(0, 0)
var _pinch_dist := 0.0


func _ready() -> void:
	factory = Factory.new()
	factory.name = "Factory"
	factory.room = Room.new()
	add_child(factory)
	view = WorldView.new()
	view.factory = factory
	add_child(view)
	var walls := WorldCollision.new()
	walls.factory = factory
	view.add_child(walls)
	var drops := DropLayer.new()
	drops.world = view
	view.add_actor(drops)
	workers = WorkerManager.new()
	workers.factory = factory
	view.add_actor(workers)
	player = Player.new()
	player.factory = factory
	factory.requests.player_inv = player.inventory   # 요청서 출력 위치 '내 인벤토리'
	player.position = PLAYER_START * TILE
	view.add_actor(player)
	var marker := TargetMarker.new()
	marker.player = player
	view.add_actor(marker)
	dust = DustFx.new()
	view.add_actor(dust)
	build = BuildController.new()
	build.main = self
	build.factory = factory
	build.player = player
	build.view = view
	add_child(build)
	player.build_hold.connect(build.begin)
	sfx = Sfx.new()
	add_child(sfx)
	edit = EditController.new()
	edit.main = self
	edit.factory = factory
	edit.player = player
	edit.view = view
	add_child(edit)   # 설치 조종 다음: 옮기는 미리보기가 설치 미리보기를 덮어써요
	var edit_layer := EditLayer.new()
	edit_layer.edit = edit
	view.add_actor(edit_layer)
	cam = Camera2D.new()
	cam.zoom = Vector2(CAM_START_ZOOM, CAM_START_ZOOM)
	add_child(cam)
	snap_camera()
	player.hotbar_changed.connect(_on_hotbar_changed)
	cam.make_current()
	hud = HUD.new()
	hud.main = self
	add_child(hud)
	var z := clampf(hud.settings.zoom, ZOOM_MIN, ZOOM_MAX)   # 저장해 둔 확대
	cam.zoom = Vector2(z, z)
	# 저장 파일이 있으면 그대로 이어서, 없으면 빈 큰방(지형 + 지급 설비) + 시작 지급품으로 시작해요
	if not _load_file():
		new_room(false)
		give_starter_kit()


func give_starter_kit() -> void:
	for e in STARTER_KIT:
		player.inventory.add(e[0], e[1])


func _notification(what: int) -> void:
	## 안드로이드 뒤로 가기 = 취소 (컴퓨터 화면·창 닫기 등). 앱이 바로 꺼지지 않게 project.godot에서 quit_on_go_back을 껐어요
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		cancel()


func _exit_tree() -> void:
	_wait_save()
	Art.clear_cache()


# ---------- 큰방 ----------

func new_room(with_demo: bool, real_factory := false) -> void:
	## 큰방을 처음 상태로: 쓰레기 더미·물 샘 + 지급 설비 (+ 예시 공장)
	## real_factory: 쓰레기 더미에서 시작하는 진짜 공장 예시 (아니면 무한 공급기를 쓰는 설비 시험장)
	factory.clear_all()
	factory.room.build_fixed(factory)
	factory.room.build_given(factory)
	if with_demo:
		if real_factory:
			DemoFactory.build(factory)
		else:
			Demo.build(factory)
	_reset_player()
	hud.close_info()


func _reset_player() -> void:
	player.cancel()
	player.position = PLAYER_START * TILE
	player.velocity = Vector2.ZERO
	snap_camera()


func clear_room() -> void:
	## 비우기: 지울 수 없는 지형 설비만 남겨요
	factory.clear_all()
	factory.room.build_fixed(factory)
	hud.close_info()


func begin_move(b) -> void:
	## 정보창 [이동]: 이동 모드로 바꾸고 그 설비를 선택해, 다음에 월드를 누른 곳에서 들어요
	play_mode.set_mode(PlayMode.Mode.MOVE)
	edit.move_one(b)


func hire_worker(def_name: String) -> void:
	## 디버그 메뉴 '시험용 고용' (돈·인원 제한·수당 없이). 낮이면 정문 안쪽에서 바로, 밤이면 다음 날 출근
	var w = workers.hire(def_name)
	hud.show_message(("%s을(를) 시험용으로 고용했어요" % w.title) if w != null else "시험용 직원은 내일 09:00에 출근해요")


func break_random() -> void:
	var b = factory.break_random()
	hud.show_message(("%s이(가) 고장 났어요" % b.name) if b != null else "고장 낼 설비가 없어요")


# ---------- 디버그: 시간·돈·등급·시드 ----------

func debug_time(kind: String) -> void:
	var c: DayCycle = factory.day_cycle
	match kind:
		"hour":
			c.advance(DayCycle.HOUR_SEC)   # 게임 1시간 = 실제 133.3초
		"1759":
			c.skip_to(17 * 60 + 59)
		"night":
			c.start_night()
		"day":
			if not c.start_next_day(true):
				hud.show_message("이미 낮이에요")
				return
	hud.show_message("%d일차 %s" % [c.day_index, "밤" if c.is_night() else GameClock.text(c.time)])


func debug_order_settings() -> void:
	## 예전 작업 컴퓨터 '주문 설정'(시험 요청서 자동 출력)은 디버그로: 작업 컴퓨터 정보창을 바로 열어요
	for b in factory.buildings:
		if b is WorkComputer:
			hud.open_info(b)
			return
	hud.show_message("작업 컴퓨터가 없어요")


func debug_auto_print() -> void:
	factory.requests.auto_unlocked = not factory.requests.auto_unlocked
	hud.show_message("자동·전부 출력 잠금 %s" % ("풀림 (디버그)" if factory.requests.auto_unlocked else "등급대로"))


func debug_money(amount: int) -> void:
	var w: Wallet = factory.wallet
	if amount >= 0:
		w.add(amount, "디버그")
	elif not w.spend(-amount, "디버그"):
		w.spend(w.money, "디버그")   # 모자라면 0까지만
	hud.show_message("돈 %s원" % _won(w.money))


func debug_grade() -> void:
	factory.set_grade(factory.grade % Factory.GRADE_MAX + 1)
	var g: Dictionary = factory.grade_info()
	hud.show_message("공장 등급 %d · 하루 요청 %d · 고용 %d명" % [factory.grade, int(g.get("daily_requests", 0)), int(g.get("hire_limit", 0))])


func debug_seed() -> void:
	factory.set_seed_fixed(not factory.seed_fixed)
	hud.show_message("시드 고정 %s" % ("켬 (%d)" % Factory.FIXED_SEED if factory.seed_fixed else "끔"))


static func _won(n: int) -> String:
	## 50000 → 50,000
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func screen_to_world(sp: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * sp


func toggle_creative() -> void:
	factory.creative = not factory.creative
	hud.show_message("크리에이티브 %s" % ("켬: 어디든 설치·철거" if factory.creative else "끔: 큰방 규칙"))


# ---------- 저장·불러오기 ----------

func save_game(auto := false) -> void:
	## 공장(설비·레일 위 물건·바닥 아이템·시계) + 플레이어(위치·인벤토리) + 직원.
	## 저장할 내용은 지금 바로 모으고(가벼워요), JSON 글로 바꿔 쓰는 건 자동 저장이면 다른 스레드에서 해요
	_autosave_t = 0.0
	var data := factory.to_save()
	data["player"] = player.to_save()
	data["workers"] = workers.to_save()
	_wait_save()
	if auto:
		_save_task = WorkerThreadPool.add_task(_write_save.bind(save_path, data), false, "autosave")
		hud.show_message("자동 저장")
		return
	var err := _write_save(save_path, data)
	if err != OK:
		hud.show_message("저장 실패: %s" % error_string(err))
		return
	hud.show_message("저장했어요 (설비 %d개)" % factory.buildings.size())


func _write_save(path: String, data: Dictionary) -> int:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data))
	file.close()
	return OK


func _wait_save() -> void:
	## 앞선 자동 저장이 쓰는 중이면 끝날 때까지 (나중 저장을 덮어쓰지 않게)
	if _save_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_save_task)
		_save_task = -1


func load_game() -> void:
	if _load_file():
		hud.close_info()
		hud.show_message("불러왔어요 (설비 %d개)" % factory.buildings.size())
	else:
		hud.show_message("불러올 저장 파일이 없어요")


func _load_file() -> bool:
	_wait_save()
	if not FileAccess.file_exists(save_path):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not factory.load_save(data):
		push_warning("저장 파일을 읽지 못했어요: " + save_path)
		return false
	if int(data.get("version", 0)) < 6:
		factory.room.add_missing_given(factory)   # 버전 6 전 저장: 그 뒤에 생긴 지급 설비(작업대)를 빈 자리에 놓아요 (일부러 치운 건 다시 안 놓아요)
	if data.has("player"):
		player.load_save(data["player"])
		snap_camera()
	workers.load_save(data.get("workers", []))
	return true


func cancel() -> void:
	## Esc·오른쪽 클릭: 가방·메뉴 닫기 → 일반 모드로 → 하던 일·손에 든 것 내려놓기 → 설치 취소 → 정보 패널 닫기
	if hud.close_computer() or hud.close_inventory() or hud.close_menu() or hud.close_worker():
		return
	if build.cancel_build():
		return
	if edit.cancel():
		return
	if play_mode.mode != PlayMode.Mode.NORMAL:
		play_mode.set_mode(PlayMode.Mode.NORMAL)
		return
	if player.action != "" or player.hotbar >= 0:
		player.cancel()
	elif tool != "view":
		set_tool("view")
	else:
		hud.close_info()


# ---------- 도구 ----------

func set_tool(t: String) -> void:
	tool = t
	if t != "build":
		view.ghost = {}
	if t != "view":
		view.selected = null
	hud.refresh_tool_buttons()


func select_build(def_name: String) -> void:
	build_def = def_name
	set_tool("build")


func rotate_tool() -> void:
	if edit.moving():
		edit.rotate()   # 옮기는 중: 그 설비 방향
		return
	if build.held_def() != "":
		build.rotate()   # 설비를 들었으면: 설치 방향 (두 점 설치 중이면 꺾는 방향)
		return
	rot = (rot + 1) % 4
	if tool == "view" and view.selected != null and view.selected.size == Vector2i.ONE:
		factory.rotate_conveyor(view.selected, (view.selected.rot + 1) % 4)
	if not view.ghost.is_empty():
		view.ghost["rot"] = rot
		_update_ghost(view.ghost["pos"])


func is_drag_def() -> bool:
	return bool(DB.buildings[build_def].get("drag", false))


func screen_to_cell(sp: Vector2) -> Vector2i:
	var wp: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * sp
	return Vector2i(floori(wp.x / TILE), floori(wp.y / TILE))


func _update_ghost(c: Vector2i) -> void:
	if tool != "build":
		return
	var def: Dictionary = DB.buildings[build_def]
	view.ghost = {"def": def, "pos": c, "rot": rot, "ok": factory.can_place(def, c, rot) and in_build_range(c)}


func in_build_range(c: Vector2i) -> bool:
	## 설치·철거는 플레이어 주변에서만 (크리에이티브면 어디든)
	if factory.creative:
		return true
	return (Vector2(c) + Vector2(0.5, 0.5)).distance_to(player.position / TILE) <= BUILD_RANGE


func _place(c: Vector2i) -> void:
	if in_build_range(c):
		factory.place(build_def, c, rot)
	_update_ghost(c)


func _tap(sp: Vector2) -> void:
	var c := screen_to_cell(sp)
	match tool:
		"view":
			far_tap(sp)
		"build":
			if not is_drag_def():
				_place(c)


func far_tap(sp: Vector2) -> void:
	## 일반 모드 탭: 손 닿는 설비는 누를 때 이미 처리했어요. 여기 오는 건 멀리 있는 설비
	var b = factory.get_at(screen_to_cell(sp))
	if b != null and (play_mode.mode == PlayMode.Mode.NORMAL or play_mode.mode == PlayMode.Mode.ATTACK) and not player.in_reach(b):
		player.blink(b)
		hud.show_message("가까이 가야 해요")


func _drag_path(c: Vector2i) -> void:
	## 손가락이 지나간 칸마다 레일을 놓고, 지나온 방향으로 레일 방향을 맞춰요
	var guard := 0
	while _last_cell != c and guard < 200:
		guard += 1
		var diff := c - _last_cell
		var step := Vector2i(signi(diff.x), 0) if absi(diff.x) >= absi(diff.y) else Vector2i(0, signi(diff.y))
		var r: int = Building.DIRV.find(step)
		var def: Dictionary = DB.buildings[build_def]
		if def["kind"] not in Factory.LAYER_KINDS:
			var prev = factory.get_at(_last_cell)
			if prev != null and prev.name == build_def and prev.is_conveyor():
				factory.rotate_conveyor(prev, r)
			rot = r
		_last_cell += step
		_place(_last_cell)


# ---------- 입력 ----------

func _process(dt: float) -> void:
	# 이동: 키보드 + 조이스틱. Ctrl+S의 S가 move_down으로 잡히지 않게 Ctrl을 누르는 동안은 멈춰요
	var v := Vector2.ZERO
	if not Input.is_key_pressed(KEY_CTRL):
		v = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	v += hud.joystick.vector
	# 정보창이 열린 동안 플레이어는 멈춰요 (PC는 WASD를 누르면 창이 닫혀요)
	player.move_input = Vector2.ZERO if hud.info_open() or hud.computer_open() else v.limit_length(1.0)   # 컴퓨터 화면에서도 멈춰요
	player.run = Input.is_action_pressed("run") or hud.joystick.is_running()
	# PC: 마우스를 올린 칸이 상호작용 대상 (UI 위면 없음)
	player.use_aim = not hud.touch_mode
	if player.use_aim:
		var mp := get_viewport().get_mouse_position()
		player.aim = null if hud.is_over_ui(mp) else factory.get_at(screen_to_cell(mp))
	update_camera(dt)
	_autosave_t += dt
	if _autosave_t >= AUTOSAVE_SEC:
		save_game(true)   # 1분마다 자동 저장
	if tool == "build" and not view.ghost.is_empty():
		_update_ghost(view.ghost["pos"])   # 걸어가면 설치 가능 거리가 바뀌어요


# ---------- 카메라 ----------

func update_camera(dt: float) -> void:
	## 데드존 1칸 따라가기 + 달릴 때 앞보기 + 둘러보기(cam_pan). 화면 픽셀에 맞춰 반올림해 떨림이 없게
	var d: Vector2 = player.position - _cam_focus
	var dz := CAM_DEADZONE * TILE
	if d.length() > dz:
		_cam_focus += d - d.normalized() * dz
	var want := Vector2.ZERO
	if player.run and player.velocity.length() > 4.0:
		want = player.velocity.normalized() * LOOK_AHEAD * TILE
	_look = _look.lerp(want, 1.0 - exp(-LOOK_AHEAD_SPEED * dt))
	if cam_pan_hold:
		_pan_idle = 0.0
	else:
		_pan_idle += dt
	if _pan_idle >= LOOK_RETURN_SEC:
		cam_pan = cam_pan.lerp(Vector2.ZERO, 1.0 - exp(-CAM_FOLLOW * dt))
	_cam_smooth = _cam_smooth.lerp(_cam_focus + _look + cam_pan, 1.0 - exp(-CAM_FOLLOW * dt))
	var z := cam.zoom.x
	cam.position = (_cam_smooth * z).round() / z
	if _zoom_save_t >= 0.0:
		_zoom_save_t -= dt
		if _zoom_save_t < 0.0:
			hud.settings.zoom = z
			hud.settings.save_file()


func snap_camera() -> void:
	## 순간이동(시작·불러오기): 카메라도 바로 플레이어에게
	_cam_focus = player.position
	_cam_smooth = player.position
	_look = Vector2.ZERO
	cam_pan = Vector2.ZERO
	cam.position = player.position


func look_drag(screen_delta: Vector2) -> void:
	## 둘러보기: 손가락이 끈 만큼 화면이 따라와요 (지연 없이)
	var w := screen_delta / cam.zoom.x
	cam_pan += w
	_cam_smooth += w
	_pan_idle = 0.0


func edge_pan(sp: Vector2, dt: float) -> void:
	## 설치·이동·범위 선택 중 손가락·미리보기가 화면 가장자리 15%에 닿으면 그쪽으로 천천히
	var vs := get_viewport().get_visible_rect().size
	var d := Vector2.ZERO
	if sp.x < vs.x * EDGE:
		d.x = -1.0
	elif sp.x > vs.x * (1.0 - EDGE):
		d.x = 1.0
	if sp.y < vs.y * EDGE:
		d.y = -1.0
	elif sp.y > vs.y * (1.0 - EDGE):
		d.y = 1.0
	if d != Vector2.ZERO:
		cam_pan += d * EDGE_PAN_CELLS * TILE * dt
		_pan_idle = 0.0


func cell_to_screen(c: Vector2i) -> Vector2:
	return get_viewport().get_canvas_transform() * ((Vector2(c) + Vector2(0.5, 0.5)) * TILE)


func _unhandled_input(event: InputEvent) -> void:
	if hud.guarding() and not (event is InputEventKey):
		return   # 창을 막 닫은 손가락의 나머지 입력 (월드를 같이 누르지 않게)
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_MIDDLE:
		_mid_drag = event.pressed   # PC 둘러보기: 가운데 버튼 끌기
		cam_pan_hold = _mid_drag
		return
	if event is InputEventMouseMotion and _mid_drag:
		look_drag(-(event as InputEventMouseMotion).relative)
		return
	if event is InputEventScreenTouch:
		_on_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_on_drag(event as InputEventScreenDrag)
	elif _handle_actions(event):
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and tool == "build" and _touches.is_empty():
		var mm := event as InputEventMouseMotion
		if not hud.is_over_ui(mm.position):
			_update_ghost(screen_to_cell(mm.position))


func _on_hotbar_changed() -> void:
	## 핫바에서 설비를 고르면 일반 모드로 돌아가요
	if player.held_id().begins_with("[설비]"):
		play_mode.set_mode(PlayMode.Mode.NORMAL)


func _input(event: InputEvent) -> void:
	## 입력 방식 자동 전환: 진짜 터치면 터치 UI(조이스틱), 키보드·마우스를 쓰면 조이스틱을 숨겨요.
	## (마우스에서 흉내 낸 터치·터치에서 흉내 낸 마우스는 DEVICE_ID_EMULATION이라 무시해요)
	# 범위 선택·옮기기·철거 게이지·둘러보기 중인 손가락은 UI(조이스틱 등) 위를 지나가도 놓치지 않게 먼저 받아요
	if (event is InputEventScreenDrag or (event is InputEventScreenTouch and not event.pressed)) and edit.capturing() and edit.owns(event.index):
		if event is InputEventScreenDrag:
			_on_drag(event as InputEventScreenDrag)
		else:
			_on_touch(event as InputEventScreenTouch)
		get_viewport().set_input_as_handled()
		return
	if hud.settings.input_mode != "auto" or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		if not hud.touch_mode:
			hud.set_touch_mode(true)
	elif event is InputEventKey or event is InputEventMouseButton:
		if hud.touch_mode:
			hud.set_touch_mode(false)


func _handle_actions(event: InputEvent) -> bool:
	## InputMap 액션 처리. 처리했으면 true
	if event.is_echo():
		return false
	if hud.info_open():
		for a in ["move_up", "move_down", "move_left", "move_right"]:
			if event.is_action_pressed(a):
				hud.close_info()
				return true
	if event.is_action_pressed("save_game", false, true):
		save_game()
	elif event.is_action_pressed("zoom_in"):
		_zoom_at(ZOOM_STEP, _event_pos(event))
	elif event.is_action_pressed("zoom_out"):
		_zoom_at(1.0 / ZOOM_STEP, _event_pos(event))
	elif event.is_action_pressed("mode_normal"):
		play_mode.set_mode(PlayMode.Mode.NORMAL)
	elif event.is_action_pressed("mode_attack"):
		play_mode.set_mode(PlayMode.Mode.ATTACK)
	elif event.is_action_pressed("mode_move"):
		play_mode.set_mode(PlayMode.Mode.MOVE)
	elif event.is_action_pressed("mode_deconstruct"):
		play_mode.set_mode(PlayMode.Mode.DECONSTRUCT)
	elif event.is_action_pressed("cancel"):
		cancel()
	elif event.is_action_pressed("delete_selection"):
		edit.deconstruct_selection()
	elif event.is_action_pressed("interact") and not (event is InputEventMouseButton):
		# 마우스 왼쪽은 터치 흉내(emulate_touch_from_mouse)로 _on_touch에서 처리돼요.
		# F 키: 플레이어가 지금 바라보는 대상과 상호작용 (누르는 시간으로 탭·꾹을 나눠요). 이동·철거 모드는 edit가
		if not edit.button_press():
			player.action_press()
	elif event.is_action_released("interact") and not (event is InputEventMouseButton):
		if edit.button_active():
			edit.button_release(false)
			return true
		if build.active:
			build.release(false)
		player.action_release()
	elif event.is_action_pressed("rotate"):
		rotate_tool()
	elif event.is_action_pressed("inventory"):
		hud.toggle_inventory()
	elif event.is_action_pressed("debug"):
		hud.toggle_debug()
	else:
		for i in range(1, 10):
			if event.is_action_pressed("hotbar_%d" % i):
				player.select_hotbar(i - 1)
				return true
		return false
	return true


func _event_pos(event: InputEvent) -> Vector2:
	if event is InputEventMouse:
		return (event as InputEventMouse).position
	return get_viewport().get_visible_rect().size * 0.5


func _on_touch(e: InputEventScreenTouch) -> void:
	# 설치 모드 중 월드 터치 = 그 칸으로 미리보기 (짧은 탭 = 회전)
	if build.active and not hud.is_over_ui(e.position):
		if e.pressed:
			build.world_press(e.index, e.position)
		else:
			build.world_release(e.index, e.position)
		return
	# PC(키보드·마우스)로 설비를 들었으면: 왼쪽 클릭 = 마우스 칸에 설치 (레일은 두 번으로 A→B, 연속 설치면 끌기)
	if not hud.touch_mode and build.busy() and not hud.is_over_ui(e.position) and tool == "view":
		if e.pressed:
			build.pc_press()
		else:
			build.pc_release()
		return
	if e.pressed:
		if _touches.is_empty() and hud.is_over_ui(e.position):
			return
		if edit.busy():
			edit.second_press(e.index)   # 철거 게이지·옮기기·범위 선택 중 다른 손가락 (짧은 탭 = 회전)
			return
		_touches[e.index] = e.position
		if _touches.size() == 1:
			_drag_start = e.position
			_moved = false
			_multi = false
			_last_cell = screen_to_cell(e.position)
			_update_ghost(_last_cell)
			if tool == "build" and is_drag_def():
				_place(_last_cell)
			elif tool == "view":
				# 탭·꾹·끌기 판정과 모드별 동작은 edit가 (일반 모드 손 닿는 설비는 플레이어에게 넘겨요)
				edit.world_press(e.index, e.position)
		elif _touches.size() == 2:
			_multi = true
			edit.abort()
			_start_pinch()
	else:
		if edit.second_release(e.index):
			return
		if not _touches.has(e.index):
			return
		_touches.erase(e.index)
		if edit.owns(e.index):
			edit.world_release(e.index, e.position)
		elif _touches.is_empty():
			if not _moved and not _multi:
				_tap(e.position)
		elif _touches.size() == 1:
			_pinch_dist = 0.0


func _on_drag(e: InputEventScreenDrag) -> void:
	if build.world_drag(e.index, e.position):
		return
	if edit.world_drag(e.index, e.position):
		return
	if not _touches.has(e.index):
		return
	_touches[e.index] = e.position
	if _touches.size() >= 2:
		_do_pinch()
		return
	if _multi:
		return
	if not _moved and (e.position - _drag_start).length() > DRAG_THRESHOLD:
		_moved = true
	if not _moved:
		return
	var c := screen_to_cell(e.position)
	if tool == "build" and is_drag_def():
		_drag_path(c)



func _pinch_points() -> Array:
	var pts := []
	for k in _touches:
		pts.append(_touches[k])
		if pts.size() == 2:
			break
	return pts


func _start_pinch() -> void:
	var p := _pinch_points()
	_pinch_dist = (p[0] - p[1]).length()


func _do_pinch() -> void:
	var p := _pinch_points()
	var d: float = (p[0] - p[1]).length()
	var center: Vector2 = (p[0] + p[1]) * 0.5
	if _pinch_dist > 1.0:
		_zoom_at(d / _pinch_dist, center)
	_pinch_dist = d


func _zoom_at(f: float, _sp: Vector2) -> void:
	## 카메라가 플레이어를 따라가니 확대·축소는 플레이어 중심으로 해요
	var z := clampf(cam.zoom.x * f, ZOOM_MIN, ZOOM_MAX)
	cam.zoom = Vector2(z, z)
	_zoom_save_t = ZOOM_SAVE_SEC
