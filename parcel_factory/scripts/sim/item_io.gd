class_name ItemIO
extends RefCounted
## 물건(Item) 저장·불러오기. Item 안에서 자기 클래스를 부르면 Godot 4.3에서 끌 때 누수로
## 보고돼서 따로 뒀어요.


static func to_dict(it: Item) -> Dictionary:
	return {"id": it.id, "contents": it.contents.duplicate(), "request": it.request.duplicate(true), "cushion": it.cushion}


static func from_dict(d: Dictionary) -> Item:
	var it := Item.new(str(d.get("id", "")))
	for c in d.get("contents", []):
		it.contents.append(str(c))
	var req = d.get("request", {})
	if req is Dictionary and not req.is_empty():
		var items := {}
		for k in req.get("items", {}):
			items[str(k)] = int(req["items"][k])
		it.request = {"items": items, "fragile": bool(req.get("fragile", false)), "gift": bool(req.get("gift", false))}
		if req.has("id"):   # 배달 요청함의 요청서 (요청 번호 · 출력 번호)
			it.request["id"] = int(req["id"])
			it.request["serial"] = int(req.get("serial", 0))
		if req.get("test", false):
			it.request["test"] = true
	it.cushion = bool(d.get("cushion", false))
	return it
