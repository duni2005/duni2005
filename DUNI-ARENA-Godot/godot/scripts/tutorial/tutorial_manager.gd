class_name TutorialManager
extends Node
## Runs a tutorial scenario (data/tutorial/<id>.json) over the normal tower screens: one step at a
## time, listening to TutorialEvents, steering TutorialOverlay. The overlay always sits in the
## topmost window (the room screen, or a dialog page such as 길드관리 over it), so the dialogue,
## highlight and goal stay on top whichever screen is open.
## Progress is saved at checkpoint steps (user://tutorial.json) with a snapshot of the run (gold,
## sortie level, unit experience, placed units, goals, hidden/locked UI). A restart rebuilds the
## run from the snapshot and the screens from the steps before the checkpoint (the room entered,
## 길드관리 and its tab open or closed), then goes on from the checkpoint.
## Step types:
##   dialogue   {speaker?, text, highlight?, allow?, until?}  tap to advance (or wait for `until`)
##   point      {target (id or [ids]), until, chain?, allow?, preview?}
##              preview (input blocked), then dim + holes + pointer; only the targets (and `allow`)
##              take input until the event. `chain`: targets that take over while they are on
##              screen (a confirm popup's OK button on the way to the event); anything else in
##              that popup (cancel) stays blocked.
##   goal       {goal_id, text, goal, event, value?, match?, start?, wait?, allow?}
##              goal window counting `event` (`value`: the event field holding the count, else +1
##              per event; `match`: fields the event must have). It keeps counting, shown or
##              hidden, while other steps run. `wait` (default true): the step waits for it.
##   goal_hide  {goal_id}  hides the window, the goal keeps counting
##   goal_show  {goal_id}  shows it again (slides in with the current count)
##   wait_event {until, highlight?, allow?}
##   ui_config  {hide?, show?, reveal?, lock?, unlock?, goal?: "close"}  reveal: shows hidden UI
##              with a pop and a burst of light; it stays shown from then on
##   delay      {seconds}  blocks input
## Any step: "checkpoint": true saves progress when the step starts.
## `until`: {"event": name, field: value...}; every listed field must match the event's data.
## A met goal sends the event "goal_completed" {goal_id} once its window has shown it.
## After the last step the screen is free again (or only `end_allow` takes input, when given).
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
var phase: String = "" # preview, act, delay, hold (a met goal is showing), end
var timer: float = 0
var hidden: Array = []
var locked: Array = []
## goal id -> {text, goal, value, event, value_key, match, done}
var goals: Dictionary = {}
var shown_goal: String = ""
var completing_goal: String = ""
var host: Viewport
var snapshot: Dictionary = {}
var nav: Dictionary = {}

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
	overlay = TutorialOverlay.new();add_child(overlay);host = get_viewport()
	overlay.dialogue.advanced.connect(_dialogue_tapped);overlay.goal.completed_shown.connect(_goal_shown)
	start_at = _start_step()
	_restore(start_at)
	TutorialEvents.bus.fired.connect(_on_event)
	if _debug_skip():start_at = steps.size()

## Runs the first step: called once the screen is shown (after the loading cover lifts).
func begin() -> void:
	if index >= 0:return
	_restore_pages()
	_go(start_at)

func _exit_tree() -> void:
	if TutorialEvents.bus.fired.is_connected(_on_event):TutorialEvents.bus.fired.disconnect(_on_event)
	TutorialTargets.clear_aliases()

