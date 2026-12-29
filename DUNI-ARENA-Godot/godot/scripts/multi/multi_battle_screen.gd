class_name MultiBattleScreen
extends RoomBattleScreen
## 멀티 대전 전투 준비 and battle: the round's cards and deployment (확정, or what is placed when
## the time runs out), the battle against the other player once both are set, and the result:
## the loser picks a reward (리롤 for gold) and 다음 라운드. The result page shows the other
## players' icons: while their battles go on, one is tapped to watch its battle (관전).
signal match_over
var game: MultiMatch
var me: int = 0
var confirmed: bool = false
var title_label: Label
var reward_box: VBoxContainer
var management_dialog: AcceptDialog
var management_panel: GuildManagementPanel
var chat_row: HBoxContainer
## The round whose result duel has played.
var duel_round: int = 0
var duel: MultiDuel
## 마법 토큰 상점 (학회), as on the tower's result page.
var shop_button: Button
## The result page, laid out as the tower's: round and wallet on top, then a window with the
## mood behind it (gold for a win, red for a loss), the title, the picture, the numbers in an
## inset box, the loser's rewards and the actions.
var result_emblem: PanelEmblem
var result_art: ResultArt
var result_subtitle: Label
var result_lines: RichTextLabel
var result_page_title: Label
var fit_run: int = 0
## The other players' icons on the result page (tap: watch that player's battle).
var foes_row: HBoxContainer
## 관전: another pair's battle on the board, with its bar (돌아가기 · 다음 라운드) at the bottom.
var watch_battle: BattleManager
## The watched battle is one this phone runs (not a replay).
var watch_own: bool = false
var watch_bar: PanelContainer
var watch_label: Label
var watch_wait: Label
var watch_next: Button

func _ready() -> void:
	guild = game.players[me].guild
	# Over the network both phones must play the same battle: no hand-cast 초월, no speed change.
	full_character_debug = not _networked()
	room = RoomState.new("pvp:%d" % game.round_no);room.floor_index = game.round_no - 1;room.source_run_id = guild.state.run_id
	_build_ui();begin_deployment();_build_result_page()
	title_label = status.get_parent().get_child(0)
	title_label.add_theme_font_override("font", ArenaUI.heading_font());title_label.add_theme_font_size_override("font_size", 18);title_label.custom_minimum_size.y = 44
	var nav := HBoxContainer.new();title_label.add_child(nav);nav.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE);nav.offset_bottom = 44;nav.alignment = BoxContainer.ALIGNMENT_END
	nav.add_child(ArenaUI.nav_button("guild", _open_management))
	# The players' icons and 채팅 at the board's top corners.
	chat_row = MultiChat.row(self, game, me, Callable(), true);chat_row.z_index = 5;board.add_child(chat_row)
	chat_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE);chat_row.offset_left = 8;chat_row.offset_right = -8;chat_row.offset_top = 8
	management_dialog = AcceptDialog.new();management_dialog.title = "전투 전 정비";management_dialog.get_ok_button().text = "닫기";add_child(management_dialog)
	start_button.text = "확정"
	ArenaUI.bind(next_button, _next_round)
	character_debug_row.hide();retreat_button.hide()
	reward_box = VBoxContainer.new();reward_box.add_theme_constant_override("separation", 6)
	result_actions.get_parent().add_child(reward_box);result_actions.get_parent().move_child(reward_box, result_actions.get_index())
	shop_button = Button.new();shop_button.name = "MagicShop";shop_button.text = "마법 토큰 상점";shop_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER;shop_button.hide();ArenaUI.with_icon(shop_button, "magic_token", 18)
	ArenaUI.bind(shop_button, func():MagicShop.open(self, game.players[me]).bought.connect(_show_result))
	result_actions.get_parent().add_child(shop_button);result_actions.get_parent().move_child(shop_button, result_actions.get_index() + 1)
	# No battle speed in 멀티 대전.
	speed_row.hide()
	game.changed.connect(_sync)
	_sync()

func _networked() -> bool:return game.follower or not game.remotes.is_empty()

