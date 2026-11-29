extends "res://scripts/view/computer/app_base.gd"
## 아르바이트 앱 (노란 구인 게시판 '일손구함 게시판'): 탭 [지원자] [우리 직원].
##   지원자: 매일 09:00 열린 종류마다 2~3명 (얼굴 · 이름 · 종류 · 고용비 · 일일 수당 · 한 줄 소개) → [고용]
##           (돈이 모자라거나 인원이 꽉 차면 버튼이 꺼지고 이유). 아래엔 아직 못 쓰는 종류를 흑백 '준비 중'·'○등급부터'로.
##   우리 직원: 상태 · 오늘 처리 수 · 수당 상태 · [해고](확인, 환불 없음). 밤엔 카드마다 [수당 주기], 위에 [전체 지급(합계)].
## 바꾸는 것은 factory.staff(StaffRoster)의 hire · fire · pay · pay_all로만.

const FACE := 64.0
const SMALL := 20
const STATUS_TEXT := {"work": "출근", "absent": "결근", "off": "퇴근"}
const STATUS_COLOR := {"work": Palette.GREEN, "absent": Palette.G3, "off": Palette.BLUE_D}

var tab := "apply"
var _key := ""
var _tab_btns := {}
var _summary: Label
var _pay_all_btn: Button
var _overlay: Control


func roster() -> StaffRoster:
	return main.factory.staff


func build_content() -> void:
	_summary = Label.new()
	_summary.add_theme_font_size_override("font_size", SMALL)
	_summary.add_theme_color_override("font_color", Palette.c(Palette.INK))
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header_right.add_child(_summary)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	top.add_child(row)
	for t in [["apply", "지원자"], ["staff", "우리 직원"]]:
		var b := _text_btn(t[1], _set_tab.bind(t[0]))
		b.custom_minimum_size.x = 200
		row.add_child(b)
		_tab_btns[t[0]] = b
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	_pay_all_btn = _text_btn("", _on_pay_all)
	row.add_child(_pay_all_btn)
	cards.resized.connect(func() -> void: _key = "")   # 폭이 바뀌면 1열/2열 다시
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.visible = false
	add_child(_overlay)


func refresh() -> void:
	var st := roster()
	var f = main.factory
	var night: bool = f.is_night()
	_summary.text = "직원 %d / %d명 · 돈 %s%s" % [st.count(), st.hire_limit(), _won(f.wallet.money), ("\n오늘 밤 줄 수당 %s" % _won(st.owed_total())) if night else ""]
	_tab_btns["apply"].text = "지원자 %d" % st.applicants.size()
	_tab_btns["staff"].text = "우리 직원 %d" % st.staff.size()
	for k in _tab_btns:
		_tab_btns[k].theme_type_variation = "ModeOn" if k == tab else ""
	var owed: int = st.owed_total()
	_pay_all_btn.visible = tab == "staff" and night
	_pay_all_btn.text = "전체 지급 (합계 %s)" % _won(owed)
	_pay_all_btn.disabled = owed <= 0 or f.wallet.money < owed
	var key := "%s|%d|%d|%s|%d" % [tab, st.revision, f.wallet.money, str(night), f.grade]
	if key != _key:
		_key = key
		_rebuild()


func _set_tab(t: String) -> void:
	tab = t
	_key = ""
	refresh()


# ---------- 목록 ----------

func _rebuild() -> void:
	for c in cards.get_children():
		c.queue_free()
	if tab == "apply":
		_rebuild_applicants()
	else:
		_rebuild_staff()


func _rebuild_applicants() -> void:
	var st := roster()
	if st.applicants.is_empty():
		add_card("지원자가 없어요", "매일 09:00에 새 지원자가 올라와요")
	else:
		var g := make_grid()
		for a in st.applicants:
			g.add_child(_applicant_card(a))
	# 아직 못 쓰는 종류: 흑백
	var g2 := make_grid()
	for k in DB.worker_names:
		if not st.open_kinds().has(k):
			g2.add_child(_locked_card(k, "%d등급부터" % _grade_of(k)))
	for k in st.coming_soon():
		g2.add_child(_locked_card(k, "준비 중"))


func _grade_of(kind: String) -> int:
	for g in range(1, 6):
		if DB.grades.has(g) and DB.grades[g].get("workers", []).has(kind):
			return g
	return 5


