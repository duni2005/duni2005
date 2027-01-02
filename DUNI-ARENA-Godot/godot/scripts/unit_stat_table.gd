class_name UnitStatTable
extends RefCounted
## Every tunable number of the stat/damage system in one place.
##
## Unit base stats (HP, move speed, range and attack interval stay in each character's .tres):
##   [main damage kind, defense, physical defense, magic defense, physical damage, magic damage]
## Damage instances, per unit:  key -> [skill, kind, base, ratio, tags, label]
##   raw damage = base + (physical or magic damage) x ratio
##   skill: basic / passive / ultimate (ultimate damage % applies) / transcend / item / system
## The Phase 1-7 golden harnesses (full characters off) keep their original numbers.

## Mitigation: final = damage x M / (M + defense) for defense >= 0,
## damage x (2 - M / (M - defense)) below zero.
const MITIGATION: float = 100
const CRIT_DAMAGE: float = 1.5
## 행운 · 회피: every unit starts at BASE_LUCK; 회피 = own + 행운 x LUCK_EVASION; the chance to
## ignore an attack is 회피 / (회피 + EVASION_SCALE) (never 100%).
const BASE_LUCK: float = 10
const LUCK_EVASION: float = .08
const EVASION_SCALE: float = 100
static func evasion(stats: UnitCombatStats) -> float:
	# 운명의 동전: luck counts FATE_EVASION times.
	return stats.evasion + stats.luck * LUCK_EVASION * (ItemTuning.FATE_EVASION if stats.has(&"fateCoin") else 1.0) if stats != null else BASE_LUCK * LUCK_EVASION
static func ignore_chance(stats: UnitCombatStats) -> float:
	var e: float = maxf(0, evasion(stats))
	return e / (e + EVASION_SCALE)
## Elements multiply with "element damage %"; every tag can carry its own bonus.
const ELEMENTS = [&"ice", &"fire", &"poison", &"wind", &"light", &"dark", &"lightning", &"bleed"]
const DAMAGE_TAGS = [&"explosion", &"area", &"projectile", &"dot", &"melee", &"vortex", &"targeting", &"summon"]
const TAG_NAMES = {&"ice":"얼음", &"fire":"화염", &"poison":"맹독", &"wind":"바람", &"light":"빛", &"dark":"어둠", &"lightning":"번개", &"bleed":"출혈", &"explosion":"폭발", &"area":"범위", &"projectile":"투사체", &"dot":"지속", &"melee":"근접공격", &"vortex":"소용돌이", &"targeting":"타겟팅", &"summon":"소환수"}
const KIND_NAMES = {&"physical":"물리", &"magic":"마법"}
const SKILL_NAMES = {&"basic":"기본공격", &"passive":"패시브", &"ultimate":"궁극기", &"transcend":"초월", &"item":"아이템", &"system":"공용"}

const STATS = {
	"warrior":[&"physical", 50, 0, 0, 28, 10],
	"archer":[&"physical", 30, 0, 0, 30, 10],
	"mage":[&"magic", 35, 0, 10, 10, 38],
	"assassin":[&"physical", 35, 0, 0, 45, 10],
	"guardian":[&"physical", 85, 0, 15, 24, 10],
	"healer":[&"magic", 30, 0, 10, 10, 22],
	"sniper":[&"physical", 40, 0, 0, 160, 10],
	"shotgun":[&"physical", 45, 0, 0, 70, 10],
	"rps":[&"physical", 45, 0, 0, 42, 15],
	"ufc":[&"physical", 55, 10, 0, 18, 10],
	"greatsword":[&"physical", 80, 10, 0, 70, 15],
	"dolphin":[&"physical", 35, 0, 0, 40, 10],
	"predator":[&"physical", 95, 15, 0, 72, 15],
	"bomber":[&"physical", 40, 0, 0, 60, 15],
	"swordsman":[&"physical", 50, 0, 0, 25, 10],
	"satellite":[&"physical", 35, 0, 0, 28, 15],
	"paladin":[&"physical", 70, 0, 20, 30, 20],
	"hero":[&"physical", 60, 0, 0, 40, 15],
	"tank":[&"physical", 100, 10, -10, 62, 30],
	"fanatic":[&"physical", 40, 0, 0, 30, 15],
	"lightning":[&"magic", 40, 0, 10, 10, 30],
	"mirror":[&"magic", 45, 0, 30, 10, 30],
	"galaxy":[&"magic", 40, 0, 10, 10, 20],
	"machine_gun":[&"physical", 40, 0, 0, 45, 10],
	"frog":[&"physical", 50, 0, 0, 60, 15],
	"puppet":[&"magic", 40, 0, 10, 10, 23],
	"stake":[&"physical", 45, 0, 0, 50, 10],
	"conductor":[&"physical", 35, 0, 0, 30, 10],
	"refraction":[&"magic", 20, 0, 0, 10, 145],
	"courier":[&"physical", 30, 0, 0, 0, 0],
	"magnet":[&"magic", 35, 0, 10, 10, 24],
	"frost":[&"magic", 25, 0, 10, 10, 30],
	"flamethrower":[&"magic", 30, 5, 10, 10, 26],
	"griffin":[&"magic", 50, 0, 10, 15, 32],
	"crossbow":[&"physical", 30, 0, 0, 32, 10],
	"slime":[&"physical", 35, 0, 0, 26, 10],
	"parrot":[&"physical", 30, 0, 10, 30, 26],
	"whisperer":[&"physical", 30, 0, 10, 28, 26],
	"plague":[&"physical", 55, 0, 10, 40, 34],
	"golem":[&"physical", 75, 10, 10, 34, 24],
	"flame_blade":[&"physical", 45, 0, 10, 38, 26],
	"snowman":[&"magic", 55, 0, 15, 12, 34],
	"santa":[&"physical", 60, 10, 10, 26, 30],
	"top":[&"physical", 45, 10, 5, 30, 10],
	"bounty_hunter":[&"physical", 30, 0, 5, 40, 10],
	"researcher":[&"magic", 30, 0, 10, 10, 34],
	"fumble":[&"physical", 40, 0, 0, 24, 8],
	"shotgun_master":[&"physical", 48, 8, 8, 64, 8],
	"royal_warrior":[&"physical", 60, 10, 10, 34, 10],
	"giant_slime":[&"physical", 50, 5, 5, 40, 10],
	"black_hunter":[&"physical", 55, 8, 8, 44, 10],
	"sorcerer":[&"magic", 35, 0, 10, 10, 30],
	"ash_shaman":[&"magic", 35, 0, 15, 10, 40],
	"goblin":[&"physical", 45, 0, 10, 30, 10],
	"hamster":[&"physical", 30, 0, 0, 25, 10],
	"fallen_scout":[&"physical", 35, 0, 5, 28, 10],
	"frost_ghost":[&"magic", 25, 0, 5, 10, 28],
	"watcher":[&"magic", 28, 0, 8, 10, 30],
	"heaven_gate":[&"physical", 45, 20, 25, 20, 10],
	"bellatrix":[&"magic", 30, 0, 15, 10, 42],
	"storm_spirit":[&"magic", 30, 0, 12, 10, 34],
	"hiyu":[&"magic", 35, 0, 15, 10, 40],
	"sheep_spirit":[&"magic", 30, 0, 12, 10, 30],
	"archbishop":[&"magic", 35, 0, 15, 10, 40],
	"mana_familiar":[&"magic", 20, 0, 0, 0, 18],
	"steel_knight":[&"physical", 60, 12, 8, 30, 10],
	"apostle":[&"physical", 30, 10, 10, 40, 30],
	"steel_commander":[&"physical", 70, 15, 10, 40, 10],
	"wild_beast":[&"physical", 55, 0, 10, 40, 15],
	"krampus":[&"physical", 45, 5, 10, 34, 26],
	"ski_master":[&"physical", 30, 5, 5, 38, 10],
	"giant_slayer":[&"physical", 35, 5, 5, 40, 10],
	"hollywood":[&"physical", 45, 10, 5, 30, 10],
	"red_hunter":[&"physical", 25, 0, 5, 36, 10],
	"monk":[&"physical", 40, 5, 10, 26, 10],
	"thunder_shield":[&"physical", 70, 10, 10, 28, 24],
	"mana_guardian":[&"physical", 80, 15, 15, 32, 10],
	"mana_roar":[&"physical", 30, 5, 5, 20, 0],
	"breacher":[&"physical", 30, 0, 0, 26, 0],
	"axion_calibur":[&"physical", 60, 10, 10, 34, 30],
	"doom_lord":[&"magic", 45, 10, 15, 10, 40],
	"doom_legion":[&"magic", 20, 0, 0, 0, 22],
	"wraith":[&"magic", 25, 0, 10, 0, 30],
	"dark_knight":[&"physical", 50, 10, 5, 30, 0],
	"fire_spirit":[&"magic", 30, 0, 10, 0, 26],
	"primal_whale":[&"magic", 55, 10, 20, 0, 36],
	"cursed_one":[&"physical", 40, 5, 10, 28, 20],
	"stargazer":[&"magic", 35, 0, 10, 10, 32],
	"lightning_rod":[&"physical", 60, 10, 10, 24, 30],
	"storm_knight":[&"physical", 55, 10, 10, 36, 30],
	"prison_hunter":[&"physical", 35, 0, 0, 34, 10],
	"hound_lord":[&"physical", 55, 10, 5, 38, 10],
	"hound":[&"physical", 25, 0, 0, 18, 0],
	"void_nova":[&"magic", 25, 0, 10, 0, 36],
	"artillery":[&"physical", 26, 0, 0, 40, 10],
	"watch_tower":[&"magic", 34, 10, 10, 40, 40],
	"chansol":[&"physical", 70, 12, 8, 34, 10],
	"radish":[&"physical", 80, 10, 5, 26, 10],
	"powder":[&"magic", 30, 0, 15, 10, 40],
	"nebula_keeper":[&"magic", 75, 0, 20, 20, 24],
	"count":[&"magic", 40, 5, 15, 26, 34],
	"corrupt_mage":[&"physical", 30, 0, 5, 28, 20],
	"nightmare_catcher":[&"magic", 45, 5, 10, 10, 26],
	"nightmare_fiend":[&"magic", 15, 0, 5, 10, 20],
	"dream_knight":[&"physical", 55, 10, 10, 26, 20],
}

