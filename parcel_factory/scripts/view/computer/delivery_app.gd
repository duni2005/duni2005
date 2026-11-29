extends "res://scripts/view/computer/app_base.gd"
## 배달 요청 앱 (파란 물류 포털, scenes/computer/delivery_app.tscn = AppBase 상속). RequestBoard를 읽고,
## 바꿀 때는 RequestBoard 함수(print_sheet · print_all · 설정 값)만 불러요.
##   머리 오른쪽: 날짜 · 받은 요청 / 보유 최대치 · 오늘 완료 · 필수 진행 · 미정산 · 오늘의 주문 품목(밤엔 '내일')
##   고정 줄: 출력 위치(컴퓨터 출력구 / 내 인벤토리) · [전부 출력] · 자동 출력 · 급송 먼저 (뒤 셋은 3등급, 디버그로 풀려요)
##            탭: 전체 / 필수 / 급송 / 출력 안 함 / 완료 · 정렬: 오래된 순(소멸 위험) / 보상 순
##   카드: 품목 아이콘×개수 · 태그 · 예상 보상 · 받은 시각 · 급송 남은 시간 막대 · 상태 · [출력]/[다시 출력] · '오늘 밤 소멸'
##   카드를 누르면 상세: 내용물 · 박스 크기 · 완충재 · 보상 계산식 · 요청서가 지금 어디 있는지

const TABS := [["all", "전체"], ["required", "필수"], ["urgent", "급송"], ["waiting", "출력 안 함"], ["done", "완료"]]
const STATE_COLOR := {"waiting": Palette.G3, "printed": Palette.CYAN, "shipping": Palette.ORANGE, "done": Palette.GREEN, "expired": Palette.RED_D}
const TAG_COLOR := {"fragile": Palette.PINK, "urgent": Palette.RED, "gift": Palette.PURPLE}
const ICON := 48.0                     # 16×16 아이템 3배
const SMALL := 20

var tab := "all"
var sort_by := "old"                   # old = 오래된 순 / reward = 보상 순
var _rev := -1
var _bars := []                        # [요청, ProgressBar 대신 ColorRect 쌍] 급송 막대 (매 refresh 갱신)
var _summary: Label
var _items_row: HBoxContainer
var _tab_btns := {}
var _dest_btn: Button
var _all_btn: Button
var _auto_btn: Button
var _urgent_btn: Button
var _sort_btn: Button
var _overlay: Control                  # 상세 · 확인 창
var _settings: Control                 # 출력 설정 창 (출력 위치 · 전부 출력 · 자동 출력 · 급송 먼저)
var _settings_btn: Button
var _press_at := Vector2(-1, -1)       # 카드 누른 자리 (끌어서 넘기면 상세를 안 열어요)
const TAP_PX := 14.0


func board() -> RequestBoard:
	return main.factory.requests


func build_content() -> void:
	# 머리 오른쪽 요약
	var sv := VBoxContainer.new()
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	header_right.add_child(sv)
	_summary = Label.new()
	_summary.add_theme_font_size_override("font_size", SMALL)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sv.add_child(_summary)
	_items_row = HBoxContainer.new()
	_items_row.alignment = BoxContainer.ALIGNMENT_END
	_items_row.add_theme_constant_override("separation", 6)
	sv.add_child(_items_row)
	# 고정 줄 하나: 탭 · 정렬 · 출력 설정 (목록이 넓게 보이게 한 줄로)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 12)
	top.add_child(r2)
	for t in TABS:
		var b := _text_btn(t[1], func() -> void: _set_tab(t[0]))
		r2.add_child(b)
		_tab_btns[t[0]] = b
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r2.add_child(sp)
	_sort_btn = _text_btn("", func() -> void: _toggle_sort())
	r2.add_child(_sort_btn)
	_settings_btn = _text_btn("", func() -> void: _settings.visible = true)
	r2.add_child(_settings_btn)
	_build_settings()
	cards.resized.connect(func() -> void: _rev = -1)   # 폭이 바뀌면 1열/2열 다시
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.visible = false
	add_child(_overlay)


func refresh() -> void:
	var rb := board()
	var f = main.factory
	var prog := rb.required_progress()
	_summary.text = "D-%d · 받은 요청 %d / %d · 오늘 완료 %d · 필수 %d / %d\n미정산 %s" % [f.day, rb.open_normal().size(), rb.max_hold(), rb.today_done, prog.x, prog.y, _won(rb.unsettled)]
	_set_items(rb.today_items, rb.tomorrow_items if f.is_night() else [])
	var locked := not rb.auto_available()
	_dest_btn.text = "출력: %s" % ("컴퓨터 출력구" if rb.print_to == "computer" else "내 인벤토리")
	_settings_btn.text = "출력 설정 · %s" % ("컴퓨터" if rb.print_to == "computer" else "인벤토리")
	_all_btn.text = "전부 출력" + (" (3등급)" if locked else "")
	_all_btn.disabled = locked
	_auto_btn.text = "자동 출력: %s" % ("켬" if rb.auto_print else "끔") + (" (3등급)" if locked else "")
	_auto_btn.disabled = locked
	_urgent_btn.text = "급송 먼저: %s" % ("켬" if rb.urgent_first else "끔")
	_urgent_btn.disabled = locked
	_sort_btn.text = "정렬: %s" % ("오래된 순" if sort_by == "old" else "보상 순")
	for k in _tab_btns:
		_tab_btns[k].theme_type_variation = "ModeOn" if k == tab else ""
	if rb.revision != _rev:
		_rev = rb.revision
		_rebuild()
	else:
		_update_bars()


