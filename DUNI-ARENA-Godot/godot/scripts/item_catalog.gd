class_name ItemCatalog
extends RefCounted
## Unique items by grade (ItemTuning.GRADES): 일반 · 희귀 · 영웅 · 전설 · 고대. Every item is won as a
## reward (or bought in a shop); nothing combines. Numbers live in ItemTuning.
## Legacy items stay loadable for old saves but are no longer handed out.
const LEGACY = [&"vital",&"fang",&"boots",&"reengrave",&"greenNecklace",&"goldToken",&"vigorTotem",&"chargeTotem",&"predatorFang",&"thickAwl"]
## 일반: the nine former basics, three 0.94 and ten 0.95 stat items; 재각인 is a 일반 consumable.
const COMMON = [&"warmNecklace",&"woodSword",&"currentOrb",&"ether",&"leatherArmor",&"hawkFeather",&"staff",&"verdantStone",&"redThorn",&"magicCloak",&"sturdyShield",&"scopeLens",&"finisherCharm",&"quillHead",&"steelKnuckle",&"powderPouch",&"broadBlade",&"rustyNail",&"whetstone",&"ironHelm",&"windBoots",&"prismShard",&"brawlerBandage",&"apprenticeTome",&"hunterCap",&"assassinHood",&"guardianBadge",&"gladiatorBelt",&"archerBracer",&"sapperFlint",&"poisonerVial",&"mangoSlice",&"aimMark",&"whirlTop",&"summonBell",&"tamerWhistle",&"fourLeafClover",&"breezeCloak",&"duelistWrap",&"sniperGlove",&"spinWhetstone",&"luckyCoin"]
## 0.97 빌드 지원: ten 일반 items with two stats that point at a build.
const BUILD_COMMON = [&"brawlerBandage",&"apprenticeTome",&"hunterCap",&"assassinHood",&"guardianBadge",&"gladiatorBelt",&"archerBracer",&"sapperFlint",&"poisonerVial",&"mangoSlice"]
const NEW_COMMON = [&"finisherCharm",&"quillHead",&"steelKnuckle",&"powderPouch",&"broadBlade",&"rustyNail",&"whetstone",&"ironHelm",&"windBoots",&"prismShard"]
## 희귀 ~ 고대 (0.96 아이템 재점검): every item has stat lines plus one effect and no penalty. The
## five old ability items keep their kind ids ("a+b") so saves keep them.
const RARE = [&"warmNecklace+verdantStone",&"currentOrb+ether",&"woodSword+hawkFeather",&"leatherArmor+hawkFeather",&"duelistGlove",&"vanguardShield",&"elementTome",&"berserkerHelm",&"sniperScope",&"vampireFang",&"hunterShuriken",&"thornArmor",&"bleedBlade",&"lifeChalice",&"firstStrikeRing",&"guardFeather",&"poisonDagger",&"emberFlint",&"fangNecklace",&"frostOrb",&"lightningRod",&"tailwindFan",&"radiantLamp",&"shadowClaw",&"practiceSword",&"wallGlove",&"shieldHammer",&"victoryCup",&"pioneerMap",&"reserveBadge",&"rookieBadge",&"trackArrow",&"trackerBrand",&"spinBlade",&"packLeash",&"luckyHorseshoe",&"shadowStep",&"guardCharm",&"brawlerGauntlet",&"shardMirror",&"luckyCharm",&"bullseyeTip",&"shortFuse",&"rippleBell",&"bloodHook",&"runeCloak",&"ironBoots",&"parryHone",&"shadowPrints",&"bulkBelt",&"pinwheel"]
const EPIC = [&"woodSword+redThorn",&"enchantedBlade",&"overchargeCore",&"chainRing",&"echoStaff",&"steelGreatsword",&"counterShield",&"executionScythe",&"rageHorn",&"piercingAwl",&"guardChain",&"weakEye",&"elementStone",&"swiftCloak",&"twinCrossbow",&"powderKeg",&"plagueCenser",&"giantSpear",&"duelCape",&"chargeHorn",&"knightCrest",&"ultScore",&"spiritLantern",&"vengeanceMask",&"huntLicense",&"streakBelt",&"tacticianQuill",&"guardianOath",&"hawkEye",&"summonScepter",&"stormCore",&"bladeTop",&"pitchCloak",&"goldenHorseshoe",&"crystalShield",&"shieldCapacitor",&"berserkerChain",&"gasolineCan",&"redHuntKnife",&"stanceEpaulet",&"condenseCore",&"oilyGlove",&"snareChain",&"resonanceCrystal",&"bladeOrbit",&"recoilShield",&"chargeSpur",&"longScope",&"chainDetonator",&"bloodContract"]
## 전설: one of each per run.
const LEGENDARY = [&"phoenixFeather",&"hourglass",&"dragonHeart",&"sovereignSword",&"giantHeart",&"sanctuaryLamp",&"stormCrown",&"infinityEdge",&"skyBowstring",&"eternalArmor",&"oblivionVeil",&"elderHeart",&"lifeResonance",&"warDrum",&"bloodChalice",&"frostCrown",&"volcanoHeart",&"plagueChalice",&"permafrostScepter",&"thunderHammer",&"stormWings",&"dawnSword",&"abyssScythe",&"overlordGauntlet",&"legionBanner",&"gunnerSight",&"lastStandSeal",&"victoryGrail",&"heroBadge",&"conquerorCrown",&"executionerScope",&"soulBondRing",&"tidalTrident",&"ghostCloak",&"sevenClover",&"immortalBulwark",&"warGodArmor",&"duplicator",&"starCandle",&"chainBomb",&"sunriseGrail",&"armorCrusher",&"battleMap",&"manaFortress",&"shieldLord",&"nebulaCrown",&"swordSaint",&"windGod",&"giantFist",&"legionStaff"]
## 고대: custom battles only for now (no tower source).
const ANCIENT = [&"twinMirror",&"mangoSeed",&"cursedCrown",&"rewindClock",&"invertedHourglass",&"greedPouch",&"overdriveEngine",&"gamblerDice",&"commanderScepter",&"mimicMask",&"soulReaper",&"starShard",&"shadowDoll",&"rainbowStone",&"dragonEgg",&"giantRing",&"thiefWatch",&"soulLantern",&"goldenGoose",&"mirrorShield",&"ultScepter",&"blackHoleOrb",&"beastHide",&"lonelyKingSword",&"pactSeal",&"mangoRosary",&"commanderCompass",&"cursedTarget",&"summonGate",&"voidCore",&"shadowTwin",&"fateCoin",&"crystalHeart",&"bareOath",&"fusionStone",&"shieldConverter",&"infiniteMag",&"cardCollector",&"bloodThrone",&"barrageHeart",&"growthCrystal",&"tyrantArmor"]
## 특수 (0.99.36): 금단의 장비, only from the 금단의 기술 synergy (never a reward, shop or enemy item;
## not sold or enhanced). Each has a strong stat and a 대가.
const SPECIAL = [&"redGrimoire",&"verdantSerum",&"cursedBlade",&"voidBow"]
const SPECIAL_DEFS = {
	&"redGrimoire":["붉은 마법서",{"magic_bonus":.6,"effect":&"redGrimoire"}],
	&"verdantSerum":["녹진석 혈청",{"max_hp_multiplier":1.6,"attack_multiplier":.7,"effect":&"verdantSerum"}],
	&"cursedBlade":["저주받은 검",{"physical_bonus":.6,"effect":&"cursedBlade"}],
	&"voidBow":["공허의 활",{"attack_speed_bonus":.5,"effect":&"voidBow"}],
}
## 0.96: items that were replaced, and what a save gets instead.
const REPLACED = {&"salvationFeather":&"guardFeather",&"sporeMoss":&"poisonDagger",&"hexRing":&"piercingAwl",&"oathChain":&"guardChain",&"markBadge":&"weakEye",&"windTrail":&"swiftCloak",&"regenCore":&"lifeResonance",&"emptyFrame":&"commanderScepter",&"twoFacedMask":&"mimicMask",&"voidHeart":&"soulReaper",&"magnetCompass":&"starShard"}
## Items of each grade that rewards and shops may hand out (재각인 counts as 일반).
const POOLS = {&"common":[&"warmNecklace",&"woodSword",&"currentOrb",&"ether",&"leatherArmor",&"hawkFeather",&"staff",&"verdantStone",&"redThorn",&"magicCloak",&"sturdyShield",&"scopeLens",&"reengrave",&"finisherCharm",&"quillHead",&"steelKnuckle",&"powderPouch",&"broadBlade",&"rustyNail",&"whetstone",&"ironHelm",&"windBoots",&"prismShard",&"brawlerBandage",&"apprenticeTome",&"hunterCap",&"assassinHood",&"guardianBadge",&"gladiatorBelt",&"archerBracer",&"sapperFlint",&"poisonerVial",&"mangoSlice",&"aimMark",&"whirlTop",&"summonBell",&"tamerWhistle",&"fourLeafClover",&"breezeCloak",&"duelistWrap",&"sniperGlove",&"spinWhetstone",&"luckyCoin"],&"rare":RARE,&"epic":EPIC,&"legendary":LEGENDARY,&"ancient":ANCIENT}
## The nine basics of 0.93 and earlier (combined items were made of two of these).
const BASIC = [&"warmNecklace",&"woodSword",&"currentOrb",&"ether",&"leatherArmor",&"hawkFeather",&"staff",&"verdantStone",&"redThorn"]
const MAX_ENHANCE: int = ItemTuning.MAX_ENHANCE
const ENHANCE_COSTS = ItemTuning.ENHANCE_COSTS
const ENHANCE_BOOST = ItemTuning.ENHANCE_BOOST
const GRADE_NAMES = ItemTuning.GRADE_NAMES
const GRADE_COLORS = ItemTuning.GRADE_COLORS
const BASIC_DEFS = {
	&"warmNecklace":["온기의 목걸이",{"healing_multiplier":1.12}],
	&"woodSword":["목검",{"physical_bonus":.12}],
	&"currentOrb":["전류 오브",{"ultimate_bonus":.15}],
	&"ether":["에테르",{"element_bonus":.2}],
	&"leatherArmor":["가죽 갑옷",{"armor_bonus":12.0}],
	&"hawkFeather":["매의 깃",{"speed_multiplier":1.06,"attack_speed_bonus":.08}],
	&"staff":["지팡이",{"magic_bonus":.12}],
	&"verdantStone":["신록석",{"max_hp_multiplier":1.15}],
	&"redThorn":["붉은 가시",{"crit_bonus":.1}],
	&"magicCloak":["마법 망토",{"magic_defense_bonus":ItemTuning.MAGIC_CLOAK_DEFENSE}],
	&"sturdyShield":["튼튼한 방패",{"physical_defense_bonus":ItemTuning.STURDY_SHIELD_DEFENSE}],
	&"scopeLens":["망원 렌즈",{"range_multiplier":1+ItemTuning.SCOPE_RANGE}],
}
const NEW_COMMON_DEFS = {
	&"finisherCharm":["필살의 부적",{"ult_damage_bonus":ItemTuning.FINISHER_ULT}],
	&"quillHead":["깃 화살촉",{"tag_bonuses":{&"projectile":ItemTuning.QUILL_PROJECTILE}}],
	&"steelKnuckle":["강철 너클",{"tag_bonuses":{&"melee":ItemTuning.KNUCKLE_MELEE}}],
	&"powderPouch":["화약 주머니",{"tag_bonuses":{&"explosion":ItemTuning.POWDER_EXPLOSION}}],
	&"broadBlade":["넓은 날",{"tag_bonuses":{&"area":ItemTuning.BROAD_AREA}}],
	&"rustyNail":["녹슨 못",{"tag_bonuses":{&"dot":ItemTuning.NAIL_DOT}}],
	&"whetstone":["숫돌",{"crit_damage_bonus":ItemTuning.WHETSTONE_CRIT}],
	&"ironHelm":["철 투구",{"max_hp_multiplier":1+ItemTuning.IRON_HELM_HP,"armor_bonus":ItemTuning.IRON_HELM_ARMOR}],
	&"windBoots":["바람 신발",{"speed_multiplier":1+ItemTuning.WIND_BOOTS_SPEED}],
	&"prismShard":["프리즘 조각",{}],
}
const BUILD_COMMON_DEFS = {
	&"brawlerBandage":["싸움꾼의 붕대",{"physical_bonus":.08,"max_hp_multiplier":1.08}],
	&"apprenticeTome":["견습 마도서",{"magic_bonus":.08,"ultimate_bonus":.08}],
	&"hunterCap":["사냥꾼의 깃털 모자",{"attack_speed_bonus":.06,"crit_bonus":.06}],
	&"assassinHood":["암살자의 두건",{"speed_multiplier":1.08,"crit_damage_bonus":.15}],
	&"guardianBadge":["수호자의 휘장",{"armor_bonus":8.0,"heal_taken_bonus":.1}],
	&"gladiatorBelt":["투사의 허리띠",{"tag_bonuses":{&"melee":.1},"armor_bonus":6.0}],
	&"archerBracer":["궁병의 팔보호대",{"tag_bonuses":{&"projectile":.1},"range_multiplier":1.06}],
	&"sapperFlint":["폭파병의 부싯돌",{"tag_bonuses":{&"explosion":.12,&"area":.1}}],
	&"poisonerVial":["독술사의 약병",{"tag_bonuses":{&"dot":.12},"element_bonus":.1}],
	&"mangoSlice":["망고 한 조각",{"max_hp_multiplier":1.1,"healing_multiplier":1.08}],
	# 태그 아이템 기획 (docs/item_plans/TAG_ITEMS_2026_12.md): 일반 10.
	&"aimMark":["조준 표식",{"tag_bonuses":{&"targeting":.15}}],
	&"whirlTop":["회오리 팽이",{"tag_bonuses":{&"vortex":.15}}],
	&"summonBell":["소환사의 방울",{"tag_bonuses":{&"summon":.1},"summon_damage_bonus":.1,"summon_hp_bonus":.1}],
	&"tamerWhistle":["조련사의 휘파람",{"summon_hp_bonus":.3}],
	&"fourLeafClover":["네잎클로버",{"luck_bonus":15.0}],
	&"breezeCloak":["바람결 망토",{"evasion_bonus":8.0}],
	&"duelistWrap":["결투사의 손목띠",{"tag_bonuses":{&"melee":.1},"evasion_bonus":4.0}],
	&"sniperGlove":["저격 장갑",{"tag_bonuses":{&"targeting":.1},"crit_bonus":.05}],
	&"spinWhetstone":["회전 숫돌",{"tag_bonuses":{&"vortex":.1},"attack_speed_bonus":.05}],
	&"luckyCoin":["행운의 동전",{"luck_bonus":10.0,"speed_multiplier":1.04}],
}
## kind -> [name, stat lines and effect]. Items with "effect" run in ItemEffects; the old ability
## flags (totems, fang, awl, gold, phoenix, hourglass, dragon heart...) stay as they were.
const RARE_DEFS = {
	&"warmNecklace+verdantStone":["원기 토템",{"max_hp_multiplier":1.1,"vigor_totem":true,"ability_power":1.35}],
	&"currentOrb+ether":["충전 토템",{"ultimate_bonus":.1,"charge_totem":true,"ability_power":1.25}],
	&"woodSword+hawkFeather":["굵은 송곳",{"attack_speed_bonus":.08,"opening_awl":true,"ability_power":1.25}],
	&"leatherArmor+hawkFeather":["황금 토큰",{"max_hp_multiplier":1.1,"victory_gold":55}],
	&"duelistGlove":["결투가의 장갑",{"attack_speed_bonus":.1,"duelist":true}],
	&"vanguardShield":["선봉의 방패",{"armor_bonus":12.0,"vanguard":true}],
	&"elementTome":["원소술사의 서",{"element_bonus":.15,"elementalist":true}],
	&"berserkerHelm":["광전사의 투구",{"physical_bonus":.1,"effect":&"berserkerHelm"}],
	&"sniperScope":["저격수의 조준경",{"range_multiplier":1.1,"effect":&"sniperScope"}],
	&"vampireFang":["흡혈 송곳니",{"physical_bonus":.1,"effect":&"vampireFang"}],
	&"hunterShuriken":["사냥꾼의 표창",{"crit_bonus":.08,"effect":&"hunterShuriken"}],
	&"thornArmor":["가시 갑옷",{"armor_bonus":15.0,"effect":&"thornArmor"}],
	&"bleedBlade":["출혈의 칼날",{"crit_bonus":.08,"effect":&"bleedBlade"}],
	&"lifeChalice":["생명의 성배",{"heal_power_bonus":.15,"effect":&"lifeChalice"}],
	&"firstStrikeRing":["첫 일격의 반지",{"crit_damage_bonus":.2,"effect":&"firstStrikeRing"}],
	&"guardFeather":["수호의 깃털",{"max_hp_multiplier":1.1,"effect":&"guardFeather"}],
	&"poisonDagger":["독 바른 단검",{"attack_speed_bonus":.08,"effect":&"poisonDagger"}],
	&"emberFlint":["불씨 부싯돌",{"element_bonus":.12,"effect":&"emberFlint"}],
	&"fangNecklace":["독니 목걸이",{"tag_bonuses":{&"dot":.15},"effect":&"fangNecklace"}],
	&"frostOrb":["서리 구슬",{"element_bonus":.12,"effect":&"frostOrb"}],
	&"lightningRod":["피뢰침",{"element_bonus":.12,"effect":&"lightningRod"}],
	&"tailwindFan":["순풍의 부채",{"attack_speed_bonus":.08,"effect":&"tailwindFan"}],
	&"radiantLamp":["광휘의 등잔",{"heal_power_bonus":.12,"effect":&"radiantLamp"}],
	&"shadowClaw":["그림자 손톱",{"crit_bonus":.08,"effect":&"shadowClaw"}],
	&"practiceSword":["수련용 목검",{"armor_bonus":10.0,"effect":&"practiceSword"}],
	&"wallGlove":["벽치기 장갑",{"physical_bonus":.1,"effect":&"wallGlove"}],
	&"shieldHammer":["방패 대장장이의 망치",{"max_hp_multiplier":1.1,"effect":&"shieldHammer"}],
	&"victoryCup":["승전의 술잔",{"max_hp_multiplier":1.1,"effect":&"victoryCup"}],
	&"pioneerMap":["개척자의 지도",{"speed_multiplier":1.08,"effect":&"pioneerMap"}],
	&"reserveBadge":["예비대의 휘장",{"armor_bonus":10.0,"effect":&"reserveBadge"}],
	&"rookieBadge":["신참의 배지",{"physical_bonus":.08,"magic_bonus":.08,"effect":&"rookieBadge"}],
	# 태그 아이템 기획 (docs/item_plans/TAG_ITEMS_2026_12.md): 희귀 10, effects in TagItems.
	&"trackArrow":["추적 화살깃",{"tag_bonuses":{&"targeting":.15},"effect":&"trackArrow"}],
	&"trackerBrand":["추적자의 낙인",{"tag_bonuses":{&"targeting":.1},"range_multiplier":1.08,"effect":&"trackerBrand"}],
	&"spinBlade":["회전 칼날",{"tag_bonuses":{&"vortex":.15},"effect":&"spinBlade"}],
	&"packLeash":["무리의 목줄",{"summon_damage_bonus":.2,"effect":&"packLeash"}],
	&"luckyHorseshoe":["행운의 편자",{"luck_bonus":20.0,"effect":&"luckyHorseshoe"}],
	&"shadowStep":["그림자 발걸음",{"evasion_bonus":10.0,"effect":&"shadowStep"}],
	&"guardCharm":["수호의 부적",{"max_hp_multiplier":1.1,"effect":&"guardCharm"}],
	&"brawlerGauntlet":["투사의 건틀릿",{"tag_bonuses":{&"melee":.15},"effect":&"brawlerGauntlet"}],
	&"shardMirror":["반사 조각",{"physical_defense_bonus":10.0,"effect":&"shardMirror"}],
	&"luckyCharm":["행운의 부적",{"luck_bonus":10.0,"evasion_bonus":4.0,"effect":&"luckyCharm"}],
	# 빈 빌드 채우기 (docs/item_plans/GAP_ITEMS_2026_12.md): 희귀 5, effects in GapItems.
	&"bullseyeTip":["과녁 관통 화살촉",{"tag_bonuses":{&"projectile":.15},"effect":&"bullseyeTip"}],
	&"shortFuse":["짧은 도화선",{"tag_bonuses":{&"explosion":.15},"effect":&"shortFuse"}],
	&"rippleBell":["파문의 종",{"tag_bonuses":{&"area":.15},"effect":&"rippleBell"}],
	&"bloodHook":["피 묻은 갈고리",{"tag_bonuses":{&"bleed":.15},"effect":&"bloodHook"}],
	&"runeCloak":["룬 망토",{"magic_defense_bonus":10.0,"max_hp_multiplier":1.05,"effect":&"runeCloak"}],
	# 성장형 빌드 (docs/item_plans/GROWTH_ITEMS_2026_12.md): effects in GapItems.
	&"ironBoots":["철갑 장화",{"armor_bonus":15.0,"effect":&"ironBoots"}],
	&"parryHone":["칼날 숫돌",{"armor_bonus":10.0,"effect":&"parryHone"}],
	&"shadowPrints":["그림자 발자국",{"evasion_bonus":8.0,"effect":&"shadowPrints"}],
	&"bulkBelt":["덩치 허리띠",{"max_hp_multiplier":1.1,"effect":&"bulkBelt"}],
	&"pinwheel":["바람개비",{"attack_speed_bonus":.08,"effect":&"pinwheel"}],
}
const EPIC_DEFS = {
	&"woodSword+redThorn":["포식자의 엄니",{"physical_bonus":.1,"kill_growth":true,"ability_power":1.0}],
	&"enchantedBlade":["마법 부여 검",{"physical_bonus":.15,"element_bonus":.15,"enchant":true}],
	&"overchargeCore":["과충전 코어",{"ultimate_bonus":.2,"overcharge":true}],
	&"chainRing":["연쇄의 고리",{"attack_speed_bonus":.12,"chain_ring":true}],
	&"echoStaff":["메아리 지팡이",{"magic_bonus":.18,"effect":&"echoStaff"}],
	&"steelGreatsword":["강철 대검",{"physical_bonus":.18,"effect":&"steelGreatsword"}],
	&"counterShield":["반격의 방패",{"armor_bonus":15.0,"crit_damage_bonus":.2,"effect":&"counterShield"}],
	&"executionScythe":["처형의 낫",{"crit_bonus":.12,"effect":&"executionScythe"}],
	&"rageHorn":["광폭의 뿔",{"physical_bonus":.15,"effect":&"rageHorn"}],
	&"piercingAwl":["관통의 송곳",{"physical_bonus":.15,"effect":&"piercingAwl"}],
	&"guardChain":["수호의 사슬",{"armor_bonus":20.0,"max_hp_multiplier":1.1,"effect":&"guardChain"}],
	&"weakEye":["약점 간파의 눈",{"crit_bonus":.1,"effect":&"weakEye"}],
	&"elementStone":["원소 폭발석",{"element_bonus":.2,"effect":&"elementStone"}],
	&"swiftCloak":["신속의 망토",{"speed_multiplier":1.12,"attack_speed_bonus":.12,"effect":&"swiftCloak"}],
	&"twinCrossbow":["쌍발 석궁",{"attack_speed_bonus":.12,"effect":&"twinCrossbow"}],
	&"powderKeg":["폭발 화약통",{"tag_bonuses":{&"explosion":.2},"effect":&"powderKeg"}],
	&"plagueCenser":["역병 향로",{"tag_bonuses":{&"dot":.2},"effect":&"plagueCenser"}],
	&"giantSpear":["거인 사냥 창",{"physical_bonus":.15,"effect":&"giantSpear"}],
	&"duelCape":["결투가의 망토",{"speed_multiplier":1.1,"crit_bonus":.1,"effect":&"duelCape"}],
	&"chargeHorn":["돌격 나팔",{"physical_bonus":.15,"effect":&"chargeHorn"}],
	&"knightCrest":["수호 기사의 문장",{"armor_bonus":20.0,"effect":&"knightCrest"}],
	&"ultScore":["궁극의 악보",{"ultimate_bonus":.15,"effect":&"ultScore"}],
	&"spiritLantern":["정령 등불",{"magic_bonus":.15,"effect":&"spiritLantern"}],
	&"vengeanceMask":["복수의 가면",{"physical_bonus":.1,"magic_bonus":.1,"effect":&"vengeanceMask"}],
	&"huntLicense":["사냥 허가증",{"physical_bonus":.3,"magic_bonus":.3,"attack_speed_bonus":.15,"effect":&"huntLicense"}],
	&"streakBelt":["연승의 띠",{"attack_speed_bonus":.12,"effect":&"streakBelt"}],
	&"tacticianQuill":["전술가의 깃펜",{"ultimate_bonus":.15,"effect":&"tacticianQuill"}],
	&"guardianOath":["수호 서약",{"max_hp_multiplier":1.15,"armor_bonus":10.0,"effect":&"guardianOath"}],
	# 태그 아이템 기획 (docs/item_plans/TAG_ITEMS_2026_12.md): 영웅 10, effects in TagItems.
	&"hawkEye":["매의 눈",{"tag_bonuses":{&"targeting":.2},"crit_bonus":.05,"effect":&"hawkEye"}],
	&"summonScepter":["소환사의 홀",{"summon_damage_bonus":.25,"summon_hp_bonus":.25,"effect":&"summonScepter"}],
	&"stormCore":["폭풍 핵",{"tag_bonuses":{&"vortex":.2,&"area":.1},"effect":&"stormCore"}],
	&"bladeTop":["칼날 팽이",{"tag_bonuses":{&"vortex":.15,&"melee":.15},"effect":&"bladeTop"}],
	&"pitchCloak":["칠흑 망토",{"evasion_bonus":12.0,"physical_bonus":.12,"effect":&"pitchCloak"}],
	&"goldenHorseshoe":["황금 편자",{"luck_bonus":30.0,"effect":&"goldenHorseshoe"}],
	&"crystalShield":["수정 방패",{"max_hp_multiplier":1.1,"magic_defense_bonus":10.0,"effect":&"crystalShield"}],
	&"shieldCapacitor":["보호막 축전기",{"max_hp_multiplier":1.1,"armor_bonus":10.0,"effect":&"shieldCapacitor"}],
	&"berserkerChain":["광전사의 쇠사슬",{"tag_bonuses":{&"melee":.2},"attack_speed_bonus":.08,"effect":&"berserkerChain"}],
	&"gasolineCan":["휘발유 통",{"tag_bonuses":{&"fire":.2,&"explosion":.1},"effect":&"gasolineCan"}],
	# 빈 빌드 채우기 (docs/item_plans/GAP_ITEMS_2026_12.md): 영웅 5, effects in GapItems.
	&"redHuntKnife":["붉은 사냥 칼",{"tag_bonuses":{&"bleed":.2},"attack_speed_bonus":.08,"effect":&"redHuntKnife"}],
	&"stanceEpaulet":["성향 견장",{"max_hp_multiplier":1.1,"armor_bonus":10.0,"effect":&"stanceEpaulet"}],
	&"condenseCore":["응축 코어",{"ult_damage_bonus":.4,"ultimate_bonus":.1,"effect":&"condenseCore"}],
	&"oilyGlove":["기름 묻은 장갑",{"attack_speed_bonus":.08,"luck_bonus":10.0,"effect":&"oilyGlove"}],
	&"snareChain":["올가미 사슬",{"tag_bonuses":{&"targeting":.2},"effect":&"snareChain"}],
	# 성장형 빌드 (docs/item_plans/GROWTH_ITEMS_2026_12.md): 영웅 7, effects in Growth.
	&"resonanceCrystal":["공명 수정",{"magic_bonus":.2,"ultimate_bonus":.08,"effect":&"resonanceCrystal"}],
	&"bladeOrbit":["칼날 궤도",{"physical_bonus":.2,"attack_speed_bonus":.08,"effect":&"bladeOrbit"}],
	&"recoilShield":["반동 방패",{"armor_bonus":20.0,"effect":&"recoilShield"}],
	&"chargeSpur":["질주의 박차",{"speed_multiplier":1.12,"effect":&"chargeSpur"}],
	&"longScope":["원거리 조준경",{"range_multiplier":1.1,"crit_bonus":.05,"effect":&"longScope"}],
	&"chainDetonator":["연쇄 기폭 장치",{"tag_bonuses":{&"explosion":.2},"effect":&"chainDetonator"}],
	&"bloodContract":["피의 계약서",{"max_hp_multiplier":1.1,"tag_bonuses":{&"bleed":.2},"effect":&"bloodContract"}],
}
const LEGENDARY_DEFS = {
	&"phoenixFeather":["불사조의 깃털",{"max_hp_multiplier":1.15,"phoenix":true}],
	&"hourglass":["시간의 모래시계",{"ultimate_bonus":.25,"hourglass":true}],
	&"dragonHeart":["용의 심장",{"max_hp_multiplier":1.15,"armor_bonus":10.0,"dragon_heart":true}],
	&"sovereignSword":["군주의 검",{"physical_bonus":.25,"magic_bonus":.25,"sovereign":true}],
	&"giantHeart":["거인의 심장",{"max_hp_multiplier":1+ItemTuning.GIANT_HP,"scale_multiplier":ItemTuning.GIANT_SCALE,"immovable":true}],
	&"sanctuaryLamp":["성역의 등불",{"max_hp_multiplier":1.15,"armor_bonus":10.0,"sanctuary":true}],
	&"stormCrown":["폭풍의 왕관",{"magic_bonus":.2,"ultimate_bonus":.15,"effect":&"stormCrown"}],
	&"infinityEdge":["무한의 칼날",{"physical_bonus":.15,"crit_bonus":ItemTuning.INFINITY_CRIT,"crit_damage_bonus":ItemTuning.INFINITY_CRIT_DAMAGE,"effect":&"infinityEdge"}],
	&"skyBowstring":["천공의 활시위",{"attack_speed_bonus":.15,"tag_bonuses":{&"projectile":.2},"effect":&"skyBowstring"}],
	&"eternalArmor":["영겁의 갑주",{"max_hp_multiplier":1.15,"armor_bonus":25.0,"effect":&"eternalArmor"}],
	&"oblivionVeil":["암살자의 장막",{"physical_bonus":.15,"crit_bonus":.15,"effect":&"oblivionVeil"}],
	&"elderHeart":["거목의 심장",{"max_hp_multiplier":1.2,"effect":&"elderHeart"}],
	&"lifeResonance":["생명의 공명",{"max_hp_multiplier":1.15,"ultimate_bonus":.15,"effect":&"lifeResonance"}],
	&"warDrum":["전쟁의 북",{"attack_speed_bonus":.15,"effect":&"warDrum"}],
	&"bloodChalice":["피의 성배",{"max_hp_multiplier":1.15,"effect":&"bloodChalice"}],
	&"frostCrown":["원소 왕관",{"magic_bonus":.15,"element_bonus":.3,"effect":&"frostCrown"}],
	&"volcanoHeart":["화산의 심장",{"max_hp_multiplier":1.15,"element_bonus":.25,"effect":&"volcanoHeart"}],
	&"plagueChalice":["역병 군주의 잔",{"magic_bonus":.15,"tag_bonuses":{&"dot":.3},"effect":&"plagueChalice"}],
	&"permafrostScepter":["영구 동토의 왕홀",{"magic_bonus":.2,"element_bonus":.2,"effect":&"permafrostScepter"}],
	&"thunderHammer":["뇌신의 망치",{"physical_bonus":.2,"attack_speed_bonus":.15,"effect":&"thunderHammer"}],
	&"stormWings":["폭풍의 날개",{"attack_speed_bonus":.2,"speed_multiplier":1.15,"effect":&"stormWings"}],
	&"dawnSword":["여명의 성검",{"physical_bonus":.2,"heal_power_bonus":.2,"effect":&"dawnSword"}],
	&"abyssScythe":["심연의 낫",{"physical_bonus":.2,"crit_bonus":.15,"effect":&"abyssScythe"}],
	&"overlordGauntlet":["패왕의 건틀릿",{"armor_bonus":20.0,"physical_bonus":.2,"effect":&"overlordGauntlet"}],
	&"legionBanner":["군단장의 깃발",{"max_hp_multiplier":1.2,"effect":&"legionBanner"}],
	&"gunnerSight":["포격수의 조준기",{"tag_bonuses":{&"projectile":.25},"range_multiplier":1.15,"effect":&"gunnerSight"}],
	&"lastStandSeal":["배수진의 인장",{"all_stats":.15,"effect":&"lastStandSeal"}],
	&"victoryGrail":["승리의 성배",{"max_hp_multiplier":1.2,"heal_power_bonus":.15,"effect":&"victoryGrail"}],
	&"heroBadge":["용사의 휘장",{"physical_bonus":.15,"magic_bonus":.15,"max_hp_multiplier":1.15,"effect":&"heroBadge"}],
	&"conquerorCrown":["정복자의 왕관",{"physical_bonus":.2,"magic_bonus":.2,"max_hp_multiplier":1.15,"effect":&"conquerorCrown"}],
	# 태그 아이템 기획 (docs/item_plans/TAG_ITEMS_2026_12.md): 전설 10, effects in TagItems.
	&"executionerScope":["처형자의 망원경",{"tag_bonuses":{&"targeting":.3},"crit_damage_bonus":.3,"range_multiplier":1.1,"effect":&"executionerScope"}],
	&"soulBondRing":["영혼 결속 고리",{"summon_damage_bonus":.4,"summon_hp_bonus":.4,"max_hp_multiplier":1.1,"effect":&"soulBondRing"}],
	&"tidalTrident":["해일 군주의 삼지창",{"tag_bonuses":{&"vortex":.3,&"area":.1},"magic_bonus":.2,"effect":&"tidalTrident"}],
	&"ghostCloak":["유령 망토",{"evasion_bonus":20.0,"speed_multiplier":1.1,"physical_bonus":.12,"magic_bonus":.12,"effect":&"ghostCloak"}],
	&"sevenClover":["일곱 잎 클로버",{"luck_bonus":50.0,"crit_bonus":.1,"effect":&"sevenClover"}],
	&"immortalBulwark":["불멸의 방벽",{"max_hp_multiplier":1.2,"armor_bonus":15.0,"effect":&"immortalBulwark"}],
	&"warGodArmor":["투신의 갑주",{"tag_bonuses":{&"melee":.3},"physical_defense_bonus":20.0,"max_hp_multiplier":1.1,"effect":&"warGodArmor"}],
	&"duplicator":["복제 장치",{"tag_bonuses":{&"projectile":.25},"attack_speed_bonus":.1,"effect":&"duplicator"}],
	&"starCandle":["별빛 촛대",{"tag_bonuses":{&"area":.25},"magic_bonus":.2,"effect":&"starCandle"}],
	&"chainBomb":["연쇄 폭탄",{"tag_bonuses":{&"explosion":.3},"physical_bonus":.2,"effect":&"chainBomb"}],
	# 빈 빌드 채우기 (docs/item_plans/GAP_ITEMS_2026_12.md): 전설 4, effects in GapItems.
	&"sunriseGrail":["일출의 성배",{"tag_bonuses":{&"light":.3},"heal_power_bonus":.15,"effect":&"sunriseGrail"}],
	&"armorCrusher":["갑옷 파쇄 망치",{"physical_bonus":.3,"defense_pen_bonus":.15,"effect":&"armorCrusher"}],
	&"battleMap":["작전 지도",{"max_hp_multiplier":1.1,"ultimate_bonus":.15,"effect":&"battleMap"}],
	&"manaFortress":["마력 성채",{"magic_defense_bonus":20.0,"max_hp_multiplier":1.15,"effect":&"manaFortress"}],
	# 성장형 빌드: 전설, effects in Growth.
	&"shieldLord":["방패벽 군주",{"armor_bonus":25.0,"max_hp_multiplier":1.15,"effect":&"shieldLord"}],
	&"nebulaCrown":["성운 왕관",{"magic_bonus":.3,"ultimate_bonus":.15,"effect":&"nebulaCrown"}],
	&"swordSaint":["검성의 검",{"physical_bonus":.3,"armor_bonus":15.0,"effect":&"swordSaint"}],
	&"windGod":["순풍의 신",{"speed_multiplier":1.15,"evasion_bonus":10.0,"effect":&"windGod"}],
	&"giantFist":["거인의 주먹",{"max_hp_multiplier":1.2,"effect":&"giantFist"}],
	&"legionStaff":["군단의 깃대",{"summon_damage_bonus":.4,"summon_hp_bonus":.4,"effect":&"legionStaff"}],
}
const ANCIENT_DEFS = {
	&"twinMirror":["쌍둥이의 거울",{"all_stats":ItemTuning.ALL_STATS_SMALL,"effect":&"twinMirror"}],
	&"mangoSeed":["황금 망고",{"max_hp_multiplier":1.2,"effect":&"mangoSeed"}],
	&"cursedCrown":["왕의 왕관",{"all_stats":ItemTuning.CROWN_STATS,"effect":&"cursedCrown"}],
	&"rewindClock":["시간술사의 시계",{"attack_speed_bonus":.15,"ultimate_bonus":.2,"effect":&"rewindClock"}],
	&"invertedHourglass":["끝없는 모래시계",{"ultimate_bonus":.3,"effect":&"invertedHourglass"}],
	&"greedPouch":["탐욕의 황금손",{"physical_bonus":.15,"magic_bonus":.15,"effect":&"greedPouch"}],
	&"overdriveEngine":["폭주 기관",{"attack_speed_bonus":.15,"effect":&"overdriveEngine"}],
	&"gamblerDice":["행운의 주사위",{"all_stats":ItemTuning.ALL_STATS_SMALL,"effect":&"gamblerDice"}],
	&"commanderScepter":["지휘관의 홀",{"max_hp_multiplier":1.15,"armor_bonus":10.0,"effect":&"commanderScepter"}],
	&"mimicMask":["흉내쟁이의 가면",{"physical_bonus":.2,"magic_bonus":.2,"effect":&"mimicMask"}],
	&"soulReaper":["영혼 수확자",{"max_hp_multiplier":1.15,"physical_bonus":.15,"magic_bonus":.15,"effect":&"soulReaper"}],
	&"starShard":["별의 파편",{"magic_bonus":.25,"element_bonus":.2,"effect":&"starShard"}],
	&"shadowDoll":["저주 인형",{"max_hp_multiplier":1.2,"armor_bonus":15.0,"effect":&"shadowDoll"}],
	&"rainbowStone":["일곱 빛깔 왕관석",{"element_bonus":.3,"physical_bonus":.15,"magic_bonus":.15,"effect":&"rainbowStone"}],
	&"dragonEgg":["새끼 용의 알",{"max_hp_multiplier":1.2,"physical_bonus":.15,"magic_bonus":.15,"effect":&"dragonEgg"}],
	&"giantRing":["거인의 반지",{"all_stats":.08,"scale_multiplier":ItemTuning.GIANT_RING_SCALE,"effect":&"giantRing"}],
	&"thiefWatch":["시간 도둑의 회중시계",{"attack_speed_bonus":.2,"ultimate_bonus":.2,"effect":&"thiefWatch"}],
	&"soulLantern":["영혼의 등불",{"max_hp_multiplier":1.2,"effect":&"soulLantern"}],
	&"goldenGoose":["황금 거위",{"max_hp_multiplier":1.2,"effect":&"goldenGoose"}],
	&"mirrorShield":["거울 방패",{"armor_bonus":25.0,"magic_defense_bonus":20.0,"effect":&"mirrorShield"}],
	&"ultScepter":["궁극의 왕홀",{"ultimate_bonus":.3,"ult_damage_bonus":.3,"effect":&"ultScepter"}],
	&"blackHoleOrb":["블랙홀 구슬",{"magic_bonus":.25,"effect":&"blackHoleOrb"}],
	&"beastHide":["야수의 가죽",{"max_hp_multiplier":1.2,"physical_bonus":.25,"effect":&"beastHide"}],
	&"lonelyKingSword":["고독한 왕의 검",{"all_stats":.1,"effect":&"lonelyKingSword"}],
	&"pactSeal":["계약의 인장",{"all_stats":ItemTuning.PACT_STATS,"effect":&"pactSeal"}],
	&"mangoRosary":["망고 신자의 염주",{"max_hp_multiplier":1.2,"effect":&"mangoRosary"}],
	&"commanderCompass":["지휘관의 나침반",{"attack_speed_bonus":.15,"ultimate_bonus":.2,"effect":&"commanderCompass"}],
	# 태그 아이템 기획 (docs/item_plans/TAG_ITEMS_2026_12.md): 고대 10, effects in TagItems.
	&"cursedTarget":["저주받은 과녁",{"tag_bonuses":{&"targeting":.4},"crit_bonus":.15,"effect":&"cursedTarget"}],
	&"summonGate":["소환의 문",{"summon_damage_bonus":.4,"summon_hp_bonus":.4,"max_hp_multiplier":1.15,"effect":&"summonGate"}],
	&"voidCore":["공허 핵",{"tag_bonuses":{&"vortex":.4,&"dark":.2},"effect":&"voidCore"}],
	&"shadowTwin":["그림자 쌍둥이",{"evasion_bonus":30.0,"physical_bonus":.2,"magic_bonus":.2,"effect":&"shadowTwin"}],
	&"fateCoin":["운명의 동전",{"luck_bonus":60.0,"effect":&"fateCoin"}],
	&"crystalHeart":["수정 심장",{"max_hp_multiplier":1.2,"heal_taken_bonus":.2,"effect":&"crystalHeart"}],
	&"bareOath":["맨손의 서약",{"tag_bonuses":{&"melee":.5},"attack_speed_bonus":.15,"effect":&"bareOath"}],
	&"fusionStone":["원소 융합석",{"element_bonus":.2,"effect":&"fusionStone"}],
	&"shieldConverter":["보호막 변환기",{"armor_bonus":20.0,"max_hp_multiplier":ItemTuning.CONVERTER_HP,"effect":&"shieldConverter"}],
	&"infiniteMag":["무한 탄창",{"tag_bonuses":{&"projectile":.3,&"targeting":.3},"attack_speed_bonus":.15,"effect":&"infiniteMag"}],
	# 빈 빌드 채우기 (docs/item_plans/GAP_ITEMS_2026_12.md): 고대 2, effects in GapItems.
	&"cardCollector":["카드 수집가의 책",{"ultimate_bonus":.2,"attack_speed_bonus":.15,"effect":&"cardCollector"}],
	&"bloodThrone":["피의 왕좌",{"tag_bonuses":{&"bleed":.4},"physical_bonus":.4,"effect":&"bloodThrone"}],
	# 성장형 빌드: 고대 3, effects in Growth.
	&"barrageHeart":["탄막의 심장",{"attack_speed_bonus":.15,"tag_bonuses":{&"projectile":.4},"range_multiplier":1-ItemTuning.BARRAGE_RANGE_COST,"effect":&"barrageHeart"}],
	&"growthCrystal":["성장의 결정",{"all_stats":.08,"effect":&"growthCrystal"}],
	&"tyrantArmor":["폭군의 갑옷",{"armor_bonus":40.0,"max_hp_multiplier":1.2,"heal_taken_bonus":-ItemTuning.TYRANT_HEAL_COST,"effect":&"tyrantArmor"}],
}
const BONUS_FIELDS = ["physical_bonus","magic_bonus","element_bonus","ultimate_bonus","armor_bonus","attack_speed_bonus","crit_bonus","physical_defense_bonus","magic_defense_bonus","crit_damage_bonus","heal_power_bonus","all_stats","heal_taken_bonus","evasion_bonus","luck_bonus","summon_damage_bonus","summon_hp_bonus","defense_pen_bonus","hp_bonus","speed_bonus","range_bonus"]
const MULTIPLIER_FIELDS = ["max_hp_multiplier","attack_multiplier","speed_multiplier","healing_multiplier","range_multiplier"]
static var _definitions: Dictionary = {}
static var _enhanced: Dictionary = {}

