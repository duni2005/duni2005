class_name CharacterCatalog
extends RefCounted
const NAMES = ["warrior", "archer", "mage", "assassin", "guardian", "healer", "sniper", "shotgun", "rps", "ufc", "greatsword", "dolphin", "predator", "bomber", "swordsman", "satellite", "paladin", "hero", "tank", "fanatic", "lightning", "mirror", "galaxy", "machine_gun", "frog", "puppet","stake", "conductor", "refraction", "courier", "magnet", "frost", "flamethrower", "griffin", "crossbow", "slime", "parrot", "whisperer", "plague", "golem", "flame_blade", "snowman", "santa", "top", "bounty_hunter", "researcher", "fumble", "shotgun_master", "royal_warrior", "wild_beast", "krampus", "ski_master", "giant_slayer", "hollywood", "red_hunter", "monk", "thunder_shield", "mana_guardian", "mana_roar", "breacher", "axion_calibur", "doom_lord", "doom_legion", "wraith", "dark_knight", "fire_spirit", "primal_whale", "cursed_one", "stargazer", "lightning_rod", "storm_knight", "prison_hunter", "hound_lord", "hound", "void_nova", "artillery", "watch_tower", "giant_slime", "black_hunter", "sorcerer", "mana_familiar", "steel_knight", "steel_commander", "apostle", "ash_shaman", "goblin", "hamster", "fallen_scout", "frost_ghost", "watcher", "heaven_gate", "bellatrix", "storm_spirit", "hiyu", "sheep_spirit", "archbishop", "chansol", "radish", "powder", "nebula_keeper", "count", "corrupt_mage", "nightmare_catcher", "nightmare_fiend", "dream_knight"]
## Test-only characters: custom battles only, never in the tower, recruits or 전투 예측.
const TEST_TYPES: Array[int] = [46]
## Boss characters: only as the tower's 미니보스 / 보스 (TowerMapGenerator) and in custom battles;
## never recruited, never an ordinary enemy, never in 전투 예측.
const SHOTGUN_MASTER: int = 47
const ROYAL_WARRIOR: int = 48
## 거대 슬라임: chapter 2 미니보스 (0.116.57).
const GIANT_SLIME: int = 77
const BLACK_HUNTER: int = 78
const SORCERER: int = 79
const MANA_FAMILIAR: int = 80
## 강철 기사단 (chapter 3 boss): five 강철기사 that merge into the 강철기사단장.
const STEEL_KNIGHT: int = 81
const STEEL_COMMANDER: int = 82
const BOSS_TYPES: Array[int] = [SHOTGUN_MASTER, ROYAL_WARRIOR, GIANT_SLIME, BLACK_HUNTER, STEEL_KNIGHT, STEEL_COMMANDER]
## 소환수 (야생의 신수, 마나로어): summoned in battle only; never recruited, never an enemy, and their
## deaths cost no player HP.
const WILD_BEAST: int = 49
## 사도: called by the 신앙 synergy once three of its units have fallen.
const APOSTLE: int = 83
const ASH_SHAMAN: int = 84
const GOBLIN: int = 85
const HAMSTER: int = 86
const FALLEN_SCOUT: int = 87
const FROST_GHOST: int = 88
const WATCHER_EYE: int = 89
const HEAVEN_GATE: int = 90
const BELLATRIX: int = 91
const STORM_SPIRIT: int = 92
const HIYU: int = 93
const SHEEP_SPIRIT: int = 94
const ARCHBISHOP: int = 95
const CHANSOL: int = 96
const RADISH: int = 97
const POWDER: int = 98
const NEBULA_KEEPER: int = 99
const COUNT: int = 100
const CORRUPT_MAGE: int = 101
const NIGHTMARE_CATCHER: int = 102
const NIGHTMARE_FIEND: int = 103
const DREAM_KNIGHT: int = 104
const SUMMON_TYPES: Array[int] = [WILD_BEAST, 58, 62, 73, 80, APOSTLE, 94, 103]
const KRAMPUS: int = 50
const SKI_MASTER: int = 51
const GIANT_SLAYER: int = 52
const HOLLYWOOD: int = 53
const RED_HUNTER: int = 54
const MONK: int = 55
const THUNDER_SHIELD: int = 56
const MANA_GUARDIAN: int = 57
const MANA_ROAR: int = 58
const BREACHER: int = 59
const AXION_CALIBUR: int = 60
const DOOM_LORD: int = 61
const DOOM_LEGION: int = 62
const WRAITH: int = 63
const DARK_KNIGHT: int = 64
const FIRE_SPIRIT: int = 65
const PRIMAL_WHALE: int = 66
const CURSED_ONE: int = 67
const STARGAZER: int = 68
const LIGHTNING_ROD: int = 69
const STORM_KNIGHT: int = 70
const PRISON_HUNTER: int = 71
const HOUND_LORD: int = 72
const HOUND: int = 73
const VOID_NOVA: int = 74
const ARTILLERY: int = 75
## 감시탑: given by the 감시자 synergy only (never recruited, never an enemy, never in 전투 예측).
const WATCH_TOWER: int = 76
const TOWER_TYPES: Array[int] = [WATCH_TOWER]
## 약점: every unit may be weak to one element: type → [element, extra damage taken].
const WEAKNESS = {KRAMPUS: [&"fire", .5], HOLLYWOOD: [&"light", .5]}
static func weakness(type_id: int) -> Array:return WEAKNESS.get(type_id, [])
## Damage taken from a hit carrying these tags (1 when the unit has no weakness among them).
static func weakness_factor(unit, tags: Array) -> float:
	var w: Array = weakness(unit.data.type_id) if unit != null and unit.data != null else []
	return 1.0 + float(w[1]) if not w.is_empty() and w[0] in tags else 1.0
