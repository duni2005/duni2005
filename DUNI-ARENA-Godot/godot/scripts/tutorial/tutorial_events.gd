class_name TutorialEvents
extends RefCounted
## Event bus the game reports to and the tutorial listens on. Sending costs nothing when no tutorial
## is listening, so the game sends its events in every mode.
##   room_entered        {room_id}
##   unit_info_opened    {unit_type, side: "ally" | "enemy"}
##   unit_info_closed    {}
##   unit_placed         {count}  (allies on the field after the placement)
##   placement_rejected  {reason}  (deploy_limit, too_close, outside_zone, ...)
signal fired(event: String, data: Dictionary)
static var bus := TutorialEvents.new()
static func emit(event: String, data: Dictionary = {}) -> void:
	if bus.fired.get_connections().size() > 0:bus.fired.emit(event, data)
