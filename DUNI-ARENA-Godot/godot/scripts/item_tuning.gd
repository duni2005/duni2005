class_name ItemTuning
extends RefCounted
## Every item probability, price and number in one place. ItemCatalog builds the items from
## these, ItemRewards rolls them, ItemEffects runs them in battle.

# ---- Grades ----
## Grade order, lowest first. legacy = old saves only, never handed out.
const GRADES: Array[StringName] = [&"common", &"rare", &"epic", &"legendary", &"ancient"]
const GRADE_NAMES = {&"common":"일반", &"rare":"희귀", &"epic":"영웅", &"legendary":"전설", &"ancient":"고대", &"special":"특수", &"legacy":"구형"}
const GRADE_COLORS = {&"common":Color("aab4c8"), &"rare":Color("5fb0ff"), &"epic":Color("b884ff"), &"legendary":Color("ffc34a"), &"ancient":Color("ff4f6d"), &"special":Color("e04cff"), &"legacy":Color("8a8fa8")}
## Card frame per grade, like the unit rarity frame: border alpha, wash alpha, a thick border
## from 영웅 up, and a light running round the border (gold for 전설, crimson for 고대).
const FRAME = {
	&"common":{"border":.55, "wash":.05, "thick":false, "glint":Color(0, 0, 0, 0)},
	&"rare":{"border":.7, "wash":.09, "thick":false, "glint":Color(0, 0, 0, 0)},
	&"epic":{"border":.85, "wash":.13, "thick":true, "glint":Color(0, 0, 0, 0)},
	&"legendary":{"border":.95, "wash":.16, "thick":true, "glint":Color(1, .92, .6)},
	&"ancient":{"border":.95, "wash":.17, "thick":true, "glint":Color(1, .55, .6)},
	&"special":{"border":.95, "wash":.18, "thick":true, "glint":Color(.95, .5, 1)},
	&"legacy":{"border":.4, "wash":0.0, "thick":false, "glint":Color(0, 0, 0, 0)},
}

# ---- Prices (shop) and selling ----
## 금단의 장비 공허의 활: the bearer dies at or under this share of its HP.
const VOID_BOW_HP: float = .2
## Shop price by grade (0.99.72: one price per grade, 일반 included).
## Damage lines by grade (flat 물리 / 마법 피해; an item with both gets DUAL_DAMAGE_SHARE of it on
## each) and the factor on its tag points (rounded to 5), so higher grades keep up with grown units.
const GRADE_DAMAGE = {&"common":6, &"rare":12, &"epic":20, &"legendary":30, &"ancient":40}
const DUAL_DAMAGE_SHARE: float = .7
const GRADE_TAG_SCALE = {&"common":1.0, &"rare":1.6, &"epic":2.0, &"legendary":2.0, &"ancient":1.6}
const GRADE_PRICES = {&"common":100, &"rare":300, &"epic":700, &"legendary":1500, &"ancient":1500}
## Removed combined items refund what their two materials cost before 0.99.72.
const BASIC_PRICES = {&"leatherArmor":120, &"verdantStone":120, &"warmNecklace":120, &"woodSword":130, &"staff":130, &"ether":140, &"redThorn":140, &"currentOrb":160, &"hawkFeather":160, &"magicCloak":120, &"sturdyShield":120, &"scopeLens":150}
## Blacksmith 판매: any item, this share of the shop price.
const SELL_RATE: float = .5

# ---- Blacksmith 강화 ----
const ENHANCE_GRADES: Array[StringName] = [&"common", &"rare", &"epic", &"legendary"]
const ENHANCE_COSTS = [200, 330, 530, 800, 1200]
const ENHANCE_BOOST = [0.0, .1, .2, .3, .4, .6]
const MAX_ENHANCE: int = 5