const DAMAGE = {
	"warrior":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee"], "검 베기"],
		&"counter":[&"passive", &"physical", 0, 1.25, [&"melee"], "패링 반격"],
		&"ult_slash":[&"ultimate", &"physical", 10, 2.8, [&"area", &"melee"], "넓게 베기"],
		&"ult_wave":[&"ultimate", &"physical", 0, 2.3, [&"projectile"], "검기 발사"]},
	"archer":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"wind", &"projectile"], "화살 (3발째 부채꼴 · 튕김)"],
		&"ult":[&"ultimate", &"physical", 20, 7.0, [&"wind", &"projectile"], "거대한 화살"]},
	"mage":{
		&"basic":[&"basic", &"magic", 0, 1.0, [&"projectile", &"explosion"], "마법탄"],
		&"splash":[&"basic", &"magic", 0, 0.5, [&"explosion", &"area"], "폭발 여파"],
		&"ult":[&"ultimate", &"magic", 5, 0.05, [&"dark", &"area", &"dot", &"vortex"], "블랙홀 (0.5초마다)"]},
	"assassin":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"bleed", &"melee"], "단검 찌르기"]},
	"guardian":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee"], "방패 내려치기"]},
	"healer":{
		&"basic":[&"basic", &"magic", 0, 1.0, [&"light", &"projectile"], "빛 화살"]},
	"sniper":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"projectile"], "저격탄"],
		&"ult":[&"ultimate", &"physical", 0, 1.0, [&"projectile"], "연속 저격 (3발)"]},
	"shotgun":{
		&"basic":[&"basic", &"physical", 0, 0.25, [&"projectile"], "산탄 1발 (7발 · 거리 감쇠)"]},
	"rps":{
		&"basic":[&"basic", &"physical", 30, 1.2, [], "가위바위보 승리"],
		&"ult":[&"ultimate", &"physical", 50, 1.6, [], "강화 승부 승리"]},
	"ufc":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee"], "펀치 (1·2타)"],
		&"basic_last":[&"basic", &"physical", 0, 1.35, [&"melee"], "펀치 (3타)"],
		&"ult":[&"ultimate", &"physical", 15, 0.9, [&"area", &"melee"], "돌진 충돌"],
		&"ring":[&"ultimate", &"physical", 10, 0.7, [&"area"], "링 줄 충돌"]},
	"greatsword":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee"], "특대검 내려치기"],
		&"ult_slash":[&"ultimate", &"physical", 0, 1.5, [&"area", &"melee"], "강타"],
		&"ult_wave":[&"ultimate", &"physical", 0, 2.7, [&"projectile"], "충격파"]},
	"dolphin":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"ice", &"melee"], "몸통 박치기"],
		&"ult":[&"ultimate", &"physical", 0, 1.15, [&"ice", &"melee"], "연속 박치기"]},
	"predator":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"area", &"melee"], "물기 (최대 3명)"],
		&"ult":[&"ultimate", &"physical", 0, 1.8, [&"area", &"melee"], "강한 물기"]},
	"bomber":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"fire", &"explosion", &"area"], "폭탄"],
		&"ult":[&"ultimate", &"physical", 0, 2.6, [&"fire", &"explosion", &"area"], "대형 폭탄"],
		&"self_destruct":[&"passive", &"physical", 0, 2.5, [&"fire", &"explosion", &"area"], "자폭"]},
	"swordsman":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee"], "베기 (1타)"],
		&"basic_2":[&"basic", &"physical", 0, 1.1, [&"melee"], "베기 (2타)"],
		&"basic_3":[&"basic", &"physical", 0, 3.0, [&"melee", &"vortex"], "베기 (3타)"],
		&"ult":[&"ultimate", &"physical", 0, 3.6, [&"melee"], "일섬"]},
	"satellite":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"lightning", &"projectile"], "추적 미사일 (제어된 적 +40%/초)"],
		&"counter":[&"passive", &"physical", 0, 0.2, [&"lightning", &"projectile"], "반격 미사일"],
		&"ult":[&"ultimate", &"physical", 0, 1.8, [&"lightning", &"projectile"], "미사일 일제 발사"]},
	"paladin":{
		&"basic":[&"basic", &"physical", 0, 1.25, [&"light", &"melee"], "강타"],
		&"bash":[&"basic", &"physical", 0, 0.65, [&"melee"], "방패 밀치기"]},
	"hero":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee", &"lightning"], "펀치"],
		&"rescue":[&"passive", &"physical", 0, 1.6, [&"area", &"lightning"], "구조 일격"],
		&"ult":[&"ultimate", &"physical", 0, 3.0, [&"melee", &"lightning"], "강펀치"]},
	"tank":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"fire", &"explosion", &"area"], "포탄"],
		&"enhanced":[&"ultimate", &"physical", 0, 2.2, [&"fire", &"explosion", &"area"], "화염 포탄"],
		&"fire_zone":[&"ultimate", &"magic", 4, 0.26, [&"fire", &"area", &"dot"], "화염 지대 (0.5초마다)"]},
	"fanatic":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"bleed", &"melee"], "광신의 일격"]},
	"lightning":{
		&"basic":[&"basic", &"magic", 0, 1.0, [&"lightning", &"projectile"], "연쇄 번개 (튈 때마다 -10%)"],
		&"ult":[&"ultimate", &"magic", 10, 2.6, [&"lightning", &"area"], "대방전"]},
	"mirror":{
		&"basic":[&"basic", &"magic", 0, 1.0, [&"light", &"projectile"], "반사광 (튕길 때마다 +20%)"]},
	"galaxy":{
		&"basic":[&"basic", &"magic", 0, 1.0, [&"dark", &"projectile"], "별 (5발)"],
		&"ult":[&"ultimate", &"magic", 3, 0.15, [&"dark", &"dot", &"vortex"], "은하수 (0.5초마다)"]},
	"machine_gun":{
		&"basic":[&"basic", &"physical", 0, 0.35, [&"projectile"], "총알"]},
	"frog":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"poison", &"projectile"], "혀"],
		&"spit":[&"basic", &"physical", 0, 1.0, [&"poison", &"projectile"], "뱉어 던지기 (무거울수록 +)"],
		&"spit_landing":[&"basic", &"physical", 0, 0.7, [&"poison"], "던져진 적 착지"]},
	"puppet":{
		&"basic":[&"basic", &"magic", 0, 1.0, [&"projectile"], "날카로운 실"],
		&"control_dot":[&"ultimate", &"magic", 2, 0.12, [&"dot"], "조종 실 (조종 중 0.5초마다)"]},
	"stake":{
		&"open":[&"passive", &"physical", 10, 0.4, [], "말뚝 박기"],
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee"], "망치"],
		&"ult":[&"ultimate", &"physical", 30, 1.25, [&"melee", &"targeting"], "도약 내려찍기"]},
	"conductor":{
		&"ult":[&"ultimate", &"physical", 94, 7.8, [&"area"], "기관차"]},
	"refraction":{
		&"basic":[&"basic", &"magic", 0, 1.0, [&"light", &"projectile"], "프리즘 섬광 (+최대 HP 5% 고정 피해)"]},
	"courier":{},
	"magnet":{
		&"basic":[&"basic", &"magic", 0, 1.0, [&"lightning", &"projectile"], "전류구"],
		&"ult":[&"ultimate", &"magic", 10, 0.85, [&"lightning", &"targeting"], "극 부착"],
		&"slam":[&"ultimate", &"magic", 20, 1.3, [&"lightning", &"targeting"], "자석 충돌"],
		&"sweep":[&"ultimate", &"magic", 10, 1.0, [&"lightning", &"targeting"], "끌려가며 부딪힘"]},
	"frost":{
		&"basic":[&"basic", &"magic", 0, 0.62, [&"ice", &"projectile"], "얼음 수정 (3발)"],
		&"ult":[&"ultimate", &"magic", 0, 0.6, [&"ice", &"area", &"dot", &"vortex"], "얼음 폭풍 (0.5초마다)"]},
	"flamethrower":{
		&"basic":[&"basic", &"magic", 0, 0.28, [&"fire", &"projectile"], "화염 분사 (관통, 0.1초마다)"],
		&"fire_zone":[&"ultimate", &"magic", 7, 0.55, [&"fire", &"area", &"dot"], "기름 불장판 (0.5초마다)"]},
	"griffin":{
		&"basic":[&"basic", &"magic", 2, 0.42, [&"wind", &"area", &"dot", &"vortex"], "폭풍 (2초, 0.5초마다)"],
		&"ult":[&"ultimate", &"magic", 15, 2.2, [&"wind", &"area"], "돌풍 (넉백 · 충돌 시 2초 기절)"]},
	"crossbow":{
		&"basic":[&"basic", &"physical", 0, 0.32, [&"wind", &"projectile"], "화살 1발 (탄창 7발)"],
		&"ult":[&"ultimate", &"physical", 15, 1.8, [&"explosion", &"wind", &"projectile"], "목표지정 탄 폭발 (10초 목표 상태)"]},
	"slime":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"poison", &"melee"], "몸통 박치기 (넉백 · 2초 둔화)"],
		&"ult":[&"ultimate", &"physical", 10, 0.9, [&"area", &"poison"], "다 함께 낙하 착지"]},
	"parrot":{
		&"basic":[&"basic", &"physical", 0, 0.5, [&"wind", &"projectile"], "깃털 세례 (부채꼴 5발)"],
		&"ult":[&"ultimate", &"physical", 0, 1.0, [], "흉내 (가까운 적 궁극기 게이지 -50, 그 궁극기 사용)"]},
	"whisperer":{
		&"basic":[&"basic", &"physical", 0, 1.15, [&"projectile", &"dark"], "바늘 (속삭임 스택)"],
		&"burst":[&"passive", &"magic", 0, 0.0, [&"dark"], "속삭임 폭발 (3스택: 최대 HP 5%)"],
		&"ult":[&"ultimate", &"magic", 10, 2.0, [&"projectile", &"dark"], "하트 (관통 · 5초 매혹)"]},
	"plague":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee"], "지팡이 찌르기"],
		&"plague":[&"passive", &"physical", 0, 0.0, [], "역병 추가 피해 (맹독 스택당 기본공격의 8%)"],
		&"ult":[&"ultimate", &"magic", 2, 0.22, [&"dot", &"area", &"poison", &"dark"], "역병 안개 (맵 전체, 5초, 0.5초마다)"]},
	"golem":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"ice", &"area", &"melee"], "지면 강타 (2초 둔화)"],
		&"aura":[&"passive", &"magic", 2, 0.18, [&"ice", &"area"], "냉기 (1초마다, 빙결 스택 1 확정)"],
		&"ult":[&"ultimate", &"physical", 20, 2.4, [&"ice", &"area", &"explosion"], "증기 폭발 (4초 차징 · 즉시 빙결 · +물리·마법 방어력 ×3)"]},
	"flame_blade":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee", &"fire"], "불의 검 베기 (화염 5스택)"],
		&"ult":[&"ultimate", &"physical", 15, 2.2, [&"melee", &"area", &"fire", &"vortex"], "화염 회전 베기"],
		&"ignite":[&"ultimate", &"magic", 4, 0.3, [&"fire"], "점화 (화염 스택당)"]},
	"snowman":{
		&"basic":[&"basic", &"magic", 0, 1.0, [&"melee", &"ice"], "얼음 몽둥이"],
		&"ult":[&"ultimate", &"magic", 10, 1.4, [&"ice", &"area"], "거대 눈덩이 (관통 · 끌고 감)"],
		&"burst":[&"ultimate", &"magic", 20, 1.8, [&"ice", &"area", &"explosion"], "눈덩이 폭발 (빙결 3스택)"]},
	"santa":{
		&"basic":[&"basic", &"physical", 0, 0.6, [&"melee"], "밀치기"],
		&"gift_mid":[&"ultimate", &"magic", 20, 2.4, [&"ice"], "선물: 얼음 피해"],
		&"gift_high":[&"ultimate", &"magic", 39, 4.65, [&"ice"], "선물: 큰 얼음 피해"]},
	"top":{
		&"basic":[&"basic", &"physical", 0, 0.5, [&"melee", &"dot", &"wind", &"vortex"], "회전 돌진 (닿을 때마다)"],
		&"ult":[&"ultimate", &"physical", 0, 0.8, [&"melee", &"dot", &"wind", &"vortex"], "폭주 회전 (5초, 닿을 때마다)"]},
	"bounty_hunter":{
		&"basic":[&"basic", &"physical", 0, 1.25, [&"projectile"], "데저트 이글 (6발 · 장전)"],
		&"ult":[&"ultimate", &"physical", 10, 2.2, [&"projectile", &"targeting"], "현상금 집행 (5초 속박)"]},
	"researcher":{
		&"basic":[&"basic", &"magic", 0, 0.8, [&"projectile"], "억제 약물"],
		&"ult":[&"ultimate", &"magic", 6, 1.1, [&"explosion", &"area"], "인지 각성 폭탄 (광란 6초)"]},
	"fumble":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee"], "일반 타격"]},
	"shotgun_master":{
		&"basic":[&"basic", &"physical", 0, 0.24, [&"projectile"], "산탄 1발 (9발 · 거리 감쇠)"]},
	"giant_slime":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"poison", &"melee"], "몸통 박치기 (넉백 · 2초 둔화)"],
		&"burst":[&"passive", &"physical", 10, 0.8, [&"explosion", &"area", &"poison"], "사망 폭발"],
		&"spray":[&"passive", &"physical", 0, 0.35, [&"projectile", &"poison"], "분열 점액 (사방 8발)"],
		&"bump":[&"passive", &"physical", 10, 1.6, [&"melee", &"poison"], "물컹한 박치기 (특수전략 · 넉백)"]},
	"black_hunter":{
		&"basic":[&"basic", &"physical", 0, 1.5, [&"projectile"], "검은 리볼버 (6발 후 8초 장전)"],
		&"dagger":[&"basic", &"physical", 0, 0.8, [&"melee"], "단검 (장전 중)"],
		&"daggers":[&"passive", &"physical", 10, 0.9, [&"projectile", &"bleed"], "단검 세례 (특수전략 · 출혈 12스택)"],
		&"moon_slash":[&"passive", &"physical", 30, 2.5, [&"melee"], "검은달 · 처형 참격 (사냥 표식 HP 17% 이하)"],
		&"moon_spike":[&"passive", &"physical", 10, 0.6, [&"dark", &"area"], "검은달 · 검은 가시 (매초 가까운 적 3명)"]},
	"sorcerer":{
		&"basic":[&"basic", &"magic", 0, 1.0, [&"light", &"projectile"], "마나탄"]},
	"fallen_scout":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"dark", &"projectile"], "칼날 (칼날 1)"],
		&"blade_curse":[&"basic", &"magic", 10, 0, [], "칼날의 저주 (칼날 5당)"]},
	"bellatrix":{
		&"basic":[&"basic", &"magic", 8, 0.7, [&"wind", &"projectile"], "파동 (격류 1스택)"],
		&"nebula":[&"ultimate", &"magic", 10, 0.8, [&"wind", &"projectile"], "성운의 순환 (격류 1스택)"],
		&"surge":[&"system", &"magic", 3, 0.15, [&"wind", &"area", &"vortex", &"dot"], "요동치는 격류 (0.5초마다)"]},
	"hiyu":{
		&"basic":[&"basic", &"magic", 10, 0.8, [&"light", &"projectile"], "햇빛지팡이 (별에 닿음)"],
		&"star":[&"basic", &"magic", 2, 0.2, [&"light", &"targeting", &"dot"], "햇빛지팡이 (0.5초마다 주변 적 3명)"],
		&"giant":[&"ultimate", &"magic", 100, 0.0, [&"light", &"projectile"], "찬란한 별 (별의 잔향 1당 +50)"]},
	"archbishop":{
		&"basic":[&"basic", &"magic", 0, 0.0, [&"light"], "계시 (법진, 피해 없음)"],
		&"omen":[&"basic", &"magic", 1, 0.06, [&"dot", &"area"], "징조 (1.5초마다, 징조 1당)"],
		&"doom":[&"ultimate", &"magic", 60, 2.9, [&"light", &"targeting"], "종말"],
		&"doom_hp":[&"ultimate", &"magic", 0, 0, [&"light", &"targeting"], "종말 (적 최대 HP 15%)"]},
	"sheep_spirit":{
		&"basic":[&"basic", &"magic", 0, 0.0, [&"summon"], "없음 (치유만 한다)"]},
	"storm_spirit":{
		&"basic":[&"basic", &"magic", 10, 1.0, [&"lightning", &"area"], "낙뢰"],
		&"rain":[&"ultimate", &"magic", 4, 0.4, [&"lightning", &"targeting"], "폭풍우 (작은 번개)"]},
	"heaven_gate":{
		&"basic":[&"basic", &"physical", 8, 1.2, [&"area", &"melee"], "방패 휘두르기"]},
	"watcher":{
		&"basic":[&"basic", &"magic", 6, 0.8, [&"light", &"dot"], "억압하는 시선 (응시, 2초마다)"]},
	"frost_ghost":{
		&"basic":[&"basic", &"magic", 2, 0.4, [&"ice", &"dark", &"dot", &"area"], "혹한의 숨결 (안개에 닿은 적, 0.6초마다)"],
		&"grudge":[&"ultimate", &"magic", 6, 0.3, [&"ice", &"dark"], "얼어붙은 원념 (빙결 스택당)"]},
	"hamster":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"projectile", &"light"], "해바라기 씨 (씨앗을 먹으면 뱉음)"]},
	"goblin":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee", &"bleed"], "단검 (5번째 공격마다 10골드)"],
		&"ult":[&"ultimate", &"physical", 15, 1.6, [&"area", &"bleed"], "슬쩍하기 (치유불가 4초 · 출혈 3 · 관통한 적당 30골드)"]},
	"ash_shaman":{
		&"basic":[&"basic", &"magic", 0, 1.0, [&"fire", &"projectile"], "잿빛 화살 (화상 2스택)"],
		&"ult":[&"ultimate", &"magic", 30, 3.0, [&"fire", &"area"], "붉은 여명 (화상 5스택 · 공격속도에 비례해 빠르고 두껍고 강하게)"]},
	"mana_familiar":{
		&"basic":[&"basic", &"magic", 0, 0.9, [&"projectile", &"summon"], "마나 투사체"],
		&"shock":[&"basic", &"magic", 45, 4.0, [&"area", &"summon"], "충격파 (공격 5회 후 돌진 · 소멸)"]},
	"apostle":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee", &"area", &"vortex"], "붉은 낫"],
		&"slash":[&"basic", &"physical", 10, 1.4, [&"projectile", &"vortex"], "회전 참격 (3번째 공격마다)"],
		&"ult":[&"ultimate", &"magic", 20, 2.0, [&"area"], "세라핌 (실명 · 치유불가 5초)"]},
	"steel_knight":{
		&"basic":[&"basic", &"physical", 0, 1.1, [&"melee"], "강철대검"],
		&"ult":[&"ultimate", &"physical", 20, 2.6, [&"projectile"], "검던지기 (놓침 · 뽑을 때 치유불가 5초)"]},
	"steel_commander":{
		&"basic":[&"basic", &"physical", 10, 2.0, [&"melee"], "균열대검"],
		&"wave":[&"passive", &"physical", 10, 0.8, [&"area"], "기사단 파동 (2페이즈 · 기절 5초)"],
		&"ult":[&"ultimate", &"physical", 15, 1.6, [&"melee"], "강철기사단 (기사 5명의 돌격)"],
		&"burst":[&"ultimate", &"physical", 20, 1.8, [&"explosion", &"area"], "강철기사단 (재등장 폭발)"]},
	"royal_warrior":{
		&"basic":[&"basic", &"physical", 0, 1.15, [&"melee"], "왕검 베기"],
		&"counter":[&"passive", &"physical", 0, 1.3, [&"melee"], "패링 반격"],
		&"ult_slash":[&"ultimate", &"physical", 15, 3.4, [&"area", &"melee"], "왕실 대참격"],
		&"ult_wave":[&"ultimate", &"physical", 0, 2.4, [&"projectile"], "왕실 검기 (3줄기)"]},
	"wild_beast":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee"], "물어뜯기"],
		&"ult_slam":[&"ultimate", &"physical", 10, 2.4, [&"area", &"melee"], "신수의 돌진"]},
	"krampus":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"ice", &"dark", &"melee"], "죄인의 사슬"],
		&"sack":[&"ultimate", &"magic", 6, .55, [&"ice", &"dark", &"dot"], "붉은 포대 (매초)"]},
	"ski_master":{
		&"basic":[&"basic", &"physical", 0, 1.6, [&"ice", &"area"], "스키!"],
		&"club":[&"ultimate", &"physical", 10, 2.6, [&"ice", &"area"], "스키 클럽!"]},
	"giant_slayer":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"poison", &"melee"], "독창술"],
		&"ult":[&"ultimate", &"physical", 15, 2.2, [&"poison", &"projectile", &"targeting"], "적혈독"]},
	"hollywood":{
		&"basic":[&"basic", &"physical", 0, 0.9, [&"bleed", &"targeting"], "썩은 덩쿨"],
		&"ult":[&"ultimate", &"physical", 10, 2.0, [&"bleed", &"targeting"], "뒤얽힌 선물"]},
	"red_hunter":{
		&"basic":[&"basic", &"physical", 0, 1.1, [&"projectile", &"bleed"], "붉은 매그넘 (6발 · 장전)"],
		&"ult":[&"ultimate", &"physical", 5, 1.0, [&"projectile", &"bleed"], "사냥 (기본 4발 + 치명타 확률 10%당 1발)"]},
	"monk":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"projectile", &"fire", &"targeting"], "불의 구 (화상 +1)"],
		&"ult":[&"ultimate", &"physical", 10, 1.6, [&"fire", &"area"], "업화의 가호 (밀쳐냄)"]},
	"thunder_shield":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"lightning", &"melee"], "방패검"],
		&"slam":[&"basic", &"physical", 0, 1.3, [&"lightning", &"area"], "방패 내려치기 (4번째 공격 · 감전 +1)"],
		&"ult":[&"ultimate", &"magic", 10, 2.2, [&"lightning", &"area"], "짜릿한 힘! (3초 차징 · 촉진)"]},
	"mana_guardian":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"targeting"], "솟아나는 마나 (가까운 적 2명)"]},
	"mana_roar":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"summon"], "마나 찌르기"]},
	"breacher":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee"], "단검"],
		&"ult":[&"ultimate", &"physical", 10, 1.4, [&"explosion", &"area"], "연막 (실명 5초)"]},
	"axion_calibur":{
		&"basic":[&"basic", &"physical", 0, 1.1, [&"melee"], "빛의 검"],
		&"ult":[&"ultimate", &"physical", 10, 1.6, [&"vortex", &"melee", &"light"], "여명 (대시 후 원형 베기 · 빛의 투지 20당 1회 더)"]},
	"doom_lord":{
		&"basic":[&"basic", &"magic", 0, 0.9, [&"targeting", &"dark"], "군주의 손아귀 (가까운 적 3명)"],
		&"ult":[&"ultimate", &"magic", 10, 1.8, [&"dark", &"area", &"explosion"], "군단강림 (침식 흡수 · 25스택당 군단 +1)"]},
	"doom_legion":{
		&"basic":[&"basic", &"magic", 0, 1.0, [&"summon"], "검격"]},
	"wraith":{
		&"basic":[&"basic", &"magic", 0, 1.0, [&"targeting", &"dark"], "영혼 구체"],
		&"ult":[&"ultimate", &"magic", 3, 0.35, [&"dot", &"vortex", &"dark"], "어두운 폭풍 (0.25초마다 · 실명 2.5초)"]},
	"dark_knight":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee"], "암흑검술 (1타)"],
		&"basic_2":[&"basic", &"physical", 0, 1.5, [&"melee"], "암흑검술 (2타 · 크게 휘두르기)"],
		&"ult":[&"ultimate", &"physical", 10, 2.4, [&"targeting", &"melee"], "저지 (도약 찌르기 · 놓침)"]},
	"fire_spirit":{
		&"orb":[&"passive", &"magic", 0, 0.6, [&"vortex", &"fire"], "화염 구체 (구체마다 한 바퀴에 1회)"],
		&"ult":[&"ultimate", &"magic", 0, 0.9, [&"vortex", &"fire"], "뜨거운 힘 (커진 화염 구체 · 화상 +1)"]},
	"primal_whale":{
		&"abyss":[&"passive", &"magic", 0, 0.35, [&"area", &"vortex", &"dot", &"dark"], "끝없는 심연 (0.5초마다)"],
		&"ult":[&"ultimate", &"magic", 20, 1.5, [&"explosion", &"dark"], "태초의 폭발 (스택 1당 피해 +10%)"]},
	"cursed_one":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee"], "후려치기"],
		&"curse":[&"passive", &"magic", 0, 0.0, [&"targeting"], "저주 (받은 치유량만큼)"]},
	"stargazer":{
		&"basic":[&"basic", &"magic", 0, 1.0, [&"explosion", &"projectile", &"light"], "별빛"],
		&"ult":[&"ultimate", &"magic", 10, 1.2, [&"area", &"explosion", &"light"], "혜성 (낙하 지점마다)"],
		&"shard":[&"ultimate", &"magic", 0, 0.4, [&"projectile", &"light"], "혜성 조각 (6발)"]},
	"lightning_rod":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"targeting", &"lightning"], "전선 (가까운 적 3명)"],
		&"wire":[&"basic", &"magic", 0, 0.2, [&"dot", &"lightning"], "전선 (매초)"],
		&"shock":[&"passive", &"magic", 0, 0.0, [&"lightning"], "충격전파 (받은 피해의 15% 분배)"],
		&"ult":[&"ultimate", &"magic", 20, 1.4, [&"lightning", &"explosion"], "과부하"]},
	"storm_knight":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee", &"wind"], "북풍의 검"],
		&"ult":[&"ultimate", &"magic", 20, 1.2, [&"vortex", &"wind", &"ice", &"area"], "잔혹한 바람 (폭풍)"],
		&"slash":[&"ultimate", &"physical", 30, 2.4, [&"ice", &"wind", &"area"], "잔혹한 바람 (얼어붙은 검기)"]},
	"prison_hunter":{
		&"basic":[&"basic", &"physical", 0, 0.55, [&"vortex", &"area", &"projectile", &"bleed"], "칼날 부메랑 (갈 때 · 올 때 1회씩)"],
		&"wound":[&"basic", &"physical", 10, 0.8, [&"bleed"], "칼날상처 (4스택 소모 · 출혈 4)"],
		&"mark":[&"ultimate", &"physical", 5, 0.3, [], "죄수 표식 (칼날상처를 받을 때마다)"]},
	"hound_lord":{
		&"basic":[&"basic", &"physical", 0, 1.2, [&"melee"], "도끼"]},
	"hound":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee", &"bleed", &"summon"], "물기 (출혈 1)"],
		&"hunt":[&"basic", &"physical", 0, 1.6, [&"melee", &"bleed", &"summon"], "사냥시간 물기 (출혈 2)"]},
	"watch_tower":{
		&"basic":[&"basic", &"physical", 0, 1.8, [&"dark", &"projectile"], "감시 포탄 (후열)"],
		&"beam":[&"basic", &"magic", 0, 0.14, [&"dot", &"light"], "감시 광선 (앞열 · 0.25초마다)"]},
	"powder":{
		&"basic":[&"basic", &"magic", 8, 0.7, [&"wind", &"projectile"], "수리 깃 (보호막에 2배)"],
		&"recall":[&"ultimate", &"magic", 8, 0.15, [&"projectile"], "월광 폭풍 (돌아오는 깃털)"],
		&"storm":[&"ultimate", &"magic", 21, 0.35, [&"projectile"], "월광 폭풍 (황금 깃털, 5 + 월광 1당 2발 + 행운 5당 2발)"]},
	"count":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee", &"bleed"], "흡혈 (4번째: 상처 5초 · 피해 40% 회복)"],
		&"feast":[&"ultimate", &"magic", 3, 0.3, [&"area", &"dot"], "만찬의 시간 (6초, 1초마다 ÷ 공격속도)"],
		&"slam":[&"ultimate", &"magic", 15, 0.8, [&"area", &"bleed"], "진홍빛 선혈 (기본)"],
		&"blood":[&"ultimate", &"magic", 3, 0.08, [&"area", &"bleed"], "진홍빛 선혈 (선혈 1당)"]},
	"corrupt_mage":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"poison", &"projectile"], "산화"],
		&"spit":[&"ultimate", &"physical", 10, 0.9, [&"projectile", &"poison"], "부패 (침 1개)"],
		&"rot":[&"ultimate", &"magic", 3, 0.15, [&"dot"], "부패 (1초마다)"]},
	"nightmare_catcher":{
		&"basic":[&"basic", &"magic", 0, 1.0, [&"melee"], "배어내기"],
		&"hand":[&"ultimate", &"magic", 12, 1.0, [&"projectile", &"area", &"poison"], "꿈의 구체화 (악몽의 손길)"]},
	"nightmare_fiend":{
		&"basic":[&"basic", &"magic", 0, 1.0, [&"melee", &"summon"], "할퀴기"]},
	"dream_knight":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"vortex", &"melee", &"area"], "메이스 (원형 · 밀쳐냄 · 준 피해만큼 주변 아군 보호막)"]},
	"nebula_keeper":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee"], "성운 주먹 (3번째마다 소용돌이)"],
		&"nebula":[&"basic", &"magic", 4, 0.3, [&"dot", &"area", &"vortex"], "성운 소용돌이 (2.5초 · 0.5초마다)"]},
	"radish":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"area"], "파고들기 (맞은 적 도발 3초)"]},
	"chansol":{
		&"basic":[&"basic", &"physical", 0, 1.0, [&"melee", &"fire"], "할퀴기"],
		&"descent":[&"passive", &"physical", 30, 2.2, [&"fire", &"area"], "강림 (맞은 적 도발 4초)"],
		&"fireball":[&"ultimate", &"physical", 20, 1.8, [&"projectile", &"area", &"fire"], "화염구"]},
	"artillery":{
		&"basic":[&"basic", &"physical", 0, 1.2, [&"explosion", &"projectile"], "포탄 (치명타 시 폭발 크기 1.6배)"]},
	"void_nova":{
		&"basic":[&"basic", &"magic", 0, 1.1, [&"targeting", &"projectile"], "솟구침"],
		&"wave":[&"passive", &"magic", 5, 0.6, [&"poison", &"area"], "치명적인 파동 (맹독 1 · 소실점 보유자는 50%)"]},
}
## Damage every unit can deal regardless of character, using its main damage kind.
const TRANSCEND = [&"transcend", &"", 60, 5.0, [&"area"], "초월 · 검격"]
const ITEM = {&"dragon_heart":[&"item", &"magic", 15, 0.6, [&"fire", &"area"], "용의 심장"], &"chain_ring":[&"item", &"", 0, 0, [], "연쇄의 고리"],
	&"bleed":[&"item", &"physical", 0, 0, [&"dot"], "상처"], &"thorn_armor":[&"item", &"physical", 0, 0, [], "가시 갑옷"], &"shard_mirror":[&"item", &"magic", 0, 0, [], "반사 조각"], &"blood_burst":[&"item", &"physical", 0, 0, [], "피의 폭발"], &"afterimage":[&"item", &"", 0, 0.3, [&"melee"], "잔상"], &"recoil_wave":[&"item", &"physical", 0, 0, [&"area"], "충격파"], &"crystal_shot":[&"item", &"magic", 0, 0.2, [&"projectile", &"targeting"], "수정 탄"], &"orbit_blade":[&"item", &"physical", 0, 0.15, [&"melee", &"vortex"], "회전 칼날"], &"nebula_star":[&"item", &"magic", 0, 0.25, [&"light", &"area"], "별똥별"], &"saint_wave":[&"item", &"physical", 0, 0.8, [&"projectile"], "검기"], &"giant_fist":[&"item", &"physical", 0, 0, [&"melee"], "체중 실은 주먹"], &"storm_core":[&"item", &"", 5, 0.1, [&"wind", &"vortex", &"area", &"dot"], "폭풍 핵"], &"gasoline_can":[&"item", &"magic", 30, 0, [&"fire", &"explosion", &"area"], "휘발유 통"], &"tidal_trident":[&"item", &"magic", 60, 1.0, [&"area", &"vortex"], "해일 군주의 삼지창"], &"star_candle":[&"item", &"magic", 40, 0.8, [&"light", &"area"], "별빛 촛대"], &"chain_bomb":[&"item", &"", 0, 0, [&"explosion", &"area"], "연쇄 폭탄"], &"void_core":[&"item", &"magic", 8, 0.15, [&"dark", &"vortex", &"area", &"dot"], "공허 핵"], &"echo_staff":[&"item", &"magic", 0, 0, [], "메아리 지팡이"],
	&"element_stone":[&"item", &"magic", 10, 0.5, [&"explosion", &"area"], "원소 폭발석"], &"storm_crown":[&"item", &"magic", 15, 0.8, [&"lightning"], "폭풍의 왕관"], &"execution":[&"item", &"physical", 0, 0, [], "처형의 낫"],
	&"cursed_doll":[&"item", &"", 0, 0, [], "저주 인형"], &"star_shard":[&"item", &"magic", 20, 0.6, [&"explosion", &"area"], "별의 파편"],
	&"thunder_hammer":[&"item", &"", 12, 0.6, [&"lightning", &"area"], "뇌신의 망치"], &"gunner_shell":[&"item", &"", 0, 0, [&"projectile", &"explosion", &"area"], "포격수의 조준기"],
	&"giant_spear":[&"item", &"physical", 0, 0, [], "거인 사냥 창"], &"giant_ring":[&"item", &"", 0, 0, [&"area"], "거인의 반지"], &"overlord_wave":[&"item", &"physical", 10, 0.6, [&"melee", &"area"], "패왕의 건틀릿"],
	&"spirit_bolt":[&"item", &"magic", 6, 0.35, [&"projectile"], "정령 등불"], &"dragon_breath":[&"item", &"magic", 8, 0.35, [&"fire", &"area"], "새끼 용"],
	&"volcano_burst":[&"item", &"magic", 10, 0.5, [&"fire", &"explosion", &"area"], "화산의 심장"], &"wall_slam":[&"item", &"physical", 8, 0.3, [&"melee"], "벽치기 장갑"]}
