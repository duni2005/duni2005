class_name MultiScreen
extends TowerScreen
## 멀티 대전 (단계 1, against the bot): the round's five rooms on the tower's own map (the same
## room entry, music and room screens) with 전투 준비, the opponent's info and 채팅, then
## MultiBattleScreen for cards, deployment, the battle and the result.
signal closed
var game: MultiMatch
var me: int = 0
## The time left (rooms and 전투 준비), over every room, event and window.
var clock_window: Window
var clock_box: PanelContainer
var clock_label: Label
var ready_button: Button
var rival_dialog: AcceptDialog
var rival_box: VBoxContainer
var pvp_screen: MultiBattleScreen
var over_page: CenterContainer
var leave_dialog: ConfirmationDialog
var shown_round: int = 0
## A line under the match result (상대가 나갔습니다).
var over_note: String = ""
## While a phone is off the line (MultiNet.link): shown in place of the clock.
var link_note: String = ""

func _enter_tree() -> void:WalletBar.show_interest = true
func _exit_tree() -> void:WalletBar.show_interest = false
func _ready() -> void:
	if game == null:
		game = MultiMatch.new(Time.get_ticks_usec());game.bot = MultiBot.new();game.bot.act(game)
		var types: Array = CharacterCatalog.playable();game.set_profile(game.bot.index, types[randi() % types.size()], "봇")
	controller = game.players[me];resume_saved = true
	# The host's battles with no person in them run unseen under this screen.
	game.stage = self
	var mine: Dictionary = MultiNet.saved_profile();game.set_profile(me, mine.icon, mine.name)
	super._ready()
	# The clock is its own small window so it stays above every dialog and content page.
	clock_window = Window.new();clock_window.borderless = true;clock_window.transparent = true;clock_window.transparent_bg = true;clock_window.unfocusable = true;clock_window.always_on_top = true;clock_window.wrap_controls = true;clock_window.unresizable = true;add_child(clock_window)
	clock_box = PanelContainer.new();clock_box.mouse_filter = Control.MOUSE_FILTER_IGNORE;clock_window.add_child(clock_box)
	var style: StyleBoxFlat = ArenaUI.box(Color(0, 0, 0, .72), ArenaUI.GOLD);style.set_corner_radius_all(10);style.content_margin_left = 10;style.content_margin_right = 10;style.content_margin_top = 1;style.content_margin_bottom = 1
	clock_box.add_theme_stylebox_override("panel", style)
	clock_label = Label.new();clock_label.add_theme_font_size_override("font_size", 13);clock_box.add_child(clock_label)
	ready_button = Button.new();ready_button.custom_minimum_size.y = 52;ArenaUI.primary(ready_button);ArenaUI.bind(ready_button, func():game.rooms_ready(me);_refresh_ready())
	body.add_child(ready_button);body.move_child(ready_button, map_scroll.get_index() + 1)
	# The players' icons and 채팅 over 전투 준비 (the opponent's icon opens its info).
	var chat: HBoxContainer = MultiChat.row(self, game, me, _open_rival, false, true);body.add_child(chat);body.move_child(chat, ready_button.get_index())
	# The tower's run menu: only leaving the match.
	new_button.hide();abandon_button.hide()
	var leave: Button = make_button(new_button.get_parent(), "대전 포기", func():menu_dialog.hide();leave_dialog.popup_centered());ArenaUI.danger(leave)
	leave_dialog = ConfirmationDialog.new();leave_dialog.title = "대전 포기";leave_dialog.dialog_text = "대전을 포기하고 나갈까요?";leave_dialog.ok_button_text = "나가기";leave_dialog.cancel_button_text = "취소";add_child(leave_dialog);ArenaUI.confirm(leave_dialog, self, true)
	leave_dialog.confirmed.connect(func():closed.emit())
	rival_dialog = AcceptDialog.new();rival_dialog.title = "상대 정보";rival_dialog.get_ok_button().text = "닫기";add_child(rival_dialog);ArenaModalBackdrop.new().connect_window(rival_dialog, self)
	rival_box = VBoxContainer.new();rival_box.add_theme_constant_override("separation", 8);rival_dialog.add_child(rival_box)
	game.changed.connect(_route)
	_route()