func _build_result_page() -> void:
	for control in [result_heading, result_scroll, result_actions, result_banner]:control.get_parent().remove_child(control)
	result_heading.show();result_banner.heading = null
	for child in result_overlay.get_children():result_overlay.remove_child(child);child.queue_free()
	result_overlay.color = ArenaUI.BACKGROUND
	var margin := MarginContainer.new();margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);result_overlay.add_child(margin);ArenaUI.safe_margin(margin)
	var page := VBoxContainer.new();margin.add_child(page)
	result_page_title = Label.new();result_page_title.custom_minimum_size.y = 44;result_page_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER;result_page_title.add_theme_font_override("font", ArenaUI.heading_font());result_page_title.add_theme_font_size_override("font_size", 19);page.add_child(result_page_title)
	var wallet := WalletBar.new();wallet.guild = guild;page.add_child(wallet)
	result_panel = PanelContainer.new();result_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL;result_panel.add_theme_stylebox_override("panel", ArenaUI.frame(ArenaUI.window_style()));page.add_child(result_panel)
	result_emblem = PanelEmblem.new();result_emblem.mode = "result";result_panel.add_child(result_emblem)
	var inset := MarginContainer.new();inset.add_theme_constant_override("margin_top", 10);inset.add_theme_constant_override("margin_bottom", 10);result_panel.add_child(inset)
	var column := VBoxContainer.new();column.name = "ResultColumn";column.add_theme_constant_override("separation", 10);column.size_flags_horizontal = Control.SIZE_SHRINK_CENTER;column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN;inset.add_child(column)
	result_banner.hide();column.add_child(result_banner)
	result_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;result_heading.add_theme_font_override("font", ArenaUI.heading_font());result_heading.add_theme_font_size_override("font_size", 44);column.add_child(result_heading)
	result_subtitle = Label.new();result_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;result_subtitle.add_theme_font_size_override("font_size", 14);result_subtitle.add_theme_color_override("font_color", ArenaUI.MUTED);column.add_child(result_subtitle)
	foes_row = HBoxContainer.new();foes_row.name = "Foes";foes_row.alignment = BoxContainer.ALIGNMENT_CENTER;foes_row.add_theme_constant_override("separation", 14);column.add_child(foes_row)
	result_art = ResultArt.new();result_art.custom_minimum_size = Vector2(260, 150);column.add_child(result_art)
	var box_center := CenterContainer.new();column.add_child(box_center)
	var box := PanelContainer.new();box.custom_minimum_size = Vector2(240, 0);var style := ArenaUI.card_style();style.content_margin_left = 14;style.content_margin_right = 14;style.content_margin_top = 6;style.content_margin_bottom = 6;box.add_theme_stylebox_override("panel", ArenaUI.frame(style));box_center.add_child(box)
	var lines := VBoxContainer.new();lines.alignment = BoxContainer.ALIGNMENT_CENTER;box.add_child(lines)
	result_lines = ResultLines.label(14);lines.add_child(result_lines)
	# result_label keeps the plain text (the box shows it with icons and colours).
	column.add_child(result_scroll);result_scroll.hide();column.add_child(result_actions)
	next_button.custom_minimum_size.x = 160;ArenaUI.with_icon(next_button, "play", 14, true)
	watch_bar = PanelContainer.new();watch_bar.name = "WatchBar";watch_bar.z_index = 60;watch_bar.add_theme_stylebox_override("panel", ArenaUI.frame(ArenaUI.card_style()));add_child(watch_bar);watch_bar.hide()
	watch_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE);watch_bar.offset_left = 8;watch_bar.offset_right = -8;watch_bar.offset_bottom = -8;watch_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# While the replay catches up (unseen): how far it is, in the middle of the field.
	watch_wait = Label.new();watch_wait.name = "WatchWait";watch_wait.z_index = 60;watch_wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;watch_wait.add_theme_font_size_override("font_size", 18);watch_wait.add_theme_constant_override("outline_size", 6);watch_wait.add_theme_color_override("font_outline_color", Color(0, 0, 0, .85));add_child(watch_wait);watch_wait.set_anchors_and_offsets_preset(Control.PRESET_CENTER);watch_wait.grow_horizontal = Control.GROW_DIRECTION_BOTH;watch_wait.grow_vertical = Control.GROW_DIRECTION_BOTH;watch_wait.hide()
	var bar := VBoxContainer.new();bar.add_theme_constant_override("separation", 6);watch_bar.add_child(bar)
	watch_label = Label.new();watch_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;watch_label.clip_text = true;watch_label.add_theme_font_size_override("font_size", 14);bar.add_child(watch_label)
	var buttons := HBoxContainer.new();buttons.add_theme_constant_override("separation", 8);bar.add_child(buttons)
	var back := Button.new();back.text = "결과 보기";back.custom_minimum_size.y = 48;back.size_flags_horizontal = Control.SIZE_EXPAND_FILL;ArenaUI.quiet(back);ArenaUI.bind(back, _stop_watch);buttons.add_child(back)
	watch_next = Button.new();watch_next.custom_minimum_size.y = 48;watch_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL;ArenaUI.primary(watch_next);ArenaUI.bind(watch_next, _watch_next);buttons.add_child(watch_next)

