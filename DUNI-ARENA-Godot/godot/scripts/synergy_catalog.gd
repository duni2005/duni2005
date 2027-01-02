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
##   &"cursed"— 아군 damage grows with the player's missing HP (`per_hp`); 금단의 장비 (`gear`).
##   &"pressure" — 아군 damage over time (`dot`) and critical damage (`crit_damage`).
##   &"squad" — 아군 ultimate charge and critical chance; 일제사격 on an ally's ultimate.
##   &"monster" — its units +`per_wait` damage per guild unit left waiting; 아군 area damage.
##   &"resolve" — 아군 max HP (`ally` / `own`); a won battle gives every unit in it `exp` EXP.
##   &"luck"  — 아군 행운 (`ally` / `own`); every enemy killed pays `kill_gold` more; a won battle pays a token per LUCK_GOLD held.
##   &"focus" — 아군 ultimate charge (`ally` / `own`).
##   &"endure"— 아군 defense (`ally` / `own`, flat).
##   &"swift" — 아군 attack speed (`ally` / `own`).
##   &"none"  — no battle effect yet.
##   &"main"  — 메인 시너지: its own units' attack (`attack`) and its special effect (by key).
##   &"crit"  — 아군 critical chance (`crit`).
##   &"area"  — 아군 area damage (`area`).
##   &"element" — 아군 element hits (UnitStatTable.ELEMENTS): `ally` / `own`.
## kind: &"main" (메인 — a build's core: attack and a special effect, 2/4/7) or sub (서브 — one stat).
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
const MIGHT: StringName = &"might"
const PRESSURE: StringName = &"pressure"
const SQUAD: StringName = &"squad"
const FROST: StringName = &"frost"
const MONSTER: StringName = &"monster"
const ULTIMATE: StringName = &"ultimate"
const GUARD: StringName = &"guard"
const SIGHTLINE: StringName = &"sightline"
const RESOLVE: StringName = &"resolve"
const MARKSMAN: StringName = &"marksman"
const SPARK: StringName = &"spark"
const LUCK: StringName = &"luck"
const FOCUS: StringName = &"focus"
const ENDURE: StringName = &"endure"
const SWIFT: StringName = &"swift"
const RED: StringName = &"red"
const RUIN: StringName = &"ruin"
const SINGULARITY: StringName = &"singularity"
const COMMANDER: StringName = &"commander"
const VITALITY: StringName = &"vitality"
const FLASH: StringName = &"flash"
const ARCHER: StringName = &"archer"
const ARCANE: StringName = &"arcane"
const PRECISION: StringName = &"precision"
const TEMPEST: StringName = &"tempest"
const EXECUTOR: StringName = &"executor"
const BLADE: StringName = &"blade"
const DARKNESS: StringName = &"darkness"
const DESTROY: StringName = &"destroy"
const RESONANCE: StringName = &"resonance"
const WATCHER: StringName = &"watcher"
const ECHO: StringName = &"echo_main"
const FLARE: StringName = &"flare"
const RULER: StringName = &"ruler"
## 0.116.155: 동료 (effect to come).
const COMPANION: StringName = &"companion"
## 메인 시너지: its own units' attack at each step.
const MAIN_ATTACK = [.30, .50, 1.50]
const MAIN_STEPS = [2, 4, 7]
## 특수부대 일제사격 / 사수 보조사격: each shot deals this share of the shooter's basic damage.
const VOLLEY_SHARE: float = .25
const SUPPORT_SHARE: float = .40
## 사수 보조사격 at each step: [attack speed % per extra shot group, shots per group]; at most
## SUPPORT_MAX shots.
const SUPPORT_RULE = [[15, 1], [10, 1], [7, 1]]
const SUPPORT_MAX: int = 10

const TIERED_ALLY = [.15, .35, 1.3]
const TIERED_OWN = [.22, .55, 2.0]
## 장비: attack per worn item at each step — [일반·희귀, 영웅·전설, 고대, extra for an enhanced item].
const GEAR_PER_ITEM = [[.015, .03, .06, .015], [.03, .06, .10, .015], [.07, .15, .22, .03]]
## 행운: a won battle gives one token for every LUCK_GOLD gold held.
const LUCK_GOLD: int = 2500
## 타오르는 힘 연쇄발화: a fire kill sends fire to this many nearest enemies (per step) within
## CHAIN_RANGE, for CHAIN_SHARE of the killer's basic damage and CHAIN_BURN 화상 stacks.
const CHAIN_TARGETS = [1, 3, 6]
const CHAIN_RANGE: float = 240
const CHAIN_SHARE: float = .45
const CHAIN_BURN: int = 1

