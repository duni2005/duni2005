class_name UnitRole
extends RefCounted
## 역할: each unit's role sets how much each stat grows a level (step 1 ~ 4, STEP_GROWTH; 최대 HP
## goes on to step 6 for the tanks).
## Stats the role does not list grow at step 1. Only guild units level up this way
## (GuildMemberCombatStats); tower enemies keep UnitCombatStats.leveled's flat numbers.

## Growth a level at step 1, 2, 3, 4 (최대 HP: up to 6).
const STEP_GROWTH = {
	&"hp": [14.0, 20.0, 26.0, 32.0, 38.0, 44.0],
	&"attack": [0.0, .004, .008, .012],
	&"physical": [2.0, 3.0, 4.0, 5.0],
	&"magic": [2.0, 3.0, 4.0, 5.0],
	&"defense": [1.0, 1.5, 2.2, 3.0],
	&"heal_out": [0.0, .005, .01, .015],
	&"pierce": [0.0, .003, .006, .009],
	&"atk_speed": [.004, .006, .008, .01],
}
## Stat names as Keywords.TERMS writes them.
const STAT_NAMES = {&"hp": "최대 HP", &"attack": "공격력", &"physical": "물리 피해", &"magic": "마법 피해", &"defense": "방어력", &"heal_out": "주는 보호막 및 회복량", &"pierce": "방어력 관통", &"atk_speed": "공격속도"}
## [name, icon, colour, steps].
const ROLES = {
	&"physical_warrior": ["물리 전사", &"melee", Color("ff9f68"), {&"hp": 2, &"attack": 2, &"physical": 2}],
	&"magic_warrior": ["마법 전사", &"melee", Color("8fb8ff"), {&"hp": 2, &"attack": 2, &"magic": 2}],
	&"physical_tank": ["물리 탱커", &"defense", Color("ff9f68"), {&"hp": 6, &"defense": 3, &"physical": 2}],
	&"magic_tank": ["마법 탱커", &"defense", Color("8fb8ff"), {&"hp": 6, &"defense": 3, &"magic": 2}],
	&"support": ["서포터", &"heal_out", Color("7fe0a0"), {&"hp": 2, &"heal_out": 4}],
	&"physical_assassin": ["물리 암살자", &"crit", Color("ff9f68"), {&"attack": 3, &"physical": 2, &"pierce": 2}],
	&"magic_assassin": ["마법 암살자", &"crit", Color("8fb8ff"), {&"attack": 3, &"magic": 2, &"pierce": 2}],
	&"physical_dealer": ["물리 딜러", &"range", Color("ff9f68"), {&"atk_speed": 3, &"attack": 2, &"physical": 2}],
	&"magic_dealer": ["마법 딜러", &"range", Color("8fb8ff"), {&"atk_speed": 3, &"attack": 2, &"magic": 2}],
}
const PW = &"physical_warrior";const MW = &"magic_warrior";const PT = &"physical_tank";const MT = &"magic_tank";const SU = &"support"
const PA = &"physical_assassin";const MA = &"magic_assassin";const PD = &"physical_dealer";const MD = &"magic_dealer"
## Every unit's role (type id -> role).
const OF = {
	0: PW, 1: PD, 2: MD, 3: PA, 4: PT, 5: SU, 6: PD, 7: PW, 8: PW, 9: PW, 10: PT, 11: PW, 12: PW, 13: PD, 14: PA,
	15: PD, 16: MT, 17: PW, 18: PD, 19: SU, 20: MD, 21: MT, 22: MD, 23: PD, 24: PD, 25: MD, 26: PW, 27: PT, 28: MD, 29: SU,
	30: MD, 31: MD, 32: MD, 33: MT, 34: PD, 35: PT, 36: MD, 37: MA, 38: MW, 39: MT, 40: PW, 41: MW, 42: SU, 43: PW, 44: PD,
	45: MD, 46: PW, 47: PD, 48: PW, 49: PW, 50: MW, 51: PA, 52: PA, 53: PT, 54: PD, 55: PT, 56: MT, 57: PT, 58: PW, 59: PA,
	60: PW, 61: MW, 62: MW, 63: MA, 64: PT, 65: MW, 66: MT, 67: MW, 68: MD, 69: MT, 70: PW, 71: PD, 72: PW, 73: PA, 74: MD,
	75: PD, 76: PD, 77: PT, 78: PD, 79: MD, 80: MD, 81: PT, 82: PT, 83: MW, 84: MD, 85: PA, 86: SU, 87: PD, 88: MA, 89: MD,
	90: PT, 91: MD, 92: MD, 93: SU, 94: MW, 95: MD, 96: PT, 97: PT, 98: MD, 99: MT, 100: MW, 101: PD, 102: MW, 103: MW, 104: PT,
}

static func of(type_id: int) -> StringName:return OF.get(type_id, PW)
static func role_name(type_id: int) -> String:return ROLES[of(type_id)][0]
static func icon(type_id: int) -> StringName:return ROLES[of(type_id)][1]
static func color(type_id: int) -> Color:return ROLES[of(type_id)][2]
## The step (1 ~ 4) a stat grows at for this unit.
static func step(type_id: int, stat: StringName) -> int:return int(ROLES[of(type_id)][3].get(stat, 1))
## What `stat` gains a level for this unit.
static func growth(type_id: int, stat: StringName) -> float:return float(STEP_GROWTH[stat][step(type_id, stat) - 1])
## The role's growth line for its sheet: "최대 HP 2단계 · 공격력 2단계 · … · 그 외 1단계".
static func describe(type_id: int) -> String:
	var parts: Array[String] = []
	var steps: Dictionary = ROLES[of(type_id)][3]
	for stat in steps:parts.append("%s %d단계" % [STAT_NAMES[stat], steps[stat]])
	return "레벨업 성장: " + " · ".join(parts) + " · 그 외 1단계"
