class_name ItemFit
extends RefCounted
## 아이템 가이드: how well an item's stat lines suit a unit, shown on the unit cards while an
## item is dragged (GuildManagementPanel).
## Each stat line the item raises is judged for the unit: PERFECT (매우 적합), FIT (적합: the unit
## gets something from it) or BAD (부적합: the unit never uses it). Lowered stats (an item's cost)
## and named effects are not judged.
## The item's verdict:
## - 매우 좋음: no BAD line, two or more PERFECT
## - 좋음: no BAD line, one PERFECT
## - 적당함: at least one FIT or PERFECT line (BAD lines allowed)
## - 나쁨: only BAD lines
## Items without a judged stat line (pure effects, consumables) show no verdict.

enum Line {BAD, FIT, PERFECT}
enum {NONE = -1, POOR, OKAY, GOOD, GREAT}
const NAMES = {POOR: "나쁨", OKAY: "적당함", GOOD: "좋음", GREAT: "매우 좋음!"}
const COLORS = {POOR: Color("ff6b6b"), OKAY: Color("eef1fa"), GOOD: Color("6fb6ff"), GREAT: Color("5fe08a")}
## Units whose skills use move speed (팽이, 스키 마스터, 폭풍의 기사) and luck (가위바위보 마스터, 바운티 헌터).
const SPEED_UNITS = [43, 51, 70]
const LUCK_UNITS = [8, 44]
## Units that turn healing they take into power (저주받은 자): healing-taken lines are very fit.
const HEAL_TAKEN_UNITS = [67]
## Summoners -> their summon (CharacterCombat.summon_stats): 소환수 lines are very fit, and the
## summon's damage kinds count as theirs (summons hit with the summoner's 물리 / 마법 피해).
const SUMMONERS = {57: CharacterCatalog.MANA_ROAR, 61: CharacterCatalog.DOOM_LEGION, 72: CharacterCatalog.HOUND,
	79: CharacterCatalog.MANA_FAMILIAR, 93: CharacterCatalog.SHEEP_SPIRIT, 102: CharacterCatalog.NIGHTMARE_FIEND}
## Non-support units whose skills heal (주는 치유량 helps them): 성기사 is a main healer (very fit),
## the rest heal on the side (fit).
const MAIN_HEALERS = [16]
const SIDE_HEALERS = [8, 12, 21, 24, 28, 60, 67, 68, 89, 91, 95]
## Item field -> the UnitRole stat it raises (a role that lists it takes it as PERFECT).
const ROLE_STAT = {"max_hp_multiplier": &"hp", "hp_bonus": &"hp", "attack_multiplier": &"attack", "armor_bonus": &"defense",
	"physical_defense_bonus": &"defense", "magic_defense_bonus": &"defense", "defense_pen_bonus": &"pierce", "attack_speed_bonus": &"atk_speed"}
const TANK_FIELDS = ["max_hp_multiplier", "hp_bonus", "armor_bonus", "physical_defense_bonus", "magic_defense_bonus"]

## The unit's damage: kinds (physical / magic) and tags (damage tags and elements), from its own
## skills (not the shared 초월 slash).
static func profile(type_id: int) -> Dictionary:
	var kinds: Dictionary = {};var tags: Dictionary = {};var ult_damage: bool = false
	for sp in UnitStatTable.instances(type_id):
		if sp.skill == &"transcend":continue
		kinds[sp.kind] = true
		for tag in sp.tags:tags[tag] = true
		if sp.skill == &"ultimate" and (sp.base > 0 or sp.ratio > 0):ult_damage = true
	if SUMMONERS.has(type_id):
		tags[&"summon"] = true
		for sp in UnitStatTable.instances(SUMMONERS[type_id]):
			if sp.skill != &"transcend":kinds[sp.kind] = true
	return {"kinds": kinds, "tags": tags, "ult": ult_damage}

