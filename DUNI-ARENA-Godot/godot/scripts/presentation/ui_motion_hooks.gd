extends Node
## Autoload: gives every button press feedback, every dialog a pop-in and every screen an entrance.
func _ready() -> void:
	GameSettings.load_settings()
	get_tree().quit_on_go_back = false
	if DisplayServer.get_name() == "headless":return
	get_tree().node_added.connect(_added)
	var layer := CanvasLayer.new();layer.layer = 1200;add_child(layer);UiTransition.layer = layer
	add_child(DragScroll.new())
func _added(n: Node) -> void:
	if n is BaseButton and not n.has_meta("motion_hooked"):
		n.set_meta("motion_hooked", true)
		n.button_down.connect(UiMotion.press.bind(n));n.button_up.connect(UiMotion.release.bind(n))
		n.button_down.connect(func():n.set_meta("motion_down_ms", Time.get_ticks_msec()))
		n.gui_input.connect(func(e: InputEvent):
			if n.disabled and e is InputEventMouseButton and e.pressed and not String(n.get_meta("why", "")).is_empty():
				ArenaToast.show_text(n.get_tree(), n.get_meta("why"))
				if OS.has_feature("mobile") and GameSettings.vibration:Input.vibrate_handheld(40))
		n.mouse_entered.connect(UiMotion.hover.bind(n, true));n.mouse_exited.connect(UiMotion.hover.bind(n, false))
		_maybe_breathe.call_deferred(n)
		# Bounce only for toggles the player just pressed, not ones set by a re-render.
		n.toggled.connect(func(on: bool):if on and Time.get_ticks_msec()-int(n.get_meta("motion_down_ms", -99999))<1500:UiMotion.bump(n))
	elif n is ScrollContainer:
		n.add_to_group(DragScroll.GROUP)
		n.get_v_scroll_bar().value_changed.connect(func(_v):UiMotion.scrolled.call_deferred(n, true))
		n.get_h_scroll_bar().value_changed.connect(func(_v):UiMotion.scrolled.call_deferred(n, false))
	elif n is AcceptDialog:
		n.about_to_popup.connect(func():UiMotion.dialog_opened(n))
	if n is Window and not n.has_meta("drag_scroll"):
		# Each window routes its own touches, so each gets its own drag scroller.
		n.set_meta("drag_scroll",true);n.add_child.call_deferred(DragScroll.new())
	elif n is MainMenuScreen or n is TowerContentScreen or n is TowerBattleScreen or n is CustomBattleScreen:
		UiMotion.enter.call_deferred(n)
func _maybe_breathe(b: BaseButton) -> void:
	if is_instance_valid(b) and b.get_meta("primary_cta", false):UiMotion.breathe(b)
## Android back: the top open window closes; else the latest visible back target (a close /
## menu / 메인으로 button, a sheet) answers; at the lobby it asks to quit.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED:_pause_battles(get_tree().root)
func go_back() -> void:
	var windows: Array = get_tree().root.find_children("*", "Window", true, false).filter(func(w: Window):return w.visible)
	if not windows.is_empty():
		var w: Window = windows[-1];w.notification(NOTIFICATION_WM_CLOSE_REQUEST);w.close_requested.emit()
		if w.visible:w.hide()
		return
	var targets: Array = get_tree().get_nodes_in_group(&"back_target").filter(func(n: Control):return n.is_visible_in_tree() and not (n is BaseButton and n.disabled))
	if not targets.is_empty():
		var target: Control = targets[-1];var callback: Callable = target.get_meta("on_back", Callable())
		if callback.is_valid():callback.call()
		elif target is BaseButton:target.pressed.emit()
		return
	for menu in get_tree().root.find_children("*", "", true, false):
		if menu is MainMenuScreen and menu.is_visible_in_tree():menu.ask_quit();return
## Leaving the app: running battles pause and wait for the player.
func _pause_battles(node: Node) -> void:
	if node.has_method("pause_for_background"):node.pause_for_background()
	for child in node.get_children():_pause_battles(child)
