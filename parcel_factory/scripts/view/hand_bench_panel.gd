extends PanelContainer
## 작업대 전용 창 (설비 정보창 자리, 오른쪽엔 가방이 '주고받기' 모드로). 탭 2개:
##   [손 포장] 작업대 위 박스 칸 · 필요한 물건 목록(넣은 수/필요) · 완충재 · [포장] · 결과 칸
##            가방 탭 = 다음 단계 (박스 펼치기 → 요청서 붙이기 → 물건 담기), 꾹 = 필요한 만큼 연속.
##            지금 넣을 수 없는 물건은 가방에서 흐리게 보여요 (can_accept).
##   [손 제작] 손 레시피 아이콘 격자(목록만 스크롤) → 재료(가진 수/필요) → 결과 · [만들기] (꾹 = 재료가 떨어질 때까지)
## 시간은 플레이어 손 작업(player.start_work)이 재요: 움직이거나 창을 닫으면 그 단계만 취소, 재료는 단계가 끝날 때만 써요.
## 시뮬레이션은 HandBench 함수와 플레이어 인벤토리로만 바꿔요.

signal closed

const InfoPanel := preload("res://scripts/view/info_panel.gd")
const InvSlot := preload("res://scripts/view/inv_slot.gd")
const DragScroll := preload("res://scripts/view/drag_scroll.gd")
const BTN := 88.0
const REFRESH_SEC := 0.1
const NEED_SLOT := 64.0
const RECIPE_COLS := 6
const RECIPE_ROWS := 2          # 레시피 격자 높이 (넘치면 목록만 스크롤)
const REPEAT_HOLD := 0.5        # [만들기]를 이만큼 누르고 있으면 '반복'
const TAPE := "박스 테이프"

var hud = null
var player = null
var factory: Factory = null
var inv_panel = null
var bench: HandBench = null
var tab := "pack"

var _t := 0.0
var _title: Label
var _tab_pack: Button
var _tab_craft: Button
var _hint: Label
var _work_row: HBoxContainer
var _work_bar
var _work_label: Label
var _page_pack: VBoxContainer
var _page_craft: VBoxContainer
var _box_slot
var _needs: HBoxContainer
var _seal_btn: Button
var _result_slot
var _recipe_grid: GridContainer
var _recipe_slots: Array = []
var _pick = null                # 고른 손 레시피
var _detail: HBoxContainer
var _time_label: Label
var _make_btn: Button
var _make_down := -1.0          # [만들기]를 누른 뒤 흐른 시간 (-1 = 안 누름)
var _repeat_job := false        # 지금 손 작업이 '반복' 중인지 (제작·담기)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	# 머리: 아이콘 · 이름 · 닫기
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	var ic := TextureRect.new()
	ic.texture = Art.item_icon(DB.building_item("작업대"), 16)
	ic.custom_minimum_size = Vector2(48, 48)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(ic)
	_title = Label.new()
	_title.text = "작업대"
	_title.add_theme_font_size_override("font_size", 36)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	head.add_child(_btn("X", close, BTN))
	# 탭
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	v.add_child(tabs)
	_tab_pack = _btn("손 포장", _show_tab.bind("pack"), 160)
	_tab_pack.toggle_mode = true
	tabs.add_child(_tab_pack)
	_tab_craft = _btn("손 제작", _show_tab.bind("craft"), 160)
	_tab_craft.toggle_mode = true
	tabs.add_child(_tab_craft)
	# 안내 한 줄 + 진행 중인 손 작업
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 20)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size = Vector2(0, 56)
	v.add_child(_hint)
	_work_row = HBoxContainer.new()
	_work_row.add_theme_constant_override("separation", 8)
	v.add_child(_work_row)
	_work_bar = InfoPanel.Bar.new()
	_work_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_work_row.add_child(_work_bar)
	_work_label = Label.new()
	_work_label.add_theme_font_size_override("font_size", 20)
	_work_row.add_child(_work_label)
	_work_row.add_child(_btn("취소", _on_cancel, 110))
	_build_pack(v)
	_build_craft(v)
	visible = false


