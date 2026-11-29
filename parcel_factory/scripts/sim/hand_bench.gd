class_name HandBench
extends Building
## 작업대 (지급 설비, 전력 없음): 플레이어가 손으로 택배를 포장해요. 시간은 플레이어의 '손 작업'이 재고,
## 여기는 작업대 위 상태와 규칙만 가져요 (단계가 끝날 때 불러요).
##   1. 박스 펼치기   place_box     빈 택배 박스
##   2. 요청서 붙이기 attach        요청서 → 필요한 물건 목록이 생겨요
##   3. 물건 담기     add_item      그 요청에 더 필요한 물건만 (아니면 받지 않아요) · 깨지기 쉬운 요청은 완충재
##   4. 포장          seal          다 찼을 때만, 테이프 2개 → 결과 칸에 '택배' (요청서 없이 같은 온전한 물건 4개면 '판매용 ○○')
## 다 담은 박스를 꺼내 2등급 포장기에 넣으면 봉하기만 자동으로 해요 (Packer.can_seal과 같은 규칙).

var box: Item = null      # 작업대 위 박스
var result: Item = null   # 포장이 끝난 택배 (탭하면 인벤토리로)


# ---------- 다음에 할 수 있는 것 ----------

func can_place_box(it_id: String) -> bool:
	return box == null and result == null and DB.is_box(it_id)


func can_attach(sheet: Item) -> bool:
	return box != null and sheet != null and sheet.id == "요청서" and sheet.has_request() \
		and not box.has_request() and box.contents.is_empty() and not box.cushion


func wants_item(id: String) -> bool:
	## 이 물건을 지금 박스에 담을 수 있는지 (필요 없는 물건은 흐리게 · 못 넣어요)
	if box == null or id == "" or DB.is_box(id):
		return false
	if id == "완충재" and needs_cushion():
		return true
	if box.contents.size() >= box.capacity():
		return false
	if box.has_request():
		return box.need_of(id) > 0
	# 요청서 없는 박스: 같은 '온전한' 물건 4개 → 판매용
	if not DB.sale_map.has(id) or box.contents.size() >= 4:
		return false
	for x in box.contents:
		if x != id:
			return false
	return true


func needs_cushion() -> bool:
	return box != null and box.has_request() and bool(box.request.get("fragile", false)) and not box.cushion


func can_seal() -> bool:
	return result == null and Packer.can_seal(box)


func is_sale() -> bool:
	return box != null and not box.has_request()


func seal_sec() -> float:
	return DB.pack_sec("sale_seal" if is_sale() else "seal")


func tape_need() -> int:
	return int(DB.hand.get("tape_per_seal", 2))


# ---------- 단계 끝 ----------

func place_box(it: Item) -> bool:
	if it == null or not can_place_box(it.id):
		return false
	box = it
	return true


func attach(sheet: Item) -> bool:
	if not can_attach(sheet):
		return false
	box.request = sheet.request.duplicate(true)
	return true


func add_item(id: String) -> bool:
	if not wants_item(id):
		return false
	if id == "완충재" and needs_cushion():
		box.cushion = true
	else:
		box.contents.append(id)
	return true


func seal() -> bool:
	if not can_seal():
		return false
	result = Packer.pack_box(box)
	box = null
	return true


func take_result() -> Item:
	var it := result
	result = null
	return it


func take_box() -> Item:
	## 박스를 그대로 꺼내요 (담은 물건·요청서·완충재 그대로)
	var it := box
	box = null
	return it


# ---------- 설비 공통 ----------

func info() -> String:
	var s := super.info()
	s += "\n작업대 위: " + (box.describe() if box != null else "비어 있음")
	if result != null:
		s += "\n완성: " + result.describe()
	return s


func is_active() -> bool:
	return box != null or result != null


func contents() -> Array:
	var out := []
	if box != null:
		out.append(box)
	if result != null:
		out.append(result)
	return out


func save_state() -> Dictionary:
	return {"box": ItemIO.to_dict(box) if box != null else null, "result": ItemIO.to_dict(result) if result != null else null}


func load_state(d: Dictionary) -> void:
	box = ItemIO.from_dict(d["box"]) if d.get("box") is Dictionary else null
	result = ItemIO.from_dict(d["result"]) if d.get("result") is Dictionary else null
