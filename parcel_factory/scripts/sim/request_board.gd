class_name RequestBoard
extends RefCounted
## 배달 요청함 (시뮬레이션 쪽). 하루 흐름은 DayCycle 신호로만:
##   09:00 day_started  → 등급 표(data/grades.json, 부록 C-1)대로 새 일반 요청. 그 등급 첫날엔 필수 요청도 한꺼번에.
##                        오늘의 주문 품목 = 그날 품목 풀에서 N종 (밤에 '내일의 품목'으로 미리 정해 둔 것).
##   18:00 night_started → 보유 최대치를 넘은 일반 요청은 오래된 것부터 '소멸' (필수는 최대치에 안 들고 소멸 안 해요).
##                         내일의 주문 품목을 미리 뽑아 공개해요.
## 요청 하나 (Dictionary): id · kind(normal/required) · items{이름: 개수} · tags[fragile/urgent/gift] ·
##   day · minute(받은 시각, 하루 분) · urgent_left(급송 남은 게임 초, 낮에만 줄어요) · reward(예상 보상) ·
##   state(waiting 대기 / printed 출력됨 / shipping 배송 중 / done 완료 / expired 소멸) · serial(마지막 출력 번호).
## 요청서 = Item("요청서"), request = {items, fragile, gift, id, serial}. 다시 출력하면 serial이 바뀌어 예전 요청서는 무효
##   (가지고 있던 요청서 물건은 '무효 요청서'로 바뀌고, 이미 박스에 붙었으면 그 택배는 출하대에 못 올라가요).
## 보상 = 기본 운임 + Σ(가치 × 개수) × 배율 (혼합 3종 이상 ×1.3 · 급송 제때 ×1.5 · 선물 ×2, 곱해요).
##   깨지기 쉬운데 완충재가 없으면 절반. 가치는 data/items.json의 value (부록 C-2). 완료 보상은 미정산 금액에 쌓여요(정산은 20단계).

const BASE_FARE := 2000
const MIX_KINDS := 3
const MIX_MULT := 1.3
const URGENT_MULT := 1.5
const GIFT_MULT := 2.0
const URGENT_HOURS := 2.0                    # 급송: 게임 2시간 안에 (낮 시간만 셈)
const CURRENT_GRADE_SHARE := 0.6             # 오늘의 품목: 현재 등급 품목 60%, 이전 등급 품목 40%
const AUTO_PRINT_SEC := 1.0
const STATES := {"waiting": "대기", "printed": "출력됨", "shipping": "배송 중", "done": "완료", "expired": "소멸"}
const TAGS := {"fragile": "깨지기 쉬움", "urgent": "급송", "gift": "선물"}

var factory = null
var requests: Array = []                     # 들어온 순서대로
var revision := 0                            # 바뀔 때마다 (앱이 다시 그릴지 판단)
var today_items: Array = []
var tomorrow_items: Array = []
var unsettled := 0                           # 미정산 금액 (20단계 정산 때 돈으로)
var today_done := 0
var print_to := "computer"                   # computer = 작업 컴퓨터 출력구 / inventory = 내 인벤토리
var auto_print := false
var urgent_first := true
var auto_unlocked := false                   # 디버그: 등급 3 미만에서도 자동·전부 출력
var required_given := {}                     # 등급 -> 필수 요청을 이미 받았는지
var player_inv: Inventory = null             # 출력 위치 '내 인벤토리' (main이 정해요)
var _sheets := {}                            # 요청 id -> 마지막으로 출력한 요청서 Item (다시 출력하면 무효로)
var _next_id := 1
var _auto_t := 0.0
var _rng := RandomNumberGenerator.new()


func setup(f) -> void:
	factory = f
	f.day_cycle.day_started.connect(_on_day_started)
	f.day_cycle.night_started.connect(_on_night_started)


func reset() -> void:
	requests.clear()
	_sheets.clear()
	today_items.clear()
	tomorrow_items.clear()
	required_given.clear()
	unsettled = 0
	today_done = 0
	auto_print = false
	_next_id = 1
	_rng.randomize()
	revision += 1


func reseed(s: int) -> void:
	_rng.seed = s


# ---------- 하루 ----------

func _on_day_started(_d: int) -> void:
	today_items = tomorrow_items if not tomorrow_items.is_empty() else pick_items()
	tomorrow_items = []
	today_done = 0
	var g: Dictionary = factory.grade_info()
	if not required_given.get(factory.grade, false):
		required_given[factory.grade] = true
		for i in int(g.get("required_requests", 0)):
			_add(_make("required", g))
	for i in int(g.get("daily_requests", 0)):
		_add(_make("normal", g))
	revision += 1


func _on_night_started(_d: int) -> void:
	for r in doomed():
		r["state"] = "expired"
		_void_sheet(r["id"])
	tomorrow_items = pick_items()
	revision += 1


