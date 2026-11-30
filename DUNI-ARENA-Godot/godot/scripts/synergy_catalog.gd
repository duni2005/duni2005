class_name SynergyCatalog
extends RefCounted
## 시너지: each unit has 0~3 (UNITS of each synergy). Only the units that go into a battle count, and
## only for that battle: a synergy counts the player's deployed units that have it (copies of one
## unit count each); at each step (steps) it lights up. Enemies do not use synergies.
##
## effect:
##   &"tag"   — 아군 hits carrying `tag` (UnitStatTable damage tag / element, or &"magic" for magic
##              hits) deal more: `ally` for every ally, `own` (instead) for the synergy's units.
##   &"heal"  — 아군 healing received: `ally` / `own`.
##   &"gear"  — 아군 attack +% per item worn by the deployed units (by grade; enhanced items more).
##   &"cursed"— 아군 damage grows with the player's missing HP (FORBIDDEN_PER_HP, up to FORBIDDEN_MAX).
##   &"none"  — no battle effect yet.
## `later`: parts of the synergy still to be made (shown greyed in its sheet).

const GLADIATOR: StringName = &"gladiator"
const WILD: StringName = &"wild"
const BLAZE: StringName = &"blaze"
const CHRISTMAS: StringName = &"christmas"
const LIGHT: StringName = &"light"
const GEAR: StringName = &"gear"
const FORBIDDEN: StringName = &"forbidden"
const MIST: StringName = &"mist"
const BOOM: StringName = &"boom"
const CITY: StringName = &"city"
const STORM: StringName = &"storm"
const JET: StringName = &"jet"
const MAGIC: StringName = &"magic"

const TIERED_ALLY = [.10, .25, 1.0]
const TIERED_OWN = [.15, .40, 1.6]
## 장비: attack per worn item at each step — [일반·희귀, 영웅·전설, 고대, extra for an enhanced item].
const GEAR_PER_ITEM = [[.01, .02, .04, .01], [.02, .04, .07, .01], [.05, .10, .15, .02]]
## 금단의 기술: damage +0.5% per missing player HP point (100 max), at most +50%.
const FORBIDDEN_PER_HP: float = .005
const FORBIDDEN_MAX: float = .5
## 타오르는 힘 연쇄발화: a fire kill sends fire to this many nearest enemies (per step) within
## CHAIN_RANGE, for CHAIN_SHARE of the killer's basic damage and CHAIN_BURN 화상 stacks.
const CHAIN_TARGETS = [1, 3, 6]
const CHAIN_RANGE: float = 240
const CHAIN_SHARE: float = .5
const CHAIN_BURN: int = 2

