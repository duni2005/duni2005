class_name MultiScreen
extends Control
## 멀티 대전 (단계 1, against the bot): the round's five rooms (each opens as in the tower) and
## 전투 준비, then MultiBattleScreen for cards, deployment, the battle and the result.
signal closed
var game: MultiMatch
var me: int = 0
var page: VBoxContainer
var heading: Label
var timer_label: Label
var wallet: WalletBar
var rival_label: Label
var room_list: VBoxContainer
var ready_button: Button
var content_screen: TowerContentScreen
var battle_screen: MultiBattleScreen
var over_page: CenterContainer
var guild_dialog: AcceptDialog
var leave_dialog: ConfirmationDialog

func _ready() -> void:
	ArenaUI.install(self);set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if game == null:
		game = MultiMatch.new(Time.get_ticks_usec());game.bot = MultiBot.new();game.bot.act(game)
	var margin := MarginContainer.new();margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(margin)
	for side in ["left", "top", "right", "bottom"]:margin.add_theme_constant_override("margin_" + side, 16)
	ArenaUI.safe_margin(margin)
	page = VBoxContainer.new();page.add_theme_constant_override("separation", 8);margin.add_child(page)
	var top := HBoxContainer.new();top.custom_minimum_size.y = 44;page.add_child(top)
	heading = Label.new();heading.add_theme_font_override("font", ArenaUI.heading_font());heading.add_theme_font_size_override("font_size", 19);heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL;heading.clip_text = true;top.add_child(heading)
	timer_label = Label.new();timer_label.add_theme_font_size_override("font_size", 18);timer_label.add_theme_color_override("font_color", ArenaUI.GOLD);top.add_child(timer_label)
	top.add_child(ArenaUI.nav_button("guild", _open_guild))
	top.add_child(ArenaUI.nav_button("menu", func():leave_dialog.popup_centered()))
	wallet = WalletBar.new();wallet.guild = _me().guild;wallet.caption = "멀티 대전";page.add_child(wallet)
	rival_label = Label.new();rival_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;rival_label.add_theme_font_size_override("font_size", 13);rival_label.add_theme_color_override("font_color", Color("dc8d7c"));page.add_child(rival_label)
	room_list = VBoxContainer.new();room_list.size_flags_vertical = Control.SIZE_EXPAND_FILL;room_list.add_theme_constant_override("separation", 6);page.add_child(room_list)
	ready_button = Button.new();ready_button.custom_minimum_size.y = 52;ArenaUI.primary(ready_button);ArenaUI.bind(ready_button, func():game.rooms_ready(me));page.add_child(ready_button)
	guild_dialog = AcceptDialog.new();guild_dialog.title = "유닛";guild_dialog.get_ok_button().text = "닫기";add_child(guild_dialog)
	var panel := GuildManagementPanel.new();panel.controller = _me();guild_dialog.add_child(panel);panel.modified.connect(_render_rooms)
	leave_dialog = ConfirmationDialog.new();leave_dialog.title = "대전 포기";leave_dialog.dialog_text = "대전을 포기하고 나갈까요?";leave_dialog.ok_button_text = "나가기";leave_dialog.cancel_button_text = "취소";add_child(leave_dialog)
	leave_dialog.confirmed.connect(func():closed.emit())
	game.changed.connect(_route)
	_route()

func _me() -> TowerController:return game.players[me]

func _process(delta: float) -> void:
	game.advance(delta)
	if game.phase == MultiMatch.Phase.ROOMS:
		var t: int = int(ceilf(maxf(0, game.time_left)))
		timer_label.text = "%d:%02d" % [t / 60, t % 60]

## Which page is on show for the phase.
func _route() -> void:
	if game.phase == MultiMatch.Phase.ROOMS:
		if is_instance_valid(battle_screen):remove_child(battle_screen);battle_screen.queue_free();battle_screen = null
		page.get_parent().show()
		if not is_instance_valid(content_screen):_render_rooms()
		return
	_close_room();guild_dialog.hide()
	if game.phase == MultiMatch.Phase.OVER and not is_instance_valid(battle_screen):_show_over();return
	if not is_instance_valid(battle_screen):
		page.get_parent().hide()
		battle_screen = MultiBattleScreen.new();battle_screen.game = game;battle_screen.me = me;add_child(battle_screen)
		battle_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		battle_screen.match_over.connect(func():call_deferred("_show_over"))
		BackgroundMusic.play(&"battle")

