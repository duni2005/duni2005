class_name StaffRoster
extends RefCounted
## 직원 명부 (시뮬레이션 쪽): 지원자 · 고용 · 해고 · 출퇴근 · 밤 수당 (data/staff.json = 부록 C-4 임시값).
## 화면 속 직원(걷는 몸)은 WorkerManager가 이 명부의 신호를 받아 만들고 내보내요.
##   09:00  지원자 새로 (열린 종류마다 2~3명) · 지난밤 수당을 받은(또는 새로 고용한) 직원은 출근(arrived), 못 받으면 결근
##          (연속 quit_after번이면 떠나요: quit)
##   낮 고용 → 바로 출근(arrived) / 밤 고용 → 다음 날 출근
##   18:00  모두 퇴근(left_work) · 밤에 수당 주기(pay) — 받으면 못 받은 횟수 0
## 직원 한 명 = Dictionary:
##   id · name · face(얼굴 도트 번호) · kind(data/workers.json 이름) · hired_day · today(오늘 처리 수)
##   unpaid(연속으로 못 받은 수당 0/1/2) · status("work" 출근 / "absent" 결근 / "off" 퇴근)
##   paid(오늘 밤 받았는지) · fresh(밤에 고용 → 다음 날 출근) · test(디버그 시험용: 돈 없이 · 수당 없음)

signal changed
signal arrived(entry: Dictionary)   # 정문으로 들어와 일을 시작해요
signal left_work                    # 18:00: 모두 정문으로 나가요
signal fired(entry: Dictionary)     # 해고: 정문으로 나가요
signal quit(entry: Dictionary)      # 수당을 못 받아 떠났어요 (알림)

const FACE_VARIANTS := 6            # SpriteGen.FACE_VARIANTS와 같아요

var factory = null
var cfg := {}
var staff: Array = []
var applicants: Array = []
var revision := 0
var _next_id := 1
var _rng := RandomNumberGenerator.new()


func setup(f) -> void:
	factory = f
	cfg = DB.staff
	_rng.randomize()
	f.day_cycle.day_started.connect(_on_day_started)
	f.day_cycle.night_started.connect(_on_night_started)


func reset() -> void:
	## 새 큰방: 직원·지원자 모두 비워요 (WorkerManager도 left_work 없이 몸을 치워요: changed 뒤 sync)
	staff.clear()
	applicants.clear()
	_next_id = 1
	_bump()


func reseed(s: int) -> void:
	_rng.seed = s


func _bump() -> void:
	revision += 1
	changed.emit()


# ---------- 표 ----------

func kind_cfg(kind: String) -> Dictionary:
	return cfg.get("kinds", {}).get(kind, {})


func hire_cost(kind: String) -> int:
	return int(kind_cfg(kind).get("hire", 0))


func wage_of(e: Dictionary) -> int:
	return 0 if e.get("test", false) else int(kind_cfg(e["kind"]).get("wage", 0))


func hire_limit() -> int:
	return int(factory.grade_info().get("hire_limit", 0))


func open_kinds() -> Array:
	## 지금 등급에서 열린 종류 중 직원 AI가 있는 것
	var out := []
	for k in factory.grade_info().get("workers", []):
		if DB.workers.has(k) and not out.has(k):
			out.append(k)
	return out


func coming_soon() -> Array:
	return cfg.get("coming_soon", [])


func count() -> int:
	## 고용 인원 (디버그 시험용은 빼요)
	var n := 0
	for e in staff:
		if not e.get("test", false):
			n += 1
	return n


func get_entry(id: int) -> Variant:
	for e in staff:
		if int(e["id"]) == id:
			return e
	return null


func get_applicant(id: int) -> Variant:
	for a in applicants:
		if int(a["id"]) == id:
			return a
	return null


func working() -> Array:
	var out := []
	for e in staff:
		if e["status"] == "work":
			out.append(e)
	return out


# ---------- 지원자 ----------

func _roll_applicants() -> void:
	applicants.clear()
	var r: Array = cfg.get("applicants", [2, 3])
	for k in open_kinds():
		for i in _rng.randi_range(int(r[0]), int(r[1])):
			applicants.append(_make_person(k))


func _make_person(kind: String) -> Dictionary:
	var intros: Array = kind_cfg(kind).get("intros", [""])
	return {"id": _new_id(), "name": _free_name(), "face": _rng.randi_range(0, FACE_VARIANTS - 1), "kind": kind,
		"hire": hire_cost(kind), "wage": int(kind_cfg(kind).get("wage", 0)), "intro": intros[_rng.randi_range(0, intros.size() - 1)]}


func _new_id() -> int:
	_next_id += 1
	return _next_id - 1


func _free_name() -> String:
	## 지금 직원·지원자와 겹치지 않는 가상 이름 (다 쓰면 번호를 붙여요)
	var names: Array = cfg.get("names", ["아르바이트"])
	var used := {}
	for e in staff + applicants:
		used[e["name"]] = true
	var free := names.filter(func(n) -> bool: return not used.has(n))
	if not free.is_empty():
		return free[_rng.randi_range(0, free.size() - 1)]
	return "%s %d" % [names[_rng.randi_range(0, names.size() - 1)], _next_id]


# ---------- 고용 · 해고 ----------

func hire_reason(a: Dictionary) -> String:
	## 고용 버튼을 못 누르는 이유 ("" = 고용할 수 있어요)
	if not open_kinds().has(a["kind"]):
		return "아직 열리지 않은 종류예요"
	if count() >= hire_limit():
		return "고용 가능 인원이 꽉 찼어요 (%d명)" % hire_limit()
	if factory.wallet.money < int(a["hire"]):
		return "돈이 모자라요"
	return ""