## Turning-point special strategies; the ratio grows with tower progress (see EnemyStrategyPlanner).
const STRATEGY = {&"strategy_smash":[&"system", &"", 0, 2.0, [&"area"], "특수전략 · 강타"], &"strategy_cleave":[&"system", &"", 0, 1.5, [], "특수전략 · 가르기"], &"strategy_slash":[&"system", &"", 0, 1.3, [&"area"], "특수전략 · 참격"], &"strategy_sweep":[&"system", &"", 0, 2.4, [&"area"], "특수전략 · 휩쓸어 모으기"], &"strategy_shout":[&"system", &"", 0, 1.0, [&"area"], "특수전략 · 소리치기"], &"strategy_lava":[&"system", &"", 0, .2, [&"dot", &"area"], "특수전략 · 용암 붓기"], &"strategy_missile":[&"system", &"", 0, 2.6, [&"explosion", &"area"], "특수전략 · 미사일"], &"strategy_slug":[&"system", &"", 0, 2.2, [&"explosion", &"area"], "특수전략 · 폭발 슬러그"], &"strategy_leap":[&"system", &"", 0, 2.6, [&"area"], "특수전략 · 도약 후 내려치기"], &"card_trap":[&"system", &"", 0, 1.0, [], "전략카드 · 덫 지대"], &"card_meteor":[&"system", &"", 0, 1.0, [&"area"], "전략카드 · 유성 낙하"], &"card_execute":[&"system", &"", 0, 1.0, [], "전략카드 · 처형 선고"], &"card_gravity_orb":[&"system", &"", 0, 1.0, [&"area"], "전략카드 · 중력 구슬"], &"card_windstorm":[&"system", &"", 0, 1.0, [&"wind"], "전략카드 · 강풍"]}

