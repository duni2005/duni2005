class_name MultiLobbyScreen
extends Control
## 멀티 대전 entry: the player's profile (icon and name) on top, then 방 만들기, 코드로 입장 and
## 빠른 매칭. A room is its own page, "(방장 이름) 방": its code (복사), its players (up to
## MultiMatch.MAX_PLAYERS: people and bots), and for the host 봇 추가 and 시작.
## Once the match starts (MultiScreen) it opens over this page.
signal closed
var net: MultiNet
var page: VBoxContainer
var room_page: VBoxContainer
var server_edit: LineEdit
var code_edit: LineEdit
var status: Label
var actions: Array[Button] = []
var cancel_button: Button
var match_screen: MultiScreen
var icon_button: Button
var name_edit: LineEdit
var icon_dialog: AcceptDialog
var icon_type: int = -1
var room_title: Label
var room_code: Label
var copy_button: Button
var slots: VBoxContainer
var bot_button: Button
var start_button: Button
var room_note: Label

func _ready() -> void:
	ArenaUI.install(self);set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sky := ColorRect.new();sky.color = ArenaUI.PANEL.darkened(.35);sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(sky)
	net = MultiNet.new();add_child(net)
	net.status.connect(func(text):status.text = text;room_note.text = text)
	net.started.connect(_start_match)
	net.ended.connect(_ended)
	net.room_changed.connect(_render_room)
	net.link.connect(func(text):if is_instance_valid(match_screen):match_screen.link_note = text)
	var margin := MarginContainer.new();margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(margin)
	for side in ["left", "top", "right", "bottom"]:margin.add_theme_constant_override("margin_" + side, 16)
	ArenaUI.safe_margin(margin)
	var center := CenterContainer.new();margin.add_child(center)
	var width: float = minf(360, get_viewport_rect().size.x - 32)
	page = VBoxContainer.new();page.add_theme_constant_override("separation", 12);page.custom_minimum_size.x = width;center.add_child(page)
	_heading(page, "멀티 대전")
	# The profile the other players see: tap the icon to pick a unit, the name beside it.
	var profile: Dictionary = MultiNet.saved_profile();icon_type = profile.icon
	if icon_type not in CharacterCatalog.playable():icon_type = CharacterCatalog.playable()[0]
	var profile_row := HBoxContainer.new();profile_row.add_theme_constant_override("separation", 10);page.add_child(profile_row)
	icon_button = Button.new();icon_button.flat = true;icon_button.tooltip_text = "아이콘";icon_button.custom_minimum_size = Vector2(64, 64)
	icon_button.draw.connect(func():UnitIcon.draw_team(icon_button, Rect2(Vector2.ZERO, icon_button.size), icon_type, ArenaUI.INFO, .6 if icon_button.is_pressed() else 1.0))
	ArenaUI.bind(icon_button, _open_icons);profile_row.add_child(icon_button)
	name_edit = LineEdit.new();name_edit.placeholder_text = "이름 (최대 %d글자)" % MultiMatch.NAME_LIMIT;name_edit.max_length = MultiMatch.NAME_LIMIT;name_edit.text = profile.name
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL;name_edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER;name_edit.custom_minimum_size.y = 48;profile_row.add_child(name_edit)
	name_edit.text_changed.connect(func(_t):_save_profile())
	actions.append(_button(page, "방 만들기", func():_go(func(address):net.host_room(address))))
	var join_row := HBoxContainer.new();join_row.add_theme_constant_override("separation", 8);page.add_child(join_row)
	code_edit = LineEdit.new();code_edit.placeholder_text = "방 코드";code_edit.max_length = 8;code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL;code_edit.custom_minimum_size.y = 48;join_row.add_child(code_edit)
	var join := Button.new();join.text = "코드로 입장";join.custom_minimum_size = Vector2(120, 48);ArenaUI.bind(join, func():if not code_edit.text.strip_edges().is_empty():_go(func(address):net.join_room(address, code_edit.text)));join_row.add_child(join);actions.append(join)
	actions.append(_button(page, "빠른 매칭", func():_go(func(address):net.find_match(address)), true))
	status = Label.new();status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;status.add_theme_color_override("font_color", ArenaUI.GOLD);page.add_child(status)
	cancel_button = _button(page, "취소", _cancel);cancel_button.hide()
	server_edit = LineEdit.new();server_edit.placeholder_text = "서버 주소";server_edit.text = MultiNet.saved_server();server_edit.custom_minimum_size.y = 40;server_edit.visible = false;page.add_child(server_edit)
	var back := _button(page, "메인으로", func():net.leave();closed.emit());ArenaUI.quiet(back);ArenaUI.with_icon(back, "home");ArenaUI.on_back(back)
	_build_room(center, width)

