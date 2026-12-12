class_name MultiLobbyScreen
extends Control
## 멀티 대전 entry: 빠른 매칭, 방 만들기 (a code to give the friend), 코드로 참가, or 봇과 연습.
## Once the server pairs the two phones the match (MultiScreen) opens over this page.
signal closed
var net: MultiNet
var page: VBoxContainer
var server_edit: LineEdit
var code_edit: LineEdit
var status: Label
var actions: Array[Button] = []
var cancel_button: Button
var match_screen: MultiScreen

func _ready() -> void:
	ArenaUI.install(self);set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sky := ColorRect.new();sky.color = ArenaUI.PANEL.darkened(.35);sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(sky)
	net = MultiNet.new();add_child(net)
	net.status.connect(func(text):status.text = text)
	net.started.connect(_start_match)
	net.ended.connect(_ended)
	var margin := MarginContainer.new();margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(margin)
	for side in ["left", "top", "right", "bottom"]:margin.add_theme_constant_override("margin_" + side, 16)
	ArenaUI.safe_margin(margin)
	var center := CenterContainer.new();margin.add_child(center)
	page = VBoxContainer.new();page.add_theme_constant_override("separation", 12);page.custom_minimum_size.x = minf(360, get_viewport_rect().size.x - 32);center.add_child(page)
	var title := Label.new();title.text = "멀티 대전";title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 28);page.add_child(title)
	actions.append(_button("빠른 매칭", func():_go(func(address):net.find_match(address)), true))
	actions.append(_button("방 만들기", func():_go(func(address):net.host_room(address))))
	var join_row := HBoxContainer.new();join_row.add_theme_constant_override("separation", 8);page.add_child(join_row)
	code_edit = LineEdit.new();code_edit.placeholder_text = "방 코드";code_edit.max_length = 8;code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL;code_edit.custom_minimum_size.y = 48;join_row.add_child(code_edit)
	var join := Button.new();join.text = "참가";join.custom_minimum_size = Vector2(96, 48);ArenaUI.bind(join, func():if not code_edit.text.strip_edges().is_empty():_go(func(address):net.join_room(address, code_edit.text)));join_row.add_child(join);actions.append(join)
	actions.append(_button("봇과 연습", _practice))
	status = Label.new();status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;status.add_theme_color_override("font_color", ArenaUI.GOLD);page.add_child(status)
	cancel_button = _button("취소", _cancel);cancel_button.hide()
	server_edit = LineEdit.new();server_edit.placeholder_text = "서버 주소";server_edit.text = MultiNet.saved_server();server_edit.custom_minimum_size.y = 40;server_edit.visible = false;server_edit.add_theme_font_size_override("font_size", 12);page.add_child(server_edit)
	var back := _button("메인으로", func():net.close();closed.emit());ArenaUI.quiet(back);ArenaUI.with_icon(back, "home");ArenaUI.on_back(back)

func _button(text: String, callback: Callable, primary: bool = false) -> Button:
	var b := Button.new();b.text = text;b.custom_minimum_size.y = 52 if primary else 48
	if primary:ArenaUI.primary(b)
	ArenaUI.bind(b, callback);page.add_child(b);return b

func _go(open_with: Callable) -> void:
	var address: String = server_edit.text.strip_edges()
	if address.is_empty():status.text = "서버 주소를 입력하세요";server_edit.grab_focus();return
	MultiNet.save_server(address)
	_waiting(true);open_with.call(address)

func _waiting(on: bool) -> void:
	for b in actions:b.disabled = on
	server_edit.editable = not on;cancel_button.visible = on

func _cancel() -> void:
	net.close();_waiting(false);status.text = ""

func _ended(reason: String) -> void:
	if is_instance_valid(match_screen):match_screen.over_note = reason;return
	_waiting(false);status.text = reason

func _start_match() -> void:
	_open(net.game, net.seat)

func _practice() -> void:
	var game := MultiMatch.new(Time.get_ticks_usec());game.bot = MultiBot.new();game.bot.act(game)
	_open(game, 0)

func _open(game: MultiMatch, seat: int) -> void:
	page.get_parent().get_parent().hide();_waiting(false);status.text = ""
	match_screen = MultiScreen.new();match_screen.game = game;match_screen.me = seat;add_child(match_screen)
	match_screen.closed.connect(func():call_deferred("_close_match"))

## Back from a match (or leaving it): the other phone is told by the server.
func _close_match() -> void:
	net.close();net.game = null;net.seat = -1;net.last_sent = {}
	if is_instance_valid(match_screen):remove_child(match_screen);match_screen.queue_free();match_screen = null
	page.get_parent().get_parent().show()
	BackgroundMusic.play(&"menu")