const DEFS = {
	GLADIATOR: {"name": "용병단", "glyph": "용", "color": Color("e8a860"), "kind": &"main", "units": [0, 10, 14, 40, 56, 70, 75], "steps": [2, 4, 7, 10], "effect": &"main", "attack": [.25, .50, .95, 1.90],
		"king_hp": [1.4, 1.8, 2.6, 3.4], "king_attack": [1.4, 1.8, 2.75, 3.75], "king_hold": [18.0, 17.0, 14.0, 10.0],
		"text": "용병단 유닛의 공격력이 증가합니다.\n검의 왕: 배치 영역 오른쪽 끝 가운데 자리에 놓은 유닛이 검의 왕이 됩니다. HP와 공격력이 크게 오르는 대신, 전투가 시작되면 18초 동안 멈춰 있다가 움직입니다(단계가 오를수록 짧아집니다)(재도전한 전투에서는 다시 생기지 않습니다).", "later": ""},
	WILD: {"name": "야생", "glyph": "야", "color": Color("7fd36b"), "kind": &"main", "units": [11, 24, 33, 36, 66, 86], "steps": MAIN_STEPS, "effect": &"main", "attack": MAIN_ATTACK, "beasts": [1, 2, 3],
		"text": "야생 유닛의 공격력이 증가합니다.\n야생의 신수: 전투마다 '야생의 신수'가 참전합니다(출정 칸 제외). 4단계에서 매우 강해지고 7단계에서 엄청나게 강해집니다. 신수는 출전한 야생 유닛마다 소환수 피해 · 소환수 HP의 20%를 받습니다.", "later": ""},
	BLAZE: {"name": "타오르는 힘", "glyph": "화", "color": Color("ff7a3d"), "units": [32, 40, 55, 65, 84], "steps": [2, 4, 6], "effect": &"tag", "tag": &"fire", "ally": [.18, .38, 1.2], "own": [.25, .55, 1.6], "chain": CHAIN_TARGETS,
		"text": "화염 유닛. 아군이 화염 속성 피해 증가를 얻습니다. 타오르는 힘 유닛은 더 많이 얻습니다.\n연쇄발화: 화염 피해로 적을 처치하면 가까운 적에게 화염 피해와 화상을 줍니다.", "later": ""},
	CHRISTMAS: {"name": "크리스마스", "glyph": "성", "color": Color("ff5a6e"), "units": [41, 42, 50, 53], "steps": [2, 4], "effect": &"gift",
		"text": "크리스마스 유닛. 전투가 끝날 때마다(승리 · 패배 · 후퇴) 무작위 선물을 받습니다: 골드 · 토큰 · 아이템 · 전략카드 · 생존 유닛 회복.", "later": ""},
	LIGHT: {"name": "환상", "glyph": "환", "color": Color("ffb8d6"), "kind": &"main", "units": [5, 28, 42, 60, 71, 90], "steps": MAIN_STEPS, "effect": &"main", "attack": [.30, .50, 1.20],
		"comet_per": [20, 15, 10], "comet_radius": [165.0, 215.0, 275.0], "comet_share": [3.5, 5.5, 9.0],
		"text": "환상 유닛의 공격력이 증가합니다.\n찬란한 혜성: 터닝포인트가 끝나면 적 근처 무작위 위치에 거대한 빛의 혜성이 떨어져 큰 피해를 줍니다. 혜성에 맞은 적 1명당 신성 1을 얻습니다(혜성 하나당 최대 4, 대전에서는 2배). 혜성은 1개에 신성 20마다 1개씩 더 떨어집니다.", "later": ""},
	GEAR: {"name": "장비", "glyph": "장", "color": Color("b9c4d6"), "units": [13, 26, 30, 43, 60], "steps": [2, 4, 6], "effect": &"gear",
		"text": "도구형 유닛. 출전 유닛이 장착한 아이템이 많을수록 아군의 공격력이 증가합니다.", "later": ""},
	FORBIDDEN: {"name": "금단의 기술", "glyph": "금", "color": Color("ff4a55"), "kind": &"main", "units": [25, 38, 45, 53, 67, 88], "steps": MAIN_STEPS, "effect": &"main", "attack": MAIN_ATTACK, "per_hp": [.004, .01, .05], "gear": [1, 3, 4],
		"text": "금단의 기술 유닛의 공격력이 증가합니다. 플레이어 HP가 적을수록 아군의 피해가 증가합니다.\n금단의 장비: 런마다 정해진 순서로 특수 등급 장비를 얻습니다. 시너지가 꺼지면 장비가 사라지고, 다시 켜지면 장착했던 유닛에게 돌아갑니다(칸이 꽉 차면 인벤토리로).", "later": ""},
	MIST: {"name": "녹빛 안개", "glyph": "독", "color": Color("8fd14f"), "units": [24, 35, 38, 52, 74], "steps": [2, 4, 7], "effect": &"tag", "tag": &"poison", "ally": TIERED_ALLY, "own": TIERED_OWN,
		"text": "맹독 유닛. 아군이 맹독 속성 피해량을 얻습니다. 녹빛 안개 유닛은 더 많이 얻습니다.", "later": ""},
	BOOM: {"name": "폭발!", "glyph": "폭", "color": Color("ffb347"), "units": [13, 68, 69, 75], "steps": [2, 3, 5], "effect": &"tag", "tag": &"explosion", "ally": TIERED_ALLY, "own": TIERED_OWN,
		"bombs": [1, 2, 4], "bomb_radius": [100, 130, 170], "bomb_damage": [45, 75, 130],
		"text": "폭발 피해 유닛. 아군이 폭발 피해량을 얻습니다. 폭발! 유닛은 더 많이 얻습니다.\n폭탄 투하!!: 아군이 일정 체력(참전 유닛 최대 HP 합의 12%)을 잃을 때마다 맵 무작위 위치에 폭탄을 떨어뜨립니다. 적에게만 피해를 줍니다.", "later": ""},
	CITY: {"name": "도시의 영웅", "glyph": "도", "color": Color("6ab8ff"), "kind": &"main", "units": [8, 9, 17, 27, 29, 51], "steps": MAIN_STEPS, "effect": &"main", "attack": [.25, .40, 1.00], "extra": [0, 1, 2], "extra_pvp": [0, 2, 4],
		"text": "도시의 영웅 유닛의 공격력이 증가합니다.\n시민들의 응원: 참전하지 않고 살아 있는 유닛 1명당 도시의 영웅 유닛의 공격력 +2%.\n일당: 전투가 끝나면 결과에 따라 일당을 얻습니다. 다음 층에 들어갈 때(대전: 짝수 라운드 시작 때) 청산하면 일당만큼 보상을 받고(대전: 골드 · 토큰 2배) 피로가 사라집니다. 유지하면 도시의 영웅 유닛이 피로 1을 얻고(피로 1당 받는 피해 +3%, 대전 +5%), 다른 생존 유닛이 등급에 따라 확률로 일당 1씩 더 줍니다(일반 · 고급 2% · 희귀 4% · 영웅 7% · 전설 15%).", "later": ""},
	STORM: {"name": "기류", "glyph": "류", "color": Color("9fe6d8"), "units": [1, 33, 70, 91], "steps": [2, 4, 7], "effect": &"tag", "tag": &"wind", "ally": [.22, .45, 1.5], "own": [.30, .65, 2.2],
		"text": "아군의 바람 속성 피해가 증가합니다. 기류 유닛은 더 많이 증가합니다.", "later": ""},
	JET: {"name": "신앙", "glyph": "신", "color": Color("b9a8ff"), "kind": &"main", "units": [16, 19, 37, 50, 55, 95], "steps": [3, 5, 8], "effect": &"main", "attack": [.30, .50, 1.20], "apostle": [1.0, 1.8, 3.5],
		"text": "신앙 유닛의 공격력이 증가합니다.\n재물: 전투 시작 시 마법진 위의 유닛 1명이 소멸하고(사망하며 길드에서 사라짐) 재물을 얻습니다(일반 1 · 고급 2 · 희귀 3 · 영웅 4 · 전설 5, 대전 3배).\n부름: 신앙 유닛이 3명 쓰러지면 맵 중앙에 검붉은 기운이 모여 사도가 나타납니다. 그동안은 남은 유닛이 없어도 전투가 끝나지 않습니다.", "later": ""},
	MAGIC: {"name": "학회", "glyph": "학", "color": Color("8f8cff"), "kind": &"main", "units": [2, 20, 21, 31, 57, 84], "steps": MAIN_STEPS, "effect": &"main", "attack": MAIN_ATTACK, "tokens_win": [5, 10, 30], "tokens_loss": [12, 18, 60],
		"text": "학회 유닛의 공격력이 증가합니다.\n마법 토큰: 학회를 켠 전투가 끝나면 마법 토큰을 얻고(승리보다 패배에 더 많이, 대전에서는 2배) 마법 토큰 상점이 열립니다(학회 스탯 강화 · 무작위 상품 · 학회 유닛 영입 · 상점 강화).", "later": ""},
	MIGHT: {"name": "무력", "glyph": "무", "color": Color("e0703c"), "units": [0, 7, 9, 12], "steps": [2, 4, 6], "effect": &"tag", "tag": &"physical", "ally": [.22, .45, 1.3], "own": [.30, .70, 2.1],
		"text": "물리 유닛. 아군의 물리 피해가 증가합니다. 무력 유닛은 더 많이 증가합니다.", "later": ""},
	PRESSURE: {"name": "압박", "glyph": "압", "color": Color("d46a8f"), "units": [22, 45, 95], "steps": [2, 3, 5], "effect": &"pressure", "dot": [.12, .22, .45],
		"text": "아군이 지속 피해량을 얻습니다.", "later": ""},
	SQUAD: {"name": "특수부대", "glyph": "특", "color": Color("8fae5a"), "kind": &"main", "units": [6, 7, 15, 18, 23, 32, 59], "steps": [2, 4, 6, 8], "effect": &"main", "attack": [.25, .50, .85, 1.55], "volley": [1, 1, 2, 4],
		"text": "특수부대 유닛의 공격력이 증가합니다.\n일제사격: 아군이 궁극기를 쓰면 특수부대 유닛이 무작위 적에게 사격합니다.", "later": ""},
	FROST: {"name": "서리", "glyph": "빙", "color": Color("9fdcff"), "units": [11, 31, 41, 51], "steps": [2, 4, 7], "effect": &"tag", "tag": &"ice", "ally": TIERED_ALLY, "own": TIERED_OWN,
		"text": "얼음 속성 유닛. 아군이 얼음 속성 피해량을 얻습니다. 서리 유닛은 더 많이 얻습니다.", "later": ""},
	MONSTER: {"name": "몬스터", "glyph": "몬", "color": Color("c98a4a"), "kind": &"main", "units": [12, 35, 39, 41, 69, 85, 97], "steps": [2, 4, 7, 10], "effect": &"main", "attack": [.15, .35, .80, 1.55], "lost": [.0015, .003, .006, .0125], "leap": [1.0, 1.6, 2.6, 4.0], "leap_stun": [.5, .8, 1.5, 3.0],
		"text": "몬스터 유닛의 공격력이 증가합니다.\n무시무시한 괴물: 몬스터 유닛이 적을 처치할 때마다 몸집이 아주 조금 커지고 최대 HP 10이 영구히 오릅니다. 잃은 HP 2%마다 공격력이 오릅니다.\n괴수 도약: 전투 시작 시(후퇴했던 전투 제외)와 터닝포인트가 끝날 때마다 몬스터 유닛이 가까운 적에게 도약해 범위 피해를 주고 기절시킵니다.", "later": ""},
	WATCHER: {"name": "감시자", "glyph": "감", "color": Color("dfe6f2"), "kind": &"main", "units": [4, 17, 38, 89, 98, 100], "steps": MAIN_STEPS, "effect": &"main", "attack": MAIN_ATTACK, "towers": [1, 2, 5],
		"text": "감시자 유닛의 공격력이 증가합니다.\n백색 눈: 감시탑 유닛을 얻습니다. 감시탑은 출정 인원과 길드 인원을 차지하지 않고, 감시자가 켜진 배치 화면에서만 배치할 수 있습니다(단계가 내려가면 넘치는 감시탑은 배치가 취소됩니다). 레벨업과 아이템 장착은 되고 승급은 안 됩니다.\n앞열(배치 영역 오른쪽 절반): 최대 HP +50%. 가장 가까운 적에게 계속 광선을 쏴 지속 피해를 주고 방어력을 40% 낮춥니다.\n후열(왼쪽 절반): 공격력 +20%. 가장 먼 적에게 포탄을 쏘고, 맞은 적의 공격속도를 5초 동안 40% 낮춥니다.", "later": ""},
	ECHO: {"name": "메아리", "glyph": "메", "color": Color("8ad6c8"), "kind": &"main", "units": [14, 37, 64, 79, 91, 96, 101], "steps": [2, 4, 7, 10], "effect": &"main", "attack": [.15, .35, .80, 1.55], "echoes": [1, 2, 3, 5],
		"text": "메아리 유닛의 공격력이 증가합니다.\n울림: 궁극기를 시전하면 준비 동작 없이 궁극기를 추가로 시전합니다. 추가 시전한 궁극기는 피해량이 20% 감소하고, 그 피해로는 궁극기 게이지가 충전되지 않습니다.", "later": ""},
	RULER: {"name": "꿈의 파편", "glyph": "꿈", "color": Color("9c7bff"), "kind": &"main", "units": [25, 66, 92, 93, 102, 104], "steps": MAIN_STEPS, "effect": &"main", "attack": MAIN_ATTACK, "souls": [2, 4, 6], "soul_time": [10, 15, 25],
		"text": "꿈의 파편 유닛의 공격력이 증가합니다.\n이끌린 영혼: 쓰러진 적이 잠시 뒤 신자가 되어 아군으로 되살아납니다(전투마다 정해진 횟수까지). 신자는 살아 있을 때의 능력치와 아이템을 그대로 쓰고 궁극기도 씁니다. 유지 시간이 지나면 사라집니다.", "later": ""},
	COMPANION: {"name": "동료", "glyph": "동", "color": Color("ffa8c8"), "units": [93, 96, 97, 98], "steps": [2, 4, 6], "effect": &"none",
		"text": "효과 준비 중입니다.", "later": ""},
	FLARE: {"name": "산화", "glyph": "산", "color": Color("ff7a4a"), "units": [13, 19, 28], "steps": [2, 3], "effect": &"flare", "stat": [10, 15], "blast": [1.0, 1.1], "radius": [190, 260],
		"text": "화려한 퇴장!: 산화 유닛이 쓰러져도 줄어드는 플레이어 HP가 80% 적습니다.\n산화 유닛이 쓰러지면 적이 가장 많은 쪽으로 뛰어든 뒤, 1.5초 뒤 크게 폭발합니다.\n폭발: 주변 적에게 고정 피해 40 + 물리 피해 50% + 마법 피해 45%, 추가로 적 최대 HP 15%의 물리 피해. 모든 아군의 궁극기 게이지 +10.", "later": ""},
	RESOLVE: {"name": "강인한 결의", "glyph": "결", "color": Color("e0c27a"), "units": [4, 16, 27, 57], "steps": [2, 3, 4, 5], "effect": &"resolve", "ally": [.25, .35, .60, 1.4], "own": [.35, .45, .80, 1.9], "exp": [30, 50, 80, 130],
		"text": "탱커 유닛. 아군의 최대 HP가 증가합니다. 강인한 결의 유닛은 더 많이 증가합니다.\n열정: 전투에서 이기면 참전한 모든 유닛(사망 포함)이 경험치를 얻습니다.", "later": ""},
	MARKSMAN: {"name": "사냥꾼", "glyph": "냥", "color": Color("d8b070"), "kind": &"main", "units": [1, 26, 34, 44, 54, 72], "steps": MAIN_STEPS, "effect": &"main", "attack": [.25, .45, 1.00], "support": SUPPORT_RULE, "suppress": [2.0, 4.0, 8.0],
		"text": "사냥꾼 유닛의 공격력이 증가합니다.\n보조사격: 사냥꾼 유닛이 기본공격 4번마다 강력한 황금 탄환을 쏩니다(1발 + 공격속도에 비례해 더).\n제압: 전투 시작 시 가장 강한 적을 기절시킵니다(후퇴했던 전투 제외).", "later": ""},
	SPARK: {"name": "짜릿한 힘", "glyph": "전", "color": Color("ffe94a"), "units": [15, 20, 56, 69], "steps": [2, 4, 7], "effect": &"tag", "tag": &"lightning", "ally": TIERED_ALLY, "own": TIERED_OWN,
		"text": "번개 속성 유닛. 아군이 번개 속성 피해량을 얻습니다. 짜릿한 힘 유닛은 더 많이 얻습니다.", "later": ""},
	LUCK: {"name": "행운", "glyph": "운", "color": Color("3ee08f"), "units": [8, 42, 44, 86], "steps": [2, 3, 5, 7], "effect": &"luck", "ally": [.08, .14, .30, .80], "own": [.12, .18, .45, 1.2], "kill_gold": [30, 100, 250, 550],
		"text": "모든 아군의 행운이 증가합니다. 행운 유닛은 더 많이 증가합니다.\n적을 처치할 때마다 얻는 골드가 증가합니다.\n전투에서 이기면 보유 골드 2500당 토큰 1개를 받습니다.", "later": ""},
	FOCUS: {"name": "집중", "glyph": "집", "color": Color("ff8fc8"), "units": [17, 27, 36, 70], "steps": [2, 4, 6], "effect": &"focus", "ally": [.15, .35, 1.1], "own": [.22, .50, 1.5],
		"text": "모든 아군의 궁극기 충전 효율이 증가합니다. 집중 유닛은 더 많이 증가합니다.", "later": ""},
	ULTIMATE: {"name": "궁극의 힘", "glyph": "궁", "color": Color("b07cff"), "units": [20, 98, 100], "steps": [2, 4, 6], "effect": &"tag", "tag": &"ultimate", "ally": TIERED_ALLY, "own": TIERED_OWN,
		"text": "모든 아군의 궁극기 피해가 증가합니다. 궁극의 힘 유닛은 더 많이 증가합니다.", "later": ""},
	GUARD: {"name": "수호", "glyph": "수", "color": Color("ffe08a"), "units": [55, 99, 104], "steps": [2, 4, 6], "effect": &"guard", "ally": [50, 90, 190], "own": [70, 130, 290], "holy": [.05, .10, .30],
		"text": "모든 아군이 전투 시작 시(후퇴했던 전투 제외)와 터닝포인트가 끝날 때마다 5초 동안 보호막을 얻습니다. 수호 유닛은 더 많이 얻습니다.\n신성한 수호: 보호막이 있는 아군은 공격력이 증가합니다.", "later": ""},
	SIGHTLINE: {"name": "사선 장악", "glyph": "사", "color": Color("9ad0ff"), "units": [18, 101], "steps": [2, 4, 6], "effect": &"sightline", "ally": [15, 40, 130], "own": [20, 55, 180],
		"text": "모든 아군의 사거리가 증가합니다(근거리 유닛은 절반). 사선 장악 유닛은 더 많이 증가합니다.\n저격수: 아군의 공격은 먼 적일수록 피해가 증가합니다(거리 100부터 늘어 500에서 최대 30%).", "later": ""},
	ENDURE: {"name": "인내", "glyph": "인", "color": Color("4fc3b0"), "units": [10, 29, 90, 96], "steps": [2, 4, 6], "effect": &"endure", "ally": [25, 50, 120], "own": [35, 70, 160],
		"text": "모든 아군의 방어력이 증가합니다. 인내 유닛은 더 많이 증가합니다.", "later": ""},
	SWIFT: {"name": "신속", "glyph": "속", "color": Color("7ae0ff"), "units": [43, 44, 59, 84, 85], "steps": [2, 4, 7], "effect": &"swift", "ally": [.20, .45, 1.5], "own": [.28, .60, 2.0],
		"text": "모든 아군의 공격속도가 증가합니다. 신속 유닛은 더 많이 증가합니다.", "later": ""},
	RED: {"name": "붉은 힘", "glyph": "혈", "color": Color("d23a4a"), "units": [19, 53, 54, 85, 100], "steps": [2, 4, 7], "effect": &"tag", "tag": &"bleed", "ally": TIERED_ALLY, "own": TIERED_OWN,
		"text": "모든 아군의 출혈 속성 피해가 증가합니다. 붉은 힘 유닛은 더 많이 증가합니다.", "later": ""},
	RUIN: {"name": "파멸자", "glyph": "멸", "color": Color("b05acf"), "kind": &"main", "units": [3, 52, 61, 63, 64, 87], "steps": MAIN_STEPS, "effect": &"main", "attack": MAIN_ATTACK,
		"text": "파멸자 유닛의 공격력이 증가합니다.\n파멸: 파멸자 유닛은 4초마다 가까운 적 위치에 파멸의 손을 소환해 피해를 줍니다(시전한 유닛의 스탯 비례). 물리 피해 45당 1회 더 발동합니다.", "later": ""},
	SINGULARITY: {"name": "특이점", "glyph": "점", "color": Color("6f4bd8"), "kind": &"main", "units": [15, 22, 30, 43, 68, 74, 99], "steps": [2, 4, 7, 10], "effect": &"main", "attack": [.15, .35, .80, 1.55], "hole": [.15, .18, .28, .50],
		"text": "특이점 유닛의 공격력이 증가합니다.\n사건의 지평선: 전투 시작 시 맵 중앙에 블랙홀이 생겨 적을 향해 느리게 떠돌며 범위 안의 적에게 지속 피해를 줍니다(특이점 유닛 스탯의 15%씩). 범위 안의 HP 8% 이하 적은 처형합니다. 블랙홀에 피해를 받은 적이 3초 안에 쓰러지거나 블랙홀이 적을 처형할 때마다 블랙홀이 영구히 커지고 피해가 0.3% 증가합니다(대전 1%).", "later": ""},
	COMMANDER: {"name": "지휘자", "glyph": "휘", "color": Color("e6b85c"), "units": [61, 72, 79, 102], "steps": [2, 4, 7], "effect": &"summon", "ally": [.25, .55, 1.4], "own": [.35, .75, 2.0],
		"text": "모든 아군의 소환수 피해와 소환수 HP가 증가합니다. 지휘자 유닛은 더 많이 증가합니다.", "later": ""},
	VITALITY: {"name": "활력", "glyph": "활", "color": Color("a8e88a"), "units": [5, 67, 91, 97], "steps": [2, 4, 6], "effect": &"heal", "ally": [.25, .55, 1.2], "own": [.35, .75, 1.6],
		"text": "아군이 받는 보호막 및 회복량이 증가합니다. 활력 유닛은 더 많이 증가합니다.", "later": ""},
	FLASH: {"name": "섬광", "glyph": "섬", "color": Color("fff0a8"), "units": [16, 28, 95], "steps": [2, 4, 7], "effect": &"tag", "tag": &"light", "ally": TIERED_ALLY, "own": TIERED_OWN,
		"text": "아군이 빛 속성 피해 증가를 얻습니다. 섬광 유닛은 더 많이 얻습니다.", "later": ""},
	ARCHER: {"name": "사수", "glyph": "사", "color": Color("e8c890"), "units": [23, 34, 71, 87], "steps": [2, 4, 7], "effect": &"tag", "tag": &"projectile", "ally": TIERED_ALLY, "own": TIERED_OWN,
		"text": "아군이 투사체 피해량을 얻습니다. 사수 유닛은 더 많이 얻습니다.", "later": ""},
	ARCANE: {"name": "비전", "glyph": "비", "color": Color("a9a6ff"), "units": [25, 57, 74, 89], "steps": [2, 4, 7], "effect": &"tag", "tag": &"magic", "ally": TIERED_ALLY, "own": TIERED_OWN,
		"text": "아군의 마법 피해가 증가합니다. 비전 유닛은 더 많이 증가합니다.", "later": ""},
	PRECISION: {"name": "정밀", "glyph": "정", "color": Color("c98ae0"), "units": [26, 52, 93], "steps": [2, 4, 7], "effect": &"tag", "tag": &"targeting", "ally": [.22, .45, 1.5], "own": [.30, .65, 2.2],
		"text": "아군의 타겟팅 피해가 증가합니다. 정밀 유닛은 더 많이 증가합니다.", "later": ""},
	TEMPEST: {"name": "폭풍", "glyph": "풍", "color": Color("8f74e8"), "units": [2, 22, 63, 66], "steps": [2, 4, 7], "effect": &"tag", "tag": &"vortex", "ally": [.22, .45, 1.5], "own": [.30, .65, 2.2],
		"text": "아군의 소용돌이 피해가 증가합니다. 폭풍 유닛은 더 많이 증가합니다.", "later": ""},
	EXECUTOR: {"name": "집행자", "glyph": "행", "color": Color("a8c070"), "units": [3, 6, 71, 72], "steps": [2, 4, 7], "effect": &"crit", "crit": [.08, .15, .40], "crit_damage": [.15, .35, .90],
		"text": "아군의 치명타 확률과 치명타 피해량이 증가합니다.", "later": ""},
	BLADE: {"name": "검술", "glyph": "검", "color": Color("f0b878"), "units": [14, 60, 64], "steps": [2, 4, 7], "effect": &"tag", "tag": &"melee", "ally": [.22, .45, 1.5], "own": [.30, .65, 2.2],
		"text": "아군이 근접공격 피해량을 얻습니다. 검술 유닛은 더 많이 얻습니다.", "later": ""},
	DARKNESS: {"name": "암흑", "glyph": "암", "color": Color("9f8ae0"), "units": [37, 61], "steps": [2, 3, 4], "effect": &"tag", "tag": &"dark", "ally": [.20, .35, .60], "own": [.30, .50, .90],
		"text": "아군이 어둠 속성 피해 증가를 얻습니다. 암흑 유닛은 더 많이 얻습니다.", "later": ""},
	DESTROY: {"name": "파괴", "glyph": "괴", "color": Color("d89a5a"), "units": [18, 33, 39, 79], "steps": [2, 4, 7], "effect": &"area", "area": [.15, .45, 1.2],
		"text": "아군의 범위 피해가 증가합니다.", "later": ""},
	RESONANCE: {"name": "원소공명", "glyph": "원", "color": Color("7fe0d0"), "units": [21, 65, 88, 92], "steps": [2, 4, 7], "effect": &"element", "ally": [.20, .45, 1.1], "own": [.30, .65, 1.5],
		"text": "아군의 속성 피해(화염 · 얼음 · 번개 · 바람 · 맹독 · 빛 · 어둠 · 출혈)가 증가합니다. 원소공명 유닛은 더 많이 증가합니다.", "later": ""},
}
## Sheet and tracker order: the 메인 시너지 first.
const ORDER = [GLADIATOR, WILD, LIGHT, MARKSMAN, MAGIC, CITY, FORBIDDEN, RUIN, SINGULARITY, SQUAD, JET, MONSTER, WATCHER, ECHO, RULER, BLADE, COMPANION, FLARE, VITALITY, FLASH, ARCHER, ARCANE, PRECISION, TEMPEST, EXECUTOR, DARKNESS, DESTROY, STORM, RESONANCE, BLAZE, CHRISTMAS, GEAR, MIST, BOOM, MIGHT, PRESSURE, FROST, RESOLVE, SPARK, LUCK, FOCUS, ULTIMATE, GUARD, SIGHTLINE, ENDURE, SWIFT, RED, COMMANDER]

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
static func is_main(key: StringName) -> bool:return DEFS.has(key) and DEFS[key].get("kind", &"sub") == &"main"

