extends CanvasLayer
## 화면 UI (모바일 가로 화면 기준, PC도 같은 화면).
## 픽셀 UI 테마(scripts/view/ui_theme.gd · assets/ui/pixel_theme.tres), 기준 해상도 1600×900에서
## 본문 24 · 작은 글씨 20 · 제목 36, 버튼 최소 88(핫바 104 · 모드 104 · 회전 96 · 상호작용 지름 176), 간격 12,
## 화면 가장자리 여백 48 (폰에서 엄지·둥근 모서리에 걸리지 않게, 실제 폰에서 버튼 1cm 안팎).
##   왼쪽 위    : 보유 돈(동전 + '₩ 123,450', 굴러가는 숫자·동전 연출) → 그 아래 직원 아이콘 줄 → 직원 카드
##   가운데 위  : 상호작용 대상 이름·상태 (알약 모양) → 알림 → 범위 선택 바
##   오른쪽 위  : 시계(해/달, 'D-1 · 13:20' + 오늘 배달 수) · 일시정지 · 속도 · 메뉴, 그 아래 모드 글씨
##   밤(18:00~)  : 시계 자리에 '밤', 속도·일시정지 잠김 (정산·다음 날은 20단계, 지금은 디버그 '바로 낮')
##   왼쪽 아래  : 떠 있는 조이스틱 영역 (화면 왼쪽 35% × 아래 60%, 터치 입력일 때만), 그 바로 오른쪽 핫바 위에 회전 버튼
##   여백: 왼쪽·오른쪽 MARGIN 48, 위·아래 EDGE_Y 12
##   가운데 아래: HP·스테미나 바(숫자) → 핫바 9칸 + 가방 버튼 (칸 80)
##   오른쪽 아래: 상호작용 버튼(큰 원, 모서리에서 ACTION_INSET만큼 안쪽), 둘레에 부채꼴로 모드 버튼 [일반][공격][이동][철거]
##   조이스틱·핫바·가방·모드 버튼은 멀티터치: 움직이는 중에도 다른 손가락으로 눌러요
##   화면 가장자리: 공격 모드 주황 · 이동 모드 파랑 · 철거 모드 빨강 테두리, 화면 밖 사건 화살표(노랑 = 고장)
## 모든 UI는 root 하나 아래에 두고, root가 UI 확대(80~150%)와 안전 영역(노치)을 맞춰요.
## 시뮬레이션·플레이어 상태는 읽기만 하고, 바꿀 때는 main·player·factory·PlayMode의 함수를 불러요.

var main = null

const MARGIN := 48.0             # 왼쪽·오른쪽 가장자리 여백 (폰 둥근 모서리·쥐는 손에 걸리지 않게)
const EDGE_Y := 12.0             # 위·아래 가장자리 여백 (가로 화면은 위아래에 손이 안 닿아서 조금만)
const BTN_H := 88.0              # 버튼 최소 크기 (엄지)
const GAP := 12.0                # 버튼 사이 간격
const ACTION_RADIUS := 88.0      # 상호작용 버튼 반지름 (지름 176)
const ROTATE_RADIUS := 52.0      # 회전 버튼 (지름 104): 왼쪽 아래, 조이스틱 쪽 엄지로
const ACTION_INSET := Vector2(120.0, 96.0)   # 상호작용 버튼을 오른쪽 아래 모서리에서 이만큼 안쪽(왼쪽 위)으로: 설치하며 끌 손가락 자리
const HP_GAP := 12.0             # HP 바와 핫바 사이
const TOP_ROW := EDGE_Y + BTN_H + GAP   # 위쪽 첫 줄 아래
const INFO_W := 0.4               # 정보창 폭 (화면 폭 비율, 가운데 왼쪽)
const INFO_GAP := 8.0              # 정보창과 인벤토리 사이 반 간격
const InfoPanel := preload("res://scripts/view/info_panel.gd")
const HandBenchPanel := preload("res://scripts/view/hand_bench_panel.gd")
const DragScroll := preload("res://scripts/view/drag_scroll.gd")
const MSG_SEC := 2.5             # 알림 글씨가 떠 있는 시간
const REFRESH_SEC := 0.1         # 대상 이름·시계 갱신 간격
const SPEEDS := [1.0, 2.0, 4.0, 8.0]
const DebugOverlay := preload("res://scripts/view/debug_overlay.gd")
const FloatJoystick := preload("res://scripts/view/float_joystick.gd")
const ActionButton := preload("res://scripts/view/action_button.gd")
const ModeBar := preload("res://scripts/view/mode_bar.gd")
const ModeBorder := preload("res://scripts/view/mode_border.gd")
const HpBar := preload("res://scripts/view/hp_bar.gd")
const Hotbar := preload("res://scripts/view/hotbar.gd")
const InventoryPanelScene := preload("res://scenes/inventory_panel.tscn")
const PressFx := preload("res://scripts/view/press_fx.gd")
const UiTheme := preload("res://scripts/view/ui_theme.gd")
const MoneyPanel := preload("res://scripts/view/money_panel.gd")
const CoinFx := preload("res://scripts/view/coin_fx.gd")
const WorkerRow := preload("res://scripts/view/worker_row.gd")
const EdgeArrows := preload("res://scripts/view/edge_arrows.gd")
const ComputerScreen := preload("res://scripts/view/computer/computer_screen.gd")
const COMPUTER := "작업 컴퓨터"   # 이 설비를 탭하면 정보창 대신 게임 속 컴퓨터 화면

var settings := Settings.new()
var root: Control
var touch_mode := false

