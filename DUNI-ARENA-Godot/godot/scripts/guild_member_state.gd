class_name GuildMemberState
extends RefCounted
## One recruited member. No Node, UI, target or battle-instance references.
## Identity and growth metadata survive; growth effects are outside Phase 2.

const MAX_ENERGY: int = 5
const MAX_GAUGE: float = 100.0
## The energy (기력) system was removed; the field only keeps old saves loading.

var member_id: String = "":
	set(value):
		# Assigned once, including future reconstruction from stored pure data.
		if member_id.is_empty():
			member_id = value
var unit_type_id: int
## Experience gained since Lv.0; the level is derived from it.
var total_exp: int = 0:
	set(value):
		total_exp = maxi(GrowthRules.exp_for_level(GrowthRules.MIN_LEVEL), value)
## Setting a level directly drops any progress inside it.
var level: int:
	get: return GrowthRules.level_for_exp(total_exp)
	set(value): total_exp = GrowthRules.exp_for_level(maxi(0, value))
var stars: int = 0
## Experience gained, stopped at the level cap (GrowthRules.BASE_LEVEL_CAP without a star).
func add_exp(amount: int) -> void:
	total_exp = maxi(total_exp, mini(total_exp + amount, GrowthRules.exp_cap(stars)))
var current_hp: float
var energy: int = MAX_ENERGY:
	set(value):
		energy = clampi(value, 0, MAX_ENERGY)
var ultimate_gauge: float = 0.0:
	set(value):
		ultimate_gauge = clampf(value, 0.0, MAX_GAUGE)
var transcendence_gauge: float = 0.0:
	set(value):
		transcendence_gauge = clampf(value, 0.0, MAX_GAUGE)
var stance: StringName = CombatStance.NORMAL:
	set(value):
		stance = CombatStance.normalize(value)
var character_specific_state: Dictionary = {}:
	set(value):
		character_specific_state = value.duplicate(true)

func is_alive() -> bool:
	return is_finite(current_hp) and current_hp > 0.0

var fang_kills: int = 0 # web fangKills, permanent run-local equipment growth
## Permanent marks from events, kept through 승급: 마녀 오두막 약물 ("green" / "red") and
## 제단의 저주 ("altarCurse"), key -> count.
var potions: Dictionary = {}