const DEFS = {
	GLADIATOR: {"name": "검투사", "glyph": "검", "color": Color("e8a860"), "units": [0, 14, 10, 40, 3], "steps": [2, 4, 7], "effect": &"tag", "tag": &"melee", "ally": TIERED_ALLY, "own": TIERED_OWN,
		"text": "근접 검 유닛. 아군이 근접공격 피해량을 얻습니다. 검투사 유닛은 더 많이 얻습니다.", "later": ""},
	WILD: {"name": "야생", "glyph": "야", "color": Color("7fd36b"), "units": [24, 36, 12, 11], "steps": [2, 4, 6], "effect": &"heal", "ally": [.08, .20, .60], "own": [.12, .30, .80],
		"text": "동물 유닛. 아군이 받는 치유량이 증가합니다. 야생 유닛은 더 많이 증가합니다.", "later": "전투마다 '야생의 신수'가 참전합니다(출정 칸 제외). 4단계에서 매우 강해지고 6단계에서 엄청나게 강해집니다."},
	BLAZE: {"name": "타오르는 힘", "glyph": "화", "color": Color("ff7a3d"), "units": [18, 32, 40], "steps": [2, 4, 6], "effect": &"tag", "tag": &"fire", "ally": [.08, .20, .80], "own": [.12, .30, 1.0], "chain": CHAIN_TARGETS,
		"text": "화염 유닛. 아군이 화염 속성 피해 증가를 얻습니다. 타오르는 힘 유닛은 더 많이 얻습니다.\n연쇄발화: 화염 피해로 적을 처치하면 가까운 적에게 화염 피해와 화상을 줍니다.", "later": ""},
	CHRISTMAS: {"name": "크리스마스", "glyph": "성", "color": Color("ff5a6e"), "units": [42, 41], "steps": [2, 4], "effect": &"none",
		"text": "크리스마스 유닛. 전투가 끝날 때마다 무작위 선물을 받습니다.", "later": "전투 종료 선물(골드 · 토큰 · 아이템 · 전략카드 · 회복). 4단계에서 선물이 더 좋아집니다."},
	LIGHT: {"name": "빛의 시련", "glyph": "빛", "color": Color("ffe27a"), "units": [5, 16, 21, 28], "steps": [2, 4, 7], "effect": &"tag", "tag": &"light", "ally": TIERED_ALLY, "own": TIERED_OWN,
		"text": "빛 유닛. 아군이 빛 속성 피해 증가를 얻습니다. 빛의 시련 유닛은 더 많이 얻습니다.", "later": "층마다 빛의 시련을 받고, 완수하면 보상을 받습니다."},
	GEAR: {"name": "장비", "glyph": "장", "color": Color("b9c4d6"), "units": [43, 30, 21, 26], "steps": [2, 4, 6], "effect": &"gear",
		"text": "도구형 유닛. 출전 유닛이 장착한 아이템이 많을수록 아군의 공격력이 증가합니다.", "later": ""},
	FORBIDDEN: {"name": "금단의 기술", "glyph": "금", "color": Color("b05cff"), "units": [25, 45, 38, 37, 19], "steps": [2], "effect": &"cursed",
		"text": "저주받은 · 금지된 유닛. 플레이어 HP가 적을수록 아군의 피해가 증가합니다.", "later": ""},
	MIST: {"name": "녹빛 안개", "glyph": "독", "color": Color("8fd14f"), "units": [38, 35, 24], "steps": [2, 4, 7], "effect": &"tag", "tag": &"poison", "ally": TIERED_ALLY, "own": TIERED_OWN,
		"text": "맹독 유닛. 아군이 맹독 속성 피해량을 얻습니다. 녹빛 안개 유닛은 더 많이 얻습니다.", "later": ""},
	BOOM: {"name": "폭발!", "glyph": "폭", "color": Color("ffb347"), "units": [13, 18, 39], "steps": [2, 3, 5], "effect": &"tag", "tag": &"explosion", "ally": TIERED_ALLY, "own": TIERED_OWN,
		"text": "폭발 피해 유닛. 아군이 폭발 피해량을 얻습니다. 폭발! 유닛은 더 많이 얻습니다.", "later": ""},
	CITY: {"name": "도시", "glyph": "도", "color": Color("6ab8ff"), "units": [17, 29, 9, 8, 45], "steps": [2, 4, 7], "effect": &"none",
		"text": "직업 유닛. 전투에서 이기면 '월급'이 쌓이고, 지거나 후퇴하면 쌓인 월급만큼 보상을 받고 월급을 잃습니다.", "later": "월급 스택과 보상(승리 시 +1 / +3 / +7, 보스전 +2 / +4 / +9)."},
	STORM: {"name": "태풍", "glyph": "풍", "color": Color("9fe6d8"), "units": [33, 36, 34, 1], "steps": [2, 4, 7], "effect": &"tag", "tag": &"wind", "ally": TIERED_ALLY, "own": TIERED_OWN,
		"text": "바람 속성 유닛. 아군의 바람 속성 피해가 증가합니다. 태풍 유닛은 더 많이 증가합니다.", "later": ""},
	JET: {"name": "칠흑", "glyph": "흑", "color": Color("8d7ad0"), "units": [37, 2, 22], "steps": [2, 3, 4], "effect": &"tag", "tag": &"dark", "ally": [.10, .20, .40], "own": [.15, .30, .60],
		"text": "어둠 속성 유닛. 아군이 어둠 속성 피해 증가를 얻습니다. 칠흑 유닛은 더 많이 얻습니다.", "later": "전투 시작 시 중앙 마법진 위의 아군 한 명을 바쳐 '재물' 스택을 얻고, 스택당 공격력이 5% / 10% / 20% 오릅니다."},
	MAGIC: {"name": "마법길드", "glyph": "마", "color": Color("8f8cff"), "units": [2, 20, 31, 25], "steps": [2, 4, 7], "effect": &"tag", "tag": &"magic", "ally": TIERED_ALLY, "own": TIERED_OWN,
		"text": "마법 유닛. 아군의 마법 피해가 증가합니다. 마법길드 유닛은 더 많이 증가합니다.", "later": "전투 결과에 따라 마법 토큰을 얻고(승리 3 / 6 / 20, 패배 9 / 12 / 40), 미니보스 · 챕터 보스가 끝나면 마법 토큰 상점이 열립니다."},
}
## Sheet and tracker order.
const ORDER = [GLADIATOR, WILD, BLAZE, CHRISTMAS, LIGHT, GEAR, FORBIDDEN, MIST, BOOM, CITY, STORM, JET, MAGIC]