## The other players: icon, name and HP (탈락 when out; 관전 while their battle goes on).
func _render_foes() -> void:
	for child in foes_row.get_children():foes_row.remove_child(child);child.queue_free()
	var foe: int = game.opponent(me)
	for i in range(game.count):
		if i == me:continue
		var p: int = game.pair_of(i);var live: bool = game.can_watch(p) and not game.out[i]
		var cell := VBoxContainer.new();cell.add_theme_constant_override("separation", 2);cell.custom_minimum_size.x = 80;foes_row.add_child(cell)
		var icon := Button.new();icon.flat = true;icon.custom_minimum_size = Vector2(44, 44);icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER;icon.disabled = not live;cell.add_child(icon)
		var type: int = int(game.profiles[i].icon);var tone: Color = ArenaUI.DANGER if i == foe else ArenaUI.MUTED;var faded: bool = game.out[i]
		icon.draw.connect(func():
			if type in CharacterCatalog.playable():UnitIcon.draw_team(icon, Rect2(Vector2.ZERO, icon.size), type, tone, .35 if faded else .6 if icon.is_pressed() else 1.0)
			if game.is_bot(i):ChatBadge.bot_tag(icon, Rect2(Vector2.ZERO, icon.size)))
		if live:ArenaUI.bind(icon, _watch.bind(p))
		# One line under the icon: the name, then 관전 · 탈락 · its HP.
		var note := Label.new();note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;note.clip_text = true;note.custom_minimum_size.x = 80;note.add_theme_font_size_override("font_size", 11)
		note.text = "%s · %s" % [game.name_of(i), "탈락" if game.out[i] else "관전" if live else "HP %s" % ArenaUI.number(game.players[i].guild.state.player_hp)]
		note.add_theme_color_override("font_color", ArenaUI.GOLD if live else ArenaUI.MUTED);cell.add_child(note)

## 관전: pair `p`'s battle on the board in place of this player's (already over).
func _watch(p: int) -> void:
	if is_instance_valid(watch_battle) or not is_instance_valid(battle) or not battle.finished:return
	# A battle this phone runs unseen (bots only) is shown itself; another phone's is replayed here.
	var w: BattleManager = game.unseen_battle(p);watch_own = w != null
	if watch_own:w.reparent(board, false);w.set_physics_process(true);w.view_team = 0;game.watch_unseen(w, p)
	else:
		w = BattleManager.new();w.auto_start = false;w.view_team = 0;board.add_child(w)
		if not game.watch(w, p):board.remove_child(w);w.queue_free();return
	watch_battle = w;battle.hide();board.battle = w;board.presentation.camera.mirror = false;chat_row.hide()
	if is_instance_valid(duel):duel.queue_free()
	result_overlay.hide();watch_bar.show();_update_watch()
func _stop_watch() -> void:
	if not is_instance_valid(watch_battle):return
	game.stop_watching()
	# A battle this phone runs goes back to running unseen.
	if watch_own and is_instance_valid(game.stage):watch_battle.set_physics_process(false);watch_battle.reparent(game.stage, false);watch_battle.hide()
	else:board.remove_child(watch_battle);watch_battle.queue_free()
	watch_battle = null;watch_own = false
	if is_instance_valid(battle):battle.show();board.battle = battle
	board.presentation.camera.mirror = _team() == 1
	watch_bar.hide();watch_wait.hide();chat_row.show();result_overlay.show();_show_result()
