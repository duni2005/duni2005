class_name StatusCatalog
extends RefCounted
## 상태이상: every lasting effect a unit can carry — control, debuffs, buffs, marks, growth,
## unit-specific resources and item effects. ENTRIES describes each one (for the unit sheet's
## status tab and the codex); collect() lists the ones a unit carries right now, with a value.
## Works on a live BattleUnit, a guild member (between battles) or a room enemy (before battle).

## kind -> [label, colour]
const KINDS = {
	&"control":["제어", Color("ffb05e")],
	&"debuff":["약화", Color("ff7f8a")],
	&"mark":["표식", Color("c49dff")],
	&"buff":["강화", Color("7fe0a0")],
	&"growth":["성장", Color("ffd36b")],
	&"unique":["고유", Color("8fd0ff")],
	&"item":["아이템", Color("7fe8e0")],
	&"card":["전략카드", Color("e8c46a")],
	&"trial":["시련", Color("ff8a5a")],
}
const KIND_ORDER = [&"control", &"debuff", &"mark", &"buff", &"growth", &"unique", &"item", &"card", &"trial"]
## Statuses every unit can get or give (도감 상태이상 tab). One unit's, item's, card's or trial's own status is left out.
const COMMON = [&"stun", &"frozen", &"rooted", &"taunt", &"charm", &"drug_frenzy", &"disarmed", &"burn", &"poison", &"frost", &"frostbite", &"shock", &"headwind", &"slow", &"erosion", &"bleed_stack", &"bleed", &"surge_cut", &"no_heal", &"blind", &"altar_curse", &"red_contract", &"potion_green", &"potion_red", &"shield", &"iron", &"invincible", &"shadow", &"gust", &"counter", &"synergy"]
## key -> [name, kind, icon, description]
const ENTRIES = {
	# 시련 (TrialCatalog), shown while the battle has them.
	&"trial_quake":["넘어짐", &"trial", "trial_quake", "지진 시련. 땅이 흔들려 잠깐 넘어져 아무 행동도 할 수 없다."],
	&"trial_fog":["짙은 안개", &"trial", "trial_fog", "환경 시련. 안개 때문에 사거리가 30% 줄었다(최소 60)."],
	&"trial_counter":["시련 방어", &"trial", "sturdyShield", "카운터 시련. 이 적은 해당 종류의 피해를 60% 덜 받는다."],
	&"trial_regen":["끈질긴 생명", &"trial", "vital", "적 강화 시련. 매초 최대 HP 1%를 회복한다."],
	&"trial_berserk":["광폭화", &"trial", "berserkerHelm", "광전사들 시련. HP 30% 이하라 공격속도 +50%, 이동속도 +20%."],
	&"trial_vengeance":["복수심", &"trial", "vengeanceMask", "복수심 시련. 근처 동료가 쓰러질 때마다 공격력 +10% (최대 5중첩)."],
	&"trial_vanguard":["선봉대 돌격", &"trial", "chargeHorn", "선봉대 시련. 전투 시작 후 3초간 이동속도 +60%로 돌진한다."],
	&"arena_cheer":["투기장의 환호", &"growth", "arena", "투기장의 투사. 관중의 환호로 최대 HP가 30% 더 높다."],
	&"trial_elite":["정예", &"trial", "knightCrest", "정예 부대 시련. 엘리트 배율(HP · 공격 · 방어 · 몸집)이 적용됐다."],
	&"trial_warmth":["온기", &"trial", "trial_statue", "온기의 동상 근처. 매초 최대 HP 2%를 회복한다(받는 보호막 및 회복량 · 맹독 오염 적용)."],
	&"trial_split":["분열체", &"trial", "trial_split", "분열 시련으로 나뉜 적. HP 25% · 피해 30% · 몸집 80%, 다시 나뉘지 않고 궁극기를 쓸 수 없다."],
	# 패시브 전략카드 (on for the battle they are taken into).
	&"card_rally":["전열 정비", &"card", "rally", "패시브 카드. 전투 시작 시 아군 전원이 최대 HP 10% 보호막을 10초 동안 받았다."],
	&"card_resonance":["원소 공명", &"card", "resonance", "패시브 카드. 같은 속성 아군이 많을수록 그 속성 아군의 피해가 1명당 10%씩 증가한다."],
	&"card_command_flag":["지휘 깃발", &"card", "command_flag", "패시브 카드. 터닝포인트에 들어갈 때마다 아군 전원의 HP를 10% 회복한다."],
	&"card_indomitable":["불굴의 의지", &"card", "indomitable", "패시브 카드. 이번 전투에서 처음 쓰러질 아군 1명이 HP 30%로 버티고 2초 무적이 된다."],
	&"card_lunchbox":["망고 도시락", &"card", "lunchbox", "패시브 카드. 이 전투에서 이기면 출정해 살아남은 아군이 HP 15%를 회복한다."],
	&"stun":["기절", &"control", "status/stun", "아무 행동도 할 수 없다. 감전 5스택, 송곳, 특수 전략 등으로 걸린다."],
	&"frozen":["빙결", &"control", "status/frozen", "얼음에 갇혀 움직일 수 없다(기절). 풀리면 동상이 남는다."],
	&"tether":["말뚝 속박", &"control", "unit/26", "말뚝 주변 작은 원 밖으로 나갈 수 없다."],
	&"magnet":["자석 결속", &"control", "unit/30", "다른 적과 자석으로 묶여 함께 끌려가고, 받는 피해의 일부가 짝에게도 간다."],
	&"rooted":["속박", &"control", "status/rooted", "제자리에 묶여 이동할 수 없다."],
	&"puppet":["조종", &"control", "unit/25", "인형술사에게 조종당해 원래 편을 공격하고, 조종 실에 0.5초마다 피해를 입는다."],
	&"taunt":["도발", &"control", "status/taunt", "도발한 유닛만 노린다."],
	&"blade_wound":["칼날상처", &"debuff", "unit/71", "죄수 사냥꾼의 칼날 부메랑에 맞을 때마다 쌓인다. 4스택이 되면 모두 소모해 추가 피해와 출혈 4를 받는다."],
	&"tower_beam":["감시 광선", &"debuff", "unit/76", "감시탑 앞열의 광선을 맞는 중. 방어력 -40%."],
	&"tower_slow":["감시 포격", &"debuff", "unit/76", "감시탑 후열의 포탄을 맞았다. 공격속도 -40%."],
	&"scout_blade":["칼날", &"debuff", "unit/87", "몰락한 척후병의 칼날에 맞을 때마다 1 쌓인다. 칼날의 저주 상태의 척후병은 칼날 5당 마법 피해 10을 더 준다."],
	&"ring":["울림", &"buff", "unit/91", "벨라트릭스의 파동. 5가 되면 모두 써서 울려퍼지는 메아리가 된다."],
	&"omen":["징조", &"buff", "unit/95", "대주교가 법진을 완성할 때마다 1 쌓인다(최대 4). 1.5초마다 모든 적에게 징조만큼 피해를 주고, 4가 되면 종말을 부른다."],
	&"drawing":["법진", &"buff", "unit/95", "법진을 그리는 중. 받는 피해 -70%, 넉백 면역."],
	&"starEcho":["별의 잔향", &"buff", "unit/93", "히유와 아군이 HP 50을 회복할 때마다 1 쌓인다. 찬란한 별이 모두 써서 별의 피해와 크기를 키운다."],
	&"echo_ring":["울려퍼지는 메아리", &"buff", "unit/91", "0.5초마다 주위 아군을 치유하고 궁극기 게이지를 채운다."],
	&"torrent":["격류", &"debuff", "unit/91", "벨라트릭스의 파동. 5가 되면 모두 써서 요동치는 격류가 된다."],
	&"surge":["요동치는 격류", &"debuff", "unit/91", "0.5초마다 주위의 같은 편 모두가 소용돌이 피해를 받고 치유 감소 40%가 걸린다."],
	&"surge_cut":["치유 감소", &"debuff", "term_heal_cut", "받는 치유가 줄어든다. 맹독 · 응시 · 요동치는 격류 등 여러 효과가 걸고, 겹치면 곱으로 줄어든다."],
	&"gate_ward":["파수꾼의 보호", &"buff", "unit/90", "천국 문지기의 결계. 닿는 적 투사체를 파괴한다."],
	&"gaze":["응시", &"debuff", "unit/89", "지켜보는자의 응시. 치유 감소 40%. 2초마다 마법 피해를 받는다(지켜보는자의 공격속도에 비례해 빨라짐)."],
	&"blade_curse":["칼날의 저주", &"buff", "unit/87", "몰락한 척후병의 궁극기. 공격속도 +25%. 기본공격이 적의 칼날 5당 마법 피해 10을 더 준다."],
	&"bombard":["폭격", &"buff", "unit/75", "포병의 궁극기. 치명타 확률 +50%, 공격속도 +30%. 100%를 넘는 치명타 확률 10%당 기본공격마다 포탄을 1발 더 쏜다."],
	&"hunt_time":["사냥시간", &"buff", "unit/72", "이동속도가 빨라지고 물기가 강해지며, 하운드 로드의 치명타 확률과 치명타 피해를 쓴다."],
	&"vanishing_point":["소실점", &"debuff", "unit/74", "받는 피해가 5% 늘고, 6초마다 스택 수만큼 치명적인 파동을 일으켜 주변 아군에게 피해와 맹독을 준다."],
	&"prison_mark":["죄수 표식", &"debuff", "unit/71", "칼날상처를 받을 때마다 추가 피해를 받는다."],
	&"lord_erosion":["군주의 침식", &"debuff", "unit/61", "어둠 속성 공격에 맞을 때마다 쌓인다. 파멸의 군주의 군단강림이 모두 흡수해 군단을 불러낸다."],
	&"light_spirit":["빛의 투지", &"growth", "unit/60", "아군이 근접공격을 할 때마다 쌓인다. 여명에 모두 써서 HP를 회복하고, 20개마다 대시 베기를 1회 더 한다."],
	&"blind":["실명", &"debuff", "status/blind", "기본공격을 할 수 없다."],
	&"cursed_power":["저주받은 힘", &"buff", "unit/67", "매초 HP를 회복한다."],
	&"gale":["거센 바람", &"debuff", "unit/70", "폭풍의 기사가 일으킨 바람 때문에 이동속도가 15% 줄었다."],
	&"wired":["전선", &"debuff", "unit/69", "피뢰침 골렘의 전선에 묶여 매초 피해를 받는다. 골렘이 받은 피해의 일부도 전선을 타고 들어온다."],
	&"charm":["매혹", &"control", "status/charm", "매혹한 유닛 쪽으로 천천히 걸어가며 공격 · 궁극기를 쓸 수 없다."],
	&"duel":["결투", &"control", "unit/08", "가위바위보 승부 중이다. 다른 유닛의 공격은 크게 줄어든다."],
	&"swallowed":["삼켜짐", &"control", "unit/24", "개구리에게 삼켜져 있다."],
	&"retreat":["후퇴 명령", &"control", "give_up", "전략 명령에 따라 물러나는 중이다."],
	&"burn":["화상", &"debuff", "stat/fire", "1.5초마다 1스택이 타며 지속 피해를 받고, 곁의 아군도 그을린다."],
	&"poison":["맹독", &"debuff", "stat/poison", "스택은 전투 내내 남고 매초 스택당 피해를 받는다. 주는 보호막 및 회복량 -40% · 받는 보호막 및 회복량 -40%."],
	&"frost":["빙결 스택", &"debuff", "status/frozen", "10스택이 되면 빙결 4초. 4초간 새로 쌓이지 않으면 녹는다."],
	&"frostbite":["동상", &"debuff", "status/frostbite", "받는 피해 +10%. 빙결 스택 대신 추가 피해 5를 받는다."],
	&"shock":["감전", &"debuff", "status/shock", "5스택이 되면 기절 2초에 걸린다."],
	&"headwind":["역풍", &"debuff", "hawkFeather", "이동속도 -30%, 공격속도 -20%."],
	&"slow":["둔화", &"debuff", "status/slow", "이동속도 -30%."],
	&"erosion":["침식", &"debuff", "status/erosion", "이동 외 행동마다 피해를 받고, 받는 치명타 피해 +25%."],
	&"curse":["축소 저주", &"debuff", "unit/11", "챌런에게 맞아 몸이 작아졌다. 받는 피해 +15%."],
	&"cosmic":["우주 표식", &"debuff", "unit/22", "은하에게 찍혀 주는 피해 -30%."],
	&"gift_weak":["선물: 취약", &"debuff", "unit/42", "산타의 선물. 받는 피해 +50%."],
	&"whisper":["속삭임", &"debuff", "unit/37", "속삭이는 자의 바늘 스택. 3스택이 되면 터지며 최대 HP 5% 추가 피해(마법 · 어둠)."],
	&"targeted":["목표", &"debuff", "unit/34", "석궁의 목표지정 탄에 맞았다. 받는 피해 +10%, 받는 바람 피해 +15%."],
	&"light_mark":["광휘 표식", &"mark", "star", "다른 유닛이 직접 공격으로 터뜨리면 터뜨린 유닛이 최대 HP 5% 회복."],
	&"dark_mark":["암흑 표식", &"mark", "skull", "다른 유닛이 직접 공격으로 터뜨리면 그 공격 피해 +20%."],
	&"saint":["성자", &"mark", "unit/19", "광신도가 따르는 성자. 따르는 광신도마다 주는 피해 +10%."],
	&"gift_power":["선물: 힘", &"buff", "unit/42", "산타의 선물. 공격력 +50%."],
	&"focus_fire":["집중 포화", &"debuff", "cursedTarget", "전략카드. 적 전원의 표적이 된다. 받는 피해 증가."],
	&"blood_pact":["피의 계약", &"buff", "bleedBlade", "전략카드. 공격력 증가."],
	&"seize":["가로챈 무기", &"buff", "battle", "전략카드. 적의 무기를 가로챘다. 공격력 +20%."],
	&"seized":["무기 빼앗김", &"control", "battle", "전략카드. 무기를 빼앗겨 이번 전투에서 기본공격과 궁극기를 쓸 수 없다."],
	&"card_bounty":["현상금 카드", &"mark", "gold", "전략카드. 시간 안에 처치되면 골드를 준다."],
	&"overload":["과부하", &"mark", "status/shock", "전략카드. 다음 궁극기가 끝나면 기절 3초."],
	&"decoy":["미끼 인형", &"unique", "status/taunt", "전략카드. 주변 적이 이 인형만 공격한다. 시간이 다 되면 사라진다."],
	&"bleed_stack":["출혈", &"debuff", "term_bleed", "피해를 받을 때마다 스택당 3 추가 피해를 받고 스택이 1 줄어든다."],
	&"parasite":["기생", &"debuff", "unit/53", "홀리우드가 붙어 있다. 치유 감소 85%, 공격력 -10%."],
	&"parasiting":["기생 중", &"unique", "unit/53", "적에게 붙어 지정할 수 없다. 공격속도가 크게 줄어든다."],
	&"no_heal":["치유불가", &"debuff", "term_noheal", "모든 종류의 회복을 받을 수 없다."],
	&"sol_away":["강림", &"unique", "unit/96", "하늘로 뛰어올라 잠시 전투에서 빠졌다. 적이 가장 많은 곳에 떨어져 큰 폭발을 일으키고, 맞은 적을 도발한다."],
	&"sol_casts":["화염구", &"unique", "unit/96", "궁극기를 쓸 때마다 1 쌓인다. 4번째마다 궁극기가 끝난 뒤 다시 강림한다."],
	&"sol_pending":["강림 준비", &"buff", "unit/96", "이번 궁극기가 끝나면 다시 강림한다."],
	&"moo_under":["파고들기", &"unique", "unit/97", "땅속에 들어가 보이지 않고 공격받지 않는다. 적이 가장 많은 곳에서 솟아올라 피해를 주고 도발한다."],
	&"moo_sun":["광합성", &"buff", "unit/97", "햇빛을 받는 중. 기본공격을 하지 않고 받는 피해 -80%, 매초 HP를 회복한다."],
	&"pow_feathers":["수리 깃", &"unique", "unit/98", "땅에 꽂힌 파우더의 깃털. 월광 폭풍이 모두 불러들여 월광으로 바꾼다."],
	&"pow_moon":["월광", &"buff", "unit/98", "이번 월광 폭풍에 모은 월광. 많을수록 황금 깃털을 더 많이 뿌린다."],
	&"neb_mark":["성운의 표식", &"buff", "unit/99", "성운지기의 표식. 받는 보호막 및 회복량이 오른다. 표식을 가진 아군이 쓰러지면 성운지기가 가져간다."],
	&"neb_hits":["성운 주먹", &"unique", "unit/99", "주먹이 맞을 때마다 1 쌓인다. 3번째 주먹마다 맞은 곳에 성운 소용돌이를 남긴다."],
	&"count_bites":["흡혈", &"unique", "unit/100", "물 때마다 1 쌓인다. 4번째 물기마다 상처를 남기고 준 피해의 40%를 회복한다."],
	&"feast":["만찬의 시간", &"buff", "unit/100", "진홍빛 선혈. 주위 적에게 계속 마법 피해를 주고, 피해를 준 적마다 선혈 1을 모은다. 끝나면 핏빛 구체를 내리찍는다."],
	&"count_blood":["선혈", &"growth", "unit/100", "만찬의 시간에 모은 선혈. 많을수록 내리찍기의 피해와 범위가 커진다."],
	&"nm_charge":["꿈의 구체화", &"unique", "unit/102", "제자리에서 힘을 모으는 중. 다 모이면 악몽의 손길을 던진다."],
	&"nm_spore":["악몽 포자", &"debuff", "unit/102", "악몽의 손길에 맞아 몸속에서 포자가 자라고 있다. 시간이 다 되면 악귀가 깨어난다(쓰러져도 깨어난다)."],
	&"dream_zone":["몽환", &"buff", "unit/104", "꿈결의 기사의 몽환 영역. 영역 밖의 적에게 피해를 받지 않고, 방어력 +25%. 받는 보호막은 회복으로 바뀐다."],
	&"rot":["부패", &"debuff", "unit/101", "1초마다 마법 피해를 받는다. 방어력 -60%, 보호막이 받는 피해 +100%."],
	&"krampus_sack":["붉은 포대", &"control", "unit/50", "크람푸스의 포대 안. 행동할 수 없고 매초 피해를 받는다. 크람푸스가 피해를 입으면 풀려난다."],
	&"bounty":["현상금", &"mark", "unit/44", "바운티 헌터가 건 현상금. 받는 피해 +5%, 처치되면 헌터가 100 G를 받는다."],
	&"top_boost":["폭주 회전", &"buff", "unit/43", "팽이가 더 빠르고 강하게 회전한다."],
	&"drug_frenzy":["광란", &"control", "term_frenzy", "이성을 잃었다. 저돌적으로 가장 가까운 아군부터 공격한다(아군이 없으면 적). 주는 피해 +5%, 받는 피해 +15%."],
	&"suppress":["억제 약물", &"debuff", "unit/45", "억제 약물에 맞았다. 공격속도 -30%, 이동속도 감소."],
	&"disarmed":["놓침", &"control", "status/disarmed", "무기를 놓쳤다. 무기를 다시 주울 때까지 기본공격과 궁극기를 쓸 수 없고, 무기를 주우러 가는 것을 가장 먼저 한다."],
	&"shield":["보호막", &"buff", "status/shield", "피해를 먼저 흡수한다."],
	&"iron":["철벽", &"buff", "iron", "받는 피해가 크게 줄어든다."],
	&"invincible":["무적", &"buff", "term_invincible", "어떤 피해도 받지 않는다."],
	&"rescued":["구조 보호", &"buff", "unit/17", "히어로가 구하러 오는 중이라 피해를 받지 않는다."],
	&"gust":["기류", &"buff", "stat/wind", "스택당 공격속도 +5%, 바람 피해 +3%. 직접 공격에 맞으면 사라진다."],
	&"counter":["반격 강화", &"buff", "redo", "공격을 피하거나 막은 직후, 다음 공격이 강해진다."],
	&"blessing":["성기사의 축복", &"buff", "unit/16", "주는 피해 +30%."],
	&"guard":["수호 자세", &"buff", "unit/10", "두비두밤이 버티며 막는 중이다. 막을 때마다 수호 스택이 쌓인다."],
	&"guard_stacks":["수호 스택", &"buff", "unit/10", "다음 공격의 범위·이동속도가 스택만큼 커진다."],
	&"guardian_ult":["수호자 결의", &"buff", "unit/04", "수호자 궁극기가 지속되는 중이다."],
	&"quicken":["촉진", &"buff", "unit/56", "매초 궁극기가 충전되고 공격속도 +50%."],
	&"reflect":["반사", &"buff", "unit/21", "금간 거울이 공격을 되돌려 보낸다."],
	&"shadow":["은신", &"buff", "term_stealth", "적에게 보이지 않는다. 공격하면 드러난다."],
	&"frenzy":["광분", &"buff", "unit/19", "성자를 잃은 광신도. 공격력·공격속도 +30%."],
	&"rescue_ready":["구조 대기", &"buff", "unit/17", "아군이 치명상을 입으면 한 번 구하러 날아간다."],
	&"predator":["포식 성장", &"growth", "unit/12", "처치할 때마다 몸집과 힘이 커진다(스택당 크기 +4%)."],
	&"shrink":["축소 · 가속", &"growth", "unit/11", "챌런이 피해를 받을수록 작아지고 빨라진다(스택당 이동속도 +4%)."],
	&"split":["분열", &"growth", "unit/35", "슬라임이 쓰러질 때마다 HP 25% · 피해량 30%인 두 마리로 나뉜다(최대 2번). 마지막 분열체는 궁극기를 쓸 수 없다."],
	&"giant_split":["분열", &"growth", "unit/77", "거대 슬라임이 쓰러질 때마다 터지며 HP 45%인 두 마리로 나뉜다(최대 4번). 나뉠 때마다 피해량이 10%씩 줄고, 마지막 분열체는 터지기만 한다."],
	&"mimic":["흉내", &"unique", "unit/36", "앵무새가 적의 궁극기를 흉내 내는 중이다. 그 궁극기의 피해는 원래 주인의 표를 따른다."],
	&"plague_fog":["역병 안개", &"unique", "unit/38", "역병이 맵 전체를 안개로 덮고 있다. 0.5초마다 모든 적이 피해를 받는다."],
	&"golem_charge":["증기 차징", &"unique", "unit/39", "빙하 골렘이 증기를 모으는 중이다. 다 모이면 폭발해 주변 적을 빙결시킨다."],
	&"hunted":["사냥 표식", &"debuff", "unit/78", "검은 사냥꾼의 사냥감. 검은 사냥꾼이 가장 먼저 노린다."],
	&"overwhelm":["압도", &"buff", "unit/78", "사냥 표식의 적에게 주는 피해 +20%, 다른 적에게 받는 피해 -60%."],
	&"steel_down":["행동불능", &"control", "unit/81", "쓰러진 강철기사. 움직이지 않고 회복할 수 없다. 기사 5명이 모두 행동불능이 되면 강철기사단장으로 합쳐진다."],
	&"black_moon":["검은달", &"buff", "unit/78", "검은 사냥꾼의 2페이즈. 투사체가 커지고 강해지며, HP 17% 이하인 사냥 표식의 적을 처형하고, 매초 가까운 적 3명의 발 아래에서 검은 가시가 솟는다."],
	&"ammo":["탄약", &"unique", "supply", "기관총의 남은 탄약. 다 쓰면 4초 재장전."],
	&"bolts":["화살 탄창", &"unique", "unit/34", "석궁의 남은 화살. 한 발이 기본공격 1회이며, 다 쓰면 1.4초 재장전."],
	&"reload":["재장전", &"unique", "supply", "탄약을 다시 채우는 중이다(기관총은 이동속도 -60%, 석궁은 -20%)."],
	&"oil":["기름", &"unique", "unit/32", "화염방사기의 기름. 6 이상이어야 분사를 시작한다."],
	&"sniper_burst":["연속 저격 준비", &"unique", "unit/06", "다음 저격이 연속 3발이 된다."],
	&"tank_flame":["화염 포탄 준비", &"unique", "unit/18", "다음 포탄이 화염 포탄이 된다."],
	&"vigor_totem":["활력 토템", &"item", "vigorTotem", "5초마다 주변 아군 HP를 회복시킨다."],
	&"charge_totem":["충전 토템", &"item", "chargeTotem", "4초마다 주변 아군의 궁극기를 충전한다."],
	&"potion_green":["초록 약물", &"debuff", "potion_green", "마녀 오두막에서 마신 약물이다. 최대 HP +500을 얻고 공격력 -30%가 된다. (영구 · 승급해도 남는다)"],
	&"potion_red":["붉은 약물", &"debuff", "potion_red", "마녀 오두막에서 마신 약물이다. 공격력 +25%를 얻고 받는 피해 +30%가 된다. (영구 · 승급해도 남는다)"],
	&"red_contract":["붉은 계약", &"debuff", "redContract", "붉은 계약서에 서명한 유닛이다. 고대 아이템을 4개까지 장착할 수 있지만, 고대가 아닌 아이템 1개마다 받는 피해 +15%가 된다. (영구 · 승급해도 남는다)"],
	&"altar_curse":["제단의 저주", &"debuff", "altarCurse", "제단의 힘을 받다 실패해 걸린 저주다. 받는 피해 +10%가 된다. (영구 · 승급해도 남는다)"],
	&"kill_growth":["처치 성장", &"item", "fang", "처치할 때마다 공격력이 영구히 오른다."],
	&"opening_awl":["개전 송곳", &"item", "thickAwl", "전투 시작 시 송곳을 던져 맞은 적을 기절시킨다."],
	&"phoenix":["불사조의 깃털", &"item", "phoenixFeather", "전투당 1회, 쓰러지면 HP 40%로 부활하고 2초 무적."],
	&"hourglass":["시간의 모래시계", &"item", "hourglass", "궁극기를 쓴 직후 게이지 35%를 되찾는다."],
	&"dragon_heart":["용의 심장", &"item", "dragonHeart", "주기적으로 주변에 화염 폭발을 일으킨다."],
	&"victory_gold":["황금 토큰", &"item", "goldToken", "살아서 승리하면 골드를 얻는다."],
	# Item statuses (ItemEffects; 0.96 아이템 재점검; numbers in ItemTuning).
	&"bleed":["상처", &"debuff", "term_wound", "베여 상처를 입었다. 0.5초마다 물리 지속 피해를 받는다. 다시 걸리면 시간이 갱신된다."],
	&"weak_exposed":["약점 노출", &"debuff", "weakEye", "약점 간파의 눈에 약점을 들켰다. 모든 공격에 받는 피해 +12%."],
	&"berserk":["광전", &"buff", "berserkerHelm", "광전사의 투구. HP가 절반 이하인 동안 공격속도가 크게 오른다."],
	&"hunt":["사냥 본능", &"buff", "hunterShuriken", "사냥꾼의 표창. 처치 직후 잠시 공격속도가 크게 오른다."],
	&"first_strike":["첫 일격", &"buff", "firstStrikeRing", "첫 일격의 반지. 다음 기본공격의 피해가 크게 오른다(8초마다 다시 준비)."],
	&"counter_crit":["치명 반격", &"buff", "counterShield", "반격의 방패. 막거나 피한 직후라 다음 공격이 반드시 치명타다."],
	&"veil_strike":["암살 일격", &"buff", "oblivionVeil", "암살자의 장막. 은신 중이라 공격 피해가 2배다. 공격하면 드러난다."],
	&"regen_barrier":["재생 장벽", &"buff", "lifeResonance", "생명의 공명. 궁극기 직후 잠시 받는 피해가 줄어든다."],
	&"soul_harvest":["영혼 수확", &"growth", "soulReaper", "영혼 수확자. 전장에서 누군가 쓰러질 때마다 최대 HP와 공격력이 오른다."],
	&"overdrive":["폭주", &"growth", "overdriveEngine", "폭주 기관. 전투 동안 매초 공격속도가 쌓인다."],
	&"smash_ready":["강타 준비", &"unique", "steelGreatsword", "강철 대검. 기본공격 세 번째마다 강타가 나간다."],
	&"synergy":["시너지", &"buff", "star", "출전한 유닛들의 시너지 효과. 이 전투에서만 적용됩니다."],
	&"royal_blessing":["왕실의 축복", &"buff", "unit/48", "왕실 전사의 특수전략. 받는 피해 -5%, 공격력 +10%."],
	&"royal_fury":["왕의 분노", &"unique", "unit/48", "왕실 전사 2페이즈. HP 50% 이하에서 붉게 타오르며 근위대를 불렀다."],
	&"royal_guard":["왕실 근위대", &"unique", "unit/48", "왕실 전사가 부른 전사. 시간이 다 되면 왕에게 흡수되어 왕의 HP를 10% 회복시킨다."],
	&"mirror_clone":["거울 분신", &"unique", "twinMirror", "쌍둥이의 거울이 만든 분신. 아이템 효과와 궁극기가 없고, 쓰러져도 손실이 없다."],
	&"rewind_ready":["되감기 준비", &"unique", "rewindClock", "시간술사의 시계. 쓰러질 피해를 받으면 5초 전의 HP와 위치로 되돌아간다(전투당 1회)."],
	&"blood_blessing":["피의 가호", &"item", "bloodChalice", "피의 성배. 직접 공격으로 준 피해의 일부를 회복한다(아군 전원)."],
	&"war_drum":["전쟁의 북", &"item", "warDrum", "전쟁의 북. 아군 전원의 공격속도가 오른다(전투 초반에는 더 크게)."],
	&"king_aura":["왕의 가호", &"item", "cursedCrown", "왕의 왕관. 왕관을 쓴 아군이 살아 있는 동안 모든 스탯이 오른다."],
	&"greed":["탐욕", &"item", "greedPouch", "탐욕의 황금손. 처치할 때마다 골드를 모은다(탑에서만 지급)."],
	# 0.97 빌드 지원 아이템
	&"beast_form":["야수 변신", &"buff", "beastHide", "야수의 가죽. 몸집 · 공격속도 · 이동속도가 크게 오르고 준 피해의 일부를 회복한다."],
	&"spirit":["영혼", &"unique", "soulLantern", "영혼의 등불이 불러낸 쓰러진 아군의 영혼. 잠시 더 싸우다 사라지고, 사라져도 손실이 없다."],
	&"time_stop":["시간 정지", &"control", "thiefWatch", "시간 도둑의 회중시계. 시간이 멈춰 아무것도 할 수 없다."],
	&"banner_aura":["깃발 범위", &"buff", "legionBanner", "군단장의 깃발 근처. 공격력이 오르고 받는 피해가 줄어든다."],
	&"dragon_stage":["용 성장 단계", &"growth", "dragonEgg", "새끼 용의 알. 전투에 이길 때마다 새끼 용이 자라 불길이 세진다."],
	&"cape_dodge":["결투가의 몸놀림", &"buff", "duelCape", "결투가의 망토. 회피할 때마다 공격속도가 올라간다."],
	&"vengeance":["복수심", &"growth", "vengeanceMask", "복수의 가면. 쓰러진 아군마다 공격력 · 공격속도가 오른다."],
	&"crest_taunt":["기사의 도전", &"control", "knightCrest", "수호 기사의 문장. 문장을 낀 유닛만 공격한다."],
	&"deep_freeze":["영구 동토", &"debuff", "permafrostScepter", "영구 동토의 왕홀로 얼어붙어 받는 피해가 크게 늘어난다."],
	&"charge_ready":["돌격 준비", &"buff", "chargeHorn", "돌격 나팔. 다음 공격이 대상을 기절시킨다."],
	&"pact_off":["계약 중단", &"debuff", "pactSeal", "계약의 인장. 골드가 모자라 이번 전투는 스탯 보너스가 꺼졌다."],
	&"lonely_king":["고독한 왕", &"buff", "lonelyKingSword", "고독한 왕의 검. 비어 있는 출정 칸만큼 모든 스탯이 오른다."],
	&"item_growth":["아이템 성장", &"growth", "conquerorCrown", "런 동안 자라는 아이템(정복 층 · 연승 · 대기 · 신앙)."],
}