func _process(dt: float) -> void:
	game.advance(dt)
	var state: TowerRunState = controller.guild.state.tower
	# A round's floor is no tower floor: no conquest or stair shows.
	for floor in state.map.floors:known_floors[floor.floor_index] = true
	known_unlocked = state.unlocked_floor
	super._process(dt)
	# A room's page: the opponent's icon (and its chat) beside 유닛 / 인벤토리.
	if is_instance_valid(content_screen) and not content_screen.has_meta("chat") and game.opponent(me) >= 0:
		content_screen.set_meta("chat", true)
		var rival := ChatBadge.make(game, game.opponent(me), false, true, 1, _open_rival.bind(game.opponent(me)), ArenaUI.TOUCH);var top: Node = content_screen.guild_button.get_parent()
		top.add_child(rival);top.move_child(rival, content_screen.guild_button.get_index())
	var t: int = int(ceilf(maxf(0, game.time_left)))
	clock_window.visible = game.phase in [MultiMatch.Phase.ROOMS, MultiMatch.Phase.PREP] and not game.out[me] or not link_note.is_empty()
	clock_label.text = link_note if not link_note.is_empty() else "%s %d:%02d" % ["방" if game.phase == MultiMatch.Phase.ROOMS else "배치", t / 60, t % 60]
	clock_label.add_theme_color_override("font_color", Color("ff6b6b") if t <= 10 or not link_note.is_empty() else ArenaUI.GOLD)
	clock_window.size = Vector2i(clock_box.get_combined_minimum_size())
	clock_window.position = Vector2i(int((get_viewport_rect().size.x - clock_window.size.x) / 2), maxi(0, int(body.get_child(0).global_position.y) - 8))

## A new round opens on its own banner (the tower's chapter title shot).
func _chapter_banner(_chapter: int, cleared: bool) -> void:
	if fx == null or cleared or shown_round == game.round_no:return
	shown_round = game.round_no
	if game.round_no % 2 == 0 and not game.out[me]:_payday(true, "round:%d" % game.round_no)
	fx.enqueue({"kind": "chapter", "key": "round:%d:%d" % [game.round_no, Time.get_ticks_msec()], "kicker": "ROUND %d" % game.round_no, "title": "라운드 %d" % game.round_no, "detail": ""})

func show_map() -> void:
	super.show_map()
	# Out of a 투기장 fight the round's 전투 준비 had to wait for.
	if game.phase == MultiMatch.Phase.PREP and not is_instance_valid(pvp_screen) and not game.out[me]:
		game.leave_arena(me);_route();return
	var heading: Label = body.find_child("TowerHeading", true, false)
	if heading != null:heading.text = "라운드 %d" % game.round_no;heading.clip_text = true
	_refresh_ready()
	if shown_round != game.round_no and watched_run == controller.guild.state.run_id:_chapter_banner(0, false)

func _refresh_map_cards() -> void:
	super._refresh_map_cards()
	map_scroll.title = "라운드 %d" % game.round_no;map_scroll.progress = ""
	map_scroll.set_stairs(false);map_scroll.reward_button.hide()

## 메인화면 from a room or the unit window: leaving the match asks first.
func _main_menu() -> void:leave_dialog.popup_centered()

func _refresh_ready() -> void:
	if ready_button == null:return
	ready_button.text = ("다른 플레이어 대기 중" if game.count > 2 else "상대 대기 중") if game.ready[me] else "전투 준비"
	ready_button.disabled = game.ready[me] or game.phase != MultiMatch.Phase.ROOMS

func select_room(id: String) -> void:
	if game.phase != MultiMatch.Phase.ROOMS or game.ready[me]:return
	super.select_room(id)

## Another player (this round's opponent by default): HP, gold, tokens and units. With more
## players, a row of names on top switches between them (이번 상대 · 분신 · 탈락 marked).
func _open_rival(i: int = -1) -> void:
	if i < 0:i = game.opponent(me)
	if i < 0:i = (me + 1) % game.count
	for child in rival_box.get_children():rival_box.remove_child(child);child.queue_free()
	ArenaUI.dialog_header(rival_dialog, rival_box, "플레이어 정보" if game.count > 2 else "상대 정보")
	if game.count > 2:
		var names := HBoxContainer.new();names.add_theme_constant_override("separation", 6);rival_box.add_child(names)
		for k in range(game.count):
			if k == me:continue
			var pick := Button.new();pick.text = game.name_of(k);pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL;pick.clip_text = true;pick.custom_minimum_size.y = 40;pick.add_theme_font_size_override("font_size", 13)
			ArenaUI.quiet(pick, k == i);ArenaUI.bind(pick, _open_rival.bind(k));names.add_child(pick)
	var other: GuildManager = game.players[i].guild;var state: RunState = other.state
	var line := Label.new();line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var mark: String = "탈락 · %d위" % game.places[i] if game.out[i] else ("이번 상대 (분신)" if game.fights_ghost(me) else "이번 상대") if i == game.opponent(me) else ""
	if game.count == 2 and game.is_bot(i):mark = game.name_of(i)
	line.text = ("%s\n" % mark if not mark.is_empty() and (game.count > 2 or game.is_bot(i)) else "") + "플레이어 HP %s · 골드 %s · 토큰 %d" % [ArenaUI.hp(state.player_hp, state.player_max_hp), ArenaUI.number(state.gold), state.tokens];rival_box.add_child(line)
	var scroll := ScrollContainer.new();scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;scroll.custom_minimum_size = Vector2(mini(330, int(get_viewport_rect().size.x) - 60), 200);rival_box.add_child(scroll)
	var grid := HFlowContainer.new();grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL;grid.add_theme_constant_override("h_separation", 6);grid.add_theme_constant_override("v_separation", 6);scroll.add_child(grid)
	for member in other.all_members():
		var card := ArenaCard.new();card.card_type = "mini_member";card.custom_minimum_size = Vector2(76, 90)
		card.show_member(other, member);card.subtitle = "Lv.%d" % member.level;card.mouse_filter = Control.MOUSE_FILTER_IGNORE;grid.add_child(card)
	rival_dialog.popup_centered(Vector2i(mini(360, int(get_viewport_rect().size.x) - 24), 0))