static func all() -> Dictionary:
	_load();return _definitions.duplicate()
## Builds the definitions once. get_item() reads them in place: copying the whole table on every
## lookup made each item lookup cost a dictionary copy (inventory, shop and battle screens do
## thousands of them).
static func _load() -> void:
	if _definitions.is_empty():
		for kind in LEGACY:_definitions[kind]=load("res://data/items/%s.tres"%kind)
		# 재각인 is a 일반 consumable now (0.93 and earlier: legacy grade).
		_definitions[&"reengrave"]=_definitions[&"reengrave"].duplicate();_definitions[&"reengrave"].grade=&"common"
		for kind in COMMON:
			if BASIC_DEFS.has(kind):_definitions[kind]=_make(kind,BASIC_DEFS[kind][0],&"common",BASIC_DEFS[kind][1],ItemTuning.GRADE_PRICES[&"common"])
			elif BUILD_COMMON_DEFS.has(kind):_definitions[kind]=_make(kind,BUILD_COMMON_DEFS[kind][0],&"common",BUILD_COMMON_DEFS[kind][1],ItemTuning.GRADE_PRICES[&"common"])
			else:_definitions[kind]=_make(kind,NEW_COMMON_DEFS[kind][0],&"common",NEW_COMMON_DEFS[kind][1],ItemTuning.GRADE_PRICES[&"common"])
		for pair in [[RARE_DEFS,&"rare"],[EPIC_DEFS,&"epic"],[LEGENDARY_DEFS,&"legendary"],[ANCIENT_DEFS,&"ancient"],[SPECIAL_DEFS,&"special"]]:
			for kind in pair[0]:_definitions[kind]=_make(kind,pair[0][kind][0],pair[1],pair[0][kind][1],ItemTuning.GRADE_PRICES.get(pair[1],0))
		# 꾸러미 (PackRules): consumables, in no pool.
		for kind in PackRules.kinds():_definitions[kind]=PackRules.make(kind)