## The 시련 a live unit is under (the quake's fall is shown in place of 기절).
static func _trial_rows(u: BattleUnit, s: Dictionary, add: Callable) -> void:
	if _num(s, "fogRange") > 0:add.call(&"trial_fog", "사거리 ×%.1f" % _num(s, "fogRange"))
	if _num(s, "arenaCheer") > 0:add.call(&"arena_cheer")
	if not TrialEffects.enemy_side(u):return
	var guards: Array = u.battle.trials.filter(func(t):return TrialCatalog.kind_of(t) == TrialCatalog.COUNTER)
	if not guards.is_empty():add.call(&"trial_counter", " · ".join(guards.map(func(t):return TrialCatalog.name_of(t))))
	if TrialEffects.on(u.battle, &"regen"):add.call(&"trial_regen", "초당 1%")
	if TrialEffects.berserk(u):add.call(&"trial_berserk")
	if _num(s, "vengeanceStacks") > 0:add.call(&"trial_vengeance", "%d중첩" % int(_num(s, "vengeanceStacks")))
	if TrialEffects.vanguard(u):add.call(&"trial_vanguard", _secs(TrialCatalog.VANGUARD_TIME - u.battle.clock.elapsed))
	if _num(s, "trialWarmth") > 0:add.call(&"trial_warmth", "초당 2%")
	if _num(s, "trialSplit") > 0:add.call(&"trial_split")
	if _num(s, "trialElite") > 0 or u.combat_stats != null and u.combat_stats.rank == &"elite" and TrialEffects.on(u.battle, &"elite_squad"):add.call(&"trial_elite")