## Element status damage (ElementEffects): the raw value is set by the status itself.
const STATUS = {&"flare_hp":[&"system", &"physical", 0, 0, [&"area"], "화려한 퇴장 (적 최대 HP 15%)"], &"monster_leap":[&"system", &"physical", 0, 1.2, [&"area"], "괴수 도약 (몬스터 시너지)"], &"black_hole":[&"system", &"magic", 0, 0.15, [&"area", &"dot", &"vortex", &"dark"], "사건의 지평선 (특이점 시너지 블랙홀)"], &"ruin_hand":[&"system", &"physical", 0, 0.8, [&"targeting"], "파멸의 손 (파멸자 시너지)"], &"burn":[&"system", &"magic", 4, 0, [&"fire", &"dot"], "화상"], &"burn_spread":[&"system", &"magic", 2, 0, [&"fire", &"dot"], "화염 확산"], &"poison":[&"system", &"magic", 1, 0, [&"poison", &"dot"], "맹독 (스택당)"], &"frostbite":[&"system", &"magic", 5, 0, [&"ice"], "동상 추가 피해"], &"chain_shock":[&"system", &"magic", 0, 0, [&"lightning"], "연쇄충격"], &"erosion":[&"system", &"magic", 6, 0, [&"dark", &"dot"], "침식"], &"bleed_pop":[&"system", &"physical", 3, 0, [&"bleed", &"dot"], "출혈 (스택당)"]}

