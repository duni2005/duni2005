extends Node
## 데이터베이스 (자동 로드 'DB').
## data/*.json을 읽어 아이템·레시피·설비 정의를 보관해요.
## 수치는 기획서 표를 그대로 옮긴 것이라, 밸런스는 JSON만 고치면 돼요.

var items := {}              # 이름 -> {cat, fragile}
var item_order: Array = []   # 표시 순서
var item_categories: Array = []  # [{name, items}]
var fragile: Array = []
var box_capacity := {}
var sale_map := {}
var short_names := {}

var recipes: Array = []          # [{m, in, out, t, alt, id}]
var recipes_by_machine := {}     # 설비 이름 -> [recipe]

var buildings := {}              # 이름 -> 정의
var building_order: Array = []
var building_categories: Array = []
var piles := {}
var pile_rates: Array = [30, 60, 120]

var _colors := {}


func _ready() -> void:
	_load_items()
	_load_recipes()
	_load_handwork()
	_load_buildings()
	_load_workers()
	staff = _load_json("res://data/staff.json")   # 부록 C-4 임시값 (StaffRoster)
	_load_grades()
	_load_apps()


var workers := {}          # 이름 -> 직원 정의 (data/workers.json)
var staff := {}            # 직원 고용·수당 (data/staff.json, 부록 C-4 임시값)
var worker_names: Array = []


var grades := {}           # 등급(1~5) -> 그 등급 값 (data/grades.json, 부록 C-1)


var apps: Array = []       # 게임 속 컴퓨터 앱 (data/apps.json, 바탕화면 순서)


func _load_apps() -> void:
	apps = _load_json("res://data/apps.json")["apps"]


func _load_grades() -> void:
	var d = _load_json("res://data/grades.json")
	for g in d["grades"]:
		grades[int(g["grade"])] = g


func _load_workers() -> void:
	var d = _load_json("res://data/workers.json")
	for w in d["workers"]:
		workers[w["name"]] = w
		worker_names.append(w["name"])


func _load_json(path: String):
	var txt := FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(txt)
	if data == null:
		push_error("JSON을 읽지 못했어요: " + path)
	return data


var value := {}            # 아이템 가치 (부록 C-2, 요청 보상 계산)


func item_value(n: String) -> int:
	return int(value.get(n, 0))


func _load_items() -> void:
	var d = _load_json("res://data/items.json")
	fragile = d["fragile"]
	box_capacity = d["box_capacity"]
	sale_map = d["sale_map"]
	short_names = d["short"]
	value = d.get("value", {})
	for cat in d["categories"]:
		item_categories.append(cat)
		for n in cat["items"]:
			_add_item(n, cat["name"])


func _add_item(n: String, cat: String) -> void:
	if items.has(n):
		return
	items[n] = {"cat": cat, "fragile": n in fragile}
	item_order.append(n)


## 손 작업 (data/handwork.json, 부록 C-3 임시값)
var hand := {}                 # pack(단계별 초) · tape_per_seal · craft_mult · bench_mult
var hand_recipes: Array = []   # 작업대 손 제작 [{id, src, in, out, t}] (t = 손 시간)


func _load_handwork() -> void:
	hand = _load_json("res://data/handwork.json")
	hand_recipes.clear()
	var mult := float(hand.get("craft_mult", 4))
	for e in hand.get("recipes", []):
		for r in recipes_by_machine.get(str(e["m"]), []):
			if r["out"].has(str(e["out"])) and r["in"].has(str(e["in"])):
				hand_recipes.append({"id": hand_recipes.size(), "src": r["m"], "in": r["in"], "out": r["out"], "t": float(r["t"]) * mult})
				break
	for e in hand.get("hand_only", []):
		var ins := {}
		for k in e["in"]:
			ins[k] = int(e["in"][k])
		var outs := {}
		for k in e["out"]:
			outs[k] = int(e["out"][k])
			_add_item(k, "기타")
		hand_recipes.append({"id": hand_recipes.size(), "src": "작업대", "in": ins, "out": outs, "t": float(e["t"])})


func pack_sec(step: String) -> float:
	return float(hand.get("pack", {}).get(step, 2.0))