# ---------- 목록 ----------

func filtered() -> Array:
	var out := []
	for r in board().requests:
		var keep := false
		match tab:
			"all":
				keep = r["state"] != "expired" and r["state"] != "done"
			"required":
				keep = r["kind"] == "required" and r["state"] != "expired"
			"urgent":
				keep = r["tags"].has("urgent") and board().is_open(r)
			"waiting":
				keep = r["state"] == "waiting"
			"done":
				keep = r["state"] == "done"
		if keep:
			out.append(r)
	if sort_by == "reward":
		out.sort_custom(func(a, b) -> bool: return int(a["reward"]) > int(b["reward"]))
	return out   # 오래된 순 = 들어온 순서 그대로 (소멸 위험 먼저)


func _rebuild() -> void:
	for c in cards.get_children():
		c.queue_free()
	_bars.clear()
	var doomed := {}
	if not main.factory.is_night():
		for r in board().doomed():
			doomed[r["id"]] = true
	var list := filtered()
	if list.is_empty():
		add_card("요청이 없어요", "다른 탭을 보거나 내일 09:00을 기다려요")
		return
	var g := make_grid()   # 폰 가로 화면에선 2열: 한 화면에 요청이 두 배로
	for r in list:
		var c := _card(r, doomed.has(r["id"]))
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(c)


func _card(r: Dictionary, doomed: bool) -> Control:
	var c := PanelContainer.new()
	c.custom_minimum_size = Vector2(0, CARD_MIN_H)
	c.add_theme_stylebox_override("panel", _flat(Palette.PAPER, 2, Palette.RED if doomed else (Palette.BLUE if r["kind"] == "required" else accent)))
	c.gui_input.connect(func(e: InputEvent) -> void: _card_input(e, r))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(h)
	# 품목 아이콘 × 개수
	var items := HBoxContainer.new()
	items.custom_minimum_size = Vector2(190, 0)
	items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(items)
	for n in r["items"]:
		items.add_child(_icon(n))
		items.add_child(_label("×%d" % int(r["items"][n]), 24, Palette.INK))
	# 가운데: 번호·태그·받은 시각·급송 막대
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(mid)
	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 6)
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(tags)
	tags.add_child(_label("#%d" % r["id"], SMALL, Palette.G2))
	if r["kind"] == "required":
		tags.add_child(_badge("필수", Palette.BLUE))
	for t in r["tags"]:
		tags.add_child(_badge(board().TAGS[t], TAG_COLOR[t]))
	if doomed:
		tags.add_child(_badge("오늘 밤 소멸", Palette.RED))
	mid.add_child(_label("받은 시각 %d일 %02d:%02d" % [r["day"], int(r["minute"] / 60.0), int(r["minute"]) % 60], SMALL, Palette.G2))
	if r["tags"].has("urgent") and board().is_open(r):
		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(240, 10)
		bar.color = Palette.c(Palette.G4)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill := ColorRect.new()
		fill.color = Palette.c(Palette.RED)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_child(fill)
		mid.add_child(bar)
		_bars.append([r, bar, fill])
	# 보상 · 상태 · 버튼
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(right)
	var pay: int = r["paid"] if r["state"] == "done" else r["reward"]
	right.add_child(_label(_won(pay), 24, Palette.GREEN_D))
	right.add_child(_badge(board().STATES[r["state"]], STATE_COLOR[r["state"]]))
	if r["state"] == "waiting":
		h.add_child(_text_btn("출력", func() -> void: board().print_sheet(r["id"])))
	elif r["state"] == "printed":
		h.add_child(_text_btn("다시 출력", func() -> void: _confirm_reprint(r)))
	_update_bar_of(r)
	return c


func _card_input(e: InputEvent, r: Dictionary) -> void:
	## 카드 탭 = 상세. 목록을 끌어 넘긴 손가락이 카드 위에서 떨어지면 열지 않아요 (흉내 낸 입력은 버려요)
	if e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var is_btn: bool = e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	if not (is_btn or e is InputEventScreenTouch):
		return
	var p: Vector2 = e.global_position if e is InputEventMouseButton else (e as InputEventScreenTouch).position
	if e.pressed:
		_press_at = p
	elif _press_at.x >= 0.0:
		var moved := p.distance_to(_press_at) > TAP_PX
		_press_at = Vector2(-1, -1)
		if not moved:
			_detail(r)


func _update_bars() -> void:
	for e in _bars:
		_update_bar_of(e[0])