func _btn(text: String, cb: Callable, w: float) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(maxf(w, BTN), BTN)
	b.pressed.connect(cb)
	return b


func _slot(size: float):
	var s = InvSlot.new()
	s.draggable = false
	s.custom_minimum_size = Vector2(size, size)
	return s


func _build_pack(v: VBoxContainer) -> void:
	_page_pack = VBoxContainer.new()
	_page_pack.add_theme_constant_override("separation", 12)
	_page_pack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_page_pack)
	# 박스 칸 → 필요한 물건 (넣은 수 / 필요)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_page_pack.add_child(row)
	_box_slot = _slot(96)
	_box_slot.clicked.connect(func(_i, _sh) -> void: _take_box())
	row.add_child(_box_slot)
	_needs = HBoxContainer.new()
	_needs.add_theme_constant_override("separation", 6)
	_needs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_needs)
	# [포장] · 결과 칸
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	_page_pack.add_child(foot)
	_seal_btn = _btn("포장", _on_seal, 260)
	_seal_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_seal_btn)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp)
	var rl := Label.new()
	rl.text = "완성 →"
	rl.add_theme_font_size_override("font_size", 20)
	rl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(rl)
	_result_slot = _slot(96)
	_result_slot.clicked.connect(func(_i, _sh) -> void: _take_result())
	foot.add_child(_result_slot)


func _build_craft(v: VBoxContainer) -> void:
	_page_craft = VBoxContainer.new()
	_page_craft.add_theme_constant_override("separation", 10)
	_page_craft.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_page_craft)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, RECIPE_ROWS * (InvSlot.SIZE + 6))
	DragScroll.attach(sc)
	_page_craft.add_child(sc)
	_recipe_grid = GridContainer.new()
	_recipe_grid.columns = RECIPE_COLS
	_recipe_grid.add_theme_constant_override("h_separation", 6)
	_recipe_grid.add_theme_constant_override("v_separation", 6)
	sc.add_child(_recipe_grid)
	for r in DB.hand_recipes:
		var s = _slot(InvSlot.SIZE)
		var out_id: String = r["out"].keys()[0]
		s.show_item(out_id, int(r["out"][out_id]))
		s.clicked.connect(func(_i, _sh) -> void: _pick_recipe(r))
		_recipe_grid.add_child(s)
		_recipe_slots.append(s)
	_detail = HBoxContainer.new()
	_detail.add_theme_constant_override("separation", 6)
	_page_craft.add_child(_detail)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	_page_craft.add_child(foot)
	_make_btn = _btn("만들기", func() -> void: pass, 260)
	_make_btn.button_down.connect(_on_make_down)
	_make_btn.button_up.connect(_on_make_up)
	foot.add_child(_make_btn)
	_time_label = Label.new()
	_time_label.add_theme_font_size_override("font_size", 20)
	_time_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_time_label)
	_pick = DB.hand_recipes[0] if not DB.hand_recipes.is_empty() else null


# ---------- 열고 닫기 ----------

func open(b: HandBench) -> void:
	bench = b
	visible = true
	_show_tab(tab)
	refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	player.cancel_work("")   # 창을 닫으면 그 단계만 취소 (재료는 그대로)
	_repeat_job = false
	bench = null
	closed.emit()


func _show_tab(t: String) -> void:
	tab = t
	_page_pack.visible = t == "pack"
	_page_craft.visible = t == "craft"
	_tab_pack.set_pressed_no_signal(t == "pack")
	_tab_craft.set_pressed_no_signal(t == "craft")
	# 손 포장일 때만 가방 탭 = 작업대로 (손 제작 중엔 보통 가방)
	if inv_panel != null and visible:
		inv_panel.set_transfer(self if t == "pack" else null)
	refresh()


func _process(dt: float) -> void:
	if not visible:
		return
	if _make_down >= 0.0:
		_make_down += dt
		if _make_down >= REPEAT_HOLD and not _repeat_job:
			_repeat_job = true   # 꾹: 재료가 떨어질 때까지
			if not player.is_working():
				_craft(_pick)
	_t -= dt
	if _t > 0.0:
		return
	_t = REFRESH_SEC
	refresh()


