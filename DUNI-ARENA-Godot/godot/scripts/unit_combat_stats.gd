class_name UnitCombatStats
extends RefCounted
## Per-spawn calculated stats, never the shared character Resource.
## Base stats: max HP, defense (all damage), physical/magic defense (that kind only), attack %
## (multiplies all damage), physical/magic damage (the stat each damage instance scales with).
var max_hp: float
var attack: float = 1
var defense: float
var physical_defense: float = 0
var magic_defense: float = 0
var physical_damage: float = 0
var magic_damage: float = 0
var speed: float
var scale: float = 1
var crit_damage: float = UnitStatTable.CRIT_DAMAGE
## Special stats: healing received, ultimate damage %, and bonuses per element / damage tag
## (UnitStatTable.ELEMENTS, DAMAGE_TAGS); healing_power is healing given.
var healing_received: float = 1
## 받는 피해 multiplier (붉은 약물).
var damage_taken: float = 1
## 마녀 오두막 약물 the member drank ("green" / "red" -> count), for its status rows.
var potions: Dictionary = {}
var ult_damage: float = 1
## 소환수: its summons' damage and HP scale with these (CharacterCombat.summon_stats).
var summon_damage: float = 1
var summon_hp: float = 1
## 행운: raises the battle's reward grades and gives LUCK_EVASION of itself as 회피.
## 회피: a chance to ignore an attack (UnitStatTable.ignore_chance).
var luck: float = UnitStatTable.BASE_LUCK
var evasion: float = 0
## 정수 스텟: flat points per damage tag, element, &"element" (모든 속성) and &"ultimate"
## (UnitStatTable.flat_factor).
var flat: Dictionary = {}

var healing_power: float = 1
## Star rank of the guild unit (0 for enemies and units outside the guild).
var stars: int = 0
var victory_gold: int = 0
var vigor_totem_count: int = 0
var charge_totem_count: int = 0
var fang_count: int = 0
var opening_awl_count: int = 0
var equipment_attack_without_growth: float = 0
## Item stat lines (see ItemCatalog). physical / magic_power record the items' damage lines (the
## stats grow by them in flat points, finish_items); armor/crit add; ultimate_power is "ultimate
## charge %". element_power is only read by the legacy (full characters off) damage path.
var physical_power: float = 1
var magic_power: float = 1
var element_power: float = 1
var ultimate_power: float = 1
var armor: float = 0
var attack_speed: float = 1
var crit: float = 0
## Summed ability_power of the special items; legacy items count 1 each.
var vigor_totem_power: float = 0
var charge_totem_power: float = 0
var fang_power: float = 0
var awl_power: float = 0
var phoenix_count: int = 0
var hourglass_count: int = 0
var dragon_heart_count: int = 0
## 0.94 items (numbers in ItemTuning, run by ItemEffects).
var range_multiplier: float = 1
## Flat attack range from items (added after range_multiplier).
var range_bonus: float = 0
var duelist: bool = false
var vanguard: bool = false
var elementalist: bool = false
var enchant: bool = false
var overcharge_count: int = 0
var chain_ring: bool = false
var sovereign: bool = false
var immovable: bool = false
var sanctuary: bool = false
## 0.96: "모든 스탯 +N%" summed over the worn items (applied in finish_items).
var all_stats: float = 0
## 0.95 items: effect key -> how many worn, the items themselves and the enemy rank (normal /
## elite / boss; 처형의 낫 treats the last two differently).
var effects: Dictionary = {}
var items: Array = []
var rank: StringName = &"normal"
## A tower enemy's level (-1: not an enemy).
var level: int = -1
## 방어력 관통: share of the target's defense this unit's attacks ignore (tower enemies, by floor).
## Level-up and promotion never raise it.
var defense_pen: float = 0
## 0.97: what an owned item has grown to (effect -> ItemInstance.growth: dragon stage, streak...).
var growth: Dictionary = {}

## Base stats of a character from UnitStatTable, with level-style growth factors.
static func from_table(data: UnitData,hp_factor: float=1,damage_factor: float=1,defense_factor: float=1,speed_factor: float=1) -> UnitCombatStats:
	var stats:=UnitCombatStats.new();var t: int=data.type_id
	# UnitBalance: tier and per-unit corrections on top of the source values (0.75.0).
	hp_factor*=UnitBalance.hp(data);damage_factor*=UnitBalance.damage(data)
	stats.max_hp=data.max_hp*hp_factor;stats.speed=data.move_speed*speed_factor
	stats.physical_damage=UnitStatTable.base_physical(t)*damage_factor;stats.magic_damage=UnitStatTable.base_magic(t)*damage_factor
	stats.defense=UnitStatTable.base_defense(t)*defense_factor
	stats.physical_defense=UnitStatTable.base_physical_defense(t);stats.magic_defense=UnitStatTable.base_magic_defense(t)
	return stats