static func get_item(kind: StringName) -> ItemData:
	_load();return _definitions.get(kind)
## Items that can be equipped or offered (no legacy), lowest grade first.
static func current() -> Array:
	var out: Array=[]
	for grade in ItemTuning.GRADES:out.append_array(POOLS[grade])
	return out
## The item as owned: an enhanced item at +N has every stat it raises boosted by ENHANCE_BOOST[N]
## (abilities stay as they are) and "+N" after its name.
static func of(instance: ItemInstance) -> ItemData:
	if instance.kind==&"prismShard":return prism(instance.variant)
	return enhanced(instance.kind,instance.enhance)
## 프리즘 조각 with its element: that element's damage +PRISM_BONUS, the element after its name.
static func prism(element: StringName) -> ItemData:
	var base: ItemData=get_item(&"prismShard")
	if not element in ItemTuning.PRISM_ELEMENTS:return base
	var key: String="prism@%s"%element
	if not _enhanced.has(key):
		var item: ItemData=base.duplicate();item.element_choice=element;item.tag_bonuses={element:ItemTuning.PRISM_BONUS}
		item.display_name="%s · %s"%[base.display_name,UnitStatTable.TAG_NAMES[element]];item.description=describe(item);_enhanced[key]=item
	return _enhanced[key]