func _update_watch() -> void:
	var p: int = game.watch_pair
	if p < 0 or p >= game.pairs.size():return
	var a: String = game.name_of(int(game.pairs[p].a));var b: String = game.name_of(int(game.pairs[p].b)) + (" 분신" if game.pairs[p].ghost else "")
	watch_label.text = "%s · %s vs %s%s" % ["관전" if game.watch_live else "관전 준비 중", a, b, " · 전투 종료" if watch_battle.finished else ""]
	watch_wait.visible = not game.watch_live;watch_wait.text = "관전 준비 중  %d%%" % roundi(game.watch_progress() * 100)
	match game.phase:
		MultiMatch.Phase.RESULT:
			if not game.rewards[me].is_empty():watch_next.text = "보상 선택";watch_next.disabled = false
			elif game.ready[me]:watch_next.text = "다른 플레이어 대기 중";watch_next.disabled = true
			else:watch_next.text = "다음 라운드";watch_next.disabled = false
		MultiMatch.Phase.OVER:watch_next.text = "대전 결과";watch_next.disabled = false
		_:watch_next.text = "다음 라운드";watch_next.disabled = true
## 다음 라운드 from the watch: a reward still to pick (or the match's end) goes back to the result.
func _watch_next() -> void:
	if game.phase == MultiMatch.Phase.RESULT and game.rewards[me].is_empty():game.next_ready(me);_update_watch();return
	_stop_watch()

## After layout the picture takes the height the page has left (so nothing scrolls).
static func _lowest(c: Control) -> float:
	var y: float = c.get_global_rect().end.y
	for child in c.get_children():
		if child is Control and child.visible:y = maxf(y, _lowest(child))
	return y
func _fit_result_art() -> void:
	fit_run += 1;var run: int = fit_run;var shown: int = 0
	for i in range(600):
		await get_tree().process_frame;await get_tree().process_frame
		if run != fit_run or not is_instance_valid(result_art):return
		if not result_art.is_visible_in_tree():continue
		shown += 1
		if shown > 30:return
		var free: float = result_overlay.get_global_rect().end.y - 40 - _lowest(result_art.get_parent())
		var next: float = clampf(result_art.custom_minimum_size.y + free, 60, minf(210, get_viewport_rect().size.x * .5))
		if absf(next - result_art.custom_minimum_size.y) >= 1:result_art.custom_minimum_size.y = next

## 길드: items and units before the battle (as the tower's deployment screen).
func _open_management() -> void:
	if not board.editing or confirmed:return
	if management_panel == null:
		management_panel = GuildManagementPanel.new();management_panel.controller = game.players[me];management_panel.prebattle_room = room;management_dialog.add_child(management_panel)
		management_panel.modified.connect(func():_refresh_roster();_update_room_hud())
	management_panel.show_tab("inventory");management_dialog.popup(ArenaUI.page_rect(self))

func _formation() -> Array:
	return plan.entries().map(func(e):return {"member_id": e.member_id, "position": e.position})

## 확정: this deployment goes in; the battle starts when the other player is set too.
func start_battle() -> void:
	if not board.editing or card_stage or confirmed or game.phase != MultiMatch.Phase.PREP:return
	# With nobody left to place, 확정 starts the battle anyway (it is lost).
	if plan.entries().is_empty() and not game.auto_formation(me).is_empty():status.text = "유닛을 배치하세요";return
	confirmed = true;management_dialog.hide()
	game.submit(me, _formation())

func _sync() -> void:
	if not is_inside_tree():return
	if game.phase == MultiMatch.Phase.BATTLE and not is_instance_valid(battle):_launch()
	if game.phase == MultiMatch.Phase.PREP or game.phase == MultiMatch.Phase.BATTLE and not is_instance_valid(battle):
		confirmed = game.ready[me]
		start_button.disabled = confirmed;start_button.text = ("다른 플레이어 대기 중" if game.count > 2 else "상대 대기 중") if confirmed else "확정"
	# The result came while this replay still runs (the phone that computed it has left): it ends here.
	if is_instance_valid(battle) and battle.started and not battle.finished and game.phase in [MultiMatch.Phase.RESULT, MultiMatch.Phase.OVER]:
		# The reason is told from team 0's side, as the battle itself does (team 1's banner is flipped later).
		var winner: int = -1 if game.last_winner == -1 else _team() if game.last_winner == me else 1 - _team()
		battle.finish_with_reason(BattleEndReason.Value.DRAW if winner < 0 else BattleEndReason.Value.VICTORY if winner == 0 else BattleEndReason.Value.DEFEAT, winner)
	if is_instance_valid(battle) and battle.finished:_show_result()