func _render_rooms() -> void:
	var state: RunState = _me().guild.state;var them: RunState = game.players[1 - me].guild.state
	heading.text = "라운드 %d" % game.round_no
	rival_label.text = "상대 HP %s · 유닛 %d" % [ArenaUI.hp(them.player_hp, them.player_max_hp), game.players[1 - me].guild.living_members().size()]
	for child in room_list.get_children():room_list.remove_child(child);child.queue_free()
	var floor: FloorState = state.tower.map.floors[-1]
	for id in floor.room_ids:
		var room: RoomState = state.tower.map.get_room(id)
		var kind: String = ArenaUI.EVENT_NAMES.get(room.event_type, RoomType.LABELS[room.room_type]) if room.room_type == RoomType.EVENT else RoomType.LABELS[room.room_type]
		var card := ArenaCard.new();card.card_type = "dungeon_room";card.title = kind;card.subtitle = "%d" % (room.lane + 1)
		card.kind = String(room.event_type) if room.room_type == RoomType.EVENT else String(room.room_type)
		card.status_text = "소비 완료" if room.consumed else "방문함" if room.visited else ""
		card.spent = room.consumed;card.text = kind;card.size_flags_vertical = Control.SIZE_EXPAND_FILL;card.custom_minimum_size.y = 56
		card.disabled = game.ready[me] or room.consumed
		ArenaUI.bind(card, _enter_room.bind(id));room_list.add_child(card)
	ready_button.text = "상대 대기 중" if game.ready[me] else "전투 준비"
	ready_button.disabled = game.ready[me]

func _enter_room(id: String) -> void:
	if is_instance_valid(content_screen) or game.phase != MultiMatch.Phase.ROOMS or game.ready[me]:return
	if _me().select_room(id) != TowerNavigationPolicy.Code.OK:return
	UiTransition.play("forward", TypeArt.room_word(_me().current_room()))
	page.get_parent().hide()
	content_screen = TowerContentScreen.new();content_screen.controller = _me();add_child(content_screen)
	content_screen.abandon_button.hide()
	content_screen.map_requested.connect(func():call_deferred("_leave_room"))
	content_screen.main_menu_requested.connect(func():leave_dialog.popup_centered())

func _leave_room() -> void:
	_close_room()
	if game.phase == MultiMatch.Phase.ROOMS:page.get_parent().show();_render_rooms()

func _close_room() -> void:
	if not is_instance_valid(content_screen):return
	remove_child(content_screen);content_screen.queue_free();content_screen = null
	var tower: TowerRunState = _me().guild.state.tower
	if game.phase == MultiMatch.Phase.ROOMS:_me().return_map()
	tower.selected_room_id = ""

func _open_guild() -> void:
	if game.phase == MultiMatch.Phase.ROOMS and not is_instance_valid(content_screen):guild_dialog.popup(ArenaUI.page_rect(self))

## The match's end: 승리 / 패배 / 무승부 and back to the main menu.
func _show_over() -> void:
	if is_instance_valid(battle_screen):remove_child(battle_screen);battle_screen.queue_free();battle_screen = null
	page.get_parent().hide()
	if is_instance_valid(over_page):return
	BackgroundMusic.play(&"victory" if game.winner == me else &"defeat")
	over_page = CenterContainer.new();over_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(over_page)
	var column := VBoxContainer.new();column.add_theme_constant_override("separation", 14);over_page.add_child(column)
	var title := Label.new();title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 34)
	title.text = "승리" if game.winner == me else "무승부" if game.winner == -1 else "패배"
	title.add_theme_color_override("font_color", ArenaUI.GOLD if game.winner == me else Color("dc8d7c"));column.add_child(title)
	var line := Label.new();line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.text = "라운드 %d · 남은 HP %s" % [game.round_no, ArenaUI.number(_me().guild.state.player_hp)];column.add_child(line)
	var home := Button.new();home.text = "메인으로";home.custom_minimum_size = Vector2(220, 52);ArenaUI.primary(home);ArenaUI.with_icon(home, "home");ArenaUI.bind(home, func():closed.emit());column.add_child(home)