## The element a newly won 프리즘 조각 gets (seeded by the run).
static func roll_prism(rng: RandomNumberGenerator) -> StringName:
	return ItemTuning.PRISM_ELEMENTS[rng.randi_range(0,ItemTuning.PRISM_ELEMENTS.size()-1)]
## Custom battles: a 프리즘 조각's element comes from the entry and slot (no rng, no saving).
static func custom_prism(entry_id: int,slot: int) -> StringName:
	return ItemTuning.PRISM_ELEMENTS[posmod(entry_id*7+slot*3,ItemTuning.PRISM_ELEMENTS.size())]
static func enhanced(kind: StringName,level: int) -> ItemData:
	var base: ItemData=get_item(kind)
	if base==null or level<=0:return base
	var key: String="%s@%d"%[kind,level]
	if not _enhanced.has(key):
		var item: ItemData=base.duplicate();var boost: float=1+ENHANCE_BOOST[clampi(level,0,MAX_ENHANCE)]
		for field in BONUS_FIELDS:item.set(field,float(base.get(field))*boost)
		for field in MULTIPLIER_FIELDS:item.set(field,1+(float(base.get(field))-1)*boost)
		var tags: Dictionary={}
		for tag in base.tag_bonuses:tags[tag]=float(base.tag_bonuses[tag])*boost
		item.tag_bonuses=tags
		item.display_name="%s +%d"%[base.display_name,level];item.description=describe(item);_enhanced[key]=item
	return _enhanced[key]
static func can_enhance(instance: ItemInstance) -> bool:
	var item: ItemData=get_item(instance.kind) if instance!=null else null
	return item!=null and item.grade in ItemTuning.ENHANCE_GRADES and not item.consumable and instance.enhance<MAX_ENHANCE
## Grade colour of an owned item; an item at +MAX_ENHANCE shows gold.
static func instance_color(instance: ItemInstance) -> Color:
	return Color("ffd54a") if instance.enhance>=MAX_ENHANCE else grade_color(instance.kind)
## Shop price of an item (ItemTuning.GRADE_PRICES; consumables keep their own).
static func price(kind: StringName) -> int:
	var item: ItemData=get_item(kind);return item.gold_price if item!=null else 0
## Blacksmith 판매: every item for half its shop price.
static func sell_price(kind: StringName) -> int:
	var item: ItemData=get_item(kind)
	return int(item.gold_price*ItemTuning.SELL_RATE) if item!=null else 0
static func grade_of(kind: StringName) -> StringName:
	var item: ItemData=get_item(kind);return item.grade if item!=null else &""
## 0 (일반) .. 4 (고대); legacy -1.
static func grade_rank(kind: StringName) -> int:return 4 if grade_of(kind)==&"special" else ItemTuning.GRADES.find(grade_of(kind))
static func grade_name(kind: StringName) -> String:
	var item: ItemData=get_item(kind);return GRADE_NAMES.get(item.grade,"") if item!=null else ""
static func grade_color(kind: StringName) -> Color:
	var item: ItemData=get_item(kind);return GRADE_COLORS.get(item.grade,Color.WHITE) if item!=null else Color.WHITE
## 0.93 combined items that no longer exist: kind "a+b" of two basics, not one of the kept rares.
static func removed_combination(kind: String) -> bool:
	if not "+" in kind or StringName(kind) in RARE:return false
	return StringName(kind.get_slice("+",0)) in BASIC and StringName(kind.get_slice("+",1)) in BASIC
## Names of the 0.93 combined items, for the save conversion notice.
const REMOVED_NAMES = {
	"warmNecklace+warmNecklace":"성스러운 성배","woodSword+woodSword":"강철 대검","currentOrb+currentOrb":"뇌운 코어","ether+ether":"순수 원소석","leatherArmor+leatherArmor":"강철 흉갑","hawkFeather+hawkFeather":"질풍의 날개","staff+staff":"대마법사의 지팡이","verdantStone+verdantStone":"거목의 심장","redThorn+redThorn":"핏빛 장미",
	"warmNecklace+woodSword":"성기사의 검","warmNecklace+currentOrb":"생명 전류석","warmNecklace+ether":"치유의 정수","warmNecklace+leatherArmor":"수도사의 법의","warmNecklace+hawkFeather":"순례자의 깃","warmNecklace+staff":"치유사의 홀","warmNecklace+redThorn":"가시 덩굴 목걸이",
	"woodSword+currentOrb":"번개 칼날","woodSword+ether":"원소 검","woodSword+leatherArmor":"기사의 방패검","woodSword+staff":"마검","woodSword+verdantStone":"거인의 곤봉",
	"currentOrb+leatherArmor":"축전 갑주","currentOrb+hawkFeather":"폭풍 깃털","currentOrb+staff":"뇌전의 홀","currentOrb+verdantStone":"생명 축전지","currentOrb+redThorn":"번개 가시",
	"ether+leatherArmor":"원소 결계 갑옷","ether+hawkFeather":"정령의 깃","ether+staff":"원소술사의 지팡이","ether+verdantStone":"대지 정수","ether+redThorn":"화염 가시",
	"leatherArmor+staff":"마법 방어구","leatherArmor+verdantStone":"거북 등껍질","leatherArmor+redThorn":"가시 갑옷",
	"hawkFeather+staff":"바람의 지팡이","hawkFeather+verdantStone":"숲의 날개","hawkFeather+redThorn":"사냥꾼의 깃",
	"staff+verdantStone":"생명의 홀","staff+redThorn":"저주받은 지팡이",
	"verdantStone+redThorn":"붉은 신록석",
}
static func removed_name(kind: String) -> String:return REMOVED_NAMES.get(kind,kind)
## Gold returned for a removed combined item: what its two materials cost in a shop.
static func refund(kind: String) -> int:
	return int(ItemTuning.BASIC_PRICES.get(StringName(kind.get_slice("+",0)),0))+int(ItemTuning.BASIC_PRICES.get(StringName(kind.get_slice("+",1)),0))

static func _make(kind: StringName,title: String,grade: StringName,fields: Dictionary,gold: int) -> ItemData:
	var item:=ItemData.new();item.kind=kind;item.display_name=title;item.grade=grade;item.gold_price=gold
	for field in fields:item.set(field,fields[field])
	_grade_stats(item);_flat_stats(item)
	item.description=describe(item)
	return item
## 등급 스탯: damage lines set by the grade, tag points scaled by it (ItemTuning.GRADE_DAMAGE).
static func _grade_stats(item: ItemData) -> void:
	if not ItemTuning.GRADE_DAMAGE.has(item.grade):return
	var both: bool=item.physical_bonus>0 and item.magic_bonus>0
	var share: float=roundf(ItemTuning.GRADE_DAMAGE[item.grade]*(ItemTuning.DUAL_DAMAGE_SHARE if both else 1.0))/UnitStatTable.REF_DAMAGE
	if item.physical_bonus>0:item.physical_bonus=share
	if item.magic_bonus>0:item.magic_bonus=share
	var k: float=ItemTuning.GRADE_TAG_SCALE[item.grade]
	if k==1.0:return
	var tags: Dictionary=item.tag_bonuses.duplicate()
	for tag in tags:tags[tag]=roundf(float(tags[tag])*k*20)/20.0
	item.tag_bonuses=tags

## 정수 스탯: max HP / move speed / range bonuses as flat points (ItemTuning.FLAT_*_BASE), rounded
## to 5 (speed to 1). Penalties and the KEEP_PERCENT items stay %.
static func _flat_stats(item: ItemData) -> void:
	if item.kind in ItemTuning.KEEP_PERCENT:return
	if item.max_hp_multiplier>1:item.hp_bonus=maxf(5,roundf((item.max_hp_multiplier-1)*ItemTuning.FLAT_HP_BASE/5)*5);item.max_hp_multiplier=1
	if item.speed_multiplier>1:item.speed_bonus=maxf(1,roundf((item.speed_multiplier-1)*ItemTuning.FLAT_SPEED_BASE));item.speed_multiplier=1
	if item.range_multiplier>1:item.range_bonus=maxf(5,roundf((item.range_multiplier-1)*ItemTuning.FLAT_RANGE_BASE/5)*5);item.range_multiplier=1