func hire(applicant_id: int) -> String:
	## 지원자 고용: 고용비를 내고, 낮이면 바로 정문으로 들어와요 (밤이면 다음 날 출근). 못 하면 이유
	var a = get_applicant(applicant_id)
	if a == null:
		return "없는 지원자예요"
	var why := hire_reason(a)
	if why != "":
		return why
	if not factory.wallet.spend(int(a["hire"]), "고용: %s" % a["name"]):
		return "돈이 모자라요"
	applicants.erase(a)
	var e := _entry_from(a, false)
	staff.append(e)
	_start_or_wait(e)
	_bump()
	return ""


func add_test(kind: String) -> Dictionary:
	## 디버그 시험용 고용: 돈·인원 제한 없이, 수당 없이 (지원자 목록과 상관없어요)
	var e := _entry_from(_make_person(kind), true)
	e["name"] = "(시험) " + e["name"]
	staff.append(e)
	_start_or_wait(e)
	_bump()
	return e


func _entry_from(a: Dictionary, test: bool) -> Dictionary:
	return {"id": int(a["id"]), "name": a["name"], "face": int(a["face"]), "kind": a["kind"], "hired_day": int(factory.day),
		"today": 0, "unpaid": 0, "status": "off", "paid": false, "fresh": false, "test": test}


func _start_or_wait(e: Dictionary) -> void:
	if factory.is_night():
		e["status"] = "off"
		e["fresh"] = true   # 오늘 밤 고용: 내일 수당 없이 출근
	else:
		e["status"] = "work"
		arrived.emit(e)


func fire(id: int) -> bool:
	## 해고 (환불 없음): 명부에서 빼고, 출근해 있던 직원은 정문으로 나가요
	var e = get_entry(id)
	if e == null:
		return false
	staff.erase(e)
	fired.emit(e)
	_bump()
	return true


# ---------- 수당 ----------

func owes(e: Dictionary) -> bool:
	## 오늘 밤 아직 수당을 안 받았는지 (시험용·오늘 밤 새로 고용한 직원은 줄 게 없어요)
	return factory.is_night() and not e["paid"] and not e["fresh"] and wage_of(e) > 0


func owed_total() -> int:
	var s := 0
	for e in staff:
		if owes(e):
			s += wage_of(e)
	return s


func pay(id: int) -> String:
	## 밤에 수당 주기 → 못 받은 횟수 0. 못 하면 이유
	var e = get_entry(id)
	if e == null:
		return "없는 직원이에요"
	if not factory.is_night():
		return "수당은 밤에 줘요"
	if not owes(e):
		return "이미 줬어요"
	if not factory.wallet.spend(wage_of(e), "수당: %s" % e["name"]):
		return "돈이 모자라요"
	e["paid"] = true
	e["unpaid"] = 0
	_bump()
	return ""


func pay_all() -> int:
	## 전체 지급: 돈이 되는 만큼 차례로. 준 사람 수
	var n := 0
	for e in staff:
		if owes(e) and pay(int(e["id"])) == "":
			n += 1
	return n


# ---------- 하루 ----------

func _on_night_started(_d: int) -> void:
	for e in staff:
		e["status"] = "off"
		e["paid"] = false
	left_work.emit()
	_bump()


func _on_day_started(_d: int) -> void:
	_roll_applicants()
	var absent_after := int(cfg.get("absent_after", 1))
	var quit_after := int(cfg.get("quit_after", 2))
	for e in staff.duplicate():
		e["today"] = 0
		if e["test"] or e["paid"] or e["fresh"]:
			e["unpaid"] = 0
			e["status"] = "work"
		elif int(e["hired_day"]) < int(factory.day):
			e["unpaid"] = int(e["unpaid"]) + 1
			if int(e["unpaid"]) >= quit_after:
				staff.erase(e)
				quit.emit(e)
				continue
			e["status"] = "absent" if int(e["unpaid"]) >= absent_after else "work"
		else:
			e["status"] = "work"   # 오늘(1일차 아침 등) 고용
		e["paid"] = false
		e["fresh"] = false
	for e in staff:
		if e["status"] == "work":
			arrived.emit(e)
	_bump()


func count_work(staff_id: int) -> void:
	## 직원이 하나 처리했어요 (배달한 택배 · 고친 설비)
	var e = get_entry(staff_id)
	if e != null:
		e["today"] = int(e["today"]) + 1


# ---------- 저장 ----------

func to_save() -> Dictionary:
	return {"staff": staff.duplicate(true), "applicants": applicants.duplicate(true), "next_id": _next_id}


func load_save(d: Dictionary) -> void:
	staff.clear()
	applicants.clear()
	for e in d.get("staff", []):
		if e is Dictionary and DB.workers.has(str(e.get("kind", ""))):
			var x: Dictionary = e.duplicate(true)
			for k in ["id", "face", "hired_day", "today", "unpaid"]:
				x[k] = int(x.get(k, 0))
			staff.append(x)
	for a in d.get("applicants", []):
		if a is Dictionary:
			var y: Dictionary = a.duplicate(true)
			for k in ["id", "face", "hire", "wage"]:
				y[k] = int(y.get(k, 0))
			applicants.append(y)
	_next_id = int(d.get("next_id", 1))
	_bump()