static var _of: Dictionary = {}
static func of(type_id: int) -> Array:
	if _of.is_empty():
		for key in ORDER:
			for t in DEFS[key].units:
				if not _of.has(t):_of[t] = []
				_of[t].append(key)
	return _of.get(type_id, [])
static func name_of(key: StringName) -> String:return DEFS[key].name if DEFS.has(key) else String(key)
static func color_of(key: StringName) -> Color:return DEFS[key].color if DEFS.has(key) else Color.WHITE
static func steps(key: StringName) -> Array:return DEFS[key].steps if DEFS.has(key) else []
static func units_of(key: StringName) -> Array:return DEFS[key].units if DEFS.has(key) else []

## Synergy → how many of `types` (one entry per deployed unit) have it.
static func counts(types: Array) -> Dictionary:
	var out: Dictionary = {}
	for type in types:
		for key in of(int(type)):out[key] = int(out.get(key, 0)) + 1
	return out
## Steps reached with `count` units (0: not active).
static func tier(key: StringName, count: int) -> int:
	var reached: int = 0
	for need in steps(key):
		if count >= int(need):reached += 1
	return reached
## Every synergy among `types`: [{key, count, tier}], active ones first, then by count.
static func summary(types: Array) -> Array:
	var rows: Array = []
	var c: Dictionary = counts(types)
	for key in c:rows.append({"key": key, "count": int(c[key]), "tier": tier(key, int(c[key]))})
	rows.sort_custom(func(a, b):return [-int(a.tier > 0), -a.count, ORDER.find(a.key)] < [-int(b.tier > 0), -b.count, ORDER.find(b.key)])
	return rows

## One step's effect as text ("아군 10% / 검투사 15%", "일반·희귀 아이템당 +1% ...").
static func step_text(key: StringName, step: int) -> String:
	if not DEFS.has(key) or step <= 0:return ""
	var d: Dictionary = DEFS[key];var i: int = step - 1
	match d.effect:
		&"tag":
			var what: String = {&"melee": "근접공격 피해", &"fire": "화염 속성 피해", &"light": "빛 속성 피해", &"poison": "맹독 속성 피해", &"explosion": "폭발 피해", &"wind": "바람 속성 피해", &"dark": "어둠 속성 피해", &"magic": "마법 피해"}.get(d.tag, "피해")
			var text: String = "%s +%d%% / %s +%d%%" % [what, roundi(d.ally[i] * 100), d.name, roundi(d.own[i] * 100)]
			if d.has("chain"):text += " · 연쇄발화 %d명" % int(d.chain[i])
			return text
		&"heal":return "받는 치유량 +%d%% / %s +%d%%" % [roundi(d.ally[i] * 100), d.name, roundi(d.own[i] * 100)]
		&"gear":
			var g: Array = GEAR_PER_ITEM[i]
			return "아이템당 공격력 · 일반·희귀 +%d%% · 영웅·전설 +%d%% · 고대 +%d%% · 강화 +%d%%" % [roundi(g[0] * 100), roundi(g[1] * 100), roundi(g[2] * 100), roundi(g[3] * 100)]
		&"cursed":return "잃은 플레이어 HP 1당 피해 +%.1f%% (최대 +%d%%)" % [FORBIDDEN_PER_HP * 100, roundi(FORBIDDEN_MAX * 100)]
	return "준비 중"

## Battle start: the player's side (guild members) gets its active synergies; `guild` (when the
## battle has one) gives the items worn and the player's HP. The effects last this battle only.
static func apply(battle, guild: GuildManager = null) -> void:
	var team_units: Dictionary = {}
	for u in battle.units:
		if u.alive and not u.source_member_id.is_empty():
			if not team_units.has(u.team):team_units[u.team] = []
			team_units[u.team].append(u)
	for team in team_units:
		var units: Array = team_units[team]
		var rows: Array = summary(units.map(func(u):return u.data.type_id))
		battle.synergies[team] = rows
		var active: Dictionary = {}
		for row in rows:
			if row.tier > 0:active[row.key] = row.tier
		battle.synergy_tiers[team] = active
		battle.synergy_attack[team] = _team_attack(active, units, guild)
		for row in rows:
			if row.tier <= 0:continue
			var actors: Array = []
			for u in units:
				if row.key in of(u.data.type_id):u.synergies[row.key] = row.tier;actors.append(u.actor_id())
			battle.emit_combat_event(&"synergy", units[0].position, {"key": row.key, "tier": row.tier, "count": row.count, "team": team, "actors": actors})
		# 야생: healing received, set once on every ally.
		if active.has(WILD):
			for u in battle.units.filter(func(v):return v.team == team):u.healing_received *= 1 + _share(WILD, active[WILD], u)