## Stat lines, then the effect in one sentence, generated from the numbers so text and rules never
## drift apart.
static func describe(item: ItemData) -> String:
	var lines: Array[String]=[]
	var pct:=func(v: float) -> String:return "+%s%%"%_num(v*100)
	# 정수 스텟: damage lines read as flat points (1% = 1 point; physical / magic per REF_DAMAGE).
	var pts:=func(v: float) -> String:return "+%d"%roundi(v*100)
	var dmg:=func(v: float) -> String:return "+%d"%roundi(UnitCombatStats.flat_damage_of(v))
	if item.all_stats>0:lines.append("모든 스탯 "+pct.call(item.all_stats))
	if item.max_hp_multiplier>1:lines.append("최대 HP "+pct.call(item.max_hp_multiplier-1))
	if item.hp_bonus>0:lines.append("최대 HP +%d"%roundi(item.hp_bonus))
	if item.physical_bonus>0 and is_equal_approx(item.physical_bonus,item.magic_bonus):lines.append("물리·마법 피해 "+dmg.call(item.physical_bonus))
	else:
		if item.physical_bonus>0:lines.append("물리 피해 "+dmg.call(item.physical_bonus))
		if item.magic_bonus>0:lines.append("마법 피해 "+dmg.call(item.magic_bonus))
	if item.element_bonus>0:lines.append("모든 속성 "+pts.call(item.element_bonus))
	if item.attack_multiplier>1:lines.append("공격력 "+pct.call(item.attack_multiplier-1))
	if item.armor_bonus>0:lines.append("방어력 +%s"%_num(item.armor_bonus))
	if item.physical_defense_bonus>0:lines.append("물리 방어력 +%s"%_num(item.physical_defense_bonus))
	if item.magic_defense_bonus>0:lines.append("마법 방어력 +%s"%_num(item.magic_defense_bonus))
	if item.speed_multiplier>1:lines.append("이동속도 "+pct.call(item.speed_multiplier-1))
	elif item.speed_multiplier<1:lines.append("이동속도 -%s%%"%_num((1-item.speed_multiplier)*100))
	if item.speed_bonus>0:lines.append("이동속도 +%d"%roundi(item.speed_bonus))
	if item.attack_speed_bonus>0:lines.append("공격속도 "+pct.call(item.attack_speed_bonus))
	if item.range_multiplier>1:lines.append("사거리 "+pct.call(item.range_multiplier-1))
	if item.range_bonus>0:lines.append("사거리 +%d"%roundi(item.range_bonus))
	if item.crit_bonus>0:lines.append("치명타 확률 +%s%%p"%_num(item.crit_bonus*100))
	if item.crit_damage_bonus>0:lines.append("치명타 피해량 "+pct.call(item.crit_damage_bonus))
	if item.defense_pen_bonus>0:lines.append("방어력 관통 "+pct.call(item.defense_pen_bonus))
	if item.ultimate_bonus>0:lines.append("궁극기 충전 "+pct.call(item.ultimate_bonus))
	if item.ult_damage_bonus>0:lines.append("궁극기 "+pts.call(item.ult_damage_bonus))
	# 주는 치유 and 받는 치유 are two stats: one line each.
	if item.healing_multiplier>1:lines.append("주는 치유 "+pct.call(item.healing_multiplier-1));lines.append("받는 치유 "+pct.call(item.healing_multiplier-1))
	if item.heal_power_bonus>0:lines.append("주는 치유 "+pct.call(item.heal_power_bonus))
	if item.heal_taken_bonus>0:lines.append("받는 치유 "+pct.call(item.heal_taken_bonus))
	if item.evasion_bonus>0:lines.append("회피 +%s"%_num(item.evasion_bonus))
	if item.luck_bonus>0:lines.append("행운 +%s"%_num(item.luck_bonus))
	for tag in item.tag_bonuses:lines.append("%s %s"%[UnitStatTable.TAG_NAMES.get(tag,String(tag)),pts.call(float(item.tag_bonuses[tag]))])
	if item.summon_damage_bonus>0:lines.append("소환수 피해 "+pct.call(item.summon_damage_bonus))
	if item.summon_hp_bonus>0:lines.append("소환수 HP "+pct.call(item.summon_hp_bonus))
	if item.kind==&"prismShard" and item.element_choice==&"":lines.append("얻을 때 7속성 중 하나가 정해지고 그 속성 "+pts.call(ItemTuning.PRISM_BONUS))
	if item.attack_multiplier<1:lines.append("피해량 -%s%%"%_num((1-item.attack_multiplier)*100))
	# Effects: "[이름]" then the sentences (docs/rules/DESCRIPTION_RULES.md).
	if item.vigor_totem:lines.append("[활력 토템]\n5초마다 주변 아군의 HP를 %d 회복한다."%roundi(6*item.ability_power))
	if item.charge_totem:lines.append("[충전 토템]\n4초마다 주변 아군이 궁극기 게이지 +%d%%를 얻는다."%roundi(4*item.ability_power))
	if item.kill_growth:lines.append("[처치 성장]\n적을 처치할 때마다 공격력 +%s%%를 얻는다. (런 동안 유지)"%_num(UnitCombatStats.FANG_RATE*100*item.ability_power))
	if item.opening_awl:lines.append("[개전 송곳]\n전투가 시작되면 송곳을 던져 맞은 적에게 기절 %s초를 건다."%_num(4*item.ability_power))
	if item.victory_gold>0:lines.append("[황금 토큰]\n살아서 이기면 %d G를 얻는다."%item.victory_gold)
	if item.duelist:lines.append("[결투]\n같은 적을 계속 때릴수록 피해가 %s%%씩 증가한다. (최대 +%s%%)"%[_num(ItemTuning.DUELIST_STEP*100),_num(ItemTuning.DUELIST_MAX*100)])
	if item.vanguard:lines.append("[선봉]\n전투 시작 후 %d초간 받는 피해가 %s%% 줄어든다."%[int(ItemTuning.VANGUARD_TIME),_num((1-ItemTuning.VANGUARD_TAKEN)*100)])
	if item.elementalist:lines.append("[원소술]\n화상 · 맹독 · 빙결 · 감전 · 침식 중인 적에게 주는 피해가 %s%% 증가한다."%_num((ItemTuning.ELEMENTALIST_DEALT-1)*100))
	if item.enchant:lines.append("[마법 부여]\n기본공격에 장착자의 속성이 붙는다. (속성이 없으면 화염)")
	if item.overcharge:lines.append("[과충전]\n궁극기를 쓴 직후 궁극기 게이지 %d%%를 회복한다."%int(ItemTuning.OVERCHARGE_REFUND))
	if item.chain_ring:lines.append("[연쇄]\n기본공격 %d번째마다 가까운 다른 적도 같은 피해를 받는다."%ItemTuning.CHAIN_EVERY)
	if item.sovereign:lines.append("[군주의 위엄]\n적을 처치할 때마다 주변 아군이 %d초간 공격력 +%s%%를 얻는다. (최대 %d번 겹침)"%[int(ItemTuning.SOVEREIGN_TIME),_num(ItemTuning.SOVEREIGN_BUFF*100),ItemTuning.SOVEREIGN_STACKS])
	if item.immovable:lines.append("[거인의 몸]\n몸집이 커지고, 넉백 · 끌림에 걸리지 않는다.")
	if item.sanctuary:lines.append("[성역]\n주변 아군이 받는 피해가 %s%% 줄어든다. (자신 포함)"%_num((1-ItemTuning.SANCTUARY_TAKEN)*100))
	if item.phoenix:lines.append("[부활]\n쓰러지면 HP 40%로 부활하고 2초간 무적이 된다. (전투당 1번)")
	if item.hourglass:lines.append("[모래시계]\n궁극기를 쓴 직후 궁극기 게이지 35%를 회복한다.")
	if item.dragon_heart:lines.append("[용의 숨결]\n4초마다 주변 적에게 화염 피해를 준다.")
	if item.effect!=&"" and effect_text(item.effect)!="":lines.append(effect_text(item.effect))
	if _cost(item.effect)!="":lines.append(_cost(item.effect))
	return " · ".join(lines)
## The description without its red 대가 line (shown apart by the UI).
static func body_text(item: ItemData) -> String:
	var cost: String=_cost(item.effect) if item!=null else ""
	return item.description.replace(" · "+cost,"") if cost!="" else item.description if item!=null else ""
## The description in parts: the stat lines, then each effect as [name, text] (an effect's text
## may hold " · " itself). The 대가 line is left out (cost_text).
static func sections(item: ItemData) -> Dictionary:
	var stats: Array=[];var effects: Array=[]
	for part in body_text(item).split(" · "):
		if part.begins_with("[") and "]\n" in part:effects.append([part.get_slice("]\n",0)+"]",part.substr(part.find("]\n")+2)]);continue
		if effects.is_empty():stats.append(part)
		else:effects[-1][1]+=" · "+part
	return {"stats":stats,"effects":effects}