# ---------- 그리기 ----------

func refresh() -> void:
	if bench == null:
		return
	var working: bool = player.is_working()
	_work_row.visible = working
	if working:
		_work_bar.set_value(player.progress(), Palette.c(Palette.LIME))
		_work_label.text = "%s · %.1f초" % [player.work_label, player.work_left()]
	if tab == "pack":
		_refresh_pack(working)
	else:
		_refresh_craft(working)
	if inv_panel != null and inv_panel.visible:
		inv_panel.refresh()


func _refresh_pack(working: bool) -> void:
	var box: Item = bench.box
	_box_slot.show_item(box.id if box != null else "", 1 if box != null else 0)
	_result_slot.show_item(bench.result.id if bench.result != null else "", 1 if bench.result != null else 0)
	for c in _needs.get_children():
		c.queue_free()
	if box != null and box.has_request():
		for n in box.request["items"]:
			_need_entry(n, "%d/%d" % [box.count_of(n), int(box.request["items"][n])], box.need_of(n) == 0)
		if bool(box.request.get("fragile", false)):
			_need_entry("완충재", "완충재" if box.cushion else "완충재 0/1", box.cushion)
	elif box != null and not box.contents.is_empty():
		_need_entry(box.contents[0], "%d/4 판매용" % box.contents.size(), box.contents.size() >= 4)
	var tapes: int = player.inventory.count(TAPE)
	var need: int = bench.tape_need()
	_seal_btn.text = "포장 (테이프 %d · %d초)" % [need, int(bench.seal_sec())]
	_seal_btn.disabled = working or not bench.can_seal() or tapes < need
	_hint.text = _pack_hint(box, tapes, need)


func _need_entry(id: String, text: String, done: bool) -> void:
	var col := VBoxContainer.new()
	var s = _slot(NEED_SLOT)
	s.show_item(id, 0)
	s.set_dim(done)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(s)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Palette.c(Palette.LIME) if done else Palette.c(Palette.PAPER))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)
	_needs.add_child(col)


func _pack_hint(box: Item, tapes: int, need: int) -> String:
	if bench.result != null:
		return "완성! 결과 칸을 탭하면 가방으로 → 출하대 정보창에서 가방의 택배를 탭해 올려요"
	if box == null:
		return "가방에서 빈 택배 박스를 탭해 펼쳐요 (%d초)" % int(DB.pack_sec("unfold"))
	if bench.can_seal():
		if tapes < need:
			return "다 찼어요! 박스 테이프 %d개가 있어야 포장할 수 있어요 (손 제작에서 만들어요)" % need
		return "다 찼어요! [포장]을 누르세요 · 박스 칸을 탭하면 박스째 꺼내요 (포장기에 넣기)"
	if not box.has_request() and box.contents.is_empty():
		return "요청서를 탭해 붙여요 (%d초) · 요청서 없이 같은 온전한 물건 4개를 담으면 판매용" % int(DB.pack_sec("sheet"))
	var s := "필요한 물건을 탭 (1개 %d초 · 꾹 = 필요한 만큼). 필요 없는 물건은 흐리게 보여요" % int(DB.pack_sec("item"))
	if bench.needs_cushion():
		s += " · 깨지기 쉬움: 완충재를 넣으면 보상이 늘어요"
	return s


