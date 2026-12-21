class_name MultiBattleScreen
extends RoomBattleScreen
## 멀티 대전 전투 준비 and battle: the round's cards and deployment (확정, or what is placed when
## the time runs out), the battle against the other player once both are set, and the result:
## the loser picks a reward (리롤 for gold) and 다음 라운드.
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

func _ready() -> void:
	guild = game.players[me].guild
	# Over the network both phones must play the same battle: no hand-cast 초월, no speed change.
	full_character_debug = not _networked()
	room = RoomState.new("pvp:%d" % game.round_no);room.floor_index = game.round_no - 1;room.source_run_id = guild.state.run_id
	_build_ui();begin_deployment()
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

func _networked() -> bool:return game.follower or game.remote >= 0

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
	if plan.entries().is_empty():status.text = "유닛을 배치하세요";return
	confirmed = true;management_dialog.hide()
	game.submit(me, _formation())

func _sync() -> void:
	if not is_inside_tree():return
	if game.phase == MultiMatch.Phase.BATTLE and not is_instance_valid(battle):_launch()
	if game.phase == MultiMatch.Phase.PREP or game.phase == MultiMatch.Phase.BATTLE and not is_instance_valid(battle):
		confirmed = game.ready[me]
		start_button.disabled = confirmed;start_button.text = "상대 대기 중" if confirmed else "확정"
	if is_instance_valid(battle) and battle.finished:_show_result()

func _launch() -> void:
	_end_trial_entry();_reset_ending();card_stage = false
	for icon in trans_row.get_children():trans_row.remove_child(icon);icon.queue_free()
	trans_press.clear()
	UiTransition.play("battle");BackgroundMusic.play(&"battle")
	battle = BattleManager.new();battle.auto_start = false;battle.view_team = me;board.add_child(battle)
	# The guest (team 1, standing on the right) sees the battle mirrored: its own side on the left, in blue.
	board.presentation.camera.mirror = me == 1
	if not game.launch(battle, game.battle_seed):
		board.remove_child(battle);battle.queue_free();battle = null
		status.text = "전투를 시작할 수 없습니다";return
	battle.battle_finished.connect(func(result):_room_finished(result, BattleSettlement.Status.APPLIED))
	board.battle = battle;board.editing = false
	for button in [start_button, clear_button, remove_button, restore_button]:button.disabled = true
	_refresh_roster();_update_room_hud()

func _room_finished(result: BattleResult, applied: BattleSettlement.Status) -> void:
	# The guest is team 1: its banner and music are the other way round.
	var reason: BattleEndReason.Value = result.end_reason
	if me == 1:result.end_reason = {BattleEndReason.Value.VICTORY: BattleEndReason.Value.DEFEAT, BattleEndReason.Value.DEFEAT: BattleEndReason.Value.VICTORY}.get(reason, reason)
	super._room_finished(result, applied)
	result.end_reason = reason
	_show_result()

func _show_result() -> void:
	if game.phase == MultiMatch.Phase.BATTLE:
		# The guest waits for the host's result.
		result_heading.text = "결과 확인 중";result_label.text = "";next_button.disabled = true;_render_reward();return
	var won: bool = game.last_winner == me;var draw: bool = game.last_winner == -1
	var mine: RunState = guild.state;var theirs: RunState = game.players[1 - me].guild.state
	result_heading.text = "승리!" if won else "무승부" if draw else "패배"
	result_label.text = "%.1f초\n내 HP %s%s · 상대 HP %s" % [battle.result.elapsed if battle.result != null else 0.0, ArenaUI.hp(mine.player_hp, mine.player_max_hp), " (-%d)" % game.hp_lost[me] if game.hp_lost[me] > 0 else "", ArenaUI.hp(theirs.player_hp, theirs.player_max_hp)]
	if not game.synergy_notes[me].is_empty():result_label.text += "\n" + " · ".join(game.synergy_notes[me])
	if game.phase == MultiMatch.Phase.RESULT:result_label.text += "\n다음 라운드 골드 +%s · 토큰 +%d" % [ArenaUI.number(game.round_pay[me].x), game.round_pay[me].y]
	if game.phase == MultiMatch.Phase.OVER:
		result_label.text += "\n대전 종료"
		next_button.text = "대전 결과";next_button.disabled = false
	else:
		var waiting: bool = game.ready[me]
		next_button.text = "상대 대기 중" if waiting else "다음 라운드"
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
	if game.phase == MultiMatch.Phase.OVER:match_over.emit();return
	game.next_ready(me)

func _process(delta: float) -> void:
	super._process(delta)
	retreat_button.hide()
	if board.editing and not confirmed:game.drafts[me] = _formation()
	# The result duel once the battle's own ending has played and the result is in.
	if is_instance_valid(battle) and battle.finished and not end_presenting and game.phase in [MultiMatch.Phase.RESULT, MultiMatch.Phase.OVER] and duel_round != game.round_no:
		duel_round = game.round_no
		var final: bool = game.phase == MultiMatch.Phase.OVER
		if final:game.set_meta("finale_shown", true)
		duel = MultiDuel.play(self, game, me, game.winner if final else game.last_winner, final)
		# The result card comes in (its banner again) once the duel is over.
		duel.finished.connect(func():result_banner.reveal("victory" if game.last_winner == me else "defeat"))
	if is_instance_valid(duel):result_panel.hide();result_overlay.hide()
	# The synergy list on the board's right edge keeps its room.
	chat_row.offset_right = -(synergy_tracker.size.x + 14) if synergy_tracker.visible else -8
	if title_label != null and title_label.visible:
		title_label.text = "라운드 %d" % game.round_no if game.phase == MultiMatch.Phase.PREP else "라운드 %d · 전투" % game.round_no
