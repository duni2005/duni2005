class_name TutorialManager
extends Node
## Runs a tutorial scenario (data/tutorial/<id>.json) over the normal tower screens: one step at a
## time, listening to TutorialEvents, steering TutorialOverlay. Progress is saved at checkpoint
## steps (user://tutorial.json) and a restart resumes from the last one: the steps before it are
## replayed in short (the room entered, the UI hidden or locked) so the screen matches.
## Step types:
##   dialogue   {speaker?, text, highlight?, allow?, until?}  tap to advance (or wait for `until`)
##   point      {target, until, preview?}  preview (input blocked), then dim + hole + pointer;
##              only the target takes input until the event
##   goal       {text, goal, event, value?, wait?, allow?}  goal window counting `event`
##              (`value`: the event field holding the count, else +1 per event)
##   wait_event {until, highlight?, allow?}
##   ui_config  {hide?, show?, lock?, unlock?, goal?: "close"|"keep"}
##   delay      {seconds}  blocks input
## Any step: "checkpoint": true saves progress when the step starts.
## `until`: {"event": name, field: value...}; every listed field must match the event's data.
## Debug: start at a step with the user argument --tutorial-step=N (or DEBUG_START_STEP), skip the
## scenario to its end with --tutorial-skip (or DEBUG_SKIP).
const SAVE_PATH := "user://tutorial.json"
const SPEAKERS_PATH := "res://data/tutorial/speakers.json"
const DEBUG_START_STEP: int = -1
const DEBUG_SKIP: bool = false
const PREVIEW_SECONDS: float = 1.0
var scenario: Dictionary = {}
var steps: Array = []
var speakers: Dictionary = {}
var tower_screen: Node
var overlay: TutorialOverlay
var index: int = -1
var start_at: int = 0
var step: Dictionary = {}
var phase: String = "" # preview, act, delay, goal_done, end
var timer: float = 0
var hidden: Array = []
var locked: Array = []
var goal_step: Dictionary = {}

static func read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))
static func load_scenario(id: String) -> Dictionary:
	var data = read_json("res://data/tutorial/%s.json" % id)
	return data if data is Dictionary else {}

func _init() -> void:process_priority = 100 # after the screens, so hidden UI stays hidden

func _ready() -> void:
	steps = scenario.get("steps", [])
	var s = read_json(SPEAKERS_PATH);speakers = s if s is Dictionary else {}
	overlay = TutorialOverlay.new();add_child(overlay)
	overlay.dialogue.advanced.connect(_dialogue_tapped);overlay.goal.completed_shown.connect(_goal_shown)
	TutorialEvents.bus.fired.connect(_on_event)
	start_at = _start_step()
	_replay(start_at)
	if _debug_skip():start_at = steps.size()

## Runs the first step: called once the screen is shown (after the loading cover lifts).
func begin() -> void:
	if index < 0:_go(start_at)

func _exit_tree() -> void:
	if TutorialEvents.bus.fired.is_connected(_on_event):TutorialEvents.bus.fired.disconnect(_on_event)
	TutorialTargets.clear_aliases()

func _start_step() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tutorial-step="):return clampi(int(arg.get_slice("=", 1)), 0, steps.size())
	if DEBUG_START_STEP >= 0:return mini(DEBUG_START_STEP, steps.size())
	var saved = read_json(SAVE_PATH)
	if not saved is Dictionary or saved.get("scenario") != scenario.get("id"):return 0
	var at: int = int(saved.get("step", 0))
	return 0 if at >= steps.size() else at # a finished scenario starts over
func _debug_skip() -> bool:return DEBUG_SKIP or "--tutorial-skip" in OS.get_cmdline_user_args()

func _save(at: int) -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:file.store_string(JSON.stringify({"scenario": scenario.get("id", ""), "step": at}))

## Puts the screen where the steps before `upto` left it: the last room entered, hidden and locked UI.
func _replay(upto: int) -> void:
	var room: String = ""
	for i in range(mini(upto, steps.size())):
		var s: Dictionary = steps[i]
		if s.get("until", {}).get("event", "") == "room_entered":room = String(s.until.get("room_id", ""))
		if s.get("type") == "ui_config":_apply_ui(s)
	if not room.is_empty() and tower_screen != null:tower_screen.select_room(room)

