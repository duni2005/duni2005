class_name TutorialTargets
extends RefCounted
## Registry of things a tutorial step can point at, by string id ("room:0:0", "enemy_any",
## "unit_card_panel", "deploy_count", ...). Screens register a Control, or a provider that returns
## the target's rect, when they build it. Rects are in screen coordinates (a control in a dialog
## window is offset by the window's position) and are read every frame, so the highlight follows
## camera and layout changes.
## A freed node or provider simply stops resolving.
static var _targets: Dictionary = {} # id -> WeakRef (Control) or [Callable (-> Rect2), owner WeakRef]
static var _aliases: Dictionary = {} # id -> id
## State values a goal can show (a count on screen now, not a count of events): id -> Callable.
static var _values: Dictionary = {}
## `owner`: the node the provider reads from; once it is freed the value is gone (-1).
static func provide_value(id: String, provider: Callable, owner: Object = null) -> void:_values[id] = [provider, weakref(owner) if owner != null else null]
## The value now, or -1 when nothing provides it.
static func value(id: String) -> int:
	var entry = _values.get(id)
	return int(entry[0].call()) if entry is Array and _live(entry) else -1
## A provider whose owner still exists (a lambda outlives the node that made it).
static func _live(entry: Array) -> bool:
	return entry[0].is_valid() and (entry[1] == null or entry[1].get_ref() != null)
static func add(id: String, node: Control) -> void:_targets[id] = weakref(node)
## `owner`: the node the provider reads from; once it is freed the target is gone.
static func provide(id: String, provider: Callable, owner: Object = null) -> void:_targets[id] = [provider, weakref(owner) if owner != null else null]
static func alias(id: String, real_id: String) -> void:_aliases[id] = real_id
static func clear_aliases() -> void:_aliases.clear()
static func resolve(id: String) -> String:return _aliases.get(id, id)
## The target's rect on screen, or an empty rect when it is not there (freed, hidden, not laid out).
static func rect(id: String) -> Rect2:
	id = _aliases.get(id, id)
	var entry = _targets.get(id)
	if entry is WeakRef:
		var node: Control = entry.get_ref()
		return control_rect(node) if node != null and node.is_inside_tree() and node.is_visible_in_tree() else Rect2()
	if entry is Array and _live(entry):return entry[0].call()
	return Rect2()
## The registered Control itself (null for a provider or a freed node).
static func node(id: String) -> Control:
	var entry = _targets.get(_aliases.get(id, id))
	return entry.get_ref() if entry is WeakRef else null
## A Control's rect on the screen (its scale and its parents' included).
static func control_rect(node: Control) -> Rect2:
	var xf: Transform2D = node.get_global_transform()
	var a: Vector2 = xf * Vector2.ZERO;var b: Vector2 = xf * node.size
	var window: Window = node.get_window()
	var origin: Vector2 = Vector2(window.position) if window != node.get_tree().root else Vector2.ZERO
	return Rect2(a.min(b) + origin, (b - a).abs())