## Synergy → how many of `types` (one entry per deployed unit) have it.
static func counts(types: Array, extra: Dictionary = {}) -> Dictionary:
	var out: Dictionary = extra.duplicate();var seen: Dictionary = {}
	for type in types:
		# The same unit counts once (copies do not stack).
		if seen.has(int(type)):continue
		seen[int(type)] = true
		for key in of(int(type)):out[key] = int(out.get(key, 0)) + 1
	return out
## Steps reached with `count` units (0: not active).
static func tier(key: StringName, count: int) -> int:
	var reached: int = 0
	for need in steps(key):
		if count >= int(need):reached += 1
	return reached
## Every synergy among `types`: [{key, count, tier}], highest step first, then by count.
static func summary(types: Array, extra: Dictionary = {}) -> Array:
	var rows: Array = []
	var c: Dictionary = counts(types, extra)
	for key in c:rows.append({"key": key, "count": int(c[key]), "tier": tier(key, int(c[key]))})
	# Highest step first, then the most units.
	rows.sort_custom(func(a, b):return [-a.tier, -a.count, ORDER.find(a.key)] < [-b.tier, -b.count, ORDER.find(b.key)])
	return rows

## One step's effect as text ("아군 10% / 검투사 15%", "일반·희귀 아이템당 +1% ...").
static func step_text(key: StringName, step: int) -> String:
	if not DEFS.has(key) or step <= 0:return ""
	var d: Dictionary = DEFS[key];var i: int = step - 1
	match d.effect:
		&"main":
			var text: String = "%s 공격력 +%d%%" % [d.name, roundi(d.attack[i] * 100)]
			if d.has("king_hp"):text += " · 검의 왕 HP ×%s · 공격 ×%s · %d초 뒤 출격" % [str(d.king_hp[i]), str(d.king_attack[i]), int(d.king_hold[i])]
			if d.has("beasts") and int(d.beasts[i]) > 1:text += " · 신수 %d마리" % int(d.beasts[i])
			if d.has("support"):text += " · 보조사격 1발 + 공격속도 %d%%당 +%d발" % [int(d.support[i][0]), int(d.support[i][1])]
			if d.has("suppress"):text += " · 제압 %d초" % int(d.suppress[i])
			if d.has("tokens_win"):text += " · 마법 토큰 승리 %d / 패배 %d" % [int(d.tokens_win[i]), int(d.tokens_loss[i])]
			if d.has("win"):text += " · 승리 시 월급 +%d · 미니보스 · 보스전 +%d" % [int(d.win[i]), int(d.boss[i])]
			if d.has("per_hp"):text += " · 잃은 플레이어 HP 1당 피해 +%s%% · 금단의 장비 %d개" % [ItemCatalog._num(float(d.per_hp[i]) * 100), int(d.gear[i])]
			if d.has("comet_per"):text += " · 혜성 범위 %d · 피해 ×%s · 신성 %d당 혜성 +1" % [int(d.comet_radius[i]), str(d.comet_share[i]), int(d.comet_per[i])]
			if d.has("volley"):text += " · 일제사격 %d발" % int(d.volley[i])
			if d.has("apostle") and i > 0:text += " · 사도 스탯 ×%s" % str(d.apostle[i])
			if d.has("towers"):text += " · 감시탑 %d개" % int(d.towers[i])
			if d.has("echoes"):text += " · 궁극기 %d회 추가 시전" % int(d.echoes[i])
			if d.has("souls"):text += " · 이끌린 영혼 %d회 · 신자 %d초" % [int(d.souls[i]), int(d.soul_time[i])]
			if d.has("extra") and i > 0:text += " · 일당 +%d씩 더, 처치 일당 (대전 +%d)" % [int(d.extra[i]), int(d.extra_pvp[i])]
			if d.has("hole") and i > 0:text += " · 블랙홀 스탯 %d%%" % roundi(float(d.hole[i]) * 100)
			if d.has("leap"):text += " · 잃은 HP 2%%당 공격력 +%s%% · 괴수 도약 기절 %s초" % [ItemCatalog._num(float(d.lost[i]) * 200), ItemCatalog._num(float(d.leap_stun[i]))]
			return text
		&"tag":
			# 정수 스텟: tag / element points (1% = 1), physical / magic damage per REF_DAMAGE.
			var what: String = UnitStatTable.KIND_NAMES[d.tag] + " 피해" if UnitStatTable.KIND_NAMES.has(d.tag) else "궁극기 피해" if d.tag == UnitStatTable.ULTIMATE_STAT else UnitStatTable.TAG_NAMES.get(d.tag, "피해")
			var scale: float = UnitStatTable.REF_DAMAGE if d.tag in [&"magic", &"physical"] else 100.0
			var text: String = "%s +%d / %s +%d" % [what, roundi(d.ally[i] * scale), d.name, roundi(d.own[i] * scale)]
			if d.has("chain"):text += " · 연쇄발화 %d명" % int(d.chain[i])
			if d.has("bombs"):text += " · 폭탄 %d개 (범위 %d · 피해 %d)" % [int(d.bombs[i]), int(d.bomb_radius[i]), int(d.bomb_damage[i])]
			return text
		&"element":return "모든 속성 +%d / %s +%d" % [roundi(d.ally[i] * 100), d.name, roundi(d.own[i] * 100)]
		&"crit":return "치명타 확률 +%d%% · 치명타 피해량 +%d%%" % [roundi(d.crit[i] * 100), roundi(d.crit_damage[i] * 100)]
		&"area":return "범위 +%d" % roundi(d.area[i] * 100)
		&"pressure":return "지속 +%d" % roundi(d.dot[i] * 100)
		&"resolve":return "최대 HP +%d%% / %s +%d%% · 승리 시 경험치 +%d" % [roundi(d.ally[i] * 100), d.name, roundi(d.own[i] * 100), int(d.exp[i])]
		&"heal":return "받는 보호막 및 회복량 +%d%% / %s +%d%%" % [roundi(d.ally[i] * 100), d.name, roundi(d.own[i] * 100)]
		&"gear":
			var g: Array = GEAR_PER_ITEM[i]
			return "아이템당 공격력 · 일반·희귀 +%d%% · 영웅·전설 +%d%% · 고대 +%d%% · 강화 +%d%%" % [roundi(g[0] * 100), roundi(g[1] * 100), roundi(g[2] * 100), roundi(g[3] * 100)]
		&"gift":return "전투 종료 선물" if i == 0 else "선물 강화: 골드 · 토큰 2배 · 아이템 한 등급 위 · 전략카드 2장 · 회복 2배"
		&"luck":return "행운 +%d%% / %s +%d%% · 적 처치당 골드 +%d" % [roundi(d.ally[i] * 100), d.name, roundi(d.own[i] * 100), int(d.kill_gold[i])]
		&"focus":return "궁극기 충전 +%d%% / %s +%d%%" % [roundi(d.ally[i] * 100), d.name, roundi(d.own[i] * 100)]
		&"summon":return "소환수 피해 · HP +%d%% / %s +%d%%" % [roundi(d.ally[i] * 100), d.name, roundi(d.own[i] * 100)]
		&"swift":return "공격속도 +%d%% / %s +%d%%" % [roundi(d.ally[i] * 100), d.name, roundi(d.own[i] * 100)]
		&"endure":return "방어력 +%d / %s +%d" % [int(d.ally[i]), d.name, int(d.own[i])]
		&"sightline":return "사거리 +%d / %s +%d (근거리 절반) · 저격수 최대 30%%" % [int(d.ally[i]), d.name, int(d.own[i])]
		&"guard":return "보호막 %d / %s 보호막 %d · 신성한 수호 공격력 +%d%%" % [int(d.ally[i]), d.name, int(d.own[i]), roundi(d.holy[i] * 100)]
		&"flare":
			var text: String = "%s 물리 · 마법 +%d" % [d.name, int(d.stat[i])]
			if float(d.blast[i]) > 1:text += " · 화려한 퇴장 피해 +%d%% · 범위 +%d%%" % [roundi((float(d.blast[i]) - 1) * 100), roundi((float(d.radius[i]) / float(d.radius[0]) - 1) * 100)]
			return text
	return "준비 중"

## Battle start: the player's side (guild members) gets its active synergies; `guild` (when the
## battle has one) gives the items worn and the player's HP. The effects last this battle only.
## Off: no synergy takes part (balance comparisons, like UnitBalance.enabled).
static var enabled: bool = true
static func apply(battle, guild: GuildManager = null) -> void:
	if not enabled:return
	var team_units: Dictionary = {}
	# The player's guild units; in a custom battle every team's own units (each team its synergies).
	for u in battle.units:
		if u.alive and (not u.source_member_id.is_empty() or battle.custom_mode) and not u.data.type_id in CharacterCatalog.SUMMON_TYPES:
			if not team_units.has(u.team):team_units[u.team] = []
			team_units[u.team].append(u)
	# Each side's guild: the player's (team 0), and in 멀티 대전 the other player's too.
	var guilds: Dictionary = {0: guild}
	if "synergy_guilds" in battle:guilds.merge(battle.synergy_guilds, true)
	# The 마법 토큰 상점 closes when the next battle starts.
	for g in guilds.values():
		if g != null and magic_shop(g.state).get("open", false):g.state.synergy_state["magic_shop"] = {}
	for team in team_units:
		var units: Array = team_units[team]
		var g: GuildManager = guilds.get(team, null)
		var rows: Array = summary(units.map(func(u):return u.data.type_id), trait_counts(g.state) if g != null else {})
		battle.synergies[team] = rows
		var active: Dictionary = {}
		for row in rows:
			if row.tier > 0:active[row.key] = row.tier
		battle.synergy_tiers[team] = active
		var first: bool = first_attempt(battle, g)
		if active.has(JET) and g != null and first:_offering(battle, units, g, team)
		# 강탈 (고블린): not in a retried room.
		if first:
			for u in units:
				if u.data.type_id == CharacterCatalog.GOBLIN:u.character_specific_state["gobRaidWait"] = SUPPRESS_DELAY
				# 강림 (찬 솔): not in a retried room either.
				if u.data.type_id == CharacterCatalog.CHANSOL:u.set_state("solStart", 1.0)
		if active.has(MARKSMAN) and first:battle.synergy_counts["suppress_%d" % team] = SUPPRESS_DELAY
		if active.has(MONSTER) and first:battle.synergy_counts["monster_start_%d" % team] = SUPPRESS_DELAY
		if active.has(GUARD) and first:battle.synergy_counts["guard_start_%d" % team] = SUPPRESS_DELAY
		if active.has(JET):battle.synergy_counts["offerings_%d" % team] = int(g.state.synergy_state.get("offerings", 0)) if g != null else 0
		if active.has(GLADIATOR) and g != null and first:_crown_king(battle, units, int(active[GLADIATOR]), team)
		if active.has(BOOM):
			var pool: float = 0
			for u in units:pool += u.max_hp
			battle.synergy_counts["boom_every_%d" % team] = pool * BOMB_EVERY
			var lv: float = 0
			for u in units:lv += maxf(0, u.combat_stats.level if u.combat_stats != null else 0)
			battle.synergy_counts["boom_level_%d" % team] = lv / maxf(1, units.size())
		# 아티팩트 (사파이어 원석, 저울) join the side's attack factor.
		battle.synergy_attack[team] = _team_attack(active, units, g) * ArtifactCatalog.attack_factor(g, units)
		# 메인 시너지: their own units hit harder.
		for key in active:
			if is_main(key):
				for u in units.filter(func(v):return key in of(v.data.type_id)):u.synergy_attack *= 1 + float(DEFS[key].attack[int(active[key]) - 1])
		battle.black_holes = battle.black_holes.filter(func(h):return int(h.team) != team)
		if active.has(SINGULARITY):_open_hole(battle, team, units.filter(func(v):return SINGULARITY in of(v.data.type_id)), g, float(DEFS[SINGULARITY].hole[int(active[SINGULARITY]) - 1]))
		var shown: int = 0
		for row in rows:
			if row.tier <= 0:continue
			shown += 1
			var actors: Array = []
			for u in units:
				if row.key in of(u.data.type_id):u.synergies[row.key] = row.tier;actors.append(u.actor_id())
			battle.emit_combat_event(&"synergy", units[0].position, {"key": row.key, "tier": row.tier, "count": row.count, "team": team, "actors": actors, "index": shown - 1})
		# 활력: healing received, set once on every ally.
		if active.has(VITALITY):
			for u in battle.units.filter(func(v):return v.team == team):u.healing_received *= 1 + _share(VITALITY, active[VITALITY], u)
		if active.has(WILD):summon_beast(battle, units, int(active[WILD]), g)
		# 찬란한 혜성: the side's 신성 (the run's in the tower; this battle's elsewhere).
		battle.synergy_counts["divinity_%d" % team] = divinity(g.state) if g != null and g.state.tower != null else 0
		if g != null and g.state.tower != null:battle.set_meta("divinity_run_%d" % team, g.state)
		# 강인한 결의: extra max HP, filled at the start; it comes off again when the battle is saved.
		if active.has(RESOLVE):
			for u in battle.units.filter(func(v):return v.team == team and v.alive):
				var extra: float = roundf(u.max_hp * _share(RESOLVE, active[RESOLVE], u))
				var stats: UnitCombatStats = ItemEffects._own(u)
				if stats == null:continue
				stats.max_hp += extra;u.current_hp += extra;u.synergy_hp += extra
		# 행운: luck on every ally for this battle.
		if active.has(LUCK):
			for u in battle.units.filter(func(v):return v.team == team and v.alive and v.combat_stats != null):ItemEffects._own(u).luck *= 1 + _share(LUCK, active[LUCK], u)
		# 사선 장악: flat range on every ally (melee units half).
		if active.has(SIGHTLINE):
			for u in battle.units.filter(func(v):return v.team == team and v.alive):add_range(u, _share(SIGHTLINE, active[SIGHTLINE], u) * (.5 if u.data.attack_profile != null and u.data.attack_profile.kind == AttackData.Kind.MELEE else 1.0))
		# 인내: flat defense on every ally for this battle.
		if active.has(ENDURE):
			for u in battle.units.filter(func(v):return v.team == team and v.alive):u.additional_defense += _share(ENDURE, active[ENDURE], u)
		# 도시의 영웅: the guild's living units left out of the battle (시민들의 응원), and its 피로.
		if active.has(CITY) and g != null:
			battle.synergy_waiting[team] = maxi(0, g.living_members().filter(func(m):return not m.unit_type_id in CharacterCatalog.TOWER_TYPES).size() - units.filter(func(v):return not v.data.type_id in CharacterCatalog.TOWER_TYPES).size())
		if g != null and fatigue(g.state) > 0:battle.synergy_counts["fatigue_%d" % team] = fatigue(g.state) * (FATIGUE_PVP if g.state.run_id.begins_with("pvp_") else FATIGUE_TOWER)
		# 몬스터 무시무시한 괴물: the kills of this run so far (size; the HP is in the member's stats).
		if active.has(MONSTER):
			for u in units:
				if MONSTER in of(u.data.type_id):u.set_state("monsterKills", float(monster_kills(g.state, u.source_member_id)) if g != null else 0.0);u.set_state("monsterGained", 0.0)