var target_label: Label
var target_panel: PanelContainer
var top_right: HBoxContainer
var clock_label: Label
var clock_icon: TextureRect     # 해 / 달
var money_panel                 # money_panel.gd
var coin_fx                     # coin_fx.gd
var worker_row                  # worker_row.gd
var edge_arrows                 # edge_arrows.gd
var toast_panel: PanelContainer
var computer                    # computer_screen.gd (게임 속 컴퓨터)
var ship_label: Label
var worker_panel: PanelContainer
var worker_shown = null         # 정보창에 보여주는 직원
var _worker_labels: Array = []  # [이름, 종류, 상태, 처리 수]
var _zone_btn: Button
var pause_btn: Button
var speed_btn: Button
var mode_label: Label
var mode_panel: PanelContainer
var toast: Label
var joystick              # float_joystick.gd (조이스틱 영역)
var action_btn            # action_button.gd
var rotate_btn            # action_button.gd (작은 원)
var mode_bar              # mode_bar.gd
var border                # mode_border.gd
var bottom_box: VBoxContainer
var hotbar
var inventory_panel
var debug_overlay
var palette: PanelContainer
var cat_box: HBoxContainer
var item_box: HBoxContainer
var current_cat := ""

var info                  # info_panel.gd (설비 정보창)
var bench_panel           # hand_bench_panel.gd (작업대 전용 창, 정보창 자리)
var backdrop: Control     # 정보창이 열린 동안 두 창 바깥 탭 받기
var fly_layer             # 옮겨지는 아이템 연출
var hold_ring             # 손가락 아래 꾹 게이지
var sel_bar: PanelContainer   # 범위 선택 바
var sel_label: Label
var sel_decon                 # InfoPanel.HoldButton

var menu_panel: PanelContainer
var _menu_tabs := {}
var _menu_pages := {}
var _menu_labels := {}

var _msg_t := 0.0
var _refresh_t := 0.0

## 닫기 보호막: 창이 닫힌 직후 그 손가락의 남은 입력(흉내 낸 마우스 누름·떼기)이
## 새로 드러난 핫바·모드 버튼·월드를 같이 누르지 않게, 손을 다 뗄 때까지(최소 GUARD_SEC) 화면 전체를 막아요.
const GUARD_SEC := 0.2
const GUARD_MAX := 1.0    # 떼기를 놓쳐도(앱 전환 등) 이 시간이 지나면 풀어요
const FIT_EDGE := 16.0    # 떠 있는 창과 화면 가장자리 사이 최소 여백
var guard: Control
var _guard_t := 0.0
var _guard_age := 0.0
var _fingers := {}        # 지금 화면을 누르고 있는 진짜 손가락


func _ready() -> void:
	settings.load_file()
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := UiTheme.load_theme()   # 픽셀 UI 테마 (도트 글꼴이 있으면 붙여요)
	root.theme = th
	get_tree().root.theme = th
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(root)
	_build_border()
	edge_arrows = EdgeArrows.new()
	edge_arrows.main = main
	root.add_child(edge_arrows)
	_build_joystick()
	_build_top_left()
	_build_top_right()
	_build_toast()
	_build_sel_bar()
	_build_worker_panel()
	_build_palette()
	_build_bottom()
	_build_action()
	_build_info()
	_build_inventory()
	_build_menu()
	fly_layer = FlyLayer.new()
	root.add_child(fly_layer)
	coin_fx = CoinFx.new()
	root.add_child(coin_fx)
	coin_fx.arrived.connect(func() -> void: money_panel.pop())
	main.factory.wallet.money_changed.connect(_on_money_changed)
	main.factory.staff.quit.connect(func(e) -> void: show_message("%s 님이 수당을 두 번 못 받아 떠났어요" % e["name"]))
	computer = ComputerScreen.new()   # 맨 위: 열리면 HUD를 덮어요 (돈·시계는 컴퓨터 작업표시줄에)
	computer.main = main
	root.add_child(computer)
	hold_ring = HoldRing.new()
	hold_ring.edit = main.edit
	root.add_child(hold_ring)
	guard = Control.new()   # 맨 위
	guard.set_anchors_preset(Control.PRESET_FULL_RECT)
	guard.mouse_filter = Control.MOUSE_FILTER_STOP
	guard.visible = false
	root.add_child(guard)
	for w in [info, bench_panel, inventory_panel, menu_panel, computer, worker_panel, palette]:
		w.visibility_changed.connect(_on_window_visibility.bind(w))
	# 떠 있는 창은 화면보다 크면 줄이고, 화면 밖으로 나가면 안으로 밀어요
	for w in [inventory_panel, menu_panel, worker_panel, palette]:
		w.resized.connect(_fit_window.bind(w), CONNECT_DEFERRED)
		w.visibility_changed.connect(_fit_window.bind(w), CONNECT_DEFERRED)
	# 모든 버튼에 누름 효과 (나중에 생기는 버튼·칸도)
	_attach_fx(root)
	get_tree().node_added.connect(_on_node_added)
	get_viewport().size_changed.connect(apply_layout)
	apply_layout()
	match settings.input_mode:
		"touch":
			set_touch_mode(true)
		"keyboard":
			set_touch_mode(false)
		_:
			set_touch_mode(DisplayServer.is_touchscreen_available())
	_select_category(DB.building_categories[0])