func _launch() -> void:
	_end_trial_entry();_reset_ending();card_stage = false
	for icon in trans_row.get_children():trans_row.remove_child(icon);icon.queue_free()
	trans_press.clear()
	UiTransition.play("battle");BackgroundMusic.play(&"battle")
	battle = BattleManager.new();battle.auto_start = false;battle.view_team = _team();board.add_child(battle)
	# Team 1 (standing on the right) sees the battle mirrored: its own side on the left, in blue.
	board.presentation.camera.mirror = _team() == 1
	if not game.launch(battle, game.battle_seed):
		board.remove_child(battle);battle.queue_free();battle = null
		status.text = "전투를 시작할 수 없습니다";return
	battle.battle_finished.connect(func(result):_room_finished(result, BattleSettlement.Status.APPLIED))
	board.battle = battle;board.editing = false
	for button in [start_button, clear_button, remove_button, restore_button]:button.disabled = true
	_refresh_roster();_update_room_hud()

## No 초월 in a 대전: a manual cast is not sent to the other phone (and only one side could charge it).
func _refresh_transcendence(_dt: float) -> void:trans_scroll.hide()
## This player's team in its battle (0: on the left).
func _team() -> int:
	var p: int = game.pair_of(me)
	return 1 if p >= 0 and int(game.pairs[p].b) == me and not game.pairs[p].ghost else 0
func _room_finished(result: BattleResult, applied: BattleSettlement.Status) -> void:
	# Team 1: its banner and music are the other way round.
	var reason: BattleEndReason.Value = result.end_reason
	if _team() == 1:result.end_reason = {BattleEndReason.Value.VICTORY: BattleEndReason.Value.DEFEAT, BattleEndReason.Value.DEFEAT: BattleEndReason.Value.VICTORY}.get(reason, reason)
	super._room_finished(result, applied)
	result.end_reason = reason
	_show_result()

func _show_result() -> void:
	if game.phase == MultiMatch.Phase.BATTLE:
		# The guest waits for the host's result.
		_render_foes()
		result_heading.text = "결과 대기 중" if game.count > 2 else "결과 확인 중";result_label.text = "";result_lines.text = "";result_art.key = ""
		result_subtitle.text = "다른 대전이 끝나면 결과가 나옵니다 · 아이콘을 눌러 관전" if game.count > 2 else ""
		result_heading.add_theme_color_override("font_color", ArenaUI.TEXT)
		next_button.text = "다음 라운드";next_button.disabled = true;_render_reward();return
	_render_foes()
	var over: bool = game.phase == MultiMatch.Phase.OVER
	var won: bool = (game.winner if over else game.last_winner) == me;var draw: bool = not over and game.last_winner == -1
	var foe: int = game.opponent(me)
	var mine: RunState = guild.state;var theirs: RunState = game.players[foe if foe >= 0 else 1 - me].guild.state
	# Out of the match while the others play on: its place.
	var gone: bool = game.out[me] and not over
	result_page_title.text = "라운드 %d · 결과" % game.round_no
	result_heading.text = ("대전 승리!" if won else "대전 패배" if game.count == 2 else "%d위" % game.places[me]) if over else "%d위 · 탈락" % game.places[me] if gone else "무승부" if draw else "전투 승리!" if won else "전투 패배"
	var tint: Color = ArenaUI.GOLD if won else ArenaUI.MUTED if draw else ArenaUI.DANGER
	result_heading.add_theme_color_override("font_color", tint)
	result_subtitle.text = "%.1f초" % (battle.result.elapsed if battle.result != null else 0.0) + (" · 대전 종료" if over else "")
	result_art.key = "victory" if won else "" if draw else "defeat";result_art.icon = "battle";result_art.accent = tint;result_art.queue_redraw()
	result_emblem.tint = Color("f0d490") if won else Color("8a96c8");result_emblem.mood = "gold" if won else "" if draw else "red"
	result_panel.add_theme_stylebox_override("panel", ArenaUI.frame(ArenaUI.window_style(Color("a88a4a") if won else ArenaUI.WINDOW_RIM)))
	var lines: PackedStringArray = ["내 HP %s%s · %s HP %s" % [ArenaUI.number(mine.player_hp), " -%d" % game.hp_lost[me] if game.hp_lost[me] > 0 else "", "분신" if game.fights_ghost(me) else "상대", ArenaUI.number(theirs.player_hp)]]
	if game.phase == MultiMatch.Phase.RESULT and not gone:lines.append("골드 +%s · 토큰 +%d" % [ArenaUI.number(game.round_pay[me].x), game.round_pay[me].y])
	if not game.synergy_notes[me].is_empty():lines.append(" · ".join(game.synergy_notes[me]))
	result_label.text = "\n".join(lines)
	result_lines.text = ResultLines.bbcode(result_label.text, 14, 2, get_viewport_rect().size.x - 100, 14)
	# The loser's reward cards take the picture's room (nothing scrolls).
	var picking: bool = game.phase == MultiMatch.Phase.RESULT and not game.rewards[me].is_empty()
	result_art.visible = not picking
	foes_row.get_parent().add_theme_constant_override("separation", 6 if picking else 10)
	_fit_result_art()
	if over or gone:
		next_button.text = "대전 결과";next_button.disabled = false
	else:
		var waiting: bool = game.ready[me]
		next_button.text = ("다른 플레이어 대기 중" if game.count > 2 else "상대 대기 중") if waiting else "다음 라운드"
		next_button.disabled = waiting or not game.rewards[me].is_empty()
	_render_reward()

