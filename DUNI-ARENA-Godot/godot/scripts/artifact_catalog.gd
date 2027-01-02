class_name ArtifactCatalog
extends RefCounted
## 아티팩트: kept for the whole run (RunState.artifacts). Never offered as a reward; gained only in
## special ways (events, tower progress, the 마법 토큰 상점 for its own ones) through grant().
## Each has a name, a grade (일반 · 희귀 · 영웅 · 전설), an effect, a story line and an icon.
## An event's 아티팩트 comes only from that event.

const GRADES: Array[StringName] = [&"common", &"rare", &"epic", &"legendary"]
const GRADE_NAMES = {&"common": "일반", &"rare": "희귀", &"epic": "영웅", &"legendary": "전설"}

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
## 내면의 거울 only: 직시한다, 외면한다, 부정한다.
const MIND_SCAR := &"mind_scar"
const AVERTED_GAZE := &"averted_gaze"
const FALSE_PEACE := &"false_peace"
## 성당 only: 봉헌한다, 성배를 챙긴다.
const CROSS_PENDANT := &"cross_pendant"
const LOST_GRAIL := &"lost_grail"
const DEFS = {
	NECKLACE: {"name": "작은 금 목걸이", "grade": &"common", "icon": "artifact_gold_necklace", "floor_gold": 150, "round_gold": 300,
		"text": "층에 들어갈 때마다 골드 150을 얻습니다.\n대전: 라운드가 시작될 때마다 골드 300을 얻습니다.", "flavor": "그대의 앞길이 찬란하길"},
	SAPPHIRE: {"name": "사파이어 원석", "grade": &"epic", "icon": "gem", "per_token": .005,
		"text": "보유한 토큰 1개당 유닛 공격력 +0.5%", "flavor": "높은 등급의 사파이어는 토큰으로 가공됩니다."},
	SCALES: {"name": "저울", "grade": &"epic", "icon": "artifact_scales", "attack": .085,
		"text": "출정한 유닛과 대기 중인 생존 유닛의 수가 같으면 모든 유닛의 공격력 +8.5%", "flavor": "균형. 혼돈을 막는 힘"},
	TOKEN_MARK: {"name": "증표", "grade": &"common", "icon": "artifact_token_mark", "shop": true, "level": 1, "price": 30, "chance": .1,
		"text": "적 유닛을 처치할 때마다 10% 확률로 마법 토큰 +1", "flavor": "쓰러진 자가 남긴 작은 빛"},
	JOKER: {"name": "조커", "grade": &"common", "icon": "artifact_joker", "shop": true, "level": 1, "price": 40, "tokens": 2,
		"text": "액티브 전략카드를 쓸 때마다 마법 토큰 +2", "flavor": "패는 언제나 한 장 더"},
	HOMECOMING: {"name": "귀환", "grade": &"common", "icon": "artifact_homecoming", "shop": true, "level": 1, "price": 20, "tokens": 2,
		"text": "유닛이 부활할 때마다 마법 토큰 +2", "flavor": "돌아온 자에게 축복을"},
	EVOLUTION: {"name": "진화", "grade": &"epic", "icon": "artifact_evolution", "shop": true, "level": 1, "price": 35, "tokens": 5,
		"text": "유닛이 승급할 때마다 마법 토큰 +5", "flavor": "더 높은 곳을 향해"},
	ACHIEVEMENT: {"name": "성과", "grade": &"epic", "icon": "artifact_achievement", "shop": true, "level": 3, "price": 45, "tokens": 1, "pvp_tokens": 2,
		"text": "다음 층에 들어갈 때마다 가진 마법 토큰 10개당 마법 토큰 +1\n대전: 다음 라운드가 시작될 때마다 가진 마법 토큰 10개당 마법 토큰 +2", "flavor": "쌓은 만큼 돌아온다"},
	FINALE: {"name": "결말", "grade": &"legendary", "icon": "artifact_finale", "shop": true, "level": 4, "price": 60, "gold": 700,
		"text": "마법 토큰을 10개 쓸 때마다 골드 +700", "flavor": "모든 이야기의 끝에는 보상이"},
	BLUE_ORB: {"name": "푸른 구", "grade": &"epic", "icon": "artifact_blue_orb", "gold": 1000, "pvp_gold": 1200,
		"text": "유닛이 승급할 때마다 골드 1000을 얻습니다.\n대전: 유닛이 승급할 때마다 골드 1200을 얻습니다.", "flavor": "구슬 속 별들이 그대의 성장을 비춘다"},
	MIND_SCAR: {"name": "마음의 상흔", "grade": &"common", "icon": "artifact_mind_scar", "share": .05,
		"text": "전투가 시작될 때와 터닝포인트가 끝날 때마다 모든 아군 유닛이 최대 HP 5%만큼 피해를 받는다.", "flavor": "마주한 것은 지워지지 않는다"},
	AVERTED_GAZE: {"name": "시선 회피", "grade": &"common", "icon": "artifact_averted_gaze",
		"text": "고를 수 있는 전략카드 수 -1", "flavor": "보지 않으면 없는 것이다"},
	FALSE_PEACE: {"name": "거짓된 평온", "grade": &"epic", "icon": "artifact_false_peace", "stun": 5.5,
		"text": "출정 가능 수 -1\n전투가 시작될 때 가장 강한 적 유닛이 기절 5.5초", "flavor": "고요는 진실을 덮을 뿐"},
	CROSS_PENDANT: {"name": "십자 팬던트", "grade": &"rare", "icon": "artifact_cross_pendant", "hp": .1, "invincible": 2.0,
		"text": "전투마다 처음으로 치명적인 피해를 받은 아군 유닛이 HP 10%로 부활하고 무적 2초", "flavor": "기도는 단 한 번 응답한다"},
	LOST_GRAIL: {"name": "주인 잃은 성배", "grade": &"rare", "icon": "artifact_lost_grail", "attack": .1, "heal_in": .15,
		"text": "모든 아군 유닛의 공격력 +10%\n받는 보호막 및 회복량 -15%", "flavor": "성배는 새 주인을 반기지 않는다"},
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
	if has(run, LOST_GRAIL):factor *= 1 + float(DEFS[LOST_GRAIL].attack)
	return factor

## 시선 회피: one strategy card fewer in a battle's loadout.
static func loadout_size(run: RunState) -> int:return StrategyCardTuning.LOADOUT_SIZE - (1 if has(run, AVERTED_GAZE) else 0)
## 거짓된 평온: one unit fewer goes out.
static func sortie_penalty(run: RunState) -> int:return 1 if has(run, FALSE_PEACE) else 0
## 마음의 상흔: every living unit of `team` loses 최대 HP 5% (never its last HP point).
static func scar(battle, team: int) -> void:
	for u in battle.units:
		if u.alive and u.original_team == team and not u.source_member_id.is_empty():
			u.current_hp = maxf(1, u.current_hp - floorf(u.max_hp * float(DEFS[MIND_SCAR].share)))
			battle.emit_combat_event(&"artifact_scar", u.position, {"actor_id": u.battle_id})
## The guild of each side in the battle (team 0: the player's; 대전: the other player's too).
static func side_guilds(battle) -> Dictionary:
	var guilds: Dictionary = {0: battle.synergy_guild}
	if "synergy_guilds" in battle:guilds.merge(battle.synergy_guilds, true)
	return guilds
## Battle start: 마음의 상흔 and 거짓된 평온 (the foe with the most 최대 HP is stunned).
static func on_battle_start(battle) -> void:
	var guilds: Dictionary = side_guilds(battle)
	for team in guilds:
		var g: GuildManager = guilds[team]
		if g == null:continue
		battle.set_meta("cross_used_%d" % int(team), false)
		if has(g.state, LOST_GRAIL):
			for u in battle.units:
				if u.original_team == int(team):u.healing_received *= 1 - float(DEFS[LOST_GRAIL].heal_in)
		if has(g.state, MIND_SCAR):scar(battle, int(team))
		if has(g.state, FALSE_PEACE):
			var foes: Array = battle.units.filter(func(u):return u.alive and u.team != int(team) and not u.data.type_id in CharacterCatalog.SUMMON_TYPES)
			foes.sort_custom(func(a, b):return a.max_hp > b.max_hp)
			if not foes.is_empty():
				StatusController.stun(foes[0], float(DEFS[FALSE_PEACE].stun))
				battle.emit_combat_event(&"artifact_peace", foes[0].position, {"actor_id": foes[0].battle_id})
## A turning point's end: 마음의 상흔 of each side.
static func after_turning(battle, team: int) -> void:
	var g: GuildManager = side_guilds(battle).get(team)
	if g != null and has(g.state, MIND_SCAR):scar(battle, team)
## 십자 팬던트: the side's first lethal blow of the battle revives its unit at HP 10% with 무적 2초.
static func cross(u) -> bool:
	if not u.battle.full_characters_enabled or u.source_member_id.is_empty():return false
	var g: GuildManager = side_guilds(u.battle).get(u.original_team)
	var key: String = "cross_used_%d" % u.original_team
	if g == null or not has(g.state, CROSS_PENDANT) or u.battle.get_meta(key, false):return false
	u.battle.set_meta(key, true)
	var d: Dictionary = DEFS[CROSS_PENDANT]
	u.current_hp = maxf(1, u.max_hp * float(d.hp));u.invincible_remaining = maxf(u.invincible_remaining, float(d.invincible))
	u.battle.emit_combat_event(&"artifact_cross", u.position, {"actor_id": u.battle_id});return true