func _btn(text: String, cb: Callable, min_w := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(maxf(min_w, BTN_H), BTN_H)   # 최소 72 (엄지)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _corner(c: Control, ax: float, ay: float, grow_x: int, grow_y: int, off := Vector2.ZERO) -> void:
	## c를 root의 (ax, ay) 지점(0~1)에서 off만큼 떨어진 곳에 붙여요. grow: 그 점에서 어느 쪽으로 커질지
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = off.x
	c.offset_right = off.x
	c.offset_top = off.y
	c.offset_bottom = off.y
	c.grow_horizontal = grow_x
	c.grow_vertical = grow_y


# ---------- 화면 크기 · UI 확대 · 안전 영역 ----------

func apply_layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	var tl := Vector2.ZERO
	var br := Vector2.ZERO
	if OS.has_feature("mobile"):
		# 노치·둥근 모서리: 안전 영역을 뷰포트 좌표로 바꿔 여백으로 써요
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var win := Vector2(DisplayServer.window_get_size())
		if win.x > 0 and win.y > 0 and safe.size.x > 0:
			var k := vp / win
			tl = safe.position * k
			br = (win - safe.end) * k
	var s := settings.ui_scale
	root.position = tl
	root.scale = Vector2(s, s)
	root.size = (vp - tl - br) / s
	if bottom_box != null:
		_place_bottom()
	for w in [inventory_panel, menu_panel, worker_panel, palette]:
		if w != null:
			_fit_window.call_deferred(w)


func set_touch_mode(on: bool) -> void:
	## 터치 입력이면 조이스틱 영역을 켜고, 키보드·마우스면 숨겨요 (나머지 UI는 같아요)
	touch_mode = on
	joystick.visible = on


# ---------- 왼쪽 위: 상호작용 대상 ----------

func _build_top_left() -> void:
	# 왼쪽 위: 보유 돈 → 직원 아이콘 줄
	money_panel = MoneyPanel.new()
	money_panel.wallet = main.factory.wallet
	money_panel.custom_minimum_size = Vector2(0, BTN_H)
	_corner(money_panel, 0, 0, Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_END, Vector2(MARGIN, EDGE_Y))
	root.add_child(money_panel)
	worker_row = WorkerRow.new()
	worker_row.manager = main.workers
	worker_row.position = Vector2(MARGIN, TOP_ROW)
	worker_row.picked.connect(_on_worker_picked)
	root.add_child(worker_row)
	# 가운데 위: 상호작용 대상 (알약 모양)
	target_panel = PanelContainer.new()
	target_panel.theme_type_variation = "Pill"
	target_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corner(target_panel, 0.5, 0, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_END, Vector2(0, EDGE_Y))
	root.add_child(target_panel)
	target_label = Label.new()
	target_panel.add_child(target_label)
	debug_overlay = DebugOverlay.new()
	debug_overlay.factory = main.factory
	debug_overlay.position = Vector2(MARGIN, TOP_ROW + 2.0 * (BTN_H + GAP) + 220.0)
	root.add_child(debug_overlay)


func _target_text() -> String:
	var t = main.player.shown_target()
	if t == null:
		return ""
	var st: String = t.status
	if main.factory.is_night():
		st = "밤 (멈춤)"   # 밤엔 모두 멈춰 있어요 (낮의 상태 글이 남아 헷갈리지 않게)
	return t.name if st == "" else "%s · %s" % [t.name, st]


# ---------- 오른쪽 위: 시계 · 일시정지 · 속도 · 메뉴 / 모드 글씨 ----------

func _build_top_right() -> void:
	top_right = HBoxContainer.new()
	top_right.add_theme_constant_override("separation", GAP)
	_corner(top_right, 1, 0, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_END, Vector2(-MARGIN, EDGE_Y))
	root.add_child(top_right)
	var cp := PanelContainer.new()
	cp.custom_minimum_size = Vector2(0, BTN_H)
	top_right.add_child(cp)
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 10)
	cp.add_child(ch)
	clock_icon = TextureRect.new()   # 해(낮) / 달(밤), 16×16 도트 2배
	clock_icon.custom_minimum_size = Vector2(32, 32)
	clock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	clock_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ch.add_child(clock_icon)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 0)
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	ch.add_child(cv)
	clock_label = Label.new()   # 'D-1 · 13:20'
	clock_label.theme_type_variation = "Number"
	cv.add_child(clock_label)
	ship_label = Label.new()   # 오늘 배달: 정상 · 오배송
	ship_label.add_theme_font_size_override("font_size", UiTheme.SMALL)
	cv.add_child(ship_label)
	pause_btn = _btn("멈춤", _on_pause, 96)
	top_right.add_child(pause_btn)
	speed_btn = _btn("×1", _on_speed)
	top_right.add_child(speed_btn)
	top_right.add_child(_btn("메뉴", toggle_menu, 96))
	mode_panel = PanelContainer.new()
	mode_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corner(mode_panel, 1, 0, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_END, Vector2(-MARGIN, TOP_ROW))
	root.add_child(mode_panel)
	mode_label = Label.new()
	mode_label.add_theme_font_size_override("font_size", UiTheme.SMALL)
	mode_panel.add_child(mode_label)
	main.play_mode.changed.connect(func(_m) -> void: _refresh_mode_label())
	_refresh_mode_label()


func _refresh_mode_label() -> void:
	var m: int = main.play_mode.mode
	mode_panel.visible = m != PlayMode.Mode.NORMAL
	mode_label.text = "%s 모드" % main.play_mode.label()
	mode_label.add_theme_color_override("font_color", border.color_of(m).lightened(0.35))


func _on_pause() -> void:
	main.factory.paused = not main.factory.paused
	pause_btn.text = "재생" if main.factory.paused else "멈춤"


func _on_speed() -> void:
	var i := SPEEDS.find(main.factory.speed)
	var s: float = SPEEDS[(i + 1) % SPEEDS.size()]
	main.factory.speed = s
	speed_btn.text = "×%d" % int(s)


# ---------- 알림 · 테두리 · 조이스틱 ----------

func _build_toast() -> void:
	## 알림: 대상 알약 아래, 어두운 판 위 글씨
	toast_panel = PanelContainer.new()
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corner(toast_panel, 0.5, 0, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_END, Vector2(0, EDGE_Y + 64.0 + GAP))
	root.add_child(toast_panel)
	toast = Label.new()
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_panel.add_child(toast)
	toast_panel.visible = false


func _build_sel_bar() -> void:
	## 범위 선택: 개수 + 모드를 바꾸지 않고 바로 쓰는 지름길
	sel_bar = PanelContainer.new()
	_corner(sel_bar, 0.5, 0, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_END, Vector2(0, EDGE_Y + 2.0 * (64.0 + GAP)))
	root.add_child(sel_bar)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", GAP)
	sel_bar.add_child(h)
	sel_label = Label.new()
	sel_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sel_label.add_theme_color_override("font_color", Palette.c(Palette.YELLOW))
	h.add_child(sel_label)
	h.add_child(_btn("이동", func() -> void: main.edit.arm_move(), 90))
	sel_decon = InfoPanel.HoldButton.new()
	sel_decon.text = "철거(꾹)"
	sel_decon.focus_mode = Control.FOCUS_NONE
	sel_decon.custom_minimum_size = Vector2(150, BTN_H)
	sel_decon.held.connect(func() -> void: main.edit.deconstruct_selection())
	h.add_child(sel_decon)
	h.add_child(_btn("해제", func() -> void: main.edit.clear_selection(), 90))
	sel_bar.visible = false