## 야생의 신수: its level is the deployed units' average; each step makes it far stronger.
const BEAST_HP = [1.3, 2.2, 3.5]
const BEAST_ATTACK = [1.3, 1.8, 2.6]
## Each deployed 야생 unit gives the 신수 this share of its 소환수 피해 · 소환수 HP bonuses.
const BEAST_SUMMON_SHARE: float = .2
static func summon_beast(battle, units: Array, step: int, guild: GuildManager) -> void:
	var data: UnitData = CharacterCatalog.all()[CharacterCatalog.WILD_BEAST]
	var entry := EnemySpawnEntry.new();entry.unit_type_id = CharacterCatalog.WILD_BEAST
	var level: float = 0
	if guild != null:
		for u in units:
			var m: GuildMemberState = guild.get_member(u.source_member_id)
			if m != null:level += m.level
		level /= maxf(1, units.size())
	entry.level = roundi(level)
	var stats: UnitCombatStats = TowerEnemyStatsAssembler.assemble(data, entry)
	stats.max_hp = roundf(stats.max_hp * BEAST_HP[step - 1]);stats.attack *= BEAST_ATTACK[step - 1]
	var summon_damage: float = 0;var summon_hp: float = 0
	for u in units:
		if WILD in of(u.data.type_id) and u.combat_stats != null:summon_damage += u.combat_stats.summon_damage - 1;summon_hp += u.combat_stats.summon_hp - 1
	stats.max_hp = roundf(stats.max_hp * maxf(0, 1 + summon_hp * BEAST_SUMMON_SHARE))
	stats.physical_damage *= maxf(0, 1 + summon_damage * BEAST_SUMMON_SHARE);stats.magic_damage *= maxf(0, 1 + summon_damage * BEAST_SUMMON_SHARE)
	# An ally, not a leveled enemy (the unit sheet reads a level as an enemy's).
	stats.level = -1
	var mid := Vector2.ZERO
	for u in units:mid += u.position
	mid /= maxf(1, units.size())
	var count: int = int(DEFS[WILD].beasts[step - 1])
	for i in range(count):
		battle.queue_spawn(units[0], mid + Vector2(-60, (i - (count - 1) * .5) * 90), stats.copy(), {"beastStep": float(step)}, Vector2.ZERO, data)
## 장비 and 금단의 기술: one attack factor for the whole side.
static func _team_attack(active: Dictionary, units: Array, guild: GuildManager) -> float:
	var factor: float = 1
	if active.has(GEAR):
		var g: Array = GEAR_PER_ITEM[int(active[GEAR]) - 1];var bonus: float = 0
		for u in units:
			# Guild units: their worn items (enhancement counts); custom units: the items they carry.
			var worn: Array = InventoryService.new(guild.state).equipped(u.source_member_id).map(func(i):return [i.kind, i.enhance]) if guild != null and not u.source_member_id.is_empty() else (u.combat_stats.items.map(func(k):return [k.kind if k is ItemData else k, 0]) if u.combat_stats != null else [])
			for pair in worn:
				var grade: StringName = ItemCatalog.grade_of(pair[0])
				bonus += g[2] if grade == &"ancient" else g[1] if grade in [&"epic", &"legendary"] else g[0]
				if int(pair[1]) > 0:bonus += g[3]
		factor *= 1 + bonus
	if active.has(FORBIDDEN) and guild != null:
		factor *= 1 + maxf(0, guild.state.player_max_hp - guild.state.player_hp) * float(DEFS[FORBIDDEN].per_hp[int(active[FORBIDDEN]) - 1])
	return factor
## The share `u` gets from a synergy at `step`: its own units the larger one.
static func _share(key: StringName, step: int, u) -> float:
	var d: Dictionary = DEFS[key];var i: int = clampi(step, 1, d.steps.size()) - 1
	return float(d.own[i]) if key in of(u.data.type_id) else float(d.ally[i])

## Attack % from the side's synergies (장비 · 금단의 기술).
static func attack_factor(unit) -> float:
	return (float(unit.battle.synergy_attack.get(unit.team, 1.0)) if is_instance_valid(unit.battle) else 1.0) * unit.synergy_attack
## Damage % of one hit from the side's synergies that stay multipliers (몬스터: waiting units and
## lost HP). The tag, element, 압박 and 파괴 synergies and the trait cards give flat points instead
## (flat_points).
static func damage_factor(source, spec: Dictionary) -> float:
	if not is_instance_valid(source) or not is_instance_valid(source.battle):return 1.0
	var active: Dictionary = source.battle.synergy_tiers.get(source.team, {})
	var factor: float = 1
	# 도시의 영웅 시민들의 응원: its own units, per guild unit left waiting.
	if active.has(CITY) and CITY in of(source.data.type_id):factor *= 1 + CITY_CHEER * int(source.battle.synergy_waiting.get(source.team, 0))
	# 수호 신성한 수호: every ally while it holds a shield.
	if active.has(GUARD) and source.shield_hp > 0:factor *= 1 + float(DEFS[GUARD].holy[int(active[GUARD]) - 1])
	# 몬스터: its own units, by the HP they have lost.
	if active.has(MONSTER) and MONSTER in of(source.data.type_id):
		var d: Dictionary = DEFS[MONSTER];var i: int = int(active[MONSTER]) - 1
		factor *= 1 + float(d.lost[i]) * 100 * clampf(1 - source.current_hp / maxf(1, source.max_hp), 0, 1)
	return factor
## 정수 스텟 from the side's synergies and trait cards for one hit: x = tag / element points
## (former "+X%" as X points), y = extra physical or magic damage (무력 · 비전, X% of REF_DAMAGE).
static func flat_points(source, spec: Dictionary) -> Vector2:
	if not is_instance_valid(source) or not is_instance_valid(source.battle):return Vector2.ZERO
	var tags: Array = spec.get("tags", [])
	var points: float = trait_points(source, tags);var kind_add: float = 0
	var kind: StringName = spec.get("kind", &"physical")
	var active: Dictionary = source.battle.synergy_tiers.get(source.team, {})
	for key in active:
		var d: Dictionary = DEFS[key];var i: int = int(active[key]) - 1
		match d.effect:
			&"tag":
				if d.tag in [&"magic", &"physical"]:
					if d.tag == kind:kind_add += roundf(_share(key, int(active[key]), source) * UnitStatTable.REF_DAMAGE)
				# 궁극의 힘: every ultimate hit.
				elif d.tag in tags or d.tag == UnitStatTable.ULTIMATE_STAT and spec.get("skill", &"") == &"ultimate":points += roundf(_share(key, int(active[key]), source) * 100)
			&"element":
				if UnitStatTable.has_element(tags):points += roundf(_share(key, int(active[key]), source) * 100)
			&"pressure":
				if &"dot" in tags:points += roundf(float(d.dot[i]) * 100)
			&"area":
				if &"area" in tags:points += roundf(float(d.area[i]) * 100)
			&"flare":
				if key in of(source.data.type_id) and kind in [&"physical", &"magic"]:kind_add += float(d.stat[i])
	return Vector2(points, kind_add)
## The side's step of `key` for `unit` (0: none).
static func step_of(unit, key: StringName) -> int:
	if not is_instance_valid(unit) or not is_instance_valid(unit.battle):return 0
	return int(unit.battle.synergy_tiers.get(unit.team, {}).get(key, 0))
## 메아리 (울림): extra ultimate casts of a 메아리 unit, and the damage each extra cast keeps.
const ECHO_DAMAGE: float = .8
static func echo_casts(unit) -> int:
	if not is_instance_valid(unit) or not unit.data.type_id in DEFS[ECHO].units:return 0
	var step: int = step_of(unit, ECHO);return int(DEFS[ECHO].echoes[step - 1]) if step > 0 else 0
## 집행자 critical chance and critical damage; 집중 ultimate charge.
static func crit_chance(unit) -> float:
	var step: int = step_of(unit, EXECUTOR);return float(DEFS[EXECUTOR].crit[step - 1]) if step > 0 else 0.0
static func crit_damage(unit) -> float:
	var step: int = step_of(unit, EXECUTOR);return float(DEFS[EXECUTOR].crit_damage[step - 1]) if step > 0 else 0.0
static func ult_charge(unit) -> float:
	var focus: int = step_of(unit, FOCUS)
	return _share(FOCUS, focus, unit) if focus > 0 else 0.0
## 신속: attack speed factor.
## 지휘자: 소환수 damage and HP factor for what `unit` summons.
static func summon_factor(unit) -> float:
	var step: int = step_of(unit, COMMANDER);return 1 + _share(COMMANDER, step, unit) if step > 0 else 1.0
static func attack_speed(unit) -> float:
	var step: int = step_of(unit, SWIFT);return 1 + _share(SWIFT, step, unit) if step > 0 else 1.0

## A synergy shot (일제사격, 보조사격): `share` of the shooter's basic damage with its attack and
## projectile bonuses, against the target's defense; a streak shows it.
static func _shot(battle, shooter, target, share: float, golden: int = -1) -> void:
	if not is_instance_valid(target) or not target.alive:return
	var damage: float = UnitStatTable.raw(shooter, &"basic") * CombatRules.attack_factor(shooter) * share * damage_factor(shooter, {"tags": [&"projectile"], "kind": &"physical"})
	if golden >= 0:battle.emit_combat_event(&"support_shot", shooter.position, {"to": CharacterPersistence.point(target.position), "n": golden})
	else:battle.emit_combat_event(&"synergy_shot", shooter.position, {"to": CharacterPersistence.point(target.position)})
	battle.damage_resolver.resolve(shooter, target, damage, {"dmg": &"basic", "plain": true, "synergy_shot": true, "critical": false, "impulse": 0})
## 일제사격: an ally's ultimate makes every 특수부대 unit on its side shoot random enemies.
static func on_ultimate(battle, caster) -> void:
	var step: int = step_of(caster, SQUAD)
	if step <= 0:return
	var shooters: Array = battle.units.filter(func(v):return v.alive and v.team == caster.team and SQUAD in of(v.data.type_id))
	for shooter in shooters:
		for n in range(int(DEFS[SQUAD].volley[step - 1])):
			var foes: Array = battle.units.filter(func(v):return v.alive and v.team != caster.team and not v.unavailable())
			if foes.is_empty():return
			_shot(battle, shooter, foes[battle.rng.randi_range(0, foes.size() - 1)], VOLLEY_SHARE)
## 사냥꾼 보조사격: every SUPPORT_EVERY-th basic attack of a 사냥꾼 unit that lands (one per attack)
## adds golden shots at the target.
const SUPPORT_EVERY: int = 4
static func after_hit(source, target, spec: Dictionary, options: Dictionary) -> void:
	var step: int = step_of(source, MARKSMAN)
	if step <= 0 or not MARKSMAN in of(source.data.type_id) or options.get("synergy_shot", false) or options.get("synergy_chain", false) or spec.get("skill", &"") != &"basic" or StringName(options.get("status", &"")) != &"":return
	var token = options.get("attack_token", null)
	if token != null and token == source.synergy_token:return
	source.synergy_token = token;source.synergy_hits += 1
	if source.synergy_hits % SUPPORT_EVERY != 0:return
	var rule: Array = SUPPORT_RULE[step - 1];var speed: float = maxf(0, (source.combat_stats.attack_speed if source.combat_stats != null else 1.0) - 1) * 100
	var shots: int = mini(SUPPORT_MAX, 1 + int(rule[1]) * floori(speed / float(rule[0])))
	for n in range(shots):_shot(source.battle, source, target, SUPPORT_SHARE, n)
## The room's first attempt (a retried room — after a retreat or a defeat — brings no 검의 왕 and
## no 재물 again).
static func first_attempt(battle, guild: GuildManager) -> bool:
	if guild == null or guild.state.tower == null or guild.state.tower.map == null:return true
	var room: RoomState = guild.state.tower.map.get_room(battle.room_id)
	return room == null or room.battle_attempt_count == 0
## 검투사 검의 왕: the spot at the right end of the ally area, half way down (board space).
const KING_POINT := Vector2(270, 400)
const KING_RADIUS: float = 50.0
## The 검의 왕 waits this long at the 용병단's first step (each step's own: DEFS king_hold).
const KING_HOLD: float = 18.0
static func _crown_king(battle, units: Array, step: int, team: int = 0) -> void:
	var at: Vector2 = ArenaMap.from_board(side_point(KING_POINT, team));var reach: float = KING_RADIUS * ArenaMap.side / ArenaMap.BOARD
	var on: Array = units.filter(func(u):return u.alive and u.position.distance_to(at) <= reach)
	if on.is_empty():return
	on.sort_custom(func(a, b):return a.position.distance_to(at) < b.position.distance_to(at))
	var king = on[0];var d: Dictionary = DEFS[GLADIATOR];var stats: UnitCombatStats = ItemEffects._own(king)
	if stats == null:return
	var extra: float = roundf(stats.max_hp * (float(d.king_hp[step - 1]) - 1))
	stats.max_hp += extra;king.current_hp += extra;king.synergy_hp += extra
	king.synergy_attack = float(d.king_attack[step - 1]);king.synergy_hold_until = float(d.king_hold[step - 1]);king.set_meta("sword_king", step)
	battle.emit_combat_event(&"sword_king", king.position, {"actor_id": king.battle_id, "step": step})
## 폭발! 폭탄 투하: every BOMB_EVERY of the side's total max HP lost drops bombs at random spots;
## each lands after BOMB_FUSE s and hurts only enemies.
const BOMB_EVERY: float = .12
const BOMB_FUSE: float = 1.1
const BOMB_DROPS_PER_HIT: int = 2
const BOMB_MAX: int = 18
static func on_damage_taken(battle, target, amount: float) -> void:
	var step: int = int(battle.synergy_tiers.get(target.team, {}).get(BOOM, 0))
	if step <= 0 or amount <= 0:return
	var key: String = "boom_taken_%d" % target.team;var every: float = float(battle.synergy_counts.get("boom_every_%d" % target.team, 0))
	if every <= 0:return
	var taken: float = float(battle.synergy_counts.get(key, 0)) + amount;var drops: int = 0
	# At most BOMB_DROPS_PER_HIT drops from one hit and BOMB_MAX bombs in the air.
	while taken >= every and drops < BOMB_DROPS_PER_HIT and battle.synergy_bombs.size() < BOMB_MAX:
		taken -= every;drops += 1
		for n in range(int(DEFS[BOOM].bombs[step - 1])):
			var point := Vector2(battle.rng.randf_range(60, ArenaMap.side - 60), battle.rng.randf_range(60, ArenaMap.side - 60))
			var bomb: Dictionary = {"team": target.team, "point": point, "t": BOMB_FUSE + n * .12, "radius": float(DEFS[BOOM].bomb_radius[step - 1]), "damage": float(DEFS[BOOM].bomb_damage[step - 1]) * (1 + .1 * float(battle.synergy_counts.get("boom_level_%d" % target.team, 0)))}
			battle.synergy_bombs.append(bomb)
			battle.emit_combat_event(&"bomb_drop", point, {"radius": bomb.radius, "fuse": bomb.t})
	battle.synergy_counts[key] = minf(taken, every)