func pick_items() -> Array:
	## 그날의 주문 품목 N종: 현재 등급 품목 60%, 이전 등급 품목 40% (1등급은 전부 현재)
	var g: Dictionary = factory.grade_info()
	var cur: Array = g.get("items", []).duplicate()
	var prev := []
	for k in range(1, factory.grade):
		prev.append_array(DB.grades[k].get("items", []))
	var out := []
	for i in int(g.get("today_kinds", 3)):
		var from: Array = cur if (prev.is_empty() or _rng.randf() < CURRENT_GRADE_SHARE) and not cur.is_empty() else prev
		if from.is_empty():
			from = cur if not cur.is_empty() else prev
		if from.is_empty():
			break
		var n: String = from[_rng.randi_range(0, from.size() - 1)]
		from.erase(n)
		out.append(n)
	return out


func _make(kind: String, g: Dictionary) -> Dictionary:
	## 표준 요청: 오늘의 품목 1종 · 개수 범위 / 복합 요청(일반에서 비율만큼): 2종 이상 또는 태그
	var pool: Array = today_items.duplicate()
	var items := {}
	var tags := []
	var q: Array = g.get("qty", [1, 3])
	var complex: bool = kind == "normal" and _rng.randf() < float(g.get("complex_ratio", 0.0)) and not pool.is_empty()
	if complex:
		var kinds := mini(pool.size(), _rng.randi_range(1, 3))
		for i in kinds:
			var n: String = pool[_rng.randi_range(0, pool.size() - 1)]
			pool.erase(n)
			items[n] = _rng.randi_range(1, 2)
		if _rng.randf() < float(g.get("urgent_ratio", 0.0)):
			tags.append("urgent")
		if _rng.randf() < float(g.get("gift_ratio", 0.0)):
			tags.append("gift")
		if items.size() == 1 and tags.is_empty():
			tags.append("urgent")   # 1종 복합 = 태그가 붙은 요청
	elif not pool.is_empty():
		items[pool[_rng.randi_range(0, pool.size() - 1)]] = _rng.randi_range(int(q[0]), int(q[1]))
	for n in items:
		if DB.is_fragile(n) and not tags.has("fragile"):
			tags.append("fragile")
	var r := {"id": _next_id, "kind": kind, "items": items, "tags": tags, "day": factory.day,
		"minute": GameClock.whole_minutes(factory.sim_time), "urgent_left": URGENT_HOURS * DayCycle.HOUR_SEC if tags.has("urgent") else -1.0,
		"state": "waiting", "serial": 0, "reward": 0, "paid": 0}
	_next_id += 1
	r["reward"] = reward_of(r, true, true)
	return r


func _add(r: Dictionary) -> void:
	if not r["items"].is_empty():
		requests.append(r)


func tick(dt: float) -> void:
	## 낮(공장이 도는 동안)만 불려요: 급송 남은 시간 · 자동 출력
	for r in requests:
		if r["urgent_left"] > 0.0 and (r["state"] == "waiting" or r["state"] == "printed"):
			r["urgent_left"] = maxf(0.0, r["urgent_left"] - dt)
	if auto_print and auto_available():
		_auto_t += dt
		if _auto_t >= AUTO_PRINT_SEC:
			_auto_t = 0.0
			var next = next_waiting()
			if next != null:
				print_sheet(next["id"])


# ---------- 조회 ----------

func get_req(id: int) -> Variant:
	for r in requests:
		if r["id"] == id:
			return r
	return null


func is_open(r: Dictionary) -> bool:
	return r["state"] == "waiting" or r["state"] == "printed"


func max_hold() -> int:
	return int(factory.grade_info().get("max_hold", 60))


func open_normal() -> Array:
	var out := []
	for r in requests:
		if r["kind"] == "normal" and is_open(r):
			out.append(r)
	return out


func doomed() -> Array:
	## 지금 밤이 되면 소멸할 요청: 최대치를 넘은 일반 요청 중 오래된 것부터
	var open := open_normal()
	var over := open.size() - max_hold()
	return open.slice(0, maxi(0, over))


func required_progress() -> Vector2i:
	var done := 0
	var total := 0
	for r in requests:
		if r["kind"] == "required":
			total += 1
			if r["state"] == "done":
				done += 1
	return Vector2i(done, total)


func new_count() -> int:
	## 배달 요청 앱 아이콘 배지: 아직 출력 안 한 요청 수
	var n := 0
	for r in requests:
		if r["state"] == "waiting":
			n += 1
	return n


func next_waiting() -> Variant:
	var best = null
	for r in requests:
		if r["state"] != "waiting":
			continue
		if best == null:
			best = r
		elif urgent_first and r["tags"].has("urgent") and not best["tags"].has("urgent"):
			best = r
	return best