## Which page is on show for the phase.
func _route() -> void:
	# Out of the match while the others play on: the place page (it stays once shown).
	if game.out[me] and not is_instance_valid(pvp_screen) or is_instance_valid(over_page):
		if is_instance_valid(content_screen):remove_child(content_screen);content_screen.queue_free();content_screen = null
		guild_dialog.hide();rival_dialog.hide();_show_over();return
	if game.phase == MultiMatch.Phase.ROOMS:
		if is_instance_valid(pvp_screen):
			remove_child(pvp_screen);pvp_screen.queue_free();pvp_screen = null
			show_map()
		_refresh_ready()
		return
	# 투기장: its fight (and result) first; back on the map, 전투 준비 follows (show_map).
	if game.phase == MultiMatch.Phase.PREP and game.in_arena(me):return
	if is_instance_valid(content_screen):remove_child(content_screen);content_screen.queue_free();content_screen = null
	controller.guild.state.tower.selected_room_id = ""
	guild_dialog.hide();rival_dialog.hide()
	if game.phase == MultiMatch.Phase.OVER and not is_instance_valid(pvp_screen):_show_over();return
	if not is_instance_valid(pvp_screen):
		body.get_parent().hide()
		pvp_screen = MultiBattleScreen.new();pvp_screen.game = game;pvp_screen.me = me;add_child(pvp_screen)
		pvp_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pvp_screen.match_over.connect(func():call_deferred("_show_over"))
		UiTransition.play("forward", TypeArt.word(&"battle"));BackgroundMusic.play(&"battle")

## The match's end: 승리 / 패배 / 무승부 and back to the main menu.
func _show_over() -> void:
	if is_instance_valid(pvp_screen):remove_child(pvp_screen);pvp_screen.queue_free();pvp_screen = null
	body.get_parent().hide()
	if is_instance_valid(over_page):
		_over_lines();return
	BackgroundMusic.play(&"victory" if game.winner == me else &"defeat")
	over_page = CenterContainer.new();over_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(over_page)
	var column := VBoxContainer.new();column.add_theme_constant_override("separation", 14);over_page.add_child(column)
	var title := Label.new();title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 34)
	over_title = title;column.add_child(title)
	over_line = Label.new();over_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;over_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;over_line.custom_minimum_size.x = minf(320, get_viewport_rect().size.x - 40);column.add_child(over_line)
	_over_lines()
	var home := Button.new();home.text = "확인";home.custom_minimum_size = Vector2(220, 52);ArenaUI.primary(home);ArenaUI.bind(home, func():closed.emit());column.add_child(home)
	# A match that ended without a last battle (a player left, or had no unit) still gets its finale.
	if not game.has_meta("finale_shown") and game.count == 2:game.set_meta("finale_shown", true);MultiDuel.play(self, game, me, game.winner, true)
var over_title: Label
var over_line: Label
## The place page's title and lines: 승리 / 패배 (two players) or the place; while the others still
## play, a note (the host's phone runs their match).
func _over_lines() -> void:
	if not is_instance_valid(over_title):return
	var place: int = game.places[me];var done: bool = game.phase == MultiMatch.Phase.OVER
	if game.count == 2:over_title.text = "승리" if game.winner == me else "무승부" if game.winner == -1 else "패배"
	else:over_title.text = "1위 · 승리" if game.winner == me else "%d위" % place if place > 0 else "대전 종료"
	over_title.add_theme_color_override("font_color", ArenaUI.GOLD if game.winner == me else Color("dc8d7c"))
	var lines: Array = ["라운드 %d · 남은 HP %s" % [game.round_no, ArenaUI.number(controller.guild.state.player_hp)]]
	if not done and not game.follower and not game.remotes.is_empty():lines.append("다른 플레이어가 아직 대전 중입니다. 나가면 다음 플레이어가 방장을 이어받습니다.")
	elif not done:lines.append("다른 플레이어가 아직 대전 중입니다")
	if not over_note.is_empty():lines.append(over_note)
	over_line.text = "\n".join(lines)