## Each step: bombs landing, the 검의 왕 waking.
## 파멸: every RUIN_EVERY s each 파멸자 unit calls a 파멸의 손 on the nearest enemy (physical ·
## targeting, scaled by its own stats), one more per RUIN_PER of its physical damage, RUIN_GAP apart.
const RUIN_EVERY: float = 4.0
const RUIN_PER: float = 45.0
const RUIN_GAP: float = .2
static func ruin_hands(u) -> int:return 1 + int((u.combat_stats.physical_damage if u.combat_stats != null else 0.0) / RUIN_PER)
static func _ruin(battle, delta: float) -> void:
	for u in battle.units:
		if not u.alive or u.unavailable() or step_of(u, RUIN) <= 0 or not RUIN in of(u.data.type_id):continue
		u.set_state("ruinClock", u.state_value("ruinClock") + delta)
		if u.state_value("ruinClock") >= RUIN_EVERY:u.set_state("ruinClock", 0.0);u.set_state("ruinLeft", float(ruin_hands(u)));u.set_state("ruinGap", 0.0)
		if u.state_value("ruinLeft") <= 0:continue
		u.set_state("ruinGap", u.state_value("ruinGap") - delta)
		if u.state_value("ruinGap") > 0:continue
		var target = CharacterAbility.nearest(u, u.enemies(false).filter(func(e):return not e.unavailable()))
		if target == null:u.set_state("ruinLeft", 0.0);continue
		u.set_state("ruinLeft", u.state_value("ruinLeft") - 1);u.set_state("ruinGap", RUIN_GAP)
		battle.emit_combat_event(&"ruin_hand", target.position, {"actor_id": u.battle_id})
		battle.damage_resolver.resolve(u, target, UnitStatTable.raw(u, &"ruin_hand"), {"dmg": &"ruin_hand", "critical": true, "impulse": 120, "angle": -PI / 2, "attack_origin": target.position, "attack_token": "%s:ruin%d" % [u.actor_id(), battle.physical_serial]})
		battle.physical_serial += 1
## 특이점 [사건의 지평선]: one black hole per side opens at the middle of the map and wanders towards
## the enemies, hurting those inside it every HOLE_TICK s (the black_hole spec, scaled to the step's
## `hole` share of the 특이점 units' stats) and executing those at HOLE_EXECUTE HP or less. An enemy it
## hurt that falls within HOLE_MARK s (or one it executes) grows it for good: radius +HOLE_GROWTH and
## damage +HOLE_KILL_DAMAGE (대전 HOLE_KILL_DAMAGE_PVP). The player's count is kept in synergy_state.
const HOLE_TICK: float = .5
const HOLE_SPEED: float = 70.0
const HOLE_RADIUS: float = 85.0
const HOLE_GROWTH: float = .5
const HOLE_MAX_RADIUS: float = 160.0
const HOLE_KILL_DAMAGE: float = .003
const HOLE_KILL_DAMAGE_PVP: float = .01
const HOLE_MARK: float = 3.0
## The black_hole spec's ratio is the first step's share; later steps scale it.
const HOLE_SPEC_SHARE: float = .15
const HOLE_EXECUTE: float = .08
static func hole_radius(kills: int) -> float:return minf(HOLE_MAX_RADIUS, HOLE_RADIUS + HOLE_GROWTH * kills)
static func _open_hole(battle, team: int, owners: Array, guild: GuildManager, share: float = HOLE_SPEC_SHARE) -> void:
	if owners.is_empty():return
	var record: Dictionary = {"kills": 0}
	if guild != null:
		if not guild.state.synergy_state.has("singularity"):guild.state.synergy_state["singularity"] = {"kills": 0}
		record = guild.state.synergy_state["singularity"]
	var mid: float = MovementController.max_position() * .5
	battle.black_holes.append({"team": team, "point": Vector2(mid, mid), "dir": Vector2.from_angle(battle.rng.randf() * TAU), "turn": 2.0, "clock": 0.0, "owners": owners, "record": record, "share": share, "marks": {}})
## How fast (rad/s) a black hole turns towards the nearest enemy.
const HOLE_STEER: float = 1.1
static func _holes(battle, delta: float) -> void:
	var low: float = MovementController.MIN_POSITION;var high: float = MovementController.max_position()
	for hole in battle.black_holes:
		hole.turn = float(hole.turn) - delta
		if hole.turn <= 0:hole.turn = battle.rng.randf_range(1.5, 3.0);hole.dir = Vector2(hole.dir).rotated(battle.rng.randf_range(-.6, .6))
		# It drifts, turning little by little towards the nearest enemy.
		var near = null;var gap: float = INF
		for v in battle.units:
			if v.alive and v.team != int(hole.team) and not v.unavailable() and v.position.distance_to(hole.point) < gap:gap = v.position.distance_to(hole.point);near = v
		if near != null and gap > 1:
			var turn: float = Vector2(hole.dir).angle_to(near.position - hole.point)
			hole.dir = Vector2(hole.dir).rotated(clampf(turn, -HOLE_STEER * delta, HOLE_STEER * delta))
		var p: Vector2 = hole.point + hole.dir * HOLE_SPEED * delta
		if p.x < low or p.x > high:hole.dir.x = -hole.dir.x
		if p.y < low or p.y > high:hole.dir.y = -hole.dir.y
		hole.point = p.clamp(Vector2.ONE * low, Vector2.ONE * high)
		# 사건의 지평선: an enemy it hurt that falls within HOLE_MARK s grows it.
		var marks: Dictionary = hole.get("marks", {})
		if not marks.is_empty():
			var now: float = battle.clock.elapsed
			for v in battle.units:
				if not marks.has(v.battle_id):continue
				if not v.alive:
					if now - float(marks[v.battle_id]) <= HOLE_MARK:
						hole.record.kills = int(hole.record.kills) + 1
						battle.emit_combat_event(&"hole_grow", hole.point, {"team": int(hole.team), "kills": int(hole.record.kills)})
					marks.erase(v.battle_id)
				elif now - float(marks[v.battle_id]) > HOLE_MARK:marks.erase(v.battle_id)
		hole.clock = float(hole.clock) + delta
		if hole.clock < HOLE_TICK:continue
		hole.clock = 0.0
		var side: Array = battle.units.filter(func(u):return u.alive and u.team == int(hole.team))
		if side.is_empty():continue
		var source = side[0]
		for o in hole.owners:
			if o.alive and o.team == int(hole.team):source = o;break
		var kills: int = int(hole.record.kills);var r: float = hole_radius(kills)
		var damage: float = 0.0
		for o in hole.owners:damage += UnitStatTable.raw(o, &"black_hole")
		var per_kill: float = HOLE_KILL_DAMAGE_PVP if String(battle.room_id).begins_with("pvp:") else HOLE_KILL_DAMAGE
		damage *= float(hole.get("share", HOLE_SPEC_SHARE)) / HOLE_SPEC_SHARE * (1 + per_kill * kills)
		for v in battle.units.duplicate():
			if not v.alive or v.team == int(hole.team) or v.unavailable() or v.position.distance_to(hole.point) > r + 20 * v.combat_scale():continue
			hole.marks[v.battle_id] = battle.clock.elapsed
			if v.current_hp <= v.max_hp * HOLE_EXECUTE:
				battle.emit_combat_event(&"hole_execute", v.position, {})
				battle.damage_resolver.resolve(source, v, ceilf(v.current_hp + v.shield_hp), {"dmg": &"black_hole", "fixed": true, "critical": false, "impulse": 0})
			else:battle.damage_resolver.resolve(source, v, damage, {"dmg": &"black_hole", "critical": false, "impulse": 0})
static func tick(battle, delta: float) -> void:
	_ruin(battle, delta)
	_gathers(battle, delta)
	_suppressions(battle, delta)
	_monster_leaps(battle, delta)
	_holes(battle, delta)
	for i in range(battle.synergy_bombs.size() - 1, -1, -1):
		var bomb: Dictionary = battle.synergy_bombs[i];bomb.t = float(bomb.t) - delta
		if bomb.t > 0:continue
		battle.synergy_bombs.remove_at(i)
		if bomb.get("flare", false):_flare_blast(battle, bomb);continue
		if bomb.get("soul", false):_raise_believer(battle, bomb);continue
		if bomb.get("comet", false):_comet_blast(battle, bomb);continue
		var side: Array = battle.units.filter(func(u):return u.alive and u.team == int(bomb.team))
		battle.emit_combat_event(&"bomb_blast", bomb.point, {"radius": bomb.radius})
		if side.is_empty():continue
		for v in battle.units.duplicate():
			if v.alive and v.team != int(bomb.team) and not v.unavailable() and v.position.distance_to(bomb.point) <= float(bomb.radius) + 20 * v.combat_scale():
				battle.damage_resolver.resolve(side[0], v, float(bomb.damage), {"fixed": true, "status": &"synergy_bomb", "critical": false, "impulse": 0})
				if v.alive:KnockbackController.apply(v, (v.position - bomb.point).normalized() * 260, side[0])
	for u in battle.units:
		if u.alive and u.state_value("believerTime") > 0:
			u.set_state("believerTime", maxf(0, u.state_value("believerTime") - delta))
			if u.state_value("believerTime") <= 0:fade_believer(u)
	for u in battle.units:
		if u.alive and u.synergy_hold_until > 0 and battle.clock.elapsed >= u.synergy_hold_until:
			u.synergy_hold_until = 0;battle.emit_combat_event(&"sword_king_awake", u.position, {"actor_id": u.battle_id, "step": int(u.get_meta("sword_king", 1))})
## 산화 (화려한 퇴장!): a fallen 산화 unit leaps (up to FLARE_LEAP) toward where the most enemies stand,
## then blows up FLARE_DELAY s after its fall for fixed damage around where it landed, and every ally
## gets 궁극기 게이지. Its death costs less player HP.
const FLARE_DELAY: float = 1.5
const FLARE_BASE: float = 40.0
const FLARE_PHYSICAL: float = .5
const FLARE_MAGIC: float = .45
const FLARE_CHARGE: float = 10.0
const FLARE_DEATH_SHARE: float = .2
const FLARE_LEAP: float = 380.0
## 화려한 퇴장: the blast also deals physical damage equal to this share of each enemy's max HP.
const FLARE_MAX_HP: float = .15
const FLARE_LEAP_TIME: float = .45
## Where a 산화 unit falling at `from` leaps: toward the enemy with the most enemies within `radius`
## of it (ties: the nearer), at most FLARE_LEAP away. No enemy: where it fell.
static func flare_point(u, radius: float) -> Vector2:
	var from: Vector2 = u.position;var best: Vector2 = from;var most: int = 0;var near: float = INF
	var foes: Array = u.battle.units.filter(func(v):return v.alive and v.team != u.team and not v.unavailable())
	for f in foes:
		var n: int = foes.filter(func(v):return v.position.distance_to(f.position) <= radius).size();var d: float = from.distance_to(f.position)
		if n > most or (n == most and d < near):most = n;near = d;best = f.position
	return from + (best - from).limit_length(FLARE_LEAP * u.combat_scale())
static func flare_step(u) -> int:return step_of(u, FLARE) if is_instance_valid(u) and FLARE in of(u.data.type_id) else 0
## Player HP share a fallen unit costs.
static func death_share(u) -> float:return FLARE_DEATH_SHARE if flare_step(u) > 0 else 1.0
static func on_death(u) -> void:
	_call_soul(u)
	_jet_death(u)
	var step: int = flare_step(u)
	if step <= 0 or u.combat_stats == null or u.character_specific_state.has("mirrorOf"):return
	var d: Dictionary = DEFS[FLARE];var st: UnitCombatStats = u.combat_stats
	var damage: float = roundf((FLARE_BASE + st.physical_damage * FLARE_PHYSICAL + st.magic_damage * FLARE_MAGIC) * float(d.blast[step - 1]))
	var radius: float = float(d.radius[step - 1]);var point: Vector2 = flare_point(u, radius)
	u.battle.synergy_bombs.append({"t": FLARE_DELAY, "point": point, "team": u.team, "damage": damage, "radius": radius, "flare": true, "actor": u.actor_id()})
	u.battle.emit_combat_event(&"flare_charge", point, {"radius": radius, "time": FLARE_DELAY, "from": u.position, "type": u.data.type_id, "scale": u.combat_scale()})
static func _flare_blast(battle, bomb: Dictionary) -> void:
	var source = battle.find_actor(String(bomb.actor))
	battle.emit_combat_event(&"bomb_blast", bomb.point, {"radius": bomb.radius})
	if source == null:return
	for v in battle.units.duplicate():
		if v.alive and v.team != int(bomb.team) and not v.unavailable() and v.position.distance_to(bomb.point) <= float(bomb.radius) + 20 * v.combat_scale():
			battle.damage_resolver.resolve(source, v, float(bomb.damage), {"fixed": true, "status": &"flare_out", "critical": false, "impulse": 0})
			if v.alive:battle.damage_resolver.resolve(source, v, v.max_hp * FLARE_MAX_HP, {"dmg": &"flare_hp", "plain": true, "status": &"flare_out", "critical": false, "impulse": 0})
			if v.alive:KnockbackController.apply(v, (v.position - bomb.point).normalized() * 320, source)
	for v in battle.units:
		if v.alive and v.team == int(bomb.team):v.ultimate.gain(v, FLARE_CHARGE)
## 지배자 (이끌린 영혼): an enemy that falls rises SOUL_DELAY s later as a 신자 of the side with 지배자,
## with its own stats, items and ultimate gauge, for the step's time; then it fades. A side raises at
## most the step's count per battle. A 신자 never rises again and its second fall is no kill.
const SOUL_DELAY: float = .5
static func _call_soul(u) -> void:
	if u.state_value("believerOf", -1) >= 0 or u.character_specific_state.has("mirrorOf") or u.data.type_id in CharacterCatalog.SUMMON_TYPES or u.data.type_id in CharacterCatalog.TOWER_TYPES:return
	for team in u.battle.synergy_tiers:
		if int(team) == u.team or not u.battle.synergy_tiers[team].has(RULER):continue
		var i: int = int(u.battle.synergy_tiers[team][RULER]) - 1;var key: String = "ruler_souls_%d" % int(team)
		if int(u.battle.synergy_counts.get(key, 0)) >= int(DEFS[RULER].souls[i]):return
		u.battle.synergy_counts[key] = int(u.battle.synergy_counts.get(key, 0)) + 1
		u.battle.synergy_bombs.append({"t": SOUL_DELAY, "soul": true, "actor": u.actor_id(), "team": int(team), "time": float(DEFS[RULER].soul_time[i])})
		u.battle.emit_combat_event(&"soul_call", u.position, {"actor_id": u.battle_id})
		return
static func _raise_believer(battle, bomb: Dictionary) -> void:
	var u = battle.find_actor(String(bomb.actor))
	if u == null or u.alive or battle.finished:return
	u.set_state("believerOf", u.original_team)
	u.alive = true;u.current_hp = u.max_hp;u.stun_remaining = 0;u.team = int(bomb.team);u.original_team = int(bomb.team)
	u.set_state("believerTime", float(bomb.time));u.set_state("diedAt", 0.0);u.lost_sword.clear()
	CharacterLifecycle.reset_intent(u);u.queue_redraw()
	battle.emit_combat_event(&"believer_rise", u.position, {"actor_id": u.battle_id})