func _refresh_craft(working: bool) -> void:
	var inv: Inventory = player.inventory
	for i in _recipe_slots.size():
		var r: Dictionary = DB.hand_recipes[i]
		_recipe_slots[i].set_marks(_pick == r, false)
		_recipe_slots[i].set_dim(not _has_inputs(r))
	for c in _detail.get_children():
		c.queue_free()
	if _pick == null:
		return
	for n in _pick["in"]:
		_detail_entry(n, "×%d (%d)" % [int(_pick["in"][n]), inv.count(n)], inv.count(n) >= int(_pick["in"][n]))
	var arrow := Label.new()
	arrow.text = "→"
	arrow.add_theme_font_size_override("font_size", 36)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_detail.add_child(arrow)
	for n in _pick["out"]:
		_detail_entry(n, "×%d" % int(_pick["out"][n]), true)
	_time_label.text = "%s · 손 %d초%s" % [_pick["src"], int(_pick["t"]), "  (꾹 = 반복 중)" if _repeat_job and working else "  (꾹 = 재료가 떨어질 때까지)"]
	_make_btn.disabled = (working and not _repeat_job) or not _has_inputs(_pick)
	_hint.text = "만들 것을 고르고 [만들기] · 재료는 가방에서 써요. %s" % ("" if _has_inputs(_pick) else "재료가 모자라요")


func _detail_entry(id: String, text: String, ok: bool) -> void:
	var col := VBoxContainer.new()
	var s = _slot(NEED_SLOT)
	s.show_item(id, 0)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(s)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Palette.c(Palette.PAPER) if ok else Palette.c(Palette.RED))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)
	_detail.add_child(col)


# ---------- 가방 → 작업대 (inventory_panel.transfer) ----------

func can_accept(id: String) -> bool:
	if bench == null or bench.result != null:
		return false
	if bench.box == null:
		return bench.can_place_box(id)
	if id == "요청서":
		return not bench.box.has_request() and bench.box.contents.is_empty()
	return bench.wants_item(id)


func give(inv_slot: int, mode: String) -> void:
	var inv: Inventory = player.inventory
	var id := inv.id_at(inv_slot)
	var node = inv_panel.slot_node(inv_slot) if inv_panel != null else null
	if id == "" or bench == null:
		return
	if player.is_working():
		_fail(node, "지금 하는 손 작업이 끝나면 해요")
		return
	if bench.result != null:
		_fail(node, "완성된 택배를 먼저 결과 칸에서 꺼내 주세요")
		return
	var it: Item = inv.item_at(inv_slot)
	if bench.box == null:
		if not bench.can_place_box(id):
			_fail(node, "먼저 빈 택배 박스를 탭해 펼쳐요")
			return
		_start("unfold", it, id, false)
	elif id == "요청서":
		if not bench.can_attach(it):
			_fail(node, "빈 박스에만 요청서를 붙여요" if it.has_request() else "쓸 수 없는 요청서예요")
			return
		_start("sheet", it, id, false)
	elif bench.wants_item(id):
		_start("item", it, id, mode == "all")
	else:
		_fail(node, "이 박스에 필요 없는 물건이에요")


func _start(kind: String, it: Item, id: String, repeat: bool) -> void:
	var sec := 0.0
	var label := ""
	match kind:
		"unfold":
			sec = DB.pack_sec("unfold")
			label = "박스 펼치기"
		"sheet":
			sec = DB.pack_sec("sheet")
			label = "요청서 붙이기"
		"item":
			sec = DB.pack_sec("cushion" if id == "완충재" else "item")
			label = "%s 담기" % id
		"seal":
			sec = bench.seal_sec()
			label = "포장" if not bench.is_sale() else "판매용 포장"
	_repeat_job = repeat
	player.start_work(bench, sec, label, _finish.bind(kind, it, id, repeat))
	refresh()


func _finish(kind: String, it: Item, id: String, repeat: bool) -> void:
	## 단계가 끝났어요: 이때 가방에서 꺼내 작업대에 반영해요 (그 사이 가방이 바뀌었으면 다시 확인)
	if bench == null:
		return
	var inv: Inventory = player.inventory
	match kind:
		"unfold":
			var got := _take_from_inv(it, id)
			if got != null and not bench.place_box(got):
				inv.add(got, 1)
		"sheet":
			var got := _take_from_inv(it, id)
			if got != null:
				if bench.attach(got):
					pass   # 요청서는 박스에 붙어 사라져요
				else:
					inv.add(got, 1)
		"item":
			if bench.wants_item(id) and inv.count(id) > 0:
				inv.remove(id, 1)
				bench.add_item(id)
				if repeat and bench.wants_item(id) and inv.count(id) > 0:
					_start("item", null, id, true)
					return
		"seal":
			if bench.can_seal() and inv.count(TAPE) >= bench.tape_need():
				inv.remove(TAPE, bench.tape_need())
				bench.seal()
	_repeat_job = false
	refresh()