## 정수 레벨업 (스텟 개편 7단계): every level adds the same integers to every unit, so units with
## big base values (전설) no longer grow the most. 공격력 % does not grow; item slots are unchanged.
const LEVEL_HP: float = 20.0
const LEVEL_DAMAGE: float = 3.0
const LEVEL_DEFENSE: float = 2.5
const LEVEL_RESIST: float = 1.0
const LEVEL_POINTS: float = 1.0
const LEVEL_SPEED: float = 1.0
const LEVEL_ATTACK_SPEED: float = .005
## A unit at `level` (0 = recruited): table values plus the level integers, then times the
## factors (stars, tower enemies), rounded to whole numbers. Every tag, element and 궁극기 gets
## LEVEL_POINTS a level (the unit's own or not).
## With `role`, the unit's 역할 sets the growth instead (UnitRole: guild units).
static func leveled(data: UnitData, level: int, hp_factor: float = 1, damage_factor: float = 1, defense_factor: float = 1, speed_factor: float = 1, role: bool = false) -> UnitCombatStats:
	var stats := from_table(data);var n: float = maxf(0, level);var t: int = data.type_id
	stats.max_hp = floorf((stats.max_hp + (UnitRole.growth(t, &"hp") if role else LEVEL_HP) * n) * hp_factor + .5)
	stats.physical_damage = floorf((stats.physical_damage + (UnitRole.growth(t, &"physical") if role else LEVEL_DAMAGE) * n) * damage_factor + .5)
	stats.magic_damage = floorf((stats.magic_damage + (UnitRole.growth(t, &"magic") if role else LEVEL_DAMAGE) * n) * damage_factor + .5)
	stats.defense = floorf((stats.defense + (UnitRole.growth(t, &"defense") if role else LEVEL_DEFENSE) * n) * defense_factor + .5)
	if role:
		stats.attack += UnitRole.growth(t, &"attack") * n;stats.healing_power += UnitRole.growth(t, &"heal_out") * n
		stats.defense_pen += UnitRole.growth(t, &"pierce") * n
	stats.physical_defense += LEVEL_RESIST * n;stats.magic_defense += LEVEL_RESIST * n
	stats.speed = (stats.speed + LEVEL_SPEED * n) * speed_factor
	stats.attack_speed += (UnitRole.growth(t, &"atk_speed") if role else LEVEL_ATTACK_SPEED) * n
	if n > 0:
		for key in UnitStatTable.ELEMENTS + UnitStatTable.DAMAGE_TAGS + [UnitStatTable.ULTIMATE_STAT]:stats.flat[key] = float(stats.flat.get(key, 0)) + LEVEL_POINTS * n
	return stats
## Gear rules shared by guild members and custom battle entries.
func apply_item(item: ItemData) -> void:
	max_hp*=item.max_hp_multiplier;attack*=item.attack_multiplier;speed*=item.speed_multiplier
	max_hp+=item.hp_bonus;speed+=item.speed_bonus;range_bonus+=item.range_bonus
	healing_power*=item.healing_multiplier;healing_received*=item.healing_multiplier;victory_gold+=item.victory_gold
	vigor_totem_count+=int(item.vigor_totem);charge_totem_count+=int(item.charge_totem)
	fang_count+=int(item.kill_growth);opening_awl_count+=int(item.opening_awl)
	if item.vigor_totem:vigor_totem_power+=item.ability_power
	if item.charge_totem:charge_totem_power+=item.ability_power
	if item.kill_growth:fang_power+=item.ability_power
	if item.opening_awl:awl_power+=item.ability_power
	physical_power+=item.physical_bonus;magic_power+=item.magic_bonus;add_flat(UnitStatTable.ELEMENT_STAT,item.element_bonus)
	ultimate_power+=item.ultimate_bonus;armor+=item.armor_bonus;attack_speed+=item.attack_speed_bonus;crit+=item.crit_bonus
	phoenix_count+=int(item.phoenix);hourglass_count+=int(item.hourglass);dragon_heart_count+=int(item.dragon_heart)
	physical_defense+=item.physical_defense_bonus;magic_defense+=item.magic_defense_bonus
	range_multiplier*=item.range_multiplier;scale*=item.scale_multiplier
	duelist=duelist or item.duelist;vanguard=vanguard or item.vanguard;elementalist=elementalist or item.elementalist
	enchant=enchant or item.enchant;overcharge_count+=int(item.overcharge);chain_ring=chain_ring or item.chain_ring
	sovereign=sovereign or item.sovereign;immovable=immovable or item.immovable;sanctuary=sanctuary or item.sanctuary
	all_stats+=item.all_stats;healing_power*=1+item.heal_power_bonus;healing_received*=1+item.heal_taken_bonus
	evasion+=item.evasion_bonus;luck+=item.luck_bonus;summon_damage+=item.summon_damage_bonus;summon_hp+=item.summon_hp_bonus
	if item.effect!=&"":effects[item.effect]=int(effects.get(item.effect,0))+1
	for tag in item.tag_bonuses:add_flat(tag,float(item.tag_bonuses[tag]))
	add_flat(UnitStatTable.ULTIMATE_STAT,item.ult_damage_bonus);crit_damage+=item.crit_damage_bonus;defense_pen+=item.defense_pen_bonus
	items.append(item)
