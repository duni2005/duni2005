class_name SynergyCatalog
extends RefCounted
## 시너지: each unit has 1~3 (usually 2, rarely 3). Only the units that go into a battle count, and
## only for that battle: a synergy counts the different unit types on the player's side that have
## it; at each step (STEPS) it lights up and gives its effect to those units. Enemies do not use
## synergies.
## For now every unit has the one placeholder synergy 임시 (TEMP); UNITS gives a unit its own list
## once the real synergies are made.

const TEMP: StringName = &"temp"
## Key → name, colour, glyph (drawn in the hexagon), steps (unit counts), the attack bonus at each
## step and a one-line description.
const DEFS = {
	TEMP: {"name": "임시", "color": Color("8fd3ff"), "glyph": "임", "steps": [2, 4, 6], "attack": [.05, .10, .15], "text": "임시 시너지입니다. 출전한 임시 유닛 종류 수에 따라 임시 유닛의 공격력이 오릅니다."},
}
## Unit type → its synergies (1~3). A type not listed has [TEMP].
const UNITS = {}

static func of(type_id: int) -> Array:
	if CharacterCatalog.BOSS_TYPES.has(type_id):return []
	return UNITS.get(type_id, [TEMP])
static func name_of(key: StringName) -> String:return DEFS[key].name if DEFS.has(key) else String(key)
static func color_of(key: StringName) -> Color:return DEFS[key].color if DEFS.has(key) else Color.WHITE
static func steps(key: StringName) -> Array:return DEFS[key].steps if DEFS.has(key) else []

## Synergy → how many different unit types among `types` have it.
static func counts(types: Array) -> Dictionary:
	var out: Dictionary = {};var seen: Dictionary = {}
	for type in types:
		if seen.has(type):continue
		seen[type] = true
		for key in of(int(type)):out[key] = int(out.get(key, 0)) + 1
	return out
## Steps reached with `count` units (0: not active).
static func tier(key: StringName, count: int) -> int:
	var reached: int = 0
	for need in steps(key):
		if count >= int(need):reached += 1
	return reached
## Every synergy among `types`: [{key, count, tier}], active ones first, then by count.
static func summary(types: Array) -> Array:
	var rows: Array = []
	var c: Dictionary = counts(types)
	for key in c:rows.append({"key": key, "count": int(c[key]), "tier": tier(key, int(c[key]))})
	rows.sort_custom(func(a, b):return [-int(a.tier > 0), -a.count, String(a.key)] < [-int(b.tier > 0), -b.count, String(b.key)])
	return rows
## Attack bonus (a share, .05 = +5%) at step `step` (1-based).
static func attack_bonus(key: StringName, step: int) -> float:
	if step <= 0 or not DEFS.has(key):return 0
	return float(DEFS[key].attack[mini(step, DEFS[key].attack.size()) - 1])
## "공격력 +5%" for a step.
static func step_text(key: StringName, step: int) -> String:return "공격력 +%d%%" % roundi(attack_bonus(key, step) * 100)

## Battle start: the player's units (guild members) get their active synergies. The effect stays
## for this battle only (BattleUnit.synergies is never saved).
static func apply(battle) -> void:
	var team_units: Dictionary = {}
	for u in battle.units:
		if u.alive and not u.source_member_id.is_empty():
			if not team_units.has(u.team):team_units[u.team] = []
			team_units[u.team].append(u)
	for team in team_units:
		var units: Array = team_units[team]
		var rows: Array = summary(units.map(func(u):return u.data.type_id))
		battle.synergies[team] = rows
		for row in rows:
			if row.tier <= 0:continue
			var actors: Array = []
			for u in units:
				if row.key in of(u.data.type_id):u.synergies[row.key] = row.tier;actors.append(u.actor_id())
			battle.emit_combat_event(&"synergy", units[0].position, {"key": row.key, "tier": row.tier, "count": row.count, "team": team, "actors": actors})
## Attack % from the unit's active synergies.
static func attack_factor(unit) -> float:
	var factor: float = 1
	for key in unit.synergies:factor *= 1 + attack_bonus(key, int(unit.synergies[key]))
	return factor

## The synergy's hexagon emblem: filled in its colour when `lit`, an outline when not.
static func draw_badge(canvas: CanvasItem, center: Vector2, radius: float, key: StringName, lit: bool = true, font_size: int = -1) -> void:
	var col: Color = color_of(key);var points := PackedVector2Array()
	for i in range(6):points.append(center + Vector2.from_angle(PI / 6 + i * TAU / 6) * radius)
	var inner := PackedVector2Array()
	for p in points:inner.append(center + (p - center) * .78)
	canvas.draw_colored_polygon(points, Color("0d1322") if not lit else col.darkened(.55))
	canvas.draw_colored_polygon(inner, Color(col, .18) if not lit else col.darkened(.15))
	var ring := points.duplicate();ring.append(points[0])
	canvas.draw_polyline(ring, Color(col, .45) if not lit else col.lightened(.35), maxf(1.2, radius * .1), true)
	var glyph: String = DEFS[key].glyph if DEFS.has(key) else "?"
	var fs: int = font_size if font_size > 0 else int(radius * .95)
	var font: Font = ArenaUI.heading_font()
	var w: float = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	canvas.draw_string(font, center + Vector2(-w * .5, fs * .36), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("0b1020") if lit else Color(col, .7))