# ---- Drop table by floor (1-based floors, inclusive) ----
## Grade odds (%) by tower progress; a grade is rolled first, then an item of it, evenly.
const FLOOR_ODDS = [
	{"floors":[1, 3], "common":69.5, "rare":25, "epic":5, "legendary":.5},
	{"floors":[4, 6], "common":55, "rare":32, "epic":11, "legendary":2},
	{"floors":[7, 9], "common":42, "rare":35, "epic":18, "legendary":5},
	{"floors":[10, 12], "common":32, "rare":36, "epic":24, "legendary":8},
	{"floors":[13, 15], "common":25, "rare":35, "epic":28, "legendary":12},
	{"floors":[16, 18], "common":20, "rare":33, "epic":31, "legendary":16},
	{"floors":[19, 20], "common":15, "rare":31, "epic":34, "legendary":20},
]
## Gambler's roulette "아이템" slot: its own odds, not by floor.
## 멀티 대전: its own grade table by round (a match lasts 6 to 11 rounds, about 9 on average:
## each loss costs 16-20 of 100 player HP). Row n is round n+1; the last row holds from round 9.
const MULTI_ODDS = [
	{"common":58, "rare":30, "epic":8, "legendary":3, "ancient":1},
	{"common":47, "rare":33, "epic":13, "legendary":5, "ancient":2},
	{"common":37, "rare":34, "epic":18, "legendary":8, "ancient":3},
	{"common":29, "rare":33, "epic":23, "legendary":11, "ancient":4},
	{"common":22, "rare":31, "epic":27, "legendary":15, "ancient":5},
	{"common":16, "rare":29, "epic":30, "legendary":19, "ancient":6},
	{"common":12, "rare":26, "epic":31, "legendary":23, "ancient":8},
	{"common":9, "rare":23, "epic":31, "legendary":27, "ancient":10},
	{"common":7, "rare":20, "epic":31, "legendary":30, "ancient":12},
]
const ROULETTE_ODDS = {&"common":80, &"rare":17, &"epic":2, &"legendary":1}

# ---- Rewards ----
## Items offered after a win (pick one), and the lowest grade by room (higher-grade odds keep
## their ratio when lower grades are cut).
const REWARD_CHOICES: int = 3
const REWARD_MIN_GRADE = {&"battle":&"common", &"miniboss":&"rare", &"boss":&"epic"}
## 건너뛰기 pays this instead.
const SKIP_GOLD: int = 50
## Floor conquest "아이템" bonus: one item of at least this grade.
const CONQUEST_MIN_GRADE: StringName = &"epic"
## Shop shelf: this many items (inclusive range), rolled once per room.
const SHOP_ITEMS: Vector2i = Vector2i(3, 5)

# ---- Equipping ----
## 고대: at most this many on one unit.
const ANCIENT_PER_UNIT: int = 1
## Promotion moves the materials' gear onto the lead in this grade order (highest first).
const GEAR_PRIORITY = {&"ancient":5, &"legendary":4, &"epic":3, &"rare":2, &"common":1}

# ---- Item numbers ----
## 0.96 (아이템 재점검): every item of 희귀 and up has stat lines plus one effect, no penalties.
## Stat lines per item (ItemData fields) are in ItemCatalog; the effect numbers are here.
## 일반 (0.94).
const MAGIC_CLOAK_DEFENSE: float = 20
const STURDY_SHIELD_DEFENSE: float = 20
const SCOPE_RANGE: float = .1
## 일반 (0.95).
const FINISHER_ULT: float = .15
const QUILL_PROJECTILE: float = .15
const KNUCKLE_MELEE: float = .15
const POWDER_EXPLOSION: float = .2
const BROAD_AREA: float = .15
const NAIL_DOT: float = .2
const WHETSTONE_CRIT: float = .25
const IRON_HELM_HP: float = .08
const IRON_HELM_ARMOR: float = 6
const WIND_BOOTS_SPEED: float = .12
## 프리즘 조각: one of these elements, fixed when the item is won (seeded), +PRISM_BONUS to it.
const PRISM_ELEMENTS: Array[StringName] = [&"fire", &"ice", &"poison", &"lightning", &"wind", &"light", &"dark"]
const PRISM_BONUS: float = .3

## Item-icon pop over a unit's head when a special effect fires: life, and the gap before the
## same item may pop again on the same unit.
const PROC_ICON_TIME: float = .8
const PROC_ICON_GAP: float = 1.0

# ---- 희귀 ----
const DUELIST_STEP: float = .05
const DUELIST_MAX: float = .3
const VANGUARD_TIME: float = 10
const VANGUARD_TAKEN: float = .7
const ELEMENTALIST_DEALT: float = 1.2
const BERSERK_HP: float = .5
const BERSERK_ATTACK_SPEED: float = .35
const SCOPE_DISTANCE: float = 250
const SCOPE_DEALT: float = .2
const VAMPIRE_LEECH: float = .035
const HUNTER_TIME: float = 3
const HUNTER_ATTACK_SPEED: float = .5
const THORN_REFLECT: float = .25
const BLEED_TIME: float = 3
const BLEED_EVERY: float = .5
const BLEED_SHARE: float = .3
const CHALICE_SHIELD_CAP: float = .2
const CHALICE_SHIELD_TIME: float = 5
## 첫 일격의 반지: every FIRST_STRIKE_EVERY s the next basic attack +FIRST_STRIKE.
const FIRST_STRIKE: float = 1.0
const FIRST_STRIKE_EVERY: float = 8
## 수호의 깃털: dropping under GUARD_FEATHER_HP shields GUARD_FEATHER_SHIELD of max HP, once a battle.
const GUARD_FEATHER_HP: float = .3
const GUARD_FEATHER_SHIELD: float = .25
const GUARD_FEATHER_TIME: float = 8
## 독 바른 단검: a basic attack poisons (1 stack) at this chance.
const POISON_DAGGER_CHANCE: float = .25

