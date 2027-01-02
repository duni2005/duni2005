class_name ArtifactCatalog
extends RefCounted
## 아티팩트: kept for the whole run (RunState.artifacts). Never offered as a reward; gained only in
## special ways (events, tower progress, the 마법 토큰 상점 for its own ones) through grant().
## Each has a name, a grade (일반 · 영웅 · 전설), an effect, a story line and an icon.

const GRADES: Array[StringName] = [&"common", &"epic", &"legendary"]
const GRADE_NAMES = {&"common": "일반", &"epic": "영웅", &"legendary": "전설"}

const NECKLACE := &"gold_necklace"
const SAPPHIRE := &"sapphire_ore"
const SCALES := &"scales"
## 마법 토큰 상점 only (MagicShopRules): "shop" marks them, "level" is the shop level they need,
## "price" their 마법 토큰 price. Nowhere else gives them.
const TOKEN_MARK := &"token_mark"
const JOKER := &"joker"
const HOMECOMING := &"homecoming"
const EVOLUTION := &"evolution"
const ACHIEVEMENT := &"achievement"
const FINALE := &"finale"
## 점성술사의 방 only (점을 보기).
const BLUE_ORB := &"blue_orb"
## Icons are stand-ins until their art arrives.
const DEFS = {
	NECKLACE: {"name": "작은 금 목걸이", "grade": &"common", "icon": "warmNecklace", "floor_gold": 150, "round_gold": 300,
		"text": "층에 들어갈 때마다 골드 150을 얻습니다.\n대전: 라운드가 시작될 때마다 골드 300을 얻습니다.", "flavor": "그대의 앞길이 찬란하길"},
	SAPPHIRE: {"name": "사파이어 원석", "grade": &"epic", "icon": "gem", "per_token": .005,
		"text": "보유한 토큰 1개당 유닛 공격력 +0.5%", "flavor": "높은 등급의 사파이어는 토큰으로 가공됩니다."},
	SCALES: {"name": "저울", "grade": &"epic", "icon": "artifact_scales", "attack": .085,
		"text": "출정한 유닛과 대기 중인 생존 유닛의 수가 같으면 모든 유닛의 공격력 +8.5%", "flavor": "균형. 혼돈을 막는 힘"},
	TOKEN_MARK: {"name": "증표", "grade": &"common", "icon": "bounty", "shop": true, "level": 1, "price": 30, "chance": .1,
		"text": "적 유닛을 처치할 때마다 10% 확률로 마법 토큰 +1", "flavor": "쓰러진 자가 남긴 작은 빛"},
	JOKER: {"name": "조커", "grade": &"common", "icon": "card", "shop": true, "level": 1, "price": 40, "tokens": 2,
		"text": "액티브 전략카드를 쓸 때마다 마법 토큰 +2", "flavor": "패는 언제나 한 장 더"},
	HOMECOMING: {"name": "귀환", "grade": &"common", "icon": "revive", "shop": true, "level": 1, "price": 20, "tokens": 2,
		"text": "유닛이 부활할 때마다 마법 토큰 +2", "flavor": "돌아온 자에게 축복을"},
	EVOLUTION: {"name": "진화", "grade": &"epic", "icon": "star", "shop": true, "level": 1, "price": 35, "tokens": 5,
		"text": "유닛이 승급할 때마다 마법 토큰 +5", "flavor": "더 높은 곳을 향해"},
	ACHIEVEMENT: {"name": "성과", "grade": &"epic", "icon": "growthCrystal", "shop": true, "level": 3, "price": 45, "tokens": 1, "pvp_tokens": 2,
		"text": "다음 층에 들어갈 때마다 가진 마법 토큰 10개당 마법 토큰 +1\n대전: 다음 라운드가 시작될 때마다 가진 마법 토큰 10개당 마법 토큰 +2", "flavor": "쌓은 만큼 돌아온다"},
	FINALE: {"name": "결말", "grade": &"legendary", "icon": "gold", "shop": true, "level": 4, "price": 60, "gold": 700,
		"text": "마법 토큰을 10개 쓸 때마다 골드 +700", "flavor": "모든 이야기의 끝에는 보상이"},
	BLUE_ORB: {"name": "푸른 구", "grade": &"epic", "icon": "artifact_blue_orb", "gold": 1000, "pvp_gold": 1200,
		"text": "유닛이 승급할 때마다 골드 1000을 얻습니다.\n대전: 유닛이 승급할 때마다 골드 1200을 얻습니다.", "flavor": "구슬 속 별들이 그대의 성장을 비춘다"},
}

static func name_of(id: StringName) -> String:return DEFS[id].name
static func grade_of(id: StringName) -> StringName:return DEFS[id].grade
static func color_of(id: StringName) -> Color:return ItemTuning.GRADE_COLORS[grade_of(id)]
static func has(run: RunState, id: StringName) -> bool:return run != null and String(id) in run.artifacts
## Adds one the run does not have yet. Returns false for an unknown or owned one.
static func grant(run: RunState, id: StringName) -> bool:
	if run == null or not DEFS.has(id) or has(run, id):return false
	run.artifacts.append(String(id));return true

## 작은 금 목걸이: gold on entering a tower floor / at a 대전 round's start.
static func floor_gold(run: RunState) -> int:return int(DEFS[NECKLACE].floor_gold) if has(run, NECKLACE) else 0
static func round_gold(run: RunState) -> int:return int(DEFS[NECKLACE].round_gold) if has(run, NECKLACE) else 0

## The side's attack factor at the battle's start. 사파이어 원석: per token held. 저울: as many
## units sent out as living ones left waiting (towers not counted).
static func attack_factor(guild: GuildManager, units: Array) -> float:
	if guild == null:return 1.0
	var run: RunState = guild.state;var factor: float = 1
	if has(run, SAPPHIRE):factor *= 1 + float(DEFS[SAPPHIRE].per_token) * maxi(0, run.tokens)
	if has(run, SCALES):
		var out: int = units.filter(func(v):return not v.data.type_id in CharacterCatalog.TOWER_TYPES).size()
		var waiting: int = guild.living_members().filter(func(m):return not m.unit_type_id in CharacterCatalog.TOWER_TYPES).size() - out
		if out > 0 and out == waiting:factor *= 1 + float(DEFS[SCALES].attack)
	return factor