func _go(i: int) -> void:
	index = i;timer = 0;phase = ""
	if index >= steps.size():_finish();return
	step = steps[index]
	if step.get("checkpoint", false):_save(index)
	match String(step.get("type", "")):
		"dialogue":
			var speaker: Dictionary = speakers.get(String(step.get("speaker", "")), {})
			overlay.dialogue.show_line(speaker, String(step.get("text", "")), not step.has("until"))
		"point":
			overlay.dialogue.close();phase = "preview";timer = float(step.get("preview", PREVIEW_SECONDS))
		"goal":
			overlay.dialogue.close();goal_step = step;overlay.goal.open(String(step.get("text", "")), int(step.get("goal", 1)))
			if not step.get("wait", true):_go(index + 1)
		"wait_event":
			overlay.dialogue.close()
		"ui_config":
			_apply_ui(step);_go(index + 1)
		"delay":
			overlay.dialogue.close();phase = "delay";timer = float(step.get("seconds", 1.0))
		_:
			push_warning("tutorial: unknown step type %s" % step.get("type"));_go(index + 1)

func _apply_ui(s: Dictionary) -> void:
	for id in s.get("hide", []):
		if id not in hidden:hidden.append(id)
	for id in s.get("show", []):
		hidden.erase(id);var node: Control = TutorialTargets.node(id)
		if node != null:node.visible = true
	for id in s.get("lock", []):
		if id not in locked:locked.append(id)
	for id in s.get("unlock", []):locked.erase(id)
	if s.get("goal", "") == "close":overlay.goal.close();goal_step = {}

## The end of what the scenario has: progress saved, only `end_allow` takes input.
func _finish() -> void:
	index = steps.size();step = {};phase = "end";overlay.dialogue.close()
	_save(index)

func _dialogue_tapped() -> void:
	if step.get("type") == "dialogue" and not step.has("until"):_go(index + 1)

func _goal_shown() -> void:
	if phase == "goal_done":_go(index + 1)

func _on_event(event: String, data: Dictionary) -> void:
	if not goal_step.is_empty() and goal_step.get("event") == event:
		var g: TutorialGoalPanel = overlay.goal
		g.set_value(int(data.get(goal_step.value)) if goal_step.has("value") and data.has(goal_step.value) else g.value + 1)
		if g.is_met():
			var waiting: bool = step == goal_step
			goal_step = {};g.complete()
			if waiting:phase = "goal_done";return
	if step.is_empty() or phase == "preview" or not step.has("until"):return
	if _matches(step.until, event, data):_go(index + 1)

static func _matches(until: Dictionary, event: String, data: Dictionary) -> bool:
	if until.get("event") != event:return false
	for key in until:
		if key != "event" and str(data.get(key)) != str(until[key]):return false
	return true

func _process(dt: float) -> void:
	for id in hidden:
		var node: Control = TutorialTargets.node(id)
		if node != null:node.visible = false
	if phase in ["preview", "delay"]:
		timer -= dt
		if timer <= 0:
			if phase == "delay":_go(index + 1);return
			phase = "act"
	var type: String = String(step.get("type", ""))
	var allow: Array = []
	var highlight := Rect2();var dimmed: bool = false;var pointer: bool = false
	if phase == "end":
		for id in scenario.get("end_allow", []):allow.append(TutorialTargets.rect(id))
	elif type == "point" and phase == "act":
		highlight = TutorialTargets.rect(String(step.target));dimmed = true;pointer = true;allow.append(highlight)
	elif type != "point":
		if step.has("highlight"):highlight = TutorialTargets.rect(String(step.highlight));dimmed = true
		for id in step.get("allow", []):allow.append(TutorialTargets.rect(id))
	var locks: Array[Rect2] = []
	for id in locked:locks.append(TutorialTargets.rect(id))
	overlay.set_highlight(highlight, dimmed, pointer)
	var open: Array[Rect2] = []
	for r in allow:
		if r.size.x > 0:open.append(r)
	overlay.set_input(open, locks)