# ---- 영웅 ----
const ENCHANT_DEFAULT_ELEMENT: StringName = &"fire"
const OVERCHARGE_REFUND: float = 25
const CHAIN_EVERY: int = 3
const CHAIN_RANGE: float = 200
const ECHO_CHANCE: float = .25
const ECHO_SHARE: float = .5
const ECHO_DELAY: float = .15
const GREATSWORD_EVERY: int = 3
const GREATSWORD_DEALT: float = 1.5
const GREATSWORD_PUSH: float = 420
const COUNTER_SHIELD_TIME: float = 3
## 처형의 낫: an attack on an enemy at SCYTHE_HP or less kills it; elites and bosses take +SCYTHE_ELITE instead.
const SCYTHE_HP: float = .15
const SCYTHE_ELITE: float = .3
const HORN_HEAL: float = .15
## 관통의 송곳 / 무한의 칼날 (critical hits): this share of the target's defense is ignored.
const PIERCE_DEFENSE: float = .3
## 수호의 사슬: the bearer takes GUARD_CHAIN_SHARE of what its nearest ally takes, at half (GUARD_CHAIN_CUT).
const GUARD_CHAIN_SHARE: float = .2
const GUARD_CHAIN_CUT: float = .5
## 약점 간파의 눈: a target the bearer hits takes +WEAK_TAKEN damage from everyone for WEAK_TIME.
const WEAK_TAKEN: float = 1.12
const WEAK_TIME: float = 4
## 원소 폭발석: killing an enemy with element stacks bursts around it and passes 2 stacks of each.
const STONE_RADIUS: float = 100
const STONE_STACKS: int = 2
## 신속의 망토: projectile damage taken.
const SWIFT_PROJECTILE_TAKEN: float = .75

# ---- 전설 ----
const SOVEREIGN_RADIUS: float = 200
const SOVEREIGN_BUFF: float = .1
const SOVEREIGN_TIME: float = 8
const SOVEREIGN_STACKS: int = 3
const GIANT_HP: float = .3
const GIANT_SCALE: float = 1.2
const SANCTUARY_RADIUS: float = 150
const SANCTUARY_TAKEN: float = .8
const STORM_RADIUS: float = 300
const STORM_SHOCK: int = 2
const INFINITY_CRIT: float = .2
const INFINITY_CRIT_DAMAGE: float = .6
const BOWSTRING_PIERCE: int = 4
const BOWSTRING_STEP: float = .15
const ETERNAL_CAP: float = .15
## 암살자의 장막: VEIL_TIME s hidden at the start and after every kill; attacks while hidden x VEIL_STRIKE.
const VEIL_TIME: float = 3
const VEIL_STRIKE: float = 2
## 거목의 심장: heals this share of max HP every second.
const ELDER_REGEN: float = .015
## 생명의 공명: an ultimate heals the bearer and allies around by RESONANCE_HEAL, taking -30% for REGEN_TIME.
const RESONANCE_RADIUS: float = 150
const RESONANCE_HEAL: float = .2
const REGEN_TIME: float = 3
const REGEN_TAKEN: float = .7
## 전쟁의 북: every ally attack speed +DRUM_SPEED, +DRUM_OPENING for the first DRUM_OPENING_TIME s.
const DRUM_SPEED: float = .15
const DRUM_OPENING: float = .3
const DRUM_OPENING_TIME: float = 10
## 피의 성배: allies heal BLOOD_LEECH of their direct damage, the bearer BLOOD_LEECH_SELF.
const BLOOD_LEECH: float = .12
const BLOOD_LEECH_SELF: float = .2
## 원소 왕관: the bearer's element stacks always land, with this many more.
const ELEMENT_CROWN_EXTRA: int = 1