## The special effect of a 0.95/0.96 item in one sentence, from the numbers in ItemTuning.
static func effect_text(effect: StringName) -> String:
	var p:=func(v: float) -> String:return _num(v*100)+"%"
	match effect:
		# 빈 빌드 채우기 아이템.
		&"bullseyeTip":return "[연속 명중]\n같은 적에게 투사체를 %d번 연속 맞히면 다음 공격의 피해가 %s 증가한다."%[ItemTuning.BULLSEYE_HITS,p.call(ItemTuning.BULLSEYE_DEALT)]
		&"shortFuse":return "[연쇄 점화]\n폭발 공격 한 번으로 적 %d명 이상을 맞히면 궁극기 게이지 +%d%%를 얻는다. (쿨타임 %d초)"%[ItemTuning.FUSE_TARGETS,int(ItemTuning.FUSE_GAUGE),int(ItemTuning.FUSE_COOLDOWN)]
		&"rippleBell":return "[파문]\n범위 공격에 맞은 적 1명당 다음 공격의 피해가 %s 증가한다. (최대 +%s)"%[p.call(ItemTuning.RIPPLE_STEP),p.call(ItemTuning.RIPPLE_STEP*ItemTuning.RIPPLE_MAX)]
		&"bloodHook":return "[갈고리]\n출혈 %d 이상인 적에게 주는 피해가 %s 증가한다."%[int(ItemTuning.HOOK_BLEED),p.call(ItemTuning.HOOK_DEALT)]
		&"runeCloak":return "[마력 흡수]\n마법 피해를 받으면 %d초간 받은 피해의 %s만큼 보호막을 얻는다. (쿨타임 %d초)"%[int(ItemTuning.RUNE_SHIELD_TIME),p.call(ItemTuning.RUNE_SHIELD),int(ItemTuning.RUNE_COOLDOWN)]
		&"redHuntKnife":return "[피의 폭발]\n출혈 %d 이상인 적을 맞히면 출혈을 모두 터뜨려 출혈 1당 물리 피해 %d를 준다. (적마다 쿨타임 %d초)"%[int(ItemTuning.BLOOD_BURST_STACKS),int(ItemTuning.BLOOD_BURST_DAMAGE),int(ItemTuning.BLOOD_BURST_COOLDOWN)]
		&"stanceEpaulet":return "[성향 숙련]\n성향에 따라 효과를 얻는다. (저돌적: 공격속도 +%s, 신중함: 받는 피해 -%s, 엄호: 지키는 아군이 받는 피해 -%s)"%[p.call(ItemTuning.EPAULET_RUSH),p.call(ItemTuning.EPAULET_CAUTIOUS),p.call(ItemTuning.EPAULET_COVER)]
		&"condenseCore":return "[응축]\n궁극기 게이지가 가득 찬 채로 %d초가 지날 때마다 다음 궁극기의 피해가 %s 증가한다. (최대 +%s)"%[int(ItemTuning.CONDENSE_EVERY),p.call(ItemTuning.CONDENSE_STEP),p.call(ItemTuning.CONDENSE_MAX)]
		&"oilyGlove":return "[미끄러운 손]\n기본공격이 무기를 든 적을 맞히면 %s 확률로 놓침을 건다. (보스 제외) (적마다 쿨타임 %d초)"%[p.call(ItemTuning.OILY_CHANCE),int(ItemTuning.OILY_COOLDOWN)]
		&"snareChain":return "[올가미]\n타겟팅 공격에 맞은 적에게 속박 %s초를 건다. (적마다 쿨타임 %d초)"%[_num(ItemTuning.SNARE_TIME),int(ItemTuning.SNARE_COOLDOWN)]
		&"sunriseGrail":return "[일출]\n빛 공격이 적을 맞히면 빛 1스택을 얻는다. (공격 한 번에 1스택) 빛 %d스택이 되면 주변 아군의 HP를 %s 회복하고 주변 적에게 실명 %d초를 건다."%[int(ItemTuning.SUNRISE_STACKS),p.call(ItemTuning.SUNRISE_HEAL),int(ItemTuning.SUNRISE_BLIND)]
		&"armorCrusher":return "[갑옷 파괴]\n기본공격에 맞은 적에게 %d초간 방어력 -%d를 건다. (최대 -%d)"%[int(ItemTuning.BREAK_TIME),int(ItemTuning.BREAK_ARMOR),int(ItemTuning.BREAK_ARMOR*ItemTuning.BREAK_MAX)]
		&"battleMap":return "[작전 개시]\n터닝포인트가 끝나면 %d초간 공격력 +%s를 얻는다. (그 터닝포인트에 전략카드를 %d장 이상 썼으면 %d초)"%[int(ItemTuning.MAP_TIME),p.call(ItemTuning.MAP_ATTACK),ItemTuning.MAP_CARDS,int(ItemTuning.MAP_LONG)]
		&"manaFortress":return "[마력 장벽]\n%d초마다 주변 아군에게 %d초간 받는 마법 피해 -%s를 부여한다."%[int(ItemTuning.FORTRESS_EVERY),int(ItemTuning.FORTRESS_TIME),p.call(ItemTuning.FORTRESS_TAKEN)]
		&"cardCollector":return "[카드 공명]\n액티브 전략카드를 쓸 때마다 공격력 +%s, 공격속도 +%s를 얻는다. (전투 동안, 최대 +%s)"%[p.call(ItemTuning.COLLECTOR_STEP),p.call(ItemTuning.COLLECTOR_STEP),p.call(ItemTuning.COLLECTOR_STEP*ItemTuning.COLLECTOR_MAX)]
		&"bloodThrone":return "[피의 왕]\n아군 전원의 출혈 공격이 출혈을 2배로 쌓는다."
		&"ironBoots":return "[무거운 걸음]\n방어력 10당 이동속도 +%s를 얻는다. (최대 +%s)"%[p.call(ItemTuning.HEAVY_STEP),p.call(ItemTuning.HEAVY_MAX)]
		&"parryHone":return "[칼날 다듬기]\n패링에 성공할 때마다 공격력 +%s를 얻는다. (전투 동안, 최대 %d번)"%[p.call(ItemTuning.HONE_STEP),int(ItemTuning.HONE_MAX)]
		&"shadowPrints":return "[잔상]\n회피할 때마다 그 자리에 잔상이 남는다. 잔상은 %d초 안에 가까운 적을 1번 벤다. (장착자 공격력 %s, 잔상 최대 %d개)"%[int(ItemTuning.AFTERIMAGE_TIME),p.call(UnitStatTable.ITEM[&"afterimage"][3]),ItemTuning.AFTERIMAGE_MAX]
		&"bulkBelt":return "[덩치]\n최대 HP %d당 몸집이 %s 커지고, 커진 만큼 넉백을 덜 받는다. (최대 +%s)"%[int(ItemTuning.BULK_HP),p.call(ItemTuning.BULK_STEP),p.call(ItemTuning.BULK_MAX)]
		&"pinwheel":return "[회전 가속]\n기류 최대 스택이 %d 늘어난다."%ItemTuning.PINWHEEL_EXTRA
		&"resonanceCrystal":return "[수정 탄막]\n%d초마다 마법 피해 %d당 수정 탄 1발을 가까운 적에게 쏜다. (탄마다 장착자 마법 피해 %s, 최대 %d발, 투사체 · 타겟팅)"%[int(ItemTuning.CRYSTAL_EVERY),int(ItemTuning.CRYSTAL_PER),p.call(UnitStatTable.ITEM[&"crystal_shot"][3]),ItemTuning.CRYSTAL_MAX]
		&"bladeOrbit":return "[회전 칼날]\n물리 피해 %d당 장착자 주위를 도는 칼날이 1개 생긴다. (최대 %d개) 칼날에 닿은 적은 장착자 물리 피해의 %s만큼 피해를 받는다. (적마다 %s초에 1번, 근접공격 · 소용돌이)"%[int(ItemTuning.ORBIT_PER),ItemTuning.ORBIT_MAX,p.call(UnitStatTable.ITEM[&"orbit_blade"][3]),_num(ItemTuning.ORBIT_COOLDOWN)]
		&"recoilShield":return "[충격 흡수]\n패링에 성공하면 충격 1스택을 얻는다. (최대 %d스택) 충격 %d스택에서 패링하면 충격파를 일으켜 주변 적에게 방어력 ×%d만큼 물리 피해를 주고 넉백시킨다."%[int(ItemTuning.RECOIL_CHARGES),int(ItemTuning.RECOIL_CHARGES),int(ItemTuning.RECOIL_ARMOR)]
		&"chargeSpur":return "[돌격 준비]\n%d초 동안 쉬지 않고 움직이면 다음 기본공격의 피해가 증가한다. (이동속도 %d 초과 1당 1%%, 최대 +%s)"%[int(ItemTuning.SPUR_TIME),int(ItemTuning.SPUR_BASE),p.call(ItemTuning.SPUR_MAX)]
		&"longScope":return "[멀리서 한 방]\n사거리 100당 치명타 피해량 +%s를 얻는다. (최대 +%s)"%[p.call(ItemTuning.SCOPE_CRIT_STEP),p.call(ItemTuning.SCOPE_CRIT_MAX)]
		&"chainDetonator":return "[누적 기폭]\n폭발 공격을 할 때마다 폭발 피해가 %s 증가한다. (최대 %d번, 터닝포인트마다 초기화)"%[p.call(ItemTuning.DETONATE_STEP),int(ItemTuning.DETONATE_MAX)]
		&"bloodContract":return "[피의 값]\n잃은 HP 10%%당 출혈 공격의 피해가 %s 증가한다. (최대 +%s)"%[p.call(ItemTuning.CONTRACT_STEP),p.call(ItemTuning.CONTRACT_MAX)]
		&"shieldLord":return "[철벽 공세]\n전투가 시작되면 방어력 2당 물리 피해 +1을 얻는다."
		&"nebulaCrown":return "[성운]\n궁극기를 쓰면 마법 피해 %d당 별똥별 1개가 적에게 떨어진다. (개당 장착자 마법 피해 %s, 최대 %d개, 빛 · 범위)"%[int(ItemTuning.NEBULA_PER),p.call(UnitStatTable.ITEM[&"nebula_star"][3]),ItemTuning.NEBULA_MAX]
		&"swordSaint":return "[검의 경지]\n패링에 성공하면 경지 1스택을 얻는다. (최대 %d스택, 전투 동안) 경지가 %d스택 쌓일 때마다 패링이 한 단계 강해진다. (1단계: 패링 쿨타임 -%s, 2단계: 패링 반격 피해 %d배, 3단계: 패링 성공 시 검기 발사, 4단계: 패링 성공률 +%s)"%[int(ItemTuning.SAINT_MAX),int(ItemTuning.SAINT_STEP),p.call(ItemTuning.SAINT_COOLDOWN),int(ItemTuning.SAINT_COUNTER),p.call(ItemTuning.SAINT_PARRY)]
		&"windGod":return "[바람 걸음]\n이동속도 %d 초과 10당 회피 +%d를 얻는다. (최대 +%d) 회피할 때마다 %d초간 이동속도 +%s를 얻는다. (최대 %d번)"%[int(ItemTuning.WIND_GOD_BASE),int(ItemTuning.WIND_GOD_STEP),int(ItemTuning.WIND_GOD_MAX),int(ItemTuning.WIND_GOD_TIME),p.call(ItemTuning.WIND_GOD_SPEED),int(ItemTuning.WIND_GOD_STEPS)]
		&"giantFist":return "[체중 실은 주먹]\n기본공격이 장착자 최대 HP의 %s만큼 물리 피해를 더 준다. (보스 · 미니보스 %s)"%[p.call(ItemTuning.FIST_HP),p.call(ItemTuning.FIST_BOSS)]
		&"legionStaff":return "[군단]\n살아 있는 소환수 1마리당 공격력 +%s를 얻는다. (최대 +%s) 소환수가 %d마리 이상이면 소환수 전원이 공격속도 +%s를 얻는다."%[p.call(ItemTuning.LEGION_STEP),p.call(ItemTuning.LEGION_MAX),ItemTuning.LEGION_FULL,p.call(ItemTuning.LEGION_SPEED)]
		&"barrageHeart":return "[탄막]\n공격속도 10%%당 기본공격 투사체가 1발 늘어난다. (최대 +%d발, 추가 발 피해 %s)"%[ItemTuning.BARRAGE_MAX,p.call(ItemTuning.BARRAGE_SHARE)]
		&"growthCrystal":return "[끝없는 성장]\n장착자 레벨 1당 모든 스탯 +%s를 얻는다. (최대 +%s)"%[p.call(ItemTuning.CRYSTAL_GROW_STEP),p.call(ItemTuning.CRYSTAL_GROW_MAX)]
		&"tyrantArmor":return "[불가침]\n받는 피해가 방어력 10당 1씩 줄어든다. (최소 1, 최대 -%d)"%int(ItemTuning.TYRANT_MAX)
		# 태그 아이템: [효과 이름], then the effect on the next line (docs/rules/ITEM_DESIGN_RULES.md).
		&"trackArrow":return "[추적 표식]\n타겟팅 공격에 맞은 적은 %d초간 받는 피해가 %s 증가한다. (쿨타임 %d초)"%[int(ItemTuning.TRACK_MARK_TIME),p.call(ItemTuning.TRACK_MARK_TAKEN),int(ItemTuning.TRACK_MARK_COOLDOWN)]
		&"trackerBrand":return "[놓치지 않는 시선]\n타겟팅 공격은 회피되지 않는다."
		&"spinBlade":return "[칼날 바람]\n소용돌이 공격에 맞은 적에게 출혈 %d를 건다. (적마다 쿨타임 %d초)"%[ItemTuning.BLADE_WIND_BLEED,int(ItemTuning.BLADE_WIND_COOLDOWN)]
		&"packLeash":return "[무리의 결속]\n소환수가 나올 때 %d초간 소환수 최대 HP의 %s만큼 보호막을 부여한다."%[int(ItemTuning.PACK_SHIELD_TIME),p.call(ItemTuning.PACK_SHIELD)]
		&"luckyHorseshoe":return "[행운의 일격]\n행운 10당 치명타 확률 +%s%%p를 얻는다."%_num(ItemTuning.HORSESHOE_CRIT*100)
		&"shadowStep":return "[반격 태세]\n공격을 회피하면 다음 공격의 피해가 %s 증가한다. (쿨타임 %d초)"%[p.call(ItemTuning.SHADOW_STEP_DEALT),int(ItemTuning.SHADOW_STEP_COOLDOWN)]
		&"guardCharm":return "[수호의 가호]\n전투가 시작될 때와 처음 HP %s 아래가 될 때 %d초간 최대 HP의 %s만큼 보호막을 얻는다."%[p.call(ItemTuning.GUARD_CHARM_HP),int(ItemTuning.GUARD_CHARM_TIME),p.call(ItemTuning.GUARD_CHARM_SHIELD)]
		&"brawlerGauntlet":return "[세 번째 주먹]\n근접공격 기본공격 %d번째마다 피해가 %s 증가한다."%[ItemTuning.THIRD_FIST_EVERY,p.call(ItemTuning.THIRD_FIST_DEALT)]
		&"shardMirror":return "[파편 반사]\n보호막이 깨지면 주변 적에게 마법 피해 %d + 대상 최대 HP의 %s를 준다. (쿨타임 %d초)"%[int(ItemTuning.SHARD_DAMAGE),p.call(ItemTuning.SHARD_HP),int(ItemTuning.SHARD_COOLDOWN)]
		&"hawkEye":return "[매의 공격]\n최대 HP가 가장 높은 적에게 주는 피해가 %s 증가한다."%p.call(ItemTuning.HAWK_DEALT)
		&"summonScepter":return "[지휘 신호]\n소환수가 적을 처치하면 궁극기 게이지 %d%%를 회복한다. (쿨타임 %d초)"%[int(ItemTuning.SCEPTER_GAUGE),int(ItemTuning.SCEPTER_COOLDOWN)]
		&"stormCore":return "[폭풍의 잔해]\n소용돌이 공격이 맞힌 자리에 %d초간 폭풍이 남는다. 폭풍은 %s초마다 바람 피해 5 + 주 피해의 10%%를 준다. (쿨타임 %d초)"%[int(ItemTuning.CORE_STORM_TIME),_num(ItemTuning.CORE_STORM_EVERY),int(ItemTuning.CORE_STORM_COOLDOWN)]
		&"bladeTop":return "[휘감는 칼날]\n소용돌이 공격에 맞은 적에게 %d초간 둔화 %s를 건다. (쿨타임 %d초)"%[int(ItemTuning.TOP_SLOW_TIME),p.call(1-ElementEffects.SLOW_MOVE),int(ItemTuning.TOP_COOLDOWN)]
		&"pitchCloak":return "[어둠 속으로]\n처음 HP %s 아래가 되면 %d초간 회피 +%d, 주는 피해 +%s를 얻는다."%[p.call(ItemTuning.PITCH_HP),int(ItemTuning.PITCH_TIME),int(ItemTuning.PITCH_EVASION),p.call(ItemTuning.PITCH_DEALT)]
		&"goldenHorseshoe":return "[행운의 리듬]\n행운 10당 공격속도 +%s를 얻는다."%p.call(ItemTuning.GOLD_SHOE_SPEED)
		&"crystalShield":return "[수정 결계]\n보호막이 있는 동안 받는 피해가 %s 줄어든다. 보호막이 깨지면 %d초간 공격속도 +%s를 얻는다. (쿨타임 %d초)"%[p.call(1-ItemTuning.CRYSTAL_TAKEN),int(ItemTuning.CRYSTAL_TIME),p.call(ItemTuning.CRYSTAL_SPEED),int(ItemTuning.CRYSTAL_COOLDOWN)]
		&"shieldCapacitor":return "[축전]\n%d초마다 %d초간 최대 HP의 %s만큼 보호막을 얻는다. 보호막을 얻으면 궁극기 게이지 %d%%를 회복한다. (쿨타임 %d초)"%[int(ItemTuning.CAPACITOR_EVERY),int(ItemTuning.CAPACITOR_TIME),p.call(ItemTuning.CAPACITOR_SHIELD),int(ItemTuning.CAPACITOR_GAUGE),int(ItemTuning.CAPACITOR_COOLDOWN)]
		&"berserkerChain":return "[끓는 피]\n근접공격이 맞을 때마다 공격속도 +%s를 얻는다. (최대 %d번, 공격 한 번에 1번)"%[p.call(ItemTuning.CHAIN_SPEED),ItemTuning.CHAIN_STACKS]
		&"gasolineCan":return "[인화]\n화상 걸린 적을 처치하면 그 자리가 폭발해 주변 적에게 화염 피해 30과 화상 %d를 준다. (폭발 · 범위) (쿨타임 %d초)"%[ItemTuning.GASOLINE_BURN,int(ItemTuning.GASOLINE_COOLDOWN)]
		&"executionerScope":return "[처형 선고]\n타겟팅 공격이 HP %s 이하인 적을 맞히면 바로 처치하고 궁극기 게이지 %d%%를 회복한다. 엘리트 · 보스에게는 대신 피해가 %s 증가한다."%[p.call(ItemTuning.EXECUTE_HP),int(ItemTuning.EXECUTE_GAUGE),p.call(ItemTuning.EXECUTE_ELITE)]
		&"soulBondRing":return "[끝나지 않는 계약]\n소환수가 죽으면 %d초 뒤 다시 나오고, 주는 피해가 %s 증가한다. (소환수마다 1번)"%[int(ItemTuning.SOUL_BOND_DELAY),p.call(ItemTuning.SOUL_BOND_DEALT)]
		&"tidalTrident":return "[해일]\n소용돌이 공격이 %d번 맞을 때마다 주변 적에게 마법 피해 60 + 마법 피해 100%%를 주고 넉백시킨다. (쿨타임 %d초)"%[ItemTuning.TIDE_HITS,int(ItemTuning.TIDE_COOLDOWN)]
		&"ghostCloak":return "[유령 걸음]\n회피할 때마다 궁극기 게이지 %d%%를 회복하고, 다음 공격은 반드시 치명타가 된다. (쿨타임 %d초)"%[int(ItemTuning.GHOST_GAUGE),int(ItemTuning.GHOST_COOLDOWN)]
		&"sevenClover":return "[행운의 여신]\n치명타 · 회피 · 속성 스택 확률을 2번 굴려 좋은 쪽을 쓴다."
		&"immortalBulwark":return "[불멸]\n%d초마다 최대 HP의 %s만큼 사라지지 않는 보호막을 얻는다. (최대 HP %s까지) 보호막이 있는 동안 기절에 걸리지 않는다."%[int(ItemTuning.BULWARK_EVERY),p.call(ItemTuning.BULWARK_SHIELD),p.call(ItemTuning.BULWARK_CAP)]
		&"warGodArmor":return "[투신]\nHP %s 이하에서는 근접공격 피해가 %s 증가한다. 근접공격 피해의 %s만큼 회복한다. (쿨타임 %d초)"%[p.call(ItemTuning.WAR_GOD_HP),p.call(ItemTuning.WAR_GOD_DEALT),p.call(ItemTuning.WAR_GOD_LEECH),int(ItemTuning.WAR_GOD_COOLDOWN)]
		&"duplicator":return "[복제 탄]\n투사체 기본공격이 맞으면 %s초 뒤 같은 대상을 한 번 더 맞힌다. (피해 %s, 효과 · 태그 · 디버프 그대로)"%[_num(ItemTuning.DUPLICATE_DELAY),p.call(ItemTuning.DUPLICATE_SHARE)]
		&"starCandle":return "[별빛 낙하]\n범위 공격이 적 %d명 이상을 맞히면 그 중심에 별빛이 떨어져 빛 마법 피해 40 + 마법 피해 80%%를 준다. (쿨타임 %d초)"%[ItemTuning.CANDLE_TARGETS,int(ItemTuning.CANDLE_COOLDOWN)]
		&"chainBomb":return "[연쇄 폭발]\n폭발 공격으로 적을 처치하면 그 자리에서 다시 폭발한다. (처치한 공격 피해의 %s)"%p.call(ItemTuning.CHAIN_BOMB_SHARE)
		&"cursedTarget":return "[저주의 과녁]\n모든 공격에 타겟팅 수치가 더해진다. 대신 범위 공격 피해가 %s 줄어든다."%p.call(1-ItemTuning.CURSED_TARGET_AREA)
		&"summonGate":return "[두 번째 문]\n소환할 때 소환수가 1마리 더 나온다. (추가 소환수 능력치 %s)"%p.call(ItemTuning.GATE_SHARE)
		&"voidCore":return "[공허 폭풍]\n적을 처치하면 그 자리에 %d초간 폭풍이 남는다. 폭풍은 %s초마다 어둠 마법 피해 8 + 마법 피해 15%%를 준다. (동시에 최대 %d개)"%[int(ItemTuning.VOID_STORM_TIME),_num(ItemTuning.VOID_STORM_EVERY),ItemTuning.VOID_STORM_MAX]
		&"shadowTwin":return "[그림자 반격]\n공격을 회피하면 그림자가 그 적을 기본공격한다. (피해 %s, 효과 · 태그 그대로) (쿨타임 %d초)"%[p.call(ItemTuning.SHADOW_TWIN_SHARE),int(ItemTuning.SHADOW_TWIN_COOLDOWN)]
		&"fateCoin":return "[운명 역전]\n행운이 회피에는 %d배, 전투 보상 등급에는 %d배로 적용된다."%[int(ItemTuning.FATE_EVASION),int(ItemTuning.FATE_REWARD)]
		&"crystalHeart":return "[수정화]\n받는 치유가 모두 사라지지 않는 보호막이 되고, 그 양이 %s 늘어난다. (최대 HP %s까지)"%[p.call(ItemTuning.CRYSTAL_HEART_SHIELD-1),p.call(ItemTuning.CRYSTAL_HEART_CAP)]
		&"bareOath":return "[분쇄]\n근접공격에 맞은 적에게 %d초간 분쇄 1스택을 건다. (최대 %d스택) 분쇄 1스택당 받는 근접공격 피해가 %s 증가한다. 분쇄 %d스택에서 다음 근접공격은 피해가 %d배가 되고 분쇄가 사라진다."%[int(ItemTuning.CRUSH_TIME),ItemTuning.CRUSH_MAX,p.call(ItemTuning.CRUSH_TAKEN),ItemTuning.CRUSH_MAX,int(ItemTuning.CRUSH_BURST)]
		&"fusionStone":return "[융합]\n가장 높은 속성 수치가 다른 모든 속성에도 적용된다."
		&"shieldConverter":return "[변환]\n얻는 보호막이 %d배가 되고, 보호막이 사라지지 않는다."%int(ItemTuning.CONVERTER_SHIELD)
		&"infiniteMag":return "[과부하 사격]\n궁극기를 쓰면 %d초간 기본공격이 같은 대상을 한 번 더 맞힌다. (피해 %s, 효과 · 태그 그대로)"%[int(ItemTuning.OVERLOAD_TIME),p.call(ItemTuning.OVERLOAD_SHARE)]
		&"luckyCharm":return "[구사일생]\n죽을 피해를 받으면 HP 1로 버티고 %d초간 무적이 된다. (전투당 1번)"%int(ItemTuning.LUCKY_CHARM_INVINCIBLE)
		&"berserkerHelm":return "[광전]\nHP %s 이하일 때 공격속도 +%s를 얻는다."%[p.call(ItemTuning.BERSERK_HP),p.call(ItemTuning.BERSERK_ATTACK_SPEED)]
		&"sniperScope":return "[원거리 저격]\n%d 이상 떨어진 적에게 주는 피해가 %s 증가한다."%[int(ItemTuning.SCOPE_DISTANCE),p.call(ItemTuning.SCOPE_DEALT)]
		&"vampireFang":return "[흡혈]\n준 피해의 %s만큼 회복한다."%p.call(ItemTuning.VAMPIRE_LEECH)
		&"hunterShuriken":return "[사냥 본능]\n적을 처치하면 %d초간 공격속도 +%s를 얻는다."%[int(ItemTuning.HUNTER_TIME),p.call(ItemTuning.HUNTER_ATTACK_SPEED)]
		&"thornArmor":return "[가시]\n근접공격을 받으면 받은 피해의 %s를 되돌려 준다."%p.call(ItemTuning.THORN_REFLECT)
		&"bleedBlade":return "[상처]\n치명타에 맞은 적은 %d초간 상처를 입어 그 피해의 %s를 더 받는다."%[int(ItemTuning.BLEED_TIME),p.call(ItemTuning.BLEED_SHARE)]
		&"lifeChalice":return "[넘치는 생명]\n넘치는 치유는 대상의 보호막이 된다. (최대 HP %s까지)"%p.call(ItemTuning.CHALICE_SHIELD_CAP)
		&"firstStrikeRing":return "[첫 일격]\n%d초마다 다음 기본공격의 피해가 %s 증가한다."%[int(ItemTuning.FIRST_STRIKE_EVERY),p.call(ItemTuning.FIRST_STRIKE)]
		&"guardFeather":return "[수호의 깃]\nHP가 %s 아래로 떨어지면 최대 HP의 %s만큼 보호막을 얻는다. (전투당 1번)"%[p.call(ItemTuning.GUARD_FEATHER_HP),p.call(ItemTuning.GUARD_FEATHER_SHIELD)]
		&"poisonDagger":return "[독 바르기]\n기본공격 시 %s 확률로 맹독 1스택을 건다."%p.call(ItemTuning.POISON_DAGGER_CHANCE)
		&"echoStaff":return "[메아리]\n마법 공격 시 %s 확률로 절반 피해가 한 번 더 들어간다."%p.call(ItemTuning.ECHO_CHANCE)
		&"steelGreatsword":return "[강타]\n기본공격 %d번째마다 %s 피해의 강타를 날리고 넉백시킨다."%[ItemTuning.GREATSWORD_EVERY,p.call(ItemTuning.GREATSWORD_DEALT)]
		&"counterShield":return "[치명 반격]\n패링이나 회피에 성공하면 다음 공격이 반드시 치명타가 된다."
		&"executionScythe":return "[처형]\nHP %s 이하인 적을 공격하면 즉시 처치한다. 엘리트 · 보스에게는 대신 피해가 %s 증가한다."%[p.call(ItemTuning.SCYTHE_HP),p.call(ItemTuning.SCYTHE_ELITE)]
		&"rageHorn":return "[광폭]\n적을 처치하면 HP %s를 회복한다. 저돌적 성향이면 받는 피해 증가가 사라진다."%p.call(ItemTuning.HORN_HEAL)
		&"piercingAwl":return "[관통]\n장착자의 공격은 적 방어의 %s를 무시한다."%p.call(ItemTuning.PIERCE_DEFENSE)
		&"guardChain":return "[수호의 사슬]\n가장 가까운 아군이 받는 피해의 %s를 대신 받고, 그 피해는 절반으로 줄어든다."%p.call(ItemTuning.GUARD_CHAIN_SHARE)
		&"weakEye":return "[약점 노출]\n장착자가 공격한 적은 %d초간 받는 피해가 %s 증가한다. (아군 모두에게 적용)"%[int(ItemTuning.WEAK_TIME),p.call(ItemTuning.WEAK_TAKEN-1)]
		&"elementStone":return "[원소 폭발]\n화상 · 맹독 · 빙결 · 감전 중인 적을 처치하면 폭발해 주변 적에게 피해를 주고 같은 속성 %d스택을 건다."%ItemTuning.STONE_STACKS
		&"swiftCloak":return "[신속]\n받는 투사체 피해가 %s 줄어든다."%p.call(1-ItemTuning.SWIFT_PROJECTILE_TAKEN)
		&"stormCrown":return "[낙뢰]\n궁극기를 쓸 때마다 주변 모든 적에게 낙뢰를 떨어뜨리고 감전 %d스택을 건다."%ItemTuning.STORM_SHOCK
		&"infinityEdge":return "[무한]\n치명타는 적 방어의 %s를 무시한다."%p.call(ItemTuning.PIERCE_DEFENSE)
		&"skyBowstring":return "[꿰뚫는 화살]\n투사체가 적을 %d명까지 꿰뚫고, 꿰뚫을 때마다 피해가 %s 증가한다."%[ItemTuning.BOWSTRING_PIERCE,p.call(ItemTuning.BOWSTRING_STEP)]
		&"eternalArmor":return "[영겁]\n한 번에 최대 HP의 %s가 넘는 피해를 받지 않는다."%p.call(ItemTuning.ETERNAL_CAP)
		&"oblivionVeil":return "[암살]\n전투가 시작될 때와 적을 처치할 때마다 %d초간 은신한다. 은신 중 공격은 피해가 %d배가 된다."%[int(ItemTuning.VEIL_TIME),int(ItemTuning.VEIL_STRIKE)]
		&"elderHeart":return "[거목의 생명력]\n매초 최대 HP의 %s%%를 회복한다."%_num(ItemTuning.ELDER_REGEN*100)
		&"lifeResonance":return "[재생 장벽]\n궁극기를 쓰면 자신과 주변 아군의 HP를 %s 회복하고, %d초간 받는 피해가 %s 줄어든다."%[p.call(ItemTuning.RESONANCE_HEAL),int(ItemTuning.REGEN_TIME),p.call(1-ItemTuning.REGEN_TAKEN)]
		&"warDrum":return "[전쟁의 북]\n출정한 아군 전원이 공격속도 +%s를 얻는다. (전투 시작 후 %d초간은 +%s)"%[p.call(ItemTuning.DRUM_SPEED),int(ItemTuning.DRUM_OPENING_TIME),p.call(ItemTuning.DRUM_OPENING)]
		&"bloodChalice":return "[피의 가호]\n아군 전원이 준 피해의 %s만큼 회복한다. (장착자는 %s)"%[p.call(ItemTuning.BLOOD_LEECH),p.call(ItemTuning.BLOOD_LEECH_SELF)]
		&"frostCrown":return "[원소의 왕]\n장착자의 속성 스택은 확률 없이 항상 걸리고, %d스택 더 붙는다."%ItemTuning.ELEMENT_CROWN_EXTRA
		&"twinMirror":return "[거울 분신]\n전투가 시작되면 분신이 함께 싸운다. (HP · 피해 %s) 분신이 쓰러져도 손실이 없다."%p.call(ItemTuning.MIRROR_HP)
		&"mangoSeed":return "[황금 망고]\n전투가 시작되면 아군 전원에게 최대 HP의 %s만큼 보호막을 부여하고, %d초마다 아군 전원의 HP를 %s 회복한다."%[p.call(ItemTuning.MANGO_SHIELD),int(ItemTuning.MANGO_EVERY),p.call(ItemTuning.MANGO_HEAL)]
		&"cursedCrown":return "[왕의 가호]\n장착자가 살아 있는 동안 아군 전원이 모든 스탯 +%s를 얻는다."%p.call(ItemTuning.KING_AURA)
		&"rewindClock":return "[되감기]\n쓰러질 피해를 받으면 %d초 전의 HP와 위치로 되돌아간다. (전투당 1번)"%int(ItemTuning.REWIND_BACK)
		&"invertedHourglass":return "[끝없는 시간]\n터닝포인트마다 궁극기 게이지가 가득 찬다."
		&"greedPouch":return "[탐욕]\n적을 처치할 때마다 %d G를 얻는다. 가진 골드 %d당 공격력 +%s를 얻는다. (최대 +%s)"%[ItemTuning.GREED_KILL_GOLD,ItemTuning.GREED_PER,p.call(ItemTuning.GREED_STEP),p.call(ItemTuning.GREED_MAX)]
		&"overdriveEngine":return "[폭주]\n전투 중 매초 공격속도 +%s를 얻는다. (최대 +%s)"%[p.call(ItemTuning.OVERDRIVE_STEP),p.call(ItemTuning.OVERDRIVE_MAX)]
		&"gamblerDice":return "[주사위]\n전투가 시작될 때마다 주사위를 굴려 스탯 하나가 +%s~%s 오른다."%[_num(ItemTuning.DICE_MIN*100),p.call(ItemTuning.DICE_MAX)]
		&"commanderScepter":return "[지휘관]\n장착자는 출정 인원에 세지 않는다. (한 명 더 출정)"
		&"mimicMask":return "[흉내]\n궁극기를 쓰면 같은 궁극기가 절반 위력으로 한 번 더 나간다."
		&"soulReaper":return "[영혼 수확]\n전장에서 누군가 쓰러질 때마다 HP %s를 회복하고 최대 HP와 공격력 +%s를 얻는다. (전투 동안)"%[p.call(ItemTuning.SOUL_HEAL),p.call(ItemTuning.SOUL_GROW)]
		&"starShard":return "[유성]\n%d초마다 무작위 적 %d명에게 유성이 떨어져 범위 피해를 준다."%[int(ItemTuning.STAR_EVERY),ItemTuning.STAR_TARGETS]
		# 0.97 빌드 지원 아이템
		&"emberFlint":return "[불씨]\n장착자가 붙인 화상은 피해가 %s 더 크다."%p.call(ItemTuning.EMBER_BURN-1)
		&"fangNecklace":return "[독니]\n맹독 %d스택 이상인 적에게 주는 피해가 %s 증가한다."%[ItemTuning.FANG_POISON_STACKS,p.call(ItemTuning.FANG_DEALT)]
		&"frostOrb":return "[서리]\n빙결 · 동상 중인 적에게 주는 피해가 %s 증가한다."%p.call(ItemTuning.FROST_ORB_DEALT)
		&"lightningRod":return "[피뢰]\n연쇄충격이 %d번 더 튄다. (%d → %d회)"%[ItemTuning.ROD_HOPS,ElementEffects.CHAIN_HOPS,ElementEffects.CHAIN_HOPS+ItemTuning.ROD_HOPS]
		&"tailwindFan":return "[순풍]\n맞아도 기류를 절반만 잃는다."
		&"radiantLamp":return "[광휘]\n빛 피해의 순환 회복량이 2배가 된다. (%s → %s)"%[p.call(ElementEffects.LIGHT_HEAL),p.call(ItemTuning.LAMP_LIGHT_HEAL)]
		&"shadowClaw":return "[그림자]\n장착자가 건 침식이 2배 오래 간다. (%d → %d초)"%[int(ElementEffects.EROSION_TIME),int(ItemTuning.CLAW_EROSION_TIME)]
		&"practiceSword":return "[수련]\n패링에 성공하면 HP %s를 회복한다."%p.call(ItemTuning.PRACTICE_PARRY_HEAL)
		&"wallGlove":return "[벽치기]\n장착자가 밀친 적이 벽이나 유닛에 부딪히면 기절 %s초와 추가 피해를 준다."%_num(ItemTuning.WALL_STUN)
		&"shieldHammer":return "[방패 망치]\n보호막이 있는 동안 공격력 +%s를 얻는다."%p.call(ItemTuning.SHIELD_HAMMER_ATTACK)
		&"victoryCup":return "[승전]\n전투에 이기면 장착자의 HP를 %s 회복한다."%p.call(ItemTuning.CUP_HEAL)
		&"pioneerMap":return "[개척]\n장착자가 살아 있으면 처음 들어가는 방마다 %d G를 얻는다."%ItemTuning.PIONEER_GOLD
		&"reserveBadge":return "[예비대]\n출정하지 않고 쉰 전투마다 다음 출정 때 공격력 +%s를 얻는다. (최대 +%s)"%[p.call(ItemTuning.RESERVE_STEP),p.call(ItemTuning.RESERVE_STEP*ItemTuning.RESERVE_MAX)]
		&"rookieBadge":return "[신참]\n살아서 이기면 장착자가 경험치 +%d를 얻는다."%ItemTuning.ROOKIE_EXP
		&"twinCrossbow":return "[쌍발]\n기본공격 투사체가 한 발 더 나간다. (둘째 발 피해 %s)"%p.call(ItemTuning.TWIN_SHARE)
		&"powderKeg":return "[화약통]\n장착자의 폭발은 범위가 %s 넓어지고, 맞은 적을 밀쳐 낸다."%p.call(ItemTuning.KEG_RADIUS-1)
		&"plagueCenser":return "[역병]\n장착자가 처치한 적의 화상 · 맹독 · 상처가 가까운 적에게 옮겨 간다."
		&"giantSpear":return "[거인 사냥]\n기본공격이 대상 최대 HP의 %s만큼 피해를 더 준다. (엘리트 · 보스 %s)"%[p.call(ItemTuning.SPEAR_HP),p.call(ItemTuning.SPEAR_ELITE_HP)]
		&"duelCape":return "[결투가의 몸놀림]\n회피 확률 +%s를 얻는다. 회피할 때마다 %d초간 공격속도 +%s를 얻는다. (%d번 겹침)"%[p.call(ItemTuning.CAPE_DODGE),int(ItemTuning.CAPE_TIME),p.call(ItemTuning.CAPE_ATTACK_SPEED),ItemTuning.CAPE_STACKS]
		&"chargeHorn":return "[돌격]\n전투가 시작되면 가장 가까운 적에게 돌진하고, 첫 공격이 기절 %d초를 건다."%int(ItemTuning.HORN_STUN)
		&"knightCrest":return "[기사의 도전]\n%d초마다 가까운 적 %d명이 %d초간 장착자만 공격한다."%[int(ItemTuning.CREST_EVERY),ItemTuning.CREST_TARGETS,int(ItemTuning.CREST_TIME)]
		&"ultScore":return "[궁극의 선율]\n장착자가 궁극기를 쓰면 다른 아군 전원이 궁극기 게이지 +%d%%를 얻는다."%int(ItemTuning.SCORE_GAUGE)
		&"spiritLantern":return "[정령]\n작은 정령이 따라다니며 %d초마다 가까운 적에게 장착자 속성의 탄을 쏜다."%int(ItemTuning.SPIRIT_EVERY)
		&"vengeanceMask":return "[복수심]\n아군이 쓰러질 때마다 공격력 · 공격속도 +%s를 얻는다. (전투 동안)"%p.call(ItemTuning.VENGEANCE_STEP)
		&"streakBelt":return "[연승]\n후퇴 · 패배 없이 이길 때마다 공격력 +%s를 얻는다. (최대 +%s) 후퇴하거나 지면 처음부터 다시 쌓는다."%[p.call(ItemTuning.STREAK_STEP),p.call(ItemTuning.STREAK_STEP*ItemTuning.STREAK_MAX)]
		&"tacticianQuill":return "[전술]\n장착자에게 쓴 전략카드는 효과가 %s 더 크다."%p.call(ItemTuning.QUILL_POWER-1)
		&"guardianOath":return "[수호 서약]\n장착자가 쓰러져도 플레이어 HP가 깎이지 않는다."
		&"volcanoHeart":return "[화산]\n화염 스택이 %d까지 쌓이고, 불붙은 적이 쓰러지면 폭발해 주변을 태운다."%ItemTuning.VOLCANO_BURN_MAX
		&"plagueChalice":return "[역병 군주]\n맹독 피해가 2배가 되고, 중독된 적이 쓰러지면 스택이 가까운 적에게 전부 옮겨 간다."
		&"permafrostScepter":return "[영구 동토]\n빙결 스택이 %d만 쌓여도 빙결되고, 빙결된 적은 받는 피해가 %s 증가한다."%[ItemTuning.PERMAFROST_STACKS,p.call(ItemTuning.PERMAFROST_TAKEN-1)]
		&"thunderHammer":return "[뇌신]\n기본공격 %d번째마다 벼락이 떨어져 범위 피해를 주고 감전 %d스택을 건다."%[ItemTuning.THUNDER_EVERY,ItemTuning.THUNDER_SHOCK]
		&"stormWings":return "[폭풍의 날개]\n맞아도 기류를 잃지 않고, 기류 1스택마다 이동속도 +%s를 얻는다."%p.call(ItemTuning.WINGS_MOVE)
		&"dawnSword":return "[여명]\n장착자가 준 모든 피해의 %s만큼 HP가 가장 낮은 아군을 회복한다."%p.call(ItemTuning.DAWN_HEAL)
		&"abyssScythe":return "[심연]\n침식 중인 적에게는 반드시 치명타가 된다."
		&"overlordGauntlet":return "[패왕]\n패링 성공률 +%s를 얻는다. 패링에 성공하면 충격파로 주변 적에게 피해를 주고 넉백시킨다."%p.call(ItemTuning.GAUNTLET_PARRY)
		&"legionBanner":return "[군단의 깃발]\n전투 시작 자리에 깃발을 꽂는다. 깃발 근처 아군은 공격력 +%s, 받는 피해 -%s를 얻는다."%[p.call(ItemTuning.BANNER_ATTACK),p.call(1-ItemTuning.BANNER_TAKEN)]
		&"gunnerSight":return "[대형 포탄]\n기본공격 %d번째마다 대형 포탄을 쏴 범위 폭발을 일으킨다. (피해 %s)"%[ItemTuning.GUNNER_EVERY,p.call(ItemTuning.GUNNER_DEALT)]
		&"victoryGrail":return "[승리의 축배]\n전투에 이기면 출정한 아군 전원의 HP를 %s 회복한다."%p.call(ItemTuning.GRAIL_HEAL)
		&"heroBadge":return "[용사]\n미니보스 · 보스 방에서 모든 스탯 +%s를 얻고, 엘리트 · 보스에게 주는 피해가 %s 증가한다."%[p.call(ItemTuning.HERO_STATS),p.call(ItemTuning.HERO_ELITE_DEALT)]
		&"conquerorCrown":return "[정복]\n층을 정복할 때마다 모든 스탯 +%s를 얻는다. (그 층의 모든 방 완료, 런 동안 유지)"%p.call(ItemTuning.CONQUEROR_STEP)
		&"rainbowStone":return "[일곱 빛깔]\n장착자의 공격에 7속성이 차례로 돌아가며 붙는다."
		&"dragonEgg":return "[새끼 용]\n새끼 용이 따라다니며 불을 뿜고, 전투에 이길 때마다 조금씩 자란다. (최대 %d단계)"%ItemTuning.DRAGON_STAGES
		&"giantRing":return "[거인화]\n몸집이 %s배가 되고, 기본공격이 주변 적까지 함께 때린다."%_num(ItemTuning.GIANT_RING_SCALE)
		&"thiefWatch":return "[시간 정지]\n%d초마다 %d초간 적 전원의 시간을 멈춘다. (보스는 %d초)"%[int(ItemTuning.WATCH_EVERY),int(ItemTuning.WATCH_STOP),int(ItemTuning.WATCH_BOSS_STOP)]
		&"soulLantern":return "[영혼]\n장착자가 살아 있으면 쓰러진 아군이 영혼이 되어 %d초간 더 싸운다."%int(ItemTuning.SOUL_TIME)
		&"goldenGoose":return "[황금알]\n장착자가 살아서 이기면 보상 아이템 선택지가 하나 늘고 %d G를 얻는다."%ItemTuning.GOOSE_GOLD
		&"mirrorShield":return "[반사]\n적 투사체의 절반을 튕겨 쏜 적에게 되돌려 보낸다."
		&"ultScepter":return "[궁극의 지휘]\n장착자가 궁극기를 쓰면 가장 가까운 아군도 게이지 소모 없이 궁극기를 쓴다."
		&"blackHoleOrb":return "[블랙홀]\n%d초마다 적이 가장 많은 곳에 작은 블랙홀이 생겨 %d초간 적을 끌어모은다."%[int(ItemTuning.BLACKHOLE_EVERY),int(ItemTuning.BLACKHOLE_TIME)]
		&"beastHide":return "[야수 변신]\nHP가 절반 아래로 떨어지면 %d초간 야수로 변신한다. 몸집 · 공격속도 · 이동속도 +%s를 얻고, 준 피해의 %s만큼 회복한다. (전투당 1번)"%[int(ItemTuning.BEAST_TIME),p.call(ItemTuning.BEAST_BOOST),p.call(ItemTuning.BEAST_LEECH)]
		&"lonelyKingSword":return "[고독한 왕]\n비어 있는 출정 칸마다 모든 스탯 +%s를 얻는다. (적게 내보낼수록 강해진다)"%p.call(ItemTuning.LONELY_STEP)
		&"mangoRosary":return "[망고 신앙]\n망고 신앙 1마다 모든 스탯 +%s를 얻는다. 전투에 %d번 이길 때마다 신앙이 1 오른다."%[p.call(ItemTuning.ROSARY_STEP),ItemTuning.ROSARY_WINS]
		&"commanderCompass":return "[작전 방해]\n터닝포인트마다 적이 준비한 특수전략 하나를 무작위로 취소한다."
		&"shadowDoll":return "[저주 인형]\n받는 모든 피해의 %s를 공격한 적에게 되돌려 준다."%p.call(ItemTuning.DOLL_REFLECT)
	return ""