func _load_recipes() -> void:
	var d = _load_json("res://data/recipes.json")
	var idx := 0
	for r in d:
		r["id"] = idx
		r["t"] = float(r["t"])
		if not r.has("alt"):
			r["alt"] = false
		# JSON 숫자는 float라서 개수는 int로 바꿔 둬요
		var ins := {}
		for k in r["in"]:
			ins[k] = int(r["in"][k])
		var outs := {}
		for k in r["out"]:
			# '[설비] 레일 Mk1 ×4' 같은 묶음 이름은 '[설비] 레일 Mk1' 4개로 바꿔요 (가방에서 한 종류로 쌓이게)
			var nm: String = k
			var mult := 1
			var cut := nm.rfind(" ×")
			if cut > 0 and nm.substr(cut + 2).is_valid_int():
				mult = int(nm.substr(cut + 2))
				nm = nm.substr(0, cut)
			outs[nm] = int(outs.get(nm, 0)) + int(r["out"][k]) * mult
			if not items.has(nm):
				_add_item(nm, "설비 아이템" if nm.begins_with("[설비]") else "기타")
		r["in"] = ins
		r["out"] = outs
		recipes.append(r)
		if not recipes_by_machine.has(r["m"]):
			recipes_by_machine[r["m"]] = []
		recipes_by_machine[r["m"]].append(r)
		idx += 1


func _load_buildings() -> void:
	var d = _load_json("res://data/buildings.json")
	building_categories = d["categories"]
	piles = d["piles"]
	pile_rates = d["pile_rates"]
	for b in d["buildings"]:
		b["size"] = Vector2i(int(b["size"][0]), int(b["size"][1]))
		for key in ["power", "gen", "fuel_rate", "speed", "time", "cap", "rate", "water"]:
			if b.has(key):
				b[key] = float(b[key])
		buildings[b["name"]] = b
		building_order.append(b["name"])


func recipe_label(r: Dictionary) -> String:
	var a := []
	for k in r["in"]:
		a.append("%s %d" % [k, r["in"][k]])
	var b := []
	for k in r["out"]:
		b.append("%s %d" % [k, r["out"][k]])
	var s := "%s → %s (%s초)" % [" + ".join(a), " + ".join(b), _num(r["t"])]
	if r["alt"]:
		s += " [대체]"
	return s


func _num(f: float) -> String:
	if is_equal_approx(f, round(f)):
		return str(int(round(f)))
	return "%.1f" % f


func building_item(def_name: String) -> String:
	## 설비 이름 → 가방에 들어가는 설비 아이템 이름
	return "[설비] " + def_name


func build_materials(def_name: String) -> Array:
	## 철거해서 돌려받는 것: 설비 제작대 레시피의 재료 100% [[이름, 개수], ...].
	## 한 번에 여러 개 만드는 것(레일 ×4 등)이나 제작법이 없는 크리에이티브 설비는 설비 아이템 1개.
	var item := building_item(def_name)
	for r in recipes_by_machine.get("설비 제작대", []):
		if r["out"].has(item):
			if int(r["out"][item]) != 1:
				break
			var out := []
			for k in r["in"]:
				out.append([k, int(r["in"][k])])
			return out
	return [[item, 1]]


func all_item_names() -> Array:
	## 크리에이티브 보관함용: 모든 아이템 + 지형이 아닌 모든 설비 아이템
	var out := []
	for n in item_order:
		if not n.begins_with("[설비]"):
			out.append(n)
	for b in building_order:
		if buildings[b]["cat"] in building_categories:
			out.append(building_item(b))
	return out


func short(n: String) -> String:
	if short_names.has(n):
		return short_names[n]
	if n.begins_with("[설비]"):
		return "설비"
	return n.substr(0, 2)


func color_of(n: String) -> Color:
	if _colors.has(n):
		return _colors[n]
	var h := float(absi(hash(n)) % 1000) / 1000.0
	var c := Color.from_hsv(h, 0.55, 0.95)
	_colors[n] = c
	return c


func is_fragile(n: String) -> bool:
	return n in fragile


func is_box(n: String) -> bool:
	return box_capacity.has(n)


func buildings_in(cat: String) -> Array:
	var out := []
	for n in building_order:
		if buildings[n]["cat"] == cat:
			out.append(n)
	return out