# ---- 고대 ----
## 쌍둥이의 거울: the copy's HP and damage.
const MIRROR_HP: float = .7
const MIRROR_DAMAGE: float = .7
## 모든 스탯 +N% (쌍둥이의 거울, 행운의 주사위 10%; 왕의 왕관 30%): max HP, damage, defenses, speeds.
## 정수 스탯 (0.116.55): max HP / move speed / range % on items become flat points at these bases
## (about a middle unit's Lv.1 values), except the items in KEEP_PERCENT.
const FLAT_HP_BASE: float = 200
const FLAT_SPEED_BASE: float = 100
const FLAT_RANGE_BASE: float = 140
const KEEP_PERCENT: Array[StringName] = [&"giantHeart", &"elderHeart", &"verdantSerum", &"shieldConverter", &"barrageHeart", &"stormWings", &"windGod", &"gunnerSight"]
const ALL_STATS_SMALL: float = .05
const CROWN_STATS: float = .12
## 왕의 왕관: while the bearer lives every ally gets all stats +KING_AURA.
const KING_AURA: float = .05
## 황금 망고: a shield for every ally at the start, healing every MANGO_EVERY s.
const MANGO_SHIELD: float = .15
const MANGO_SHIELD_TIME: float = 10
const MANGO_EVERY: float = 10
const MANGO_HEAL: float = .05
## 시간술사의 시계: a lethal blow sends the bearer back to its HP and place REWIND_BACK s earlier (once).
const REWIND_BACK: float = 5
## 끝없는 모래시계: battles without turning points fill the gauge at the same times.
const HOURGLASS_FIRST: float = 12
const HOURGLASS_EVERY: float = 30
## 탐욕의 황금손: GREED_KILL_GOLD per kill (tower only); attack +GREED_STEP per GREED_PER gold owned.
const GREED_KILL_GOLD: int = 15
const GREED_PER: int = 100
const GREED_STEP: float = .01
const GREED_MAX: float = .5
## 폭주 기관: attack speed +OVERDRIVE_STEP a second, up to OVERDRIVE_MAX.
const OVERDRIVE_STEP: float = .03
const OVERDRIVE_MAX: float = .9
## 행운의 주사위: one stat rolled each battle, +DICE_MIN..DICE_MAX.
const DICE_MIN: float = .6
const DICE_MAX: float = 1.2
const DICE_STATS: Array[String] = ["max_hp", "physical_damage", "magic_damage", "defense", "speed", "attack_speed"]
const DICE_STAT_NAMES = {"max_hp":"최대 HP", "physical_damage":"물리 피해", "magic_damage":"마법 피해", "defense":"방어력", "speed":"이동속도", "attack_speed":"공격속도"}
## 영혼 수확자: every death on the field heals SOUL_HEAL and adds SOUL_GROW max HP and attack.
const SOUL_HEAL: float = .1
const SOUL_GROW: float = .05
## 별의 파편: every STAR_EVERY s meteors fall on STAR_TARGETS random enemies (area STAR_RADIUS).
const STAR_EVERY: float = 8
const STAR_TARGETS: int = 3
const STAR_RADIUS: float = 70
## 저주 인형: reflects this share of all damage taken to the attacker.
const DOLL_REFLECT: float = .3