## Its time is up (or the battle ends): the 신자 is gone, with no kill, gold or revival.
static func fade_believer(u) -> void:
	u.set_state("believerTime", 0.0);u.alive = false;u.current_hp = 0;u.velocity = Vector2.ZERO;u.combat.cancel(u);u.ultimate.cast.clear();u.queue_redraw()
	u.battle.emit_combat_event(&"believer_fade", u.position, {"actor_id": u.battle_id})
static func end_believers(battle) -> void:
	for u in battle.units:
		if u.alive and u.state_value("believerOf", -1) >= 0:fade_believer(u)
## 칠흑 재물: the magic circle in the middle of the ally deployment area (board space).
const OFFERING_POINT := Vector2(210, 400)
const OFFERING_RADIUS: float = 52.0
## 대전: an offering gives this many times its 재물.
const OFFERING_PVP: int = 3
## The ally standing on the circle (nearest its middle) is offered: it falls at once and the run's
## 재물 stack grows by one.
static func _offering(battle, units: Array, guild: GuildManager, team: int = 0) -> void:
	var at: Vector2 = ArenaMap.from_board(side_point(OFFERING_POINT, team));var reach: float = OFFERING_RADIUS * ArenaMap.side / ArenaMap.BOARD
	var on: Array = units.filter(func(u):return u.alive and u.position.distance_to(at) <= reach)
	if on.is_empty():return
	on.sort_custom(func(a, b):return a.position.distance_to(at) < b.position.distance_to(at))
	var victim = on[0]
	# 재물 by grade: 일반 1 … 전설 5 (대전: OFFERING_PVP times). 소멸: the unit leaves the guild after the battle.
	var gain: int = UnitRarity.tier(victim.data.type_id) * (OFFERING_PVP if String(battle.room_id).begins_with("pvp:") else 1)
	guild.state.synergy_state["offerings"] = int(guild.state.synergy_state.get("offerings", 0)) + gain
	if not victim.source_member_id.is_empty():
		var gone: Array = battle.get_meta("jet_gone", []);gone.append(victim.source_member_id);battle.set_meta("jet_gone", gone)
	# It falls on the battle's first step: the room records the battle's deaths only once the
	# battle has started.
	victim.set_meta("jet_offered", true)
	var victims: Array = battle.get_meta("jet_victim", []);victims.append([victim.battle_id, int(guild.state.synergy_state.offerings)]);battle.set_meta("jet_victim", victims)
## A spot of the ally side in team 0's board space; team 1 (멀티 대전) stands mirrored.
static func side_point(point: Vector2, team: int) -> Vector2:return point if team == 0 else Vector2(ArenaMap.BOARD - point.x, point.y)
## 몬스터 무시무시한 괴물: every kill by a 몬스터 unit adds MONSTER_KILL_HP max HP and a little size,
## kept for the run (run.synergy_state.monster_kills, written back by settle_monster).
const MONSTER_KILL_HP: float = 10.0
const MONSTER_KILL_SIZE: float = .004
const MONSTER_SIZE_MAX: float = .3
static func monster_kills(run: RunState, member_id: String) -> int:return int(run.synergy_state.get("monster_kills", {}).get(member_id, 0)) if run != null else 0
static func monster_hp(run: RunState, member_id: String) -> float:return MONSTER_KILL_HP * monster_kills(run, member_id)
static func monster_size(u) -> float:return 1 + minf(MONSTER_SIZE_MAX, MONSTER_KILL_SIZE * u.state_value("monsterKills")) if u.character_specific_state.has("monsterKills") else 1.0
static func on_kill(source, _victim) -> void:
	if step_of(source, MONSTER) <= 0 or not MONSTER in of(source.data.type_id) or not source.alive:return
	source.set_state("monsterKills", source.state_value("monsterKills") + 1);source.set_state("monsterGained", source.state_value("monsterGained") + 1)
	var stats: UnitCombatStats = ItemEffects._own(source)
	if stats != null:stats.max_hp += MONSTER_KILL_HP;source.current_hp += MONSTER_KILL_HP
	source.battle.emit_combat_event(&"monster_grow", source.position, {"actor_id": source.battle_id})
static func settle_monster(guild: GuildManager, battle, team: int = 0) -> void:
	if guild == null or not is_instance_valid(battle):return
	var kills: Dictionary = guild.state.synergy_state.get("monster_kills", {})
	for u in battle.units:
		if u.team != team and u.original_team != team or u.source_member_id.is_empty() or u.state_value("monsterGained") <= 0:continue
		kills[u.source_member_id] = int(kills.get(u.source_member_id, 0)) + int(u.state_value("monsterGained"));u.set_state("monsterGained", 0.0)
	guild.state.synergy_state["monster_kills"] = kills
## 몬스터 괴수 도약: at the battle's start (not a retried room) and at each turning point's end,
## every 몬스터 unit leaps at its nearest foe: an area blow (physical) and a stun on landing.
const MONSTER_LEAP_TIME: float = .55
const MONSTER_LEAP_RADIUS: float = 110.0
static func monster_leap(battle, team: int) -> void:
	var step: int = int(battle.synergy_tiers.get(team, {}).get(MONSTER, 0))
	if step <= 0:return
	for u in battle.units:
		if u.team != team or not u.alive or u.unavailable() or not MONSTER in of(u.data.type_id) or u.character_specific_state.has("slimeLeap") or u.character_specific_state.has("monsterLeap"):continue
		var best = null;var near: float = INF
		for e in u.enemies(false):
			if e.alive and not e.unavailable() and u.position.distance_to(e.position) < near:near = u.position.distance_to(e.position);best = e
		if best == null:continue
		u.combat.cancel(u);u.velocity = Vector2.ZERO;u.knockback_velocity = Vector2.ZERO
		var to: Vector2 = best.position + (u.position - best.position).normalized() * 30 * u.combat_scale()
		u.character_specific_state["monsterLeap"] = {"t": 0.0, "from": CharacterPersistence.point(u.position), "to": CharacterPersistence.point(to), "step": step}
		battle.emit_combat_event(&"monster_leap", u.position, {"actor_id": u.battle_id, "to": CharacterPersistence.point(to)})
static func _monster_leaps(battle, delta: float) -> void:
	for u in battle.units:
		var leap: Dictionary = u.character_specific_state.get("monsterLeap", {})
		if leap.is_empty():continue
		if not u.alive:u.character_specific_state.erase("monsterLeap");u.set_state("leapHeight", 0.0);continue
		leap.t = float(leap.t) + delta;var k: float = clampf(float(leap.t) / MONSTER_LEAP_TIME, 0, 1)
		u.position = MovementController.clamp_position(CharacterPersistence.vector(leap.from).lerp(CharacterPersistence.vector(leap.to), k * k * (3 - 2 * k)))
		u.velocity = Vector2.ZERO;u.set_state("leapHeight", sin(k * PI) * .6);u.invincible_remaining = maxf(u.invincible_remaining, .05)
		if k < 1:continue
		u.character_specific_state.erase("monsterLeap");u.set_state("leapHeight", 0.0)
		var step: int = int(leap.step);var r: float = MONSTER_LEAP_RADIUS * u.combat_scale();var d: Dictionary = DEFS[MONSTER]
		var damage: float = UnitStatTable.raw(u, &"monster_leap") * float(d.leap[step - 1])
		for v in battle.units.duplicate():
			if v.alive and v.team != u.team and not v.unavailable() and v.position.distance_to(u.position) <= r + 20 * v.combat_scale():
				battle.damage_resolver.resolve(u, v, damage, {"dmg": &"monster_leap", "critical": false, "impulse": 0})
				if v.alive:StatusController.stun(v, float(d.leap_stun[step - 1]))
		battle.emit_combat_event(&"monster_land", u.position, {"actor_id": u.battle_id, "radius": r})
## 사냥꾼 제압: at the start of a battle (not a retried room) the strongest enemy is stunned, once
## the BATTLE stamp has cleared (SUPPRESS_DELAY s).
const SUPPRESS_DELAY: float = 1.2
static func _suppressions(battle, delta: float) -> void:
	for key in battle.synergy_counts.keys():
		if not String(key).begins_with("suppress_"):continue
		battle.synergy_counts[key] = float(battle.synergy_counts[key]) - delta
		if float(battle.synergy_counts[key]) > 0:continue
		battle.synergy_counts.erase(key);var team: int = int(String(key).trim_prefix("suppress_"))
		_suppress(battle, team, int(battle.synergy_tiers.get(team, {}).get(MARKSMAN, 1)))
	for key in battle.synergy_counts.keys():
		if not String(key).begins_with("guard_start_"):continue
		battle.synergy_counts[key] = float(battle.synergy_counts[key]) - delta
		if float(battle.synergy_counts[key]) <= 0:battle.synergy_counts.erase(key);guard_shields(battle, int(String(key).trim_prefix("guard_start_")))
	for key in battle.synergy_counts.keys():
		if not String(key).begins_with("monster_start_"):continue
		battle.synergy_counts[key] = float(battle.synergy_counts[key]) - delta
		if float(battle.synergy_counts[key]) <= 0:battle.synergy_counts.erase(key);monster_leap(battle, int(String(key).trim_prefix("monster_start_")))
## 사선 장악: `bonus` range for this battle (the reach and projectile flight grow with it, as with items).
static func add_range(u, bonus: float) -> void:
	if bonus <= 0 or u.data.attack_range <= 0:return
	var data: UnitData = u.data.duplicate(true);var k: float = (data.attack_range + bonus) / data.attack_range
	data.attack_range *= k
	if data.attack_profile != null:data.attack_profile.reach *= k;data.attack_profile.projectile_lifetime *= k
	u.data = data
## 사선 장악 저격수: an ally's hit on a far foe, +0% at SNIPER_NEAR up to SNIPER_MAX at SNIPER_FAR.
const SNIPER_NEAR: float = 100.0
const SNIPER_FAR: float = 500.0
const SNIPER_MAX: float = .30
static func sniper_factor(source, target) -> float:
	if not is_instance_valid(source) or not is_instance_valid(target) or not is_instance_valid(source.battle) or not source.battle.synergy_tiers.get(source.team, {}).has(SIGHTLINE):return 1.0
	return 1 + SNIPER_MAX * clampf((source.position.distance_to(target.position) - SNIPER_NEAR) / (SNIPER_FAR - SNIPER_NEAR), 0, 1)
## 수호: every ally on `team` gets a GUARD_TIME s shield (수호 units more), at the start and when a
## 터닝포인트 ends.
const GUARD_TIME: float = 5.0
static func guard_shields(battle, team: int) -> void:
	var step: int = int(battle.synergy_tiers.get(team, {}).get(GUARD, 0))
	if step <= 0:return
	var actors: Array = []
	for u in battle.units:
		if u.team != team or not u.alive or u.unavailable():continue
		u.shield_hp += CharacterAbility.shield_gain(u, float(_share(GUARD, step, u)));u.shield_remaining = maxf(u.shield_remaining, GUARD_TIME);actors.append(u.actor_id())
	if not actors.is_empty():battle.emit_combat_event(&"guard_shield", Vector2.ZERO, {"team": team, "actors": actors})
static func _suppress(battle, team: int, step: int) -> void:
	var best = null;var best_score: float = -1
	for e in battle.units:
		if e.team == team or not e.alive or e.unavailable():continue
		var score: float = e.max_hp * maxf(1, UnitStatTable.damage_stat(e, UnitStatTable.main_kind(e.data.type_id)))
		if score > best_score:best_score = score;best = e
	if best == null:return
	var hunters: Array = battle.units.filter(func(v):return v.alive and v.team == team and MARKSMAN in of(v.data.type_id))
	var from: Vector2 = hunters[0].position if not hunters.is_empty() else best.position
	StatusController.stun(best, float(DEFS[MARKSMAN].suppress[step - 1]))
	battle.emit_combat_event(&"hunter_suppress", best.position, {"from": CharacterPersistence.point(from), "actor_id": best.battle_id, "time": float(DEFS[MARKSMAN].suppress[step - 1])})
## 소멸: the offered units leave the guild (their items go back to the inventory). 대전 settles
## each player's guild in turn, so only this guild's ids leave the list.
static func settle_jet(guild: GuildManager, battle) -> void:
	if not is_instance_valid(battle) or guild == null:return
	var rest: Array = []
	for id in battle.get_meta("jet_gone", []):
		if guild.get_member(id) == null:rest.append(id);continue
		for item in InventoryService.new(guild.state).equipped(id):item.equipped_to_member_id = ""
		guild.state.guild_members.erase(id)
		guild.state.last_formation.entries = guild.state.last_formation.entries.filter(func(entry):return entry.member_id != id)
	if rest.is_empty():battle.remove_meta("jet_gone")
	else:battle.set_meta("jet_gone", rest)
## 부름: the third fallen 신앙 unit of a side starts the gathering at the field's middle; after
## APOSTLE_GATHER s a cross of light bursts and the 사도 stands there. Its stats: its own, plus
## APOSTLE_SHARE of every 신앙 unit of its side, times the step's DEFS apostle, then every stat
## +APOSTLE_PER_OFFERING per 재물; one random item of each of the three fallen. While it gathers
## (and until the 사도 joins) the side stays in the fight.
const APOSTLE_DEATHS: int = 3
const APOSTLE_GATHER: float = 3.5
const APOSTLE_SHARE: float = .10
const APOSTLE_PER_OFFERING: float = .006
static func apostle_point() -> Vector2:return Vector2.ONE * MovementController.max_position() * .5
static func gathering(battle, team: int) -> bool:return battle.synergy_counts.has("apostle_gather_%d" % team)
static func _jet_death(u) -> void:
	var b = u.battle
	if not is_instance_valid(b) or not b.synergy_tiers.get(u.team, {}).has(JET):return
	if not u.data.type_id in DEFS[JET].units or u.character_specific_state.has("mirrorOf"):return
	var key: String = "jet_dead_%d" % u.team;var dead: Array = b.get_meta(key, [])
	if dead.size() >= APOSTLE_DEATHS or dead.has(u.battle_id):return
	dead.append(u.battle_id);b.set_meta(key, dead)
	if dead.size() == APOSTLE_DEATHS:
		b.synergy_counts["apostle_gather_%d" % u.team] = APOSTLE_GATHER
		b.emit_combat_event(&"apostle_gather", apostle_point(), {"team": u.team, "time": APOSTLE_GATHER})
static func _gathers(battle, delta: float) -> void:
	for key in battle.synergy_counts.keys():
		if not String(key).begins_with("apostle_gather_"):continue
		battle.synergy_counts[key] = float(battle.synergy_counts[key]) - delta
		if float(battle.synergy_counts[key]) > 0:continue
		battle.synergy_counts.erase(key);_summon_apostle(battle, int(String(key).trim_prefix("apostle_gather_")))
static func apostle_stats(battle, team: int) -> UnitCombatStats:
	var data: UnitData = CharacterCatalog.all()[CharacterCatalog.APOSTLE];var stats: UnitCombatStats = UnitCombatStats.from_table(data)
	for f in battle.units:
		if f.team != team or not f.data.type_id in DEFS[JET].units or f.combat_stats == null or f.character_specific_state.has("mirrorOf"):continue
		var c: UnitCombatStats = f.combat_stats
		stats.max_hp += c.max_hp * APOSTLE_SHARE;stats.physical_damage += c.physical_damage * APOSTLE_SHARE;stats.magic_damage += c.magic_damage * APOSTLE_SHARE
		stats.defense += c.defense * APOSTLE_SHARE;stats.physical_defense += c.physical_defense * APOSTLE_SHARE;stats.magic_defense += c.magic_defense * APOSTLE_SHARE
	var k: float = float(DEFS[JET].apostle[int(battle.synergy_tiers.get(team, {}).get(JET, 1)) - 1])
	stats.max_hp *= k;stats.physical_damage *= k;stats.magic_damage *= k;stats.defense *= k;stats.physical_defense *= k;stats.magic_defense *= k
	stats.scale_all(1 + APOSTLE_PER_OFFERING * int(battle.synergy_counts.get("offerings_%d" % team, 0)))
	for id in battle.get_meta("jet_dead_%d" % team, []):
		var f = battle.find_unit(int(id))
		var worn: Array = f.combat_stats.items.filter(func(i):return i is ItemData) if f != null and f.combat_stats != null else []
		if not worn.is_empty():stats.add_item_live(worn[battle.rng.randi_range(0, worn.size() - 1)])
	stats.max_hp = roundf(stats.max_hp);stats.level = -1
	return stats
