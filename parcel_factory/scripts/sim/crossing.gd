class_name RailCrossing
extends Building
## 레일 교차로 (엔드필드의 물류 브릿지처럼): 어느 쪽에서 들어온 물건이든 맞은편으로 곧게 지나가요.
## 가로 줄과 세로 줄은 칸 하나를 같이 쓰지만 서로 막지 않아요 (줄마다 물건 1개씩).
## 들어오는 레일은 이 칸을 가리키고, 나가는 레일은 이 칸에서 멀어지는 방향이어야 해요.
## 사람은 레일처럼 지나다닐 수 있어요.

const SPEED := 2.0   # 칸/초 (레일 Mk2와 같아요)

## 줄 두 개: 0 = 가로, 1 = 세로. 각 줄 {item: Item, dir: Vector2i(움직이는 방향), p: 0~1} 또는 null
var lanes: Array = [null, null]


func pushes_items() -> bool:
	return true


func try_insert(it: Item, from_cell: Vector2i) -> bool:
	var d := pos - from_cell
	if absi(d.x) + absi(d.y) != 1:
		return false
	var k := 0 if d.y == 0 else 1
	if lanes[k] != null:
		return false
	lanes[k] = {"item": it, "dir": d, "p": 0.0}
	return true


func tick(dt: float) -> void:
	for k in 2:
		var ln = lanes[k]
		if ln == null:
			continue
		ln["p"] = minf(1.0, float(ln["p"]) + SPEED * dt)
		if ln["p"] >= 1.0 and push_to(pos + Vector2i(ln["dir"]), ln["item"]):
			lanes[k] = null


func is_active() -> bool:
	return lanes[0] != null or lanes[1] != null


func contents() -> Array:
	var out := []
	for ln in lanes:
		if ln != null:
			out.append(ln["item"])
	return out


func try_extract() -> Item:
	## 손으로 꺼내기·철거
	for k in 2:
		if lanes[k] != null:
			var it: Item = lanes[k]["item"]
			lanes[k] = null
			return it
	return null


func save_state() -> Dictionary:
	var out := []
	for ln in lanes:
		if ln == null:
			out.append(null)
		else:
			out.append({"item": ItemIO.to_dict(ln["item"]), "dir": [ln["dir"].x, ln["dir"].y], "p": ln["p"]})
	return {"lanes": out}


func load_state(d: Dictionary) -> void:
	var src: Array = d.get("lanes", [])
	for k in mini(2, src.size()):
		var e = src[k]
		if e is Dictionary:
			lanes[k] = {"item": ItemIO.from_dict(e["item"]), "dir": Vector2i(int(e["dir"][0]), int(e["dir"][1])), "p": float(e["p"])}


func info() -> String:
	var parts := []
	for k in 2:
		var ln = lanes[k]
		parts.append(("가로: " if k == 0 else "세로: ") + ("비어 있음" if ln == null else ln["item"].describe()))
	return super.info() + "\n" + "\n".join(parts)