func _rebuild_staff() -> void:
	var st := roster()
	if st.staff.is_empty():
		add_card("아직 직원이 없어요", "[지원자] 탭에서 고용해요 · 고용 가능 %d명" % st.hire_limit())
		return
	var g := make_grid()
	for e in st.staff:
		g.add_child(_staff_card(e))


func _applicant_card(a: Dictionary) -> Control:
	var st := roster()
	var c := _card_frame(accent)
	var h: HBoxContainer = c.get_child(0)
	h.add_child(_face(str(a["kind"]), int(a["face"]), false))
	var mid := _col(h)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	mid.add_child(name_row)
	name_row.add_child(_label(str(a["name"]), 28, Palette.INK))
	name_row.add_child(_badge(DB.workers[a["kind"]].get("short", a["kind"]), Palette.BROWN))
	mid.add_child(_label("\"%s\"" % a["intro"], SMALL, Palette.G2))
	mid.add_child(_label("고용비 %s · 일일 수당 %s" % [_won(int(a["hire"])), _won(int(a["wage"]))], SMALL, Palette.GREEN_D))
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(right)
	var why: String = st.hire_reason(a)
	var b := _text_btn("고용", _on_hire.bind(int(a["id"])))
	b.custom_minimum_size.x = 140
	b.disabled = why != ""
	right.add_child(b)
	if why != "":
		var l := _label(why, 16, Palette.RED_D)
		l.custom_minimum_size.x = 140
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		right.add_child(l)
	return c


func _locked_card(kind: String, why: String) -> Control:
	var c := _card_frame(Palette.G3, Palette.G4)
	var h: HBoxContainer = c.get_child(0)
	var job := str(DB.workers[kind]["job"]) if DB.workers.has(kind) else "delivery"
	h.add_child(_face_of(job, 0, true))
	var mid := _col(h)
	mid.add_child(_label(kind, 24, Palette.G2))
	mid.add_child(_label(why, SMALL, Palette.G2))
	return c


func _staff_card(e: Dictionary) -> Control:
	var st := roster()
	var night: bool = main.factory.is_night()
	var c := _card_frame(STATUS_COLOR.get(e["status"], accent))
	var h: HBoxContainer = c.get_child(0)
	h.add_child(_face(str(e["kind"]), int(e["face"]), e["status"] == "absent"))
	var mid := _col(h)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	mid.add_child(name_row)
	name_row.add_child(_label(str(e["name"]), 28, Palette.INK))
	name_row.add_child(_badge(STATUS_TEXT.get(e["status"], e["status"]), STATUS_COLOR.get(e["status"], Palette.G3)))
	name_row.add_child(_badge(DB.workers[e["kind"]].get("short", e["kind"]), Palette.BROWN))
	mid.add_child(_label("오늘 처리 %d · 고용 %d일차" % [int(e["today"]), int(e["hired_day"])], SMALL, Palette.G2))
	mid.add_child(_label(_wage_text(e, night), SMALL, Palette.RED_D if int(e["unpaid"]) > 0 or st.owes(e) else Palette.GREEN_D))
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 8)
	h.add_child(right)
	if night and st.owes(e):
		var pb := _text_btn("수당 주기 %s" % _won(st.wage_of(e)), _on_pay.bind(int(e["id"])))
		pb.disabled = main.factory.wallet.money < st.wage_of(e)
		right.add_child(pb)
	var fb := _text_btn("해고", _confirm_fire.bind(e))
	fb.custom_minimum_size.x = 140
	right.add_child(fb)
	return c


func _wage_text(e: Dictionary, night: bool) -> String:
	var st := roster()
	if e.get("test", false):
		return "시험용 (수당 없음)"
	if night:
		if e["fresh"]:
			return "오늘 밤 고용 · 내일 출근 (수당 없음)"
		if e["paid"]:
			return "오늘 밤 수당 %s 지급함 · 내일 출근" % _won(st.wage_of(e))
		var warn := " · 안 주면 떠나요!" if int(e["unpaid"]) + 1 >= int(DB.staff.get("quit_after", 2)) else " · 안 주면 내일 결근"
		return "오늘 밤 수당 %s 아직%s" % [_won(st.wage_of(e)), warn]
	if int(e["unpaid"]) > 0:
		return "수당을 %d번 못 받았어요 (오늘 결근) · 밤에 주면 내일 출근" % int(e["unpaid"])
	return "수당 %s · 밤 18:00 뒤에 줘요" % _won(st.wage_of(e))


