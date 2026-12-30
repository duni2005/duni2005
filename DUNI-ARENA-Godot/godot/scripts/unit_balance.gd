class_name UnitBalance
extends RefCounted
## Balance layer (0.75.0) over the source stat values, applied wherever combat stats are built
## (UnitCombatStats.from_table: guild members, tower enemies, custom battles, the unit sheet).
## The data files and UnitStatTable keep the original numbers; HP and physical/magic damage are
## multiplied here: first by recruit-token tier (higher tiers clearly stronger per sortie slot),
## then by a per-unit correction from the 0.75.0 balance simulations.
## Tier multiplier by tier 1..5 (일반 → 전설). 0.99.5 on top of the 0.75.0 values: 일반 -5%, 고급
## unchanged, 희귀 +5%, 영웅 +15%, 전설 +20%; 0.99.6 on top of that: 영웅 +10%, 전설 +40%.
const TIER: Array[float] = [.95 * .95, 1.0, 1.05 * 1.05, 1.10 * 1.15 * 1.10, 1.15 * 1.2 * 1.4]
## Off only for the source-parity tests (formulas checked against the original web game).
static var enabled: bool = true
## Per-unit HP correction (type_id → factor).
## 0.99.5 포식자 (12): HP 400 as the 0.99.4 sheet showed it (×1.15 then), and the newer 전설 tier on top;
## 0.99.40: -15%. 0.114.42: 포식자 HP +12% / damage +10%, 탱크 HP .92→1.02 / damage 1.12→1.22,
## 기관사 HP 1.7→2.2 / damage 1.25→1.55, 역병 (38) and 산타 (42) HP +15% / damage +12%.
## 0.114.43 (same-tier round robin, alone and with a team): HP and damage together -15% 피뢰침 골렘,
## -12% 소형 위성 / 하운드 로드, -8% 승려 / 슬라임, -6% 폭풍의 기사 / 히어로; +18% 역병 / 눈사람,
## +15% 앵무새, +12% 은하 / 가위바위보 마스터 / 기관사, +10% 별바라기 / 포식자 / 마나 가디언 /
## 천둥 방패 / 그리핀 / 광신도, +8% 기관총 / 팽이. Second pass: -5% 소형 위성; 피뢰침 골렘 HP ×0.7 and damage ×0.75 in all, 충격전파 30→15%,
## and its wire ticks and 충격전파 no longer build shock stacks;
## +12% 역병 / 마나 가디언, +10% 산타 / 눈사람, +6% 별바라기, +5% 천둥 방패.
const HP: Dictionary = {0: .9, 5: 1.15, 8: 1.12, 12: 400.0 / (315.0 * 1.15) * .85 * 1.12 * 1.1, 15: 0.836, 16: 1.1, 17: 0.94, 18: 1.02, 19: 1.375, 20: 1.1, 22: 1.12, 23: 1.08, 24: .9, 25: 1.2, 27: 2.464, 33: 1.32, 35: 0.92, 36: 1.15, 38: 1.5198, 41: 1.298, 42: 1.265, 43: 0.8856, 55: 0.92, 56: 1.155, 57: 1.232, 68: 1.166, 69: 0.7, 70: 0.94, 72: 0.88}
## Per-unit physical/magic damage correction (type_id → factor).
const DAMAGE: Dictionary = {0: .92, 2: .92, 3: .88, 5: 1.15, 8: 1.12, 12: 1.21, 13: .88, 15: 0.6688, 16: 1.1, 17: 0.94, 18: 1.22, 19: 1.375, 20: 1.2, 22: 1.12, 23: 1.08, 24: .9, 25: 1.3, 27: 1.736, 31: 1.12, 33: 0.88, 34: .85, 35: 0.736, 36: 1.15, 38: 1.4802, 41: 1.298, 42: 1.232, 43: 1.08, 55: 0.92, 56: 1.155, 57: 1.232, 68: 1.166, 69: 0.75, 70: 0.94, 72: 0.88}
## Per-skill damage correction on top of DAMAGE (type_id → {damage key → factor}): 0.84.5 마법사
## 블랙홀 -20%; 0.86.0 UFC 선수 링 줄 충돌 -30%.
const SKILL: Dictionary = {2: {&"ult": .8}, 9: {&"ring": .7}}
## Share of the ultimate gauge a unit still gains from damage its own ultimate deals (0.84.5:
## 소형 위성's missile salvo refilled the gauge too fast; 0.115.7: every unit, ULT_DAMAGE_CHARGE).
## Per unit: how much of its ultimate's damage charges its own gauge (default ULT_DAMAGE_CHARGE).
## 소형 위성: its salvo barely charges the next one.
const ULT_SELF_CHARGE: Dictionary = {15: .05}
const ULT_DAMAGE_CHARGE: float = .4

static func skill(type_id: int, key: StringName) -> float:return float(SKILL.get(type_id, {}).get(key, 1.0)) if enabled else 1.0
static func ult_self_charge(type_id: int) -> float:return float(ULT_SELF_CHARGE.get(type_id, ULT_DAMAGE_CHARGE)) if enabled else 1.0
static func tier(data: UnitData) -> float:return TIER[clampi(data.recruit_tokens, 1, TIER.size()) - 1]
static func hp(data: UnitData) -> float:return tier(data) * float(HP.get(data.type_id, 1.0)) if enabled else 1.0
static func damage(data: UnitData) -> float:return tier(data) * float(DAMAGE.get(data.type_id, 1.0)) if enabled else 1.0
## Level-0 maximum HP as the game shows it.
static func max_hp(data: UnitData) -> float:return floorf(data.max_hp * hp(data) + .5)