## The room page: title, code, the players, 봇 추가, then 시작 (the host) and 나가기.
func _build_room(center: Control, width: float) -> void:
	room_page = VBoxContainer.new();room_page.add_theme_constant_override("separation", 10);room_page.custom_minimum_size.x = width;room_page.hide();center.add_child(room_page)
	room_title = _heading(room_page, "방")
	var code_row := HBoxContainer.new();code_row.alignment = BoxContainer.ALIGNMENT_CENTER;code_row.add_theme_constant_override("separation", 8);room_page.add_child(code_row)
	room_code = Label.new();room_code.add_theme_font_override("font", ArenaUI.numbers_font());room_code.add_theme_font_size_override("font_size", 20);room_code.add_theme_color_override("font_color", ArenaUI.GOLD);code_row.add_child(room_code)
	copy_button = Button.new();copy_button.text = "복사";copy_button.custom_minimum_size = Vector2(72, 40);ArenaUI.quiet(copy_button);code_row.add_child(copy_button)
	ArenaUI.bind(copy_button, func():DisplayServer.clipboard_set(net.code);copy_button.text = "복사됨")
	slots = VBoxContainer.new();slots.add_theme_constant_override("separation", 6);room_page.add_child(slots)
	bot_button = _button(room_page, "봇 추가", func():net.add_bot())
	room_note = Label.new();room_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;room_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;room_note.add_theme_font_size_override("font_size", 13);room_note.add_theme_color_override("font_color", ArenaUI.MUTED);room_page.add_child(room_note)
	start_button = _button(room_page, "시작", func():net.start_match(), true)
	var leave := _button(room_page, "나가기", func():net.leave();_show_entry());ArenaUI.quiet(leave)

func _heading(to: Control, text: String) -> Label:
	var title := Label.new();title.text = text;title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 28);title.clip_text = true;to.add_child(title)
	return title

func _render_room() -> void:
	if not net.in_room or is_instance_valid(match_screen):return
	page.hide();room_page.show();_waiting(false);status.text = ""
	var host_name: String = String(net.roster[0].name) if not net.roster.is_empty() else ""
	room_title.text = "%s 방" % host_name if not host_name.is_empty() else "방"
	room_code.text = "오프라인" if net.offline else "코드 " + net.code
	copy_button.visible = not net.offline and not net.code.is_empty();copy_button.text = "복사"
	for child in slots.get_children():slots.remove_child(child);child.queue_free()
	for i in range(MultiMatch.MAX_PLAYERS):slots.add_child(_slot(i))
	var host: bool = net.is_host()
	bot_button.visible = host;bot_button.disabled = net.roster.size() >= MultiMatch.MAX_PLAYERS
	start_button.visible = host;start_button.disabled = net.roster.size() < 2
	if not host:room_note.text = "방장이 시작하기를 기다리는 중"
	elif net.roster.size() < 2:room_note.text = "플레이어나 봇이 들어오면 시작할 수 있습니다"
	else:room_note.text = "서버 없이 봇과만 대전합니다" if net.offline else ""

## One place in the room: the player's icon and name with its tag (방장 · 나 · 봇), or 빈 자리.
func _slot(i: int) -> PanelContainer:
	var box := PanelContainer.new();box.custom_minimum_size.y = 56;box.add_theme_stylebox_override("panel", ArenaUI.frame(ArenaUI.card_style()))
	var row := HBoxContainer.new();row.add_theme_constant_override("separation", 10);box.add_child(row)
	if i >= net.roster.size():
		var empty := Label.new();empty.text = "빈 자리";empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL;empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;empty.add_theme_color_override("font_color", ArenaUI.MUTED);row.add_child(empty)
		return box
	var entry: Dictionary = net.roster[i];var type: int = int(entry.get("icon", -1))
	var icon := Control.new();icon.custom_minimum_size = Vector2(44, 44);icon.mouse_filter = Control.MOUSE_FILTER_IGNORE;row.add_child(icon)
	icon.draw.connect(func():
		if type in CharacterCatalog.playable():UnitIcon.draw(icon, Rect2(Vector2.ZERO, icon.size), type))
	var name := Label.new();name.text = String(entry.get("name", ""));name.size_flags_horizontal = Control.SIZE_EXPAND_FILL;name.clip_text = true;name.add_theme_font_size_override("font_size", 16);row.add_child(name)
	var bot: bool = int(entry.seat) < 0
	var tag := Label.new();tag.text = "방장" if int(entry.seat) == 0 else "" if bot else "나" if int(entry.seat) == net.seat else "";tag.add_theme_font_size_override("font_size", 12)
	tag.add_theme_color_override("font_color", ArenaUI.GOLD if int(entry.seat) == 0 else ArenaUI.MUTED);row.add_child(tag)
	if bot and net.is_host():
		var drop := Button.new();drop.text = "빼기";drop.custom_minimum_size = Vector2(56, 40);ArenaUI.quiet(drop);ArenaUI.bind(drop, func():net.remove_bot(i));row.add_child(drop)
	return box