# ---------- 버튼 ----------

func _on_hire(id: int) -> void:
	var why := roster().hire(id)
	if why != "":
		_popup("고용하지 못했어요", why, [])
	_key = ""
	refresh()


func _on_pay(id: int) -> void:
	var e = roster().get_entry(id)
	var wage: int = roster().wage_of(e) if e != null else 0
	var why := roster().pay(id)
	if why != "":
		_popup("수당을 주지 못했어요", why, [])
	else:
		_coin_pop(wage)
	_key = ""
	refresh()


func _on_pay_all() -> void:
	var total := roster().owed_total()
	var n := roster().pay_all()
	if n > 0:
		_coin_pop(total - roster().owed_total())
	_key = ""
	refresh()


func _confirm_fire(e: Dictionary) -> void:
	_popup("%s 님을 해고할까요?" % e["name"], "고용비는 돌려받지 못해요.\n들고 있던 택배는 출하대에 돌려놓고 정문으로 나가요.",
		[["해고", _do_fire.bind(int(e["id"]))]])


func _do_fire(id: int) -> void:
	roster().fire(id)
	_key = ""
	refresh()


func _coin_pop(amount: int) -> void:
	## 수당 지급 동전 연출 (15단계 동전처럼): 화면 가운데에서 동전과 '-₩' 글씨가 떠올라 사라져요
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coin := TextureRect.new()
	var a := AtlasTexture.new()
	a.atlas = Art.tex("ui16")
	a.region = Rect2(SpriteGen.UI16.find("coin") * 16, 0, 16, 16)
	coin.texture = a
	coin.custom_minimum_size = Vector2(48, 48)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	h.add_child(coin)
	var l := _label("-" + _won(amount), 36, Palette.YELLOW)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Palette.c(Palette.INK))
	h.add_child(l)
	add_child(h)
	h.position = size * 0.5 - Vector2(120, 24)
	var tw := create_tween()
	tw.tween_property(h, "position:y", h.position.y - 120.0, 0.9)
	tw.parallel().tween_property(h, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tw.tween_callback(h.queue_free)


# ---------- 작은 도우미 ----------

func _card_frame(border: int, bg: int = Palette.PAPER) -> PanelContainer:
	var c := PanelContainer.new()
	c.custom_minimum_size = Vector2(0, CARD_MIN_H)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_stylebox_override("panel", _flat(bg, 3, border))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	c.add_child(h)
	return c


func _col(h: HBoxContainer) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	h.add_child(v)
	return v


func _face(kind: String, face: int, grey: bool) -> TextureRect:
	return _face_of(str(DB.workers[kind]["job"]), face, grey)


func _face_of(job: String, face: int, grey: bool) -> TextureRect:
	var t := TextureRect.new()
	var a := AtlasTexture.new()
	a.atlas = Art.tex("worker_faces")
	a.region = Rect2(SpriteGen.face_col(job, face) * 32, 0, 32, 32)
	t.texture = a
	t.custom_minimum_size = Vector2(FACE, FACE)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if grey:
		t.modulate = Color(0.45, 0.45, 0.45)   # 흑백 느낌 (결근 · 준비 중)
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
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(_label(t, 16, Palette.PAPER if Palette.c(col).get_luminance() < 0.55 else Palette.INK))
	return p


func _text_btn(t: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(BTN, BTN)
	b.pressed.connect(cb)
	return b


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
	v.add_child(_label(head, 28, Palette.INK))
	v.add_child(_label(body, SMALL, Palette.G1))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	for a in actions:
		h.add_child(_text_btn(a[0], _popup_action.bind(a[1])))
	h.add_child(_text_btn("닫기" if actions.is_empty() else "취소", _close_popup))
	_overlay.visible = true


func _popup_action(cb: Callable) -> void:
	cb.call()
	_overlay.visible = false


func _close_popup() -> void:
	_overlay.visible = false


static func _won(n: int) -> String:
	return preload("res://scripts/view/money_panel.gd").text_of(n)