## Every raised stat line of `item` with its judgment for the unit: [[field, Line], ...].
static func lines(item: ItemData, type_id: int) -> Array:
	var out: Array = [];var p: Dictionary = profile(type_id)
	var role: StringName = UnitRole.of(type_id);var steps: Dictionary = UnitRole.ROLES[role][3]
	var tank: bool = role in [&"physical_tank", &"magic_tank"];var support: bool = role == &"support"
	var element: bool = UnitStatTable.ELEMENTS.any(func(e):return p.tags.has(e))
	for field in ItemCatalog.BONUS_FIELDS + ItemCatalog.MULTIPLIER_FIELDS:
		var value: float = float(item.get(field))
		if field in ItemCatalog.MULTIPLIER_FIELDS:value -= 1
		if value <= 0:continue
		var line: int = Line.FIT
		match field:
			"physical_bonus":line = Line.PERFECT if p.kinds.has(&"physical") else Line.BAD
			"magic_bonus":line = Line.PERFECT if p.kinds.has(&"magic") else Line.BAD
			"element_bonus":line = Line.PERFECT if element else Line.BAD
			"all_stats":line = Line.PERFECT
			# 야생 units hand the 신수 a share of theirs (SynergyCatalog.BEAST_SUMMON_SHARE).
			"summon_damage_bonus", "summon_hp_bonus":line = Line.PERFECT if p.tags.has(&"summon") else Line.FIT if SynergyCatalog.WILD in SynergyCatalog.of(type_id) else Line.BAD
			"heal_power_bonus":line = Line.PERFECT if support or type_id in MAIN_HEALERS else Line.FIT if type_id in SIDE_HEALERS else Line.BAD
			"healing_multiplier":line = Line.PERFECT if support or type_id in MAIN_HEALERS or type_id in HEAL_TAKEN_UNITS else Line.FIT
			"heal_taken_bonus":line = Line.PERFECT if type_id in HEAL_TAKEN_UNITS else Line.FIT
			"speed_multiplier", "speed_bonus":line = Line.PERFECT if type_id in SPEED_UNITS else Line.FIT
			"luck_bonus":line = Line.PERFECT if type_id in LUCK_UNITS else Line.FIT
			_:
				if field in TANK_FIELDS and tank:line = Line.PERFECT
				elif ROLE_STAT.has(field) and steps.has(ROLE_STAT[field]):line = Line.PERFECT
		out.append([field, line])
	for tag in item.tag_bonuses:
		if float(item.tag_bonuses[tag]) > 0:out.append(["tag:" + String(tag), Line.PERFECT if p.tags.has(tag) else Line.BAD])
	if item.ult_damage_bonus > 0:out.append(["ult_damage_bonus", Line.PERFECT if p.ult else Line.BAD])
	return out

## The item's verdict for the unit (NONE when no stat line is judged).
static func judge(item: ItemData, type_id: int) -> int:
	if item == null or item.consumable:return NONE
	var judged: Array = lines(item, type_id)
	if judged.is_empty():return NONE
	var perfect: int = judged.filter(func(l):return l[1] == Line.PERFECT).size()
	var bad: int = judged.filter(func(l):return l[1] == Line.BAD).size()
	if bad == 0 and perfect >= 2:return GREAT
	if bad == 0 and perfect >= 1:return GOOD
	if bad < judged.size():return OKAY
	return POOR

## The verdict pill laid over a unit card's lower edge while an item is dragged.
class Badge extends Control:
	var verdict: int
	func _init(value: int) -> void:
		verdict = value;name = "ItemFit";mouse_filter = Control.MOUSE_FILTER_IGNORE;set_anchors_preset(Control.PRESET_FULL_RECT);z_index = 2
	func _draw() -> void:
		var text: String = ItemFit.NAMES[verdict];var col: Color = ItemFit.COLORS[verdict];var font: Font = ArenaUI.heading_font()
		var fs: int = 13 if size.x >= 90 else 11;var w: float = minf(size.x - 4, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 14);var h: float = fs + 9
		var r := Rect2(Vector2((size.x - w) * .5, size.y - h - 4), Vector2(w, h))
		var box: StyleBoxFlat = ArenaUI.box(Color("0b1020", .92), col);box.set_corner_radius_all(int(h * .5));box.set_border_width_all(2)
		draw_rect(Rect2(Vector2.ZERO, size), Color(col, .12))
		draw_style_box(box, r)
		draw_string(font, Vector2(r.position.x + (w - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) * .5, r.position.y + h * .5 + fs * .36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