func _start_step() -> int:
	var saved = read_json(SAVE_PATH)
	var valid: bool = saved is Dictionary and saved.get("scenario") == scenario.get("id")
	snapshot = saved.get("state", {}) if valid else {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tutorial-step="):snapshot = {};return clampi(int(arg.get_slice("=", 1)), 0, steps.size())
	if DEBUG_START_STEP >= 0:snapshot = {};return mini(DEBUG_START_STEP, steps.size())
	if not valid:return 0
	var at: int = int(saved.get("step", 0))
	if at >= steps.size():snapshot = {};return 0 # a finished scenario starts over
	return at
func _debug_skip() -> bool:return DEBUG_SKIP or "--tutorial-skip" in OS.get_cmdline_user_args()

func _save(at: int) -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:file.store_string(JSON.stringify({"scenario": scenario.get("id", ""), "step": at, "state": _snapshot()}))

func _battle() -> TowerBattleScreen:
	return tower_screen.battle_screen if tower_screen != null and is_instance_valid(tower_screen.battle_screen) else null

## The run as it is now: what a restart needs to put back.
func _snapshot() -> Dictionary:
	var state: Dictionary = {"hidden": hidden.duplicate(), "locked": locked.duplicate(), "goals": goals.duplicate(true), "shown_goal": shown_goal}
	if tower_screen == null:return state
	var guild: GuildManager = tower_screen.controller.guild
	state.gold = guild.state.gold;state.sortie = guild.state.sortie_level
	var exp: Dictionary = {}
	for member in guild.all_members():exp[member.member_id] = member.total_exp
	state.exp = exp
	var placed: Array = []
	var room: TowerBattleScreen = _battle()
	if room != null and room.board.editing:
		for entry in room.plan.entries():placed.append([entry.member_id, entry.position.x, entry.position.y])
	state.placed = placed
	return state

## Puts the run back as the snapshot and the steps before `upto` left it (behind the loading cover).
func _restore(upto: int) -> void:
	hidden = snapshot.get("hidden", []).duplicate();locked = snapshot.get("locked", []).duplicate()
	goals = snapshot.get("goals", {}).duplicate(true);shown_goal = String(snapshot.get("shown_goal", ""))
	var guild: GuildManager = tower_screen.controller.guild if tower_screen != null else null
	if guild != null and snapshot.has("gold"):
		guild.state.sortie_level = int(snapshot.get("sortie", 0))
		for id in snapshot.get("exp", {}):
			var member: GuildMemberState = guild.get_member(id)
			if member != null:member.total_exp = int(snapshot.exp[id]);member.current_hp = guild.member_stats(member).max_hp
	# Which screens the steps so far opened.
	nav = {"room": "", "guild": false, "tab": ""}
	for i in range(mini(upto, steps.size())):
		match String(_until(steps[i]).get("event", "")):
			"room_entered":nav.room = String(steps[i].until.get("room_id", ""));nav.guild = false
			"guild_menu_opened":nav.guild = true;nav.tab = ""
			"guild_upgrade_opened":nav.tab = "upgrade"
			"deploy_screen_entered":nav.guild = false
	if not nav.room.is_empty() and tower_screen != null:tower_screen.select_room(nav.room)
	# Gold after the room: entering it again would pay its discovery gold twice.
	if guild != null and snapshot.has("gold"):guild.state.gold = int(snapshot.gold)
	if nav.room.is_empty() or tower_screen == null:return
	var room: TowerBattleScreen = _battle()
	if room == null:return
	for p in snapshot.get("placed", []):room.plan.place(String(p[0]), Vector2(float(p[1]), float(p[2])))
	room.tutorial_placed = room.plan.entries().size();room._refresh_roster();room.board.queue_redraw()
## Dialog pages open over the screen only once the loading cover is gone.
func _restore_pages() -> void:
	var room: TowerBattleScreen = _battle()
	if nav.get("guild", false) and room != null:
		room._open_management()
		if nav.tab == "upgrade":room.management_panel.show_tab("upgrade")
	if not shown_goal.is_empty() and goals.has(shown_goal):_open_goal(shown_goal)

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
			overlay.dialogue.close();var id: String = _goal_id(step)
			goals[id] = {"text": step.get("text", ""), "goal": int(step.get("goal", 1)), "value": int(step.get("start", 0)), "event": step.get("event", ""),
				"value_key": step.get("value", ""), "match": step.get("match", {}), "done": false}
			_open_goal(id)
			if not step.get("wait", true):_go(index + 1)
		"goal_hide":
			if shown_goal == String(step.get("goal_id", "")):overlay.goal.close();shown_goal = ""
			_go(index + 1)
		"goal_show":
			var id: String = String(step.get("goal_id", ""))
			if goals.has(id) and not goals[id].done:_open_goal(id)
			_go(index + 1)
		"wait_event":
			overlay.dialogue.close()
		"ui_config":
			_apply_ui(step);_go(index + 1)
		"delay":
			overlay.dialogue.close();phase = "delay";timer = float(step.get("seconds", 1.0))
		_:
			push_warning("tutorial: unknown step type %s" % step.get("type"));_go(index + 1)

func _goal_id(s: Dictionary) -> String:return String(s.get("goal_id", s.get("id", "goal")))
func _open_goal(id: String) -> void:
	var g: Dictionary = goals[id];shown_goal = id
	# Below the gold on a page that shows it (길드관리), else under the title row.
	var wallet: Rect2 = _local(TutorialTargets.rect("guild_wallet"))
	overlay.goal.top = wallet.end.y + 8 if wallet.size.x > 0 else 66.0
	overlay.goal.open(String(g.text), int(g.goal), int(g.value))

func _apply_ui(s: Dictionary) -> void:
	for id in s.get("hide", []):
		if id not in hidden:hidden.append(id)
	for id in s.get("show", []) + s.get("reveal", []):
		hidden.erase(id);var node: Control = TutorialTargets.node(id)
		if node != null:node.visible = true
	for id in s.get("reveal", []):_reveal(id)
	for id in s.get("lock", []):
		if id not in locked:locked.append(id)
	for id in s.get("unlock", []):locked.erase(id)
	if s.get("goal", "") == "close":overlay.goal.close();shown_goal = ""

## The revealed control pops in, with a burst of light round it.
func _reveal(id: String) -> void:
	var node: Control = TutorialTargets.node(id)
	if node == null:return
	node.pivot_offset = node.size * .5;node.scale = Vector2.ONE * .2
	var t := node.create_tween();t.tween_property(node, "scale", Vector2.ONE * 1.18, .22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT);t.tween_property(node, "scale", Vector2.ONE, .14)
	overlay.reveal(_local(TutorialTargets.control_rect(node)))

## The end of what the scenario has: progress saved, the screen free (or only `end_allow`).
func _finish() -> void:
	index = steps.size();step = {};phase = "end";overlay.dialogue.close()
	_save(index)

func _dialogue_tapped() -> void:
	if step.get("type") == "dialogue" and not step.has("until"):_go(index + 1)

func _goal_shown() -> void:
	var id: String = completing_goal;completing_goal = ""
	if not id.is_empty():_goal_done(id)
func _goal_done(id: String) -> void:TutorialEvents.emit("goal_completed", {"goal_id": id})

## What the current step waits for: its `until`, or a waiting goal step its goal.
func _until(s: Dictionary) -> Dictionary:
	if s.has("until"):return s.until
	if s.get("type") == "goal" and s.get("wait", true):return {"event": "goal_completed", "goal_id": _goal_id(s)}
	return {}

func _on_event(event: String, data: Dictionary) -> void:
	for id in goals:
		var g: Dictionary = goals[id]
		if g.done or g.event != event or not _matches(g.match, data):continue
		g.value = int(data.get(g.value_key)) if not String(g.value_key).is_empty() and data.has(g.value_key) else int(g.value) + 1
		if id == shown_goal:overlay.goal.set_value(g.value)
		if g.value < g.goal:continue
		g.done = true
		# Nothing more is taken while the met goal shows (no gold spent past it).
		if _until(step).get("goal_id", "") == id:phase = "hold"
		if id == shown_goal:completing_goal = id;shown_goal = "";overlay.goal.complete()
		else:call_deferred("_goal_done", id)
	var until: Dictionary = _until(step)
	if step.is_empty() or phase == "preview" or until.is_empty():return
	if until.get("event") == event and _matches(until, data):_go(index + 1)

## Every field of `want` but "event" equals the event data's (numbers by value: JSON reads 4 as 4.0).
static func _matches(want: Dictionary, data: Dictionary) -> bool:
	for key in want:
		if key == "event":continue
		var a = data.get(key);var b = want[key]
		var numbers: bool = typeof(a) in [TYPE_INT, TYPE_FLOAT] and typeof(b) in [TYPE_INT, TYPE_FLOAT]
		if (numbers and not is_equal_approx(float(a), float(b))) or (not numbers and str(a) != str(b)):return false
	return true

## A screen rect in the overlay's window.
func _local(r: Rect2) -> Rect2:
	if r.size.x <= 0:return r
	return Rect2(r.position - (Vector2(host.position) if host is Window and host != get_tree().root else Vector2.ZERO), r.size)
func _rects(ids: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for id in ids:
		var r: Rect2 = _local(TutorialTargets.rect(String(id)))
		if r.size.x > 0:out.append(r)
	return out
static func _ids(v) -> Array:return v if v is Array else [v]

## The overlay lives in the topmost open window: a dialog page draws (and takes touches) above
## every layer of the screen under it.
func _place_overlay() -> void:
	var top: Viewport = get_tree().root
	for w in get_tree().root.get_embedded_subwindows():
		if w.visible:top = w
	if top == host:return
	host = top
	if top is AcceptDialog:top.dialog_close_on_escape = false # back stays with the tutorial
	overlay.reparent(self if top == get_tree().root else top, false)

func _process(dt: float) -> void:
	_place_overlay()
	for id in hidden:
		var node: Control = TutorialTargets.node(id)
		if node != null:node.visible = false
	if phase in ["preview", "delay"]:
		timer -= dt
		if timer <= 0:
			if phase == "delay":_go(index + 1);return
			phase = "act"
	var type: String = String(step.get("type", ""))
	var allow: Array[Rect2] = []
	var highlight: Array[Rect2] = [];var dimmed: bool = false;var pointer: bool = false
	overlay.set_free(phase == "end" and not scenario.has("end_allow"))
	if phase == "end":
		allow = _rects(scenario.get("end_allow", []))
	elif phase == "hold" or index < 0:
		pass
	elif type == "point" and phase == "act":
		highlight = _rects(_ids(step.target))
		var chained: Array[Rect2] = _rects(step.get("chain", []))
		if not chained.is_empty():highlight = chained
		dimmed = true;pointer = true;allow = highlight.duplicate();allow.append_array(_rects(step.get("allow", [])))
	elif type != "point":
		if step.has("highlight"):highlight = _rects(_ids(step.highlight));dimmed = true
		allow = _rects(step.get("allow", []))
	overlay.set_highlight(highlight, dimmed, pointer)
	overlay.set_input(allow, _rects(locked))