## The loser's reward: pick one, or 리롤 for gold first.
func _render_reward() -> void:
	shop_button.custom_minimum_size = Vector2(minf(420, get_viewport_rect().size.x - 56), 48)
	shop_button.visible = game.phase == MultiMatch.Phase.RESULT and SynergyCatalog.magic_shop(guild.state).get("open", false)
	for child in reward_box.get_children():reward_box.remove_child(child);child.queue_free()
	if game.phase != MultiMatch.Phase.RESULT or game.rewards[me].is_empty():return
	reward_box.custom_minimum_size.x = minf(420, get_viewport_rect().size.x - 56)
	var row := ItemRewardRow.new();row.with_stats = false;reward_box.add_child(row)
	row.setup(game.rewards[me], &"", ItemRewards.run_odds(game.players[me].guild.state, game.round_no - 1))
	row.picked.connect(func(kind):game.pick_reward(me, kind))
	var cost: int = game.reroll_cost(me)
	# 리롤 is a small price chip under the cards, right-aligned.
	var reroll := Button.new();reroll.name = "RewardReroll";reroll.custom_minimum_size.y = 40;reroll.size_flags_horizontal = Control.SIZE_SHRINK_END;reward_box.add_child(reroll)
	ArenaUI.price_button(reroll, "리롤", "gold", cost);reroll.disabled = guild.state.gold < cost
	ArenaUI.bind(reroll, func():game.reroll_reward(me))

func _next_round() -> void:
	if game.phase == MultiMatch.Phase.OVER or game.out[me]:match_over.emit();return
	game.next_ready(me)

func _process(delta: float) -> void:
	super._process(delta)
	retreat_button.hide()
	if board.editing and not confirmed:game.drafts[me] = _formation()
	# The result duel once the battle's own ending has played and the result is in.
	if is_instance_valid(watch_battle):
		# The board keeps showing the watched battle (this player's own ending has played).
		# Shown once the replay has reached where the battle is now.
		result_overlay.hide();result_panel.hide();board.presentation.visible = game.watch_live;_update_watch()
	elif is_instance_valid(battle) and battle.finished and not end_presenting and game.phase in [MultiMatch.Phase.RESULT, MultiMatch.Phase.OVER] and duel_round != game.round_no:
		duel_round = game.round_no
		var final: bool = game.phase == MultiMatch.Phase.OVER
		if final:game.set_meta("finale_shown", true)
		duel = MultiDuel.play(self, game, me, game.winner if final and game.count == 2 else game.last_winner, final and game.count == 2)
		# The result card comes in (its banner again) once the duel is over.
		duel.finished.connect(func():result_banner.reveal("victory" if game.last_winner == me else "defeat"))
	if is_instance_valid(duel):result_panel.hide();result_overlay.hide()
	# The synergy list on the board's right edge keeps its room.
	chat_row.offset_right = -(synergy_tracker.size.x + 14) if synergy_tracker.visible else -8
	if title_label != null and title_label.visible:
		title_label.text = "라운드 %d" % game.round_no if game.phase == MultiMatch.Phase.PREP else "라운드 %d · 전투" % game.round_no