func auto_available() -> bool:
	## 전부 출력·자동 출력: 기획상 3등급 기능 (디버그로 풀 수 있어요)
	return auto_unlocked or bool(factory.grade_info().get("auto_print", false))


# ---------- 보상 ----------

func reward_of(r: Dictionary, urgent_on_time: bool, cushioned: bool) -> int:
	var v := 0
	for n in r["items"]:
		v += DB.item_value(n) * int(r["items"][n])
	var m := 1.0
	if r["items"].size() >= MIX_KINDS:
		m *= MIX_MULT
	if r["tags"].has("urgent"):
		if not urgent_on_time:
			return 0   # 늦은 급송: 완료로 치지만 보상 0
		m *= URGENT_MULT
	if r["tags"].has("gift"):
		m *= GIFT_MULT
	var total := float(BASE_FARE) + float(v) * m
	if r["tags"].has("fragile") and not cushioned:
		total *= 0.5
	return int(round(total))


func reward_text(r: Dictionary) -> String:
	## 상세 화면: 보상 계산식
	var v := 0
	for n in r["items"]:
		v += DB.item_value(n) * int(r["items"][n])
	var parts := []
	if r["items"].size() >= MIX_KINDS:
		parts.append("혼합 ×%.1f" % MIX_MULT)
	if r["tags"].has("urgent"):
		parts.append("급송 제때 ×%.1f (늦으면 0)" % URGENT_MULT)
	if r["tags"].has("gift"):
		parts.append("선물 ×%d" % int(GIFT_MULT))
	var s := "기본 운임 %d + 내용물 가치 %d" % [BASE_FARE, v]
	if not parts.is_empty():
		s += " × (" + " · ".join(parts) + ")"
	if r["tags"].has("fragile"):
		s += "\n깨지기 쉬움: 완충재가 없으면 절반"
	return s + "\n= 예상 %d원" % r["reward"]


# ---------- 요청서 출력 ----------

func make_sheet(r: Dictionary) -> Item:
	var p := Item.new("요청서")
	p.request = {"items": r["items"].duplicate(), "fragile": r["tags"].has("fragile"), "gift": r["tags"].has("gift"), "id": r["id"], "serial": r["serial"]}
	return p


func print_sheet(id: int, reprint := false) -> String:
	## 요청서 1장 출력. 돌려주는 값: 어디로 나갔는지 ("" = 못 했어요)
	var r = get_req(id)
	if r == null or not is_open(r) or (r["state"] == "printed" and not reprint):
		return ""
	if reprint:
		_void_sheet(id)
	r["serial"] = int(r["serial"]) + 1
	r["state"] = "printed"
	var sheet := make_sheet(r)
	_sheets[id] = sheet
	revision += 1
	return _deliver_sheet(sheet)


func print_all() -> int:
	if not auto_available():
		return 0
	var n := 0
	for r in requests.duplicate():
		if r["state"] == "waiting" and print_sheet(r["id"]) != "":
			n += 1
	return n


func _deliver_sheet(sheet: Item) -> String:
	## 출력 위치: 컴퓨터 출력구(출구가 있을 때) → 없으면 인벤토리 → 가득하면 컴퓨터 앞 바닥
	var pc = _computer()
	if print_to == "computer" and pc != null and not pc.out_links.is_empty() and pc.buffer.size() < pc.BUFFER_MAX:
		pc.buffer.append(sheet)
		return "컴퓨터 출력구"
	if player_inv != null and player_inv.add(sheet, 1) == 0:
		return "인벤토리"
	var at := Vector2(20.5, 20.5)
	if pc != null:
		at = Vector2(pc.front_cell()) + Vector2(0.5, 0.5)
	factory.floor_items.spawn(sheet, 1, at)
	return "컴퓨터 앞 바닥"


func _computer() -> Variant:
	for b in factory.buildings:
		if b is WorkComputer:
			return b
	return null


func _void_sheet(id: int) -> void:
	## 예전 요청서는 '무효 요청서'로 (아직 요청서 모양 그대로 남아 있을 때만 그림이 바뀌어요)
	var old: Item = _sheets.get(id, null)
	if old != null and old.id == "요청서":
		old.id = "무효 요청서"
	_sheets.erase(id)


# ---------- 택배 판정 · 배송 · 완료 ----------

func check_parcel(p: Item) -> String:
	## 출하대에 올려도 되는지 ("" = 유효한 요청의 택배). 시험 요청서(디버그 '주문 설정')는 예전처럼 받아요
	if p.id != "택배" and p.id != "선물용 택배":
		return "택배가 아니에요"
	if not p.has_request():
		return "요청서 없는 택배"
	if p.request.get("test", false):
		return ""
	var r = get_req(int(p.request.get("id", -1)))
	if r == null:
		return "없는 요청의 택배"
	if int(p.request.get("serial", -1)) != int(r["serial"]):
		return "무효 요청서의 택배"
	match r["state"]:
		"done":
			return "이미 완료된 요청"
		"expired":
			return "소멸된 요청"
		"shipping":
			return "이미 배송 중인 요청"
	if not p.contents_match():
		return "내용물이 요청과 달라요"
	return ""