static func entry(key: StringName) -> Array:return ENTRIES.get(key, ["", &"buff", "star", ""])
static func kind_label(key: StringName) -> String:return KINDS[entry(key)[1]][0]
static func kind_color(key: StringName) -> Color:return KINDS[entry(key)[1]][1]

static func _secs(t: float) -> String:return "%.1f초" % t
static func _stacks(n: float) -> String:return "%d스택" % int(n)

## The unit's state as one dictionary of the persisted keys (character state plus the shield /
## iron / stun / invincible fields of a live unit).
static func _state(subject) -> Dictionary:
	if subject is BattleUnit:
		var s: Dictionary = subject.character_specific_state.duplicate()
		for key in StrategyEffects.FIELDS:s[key] = float(subject.get(StrategyEffects.FIELDS[key]))
		return s
	if subject is GuildMemberState:return subject.character_specific_state
	if subject is EnemyRoomState:return subject.persistent_state
	return {}
static func _num(s: Dictionary, key: String) -> float:
	var v = s.get(key, 0)
	return float(v) if v is int or v is float else 0.0

## Statuses the unit carries now, in KIND_ORDER: [{key, value}] where value is a short text such as
## "3스택" or "2.4초" (may be empty). `stats` adds the item effects of its equipment.
static func collect(subject, stats: UnitCombatStats = null, type_id: int = -1) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var add := func(key: StringName, value: String = ""):rows.append({"key": key, "value": value})
	var s: Dictionary = _state(subject)
	var u: BattleUnit = subject if subject is BattleUnit else null
	if u != null:
		stats = u.combat_stats if u.combat_stats != null else stats;type_id = u.data.type_id
	elif subject is GuildMemberState:type_id = subject.unit_type_id
	elif subject is EnemyRoomState:type_id = subject.unit_type_id;stats = subject.combat_stats if stats == null else stats
	var now: float = u.battle.clock.elapsed if u != null else 0.0
	# 제어
	if _num(s, "stun") > 0:add.call(&"trial_quake" if _num(s, "quakeTime") > 0 else &"frozen" if _num(s, "frozenTime") > 0 else &"stun", _secs(_num(s, "stun")))
	if u != null and not u.battle.trials.is_empty():_trial_rows(u, s, add)
	if _num(s, "tetherTime") > 0:add.call(&"tether", _secs(_num(s, "tetherTime")))
	if _num(s, "magnetTime") > 0:add.call(&"magnet", _secs(_num(s, "magnetTime")))
	if u != null:
		if _num(s, "rootedUntil") > now and not s.has("decoyTime"):add.call(&"rooted", _secs(_num(s, "rootedUntil") - now))
		if not u.puppet_control.is_empty():add.call(&"puppet")
		if u.taunted_until > now:add.call(&"taunt", _secs(u.taunted_until - now))
		if not u.duel.is_empty():add.call(&"duel")
		if not u.lost_sword.is_empty():add.call(&"seized" if u.lost_sword.get("seized",false) else &"disarmed")
		if not u.frog_carrier.is_empty():add.call(&"swallowed")
		if u.command_retreat_until > now:add.call(&"retreat", _secs(u.command_retreat_until - now))
	if _num(s, "charmTime") > 0:add.call(&"charm", _secs(_num(s, "charmTime")))
	if _num(s, "blindTime") > 0:add.call(&"blind", _secs(_num(s, "blindTime")))
	if u != null and ElementEffects.gale(u):add.call(&"gale")
	if u != null and u.battle.units.any(func(v):return v.alive and v.data.type_id == CharacterCatalog.LIGHTNING_ROD and u.battle_id in v.character_specific_state.get("wires", [])):add.call(&"wired")
	if _num(s, "cursedPowerTime") > 0:add.call(&"cursed_power", _secs(_num(s, "cursedPowerTime")))
	if u != null and _num(s, "huntUntil") > u.battle.clock.elapsed:add.call(&"hunt_time", _secs(_num(s, "huntUntil") - u.battle.clock.elapsed))
	if _num(s, "voidStacks") > 0:add.call(&"vanishing_point", str(int(_num(s, "voidStacks"))))
	if _num(s, "bladeWounds") > 0:add.call(&"blade_wound", str(int(_num(s, "bladeWounds"))))
	if u != null and _num(s, "prisonMarkUntil") > u.battle.clock.elapsed:add.call(&"prison_mark", _secs(_num(s, "prisonMarkUntil") - u.battle.clock.elapsed))
	if _num(s, "lordErosion") > 0:add.call(&"lord_erosion", str(int(_num(s, "lordErosion"))))
	if _num(s, "lightSpirit") > 0:add.call(&"light_spirit", str(int(_num(s, "lightSpirit"))))
	# 약화
	if _num(s, "burnStacks") > 0:add.call(&"burn", _stacks(_num(s, "burnStacks")))
	if _num(s, "poisonStacks") > 0:add.call(&"poison", _stacks(_num(s, "poisonStacks")))
	if _num(s, "frostStacks") > 0:add.call(&"frost", "%d/%d" % [int(_num(s, "frostStacks")), ElementEffects.FREEZE_STACKS])
	if _num(s, "frostbiteTime") > 0:add.call(&"frostbite", _secs(_num(s, "frostbiteTime")))
	if _num(s, "shockStacks") > 0:add.call(&"shock", "%d/%d" % [int(_num(s, "shockStacks")), ElementEffects.SHOCK_STACKS])
	if _num(s, "headwindTime") > 0:add.call(&"headwind", _secs(_num(s, "headwindTime")))
	if _num(s, "slowTime") > 0:add.call(&"slow", _secs(_num(s, "slowTime")))
	if _num(s, "erosionTime") > 0:add.call(&"erosion", _secs(_num(s, "erosionTime")))
	if _num(s, "curseTime") > 0:add.call(&"curse", _secs(_num(s, "curseTime")))
	if u != null and u.cosmic_marked:add.call(&"cosmic")
	if _num(s, "targetedTime") > 0:add.call(&"targeted", _secs(_num(s, "targetedTime")))
	if _num(s, "giftWeakTime") > 0:add.call(&"gift_weak", _secs(_num(s, "giftWeakTime")))
	if _num(s, "giftPowerTime") > 0:add.call(&"gift_power", _secs(_num(s, "giftPowerTime")))
	if _num(s, "focusFireTime") > 0:add.call(&"focus_fire", _secs(_num(s, "focusFireTime")))
	if _num(s, "bloodPactTime") > 0:add.call(&"blood_pact", _secs(_num(s, "bloodPactTime")))
	if _num(s, "seizeTime") > 0:add.call(&"seize", _secs(_num(s, "seizeTime")))
	if _num(s, "cardBountyTime") > 0:add.call(&"card_bounty", _secs(_num(s, "cardBountyTime")))
	if _num(s, "overloadStun") > 0:add.call(&"overload")
	if s.has("decoyTime"):add.call(&"decoy", _secs(_num(s, "decoyTime")))
	if s.has("bountyBy"):add.call(&"bounty")
	if u != null and is_instance_valid(u.battle) and _num(s, "noHealUntil") > u.battle.clock.elapsed:add.call(&"no_heal", "%.1f초" % (_num(s, "noHealUntil") - u.battle.clock.elapsed))
	if _num(s, "krampusSack") > 0:add.call(&"krampus_sack", "%.1f초" % _num(s, "krampusSack"))
	if u != null and CombatRules.WATCH_TOWER.beamed(u):add.call(&"tower_beam")
	if _num(s, "rotTime") > 0:add.call(&"rot", _secs(_num(s, "rotTime")))
	if _num(s, "towerSlowTime") > 0:add.call(&"tower_slow", _secs(_num(s, "towerSlowTime")))
	if _num(s, "scoutBlades") > 0:add.call(&"scout_blade", "%d" % int(_num(s, "scoutBlades")))
	if _num(s, "ringStacks") > 0:add.call(&"ring", "%d" % int(_num(s, "ringStacks")))
	if _num(s, "omen") > 0:add.call(&"omen", "%d" % int(_num(s, "omen")))
	if _num(s, "drawing") > 0:add.call(&"drawing")
	if _num(s, "starStacks") > 0:add.call(&"starEcho", "%d" % int(_num(s, "starStacks")))
	if _num(s, "torrentStacks") > 0:add.call(&"torrent", "%d" % int(_num(s, "torrentStacks")))
	if u is BattleUnit and BellatrixAbility.echoing(u):add.call(&"echo_ring", _secs(_num(s, "echoUntil") - now))
	if u is BattleUnit and BellatrixAbility.surging(u):add.call(&"surge", _secs(_num(s, "surgeUntil") - now))
	# 치유 감소: every received-healing cut at once (맹독, 응시, 요동치는 격류, 기생, 시련 ...).
	if u is BattleUnit and is_instance_valid(u.battle) and not ElementEffects.heal_blocked(u):
		var cut: float = 1.0 - ElementEffects.healing(u) * ElementEffects.healing_received(u)
		if cut > .001:add.call(&"surge_cut", "-%d%%" % roundi(cut * 100))
	if u is BattleUnit and HeavenGateAbility.warded(u):add.call(&"gate_ward", _secs(_num(s, "wardUntil") - now))
	if s.has("gazedBy") and u is BattleUnit and WatcherAbility.gazed(u):add.call(&"gaze")
	if _num(s, "bladeCurseTime") > 0:add.call(&"blade_curse", _secs(_num(s, "bladeCurseTime")))
	if _num(s, "bombardTime") > 0:add.call(&"bombard", _secs(_num(s, "bombardTime")))
	if _num(s, "topBoost") > 0:add.call(&"top_boost", _secs(_num(s, "topBoost")))
	if _num(s, "frenzyTime") > 0:add.call(&"drug_frenzy", _secs(_num(s, "frenzyTime")))
	if _num(s, "suppressTime") > 0:add.call(&"suppress", _secs(_num(s, "suppressTime")))
	if _num(s, "whisperStacks") > 0:add.call(&"whisper", "%d/3" % int(_num(s, "whisperStacks")))
	if _num(s, "bleedTime") > 0:add.call(&"bleed", _secs(_num(s, "bleedTime")))
	if _num(s, "bleedStacks") > 0:add.call(&"bleed_stack", "%d" % int(_num(s, "bleedStacks")))
	if _num(s, "parasitized") > 0:add.call(&"parasite")
	if _num(s, "parasiteOn") > 0:add.call(&"parasiting")
	if _num(s, "weakTime") > 0:add.call(&"weak_exposed", _secs(_num(s, "weakTime")))
	# 표식
	if not str(s.get("lightMark", "")).is_empty():add.call(&"light_mark")
	if not str(s.get("darkMark", "")).is_empty():add.call(&"dark_mark")
	if u != null:
		var devotees: int = u.battle.units.filter(func(v):return v.alive and v.team == u.team and v.saint_actor == u.actor_id() and not v.character_specific_state.get("saintFallen", false)).size()
		if devotees > 0:add.call(&"saint", "+%d%%" % (devotees * 10))
	# 강화
	if _num(s, "shieldHp") > 0 and _num(s, "shieldTime") > 0:add.call(&"shield", "%d · %s" % [roundi(_num(s, "shieldHp")), _secs(_num(s, "shieldTime"))])
	if _num(s, "ironDefenseTime") > 0:add.call(&"iron", _secs(_num(s, "ironDefenseTime")))
	if _num(s, "invincible") > 0:add.call(&"invincible", _secs(_num(s, "invincible")))
	if u != null and not u.hero_rescue_owner.is_empty():add.call(&"rescued")
	if _num(s, "windStacks") > 0:add.call(&"gust", _stacks(_num(s, "windStacks")))
	if u != null and StanceRules.counter_ready(u):add.call(&"counter", _secs(_num(s, "counterBoostUntil") - now))
	if _num(s, "paladinBlessingTime") > 0:add.call(&"blessing", _secs(_num(s, "paladinBlessingTime")))
	if _num(s, "guardRemaining") > 0:add.call(&"guard", _secs(_num(s, "guardRemaining")))
	if _num(s, "guardStacks") > 0:add.call(&"guard_stacks", _stacks(_num(s, "guardStacks")))
	if _num(s, "guardianUltTime") > 0:add.call(&"guardian_ult", _secs(_num(s, "guardianUltTime")))
	if _num(s, "mirrorReflectTime") > 0:add.call(&"reflect", _secs(_num(s, "mirrorReflectTime")))
	if _num(s, "quickenTime") > 0:add.call(&"quicken", _secs(_num(s, "quickenTime")))
	if _num(s, "shadowTime") > 0:add.call(&"shadow", _secs(_num(s, "shadowTime")))
	if s.get("saintFallen", false) == true:add.call(&"frenzy")
	if type_id == 17 and not (u != null and u.hero_rescue_used):add.call(&"rescue_ready")
	if u != null and stats != null and stats.has(&"berserkerHelm") and ItemEffects.berserk(u):add.call(&"berserk")
	if _num(s, "hunterTime") > 0:add.call(&"hunt", _secs(_num(s, "hunterTime")))
	if _num(s, "firstStrike") > 0:add.call(&"first_strike")
	if u != null and _num(s, "counterCritUntil") > now:add.call(&"counter_crit", _secs(_num(s, "counterCritUntil") - now))
	if stats != null and stats.has(&"oblivionVeil") and (_num(s, "veilStrike") > 0 or _num(s, "veilHidden") > 0 and _num(s, "shadowTime") > 0):add.call(&"veil_strike")
	if _num(s, "regenTime") > 0:add.call(&"regen_barrier", _secs(_num(s, "regenTime")))
	# 성장
	if _num(s, "predatorStacks") > 0:add.call(&"predator", _stacks(_num(s, "predatorStacks")))
	if _num(s, "dolphinStacks") > 0:add.call(&"shrink", _stacks(_num(s, "dolphinStacks")))
	if type_id == 35:add.call(&"split", "%d/2" % int(_num(s, "slimeSplits")))
	if type_id == CharacterCatalog.GIANT_SLIME:add.call(&"giant_split", "%d/4" % int(_num(s, "slimeSplits")))
	if _num(s, "fogTime") > 0:add.call(&"plague_fog", _secs(_num(s, "fogTime")))
	if _num(s, "golemCharge") > 0:add.call(&"golem_charge", "%d%%" % roundi(_num(s, "golemCharge") * 100))
	if s.has("mimicType"):add.call(&"mimic", CharacterCatalog.all()[int(s.mimicType)].display_name)
	if _num(s, "soulStacks") > 0:add.call(&"soul_harvest", "+%d%%" % roundi(_num(s, "soulStacks") * ItemTuning.SOUL_GROW * 100))
	if u != null and stats != null and stats.has(&"overdriveEngine"):add.call(&"overdrive", "+%d%%" % roundi(minf(ItemTuning.OVERDRIVE_MAX, floorf(_num(s, "overdrive")) * ItemTuning.OVERDRIVE_STEP) * 100))
	# 고유
	if _num(s, "huntedTime") > 0:add.call(&"hunted")
	if _num(s, "overwhelmTime") > 0:add.call(&"overwhelm", _secs(_num(s, "overwhelmTime")))
	if _num(s, "blackMoon") > 0:add.call(&"black_moon")
	if _num(s, "steelDown") > 0:add.call(&"steel_down")
	if type_id == CharacterCatalog.BLACK_HUNTER and s.has("ammo"):add.call(&"ammo", "%d/6" % int(_num(s, "ammo")))
	if type_id == 23 and s.has("ammo"):add.call(&"ammo", "%d/20" % int(_num(s, "ammo")))
	if type_id == 34 and s.has("bolts"):add.call(&"bolts", "%d/7" % int(_num(s, "bolts")))
	if _num(s, "reloadRemaining") > 0:add.call(&"reload", _secs(_num(s, "reloadRemaining")))
	if type_id == 32 and s.has("oil"):add.call(&"oil", "%d/%d" % [int(_num(s, "oil")), 30])
	if s.get("sniperBurstReady", false) == true:add.call(&"sniper_burst")
	if s.get("tankFlameReady", false) == true:add.call(&"tank_flame")
	if stats != null and stats.has(&"steelGreatsword") and u != null:add.call(&"smash_ready", "%d/%d" % [int(_num(s, "smashCount")) + 1, ItemTuning.GREATSWORD_EVERY])
	if s.has("mirrorOf") and not s.has("spiritOf") and not s.has("decoyTime"):add.call(&"mirror_clone")
	if _num(s, "royalBlessing") > 0:add.call(&"royal_blessing", _secs(_num(s, "royalBlessing")))
	if u != null:
		for key in u.synergies:add.call(&"synergy", "%s %d단계 · %s" % [SynergyCatalog.name_of(key), int(u.synergies[key]), SynergyCatalog.step_text(key, int(u.synergies[key]))])
	if _num(s, "royalPhase") >= 2:add.call(&"royal_fury")
	if s.has("royalGuardOf") and u != null:add.call(&"royal_guard", "흡수까지 " + _secs(maxf(0, _num(s, "royalAbsorbAt") - u.battle.clock.elapsed)))
	if _num(s, "rewindReady") > 0:add.call(&"rewind_ready")
	# 새 유닛 (찬 솔 · 무 · 파우더 · 성운지기 · 백작 · 악몽잡이 · 꿈결의 기사)
	if _num(s, "solAway") > 0:add.call(&"sol_away")
	if type_id == CharacterCatalog.CHANSOL and u != null:add.call(&"sol_casts", "%d/%d" % [int(_num(s, "solCasts")) % ChansolAbility.DESCENT_EVERY, ChansolAbility.DESCENT_EVERY])
	if _num(s, "solPending") > 0:add.call(&"sol_pending")
	if _num(s, "mooUnder") > 0:add.call(&"moo_under")
	if _num(s, "mooSun") > 0:add.call(&"moo_sun", _secs(_num(s, "mooSun")))
	if type_id == CharacterCatalog.POWDER and u != null and not PowderAbility.feathers(u).is_empty():add.call(&"pow_feathers", "%d개" % PowderAbility.feathers(u).size())
	if _num(s, "powMoon") > 0:add.call(&"pow_moon", "%d" % int(_num(s, "powMoon")))
	if u != null:
		for k in u.battle.units:
			if k.data.type_id == CharacterCatalog.NEBULA_KEEPER and k.team == u.team and NebulaKeeperAbility.bearer(k) == u:add.call(&"neb_mark", "+%.1f%%" % (NebulaKeeperAbility.mark_bonus(k) * 100))
	if type_id == CharacterCatalog.NEBULA_KEEPER and u != null:add.call(&"neb_hits", "%d/%d" % [int(_num(s, "nebHits")) % NebulaKeeperAbility.HITS, NebulaKeeperAbility.HITS])
	if type_id == CharacterCatalog.COUNT and u != null:add.call(&"count_bites", "%d/%d" % [int(_num(s, "countBites")) % CountAbility.BITES, CountAbility.BITES])
	if _num(s, "feastTime") > 0:add.call(&"feast", _secs(_num(s, "feastTime")))
	if _num(s, "countBlood") > 0:add.call(&"count_blood", "%d" % int(_num(s, "countBlood")))
	if u != null and NightmareCatcherAbility.charging(u):
		var c: Dictionary = u.character_specific_state.nmCharge;add.call(&"nm_charge", _secs(maxf(0, float(c.time) - float(c.t))))
	if _num(s, "sporeTime") > 0:add.call(&"nm_spore", _secs(_num(s, "sporeTime")))
	if u != null and u.battle.full_characters_enabled and DreamKnightAbility.in_zone(u):add.call(&"dream_zone", _secs(DreamKnightAbility.zones_over(u).map(func(k):return k.state_value("dreamTime")).max()))
	# 전략카드 (패시브): on every deployed ally of a battle that has them.
	if u != null and not u.source_member_id.is_empty():
		for kind in BattlePassives.active(u.battle, u.original_team):
			match kind:
				&"resonance":
					var same: int = int(BattlePassives.element_counts(u.battle, u.original_team).get(CharacterCatalog.element(u.data.type_id), 0))
					if same > 0:add.call(&"card_resonance", "+%d%%" % roundi(same * StrategyCardCatalog.get_card(&"resonance").amount * 100))
				&"indomitable":add.call(&"card_indomitable", "사용됨" if u.battle.get_meta("indomitable_used", false) else "준비")
				&"command_flag":add.call(&"card_command_flag", "HP +%d%%" % roundi(StrategyCardCatalog.get_card(&"command_flag").amount * 100))
				&"lunchbox":add.call(&"card_lunchbox", "승리 시")
				&"rally":add.call(&"card_rally")
	# 마녀 오두막 약물 (영구)
	if stats != null:
		for key in ["green", "red"]:
			var n: int = int(stats.potions.get(key, 0))
			if n > 0:add.call(StringName("potion_" + key), "×%d" % n if n > 1 else "영구")
		var curse: int = int(stats.potions.get("altarCurse", 0))
		if curse > 0:add.call(&"altar_curse", "×%d" % curse if curse > 1 else "영구")
		if int(stats.potions.get("redContract", 0)) > 0:add.call(&"red_contract", "영구")
	# 아이템
	if stats != null:
		if stats.vigor_totem_count > 0:add.call(&"vigor_totem", "×%d" % stats.vigor_totem_count)
		if stats.charge_totem_count > 0:add.call(&"charge_totem", "×%d" % stats.charge_totem_count)
		if stats.fang_count > 0:
			var kills: int = u.equipment_fang_kills if u != null else subject.fang_kills if subject is GuildMemberState else 0
			add.call(&"kill_growth", "처치 %d" % kills)
		if stats.opening_awl_count > 0:add.call(&"opening_awl", "×%d" % stats.opening_awl_count)
		if stats.phoenix_count > 0:add.call(&"phoenix", "사용함" if u != null and u.phoenix_used else "준비")
		if stats.hourglass_count > 0:add.call(&"hourglass", "×%d" % stats.hourglass_count)
		if stats.dragon_heart_count > 0:add.call(&"dragon_heart", "×%d" % stats.dragon_heart_count)
		if stats.victory_gold > 0:add.call(&"victory_gold", "%d G" % stats.victory_gold)
		if stats.has(&"greedPouch") and u != null:add.call(&"greed", "+%d G" % int(_num(s, "greedGold")))
	if u != null and u.alive and ItemEffects.blood_blessed(u):add.call(&"blood_blessing")
	if u != null and u.alive and ItemEffects.drummed(u):add.call(&"war_drum")
	if u != null and u.alive and ItemEffects.king_blessed(u):add.call(&"king_aura")
	# 0.97 빌드 지원 아이템
	if _num(s, "beastTime") > 0:add.call(&"beast_form", _secs(_num(s, "beastTime")))
	if s.has("spiritOf"):add.call(&"spirit", _secs(_num(s, "spiritTime")))
	if _num(s, "timeStopTime") > 0:add.call(&"time_stop", _secs(_num(s, "timeStopTime")))
	if u != null and u.alive and BuildItems.bannered(u):add.call(&"banner_aura")
	if _num(s, "capeTime") > 0:add.call(&"cape_dodge", "+%d%%" % roundi(_num(s, "capeStacks") * ItemTuning.CAPE_ATTACK_SPEED * 100))
	if _num(s, "vengeance") > 0:add.call(&"vengeance", "+%d%%" % roundi(_num(s, "vengeance") * ItemTuning.VENGEANCE_STEP * 100))
	if _num(s, "crestTaunt") > 0 and u != null and u.taunted_until > now:add.call(&"crest_taunt", _secs(u.taunted_until - now))
	if _num(s, "frozenTime") > 0 and _num(s, "deepFreeze") > 0:add.call(&"deep_freeze", _secs(_num(s, "frozenTime")))
	if _num(s, "hornStun") > 0:add.call(&"charge_ready")
	if _num(s, "pactOff") > 0:add.call(&"pact_off")
	if _num(s, "lonelyEmpty") > 0:add.call(&"lonely_king", "+%d%%" % roundi(_num(s, "lonelyEmpty") * ItemTuning.LONELY_STEP * 100))
	if stats != null:
		if stats.has(&"dragonEgg"):add.call(&"dragon_stage", "%d/%d단계" % [BuildItems.dragon_stage(stats), ItemTuning.DRAGON_STAGES])
		var grown: Array = []
		for pair in [[&"conquerorCrown", "정복 %d층"], [&"streakBelt", "연승 %d"], [&"reserveBadge", "대기 %d"], [&"mangoRosary", "승리 %d/5"]]:
			if stats.has(pair[0]):grown.append(pair[1] % int(stats.growth.get(pair[0], 0)))
		if not grown.is_empty():add.call(&"item_growth", " · ".join(grown))
	return rows