static func _summon_apostle(battle, team: int) -> void:
	var dead: Array = battle.get_meta("jet_dead_%d" % team, []);var source = battle.find_unit(int(dead[-1])) if not dead.is_empty() else null
	if source == null:return
	battle.emit_combat_event(&"apostle_burst", apostle_point(), {"team": team})
	battle.spawn_queue.append({"source": source, "at": apostle_point(), "stats": apostle_stats(battle, team), "state": {"apostle": 1.0}, "push": Vector2.ZERO, "data": CharacterCatalog.all()[CharacterCatalog.APOSTLE]})
## The offering itself (BattleManager's first step).
static func finish_offering(battle) -> void:
	var victims: Array = battle.get_meta("jet_victim");battle.remove_meta("jet_victim")
	for pair in victims:
		var victim = battle.find_unit(int(pair[0]))
		if victim == null or not victim.alive:continue
		battle.emit_combat_event(&"jet_offering", victim.position, {"actor_id": victim.battle_id, "stacks": int(pair[1])})
		victim.invincible_remaining = 0;victim.receive_damage(victim.current_hp + victim.shield_hp + 1, null)

## 도시의 영웅 일당 보상: [lowest stack, gold, tokens, [grade, count]...] — the highest row the stack reaches.
const SALARY_PAY = [[90, 8000, 20, [[&"ancient", 2], [&"legendary", 6]]], [70, 5000, 15, [[&"ancient", 3], [&"legendary", 1]]], [50, 3000, 10, [[&"legendary", 4]]], [30, 2000, 0, [[&"legendary", 2]]], [20, 1000, 0, [[&"epic", 3]]], [10, 600, 0, [[&"mixed", 3]]], [5, 600, 0, []], [1, 200, 0, []]]
static func salary(run: RunState) -> int:return int(run.synergy_state.get("salary", 0))
## 도시의 영웅 일당: earned after every battle with it on, by the result. Tower: a win 1, a boss win 5,
## a loss 3, +2 per fallen ally. 대전: a win 3, a loss 6. Steps 4 and 7 add `extra` (대전 `extra_pvp`)
## to every part, and only then pay for kills: `extra` per 2 foes beaten (대전: per foe). Returns {text} ({} when nothing).
const CITY_CHEER: float = .02
const FATIGUE_TOWER: float = .03
const FATIGUE_PVP: float = .05
static func fatigue(run: RunState) -> int:return int(run.synergy_state.get("fatigue", 0))
static func settle_city(guild: GuildManager, battle, end_reason: int, room: RoomState, _rng: RandomNumberGenerator, team: int = 0, pvp: bool = false) -> Dictionary:
	var run: RunState = guild.state;var stack: int = salary(run)
	var step: int = int(battle.synergy_tiers.get(team, {}).get(CITY, 0)) if is_instance_valid(battle) else 0
	if step <= 0 or not end_reason in [BattleEndReason.Value.VICTORY, BattleEndReason.Value.DEFEAT, BattleEndReason.Value.RETREAT]:return {}
	var won: bool = end_reason == BattleEndReason.Value.VICTORY;var extra: int = int(DEFS[CITY].extra_pvp[step - 1] if pvp else DEFS[CITY].extra[step - 1])
	var beaten: int = battle.units.filter(func(u):return not u.alive and u.team != team and u.original_team != team).size()
	var add: int
	if pvp:add = (3 if won else 6) + extra + beaten * extra
	else:
		var fallen: int = battle.units.filter(func(u):return not u.alive and u.original_team == team and not u.source_member_id.is_empty()).size()
		var boss: bool = won and room != null and room.room_type == RoomType.BOSS
		add = (5 if boss else 1 if won else 3) + extra + (beaten / 2) * extra + fallen * (2 + extra)
	run.synergy_state["salary"] = stack + add
	return {"text": "일당 +%d (%d)" % [add, stack + add], "paid": false}
## 대전: 일당 청산 pays this many times the row's gold and tokens.
const SALARY_PVP: int = 2
## 일당 청산: the whole stack pays its SALARY_PAY row and 피로 clears. Returns the reward text.
static func cash_out(run: RunState, rng: RandomNumberGenerator, pvp: bool = false) -> String:
	var stack: int = salary(run)
	run.synergy_state["salary"] = 0;run.synergy_state["fatigue"] = 0
	if stack <= 0:return ""
	var row: Array = SALARY_PAY[-1]
	for r in SALARY_PAY:
		if stack >= int(r[0]):row = r;break
	var pay: int = SALARY_PVP if pvp else 1
	run.gold += int(row[1]) * pay;run.tokens += int(row[2]) * pay
	var parts: Array = ["골드 +%d G" % (int(row[1]) * pay)]
	if int(row[2]) > 0:parts.append("토큰 +%d" % (int(row[2]) * pay))
	var items: Array = []
	for pair in row[3]:
		for n in range(int(pair[1])):items.append(_salary_item(run, pair[0], rng))
	var given: Array = items.filter(func(k):return k != &"")
	for k in given:InventoryService.new(run).give(k)
	if not given.is_empty():parts.append("아이템 %d개" % given.size())
	var missing: int = items.size() - given.size()
	if missing > 0:run.gold += missing * 900;parts.append("(남은 전설 대신 +%d G)" % (missing * 900))
	return "일당 %d 청산 · %s" % [stack, " · ".join(parts)]
## 일당 유지: no reward; the 도시의 영웅 units gain 피로 1, and every other living unit of the guild may
## add 1 일당 (KEEP_CHANCE by grade: 일반 · 고급 2%, 희귀 4%, 영웅 7%, 전설 15%). Returns the 일당 added.
const KEEP_CHANCE = [.02, .02, .04, .07, .15]
static func keep_salary(run: RunState, rng: RandomNumberGenerator) -> int:
	run.synergy_state["fatigue"] = fatigue(run) + 1
	var gained: int = 0
	for m in run.guild_members.values():
		if not m.is_alive() or m.unit_type_id in CharacterCatalog.TOWER_TYPES or CITY in of(m.unit_type_id):continue
		if rng.randf() < float(KEEP_CHANCE[UnitRarity.tier(m.unit_type_id) - 1]):gained += 1
	run.synergy_state["salary"] = salary(run) + gained
	return gained
## Damage taken from 피로 (도시의 영웅 units only).
static func fatigue_taken(unit) -> float:
	if not is_instance_valid(unit.battle) or not CITY in of(unit.data.type_id):return 1.0
	return 1 + float(unit.battle.synergy_counts.get("fatigue_%d" % unit.team, 0))
## One salary item: 고대 straight from its pool; 전설 never one the run already owns ("" when none left).
static func _salary_item(run: RunState, grade: StringName, rng: RandomNumberGenerator) -> StringName:
	if grade == &"ancient":
		var pool: Array = ItemCatalog.POOLS[&"ancient"];return pool[rng.randi_range(0, pool.size() - 1)]
	var odds: Dictionary = {&"common": 50.0, &"rare": 35.0, &"epic": 15.0} if grade == &"mixed" else {grade: 100.0}
	var picked: Array[StringName] = ItemRewards.roll(rng, odds, 1, ItemRewards.owned_legendaries(run))
	return picked[0] if not picked.is_empty() else &""

## 마법 토큰: earned when a battle with 마법길드 on ends; after any battle with it on (won or lost) the
## 마법 토큰 상점 opens (until the next battle). 1 마법 토큰 ≈ 50 G, 5 ≈ 1 토큰.
const MAGIC_GOLD: float = 50.0
const MAGIC_PER_TOKEN: int = 5
## 마나 가디언's 마나 압축: max HP every 마법 토큰 spent adds to each 마나 가디언 in the guild, for good
## (run.synergy_state.mana_hp: member id → HP).
const MANA_HP_PER_TOKEN: float = 10
static func mana_hp(run: RunState, member_id: String) -> float:return float(run.synergy_state.get("mana_hp", {}).get(member_id, 0))
static func spend_magic_tokens(guild: GuildManager, amount: int) -> void:
	var run: RunState = guild.state
	run.synergy_state["magic_tokens"] = magic_tokens(run) - amount
	MagicShopRules.on_spend(run, amount)
	var grown: Dictionary = run.synergy_state.get("mana_hp", {})
	for m in guild.all_members().filter(func(v):return v.unit_type_id == CharacterCatalog.MANA_GUARDIAN):
		var add: float = amount * MANA_HP_PER_TOKEN
		grown[m.member_id] = mana_hp(run, m.member_id) + add
		run.synergy_state["mana_hp"] = grown
		if m.is_alive():m.current_hp += add
static func magic_tokens(run: RunState) -> int:return int(run.synergy_state.get("magic_tokens", 0))
static func magic_shop(run: RunState) -> Dictionary:return run.synergy_state.get("magic_shop", {})
## In 대전 (multi, MULTI_MAGIC_FACTOR) the tokens are doubled.
const MULTI_MAGIC_FACTOR: int = 2
static func settle_magic(guild: GuildManager, battle, end_reason: int, room: RoomState, rng: RandomNumberGenerator, team: int = 0, factor: int = 1) -> Dictionary:
	var run: RunState = guild.state;var out: Dictionary = {}
	var step: int = int(battle.synergy_tiers.get(team, {}).get(MAGIC, 0)) if is_instance_valid(battle) else 0
	if step > 0:
		var won: bool = end_reason == BattleEndReason.Value.VICTORY
		var add: int = int(DEFS[MAGIC].tokens_win[step - 1] if won else DEFS[MAGIC].tokens_loss[step - 1]) * factor
		run.synergy_state["magic_tokens"] = magic_tokens(run) + add
		out.text = "마법 토큰 +%d (%d)" % [add, magic_tokens(run)]
	if step > 0 and magic_tokens(run) > 0:
		run.synergy_state["magic_shop"] = {"open": true, "offers": MagicShopRules.stock(run, rng, guild)}
		out.shop = true
	return out
## An offer's price in 마법 토큰 (MagicShopRules.price).
static func magic_price(o: Dictionary) -> int:return MagicShopRules.price(o)
## Buys one offer of the open shop (MagicShopRules.buy). Returns {ok, code, text}.
static func magic_buy(guild: GuildManager, offer_id: String, content: TowerContentService, member_id: String = "") -> Dictionary:
	return MagicShopRules.buy(guild, offer_id, content, member_id)
## 크리스마스: a gift after every battle (won, lost or left). [kind, weight %, amount]; at step 2
## (4 units) the amounts double, items are a grade higher and the heal is larger.
const GIFTS = [[&"gold", 41.0, 150], [&"gold", 10.0, 350], [&"tokens", 20.0, 1], [&"tokens", 7.0, 3], [&"item_common", 4.0, 1], [&"item_rare", 1.5, 1], [&"item_epic", 1.0, 1], [&"item_legendary", .5, 1], [&"card", 5.0, 1], [&"heal", 10.0, .3]]
const GIFT_GRADES = [&"common", &"rare", &"epic", &"legendary"]
## Rolls and gives the gift; returns {kind, text} ({} without the synergy).
static func christmas_gift(guild: GuildManager, battle, rng: RandomNumberGenerator, team: int = 0) -> Dictionary:
	if not is_instance_valid(battle):return {}
	var step: int = int(battle.synergy_tiers.get(team, {}).get(CHRISTMAS, 0))
	if step <= 0:return {}
	var pick: float = rng.randf() * 100.0;var gift: Array = GIFTS[0]
	for row in GIFTS:
		pick -= float(row[1])
		if pick < 0:gift = row;break
	var kind: StringName = gift[0];var big: bool = step >= 2
	match kind:
		&"gold":
			var gold: int = int(gift[2]) * (2 if big else 1);guild.state.gold += gold
			return {"kind": kind, "text": "골드 +%d G" % gold}
		&"tokens":
			var tokens: int = int(gift[2]) * (2 if big else 1);guild.state.tokens += tokens
			return {"kind": kind, "text": "토큰 +%d" % tokens}
		&"card":
			var names: Array = []
			for n in range(2 if big else 1):names.append(StrategyCardCatalog.get_card(guild.state.give_strategy_card(StrategyCardCatalog.roll(rng, StrategyCardCatalog.banned(guild.state))).kind).display_name)
			return {"kind": kind, "text": "전략카드 " + " · ".join(names)}
		&"heal":
			var share: float = float(gift[2]) * (2 if big else 1)
			for m in guild.living_members():GuildMemberCombatStats.heal(guild, m, guild.member_max_hp(m) * share)
			return {"kind": kind, "text": "모든 생존 유닛 HP +%d%%" % roundi(share * 100)}
	# An item of the rolled grade (a grade higher at step 2); 전설 already owned never comes again.
	var grade: StringName = StringName(String(kind).trim_prefix("item_"))
	if big:grade = GIFT_GRADES[mini(GIFT_GRADES.find(grade) + 1, GIFT_GRADES.size() - 1)]
	var picked: Array[StringName] = ItemRewards.roll(rng, {grade: 100.0}, 1, ItemRewards.owned_legendaries(guild.state))
	if picked.is_empty():guild.state.gold += 500;return {"kind": &"gold", "text": "골드 +500 G"}
	InventoryService.new(guild.state).give(picked[0])
	return {"kind": kind, "text": "%s %s" % [ItemCatalog.grade_name(picked[0]), ItemCatalog.get_item(picked[0]).display_name]}
## 찬란한 혜성 (환상): after each turning point, 1 comet (+1 per DEFS comet_per 신성, at most
## COMET_MAX) falls near a random enemy: `comet_share` of the strongest 환상 unit's basic damage to
## every enemy within `comet_radius` (against its defense); each enemy hit gives 1 신성 (at most COMET_HITS a comet).
## In the tower the 신성 stays with the run.
const COMET_FALL: float = .9
const COMET_GAP: float = .25
const COMET_HITS: int = 4
const COMET_MAX: int = 10
## 대전: 신성 from a comet counts double.
const COMET_PVP: int = 2
static func divinity(run: RunState) -> int:return int(run.synergy_state.get("divinity", 0))
static func light_comets(battle, team: int) -> void:
	var step: int = int(battle.synergy_tiers.get(team, {}).get(LIGHT, 0))
	if step <= 0 or battle.finished:return
	var foes: Array = battle.units.filter(func(v):return v.alive and v.team != team and not v.unavailable())
	var own: Array = battle.units.filter(func(v):return v.alive and v.team == team and LIGHT in of(v.data.type_id))
	if foes.is_empty() or own.is_empty():return
	own.sort_custom(func(a, b):return UnitStatTable.raw(a, &"basic") * CombatRules.attack_factor(a) > UnitStatTable.raw(b, &"basic") * CombatRules.attack_factor(b))
	var source = own[0];var d: Dictionary = DEFS[LIGHT];var i: int = step - 1
	var count: int = mini(COMET_MAX, 1 + int(battle.synergy_counts.get("divinity_%d" % team, 0)) / int(d.comet_per[i]))
	var radius: float = float(d.comet_radius[i]);var damage: float = roundf(UnitStatTable.raw(source, &"basic") * CombatRules.attack_factor(source) * float(d.comet_share[i]))
	for n in range(count):
		var foe = foes[battle.rng.randi_range(0, foes.size() - 1)]
		var point: Vector2 = foe.position + Vector2.from_angle(battle.rng.randf() * TAU) * battle.rng.randf() * radius * .6
		point = point.clamp(Vector2(40, 40), Vector2(ArenaMap.side - 40, ArenaMap.side - 40))
		var t: float = COMET_FALL + n * COMET_GAP
		battle.synergy_bombs.append({"t": t, "point": point, "team": team, "damage": damage, "radius": radius, "comet": true, "actor": source.actor_id()})
		battle.emit_combat_event(&"light_comet_fall", point, {"radius": radius, "time": t, "fall": COMET_FALL, "team": team})