## A worn item's effect (0.95 items).
func has(effect: StringName) -> bool:return effects.has(effect)
## A former "+X%" damage line as flat points (1% = 1 point).
func add_flat(key: StringName,share: float) -> void:
	if share!=0:flat[key]=float(flat.get(key,0))+roundf(share*100)
## Flat physical / magic damage of a damage line "+X%" (X% of UnitStatTable.REF_DAMAGE).
static func flat_damage_of(share: float) -> float:return roundf(share*UnitStatTable.REF_DAMAGE)
## 빈 액자: an item added for one battle after finish_items (its damage powers scale the damage
## stats right away).
func add_item_live(item: ItemData) -> void:
	apply_item(item)
	physical_damage+=flat_damage_of(item.physical_bonus);magic_damage+=flat_damage_of(item.magic_bonus)
## 강탈 (고블린): takes a worn item off for the rest of a battle, the reverse of add_item_live.
func remove_item_live(item: ItemData) -> void:
	if not item in items:return
	items.erase(item)
	physical_damage-=flat_damage_of(item.physical_bonus);magic_damage-=flat_damage_of(item.magic_bonus)
	max_hp=(max_hp-item.hp_bonus)/maxf(.01,item.max_hp_multiplier);attack/=maxf(.01,item.attack_multiplier)
	speed=(speed-item.speed_bonus)/maxf(.01,item.speed_multiplier);range_bonus-=item.range_bonus
	healing_power/=maxf(.01,item.healing_multiplier*(1+item.heal_power_bonus));healing_received/=maxf(.01,item.healing_multiplier*(1+item.heal_taken_bonus))
	victory_gold-=item.victory_gold;physical_power-=item.physical_bonus;magic_power-=item.magic_bonus;add_flat(UnitStatTable.ELEMENT_STAT,-item.element_bonus)
	ultimate_power-=item.ultimate_bonus;armor-=item.armor_bonus;attack_speed-=item.attack_speed_bonus;crit-=item.crit_bonus
	physical_defense-=item.physical_defense_bonus;magic_defense-=item.magic_defense_bonus
	range_multiplier/=maxf(.01,item.range_multiplier);scale/=maxf(.01,item.scale_multiplier)
	evasion-=item.evasion_bonus;luck-=item.luck_bonus;summon_damage-=item.summon_damage_bonus;summon_hp-=item.summon_hp_bonus
	if item.effect!=&"" and effects.has(item.effect):
		effects[item.effect]=int(effects[item.effect])-1
		if int(effects[item.effect])<=0:effects.erase(item.effect)
	for tag in item.tag_bonuses:add_flat(tag,-float(item.tag_bonuses[tag]))
	add_flat(UnitStatTable.ULTIMATE_STAT,-item.ult_damage_bonus);crit_damage-=item.crit_damage_bonus;defense_pen-=item.defense_pen_bonus
## Item damage lines add flat physical / magic damage; call once after all items.
## "모든 스탯 +N%" (왕의 왕관, 쌍둥이의 거울, 행운의 주사위) then raises every stat.
func finish_items() -> void:
	physical_damage+=flat_damage_of(physical_power-1);magic_damage+=flat_damage_of(magic_power-1)
	if all_stats>0:scale_all(1+all_stats)
## Max HP, damage, defenses and speeds times k.
func scale_all(k: float) -> void:
	max_hp*=k;physical_damage*=k;magic_damage*=k;defense*=k;physical_defense*=k;magic_defense*=k;speed*=k;attack_speed*=k
## A separate copy (도박사의 주사위 changes its numbers for one battle only).
func copy() -> UnitCombatStats:
	var out:=UnitCombatStats.new()
	for p in get_property_list():
		if p.usage&PROPERTY_USAGE_SCRIPT_VARIABLE:
			var v=get(p.name);out.set(p.name,v.duplicate(true) if v is Dictionary or v is Array else v)
	return out
## Attack growth per kill (0.99.69 nerf: 1.5% -> 0.8%), stronger on the combined item.
const FANG_RATE: float = .008
func fang_rate() -> float:
	return FANG_RATE*fang_power/fang_count if fang_count>0 else FANG_RATE