func _build_worker_panel() -> void:
	worker_panel = PanelContainer.new()
	_corner(worker_panel, 0, 0, Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_END, Vector2(MARGIN, TOP_ROW + BTN_H + GAP))
	root.add_child(worker_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	worker_panel.add_child(v)
	for i in 4:
		var l := Label.new()
		l.add_theme_font_size_override("font_size", UiTheme.BODY if i == 0 else UiTheme.SMALL)
		if i == 0:
			l.add_theme_color_override("font_color", Palette.c(Palette.YELLOW))
		v.add_child(l)
		_worker_labels.append(l)
	var h := HBoxContainer.new()
	v.add_child(h)
	_zone_btn = _btn("구역 지정", _on_zone_pick, 130)
	h.add_child(_zone_btn)
	h.add_child(_btn("닫기", func() -> void: close_worker(), 90))
	worker_panel.visible = false


func open_worker(w) -> void:
	worker_shown = w
	worker_panel.visible = true
	_refresh_worker()


func _on_worker_picked(w) -> void:
	## 직원 아이콘 탭: 카메라가 그 직원에게 (카드가 열려 있는 동안 머물러요) + 작은 카드
	main.cam_pan = w.position - main.player.position
	main.cam_pan_hold = true
	open_worker(w)


func close_worker() -> bool:
	if not worker_panel.visible:
		return false
	worker_panel.visible = false
	worker_shown = null
	main.cam_pan_hold = false   # 1.5초 뒤 플레이어에게 돌아가요
	return true


func _refresh_worker() -> void:
	var w = worker_shown
	if w == null or not worker_panel.visible:
		return
	_worker_labels[0].text = w.title
	_worker_labels[1].text = "종류: " + w.kind_text()
	_worker_labels[2].text = "상태: " + w.state_text()
	_worker_labels[3].text = ("오늘 배달 %d개" if w.job == "delivery" else "오늘 수리 %d개") % w.today
	_zone_btn.visible = w.job == "repair"


func _on_zone_pick() -> void:
	## 정비 직원 담당 구역: 9단계 범위 선택과 같은 손동작 (아무 칸이나 꾹 → 끌기 → 놓기)
	main.edit.zone_for = worker_shown
	show_message("담당 구역: 꾹 눌러 사각형으로 끌어 주세요")


func _refresh_day() -> void:
	## 시계 아래: 며칠째 · 오늘 배달 수. 밤에는 시계 자리에 '밤', 속도·일시정지는 낮에만
	var f = main.factory
	var night: bool = f.is_night()
	clock_label.text = "D-%d · %s" % [f.day, "밤" if night else GameClock.text(f.sim_time)]
	clock_label.add_theme_color_override("font_color", Palette.c(Palette.CYAN) if night else Palette.c(Palette.PAPER))
	var icon := "moon" if night else "sun"
	if clock_icon.get_meta("icon", "") != icon:
		clock_icon.set_meta("icon", icon)
		clock_icon.texture = MoneyPanel.icon16(icon)
	ship_label.text = "배달 %d · 오배송 %d" % [f.today_ok, f.today_bad]
	pause_btn.disabled = night
	speed_btn.disabled = night

func _refresh_sel_bar() -> void:
	var n: Array = main.edit.sel_count()
	sel_bar.visible = (n[0] + n[1]) > 0 and not info_open()
	if not sel_bar.visible:
		return
	var t := "설비 %d개" % n[0]
	if n[1] > 0:
		t += " · 선 %d칸" % n[1]
	sel_label.text = t + " 선택됨"
	sel_decon.hold_sec = main.edit.decon_sec(main.edit.sel.size())


func show_message(s: String) -> void:
	toast.text = s
	_msg_t = MSG_SEC
	toast_panel.visible = true
	toast_panel.modulate.a = 1.0


func _on_money_changed(delta: int, _reason: String, source_pos) -> void:
	## 돈 연출 (Wallet.money_changed로만): 숫자가 굴러가고, 들어오면 동전이 출처에서 날아와 빨려 들어가요.
	## source_pos: 월드 위치(px)면 그 자리에서, 없으면 화면 가운데에서 날아와요
	money_panel.changed()
	var inv: Transform2D = coin_fx.get_global_transform().affine_inverse()
	var to: Vector2 = inv * money_panel.coin_center()
	var mr: Rect2 = money_panel.get_global_rect()
	var label_at: Vector2 = inv * Vector2(mr.end.x + GAP, mr.get_center().y + 10.0)
	if delta > 0:
		var from: Vector2 = coin_fx.size * 0.5
		if source_pos is Vector2:
			from = inv * (main.get_viewport().get_canvas_transform() * source_pos)
		coin_fx.gain(from, to, delta, label_at)
	else:
		coin_fx.lose(to, delta, label_at)


func _build_border() -> void:
	border = ModeBorder.new()
	border.play_mode = main.play_mode
	border.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(border)


func _build_joystick() -> void:
	joystick = FloatJoystick.new()
	joystick.anchor_left = 0.0
	joystick.anchor_right = FloatJoystick.AREA_W
	joystick.anchor_top = 1.0 - FloatJoystick.AREA_H
	joystick.anchor_bottom = 1.0
	root.add_child(joystick)


# ---------- 가운데 아래: HP · 핫바 ----------

func _build_bottom() -> void:
	bottom_box = VBoxContainer.new()
	bottom_box.alignment = BoxContainer.ALIGNMENT_END
	bottom_box.add_theme_constant_override("separation", HP_GAP)
	_corner(bottom_box, 0, 1, Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN, Vector2(0, -EDGE_Y))
	bottom_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom_box)
	bottom_box.resized.connect(_place_bottom)
	var hp = HpBar.new()
	hp.player = main.player
	hp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom_box.add_child(hp)
	hotbar = Hotbar.new()
	hotbar.player = main.player
	hotbar.open_bag.connect(toggle_inventory)
	bottom_box.add_child(hotbar)