static func _comet_blast(battle, comet: Dictionary) -> void:
	var team: int = int(comet.team);var source = battle.find_actor(String(comet.actor))
	if source == null or not is_instance_valid(source) or not source.alive:
		var side: Array = battle.units.filter(func(u):return u.alive and u.team == team)
		if side.is_empty():return
		source = side[0]
	var hits: int = 0
	for v in battle.units.duplicate():
		if v.alive and v.team != team and not v.unavailable() and v.position.distance_to(comet.point) <= float(comet.radius) + 20 * v.combat_scale():
			battle.damage_resolver.resolve(source, v, float(comet.damage), {"dmg": &"basic", "plain": true, "light_comet": true, "critical": false, "impulse": 0});hits += 1
			if v.alive:KnockbackController.apply(v, (v.position - comet.point).normalized() * 220, source)
	var gained: int = mini(hits, COMET_HITS) * (COMET_PVP if String(battle.room_id).begins_with("pvp:") else 1);var key: String = "divinity_%d" % team
	battle.synergy_counts[key] = int(battle.synergy_counts.get(key, 0)) + gained
	if gained > 0 and battle.has_meta("divinity_run_%d" % team):
		var run: RunState = battle.get_meta("divinity_run_%d" % team);run.synergy_state["divinity"] = divinity(run) + gained
	if gained > 0 and team == 0:battle.set_meta("light_result", int(battle.get_meta("light_result", 0)) + gained)
	battle.emit_combat_event(&"light_comet_blast", comet.point, {"radius": comet.radius, "gained": gained, "stacks": int(battle.synergy_counts[key])})
## 열정 (강인한 결의): a won battle gives every unit that fought in it (fallen ones too) EXP.
## Returns the EXP each got (0: none).
static func settle_victory(guild: GuildManager, result: BattleResult, battle, team: int = 0) -> int:
	if result.end_reason != BattleEndReason.Value.VICTORY or not is_instance_valid(battle):return 0
	var step: int = int(battle.synergy_tiers.get(team, {}).get(RESOLVE, 0))
	if step <= 0:return 0
	var gained: int = int(DEFS[RESOLVE].exp[step - 1])
	for id in result.participating_member_ids:
		var m: GuildMemberState = guild.get_member(id)
		if m == null:continue
		var old_max: float = guild.member_max_hp(m);m.add_exp(gained)
		if m.is_alive():GuildMemberCombatStats.heal(guild, m, maxf(0, guild.member_max_hp(m) - old_max))
	return gained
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
	var ring := points.duplicate();ring.append(points[0])
	var width: float = maxf(1.2, radius * .1)
	if not lit:
		canvas.draw_colored_polygon(points, Color("0d1322"))
		canvas.draw_colored_polygon(inner, Color(col, .18))
		canvas.draw_polyline(ring, Color(col, .45), width, true)
	else:
		# 0.116.152: 메인 is two matching colours (MAIN_DUO: top, bottom) with a glow; 보조 is silver
		# its muted colour glows into from below. The outer line brightens toward the bottom, the
		# dark band under it darkens toward the bottom, and a tint rises in the face.
		var main: bool = is_main(key)
		var duo: Array = MAIN_DUO.get(key, [col, _hue(col, -.06)])
		var c1: Color = duo[0];var c2: Color = duo[1]
		var soft: Color = Color.from_hsv(col.h, col.s * .38, minf(1, col.v * .92))
		if main:
			VfxArt.glow(canvas, center, radius * 1.75, c1, .32);VfxArt.glow(canvas, center + Vector2(0, radius * .4), radius * 1.4, c2, .3)
		else:VfxArt.glow(canvas, center + Vector2(0, radius * .35), radius * 1.4, soft, .22)
		var band_top: Color = c1.darkened(.45) if main else Color("3a404c").lerp(soft.darkened(.4), .25)
		var band_bottom: Color = c2.darkened(.74) if main else Color("15181f").lerp(soft.darkened(.6), .3)
		canvas.draw_polygon(points, _shade(points, center, radius, band_top, band_bottom))
		var face_top: Color = c1.lightened(.14) if main else Color("c3c9d3").lerp(soft, .12)
		var face_bottom: Color = c2.darkened(.06) if main else Color("7d8696").lerp(soft, .62)
		canvas.draw_polygon(inner, _shade(inner, center, radius, face_top, face_bottom))
		var rise: Color = Color(c2.lightened(.12), .45) if main else Color.from_hsv(fposmod(col.h - .05, 1), col.s * .4, minf(1, col.v), .45)
		canvas.draw_polygon(inner, _rise(inner, center, radius, rise))
		# A soft sheen over the top of the face.
		canvas.draw_polygon(inner, _shade(inner, center, radius, Color(1, 1, 1, .16), Color(1, 1, 1, 0)))
		var line_top: Color = c1.lightened(.35) if main else Color("dde2ea")
		var line_bottom: Color = c2.lightened(.55) if main else _hue(soft, .02).lightened(.4)
		canvas.draw_polyline_colors(ring, _shade(ring, center, radius, line_top, line_bottom), width * (1.1 if main else 1.0), true)
	var ink: Color = Color("0b1020") if lit else Color(col, .7)
	# The synergy's one-colour emblem (assets/ui/synergy); the glyph letter when it has none.
	var icon: Texture2D = icon_of(key)
	if icon != null:
		var side: float = radius * 1.28
		canvas.draw_texture_rect(icon, Rect2(center - Vector2.ONE * side * .5, Vector2.ONE * side), false, ink);return
	var glyph: String = DEFS[key].glyph if DEFS.has(key) else "?"
	var fs: int = font_size if font_size > 0 else int(radius * .95)
	var font: Font = ArenaUI.heading_font()
	var w: float = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	canvas.draw_string(font, center + Vector2(-w * .5, fs * .36), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
## Vertex colours for a top-to-bottom gradient over `points` (`top` above, `bottom` below).
static func _hue(c: Color, shift: float) -> Color:return Color.from_hsv(fposmod(c.h + shift, 1), c.s, c.v, c.a)
## Vertex colours for `tint` strongest at the bottom of `points`, gone above the middle.
static func _rise(points: PackedVector2Array, center: Vector2, radius: float, tint: Color) -> PackedColorArray:
	var out := PackedColorArray()
	for p in points:out.append(Color(tint, tint.a * clampf((p.y - center.y) / (radius * .78), 0, 1)))
	return out
static func _shade(points: PackedVector2Array, center: Vector2, radius: float, top: Color, bottom: Color) -> PackedColorArray:
	var out := PackedColorArray()
	for p in points:out.append(top.lerp(bottom, clampf((p.y - center.y) / (radius * 1.6) + .5, 0, 1)))
	return out
## 0.116.152: each 메인 시너지 badge's two colours (top, bottom).
const MAIN_DUO: Dictionary = {
	GLADIATOR: [Color("ff9a3c"), Color("ffd84a")], WILD: [Color("6fdc5a"), Color("3aa8e0")],
	LIGHT: [Color("ffb8d6"), Color("a6dcff")], FORBIDDEN: [Color("ff3b46"), Color("3a1118")],
	CITY: [Color("4aa0ff"), Color("4ee6e0")], JET: [Color("a77bff"), Color("ff4a5a")],
	MAGIC: [Color("4aa8ff"), Color("8a5cff")], SQUAD: [Color("9cc24a"), Color("3fbf9a")],
	MONSTER: [Color("e8903a"), Color("c8403a")], WATCHER: [Color("eef2fa"), Color("8fc0ff")],
	ECHO: [Color("5fe0c8"), Color("5f9cff")], RULER: [Color("9c6bff"), Color("e86bff")],
	MARKSMAN: [Color("eab452"), Color("ff7a3a")], RUIN: [Color("b04adf"), Color("ff4a6a")],
	SINGULARITY: [Color("7a52ff"), Color("2fc8ff")]}
static var _icons: Dictionary = {}
static func icon_of(key: StringName) -> Texture2D:
	if not _icons.has(key):
		# 0.116.148: the new PNG emblems first, the older SVG ones for the rest.
		var png: String = "res://assets/ui/synergy/%s.png" % key
		var path: String = png if ResourceLoader.exists(png) else "res://assets/ui/synergy/%s.svg" % key
		_icons[key] = load(path) if ResourceLoader.exists(path) else null
	return _icons[key]

## 금단의 장비: the run's order of the 특수 items (seeded by the run), how many each step gives.
static func forbidden_order(run: RunState) -> Array:
	var rng := RandomNumberGenerator.new();rng.seed = hash(run.run_id + ":forbidden")
	var out: Array = ItemCatalog.SPECIAL.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i);var v = out[i];out[i] = out[j];out[j] = v
	return out
static func forbidden_count(step: int) -> int:
	return 0 if step <= 0 else int(DEFS[FORBIDDEN].gear[mini(step, DEFS[FORBIDDEN].gear.size()) - 1])
## Makes the run's 금단의 장비 match `step` (the deployed units' 금단의 기술 step): gear past the
## count goes away (remembering who wore it), missing gear comes back to that unit when it has a
## free slot, else to the inventory. Returns {changed, first: kinds given for the first time this run}.
static func sync_forbidden(run: RunState, step: int) -> Dictionary:
	var want: Array = forbidden_order(run).slice(0, forbidden_count(step))
	var worn: Dictionary = run.synergy_state.get("forbidden_worn", {})
	var changed: bool = false;var first: Array = []
	for item in run.inventory.duplicate():
		if item.kind in ItemCatalog.SPECIAL and (item.consumed or not item.kind in want):
			if item.equipped_to_member_id.is_empty():worn.erase(String(item.kind))
			else:worn[String(item.kind)] = item.equipped_to_member_id
			run.inventory.erase(item);changed = true
	var inventory := InventoryService.new(run)
	for kind in want:
		if run.inventory.any(func(i):return i.kind == kind):continue
		var item: ItemInstance = inventory.give(kind)
		if item == null:continue
		changed = true
		var member: GuildMemberState = run.guild_members.get(String(worn.get(String(kind), "")))
		if member != null and inventory.equipped(member.member_id).size() < GuildMemberCombatStats.equipment_limit(member):item.equipped_to_member_id = member.member_id
		worn.erase(String(kind))
		var seen: Array = run.synergy_state.get("forbidden_seen", [])
		if not String(kind) in seen:seen.append(String(kind));run.synergy_state["forbidden_seen"] = seen;first.append(kind)
	if changed:run.synergy_state["forbidden_worn"] = worn
	return {"changed": changed, "first": first}

## 행운: extra gold for one enemy killed by the player's side (0 when 행운 is off).
static func kill_gold(battle) -> int:
	var step: int = int(battle.synergy_tiers.get(0, {}).get(LUCK, 0)) if is_instance_valid(battle) else 0
	return int(DEFS[LUCK].kill_gold[step - 1]) if step > 0 else 0
## 행운: the summed luck of the guild units that fought (dead ones too; summons left out).
static func battle_luck(battle) -> float:
	var total: float = 0
	if not is_instance_valid(battle):return total
	for u in battle.units:
		# 운명의 동전: its bearer's luck counts FATE_REWARD times.
		if u.team == 0 and not u.source_member_id.is_empty() and not u.data.type_id in CharacterCatalog.SUMMON_TYPES:total += (u.combat_stats.luck * (ItemTuning.FATE_REWARD if u.combat_stats.has(&"fateCoin") else 1.0)) if u.combat_stats != null else UnitStatTable.BASE_LUCK
	return total
## 행운: a won battle pays a token per LUCK_GOLD held. {tokens, text} or {}.
static func settle_luck(guild: GuildManager, battle, victory: bool, team: int = 0) -> Dictionary:
	if not victory or not is_instance_valid(battle) or int(battle.synergy_tiers.get(team, {}).get(LUCK, 0)) <= 0:return {}
	var tokens: int = floori(float(guild.state.gold) / LUCK_GOLD)
	if tokens <= 0:return {}
	guild.state.tokens += tokens
	return {"tokens": tokens, "text": "행운 토큰 +%d" % tokens}

## 특성 strategy cards in the run's chosen loadout: synergy -> extra count (one per card kind).
static func trait_counts(run: RunState) -> Dictionary:
	var out: Dictionary = {}
	if run == null:return out
	var seen: Dictionary = {}
	for id in run.card_loadout:
		var card: StrategyCardInstance = run.get_strategy_card(id)
		if card == null or not StrategyCardCatalog.TRAITS.has(card.kind) or seen.has(card.kind):continue
		seen[card.kind] = true
		var key: StringName = StrategyCardCatalog.TRAITS[card.kind][0];out[key] = int(out.get(key, 0)) + 1
	return out
## 특성 strategy cards: their damage tag +`amount` for the player's units.
static func trait_points(source, tags: Array) -> float:
	if not is_instance_valid(source) or not is_instance_valid(source.battle) or source.team != source.original_team or source.source_member_id.is_empty() or ItemEffects.card_immune(source):return 0.0
	var points: float = 0
	for kind in BattlePassives.active(source.battle, source.team):
		if StrategyCardCatalog.TRAITS.has(kind) and StrategyCardCatalog.TRAITS[kind][1] != &"" and StrategyCardCatalog.TRAITS[kind][1] in tags:points += roundf(StrategyCardCatalog.get_card(kind).amount * 100)
	return points

## 감시탑 front row: board x past this (the deployment zone's right half, toward the enemy).
const TOWER_SPLIT: float = 210.0
## A 감시탑 at `point` (arena) of `team` stands in the front row.
static func tower_front(point: Vector2, team: int) -> bool:
	return side_point(point * ArenaMap.BOARD / ArenaMap.side, team).x > TOWER_SPLIT
## 백색 눈 (감시자): how many 감시탑 the step allows (0 when off).
static func tower_count(step: int) -> int:return int(DEFS[WATCHER].towers[step - 1]) if step > 0 else 0
## The 감시자 step of the units in `entries` (deployment entries; 감시탑 never count).
static func watcher_step(guild: GuildManager, entries: Array) -> int:
	var types: Array = []
	for e in entries:
		var m: GuildMemberState = guild.get_member(e.member_id)
		if m != null:types.append(m.unit_type_id)
	return tier(WATCHER, int(counts(types).get(WATCHER, 0)))
## 백색 눈: the guild gets 감시탑 up to the step's count (kept once won, with their levels and gear).
## Returns the newly made members.
static func sync_watch(guild: GuildManager, step: int) -> Array:
	var made: Array = []
	var have: int = guild.all_members().filter(func(m):return m.unit_type_id == CharacterCatalog.WATCH_TOWER).size()
	for i in range(maxi(0, tower_count(step) - have)):
		var m: GuildMemberState = guild.create_member(CharacterCatalog.WATCH_TOWER)
		if m != null:made.append(m)
	return made