func _update_bar_of(r: Dictionary) -> void:
	for e in _bars:
		if e[0] == r:
			var k := clampf(float(r["urgent_left"]) / (RequestBoard.URGENT_HOURS * DayCycle.HOUR_SEC), 0.0, 1.0)
			e[2].size = Vector2(e[1].custom_minimum_size.x * k, e[1].custom_minimum_size.y)


# ---------- 상세 · 확인 ----------

func _detail(r: Dictionary) -> void:
	var total := 0
	var lines := []
	for n in r["items"]:
		lines.append("· %s × %d" % [n, int(r["items"][n])])
		total += int(r["items"][n])
	var box := "작은 택배 박스" if total <= int(DB.box_capacity.get("작은 택배 박스", 4)) else "큰 택배 박스"
	var body := "\n".join(lines)
	body += "\n\n박스: %s · 완충재: %s" % [box, "필요 (없으면 보상 절반)" if r["tags"].has("fragile") else "필요 없음"]
	body += "\n\n" + board().reward_text(r)
	body += "\n\n요청서 위치: " + board().locate(r["id"])
	_popup("요청 #%d · %s" % [r["id"], board().STATES[r["state"]]], body, [])


func _confirm_reprint(r: Dictionary) -> void:
	_popup("요청서를 다시 출력할까요?", "예전 요청서는 '무효 요청서'가 되고,\n이미 박스에 붙었다면 그 택배는 출하대에 못 올라가요.",
		[["다시 출력", func() -> void: board().print_sheet(r["id"], true)]])


func _popup(head: String, body: String, actions: Array) -> void:
	for c in _overlay.get_children():
		c.queue_free()
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	_overlay.add_child(dim)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _flat(Palette.PAPER, 4, color))
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	_overlay.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(_label(head, 24, Palette.INK))
	v.add_child(_label(body, SMALL, Palette.G1))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	for a in actions:
		var cb: Callable = a[1]
		h.add_child(_text_btn(a[0], func() -> void:
			cb.call()
			_overlay.visible = false))
	h.add_child(_text_btn("닫기" if actions.is_empty() else "취소", func() -> void: _overlay.visible = false))
	_overlay.visible = true


func _build_settings() -> void:
	## 출력 설정 창: 버튼 4개는 그대로 두고(글씨는 refresh가 바꿔요) 창만 열고 닫아요
	_settings = Control.new()
	_settings.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.visible = false
	add_child(_settings)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	dim.gui_input.connect(_on_settings_dim)
	_settings.add_child(dim)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _flat(Palette.PAPER, 4, color))
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	_settings.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(_label("출력 설정", 28, Palette.INK))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	v.add_child(g)
	_dest_btn = _text_btn("", func() -> void: _toggle_dest())
	_all_btn = _text_btn("", func() -> void: board().print_all())
	_auto_btn = _text_btn("", func() -> void: board().auto_print = not board().auto_print)
	_urgent_btn = _text_btn("", func() -> void: board().urgent_first = not board().urgent_first)
	for b in [_dest_btn, _all_btn, _auto_btn, _urgent_btn]:
		b.custom_minimum_size = Vector2(340, BTN)
		g.add_child(b)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(h)
	h.add_child(_text_btn("닫기", func() -> void: _settings.visible = false))


func _on_settings_dim(e: InputEvent) -> void:
	## 설정 창 바깥을 탭하면 닫혀요
	if (e is InputEventMouseButton or e is InputEventScreenTouch) and not e.pressed:
		_settings.visible = false


# ---------- 작은 도우미 ----------

func _toggle_dest() -> void:
	board().print_to = "inventory" if board().print_to == "computer" else "computer"


func _toggle_sort() -> void:
	sort_by = "reward" if sort_by == "old" else "old"
	_rev = -1


func _set_tab(t: String) -> void:
	tab = t
	_rev = -1
	refresh()


func _set_items(today: Array, tomorrow: Array) -> void:
	var key := ",".join(today) + "|" + ",".join(tomorrow)
	if _items_row.get_meta("key", "") == key:
		return
	_items_row.set_meta("key", key)
	for c in _items_row.get_children():
		c.queue_free()
	_items_row.add_child(_label("오늘의 품목", SMALL, Palette.PAPER))
	for n in today:
		_items_row.add_child(_icon(n, 32.0))
	if not tomorrow.is_empty():
		_items_row.add_child(_label("· 내일", SMALL, Palette.YELLOW))
		for n in tomorrow:
			_items_row.add_child(_icon(n, 32.0))


func _icon(n: String, sz := ICON) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Art.item_icon(n, 16)
	t.custom_minimum_size = Vector2(sz, sz)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.tooltip_text = n
	return t


func _label(t: String, fs: int, col: int) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", Palette.c(col))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _badge(t: String, col: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _flat(col, 0)
	sb.set_content_margin_all(4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _label(t, SMALL, Palette.PAPER if col != Palette.CYAN and col != Palette.G3 else Palette.INK)
	p.add_child(l)
	return p


func _text_btn(t: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(BTN, BTN)
	b.pressed.connect(cb)
	return b


static func _won(n: int) -> String:
	return preload("res://scripts/view/money_panel.gd").text_of(n)