## 장비 and 금단의 기술: one attack factor for the whole side.
static func _team_attack(active: Dictionary, units: Array, guild: GuildManager) -> float:
	var factor: float = 1
	if active.has(GEAR) and guild != null:
		var g: Array = GEAR_PER_ITEM[int(active[GEAR]) - 1];var bonus: float = 0
		for u in units:
			for item in InventoryService.new(guild.state).equipped(u.source_member_id):
				var grade: StringName = ItemCatalog.grade_of(item.kind)
				bonus += g[2] if grade == &"ancient" else g[1] if grade in [&"epic", &"legendary"] else g[0]
				if item.enhance > 0:bonus += g[3]
		factor *= 1 + bonus
	if active.has(FORBIDDEN) and guild != null:
		factor *= 1 + minf(FORBIDDEN_MAX, maxf(0, guild.state.player_max_hp - guild.state.player_hp) * FORBIDDEN_PER_HP)
	return factor
## The share `u` gets from a synergy at `step`: its own units the larger one.
static func _share(key: StringName, step: int, u) -> float:
	var d: Dictionary = DEFS[key];var i: int = clampi(step, 1, d.steps.size()) - 1
	return float(d.own[i]) if key in of(u.data.type_id) else float(d.ally[i])

## Attack % from the side's synergies (장비 · 금단의 기술).
static func attack_factor(unit) -> float:
	return float(unit.battle.synergy_attack.get(unit.team, 1.0)) if is_instance_valid(unit.battle) else 1.0
## Damage % of one hit from the side's damage synergies (its tags, or magic).
static func damage_factor(source, spec: Dictionary) -> float:
	if not is_instance_valid(source) or not is_instance_valid(source.battle):return 1.0
	var active: Dictionary = source.battle.synergy_tiers.get(source.team, {})
	if active.is_empty():return 1.0
	var tags: Array = spec.get("tags", []);var magic: bool = spec.get("kind", &"physical") == &"magic";var factor: float = 1
	for key in active:
		var d: Dictionary = DEFS[key]
		if d.effect != &"tag":continue
		if (d.tag == &"magic" and magic) or d.tag in tags:factor *= 1 + _share(key, int(active[key]), source)
	return factor
## 연쇄발화: a fire kill by the 타오르는 힘 side sets the nearest enemies alight.
static func on_fire_kill(battle, source, victim) -> void:
	var active: Dictionary = battle.synergy_tiers.get(source.team, {})
	if not active.has(BLAZE):return
	var count: int = int(CHAIN_TARGETS[int(active[BLAZE]) - 1])
	var near: Array = battle.units.filter(func(v):return v.alive and v.team != source.team and v != victim and v.position.distance_to(victim.position) <= CHAIN_RANGE)
	near.sort_custom(func(a, b):return a.position.distance_to(victim.position) < b.position.distance_to(victim.position))
	var damage: float = UnitStatTable.raw(source, &"basic") * CombatRules.attack_factor(source) * CHAIN_SHARE
	for v in near.slice(0, count):
		battle.emit_combat_event(&"synergy_chain", victim.position, {"to": CharacterPersistence.point(v.position)})
		battle.damage_resolver.resolve(source, v, damage, {"fixed": true, "synergy_chain": true, "critical": false, "impulse": 0})
		ElementEffects.add_burn(source, v, CHAIN_BURN)

## The synergy's hexagon emblem: filled in its colour when `lit`, an outline when not.
static func draw_badge(canvas: CanvasItem, center: Vector2, radius: float, key: StringName, lit: bool = true, font_size: int = -1) -> void:
	var col: Color = color_of(key);var points := PackedVector2Array()
	for i in range(6):points.append(center + Vector2.from_angle(PI / 6 + i * TAU / 6) * radius)
	var inner := PackedVector2Array()
	for p in points:inner.append(center + (p - center) * .78)
	canvas.draw_colored_polygon(points, Color("0d1322") if not lit else col.darkened(.55))
	canvas.draw_colored_polygon(inner, Color(col, .18) if not lit else col.darkened(.15))
	var ring := points.duplicate();ring.append(points[0])
	canvas.draw_polyline(ring, Color(col, .45) if not lit else col.lightened(.35), maxf(1.2, radius * .1), true)
	var glyph: String = DEFS[key].glyph if DEFS.has(key) else "?"
	var fs: int = font_size if font_size > 0 else int(radius * .95)
	var font: Font = ArenaUI.heading_font()
	var w: float = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	canvas.draw_string(font, center + Vector2(-w * .5, fs * .36), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("0b1020") if lit else Color(col, .7))