func _take_from_inv(it: Item, id: String) -> Item:
	## 고른 그 물건(요청서·담긴 박스처럼 하나뿐인 것)이 아직 가방에 있으면 그것을, 쌓는 물건이면 1개를
	var inv: Inventory = player.inventory
	if it != null and not it.is_plain():
		for i in Inventory.SLOTS:
			var s = inv.slots[i]
			if s != null and s["item"] == it:
				var out: Array = inv.remove(id, 1, i)
				return out[0] if not out.is_empty() else null
		return null
	var got: Array = inv.remove(id, 1)
	return got[0] if not got.is_empty() else null


func _fail(node, why: String) -> void:
	if node != null:
		node.shake()
	hud.show_message(why)


# ---------- 버튼 ----------

func _on_cancel() -> void:
	_repeat_job = false
	player.cancel_work("손 작업을 멈췄어요 (재료는 그대로)")
	refresh()


func _on_seal() -> void:
	if player.is_working() or not bench.can_seal():
		return
	if player.inventory.count(TAPE) < bench.tape_need():
		hud.show_message("박스 테이프 %d개가 필요해요" % bench.tape_need())
		return
	_start("seal", null, TAPE, false)


func _take_result() -> void:
	if bench == null or bench.result == null:
		return
	if player.inventory.space_for(bench.result) <= 0:
		_fail(_result_slot, "가방이 가득 찼어요")
		return
	var it := bench.take_result()
	player.inventory.add(it, 1)
	hud.show_message("%s을(를) 가방에 넣었어요" % it.id)
	refresh()


func _take_box() -> void:
	## 박스 칸 탭: 담던 박스를 그대로 가방으로 (포장기에 넣거나 나중에 이어서)
	if bench == null or bench.box == null:
		return
	if player.is_working():
		_fail(_box_slot, "손 작업 중이에요")
		return
	if player.inventory.space_for(bench.box) <= 0:
		_fail(_box_slot, "가방이 가득 찼어요")
		return
	player.inventory.add(bench.take_box(), 1)
	refresh()


# ---------- 손 제작 ----------

func _pick_recipe(r: Dictionary) -> void:
	_pick = r
	refresh()


func _has_inputs(r) -> bool:
	if r == null:
		return false
	for n in r["in"]:
		if player.inventory.count(n) < int(r["in"][n]):
			return false
	return true


func _has_room(r) -> bool:
	for n in r["out"]:
		if player.inventory.space_for(n) < int(r["out"][n]):
			return false
	return true


func _on_make_down() -> void:
	_make_down = 0.0
	_repeat_job = false
	if not player.is_working():
		_craft(_pick)


func _on_make_up() -> void:
	_make_down = -1.0   # 반복 중이면 재료가 떨어질 때까지 계속해요


func _craft(r) -> void:
	if r == null or bench == null:
		return
	if not _has_inputs(r):
		hud.show_message("재료가 모자라요")
		_repeat_job = false
		return
	if not _has_room(r):
		hud.show_message("가방에 결과물을 넣을 자리가 없어요")
		_repeat_job = false
		return
	var out_id: String = r["out"].keys()[0]
	player.start_work(bench, float(r["t"]), "%s 만들기" % out_id, _craft_done.bind(r))
	refresh()


func _craft_done(r: Dictionary) -> void:
	var inv: Inventory = player.inventory
	if _has_inputs(r) and _has_room(r):
		for n in r["in"]:
			inv.remove(n, int(r["in"][n]))
		for n in r["out"]:
			inv.add(n, int(r["out"][n]))
		if _repeat_job and _has_inputs(r) and _has_room(r) and visible:
			_craft(r)
			return
	_repeat_job = false
	refresh()