func _place_bottom() -> void:
	## 핫바는 가운데에 두되, 오른쪽 상호작용 버튼 열과 왼쪽 회전 버튼을 피해요 (16:9처럼 좁은 화면)
	var w := bottom_box.size.x
	var right_limit := root.size.x - MARGIN - ACTION_INSET.x - ACTION_RADIUS * 2.0 - GAP
	var x := minf((root.size.x - w) * 0.5, right_limit - w)
	x = maxf(MARGIN, x)
	bottom_box.offset_left = x
	bottom_box.offset_right = x + w
	# 회전 버튼: 조이스틱 영역 바로 오른쪽, 핫바 줄 위 (조이스틱을 가리지 않아요)
	if rotate_btn != null:
		var by := -EDGE_Y - bottom_box.size.y - GAP
		rotate_btn.offset_top = by - ROTATE_RADIUS * 2.0
		rotate_btn.offset_bottom = by


# ---------- 오른쪽 아래: 상호작용 · 회전 · 모드 ----------

func _build_action() -> void:
	action_btn = ActionButton.new()
	action_btn.radius = ACTION_RADIUS
	_corner(action_btn, 1, 1, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BEGIN)
	action_btn.offset_right = -MARGIN - ACTION_INSET.x
	action_btn.offset_bottom = -MARGIN - ACTION_INSET.y
	action_btn.offset_left = -MARGIN - ACTION_INSET.x - ACTION_RADIUS * 2.0
	action_btn.offset_top = -MARGIN - ACTION_INSET.y - ACTION_RADIUS * 2.0
	action_btn.pressed_down.connect(_on_action_down)
	action_btn.released.connect(_on_action_released)
	action_btn.dragged.connect(_on_action_dragged)
	root.add_child(action_btn)
	# 상호작용 버튼 가운데 (오른쪽 아래 모서리 기준): 모드 버튼은 그 둘레에 부채꼴로
	var center := Vector2(-MARGIN - ACTION_INSET.x - ACTION_RADIUS, -MARGIN - ACTION_INSET.y - ACTION_RADIUS)
	# 회전 버튼: 조이스틱 영역(왼쪽 35%) 바로 오른쪽, 핫바 줄 위 (세로 자리는 _place_bottom이 핫바 높이에 맞춰요)
	rotate_btn = ActionButton.new()
	rotate_btn.radius = ROTATE_RADIUS
	rotate_btn.icon_kind = "rotate"
	_corner(rotate_btn, FloatJoystick.AREA_W, 1, Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN)
	rotate_btn.offset_left = GAP
	rotate_btn.offset_right = GAP + ROTATE_RADIUS * 2.0
	rotate_btn.offset_top = -EDGE_Y - 200.0 - ROTATE_RADIUS * 2.0
	rotate_btn.offset_bottom = -EDGE_Y - 200.0
	rotate_btn.pressed_down.connect(func() -> void: main.rotate_tool())
	root.add_child(rotate_btn)
	mode_bar = ModeBar.new()
	mode_bar.play_mode = main.play_mode
	mode_bar.center = center
	root.add_child(mode_bar)


func _on_action_down() -> void:
	## 이동·철거 모드는 edit가 (꾹 = 지금 대상 철거·옮기기), 일반 모드는 플레이어가
	if not main.edit.button_press():
		main.player.action_press()


func _on_action_dragged(off: Vector2) -> void:
	main.build.drag(off)
	main.edit.button_drag(off)


func _on_action_released() -> void:
	## 설치·옮기기였다면: 가운데 취소 X 위에서 떼면 취소, 아니면 설치·놓기
	if main.edit.button_active():
		main.edit.button_release(action_btn.in_cancel_zone())
		return
	if main.build.active:
		main.build.release(action_btn.in_cancel_zone())
	main.player.action_release()


func _action_icon() -> Array:
	## [아이콘, 색] 모드와 손에 든 것에 따라
	var held: String = main.player.held_id()
	match main.play_mode.mode:
		PlayMode.Mode.MOVE:
			return ["move", Palette.BLUE_D]
		PlayMode.Mode.DECONSTRUCT:
			return ["crowbar", Palette.RED_D]
		PlayMode.Mode.ATTACK:
			return ["fist" if held == "" else "item:" + held, Palette.ORANGE]   # 들고 있는 아이템 그림
	if held == "":
		return ["fist", -1]
	if held.begins_with("[설비]"):
		return ["hammer", -1]
	return ["hand", -1]


func rotate_visible() -> bool:
	## 설비를 들었거나 설치 도구이거나 설비를 옮기는 중일 때만
	return main.player.held_id().begins_with("[설비]") or main.tool == "build" or main.edit.moving()


# ---------- 매 프레임 ----------

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.pressed:
			_fingers[e.index] = true
		else:
			_fingers.erase(e.index)


func _fit_window(w: Control) -> void:
	## 창이 화면(안전 영역 안, 가장자리 FIT_EDGE)보다 크면 가운데 기준으로 줄이고, 밖으로 나간 만큼 안으로 밀어요
	if not w.visible or w.size.x <= 0.0 or w.size.y <= 0.0:
		return
	var room := root.size - Vector2(FIT_EDGE, FIT_EDGE) * 2.0
	var k := minf(1.0, minf(room.x / w.size.x, room.y / w.size.y))
	w.pivot_offset = w.size * 0.5
	w.scale = Vector2(k, k)
	var tl := w.position + w.pivot_offset * (1.0 - k)
	var br := tl + w.size * k
	var shift := Vector2.ZERO
	shift.x = maxf(0.0, FIT_EDGE - tl.x) - maxf(0.0, br.x - (root.size.x - FIT_EDGE))
	shift.y = maxf(0.0, FIT_EDGE - tl.y) - maxf(0.0, br.y - (root.size.y - FIT_EDGE))
	if shift != Vector2.ZERO:
		w.position += shift


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_fingers.clear()   # 앱을 벗어나면 떼기 이벤트가 안 올 수 있어요