static func row(type_id: int) -> Array:
	return STATS.get(_name(type_id), [&"physical", 30, 0, 0, 20, 10])
static func _name(type_id: int) -> String:
	return CharacterCatalog.NAMES[type_id] if type_id >= 0 and type_id < CharacterCatalog.NAMES.size() else ""
static func main_kind(type_id: int) -> StringName:return row(type_id)[0]
static func base_defense(type_id: int) -> float:return row(type_id)[1]
static func base_physical_defense(type_id: int) -> float:return row(type_id)[2]
static func base_magic_defense(type_id: int) -> float:return row(type_id)[3]
static func base_physical(type_id: int) -> float:return row(type_id)[4]
static func base_magic(type_id: int) -> float:return row(type_id)[5]

static func _spec(entry: Array, key: StringName, main: StringName) -> Dictionary:
	return {"key":key, "skill":entry[0], "kind":entry[1] if entry[1] != &"" else main, "base":float(entry[2]), "ratio":float(entry[3]), "tags":entry[4], "label":entry[5]}
## The unit's own damage instances, in table order (the transcendence slash last).
static func instances(type_id: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var table: Dictionary = DAMAGE.get(_name(type_id), {})
	for key in table:out.append(_skill(_spec(table[key], key, main_kind(type_id)), type_id))
	out.append(_spec(TRANSCEND, &"transcend", main_kind(type_id)))
	return out
## Spec for one damage instance; unknown keys fall back to the unit's basic attack (or a plain
## hit of its main kind).
## UnitBalance.SKILL: a per-skill damage correction scales both the flat part and the ratio.
static func _skill(d: Dictionary, type_id: int) -> Dictionary:
	var f: float = UnitBalance.skill(type_id, d.key)
	if f != 1.0:d.base *= f;d.ratio *= f
	return d
static func spec(type_id: int, key: StringName) -> Dictionary:
	var main: StringName = main_kind(type_id)
	var table: Dictionary = DAMAGE.get(_name(type_id), {})
	if table.has(key):return _skill(_spec(table[key], key, main), type_id)
	if key == &"transcend":return _spec(TRANSCEND, key, main)
	if ITEM.has(key):return _spec(ITEM[key], key, main)
	if STRATEGY.has(key):return _spec(STRATEGY[key], key, main)
	if STATUS.has(key):return _spec(STATUS[key], key, main)
	if table.has(&"basic"):return _spec(table[&"basic"], &"basic", main)
	return {"key":&"", "skill":&"system", "kind":main, "base":0.0, "ratio":1.0, "tags":[], "label":""}

## Whose table a damage instance comes from: the unit's own, except while 앵무새 is copying an
## ultimate, when every non-basic instance uses the copied unit's table.
static func spec_type(u, key: StringName) -> int:
	if u is BattleUnit and u.character_specific_state.has("mimicType"):
		if key != &"basic":return int(u.character_specific_state.mimicType)
		# A copied basic attack (armed by 대구경 저격수 / 탱크, or 샷건 / 굴절 that have no ultimate).
		if u.character_specific_state.has("mimicBasic"):return int(u.character_specific_state.mimicBasic)
	return u.data.type_id
## Physical or magic damage of a live unit or of stats (growth and items included).
static func damage_stat(u, kind: StringName) -> float:
	var stats = u.combat_stats if u is BattleUnit else u
	if stats != null and stats is UnitCombatStats:return stats.physical_damage if kind == &"physical" else stats.magic_damage
	return base_physical(u.data.type_id) if kind == &"physical" else base_magic(u.data.type_id)
## 정수 스텟 (스텟 개편): flat points per damage tag, element, &"element" (모든 속성) and
## &"ultimate" (UnitCombatStats.flat, synergies, trait cards). One point adds 1% of the skill's Lv.1
## damage (coef), so a skill's formula reads "기본 10 + 물리 100% + 근접 23%": every tag it carries,
## 모든 속성 once if it has an element, and 궁극기 on ultimate skills. Former "+X%" lines are +X points;
## physical / magic damage % became +X% of REF_DAMAGE (the average Lv.1 damage stat).
const ULTIMATE_STAT: StringName = &"ultimate"
const ELEMENT_STAT: StringName = &"element"
const REF_DAMAGE: float = 50
static var _lv1: Dictionary = {}
## Lv.1 physical and magic damage of a unit type (UnitBalance included), cached.
static func lv1_damage(type_id: int, kind: StringName) -> float:
	if not _lv1.has(type_id):
		var s := UnitCombatStats.from_table(CharacterCatalog.all()[type_id])
		_lv1[type_id] = [s.physical_damage, s.magic_damage]
	return _lv1[type_id][0 if kind == &"physical" else 1]
## Damage one flat point of a matching stat adds to `sp` of unit type `type_id`: its Lv.1 damage / 100
## times coef_scale, as a percentage rounded for the formula (5단계): under 10% to 1%, under 100% to
## 5%, else to 10%.
static func coef(type_id: int, sp: Dictionary) -> float:
	if float(sp.get("ratio", 0)) <= 0 or type_id < 0 or type_id >= CharacterCatalog.NAMES.size():return 0.0
	var pct: float = (float(sp.base) + lv1_damage(type_id, sp.kind) * float(sp.ratio)) * coef_scale(sp)
	return maxf(1.0, snappedf(pct, 1.0 if pct < 10 else (5.0 if pct < 100 else 10.0))) / 100.0
## Tag points count for less on hits that come often (as in LoL, where damage over time, many-hit
## and area skills get lower ratios): 지속 (a dot tag or "초마다" / "매초") x DOT_SCALE, else many
## hits (N발, 연속, 마다, 튕김, 관통, 탄창) x MULTI_SCALE; and 범위 x AREA_SCALE on top.
const DOT_SCALE: float = .5
const MULTI_SCALE: float = .7
const AREA_SCALE: float = .8
static var _multi: RegEx
static func coef_scale(sp: Dictionary) -> float:
	if _multi == null:_multi = RegEx.create_from_string("[0-9]+발(?!째)|연속|일제|마다|튈|튕|관통|탄창")
	var tags: Array = sp.get("tags", []);var label: String = str(sp.get("label", ""))
	var k: float = 1.0
	if &"dot" in tags or "초마다" in label or "매초" in label:k = DOT_SCALE
	elif _multi.search(label) != null:k = MULTI_SCALE
	if &"area" in tags:k *= AREA_SCALE
	return k
## The stats a skill's coefficient applies to: its tags, and 궁극기 on an ultimate.
static func flat_keys(sp: Dictionary) -> Array:
	var keys: Array = sp.get("tags", []).duplicate()
	if has_element(keys):keys.append(ELEMENT_STAT)
	if sp.get("skill", &"") == &"ultimate":keys.append(ULTIMATE_STAT)
	return keys
## Flat points `stats` holds for `sp`, summed.
static func flat_points(stats: UnitCombatStats, sp: Dictionary) -> float:
	var total: float = 0
	if stats == null or stats.flat.is_empty():return 0.0
	for k in flat_keys(sp):total += float(stats.flat.get(k, 0))
	return total
## The flat stats on one hit, as a multiplier of the damage the skill computed:
## 1 + (points x coef + extra physical / magic x ratio) / (base + damage stat x ratio). That is the
## same as adding them to the raw damage, and keeps whatever the skill does to its hit (distance
## fall-off, splits…). Hits that are not a ratio of the damage stat (status ticks…) get 1% a point.
static func flat_factor(stats: UnitCombatStats, type_id: int, sp: Dictionary, points: float, kind_add: float = 0) -> float:
	if points == 0 and kind_add == 0:return 1.0
	var ratio: float = float(sp.get("ratio", 0));var c: float = coef(type_id, sp)
	if c > 0 and stats != null:
		var nominal: float = float(sp.base) + damage_stat(stats, sp.kind) * ratio
		if nominal > 0:return maxf(0, 1 + (points * c + kind_add * ratio) / nominal)
	return maxf(0, 1 + points / 100.0 + kind_add / REF_DAMAGE)
## The skill formula as shown in 자세히 보기 (6단계): "기본 10 + 물리 100% + 근접공격 25%" and its
## value with `stats` (base + damage stat x ratio + flat points x coefficient, before 공격력 %).
## 모든 속성 points go into the element tag's term.
static func formula(type_id: int, sp: Dictionary, stats: UnitCombatStats) -> Array:
	var parts: Array = []
	if float(sp.base) > 0:parts.append("기본 %s" % _short(float(sp.base)))
	if float(sp.ratio) > 0:parts.append("%s %d%%" % [KIND_NAMES[sp.kind], roundi(float(sp.ratio) * 100)])
	var c: float = coef(type_id, sp)
	if c > 0:
		for k in flat_keys(sp):
			if k != ELEMENT_STAT:parts.append("%s %d%%" % [SKILL_NAMES[&"ultimate"] if k == ULTIMATE_STAT else TAG_NAMES[k], roundi(c * 100)])
	var value: float = float(sp.base) + damage_stat(stats, sp.kind) * float(sp.ratio) + flat_points(stats, sp) * c
	return [" + ".join(parts), value]
static func _short(v: float) -> String:return str(roundi(v)) if is_equal_approx(v, roundf(v)) else String.num(v, 1)
## Raw damage of one instance before any multiplier or mitigation.
static func raw(u, key: StringName) -> float:
	var s: Dictionary = spec(spec_type(u, key), key)
	var kind: StringName = s.kind
	# 메아리: an extra cast of the ultimate hits for less.
	var echo: float = SynergyCatalog.ECHO_DAMAGE if u is BattleUnit and s.get("skill", &"") == &"ultimate" and u.ultimate.cast.get("echo", false) else 1.0
	return (s.base + damage_stat(u, kind) * s.ratio) * echo
static func has_element(tags: Array) -> bool:
	return tags.any(func(t):return t in ELEMENTS)
## Damage before mitigation and critical hits: raw x attack % x (1 + bonuses) x element % x ultimate %.
static func estimate(spec_row: Dictionary, stats: UnitCombatStats, physical: float, magic: float, type_id: int = -1) -> float:
	var value: float = spec_row.base + (physical if spec_row.kind == &"physical" else magic) * spec_row.ratio
	if stats == null:return value
	value *= stats.attack * flat_factor(stats, type_id, spec_row, flat_points(stats, spec_row))
	if spec_row.skill == &"ultimate":value *= stats.ult_damage
	return value
## Mitigation multiplier for a defense value.
static func mitigation(defense: float) -> float:
	return MITIGATION / (MITIGATION + defense) if defense >= 0 else 2 - MITIGATION / (MITIGATION - defense)
