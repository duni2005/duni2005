class_name DeploymentRules
extends RefCounted
## Tower rules, not custom mode's 24-unit limit. No UI strings or state writes.
enum Code { OK, UNKNOWN_MEMBER, DEAD_MEMBER, ALREADY_DEPLOYED, NOT_DEPLOYED, OUTSIDE_DEPLOYMENT_ZONE, TOO_CLOSE, INVALID_POSITION, INVALID_TEAM, EMPTY_DEPLOYMENT, INVALID_ENEMY, SORTIE_FULL, BOSS_LOCKED, TOWER_LOCKED }
const MIN_POSITION := Vector2(40, 40)
const MAX_POSITION := Vector2(380, 760)
## MIGRATION_NOTE: fixed center distance ignores character body size.
const MIN_DISTANCE: float = 58.0

static func position_error(point: Vector2, entries: Array[DeploymentEntry], blockers: Array[Vector2], ignore_member_id: String = "") -> Code:
	if not point.is_finite():
		return Code.INVALID_POSITION
	if point.x < MIN_POSITION.x or point.x > MAX_POSITION.x or point.y < MIN_POSITION.y or point.y > MAX_POSITION.y:
		return Code.OUTSIDE_DEPLOYMENT_ZONE
	for entry in entries:
		if entry.member_id != ignore_member_id and entry.position.distance_to(point) < MIN_DISTANCE:
			return Code.TOO_CLOSE
	for enemy_position in blockers:
		if not enemy_position.is_finite():
			return Code.INVALID_POSITION
		if enemy_position.distance_to(point) < MIN_DISTANCE:
			return Code.TOO_CLOSE
	return Code.OK

## `limit`: the sortie limit of this battle (좁은 방); -1 is the guild's own.
static func validate(guild: GuildManager, entry: DeploymentEntry, entries: Array[DeploymentEntry], blockers: Array[Vector2], moving: bool = false, limit: int = -1) -> Code:
	if guild == null or entry == null:
		return Code.UNKNOWN_MEMBER
	var member: GuildMemberState = guild.get_member(entry.member_id)
	if member == null:
		return Code.UNKNOWN_MEMBER
	if not member.is_alive():
		return Code.DEAD_MEMBER
	if entry.team != 0:
		return Code.INVALID_TEAM
	var exists: bool = false
	for other in entries:
		if other.member_id == entry.member_id:
			exists = true
	if exists and not moving:
		return Code.ALREADY_DEPLOYED
	if moving and not exists:
		return Code.NOT_DEPLOYED
	# 사냥 허가증: its bearer cannot go into a chapter boss room.
	if not moving and boss_locked(guild, member):
		return Code.BOSS_LOCKED
	# 감시탑: only as many as the 감시자 step of the other placed units allows.
	if not moving and GuildManager.is_tower(member) and towers(guild, entries) >= SynergyCatalog.tower_count(SynergyCatalog.watcher_step(guild, entries)):
		return Code.TOWER_LOCKED
	# 지휘관의 홀: its bearer goes out without taking a sortie place.
	if not moving and places(guild, member) > 0 and counted(guild, entries) + places(guild, member) > (limit if limit >= 0 else GrowthRules.sortie_limit(guild.state)):
		return Code.SORTIE_FULL
	return position_error(entry.position, entries, blockers, entry.member_id if moving else "")

## 사냥 허가증: the member wears one and the selected tower room is a chapter boss room.
static func boss_locked(guild: GuildManager, member: GuildMemberState) -> bool:
	if guild == null or member == null or guild.state.tower == null or guild.state.tower.map == null:
		return false
	var room: RoomState = guild.state.tower.map.get_room(guild.state.tower.selected_room_id)
	return room != null and room.room_type == RoomType.BOSS and guild.member_stats(member).has(&"huntLicense")

## Sortie places one member takes: none with 지휘관의 홀 or for a 감시탑, two for 태초의 고래, else one.
static func places(guild: GuildManager, member: GuildMemberState) -> int:
	if member == null:return 1
	if GuildManager.is_tower(member):return 0
	if ItemEffects.sortie_free(guild.member_stats(member)):return 0
	return 2 if member.unit_type_id == CharacterCatalog.PRIMAL_WHALE else 1
## Sortie places the deployed units take.
static func counted(guild: GuildManager, entries: Array) -> int:
	var n: int = 0
	for e in entries:n += places(guild, guild.get_member(e.member_id))
	return n

static func validate_all(guild: GuildManager, entries: Array[DeploymentEntry], blockers: Array[Vector2], limit: int = -1) -> Code:
	if entries.is_empty():
		return Code.EMPTY_DEPLOYMENT
	var checked: Array[DeploymentEntry] = []
	# 감시탑 are checked last: they need the 감시자 units placed before them.
	var ordered: Array[DeploymentEntry] = []
	ordered.assign(entries.filter(func(e):return not GuildManager.is_tower(guild.get_member(e.member_id))) + entries.filter(func(e):return GuildManager.is_tower(guild.get_member(e.member_id))))
	for entry in ordered:
		var error: Code = validate(guild, entry, checked, blockers, false, limit)
		if error != Code.OK:
			return error
		checked.append(entry)
	return Code.OK
## 감시탑 placed among `entries`.
static func towers(guild: GuildManager, entries: Array) -> int:
	return entries.filter(func(e):return GuildManager.is_tower(guild.get_member(e.member_id))).size()

