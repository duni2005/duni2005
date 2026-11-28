class_name DayCycle
extends Node
## 하루의 중심 (공장 Factory 아래, 시뮬레이션 쪽). 다른 시스템은 아래 신호로만 반응해요
## (요청 도착·직원 출퇴근·사건 예약 등은 이후 단계에서 여기에 붙어요).
##   DAY   : 09:00 ~ 18:00, 실제 20분 (게임 1시간 = 실제 133.3초). 게임 속도·일시정지는 낮에만.
##   NIGHT : 18:00이 되면. 시간 제한 없음, 시계가 멈춰요. 공장 전체가 멈춰요(Factory가 틱을 돌리지 않아요).
##   정산(settle) + '다음 날'(start_next_day) → 다음 DAY. 정식 '다음 날'은 20단계, 그 전엔 디버그 '바로 낮'(force).
## 시계는 Factory.step(고정 틱)이 advance(dt)로 밀어요.

signal day_started(day: int)
signal night_started(day: int)
signal hour_changed(h: int)
signal settlement_done(day: int)

enum Phase { DAY, NIGHT }

const MAX_DAYS := 30            # 30일 제한 (숫자만 보관, 엔딩은 아직 없음)
const EPS := 0.001              # 0.05초 고정 틱을 2만 번 더하면 생기는 소수 오차 (18:00을 놓치지 않게)
const HOUR_SEC := GameClock.DAY_REAL_SEC / float(GameClock.DAY_END_MIN / 60 - GameClock.DAY_START_MIN / 60)

var phase: int = Phase.DAY
var day_index := 1              # 1일부터
var time := 0.0                 # 오늘 09:00부터 흐른 게임 시간(초), 0 ~ DAY_REAL_SEC
var settled := false            # 오늘 밤 정산을 마쳤는지


func is_night() -> bool:
	return phase == Phase.NIGHT


func hour() -> int:
	return int(GameClock.whole_minutes(time) / 60.0)


func advance(dt: float) -> void:
	## 낮에만 시계가 가요. 정시를 지날 때마다 hour_changed, 18:00이 되면 밤
	if phase == Phase.NIGHT or dt <= 0.0:
		return
	var h0 := hour()
	time = minf(time + dt, GameClock.DAY_REAL_SEC)
	if time >= GameClock.DAY_REAL_SEC - EPS:
		time = GameClock.DAY_REAL_SEC
	for h in range(h0 + 1, hour() + 1):
		hour_changed.emit(h)
	if time >= GameClock.DAY_REAL_SEC:
		start_night()


func skip_to(minute_of_day: int) -> void:
	## 디버그: 그 시각까지 건너뛰기 (지나가는 정시 신호는 다 보내요). 지난 시각이면 그대로
	var target := (minute_of_day - GameClock.DAY_START_MIN) * GameClock.DAY_REAL_SEC / float(GameClock.DAY_END_MIN - GameClock.DAY_START_MIN)
	advance(target - time)


func start_night() -> void:
	if phase == Phase.NIGHT:
		return
	time = GameClock.DAY_REAL_SEC
	phase = Phase.NIGHT
	settled = false
	night_started.emit(day_index)


func settle() -> void:
	## 밤 정산을 마쳤어요 (정산 내용은 20단계)
	if phase == Phase.NIGHT and not settled:
		settled = true
		settlement_done.emit(day_index)


func start_next_day(force := false) -> bool:
	## 정산을 마친 밤에만 다음 날 09:00으로. force = 디버그 '바로 낮'
	if phase != Phase.NIGHT or (not settled and not force):
		return false
	day_index += 1
	time = 0.0
	phase = Phase.DAY
	settled = false
	day_started.emit(day_index)
	hour_changed.emit(GameClock.DAY_START_MIN / 60)
	return true


func reset() -> void:
	## 새 게임: 1일 09:00 낮
	day_index = 1
	time = 0.0
	phase = Phase.DAY
	settled = false
	day_started.emit(day_index)


func to_save() -> Dictionary:
	return {"day": day_index, "time": time, "night": phase == Phase.NIGHT, "settled": settled}


func load_save(d: Dictionary) -> void:
	day_index = maxi(1, int(d.get("day", 1)))
	time = clampf(float(d.get("time", 0.0)), 0.0, GameClock.DAY_REAL_SEC)
	phase = Phase.NIGHT if bool(d.get("night", false)) or time >= GameClock.DAY_REAL_SEC else Phase.DAY
	settled = bool(d.get("settled", false))
