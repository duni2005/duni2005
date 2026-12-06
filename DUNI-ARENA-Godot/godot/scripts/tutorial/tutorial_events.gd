class_name TutorialEvents
extends RefCounted
## Event bus the game reports to and the tutorial listens on. Sending costs nothing when no tutorial
## is listening, so the game sends its events in every mode.
##   room_entered        {room_id}
##   unit_info_opened    {unit_type, side: "ally" | "enemy"}
##   unit_info_closed    {}
##   unit_placed         {count}  (allies on the field after the placement)
##   placement_rejected  {reason}  (deploy_limit, too_close, outside_zone, ...)
##   turning_point_entered {} · battle_resumed {}
##   unit_selected       {unit_id, unit_type, side}  (turning point: chip or field)
##   card_used           {card_id (kind), target_id, target_type}
##   enemy_strategy_inspected {enemy_id} · enemy_strategy_canceled {enemy_id}
##   stance_changed      {unit_id, unit_type, stance}
signal fired(event: String, data: Dictionary)
static var bus := TutorialEvents.new()
## A running tutorial's say over an action before the game takes it (a card on the wrong unit).
static var gate: Callable
static func allows(event: String, data: Dictionary) -> bool:
	return not gate.is_valid() or bool(gate.call(event, data))
static func emit(event: String, data: Dictionary = {}) -> void:
	if bus.fired.get_connections().size() > 0:bus.fired.emit(event, data)
