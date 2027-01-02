class_name GrowthRules
extends RefCounted
## Guild growth numbers: experience bought with gold, promotion, and guild expansion (how many
## units may sortie, how many the guild can hold, and the recruit odds).
## Pure functions over plain values; no UI or Node references.

## Gold spent per point of experience is 1 G = 1 EXP.
const EXP_PER_GOLD: int = 1
## Experience is bought in packs of this size.
const EXP_PACK: int = 100
## Experience added on top of the three units' combined experience when they promote.
const PROMOTION_BONUS_EXP: int = 300
const MAX_STARS: int = 2
## Extra HP and damage by star rank (★1 +80%, ★2 +250%), on top of level growth.
const STAR_BONUS: Array[float] = [0.0, .8, 2.5]
static func star_bonus(stars: int) -> float:return STAR_BONUS[clampi(stars, 0, MAX_STARS)]
## 0.115.3: every defense grows less by star (★1 +50%, ★2 +160%) and by level (LEVEL_DEFENSE).
const STAR_DEFENSE_BONUS: Array[float] = [0.0, .5, 1.6]
static func star_defense_bonus(stars: int) -> float:return STAR_DEFENSE_BONUS[clampi(stars, 0, MAX_STARS)]
## 0.116.14: guild units gain less defense by level (2.5 -> 1.5).
const LEVEL_DEFENSE: float = 1.5
## Extra attack speed by star rank (★1 +15%, ★2 +35%).
const STAR_ATTACK_SPEED: Array[float] = [0.0, .15, .35]
static func star_attack_speed(stars: int) -> float:return STAR_ATTACK_SPEED[clampi(stars, 0, MAX_STARS)]
## Extra move speed by star rank (★1 +10%, ★2 +20%).
const STAR_SPEED: Array[float] = [0.0, .1, .2]
static func star_speed(stars: int) -> float:return STAR_SPEED[clampi(stars, 0, MAX_STARS)]
## Points on every tag, element and 궁극기 by star rank (★1 +10, ★2 +25).
const STAR_POINTS: Array[float] = [0.0, 10.0, 25.0]
static func star_points(stars: int) -> float:return STAR_POINTS[clampi(stars, 0, MAX_STARS)]
## Units that may sortie into a tower battle, before any upgrade.
const SORTIE_BASE: int = 3
## Gold for each sortie upgrade, in order (+1 unit each; at most SORTIE_BASE + 11 = 14).
## 0.116.68: each step costs more than the last (+400, +600, ... +2700).
const SORTIE_COSTS: Array[int] = [500, 900, 1500, 2300, 3300, 4500, 6000, 7800, 9900, 12300, 15000]
## Members the guild can hold (dead ones count), before any upgrade; each upgrade adds ROSTER_STEP.
const ROSTER_BASE: int = 10
const ROSTER_STEP: int = 2
const ROSTER_COSTS: Array[int] = [300, 500, 800, 1200]
## Recruit odds (%) by recruit price (1-5 tokens) at each odds upgrade level: higher levels shift
## candidates towards rarer units, like a shop level.
## 0.116.68: five candidates instead of four, so rarer prices come up less often.
const RECRUIT_ODDS: Array = [
	{1:80, 2:15, 3:5, 4:0, 5:0},
	{1:67, 2:22, 3:10, 4:1, 5:0},
	{1:50, 2:35, 3:12, 4:3, 5:0},
	{1:27, 2:48, 3:18, 4:6, 5:1},
	{1:17, 2:30, 3:35, 4:15, 5:3},
	{1:15, 2:18, 3:30, 4:31, 5:6},
	{1:11, 2:14, 3:20, 4:40, 5:15},
	{1:5, 2:7, 3:13, 4:45, 5:30},
]
## 모집 강화: gold to fill the gauge from each level to the next (Lv.1 -> Lv.2 400 G ... Lv.7 -> Lv.8).
const ODDS_COSTS: Array[int] = [400, 700, 1300, 2400, 3700, 5300, 7000]
## One buy puts this much gold into the gauge.
const ODDS_STEP: int = 100

## Experience needed to go from `level` to `level + 1`.
## Units without a star stop at this level; promoting to ★1 lifts the cap.
const BASE_LEVEL_CAP: int = 25
static func exp_cap(stars: int) -> int:return exp_for_level(BASE_LEVEL_CAP) if stars <= 0 else 1 << 40
static func at_cap(member) -> bool:return member.total_exp >= exp_cap(member.stars)
## 제단 can push a unit below Lv.0 (down to MIN_LEVEL): every level under 0 takes the Lv.1 → Lv.2
## step (NEG_LEVEL_EXP) and a pack there costs as at Lv.1. A level under 0 has Lv.0 stats.
const NEG_LEVEL_EXP: int = 100
const MIN_LEVEL: int = -99
static func exp_to_next(level: int) -> int:return NEG_LEVEL_EXP if level < 0 else 80 + 20 * level
## Total experience from Lv.0 up to the start of `level`.
static func exp_for_level(level: int) -> int:return NEG_LEVEL_EXP * level if level < 0 else 80 * level + 10 * level * (level - 1)
static func level_for_exp(total_exp: int) -> int:
	if total_exp < 0:return floori(float(total_exp) / NEG_LEVEL_EXP)
	var level: int = 0
	while exp_for_level(level + 1) <= total_exp:level += 1
	return level
## Experience gained inside the current level.
static func exp_progress(total_exp: int) -> int:return total_exp - exp_for_level(level_for_exp(total_exp))
static func gold_for_exp(amount: int) -> int:return ceili(float(amount) / EXP_PER_GOLD)
## A pack costs PACK_COST_STEP more gold per level of the unit buying it.
const PACK_COST_STEP: int = 5
static func pack_cost(level: int = 0) -> int:return gold_for_exp(EXP_PACK) + PACK_COST_STEP * (1 if level < 0 else level)
## Packs needed to reach the next level; the excess stays as progress.
static func packs_to_level(total_exp: int) -> int:
	return ceili(float(exp_to_next(level_for_exp(total_exp)) - exp_progress(total_exp)) / EXP_PACK)

## 거짓된 평온 (아티팩트): one fewer.
static func sortie_limit(run: RunState) -> int:return maxi(1, SORTIE_BASE + run.sortie_level - ArtifactCatalog.sortie_penalty(run))
## Gold for the next sortie upgrade, or -1 when fully upgraded.
static func sortie_cost(run: RunState) -> int:return SORTIE_COSTS[run.sortie_level] if run.sortie_level < SORTIE_COSTS.size() else -1
static func roster_limit(run: RunState) -> int:return ROSTER_BASE + ROSTER_STEP * run.roster_level
static func roster_cost(run: RunState) -> int:return ROSTER_COSTS[run.roster_level] if run.roster_level < ROSTER_COSTS.size() else -1
static func recruit_odds(run: RunState) -> Dictionary:return RECRUIT_ODDS[clampi(run.odds_level, 0, RECRUIT_ODDS.size() - 1)]
static func odds_cost(run: RunState) -> int:return ODDS_COSTS[run.odds_level] if run.odds_level < ODDS_COSTS.size() else -1
## 모집 강화: puts `gold` in the gauge; each full gauge is the next level (the rest carries over,
## nothing is kept at the top). Returns the levels gained.
static func fill_odds(run: RunState, gold: int) -> int:
	var gained: int = 0;run.odds_progress += gold
	while odds_cost(run) >= 0 and run.odds_progress >= odds_cost(run):run.odds_progress -= odds_cost(run);run.odds_level += 1;gained += 1
	if odds_cost(run) < 0:run.odds_progress = 0
	return gained