static var _data: Dictionary = {}
## Every character the tower, recruiting and 전투 예측 may use.
static func playable() -> Array:return range(NAMES.size()).filter(func(t):return not t in TEST_TYPES and not t in BOSS_TYPES and not t in SUMMON_TYPES and not t in TOWER_TYPES)
static func all() -> Dictionary:
	if _data.is_empty():
		for name in NAMES:
			var data: UnitData = load("res://data/%s.tres" % name)
			_data[data.type_id] = data
	return _data.duplicate()
## Every hit a character deals is physical or magic, optionally with an element. Items scale
## these: 목검 physical, 지팡이 magic, 에테르 any elemental hit.
const DAMAGE = {
	"warrior":[&"physical",&""],"archer":[&"physical",&"wind"],"mage":[&"magic",&""],"assassin":[&"physical",&"bleed"],
	"guardian":[&"physical",&""],"healer":[&"magic",&"light"],"sniper":[&"physical",&""],"shotgun":[&"physical",&""],
	"rps":[&"physical",&""],"ufc":[&"physical",&""],"greatsword":[&"physical",&""],"dolphin":[&"physical",&"ice"],
	"predator":[&"physical",&""],"bomber":[&"physical",&"fire"],"swordsman":[&"physical",&""],"satellite":[&"physical",&"lightning"],
	"paladin":[&"physical",&"light"],"hero":[&"physical",&"lightning"],"tank":[&"physical",&"fire"],"fanatic":[&"physical",&"bleed"],
	"lightning":[&"magic",&"lightning"],"mirror":[&"magic",&"light"],"galaxy":[&"magic",&"dark"],"machine_gun":[&"physical",&""],
	"frog":[&"physical",&"poison"],"puppet":[&"magic",&""],"stake":[&"physical",&""],"conductor":[&"physical",&""],
	"refraction":[&"magic",&"light"],"courier":[&"physical",&""],"magnet":[&"magic",&"lightning"],"frost":[&"magic",&"ice"],"flamethrower":[&"magic",&"fire"],"ash_shaman":[&"magic",&"fire"],"goblin":[&"physical",&"bleed"],"hamster":[&"physical",&"light"],"fallen_scout":[&"physical",&"dark"],"frost_ghost":[&"magic",&"ice"],"watcher":[&"magic",&"light"],"heaven_gate":[&"physical",&"light"],"bellatrix":[&"magic",&"wind"],"storm_spirit":[&"magic",&"lightning"],"hiyu":[&"magic",&"light"],"sheep_spirit":[&"magic",&""],"archbishop":[&"magic",&"light"],"chansol":[&"physical",&"fire"],"radish":[&"physical",&""],"powder":[&"magic",&"wind"],"nebula_keeper":[&"physical",&""],"count":[&"physical",&"bleed"],"corrupt_mage":[&"physical",&"poison"],"nightmare_catcher":[&"magic",&"poison"],"nightmare_fiend":[&"magic",&""],"dream_knight":[&"physical",&""],"griffin":[&"magic",&"wind"],"crossbow":[&"physical",&"wind"],"slime":[&"physical",&"poison"],"giant_slime":[&"physical",&"poison"],"black_hunter":[&"physical",&"dark"],"sorcerer":[&"magic",&"light"],"mana_familiar":[&"magic",&""],"steel_knight":[&"physical",&""],"steel_commander":[&"physical",&""],"apostle":[&"physical",&""],"parrot":[&"physical",&"wind"],"whisperer":[&"physical",&"dark"],"plague":[&"physical",&"poison"],"golem":[&"physical",&"ice"],"flame_blade":[&"physical",&"fire"],"snowman":[&"magic",&"ice"],"santa":[&"physical",&""],"top":[&"physical",&"wind"],"bounty_hunter":[&"physical",&""],"fumble":[&"physical",&""],"researcher":[&"magic",&""],"shotgun_master":[&"physical",&""],"royal_warrior":[&"physical",&""],"wild_beast":[&"physical",&""],"krampus":[&"physical",&"ice"],"ski_master":[&"physical",&"ice"],"giant_slayer":[&"physical",&"poison"],"hollywood":[&"physical",&"bleed"],"red_hunter":[&"physical",&"bleed"],"monk":[&"physical",&"fire"],"thunder_shield":[&"physical",&"lightning"],"mana_guardian":[&"physical",&""],"mana_roar":[&"physical",&""],"breacher":[&"physical",&""],"axion_calibur":[&"physical",&"light"],"doom_lord":[&"magic",&"dark"],"doom_legion":[&"magic",&""],"wraith":[&"magic",&"dark"],"dark_knight":[&"physical",&""],"fire_spirit":[&"magic",&"fire"],"primal_whale":[&"magic",&"dark"],"cursed_one":[&"physical",&""],"stargazer":[&"magic",&"light"],"lightning_rod":[&"physical",&"lightning"],"storm_knight":[&"physical",&"wind"],"prison_hunter":[&"physical",&"bleed"],"hound_lord":[&"physical",&""],"hound":[&"physical",&"bleed"],"void_nova":[&"magic",&"poison"],"artillery":[&"physical",&""],"watch_tower":[&"magic",&"light"],
}
const ELEMENT_NAMES = {&"fire":"화염",&"ice":"얼음",&"lightning":"번개",&"light":"빛",&"dark":"어둠",&"poison":"맹독",&"wind":"바람",&"bleed":"출혈"}
static func damage_kind(type_id: int) -> StringName:
	return DAMAGE[NAMES[type_id]][0] if type_id>=0 and type_id<NAMES.size() else &"physical"
static func element(type_id: int) -> StringName:
	return DAMAGE[NAMES[type_id]][1] if type_id>=0 and type_id<NAMES.size() else &""
## "물리", "마법 · 얼음" ...
static func damage_label(type_id: int) -> String:
	var label: String="물리" if damage_kind(type_id)==&"physical" else "마법"
	var e: StringName=element(type_id)
	# A basic attack with two elements (크람푸스: 얼음 · 어둠) shows both.
	var basic: Dictionary=UnitStatTable.spec(type_id,&"basic") if type_id>=0 and type_id<NAMES.size() else {}
	var both: Array=basic.get("tags",[]).filter(func(t):return ELEMENT_NAMES.has(t))
	if both.size()>1:return label+" · "+" · ".join(both.map(func(t):return ELEMENT_NAMES[t]))
	return label+(" · "+ELEMENT_NAMES[e] if e!=&"" else "")