func _on_window_visibility(w: Control) -> void:
	if not w.visible:
		guard_input()


func guard_input() -> void:
	## 창을 닫은 그 손가락이 아래 버튼·월드를 같이 누르지 않게
	guard.visible = true
	_guard_t = GUARD_SEC
	_guard_age = 0.0


func guarding() -> bool:
	return guard.visible


func _update_guard(dt: float) -> void:
	if not guard.visible:
		return
	_guard_t -= dt
	_guard_age += dt
	if _guard_age >= GUARD_MAX:
		_fingers.clear()
		guard.visible = false
		return
	if _guard_t > 0.0:
		return
	# 조이스틱을 잡은 엄지는 기다리지 않아요 (터치에선 첫 손가락이 마우스를 흉내 내니 마우스는 PC에서만 봐요)
	for k in _fingers:
		if k != joystick._touch:
			return
	if not touch_mode and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	guard.visible = false


func _process(dt: float) -> void:
	_update_guard(dt)
	var ic := _action_icon()
	action_btn.set_icon(ic[0], ic[1])
	action_btn.cancel_mode = main.build.active or main.edit.button_moving()
	rotate_btn.visible = rotate_visible() and not info_open()
	if _msg_t > 0.0:
		_msg_t -= dt
		toast_panel.modulate.a = clampf(_msg_t / 0.5, 0.0, 1.0)
		toast_panel.visible = _msg_t > 0.0
	_refresh_t -= dt
	if _refresh_t > 0.0:
		return
	_refresh_t = REFRESH_SEC
	var f = main.factory
	_refresh_day()
	_refresh_worker()
	_refresh_sel_bar()
	var tt := _target_text()
	target_panel.visible = tt != ""
	target_label.text = tt


func is_over_ui(p: Vector2) -> bool:
	if computer.visible or guard.visible:
		return true   # 컴퓨터 화면이 화면 전체를 덮어요
	for c in [top_right, sel_bar, worker_panel, worker_row, palette, hotbar, action_btn, rotate_btn, backdrop, info, bench_panel, inventory_panel, menu_panel, joystick]:
		if c.visible and c.get_global_rect().has_point(p):
			return true
	return mode_bar.hit(p)   # 모드 묶음은 화면 전체를 덮어서 버튼만 봐요


# ---------- 인벤토리 ----------

func _build_inventory() -> void:
	inventory_panel = InventoryPanelScene.instantiate()
	inventory_panel.player = main.player
	root.add_child(inventory_panel)
	main.player.request_info.connect(_on_player_info)
	main.player.message.connect(show_message)


func toggle_inventory() -> void:
	## 정보창이 열려 있으면 E는 둘 다 닫기, 아니면 가방만 화면 가운데에
	if info_open():
		close_info()
	else:
		inventory_panel.toggle("center")


func close_inventory() -> bool:
	if info_open():
		close_info()
		return true
	if inventory_panel.visible:
		inventory_panel.close()
		return true
	return false


func _on_player_info(b) -> void:
	if b.name == COMPUTER:
		open_computer()
	elif b is HandBench:
		open_bench(b)
	else:
		open_info(b)


func open_computer() -> void:
	## 작업 컴퓨터: 설비 정보창 대신 게임 속 컴퓨터 화면 (게임 시간은 계속 흘러요)
	close_info()
	inventory_panel.close()
	close_menu()
	close_worker()
	computer.open()


func computer_open() -> bool:
	return computer.visible


func close_computer() -> bool:
	if not computer.visible:
		return false
	computer.close()
	return true


# ---------- 설치 팔레트 (디버그: 크리에이티브식 자유 설치) ----------

func _build_palette() -> void:
	palette = PanelContainer.new()
	_corner(palette, 0.5, 0, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_END, Vector2(0, EDGE_Y + BTN_H + 40))
	root.add_child(palette)
	var v := VBoxContainer.new()
	palette.add_child(v)
	cat_box = HBoxContainer.new()
	v.add_child(cat_box)
	for c in DB.building_categories:
		var b := _btn(c, _select_category.bind(c), 120)
		b.toggle_mode = true
		cat_box.add_child(b)
	cat_box.add_child(_btn("닫기", toggle_palette, 90))
	var s := ScrollContainer.new()
	s.custom_minimum_size = Vector2(0, BTN_H + 8)
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	DragScroll.attach(s)
	v.add_child(s)
	item_box = HBoxContainer.new()
	s.add_child(item_box)
	palette.visible = false


func toggle_palette() -> void:
	palette.visible = not palette.visible
	if not palette.visible and main.tool == "build":
		main.set_tool("view")


func _select_category(c: String) -> void:
	current_cat = c
	for b in cat_box.get_children():
		b.button_pressed = (b.text == c)
	for ch in item_box.get_children():
		ch.queue_free()
	for n in DB.buildings_in(c):
		var b := _btn(n, main.select_build.bind(n), 0)
		b.tooltip_text = DB.buildings[n].get("desc", "")
		item_box.add_child(b)


func refresh_tool_buttons() -> void:
	if main.tool != "view":
		close_info()


# ---------- 메뉴: 저장 · 설정 · 디버그 ----------