func mark_shipping(parcels: Array) -> void:
	## 배달 직원이 택배를 들고 정문을 나가는 순간
	for p in parcels:
		var r = _req_of(p)
		if r != null and is_open(r):
			r["state"] = "shipping"
			revision += 1


func complete(p: Item) -> int:
	## 배달 끝: 완료 + 보상을 미정산 금액에. 받은 보상을 돌려줘요 (요청 택배가 아니면 -1)
	var r = _req_of(p)
	if r == null or r["state"] == "done" or r["state"] == "expired":
		return -1
	var on_time: bool = not r["tags"].has("urgent") or r["urgent_left"] > 0.0
	var pay := reward_of(r, on_time, p.cushion)
	r["state"] = "done"
	r["paid"] = pay
	unsettled += pay
	today_done += 1
	revision += 1
	return pay


func _req_of(p: Item) -> Variant:
	## 택배·요청서가 가리키는 요청 (없으면 null)
	if not p.has_request():
		return null
	return get_req(int(p.request.get("id", -1)))


func locate(id: int) -> String:
	## 이 요청의 요청서(또는 그 박스·택배)가 지금 어디 있는지
	var r = get_req(id)
	if r == null:
		return ""
	match r["state"]:
		"waiting":
			return "아직 출력 안 함"
		"shipping":
			return "배송 중"
		"done":
			return "배달 완료"
		"expired":
			return "소멸"
	if player_inv != null:
		for s in player_inv.slots:
			if s != null and s["item"] != null and _is_mine(s["item"], r):
				return "인벤토리"
	for b in factory.buildings:
		if b is Conveyor and b.item != null and _is_mine(b.item, r):
			return "레일 위 (%s)" % ("박스 안" if b.item.id != "요청서" else "요청서")
		if b is Shelf:
			for it in b.stack:
				if _is_mine(it, r):
					return "출하대"
		elif not (b is Conveyor):
			for it in b.contents():
				if it is Item and _is_mine(it, r):
					return "%s 안 (%s)" % [b.name, "요청서" if it.id == "요청서" else "박스"]
	for d in factory.floor_items.drops:
		var it = d.get("item")
		if it is Item and _is_mine(it, r):
			return "바닥"
	return "알 수 없음 (잃어버렸으면 [다시 출력])"


func _is_mine(it: Item, r: Dictionary) -> bool:
	return it.has_request() and int(it.request.get("id", -1)) == r["id"] and int(it.request.get("serial", -1)) == r["serial"]


# ---------- 저장 ----------

func to_save() -> Dictionary:
	return {"requests": requests.duplicate(true), "today": today_items.duplicate(), "tomorrow": tomorrow_items.duplicate(),
		"unsettled": unsettled, "today_done": today_done, "print_to": print_to, "auto": auto_print, "urgent_first": urgent_first,
		"auto_unlocked": auto_unlocked, "required_given": required_given.keys(), "next_id": _next_id}


func load_save(d: Dictionary) -> void:
	requests.clear()
	_sheets.clear()
	for e in d.get("requests", []):
		if not (e is Dictionary):
			continue
		var items := {}
		for k in e.get("items", {}):
			items[str(k)] = int(e["items"][k])
		var tags := []
		for t in e.get("tags", []):
			tags.append(str(t))
		requests.append({"id": int(e.get("id", 0)), "kind": str(e.get("kind", "normal")), "items": items, "tags": tags,
			"day": int(e.get("day", 1)), "minute": int(e.get("minute", 540)), "urgent_left": float(e.get("urgent_left", -1.0)),
			"state": str(e.get("state", "waiting")), "serial": int(e.get("serial", 0)), "reward": int(e.get("reward", 0)), "paid": int(e.get("paid", 0))})
	today_items = []
	for n in d.get("today", []):
		today_items.append(str(n))
	tomorrow_items = []
	for n in d.get("tomorrow", []):
		tomorrow_items.append(str(n))
	unsettled = int(d.get("unsettled", 0))
	today_done = int(d.get("today_done", 0))
	print_to = str(d.get("print_to", "computer"))
	auto_print = bool(d.get("auto", false))
	urgent_first = bool(d.get("urgent_first", true))
	auto_unlocked = bool(d.get("auto_unlocked", false))
	required_given.clear()
	for g in d.get("required_given", []):
		required_given[int(g)] = true
	_next_id = int(d.get("next_id", requests.size() + 1))
	revision += 1