# ---- 0.97 빌드 지원 아이템 (all numbers are a first draft) ----
## 희귀 · 빌드
const EMBER_BURN: float = 1.5            # 불씨 부싯돌: burn the bearer lit deals x1.5
const FANG_POISON_STACKS: int = 5        # 독니 목걸이: vs poison >= 5 stacks
const FANG_DEALT: float = .2
const FROST_ORB_DEALT: float = .3        # 서리 구슬: vs frozen / frostbitten
const ROD_HOPS: int = 2                  # 피뢰침: chain hops 5 -> 7
const FAN_KEEP: float = .5               # 순풍의 부채: keeps half the gusts when hit
const LAMP_LIGHT_HEAL: float = .2        # 광휘의 등잔: light cycle heal 10% -> 20%
const CLAW_EROSION_TIME: float = 4       # 그림자 손톱: erosion 2 s -> 4 s
const PRACTICE_PARRY_HEAL: float = .08   # 수련용 목검
const WALL_STUN: float = 1.5             # 벽치기 장갑: stun after a slam into a wall or unit
const WALL_STUN_GAP: float = 3           # (the same enemy at most once per this many seconds)
const SHIELD_HAMMER_ATTACK: float = .2   # 방패 대장장이의 망치: attack while shielded
## 희귀 · 시스템
const CUP_HEAL: float = .25              # 승전의 술잔
const PIONEER_GOLD: int = 30             # 개척자의 지도
const RESERVE_STEP: float = .1           # 예비대의 휘장: per battle sat out
const RESERVE_MAX: int = 3
const ROOKIE_EXP: int = 40               # 신참의 배지
## 영웅 · 빌드
const TWIN_SHARE: float = .4             # 쌍발 석궁: the second shot's damage
const KEG_RADIUS: float = 1.3            # 폭발 화약통: explosion radius, knockback
const KEG_PUSH: float = 220
const SPEAR_HP: float = .03              # 거인 사냥 창: target max HP per basic attack
const SPEAR_ELITE_HP: float = .015
const CAPE_DODGE: float = .15            # 결투가의 망토
const CAPE_DODGE_GAP: float = 1.5
const CAPE_ATTACK_SPEED: float = .1
const CAPE_TIME: float = 5
const CAPE_STACKS: int = 3
const HORN_CHARGE_SPEED: float = 820     # 돌격 나팔
const HORN_STUN: float = 2
const CREST_EVERY: float = 6             # 수호 기사의 문장
const CREST_TARGETS: int = 2
const CREST_TIME: float = 3
const SCORE_GAUGE: float = 15            # 궁극의 악보
const SPIRIT_EVERY: float = 2            # 정령 등불
const SPIRIT_RANGE: float = 380
const VENGEANCE_STEP: float = .15        # 복수의 가면: attack and attack speed per fallen ally
## 영웅 · 시스템
const STREAK_STEP: float = .04           # 연승의 띠
const STREAK_MAX: int = 10
const QUILL_POWER: float = 1.5           # 전술가의 깃펜
## 전설 · 빌드
const VOLCANO_BURN_MAX: int = 20         # 화산의 심장
const VOLCANO_RADIUS: float = 110
const VOLCANO_STACKS: int = 4
const PLAGUE_POISON: float = 2           # 역병 군주의 잔
const PERMAFROST_STACKS: int = 6         # 영구 동토의 왕홀
const PERMAFROST_TAKEN: float = 1.25
const THUNDER_EVERY: int = 4             # 뇌신의 망치
const THUNDER_RADIUS: float = 90
const THUNDER_SHOCK: int = 2
const WINGS_MOVE: float = .02            # 폭풍의 날개: move speed per gust stack
const DAWN_HEAL: float = .2              # 여명의 성검
const GAUNTLET_PARRY: float = .15        # 패왕의 건틀릿
const GAUNTLET_RADIUS: float = 120
const GAUNTLET_PUSH: float = 340
const BANNER_RADIUS: float = 170         # 군단장의 깃발
const BANNER_ATTACK: float = .2
const BANNER_TAKEN: float = .9
const GUNNER_EVERY: int = 5              # 포격수의 조준기
const GUNNER_DEALT: float = 2.0
const GUNNER_RADIUS: float = 105
## 전설 · 시스템
const GRAIL_HEAL: float = .15            # 승리의 성배
const HERO_STATS: float = .3             # 용사의 휘장
const HERO_ELITE_DEALT: float = .25
const CONQUEROR_STEP: float = .05        # 정복자의 왕관
const CONQUEROR_MAX: int = 15
## 고대 · 빌드
const RAINBOW_ORDER: Array[StringName] = [&"fire", &"ice", &"lightning", &"poison", &"wind", &"light", &"dark"]
const DRAGON_EVERY: float = 2.5          # 새끼 용의 알: breath period, damage +DRAGON_GROW per stage
const DRAGON_GROW: float = .15
const DRAGON_STAGES: int = 10
const DRAGON_RANGE: float = 260
const GIANT_RING_SCALE: float = 1.5      # 거인의 반지
const GIANT_RING_SPLASH: float = .5
const GIANT_RING_RADIUS: float = 80
const WATCH_EVERY: float = 12            # 시간 도둑의 회중시계
const WATCH_STOP: float = 2
const WATCH_BOSS_STOP: float = 1
const SOUL_TIME: float = 10              # 영혼의 등불
const SOUL_HP: float = .5
const GOOSE_GOLD: int = 30               # 황금 거위
const MIRROR_REFLECT: float = .5         # 거울 방패
const BLACKHOLE_EVERY: float = 10        # 블랙홀 구슬
const BLACKHOLE_TIME: float = 2
const BLACKHOLE_RADIUS: float = 150
const BLACKHOLE_PULL: float = 260
const BEAST_HP: float = .5               # 야수의 가죽
const BEAST_TIME: float = 15
const BEAST_BOOST: float = .4
const BEAST_LEECH: float = .2
## 고대 · 시스템
const LONELY_STEP: float = .1            # 고독한 왕의 검: per empty sortie place
const PACT_GOLD: int = 20                # 계약의 인장 (all stats PACT_STATS while paid)
const PACT_STATS: float = .15
const ROSARY_STEP: float = .08           # 망고 신자의 염주: per mango faith
const ROSARY_WINS: int = 5
## Items whose cost is shown in red when won and when equipped.
const COST_ITEMS: Array[StringName] = [&"huntLicense", &"lastStandSeal", &"pactSeal", &"cardCollector", &"bloodThrone"]
## 태그 아이템 희귀 10 (docs/item_plans/TAG_ITEMS_2026_12.md).
const TRACK_MARK_TIME: float = 4         # 추적 화살깃 [추적 표식]
const TRACK_MARK_TAKEN: float = .12
const TRACK_MARK_COOLDOWN: float = 6
const BLADE_WIND_BLEED: int = 2          # 회전 칼날 [칼날 바람]
const BLADE_WIND_COOLDOWN: float = 3
const PACK_SHIELD: float = .3            # 무리의 목줄 [무리의 결속]
const PACK_SHIELD_TIME: float = 5
const HORSESHOE_CRIT: float = .02        # 행운의 편자 [행운의 일격]: per 10 luck
const SHADOW_STEP_DEALT: float = .4      # 그림자 발걸음 [반격 태세]
const SHADOW_STEP_COOLDOWN: float = 3
const GUARD_CHARM_SHIELD: float = .2     # 수호의 부적 [수호의 가호]
const GUARD_CHARM_HP: float = .5
const GUARD_CHARM_TIME: float = 5
const THIRD_FIST_EVERY: int = 3          # 투사의 건틀릿 [세 번째 주먹]
const THIRD_FIST_DEALT: float = .6
const SHARD_DAMAGE: float = 40           # 반사 조각 [파편 반사]
const SHARD_HP: float = .05
const SHARD_RADIUS: float = 100
const SHARD_COOLDOWN: float = 4
const LUCKY_CHARM_INVINCIBLE: float = 1  # 행운의 부적 [구사일생]
## 태그 아이템 영웅 10.
const HAWK_DEALT: float = .2             # 매의 눈 [매의 공격]
const SCEPTER_GAUGE: float = 15          # 소환사의 홀 [지휘 신호]
const SCEPTER_COOLDOWN: float = 3
const CORE_STORM_TIME: float = 3         # 폭풍 핵 [폭풍의 잔해]
const CORE_STORM_RADIUS: float = 60
const CORE_STORM_EVERY: float = .5
const CORE_STORM_COOLDOWN: float = 8
const TOP_SLOW_TIME: float = 3           # 칼날 팽이 [휘감는 칼날] (둔화 = ElementEffects.SLOW_MOVE)
const TOP_COOLDOWN: float = 5
const PITCH_HP: float = .5               # 칠흑 망토 [어둠 속으로]
const PITCH_TIME: float = 3
const PITCH_EVASION: float = 200
const PITCH_DEALT: float = .3
const GOLD_SHOE_SPEED: float = .03       # 황금 편자 [행운의 리듬]: per 10 luck
const CRYSTAL_TAKEN: float = .8          # 수정 방패 [수정 결계]
const CRYSTAL_SPEED: float = .25
const CRYSTAL_TIME: float = 3
const CRYSTAL_COOLDOWN: float = 6
const CAPACITOR_EVERY: float = 10        # 보호막 축전기 [축전]
const CAPACITOR_SHIELD: float = .1
const CAPACITOR_TIME: float = 4
const CAPACITOR_GAUGE: float = 8
const CAPACITOR_COOLDOWN: float = 3
const CHAIN_SPEED: float = .04           # 광전사의 쇠사슬 [끓는 피]
const CHAIN_STACKS: int = 8
const GASOLINE_RADIUS: float = 80        # 휘발유 통 [인화]
const GASOLINE_BURN: int = 2
const GASOLINE_COOLDOWN: float = 2
## 태그 아이템 전설 10.
const EXECUTE_HP: float = .1             # 처형자의 망원경 [처형 선고]
const EXECUTE_GAUGE: float = 20
const EXECUTE_ELITE: float = .4
const SOUL_BOND_DELAY: float = 3         # 영혼 결속 고리 [끝나지 않는 계약]
const SOUL_BOND_DEALT: float = .3
const TIDE_HITS: int = 10                # 해일 군주의 삼지창 [해일]
const TIDE_RADIUS: float = 160
const TIDE_PUSH: float = 220
const TIDE_COOLDOWN: float = 4
const GHOST_GAUGE: float = 8             # 유령 망토 [유령 걸음]
const GHOST_COOLDOWN: float = 2
const BULWARK_EVERY: float = 6           # 불멸의 방벽 [불멸]
const BULWARK_SHIELD: float = .12
const BULWARK_CAP: float = .36
const WAR_GOD_LEECH: float = .2          # 투신의 갑주 [투신]
const WAR_GOD_HP: float = .3
const WAR_GOD_DEALT: float = .4
const WAR_GOD_COOLDOWN: float = 2
const DUPLICATE_DELAY: float = .15       # 복제 장치 [복제 탄]
const DUPLICATE_SHARE: float = .5
const CANDLE_TARGETS: int = 3            # 별빛 촛대 [별빛 낙하]
const CANDLE_RADIUS: float = 90
const CANDLE_COOLDOWN: float = 4
const CHAIN_BOMB_RADIUS: float = 80      # 연쇄 폭탄 [연쇄 폭발]
const CHAIN_BOMB_SHARE: float = .6
const CURSED_TARGET_AREA: float = .7     # 저주받은 과녁 [저주의 과녁]: area-tag attacks deal this much
const GATE_SHARE: float = .6             # 소환의 문 [두 번째 문]
const VOID_STORM_TIME: float = 4         # 공허 핵 [공허 폭풍]
const VOID_STORM_EVERY: float = .5
const VOID_STORM_RADIUS: float = 70
const VOID_STORM_MAX: int = 3
const SHADOW_TWIN_SHARE: float = .6             # 그림자 쌍둥이 [그림자 반격]
const SHADOW_TWIN_COOLDOWN: float = 1
const FATE_EVASION: float = 3            # 운명의 동전 [운명 역전]
const FATE_REWARD: float = 2
const CRYSTAL_HEART_SHIELD: float = 1.5  # 수정 심장 [수정화]
const CRYSTAL_HEART_CAP: float = .6
const CRUSH_MAX: int = 5                 # 맨손의 서약 [분쇄]
const CRUSH_TIME: float = 4
const CRUSH_TAKEN: float = .08
const CRUSH_BURST: float = 2
const CONVERTER_SHIELD: float = 2        # 보호막 변환기 [변환]
const CONVERTER_HP: float = .75
const OVERLOAD_TIME: float = 5           # 무한 탄창 [과부하 사격]
const OVERLOAD_SHARE: float = .7
const OVERLOAD_DELAY: float = .12
## A shield that does not fade keeps this much time left.
const LASTING_SHIELD: float = 999
## 빈 빌드 채우기 아이템 (docs/item_plans/GAP_ITEMS_2026_12.md).
const BULLSEYE_HITS: int = 3             # 과녁 관통 화살촉 [연속 명중]
const BULLSEYE_DEALT: float = .3
const FUSE_TARGETS: int = 3              # 짧은 도화선 [연쇄 점화]
const FUSE_GAUGE: float = 8
const FUSE_COOLDOWN: float = 4
const RIPPLE_STEP: float = .03           # 파문의 종 [파문]: per enemy hit
const RIPPLE_MAX: float = 5
const HOOK_BLEED: float = 5              # 피 묻은 갈고리 [갈고리]
const HOOK_DEALT: float = .1
const RUNE_SHIELD: float = .2            # 룬 망토 [마력 흡수]
const RUNE_SHIELD_TIME: float = 5
const RUNE_COOLDOWN: float = 6
const BLOOD_BURST_STACKS: float = 10     # 붉은 사냥 칼 [피의 폭발]: one bleed stack pops for 3 x stacks,
const BLOOD_BURST_DAMAGE: float = 20     # so the burst pays more than the stacks would.
const BLOOD_BURST_COOLDOWN: float = 6
const EPAULET_RUSH: float = .12          # 성향 견장 [성향 숙련]
const EPAULET_CAUTIOUS: float = .12
const EPAULET_COVER: float = .1
const CONDENSE_EVERY: float = 3          # 응축 코어 [응축]
const CONDENSE_STEP: float = .1
const CONDENSE_MAX: float = .3
const OILY_CHANCE: float = .1            # 기름 묻은 장갑 [미끄러운 손]
const OILY_COOLDOWN: float = 12
const SNARE_TIME: float = 1.5            # 올가미 사슬 [올가미]
const SNARE_COOLDOWN: float = 8
const SUNRISE_STACKS: float = 10         # 일출의 성배 [일출]
const SUNRISE_HEAL: float = .1
const SUNRISE_BLIND: float = 2
const SUNRISE_RADIUS: float = 180
const BREAK_ARMOR: float = 5             # 갑옷 파쇄 망치 [갑옷 파괴]: per stack
const BREAK_MAX: float = 5
const BREAK_TIME: float = 8
const MAP_TIME: float = 5                # 작전 지도 [작전 개시]
const MAP_LONG: float = 10
const MAP_CARDS: int = 2
const MAP_ATTACK: float = .25
const FORTRESS_EVERY: float = 10         # 마력 성채 [마력 장벽]
const FORTRESS_TIME: float = 3
const FORTRESS_TAKEN: float = .3
const FORTRESS_RADIUS: float = 180
const COLLECTOR_STEP: float = .04        # 카드 수집가의 책 [카드 공명]
const COLLECTOR_MAX: float = 10
## 성장형 빌드 아이템 (docs/item_plans/GROWTH_ITEMS_2026_12.md).
const HEAVY_STEP: float = .02            # 철갑 장화 [무거운 걸음]: per 10 defense
const HEAVY_MAX: float = .2
const HONE_STEP: float = .03             # 칼날 숫돌 [칼날 다듬기]: per parry
const HONE_MAX: float = 10
const AFTERIMAGE_TIME: float = 4         # 그림자 발자국 [잔상]
const AFTERIMAGE_DELAY: float = .3
const AFTERIMAGE_RANGE: float = 110
const AFTERIMAGE_MAX: int = 3
const BULK_HP: float = 500               # 덩치 허리띠 [덩치]
const BULK_STEP: float = .04
const BULK_MAX: float = .2
const PINWHEEL_EXTRA: int = 3           # 바람개비 [회전 가속]
const CRYSTAL_EVERY: float = 3           # 공명 수정 [수정 탄막]
const CRYSTAL_PER: float = 50
const CRYSTAL_MAX: int = 8
const CRYSTAL_RANGE: float = 420
const ORBIT_PER: float = 40              # 칼날 궤도 [회전 칼날]
const ORBIT_MAX: int = 6
const ORBIT_RADIUS: float = 46
const ORBIT_WIDTH: float = 20
const ORBIT_ARC: float = .4
const ORBIT_SPIN: float = 3.2
const ORBIT_COOLDOWN: float = .5
const RECOIL_CHARGES: float = 5          # 반동 방패 [충격 흡수]
const RECOIL_ARMOR: float = 2
const RECOIL_RADIUS: float = 120
const RECOIL_PUSH: float = 320
const SPUR_TIME: float = 3               # 질주의 박차 [돌격 준비]
const SPUR_BASE: float = 80
const SPUR_MAX: float = .6
const SCOPE_CRIT_STEP: float = .1        # 원거리 조준경 [멀리서 한 방]: per 100 range
const SCOPE_CRIT_MAX: float = .5
const DETONATE_STEP: float = .05         # 연쇄 기폭 장치 [누적 기폭]
const DETONATE_MAX: float = 10
const CONTRACT_STEP: float = .06         # 피의 계약서 [피의 값]: per 10% HP lost
const CONTRACT_MAX: float = .48
const NEBULA_PER: float = 30             # 성운 왕관 [성운]
const NEBULA_MAX: int = 12
const NEBULA_DELAY: float = .35
const NEBULA_GAP: float = .08
const NEBULA_RADIUS: float = 55
const SAINT_STEP: float = 5              # 검성의 검 [검의 경지]
const SAINT_MAX: float = 20
const SAINT_COOLDOWN: float = .2
const SAINT_COUNTER: float = 2
const SAINT_PARRY: float = .2            # 경지 4: parry success +20%
const SAINT_WAVE_RANGE: float = 320
const WIND_GOD_BASE: float = 80          # 순풍의 신 [바람 걸음]
const WIND_GOD_STEP: float = 4
const WIND_GOD_MAX: float = 40
const WIND_GOD_SPEED: float = .05
const WIND_GOD_STEPS: float = 5
const WIND_GOD_TIME: float = 3
const FIST_HP: float = .03               # 거인의 주먹 [체중 실은 주먹]
const FIST_BOSS: float = .015
const LEGION_STEP: float = .05           # 군단의 깃대 [군단]
const LEGION_MAX: float = .4
const LEGION_FULL: int = 5
const LEGION_SPEED: float = .2
const BARRAGE_MAX: int = 5               # 탄막의 심장 [탄막]
const BARRAGE_SHARE: float = .3
const BARRAGE_SPREAD: float = .12
const BARRAGE_RANGE_COST: float = .2
const CRYSTAL_GROW_STEP: float = .01     # 성장의 결정 [끝없는 성장]: per level
const CRYSTAL_GROW_MAX: float = .15
const TYRANT_MAX: float = 30             # 폭군의 갑옷 [불가침]
const TYRANT_HEAL_COST: float = .5