func _show_entry() -> void:
	room_page.hide();page.show();_waiting(false)

func _save_profile() -> void:
	var name: String = name_edit.text.strip_edges()
	MultiNet.save_profile(icon_type, name if not name.is_empty() else "플레이어")

## Every unit's icon to pick from (a list: it scrolls).
func _open_icons() -> void:
	if icon_dialog == null:
		icon_dialog = AcceptDialog.new();icon_dialog.title = "아이콘";add_child(icon_dialog);ArenaModalBackdrop.new().connect_window(icon_dialog, self)
		var column := VBoxContainer.new();column.add_theme_constant_override("separation", 8);icon_dialog.add_child(column)
		ArenaUI.dialog_header(icon_dialog, column, "아이콘")
		var scroll := ScrollContainer.new();scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;scroll.custom_minimum_size = Vector2(mini(312, int(get_viewport_rect().size.x) - 48), mini(420, int(get_viewport_rect().size.y) - 200));column.add_child(scroll)
		var grid := HFlowContainer.new();grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL;grid.add_theme_constant_override("h_separation", 8);grid.add_theme_constant_override("v_separation", 8);scroll.add_child(grid)
		for type in CharacterCatalog.playable():
			var pick := Button.new();pick.flat = true;pick.custom_minimum_size = Vector2(54, 54);pick.tooltip_text = CharacterCatalog.all()[type].display_name
			pick.draw.connect(func():UnitIcon.draw(pick, Rect2(Vector2.ZERO, pick.size), type, .6 if pick.is_pressed() else 1.0))
			ArenaUI.bind(pick, func():icon_type = type;icon_button.queue_redraw();_save_profile();icon_dialog.hide());grid.add_child(pick)
	icon_dialog.popup_centered(Vector2i(mini(360, int(get_viewport_rect().size.x) - 24), 0))

func _button(to: Control, text: String, callback: Callable, primary: bool = false) -> Button:
	var b := Button.new();b.text = text;b.custom_minimum_size.y = 52 if primary else 48
	if primary:ArenaUI.primary(b)
	ArenaUI.bind(b, callback);to.add_child(b);return b

func _go(open_with: Callable) -> void:
	var address: String = server_edit.text.strip_edges()
	if address.is_empty():status.text = "서버 주소를 입력하세요";server_edit.show();server_edit.grab_focus();return
	MultiNet.save_server(address);_save_profile()
	_waiting(true);open_with.call(address)

func _waiting(on: bool) -> void:
	for b in actions:b.disabled = on
	server_edit.editable = not on;cancel_button.visible = on

func _cancel() -> void:
	net.leave();_waiting(false);status.text = ""

func _ended(reason: String) -> void:
	if is_instance_valid(match_screen):match_screen.over_note = reason;return
	_show_entry();status.text = reason

func _start_match() -> void:
	_open(net.game, net.game.local)

func _open(game: MultiMatch, index: int) -> void:
	page.get_parent().get_parent().hide();_waiting(false);status.text = ""
	match_screen = MultiScreen.new();match_screen.game = game;match_screen.me = index;add_child(match_screen)
	match_screen.closed.connect(func():call_deferred("_close_match"))

## Back from a match (or leaving it): the others are told by the server.
func _close_match() -> void:
	net.leave();net.game = null;net.last_sent = {};net.last_result = {};net.last_tp = {};net.last_guest = {}
	if is_instance_valid(match_screen):remove_child(match_screen);match_screen.queue_free();match_screen = null
	page.get_parent().get_parent().show();_show_entry()
	BackgroundMusic.play(&"menu")