## The price of a 대가 item (사냥 허가증 · 배수진의 인장 · 계약의 인장), shown in red apart from the
## effect when the item is won and when it is equipped; "" for every other item.
static func cost_text(kind: StringName) -> String:
	var item: ItemData=get_item(kind);return _cost(item.effect) if item!=null else ""
static func _cost(effect: StringName) -> String:
	match effect:
		&"huntLicense":return "대가: 장착자는 챕터 보스 방에 출정할 수 없다. (미니보스 방은 가능)"
		&"lastStandSeal":return "대가: 장착자가 출정한 전투에서 후퇴하면 장착자가 사망한다."
		&"pactSeal":return "대가: 장착자가 출정할 때마다 %d G를 낸다. 골드가 없으면 스탯 보너스가 꺼진다."%ItemTuning.PACT_GOLD
		&"redGrimoire":return "대가: 장착자는 궁극기를 쓸 수 없다."
		&"cursedBlade":return "대가: 장착자는 전략카드 효과를 받을 수 없다."
		&"shieldConverter":return "대가: 최대 HP -%s%%"%_num((1-ItemTuning.CONVERTER_HP)*100)
		&"cardCollector":return "대가: 장착자는 패시브 전략카드 효과를 받을 수 없다."
		&"bloodThrone":return "대가: 장착자는 회복을 받을 수 없다."
		&"barrageHeart":return "대가: 사거리 -%s%%"%_num(ItemTuning.BARRAGE_RANGE_COST*100)
		&"tyrantArmor":return "대가: 받는 치유 -%s%%"%_num(ItemTuning.TYRANT_HEAL_COST*100)
		&"voidBow":return "대가: 장착자의 HP가 %s%% 이하가 되면 즉시 사망한다."%_num(ItemTuning.VOID_BOW_HP*100)
	return ""
## 15 -> "15", 12.5 -> "12.5".
static func _num(v: float) -> String:
	return str(roundi(v)) if absf(v-roundf(v))<.05 else String.num(v,1)
