class_name MultiChat
extends RefCounted
## 멀티 대전 정해진 채팅: the opponent's icon on the left; the message button and the
## player's own icon on the right. A sent line shows as a bubble over the sender's icon.

## The icon row: the opponent (tap: `rival_tap`) · space · 메시지 · me; the bubbles show under
## the icons with `below`.
## With `everyone`, every other player's icon (this round's opponent first); else the opponent's.
static func row(host: Control, game: MultiMatch, me: int, rival_tap: Callable, below: bool = false, everyone: bool = false) -> HBoxContainer:
	var bar := HBoxContainer.new();bar.name = "ChatRow";bar.mouse_filter = Control.MOUSE_FILTER_IGNORE;bar.add_theme_constant_override("separation", 8)
	var foe: int = game.opponent(me)
	var others: Array = [foe] if foe >= 0 else []
	if everyone:others += range(game.count).filter(func(i):return i != me and i != foe)
	for k in range(others.size()):
		bar.add_child(ChatBadge.make(game, others[k], false, below, -1 if k == 0 else 0, rival_tap.bind(others[k]) if rival_tap.is_valid() else Callable(), 60 if others.size() < 3 else 52))
	var space := Control.new();space.size_flags_horizontal = Control.SIZE_EXPAND_FILL;space.mouse_filter = Control.MOUSE_FILTER_IGNORE;bar.add_child(space)
	var dialog := _dialog(host, game, me)
	var send: ArenaCard = ArenaUI.nav_button("chat", func():dialog.popup_centered(Vector2i(mini(360, int(host.get_viewport_rect().size.x) - 24), 0)))
	send.text = "채팅";send.tooltip_text = "채팅";send.custom_minimum_size = Vector2(40, 40);send.size_flags_vertical = Control.SIZE_SHRINK_END;bar.add_child(send)
	bar.add_child(ChatBadge.make(game, me, true, below, 1, Callable()))
	return bar

## The lines to pick from: a tap sends one and closes the window.
static func _dialog(host: Control, game: MultiMatch, me: int) -> AcceptDialog:
	var dialog := AcceptDialog.new();dialog.title = "채팅";host.add_child(dialog);ArenaModalBackdrop.new().connect_window(dialog, host)
	var column := VBoxContainer.new();column.add_theme_constant_override("separation", 8);dialog.add_child(column)
	ArenaUI.dialog_header(dialog, column, "채팅")
	var grid := GridContainer.new();grid.columns = 3;grid.add_theme_constant_override("h_separation", 6);grid.add_theme_constant_override("v_separation", 6);column.add_child(grid)
	for i in range(MultiMatch.CHAT.size()):
		var line := Button.new();line.text = MultiMatch.CHAT[i];line.size_flags_horizontal = Control.SIZE_EXPAND_FILL;line.custom_minimum_size.x = 60;line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;line.add_theme_font_size_override("font_size", 12)
		ArenaUI.quiet(line);ArenaUI.bind(line, func():game.say(me, i);dialog.hide());grid.add_child(line)
	return dialog
