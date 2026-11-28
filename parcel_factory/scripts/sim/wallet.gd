class_name Wallet
extends RefCounted
## 돈 (원). 모든 거래를 기록(일자·사유·금액)하고 money_changed를 보내요 (15단계 돈 연출이 이 신호를 써요).
## spend는 모자라면 false를 돌려주고 아무것도 바꾸지 않아요 (0 아래로 내려가지 않아요).

signal money_changed(delta: int, reason: String, source_pos)

const START_MONEY := 50000
const HISTORY_MAX := 500        # 기록은 최근 이만큼만 (저장 파일이 끝없이 커지지 않게)

var money := START_MONEY
var history: Array = []         # [{day, reason, amount}] (오래된 것부터)
var cycle: DayCycle = null      # 일자를 적으려고


func add(amount: int, reason: String, source_pos = null) -> void:
	## 들어오는 돈 (source_pos: 돈이 날아오는 월드 위치, 없으면 null)
	if amount <= 0:
		return
	money += amount
	_record(amount, reason)
	money_changed.emit(amount, reason, source_pos)


func spend(amount: int, reason: String) -> bool:
	if amount <= 0:
		return true
	if amount > money:
		return false
	money -= amount
	_record(-amount, reason)
	money_changed.emit(-amount, reason, null)
	return true


func reset() -> void:
	money = START_MONEY
	history.clear()


func _record(amount: int, reason: String) -> void:
	history.append({"day": cycle.day_index if cycle != null else 1, "reason": reason, "amount": amount})
	while history.size() > HISTORY_MAX:
		history.pop_front()


func to_save() -> Dictionary:
	return {"money": money, "history": history.duplicate(true)}


func load_save(d: Dictionary) -> void:
	money = maxi(0, int(d.get("money", START_MONEY)))
	history.clear()
	for e in d.get("history", []):
		if e is Dictionary:
			history.append({"day": int(e.get("day", 1)), "reason": str(e.get("reason", "")), "amount": int(e.get("amount", 0))})