func _build_menu() -> void:
	menu_panel = PanelContainer.new()
	_corner(menu_panel, 0.5, 0.5, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH)
	root.add_child(menu_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	menu_panel.add_child(v)
	var tabs := HBoxContainer.new()
	v.add_child(tabs)
	for t in ["저장", "설정", "디버그"]:
		var b := _btn(t, _show_menu_page.bind(t), 120)
		b.toggle_mode = true
		tabs.add_child(b)
		_menu_tabs[t] = b
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(sp)
	tabs.add_child(_btn("닫기", toggle_menu, 90))
	_menu_page(v, "저장", [
		["저장 (Ctrl+S)", _menu_call.bind(main.save_game)],
		["불러오기", _menu_call.bind(main.load_game)],
	])
	_menu_page(v, "설정", [
		["UI 작게", _on_ui_scale.bind(-1)],
		["UI 크게", _on_ui_scale.bind(1)],
		["ui_scale", Callable()],
		["input_mode", _on_input_mode],
		["continuous", _on_continuous],
	])
	_menu_page(v, "디버그", [
		["F3 디버그 오버레이", toggle_debug],
		["creative", _on_creative],
		["storage", _on_storage_toggle],
		["설치 팔레트", _menu_call.bind(toggle_palette)],
		["층 보기 (전선·파이프)", _on_layers],
		["시험용 고용(돈 없이): 초보 배달", _menu_call.bind(main.hire_worker.bind("초보 배달 아르바이트"))],
		["시험용 고용(돈 없이): 배달", _menu_call.bind(main.hire_worker.bind("배달 아르바이트"))],
		["시험용 고용(돈 없이): 초보 정비", _menu_call.bind(main.hire_worker.bind("초보 정비 아르바이트"))],
		["무작위 고장 일으키기", _menu_call.bind(main.break_random)],
		["작업 컴퓨터 주문 설정 (시험 요청서)", _menu_call.bind(main.debug_order_settings)],
		["autoprint", _debug.bind(main.debug_auto_print)],
		["시간 +1시간", _debug.bind(main.debug_time.bind("hour"))],
		["17:59로", _debug.bind(main.debug_time.bind("1759"))],
		["바로 밤", _debug.bind(main.debug_time.bind("night"))],
		["바로 낮 (다음 날)", _debug.bind(main.debug_time.bind("day"))],
		["돈 +100,000", _debug.bind(main.debug_money.bind(100000))],
		["돈 -100,000", _debug.bind(main.debug_money.bind(-100000))],
		["grade", _debug.bind(main.debug_grade)],
		["seed", _debug.bind(main.debug_seed)],
		["예시: 쓰레기 더미 공장", _menu_call.bind(main.new_room.bind(true, true))],
		["예시: 설비 시험장", _menu_call.bind(main.new_room.bind(true))],
		["비우기", _menu_call.bind(main.clear_room)],
	], 3)
	menu_panel.visible = false
	_show_menu_page("저장")


func _menu_page(parent: Control, page: String, items: Array, columns := 2) -> void:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	parent.add_child(g)
	_menu_pages[page] = g
	for it in items:
		var key: String = it[0]
		var b := _btn(key, it[1] if it[1].is_valid() else func() -> void: pass, 320 if columns <= 2 else 300)
		if not it[1].is_valid():
			b.disabled = true
		g.add_child(b)
		_menu_labels[key] = b
	_refresh_menu_labels()


func _show_menu_page(page: String) -> void:
	for p in _menu_pages:
		_menu_pages[p].visible = p == page
		_menu_tabs[p].set_pressed_no_signal(p == page)
	_refresh_menu_labels()


func _refresh_menu_labels() -> void:
	if _menu_labels.has("ui_scale"):
		_menu_labels["ui_scale"].text = "UI 크기 %d%%" % int(round(settings.ui_scale * 100.0))
	if _menu_labels.has("input_mode"):
		var names := {"auto": "자동 (터치·키보드)", "touch": "터치", "keyboard": "키보드·마우스"}
		_menu_labels["input_mode"].text = "조작: %s" % names[settings.input_mode]
	if _menu_labels.has("autoprint"):
		_menu_labels["autoprint"].text = "자동 출력 잠금: %s" % ("풀림" if main.factory.requests.auto_unlocked else "등급대로")
	if _menu_labels.has("grade"):
		_menu_labels["grade"].text = "공장 등급: %d (바꾸기)" % main.factory.grade
	if _menu_labels.has("seed"):
		_menu_labels["seed"].text = "시드 고정: %s" % ("켬" if main.factory.seed_fixed else "끔")
	if _menu_labels.has("continuous"):
		_menu_labels["continuous"].text = "연속 설치: %s" % ("켬" if settings.build_continuous else "끔")
	if _menu_labels.has("creative"):
		_menu_labels["creative"].text = "크리에이티브: %s" % ("켬" if main.factory.creative else "끔")
	if _menu_labels.has("storage") and inventory_panel != null:
		_menu_labels["storage"].text = "크리에이티브 보관함: %s" % ("켬" if inventory_panel.creative_enabled else "끔")


func _debug(cb: Callable) -> void:
	## 디버그 버튼: 메뉴를 닫지 않고 바로 (여러 번 누르기 쉽게)
	cb.call()
	_refresh_menu_labels()


func _menu_call(cb: Callable) -> void:
	cb.call()
	menu_panel.visible = false


func toggle_menu() -> void:
	menu_panel.visible = not menu_panel.visible
	_refresh_menu_labels()


func close_menu() -> bool:
	if menu_panel.visible:
		menu_panel.visible = false
		return true
	return false


func toggle_debug() -> void:
	debug_overlay.toggle()


func _on_ui_scale(dir: int) -> void:
	settings.step_scale(dir)
	apply_layout()
	_refresh_menu_labels()


func _on_input_mode() -> void:
	settings.next_input_mode()
	if settings.input_mode == "touch":
		set_touch_mode(true)
	elif settings.input_mode == "keyboard":
		set_touch_mode(false)
	_refresh_menu_labels()


func _on_continuous() -> void:
	settings.toggle_continuous()
	_refresh_menu_labels()


func _on_creative() -> void:
	main.toggle_creative()
	_refresh_menu_labels()


func _on_storage_toggle() -> void:
	inventory_panel.set_creative(not inventory_panel.creative_enabled)
	_refresh_menu_labels()


func _on_layers() -> void:
	main.view.show_layers = not main.view.show_layers


# ---------- 설비 정보창 + 인벤토리 (함께 열려요) ----------

func _build_info() -> void:
	# 두 창 바깥을 탭하면 닫혀요
	backdrop = Control.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.gui_input.connect(_on_backdrop_input)
	backdrop.visible = false
	root.add_child(backdrop)
	info = InfoPanel.new()
	info.hud = self
	info.player = main.player
	info.factory = main.factory
	info.anchor_left = 0.5 - INFO_W
	info.anchor_right = 0.5
	info.anchor_top = 0.0
	info.anchor_bottom = 1.0
	info.offset_left = 0
	info.offset_right = -INFO_GAP
	info.offset_top = EDGE_Y + BTN_H + 12
	info.offset_bottom = -EDGE_Y
	info.closed.connect(_on_info_closed)
	root.add_child(info)
	bench_panel = HandBenchPanel.new()
	bench_panel.hud = self
	bench_panel.player = main.player
	bench_panel.factory = main.factory
	for k in ["anchor_left", "anchor_right", "anchor_top", "anchor_bottom", "offset_left", "offset_right", "offset_top", "offset_bottom"]:
		bench_panel.set(k, info.get(k))
	bench_panel.closed.connect(_on_info_closed)
	root.add_child(bench_panel)


func open_info(b) -> void:
	info.inv_panel = inventory_panel
	info.open(b)
	main.view.selected = b
	backdrop.visible = true
	inventory_panel.set_transfer(info)
	inventory_panel.open("beside")
	_set_play_hud(false)


func open_bench(b) -> void:
	## 작업대: 설비 정보창 대신 작업대 전용 창 (손 포장 · 손 제작) + 가방
	close_info()
	bench_panel.inv_panel = inventory_panel
	bench_panel.open(b)
	main.view.selected = b
	backdrop.visible = true
	inventory_panel.open("beside")
	inventory_panel.set_transfer(bench_panel if bench_panel.tab == "pack" else null)
	_set_play_hud(false)


func close_info() -> void:
	if info.visible:
		info.close()   # → _on_info_closed
	if bench_panel.visible:
		bench_panel.close()   # → _on_info_closed


func info_open() -> bool:
	return info.visible or bench_panel.visible


func _on_info_closed() -> void:
	main.player.cancel_work("")   # 창을 닫으면 하던 손 작업 단계만 취소 (재료는 그대로)
	backdrop.visible = false
	inventory_panel.set_transfer(null)
	inventory_panel.close()
	main.view.selected = null
	_set_play_hud(true)


func _on_backdrop_input(e: InputEvent) -> void:
	var down: bool = (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed)
	if down:
		close_info()


func _set_play_hud(on: bool) -> void:
	## 정보창이 열린 동안은 핫바·조이스틱·상호작용·모드 버튼을 숨겨요
	bottom_box.visible = on
	joystick.visible = on and touch_mode
	action_btn.visible = on
	mode_bar.visible = on
	worker_row.suppressed = not on
	if not on:
		rotate_btn.visible = false


# ---------- 누름 효과 · 꾹 게이지 ----------

func _attach_fx(n: Node) -> void:
	if PressFx.wants(n) and n != joystick:
		PressFx.attach(n as Control, main.sfx)
	for ch in n.get_children():
		_attach_fx(ch)


func _on_node_added(n: Node) -> void:
	if PressFx.wants(n) and root.is_ancestor_of(n):
		PressFx.attach(n as Control, main.sfx)


class HoldRing extends Control:
	## 월드를 누르고 있는 동안 손가락 아래 작은 원형 게이지 (0.35초에 다 차면 '꾹')
	const R := 26.0
	const SHOW_AFTER := 0.25   # 짧은 탭에는 안 보이게 (게이지 25%부터)
	var edit = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _process(_dt: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var k: float = edit.press_progress()
		if k < SHOW_AFTER:
			return
		var p: Vector2 = get_global_transform().affine_inverse() * edit.press["p"]
		p -= Vector2(0, R * 2.2)   # 손가락에 가리지 않게 조금 위
		draw_circle(p, R, Color(Palette.c(Palette.INK), 0.55))
		draw_arc(p, R - 4.0, -PI * 0.5, -PI * 0.5 + TAU * k, 32, Palette.c(Palette.PAPER), 6.0)


# ---------- 옮겨지는 아이템 연출 ----------

class FlyLayer extends Control:
	## 아이템이 칸에서 칸으로 날아가는 짧은 연출 (+ 옮긴 개수)
	const SEC := 0.3
	const ICON := 40.0
	var flights: Array = []   # {id, a, b, t, n}

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func add(id: String, a: Vector2, b: Vector2, n: int) -> void:
		var inv := get_global_transform().affine_inverse()
		flights.append({"id": id, "a": inv * a, "b": inv * b, "t": 0.0, "n": n})

	func _process(dt: float) -> void:
		if flights.is_empty():
			return
		for f in flights:
			f["t"] += dt
		flights = flights.filter(func(f) -> bool: return f["t"] < SEC)
		queue_redraw()

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		for f in flights:
			var k: float = clampf(f["t"] / SEC, 0.0, 1.0)
			var p: Vector2 = f["a"].lerp(f["b"], k) - Vector2(0, sin(PI * k) * 30.0)
			var tex := Art.item_icon(f["id"], 16)
			draw_texture_rect(tex, Rect2(p - Vector2(ICON, ICON) * 0.5, Vector2(ICON, ICON)), false)
			if int(f["n"]) > 1:
				var txt := "×%d" % int(f["n"])
				draw_string_outline(font, p + Vector2(12, 22), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 4, Palette.c(Palette.INK))
				draw_string(font, p + Vector2(12, 22), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Palette.c(Palette.PAPER))


func fly(id: String, from_rect: Rect2, to_rect: Rect2, n: int) -> void:
	fly_layer.add(id, from_rect.get_center(), to_rect.get_center(), n)
