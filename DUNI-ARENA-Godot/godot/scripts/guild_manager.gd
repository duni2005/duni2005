class_name GuildManager
extends RefCounted
## Registry operations, not recruitment/economy UI. Identity is run-owned, not Node ID.

const WARRIOR: UnitData = preload("res://data/warrior.tres")
const ARCHER: UnitData = preload("res://data/archer.tres")

var state: RunState
var definitions: Dictionary = {} # immutable type_id -> UnitData

func _init(run_state: RunState = null) -> void:
	state = run_state if run_state != null else RunState.new()
	definitions = CharacterCatalog.all()

func definition(type_id: int) -> UnitData:
	return definitions.get(type_id)

func create_member(type_id: int) -> GuildMemberState:
	var data: UnitData = definition(type_id)
	if data == null:
		return null
	var member := GuildMemberState.new()
	while state.guild_members.has("member_%06d" % state.next_member_number):
		state.next_member_number += 1
	member.member_id = "member_%06d" % state.next_member_number
	member.unit_type_id = type_id
	member.current_hp = data.max_hp
	if not register_member(member):
		return null
	state.next_member_number += 1
	# A recruit joins at full health by its real maximum (stat table, run items), not the raw data value.
	member.current_hp = member_max_hp(member)
	return member

## Keeps every member's HP within its current maximum (gear, levels and run items move it).
func clamp_member_hp() -> void:
	for member in all_members():
		member.current_hp = clampf(member.current_hp, 0, member_max_hp(member))

## 감시탑: one that fell comes back at full HP once the battle is over.
func revive_towers() -> void:
	for member in all_members():
		if is_tower(member) and member.current_hp <= 0:member.current_hp = member_max_hp(member)

func register_member(member: GuildMemberState) -> bool:
	if member == null or state.guild_members.has(member.member_id):
		return false
	if not UnitStateCodec.valid_member(member, definition(member.unit_type_id)):
		return false
	state.guild_members[member.member_id] = member
	return true

func get_member(member_id: String) -> GuildMemberState:
	return state.guild_members.get(member_id)

func all_members() -> Array[GuildMemberState]:
	var members: Array[GuildMemberState] = []
	for member in state.guild_members.values():
		members.append(member)
	return members

func living_members() -> Array[GuildMemberState]:
	var members: Array[GuildMemberState] = []
	for member in all_members():
		if member.is_alive():
			members.append(member)
	return members

func member_stats(member: GuildMemberState) -> UnitCombatStats:
	return GuildMemberCombatStats.assemble(definition(member.unit_type_id),member,InventoryService.new(state))
func member_max_hp(member: GuildMemberState) -> float:
	return member_stats(member).max_hp if state.tower!=null else definition(member.unit_type_id).max_hp
## 감시탑 (감시자 synergy) do not take a guild place.
static func is_tower(member: GuildMemberState) -> bool:return member != null and member.unit_type_id in CharacterCatalog.TOWER_TYPES
func roster_count() -> int:return all_members().filter(func(m):return not is_tower(m)).size()

