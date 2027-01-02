class_name RoomBattleScreen
extends DeploymentScreen
## Phase8 debug room, all type creation and manual transcendence; no tower map.
## The run ended with this battle (player HP 0 or no living guild member): no defeat cinematic.
signal run_failed
@export var full_character_debug: bool = true
var character_select: OptionButton
var character_debug_row: Control
var trans_scroll: ScrollContainer
var trans_row: HBoxContainer
var trans_press: Dictionary = {}
var trans_cutin: PanelContainer
var trans_cutin_label: Label
var room: RoomState
var session: RoomBattleSession
var retreat_button: Button
## Seconds held on 후퇴 (-1 when not held); reaching HOLD retreats.
var retreat_hold: float=-1.0
const HOLD: float=.6
var room_hud: WalletBar
var turning_panel: TurningPointPanel
var ai_debug_panel: PanelContainer
var ai_debug_label: Label
var ai_debug_actor: String = ""
var deployment_legend: Control
var debug_enabled: bool=false
var debug_button: Button
var selected_details: Label
var result_panel: PanelContainer
var result_label: Label
var result_icon: String="crown"
var result_banner: BattleResultBanner
var battle_cue: BattleCueOverlay
var passive_strip: PassiveStrip
var result_heading: Label
var arena_home: Node
var arena_index: int
var desktop_dock: bool=false
var feedback: Label
var speed_row: HBoxContainer
var speed_buttons: Dictionary={}
var battle_toolbar: HBoxContainer
var pause_button: Button
var watch_paused: bool=false
var watch_physics_before: bool=true
var watch_presentation_before: bool=true
var actions_home: Control
var result_overlay: ColorRect
var result_scroll: ScrollContainer
var result_actions: HBoxContainer
var stats_button: Button
var stats_dialog: AcceptDialog
var end_sequence: BattleCinematicState
var end_overlay: RetreatPresentation
var end_presenting: bool=false
var end_board_height: float=0
var last_end_id: String=""
## 전투 전 카드 선택: shown before deployment while the guild owns cards; 확정 hands over to
## deployment, "카드 다시 고르기" comes back until the battle starts.
var card_stage: bool=false
## Which bottom set is on show while deploying: 1 card choice, 0 deployment, -1 neither. A change
## plays the stage motion (rows rise in, cards turn over one after another).
var stage_shown: int=-1
var loadout_panel: CardLoadoutPanel
var recards_button: Button

func _build_ui() -> void:
	if OS.has_feature("web"):ArenaUI.fit_window(get_tree().root)
	super._build_ui()
	arena_home=board.get_parent();arena_index=board.get_index()
	actions_home=start_button.get_parent()
	tools_row.reparent(arena_home)
	ai_debug_panel=PanelContainer.new();ai_debug_panel.z_index=10;ai_debug_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE;board.add_child(ai_debug_panel)
	ai_debug_label=Label.new();ai_debug_label.mouse_filter=Control.MOUSE_FILTER_IGNORE;ai_debug_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;ai_debug_label.add_theme_font_size_override("font_size",11);ai_debug_panel.add_child(ai_debug_label);ai_debug_panel.hide()
	board.battle_unit_selected.connect(func(actor_id):ai_debug_actor=actor_id;_select_from_field(actor_id);_refresh_selected())

	var column: VBoxContainer = status.get_parent()
	column.get_child(0).text = "전투 준비 · 길드원 배치"
	room_hud = WalletBar.new();room_hud.guild=guild
	room_hud.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	room_hud.custom_minimum_size.y = 70
	room_hud.trial_pressed.connect(func(id: StringName,at: Vector2):TrialPopup.show(self,[id],at))
	board.presentation.trial_pinged.connect(room_hud.ping_trial);board.presentation.wallet=room_hud
	column.add_child(room_hud)
	column.move_child(room_hud, 2)
	character_debug_row=HFlowContainer.new()
	column.add_child(character_debug_row);column.move_child(character_debug_row,3)
	character_select=OptionButton.new()
	for type in range(CharacterCatalog.NAMES.size()):character_select.add_item("%02d %s" % [type,guild.definition(type).display_name],type)
	character_debug_row.add_child(character_select)
	_button(character_debug_row,"길드원 생성",_debug_create_member)
	_button(character_debug_row,"테스트 적 추가",_debug_create_enemy)
	trans_scroll=ScrollContainer.new();trans_scroll.set_meta("hold_drag",true);trans_scroll.custom_minimum_size.y=58
	trans_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(trans_scroll);column.move_child(trans_scroll,board.get_index());trans_row=HBoxContainer.new();trans_row.add_theme_constant_override("separation",6);trans_scroll.add_child(trans_row)
	# The placing field is not cut to the board (DeploymentBoard): the title and wallet rows above it
	# are drawn over a zoomed field.
	for row in column.get_children():
		if row.get_index() < board.get_index() and row is CanvasItem:row.z_index = 1
	trans_cutin=PanelContainer.new();add_child(trans_cutin)
	trans_cutin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	trans_cutin.offset_left=12;trans_cutin.offset_top=-155;trans_cutin.offset_right=260;trans_cutin.offset_bottom=-12
	var style:=StyleBoxFlat.new();style.bg_color=Color(.25,.1,.4,.8);style.content_margin_left=20;style.content_margin_top=10
	trans_cutin.add_theme_stylebox_override("panel",style);trans_cutin.mouse_filter=Control.MOUSE_FILTER_IGNORE
	trans_cutin_label=Label.new();trans_cutin_label.add_theme_font_size_override("font_size",30);trans_cutin.add_child(trans_cutin_label);trans_cutin.visible=false
	# Retreat is held down (HOLD seconds) so a stray tap cannot end the fight; a tap says so.
	retreat_button = _button(start_button.get_parent(), "후퇴 · 20초 이후", func():
		if retreat_hold<0:ArenaToast.show_text(get_tree(),"길게 눌러 후퇴합니다")
		retreat_hold=-1.0)
	ArenaUI.danger(retreat_button)
	ArenaUI.why(retreat_button,"전투 20초 이후 후퇴할 수 있습니다")
	retreat_button.button_down.connect(func():retreat_hold=0.0)
	retreat_button.button_up.connect(func():retreat_hold=-1.0 if retreat_hold<HOLD else retreat_hold;retreat_button.queue_redraw())
	retreat_button.draw.connect(func():
		if retreat_hold>0 and retreat_hold<HOLD:retreat_button.draw_rect(Rect2(Vector2(4,retreat_button.size.y-6),Vector2((retreat_button.size.x-8)*retreat_hold/HOLD,3)),ArenaUI.DANGER))
	retreat_button.disabled = true
	battle_toolbar=HBoxContainer.new();battle_toolbar.custom_minimum_size.y=44;actions_home.add_child(battle_toolbar)
	pause_button=Button.new();pause_button.text="Ⅱ";pause_button.add_theme_font_size_override("font_size",18);pause_button.custom_minimum_size=Vector2(ArenaUI.TOUCH,ArenaUI.TOUCH);ArenaUI.bind(pause_button,_toggle_watch_pause);ArenaUI.quiet(pause_button);battle_toolbar.add_child(pause_button)
	var leading_space:=Control.new();leading_space.size_flags_horizontal=Control.SIZE_EXPAND_FILL;battle_toolbar.add_child(leading_space)
	speed_row=HBoxContainer.new();speed_row.add_theme_constant_override("separation",4);battle_toolbar.add_child(speed_row)
	for speed in [1,2,4]:
		var choice:=Button.new();choice.text="%d×"%speed;choice.toggle_mode=true;choice.custom_minimum_size=Vector2(40,ArenaUI.TOUCH);choice.add_theme_font_size_override("font_size",14);ArenaUI.bind(choice,func():if is_instance_valid(battle):battle.clock.set_speed(float(speed)));speed_row.add_child(choice);speed_buttons[speed]=choice
		ArenaUI.tab(choice)
	var space:=Control.new();space.size_flags_horizontal=Control.SIZE_EXPAND_FILL;battle_toolbar.add_child(space);retreat_button.reparent(battle_toolbar);retreat_button.custom_minimum_size.x=104;retreat_button.add_theme_font_size_override("font_size",13)
	next_button.text = "같은 방 재도전"
	deployment_legend = column.get_child(board.get_index()+1)
	var aim_overlay:=TranscendenceOverlay.new();aim_overlay.screen=self;add_child(aim_overlay)
	turning_panel = TurningPointPanel.new()
	turning_panel.name = "TurningPointPanel";turning_panel.board = board
	# Tutorial: the first enemy strategy badge over a head on the field.
	TutorialTargets.provide("enemy_strategy_badge",func():
		if not is_instance_valid(board.battle) or not board.is_visible_in_tree():return Rect2()
		var rows: Array=EnemyStrategyView.layout(board.battle,board.presentation.parent_transform,board.get_theme_default_font())
		if rows.is_empty():return Rect2()
		var xf: Transform2D=board.get_global_transform();return Rect2(xf*rows[0][2].position,rows[0][2].size*xf.get_scale()),self)
	debug_button=_button(start_button.get_parent(),"개발 정보 OFF",toggle_debug);debug_button.hide()
	selected_details=Label.new();selected_details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;column.add_child(selected_details);selected_details.hide()
	feedback=Label.new();feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;feedback.max_lines_visible=2;feedback.mouse_filter=Control.MOUSE_FILTER_IGNORE;feedback.add_theme_font_size_override("font_size",12);feedback.add_theme_color_override("font_color",ArenaUI.GOLD);board.add_child(feedback);feedback.hide()
	result_overlay=ColorRect.new();result_overlay.name="BattleResultOverlay";result_overlay.color=Color(0,0,0,.68);result_overlay.z_index=20;result_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(result_overlay)
	var result_margin:=MarginContainer.new();result_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);result_overlay.add_child(result_margin);ArenaUI.safe_margin(result_margin)
	var center:=CenterContainer.new();result_margin.add_child(center)
	result_panel=PanelContainer.new();center.add_child(result_panel);var result_column:=VBoxContainer.new();result_column.add_theme_constant_override("separation",12);result_panel.add_child(result_column)
	# The title rides the banner's ribbon; the heading label only holds its text.
	result_banner=BattleResultBanner.new();result_column.add_child(result_banner)
	result_heading=Label.new();result_heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;result_heading.add_theme_font_size_override("font_size",24);result_column.add_child(result_heading);result_heading.hide();result_banner.heading=result_heading
	# The numbers sit in an inset card under the ribbon.
	var result_card:=PanelContainer.new();result_card.add_theme_stylebox_override("panel",ArenaUI.frame(ArenaUI.card_style()));result_column.add_child(result_card)
	result_scroll=ScrollContainer.new();result_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;result_card.add_child(result_scroll)
	result_label=Label.new();result_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;result_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;result_label.add_theme_font_size_override("font_size",14);result_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;result_scroll.add_child(result_label)
	result_actions=HBoxContainer.new();result_actions.alignment=BoxContainer.ALIGNMENT_CENTER;result_actions.add_theme_constant_override("separation",10);result_column.add_child(result_actions)
	stats_button=Button.new();stats_button.text="통계";stats_button.custom_minimum_size=Vector2(96,48);stats_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;ArenaUI.quiet(stats_button);ArenaUI.bind(stats_button,_open_stats);result_actions.add_child(stats_button)
	ArenaUI.primary(next_button);next_button.custom_minimum_size.y=48
	result_panel.hide();result_overlay.hide()
	column.add_child(turning_panel)
	column.move_child(turning_panel, deployment_legend.get_index())
	battle_cue=BattleCueOverlay.new();battle_cue.board=board;add_child(battle_cue)
	# Passive strategy cards on in this battle: icons down the board's left edge.
	passive_strip=PassiveStrip.new();passive_strip.name="PassiveStrip";passive_strip.position=Vector2(6,40);board.add_child(passive_strip)
	var kill_feed:=KillFeed.new();kill_feed.board=board;kill_feed.status=status;add_child(kill_feed)
	end_overlay=RetreatPresentation.new();add_child(end_overlay)
	loadout_panel=CardLoadoutPanel.new();loadout_panel.name="CardLoadout";arena_home.add_child(loadout_panel);loadout_panel.hide()
	loadout_panel.confirmed.connect(func():card_stage=false;_fit_sortie();_refresh_roster())
	recards_button=_button(actions_home,"카드 다시 고르기",func():card_stage=true;loadout_panel.chosen.assign(guild.state.card_loadout);loadout_panel.render())
	ArenaUI.quiet(recards_button);recards_button.add_theme_font_size_override("font_size",12);ArenaUI.with_icon(recards_button,"card",14)
	# The sortie count sits right before 전투 시작.
	sortie_box.reparent(actions_home);sortie_box.custom_minimum_size.x=56;actions_home.move_child(sortie_box,start_button.get_index())

func _ensure_room() -> void:
	if room != null:
		return
	room = RoomState.new()
	for kind in StrategyCardCatalog.DEFINITIONS:
		guild.state.give_strategy_card(kind) # Fixed debug grants, once per run.
	for index in range(enemies.size()):
		room.add_enemy("enemy_room_01_%03d" % (index + 1), enemies[index].data, enemies[index].position)
	session = RoomBattleSession.new(guild, room)

func begin_deployment() -> void:
	_ensure_room()
	if is_instance_valid(battle) and not battle.finished:
		return
	if guild.state.game_over or room.cleared:
		return
	enemies = CombatPersistence.placements(room, guild)
	# Every entry chooses its cards again (used 소모 cards are gone, 일반 cards are back); cleared
	# first so the restored formation fits the sortie limit without the last battle's cards.
	guild.state.card_loadout.clear()
	super.begin_deployment()
	card_stage=guild.state.strategy_cards.any(func(c):return not c.consumed)
	if loadout_panel!=null:loadout_panel.open(guild)
	retreat_button.disabled = true
	_update_room_hud()
	_play_trial_entry()

func start_battle() -> void:
	if not board.editing or card_stage:
		return
	_end_trial_entry()
	_reset_ending()
	for icon in trans_row.get_children():trans_row.remove_child(icon);icon.queue_free()
	trans_press.clear()
	battle = BattleManager.new()
	battle.common_combat_enabled = true
	battle.full_characters_enabled=full_character_debug
	battle.auto_start = false
	board.add_child(battle)
	session = RoomBattleSession.new(guild, room)
	session.settled.connect(_room_finished)
	if not session.start(plan, battle):
		board.remove_child(battle)
		battle.queue_free()
		battle = null
		status.text = "Cannot start: check living deployment, room and run state."
		return
	board.battle = battle
	board.editing = false
	for button in [start_button, clear_button, remove_button, restore_button]:
		button.disabled = true
	_refresh_roster()
	_update_room_hud()

func _retreat() -> void:
	# 도망칠 길은 없다: the trial's card says why.
	if ArenaRules.is_arena(room):ArenaToast.show_text(get_tree(),"투기장에서는 후퇴할 수 없습니다");return
	if _no_escape():
		TrialPopup.show(self,[&"no_escape"],ArenaUI.control_center(retreat_button)-Vector2(0,90),"이 방은 후퇴할 수 없습니다");return
	# 배수진의 인장: warn that its bearers fall, and ask once more (the battle waits).
	if session != null and is_instance_valid(battle) and not BuildItems.retreat_victims(battle).is_empty() and session.retreat.check(battle, guild.state) == RetreatController.Code.OK:
		if not watch_paused:_toggle_watch_pause()
		_confirm_last_stand(BuildItems.retreat_victims(battle))
		return
	_do_retreat()
func _do_retreat() -> void:
	if watch_paused:_toggle_watch_pause()
	if session == null or not session.request_retreat():
		status.text = "20초 이후 양쪽에 생존자가 있을 때 후퇴할 수 있습니다."

var last_stand_dialog: AcceptDialog
func _confirm_last_stand(units: Array) -> void:
	if not is_instance_valid(last_stand_dialog):
		last_stand_dialog=AcceptDialog.new();add_child(last_stand_dialog);ArenaModalBackdrop.new().connect_window(last_stand_dialog,self)
		var column:=VBoxContainer.new();column.add_theme_constant_override("separation",10);last_stand_dialog.add_child(column);ArenaUI.dialog_header(last_stand_dialog,column,"배수진의 인장")
		var warn:=Label.new();warn.name="Warn";warn.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;warn.custom_minimum_size.x=260;warn.add_theme_color_override("font_color",Color("ff6b6b"));column.add_child(warn)
		var row:=HBoxContainer.new();row.add_theme_constant_override("separation",8);column.add_child(row)
		var back:=Button.new();back.text="계속 싸우기";back.size_flags_horizontal=Control.SIZE_EXPAND_FILL;ArenaUI.bind(back,_cancel_last_stand);row.add_child(back)
		var go:=Button.new();go.text="그래도 후퇴";go.size_flags_horizontal=Control.SIZE_EXPAND_FILL;ArenaUI.danger(go);ArenaUI.bind(go,func():last_stand_dialog.hide();_do_retreat());row.add_child(go)
		last_stand_dialog.close_requested.connect(_cancel_last_stand)
	var names: Array=units.map(func(u):return u.data.display_name)
	var last: String=names[-1];var code: int=last.unicode_at(last.length()-1)
	var particle: String="이" if code>=0xAC00 and code<=0xD7A3 and (code-0xAC00)%28!=0 else "가"
	last_stand_dialog.find_child("Warn",true,false).text="후퇴하면 %s%s 쓰러집니다.\n(배수진의 인장: 장착자는 후퇴할 수 없습니다)"%[", ".join(names),particle]
	last_stand_dialog.popup_centered(Vector2i(mini(360,int(get_viewport_rect().size.x)-32),150))
func _cancel_last_stand() -> void:
	if is_instance_valid(last_stand_dialog):last_stand_dialog.hide()
	if watch_paused:_toggle_watch_pause()

func _room_finished(result: BattleResult, applied: BattleSettlement.Status) -> void:
	if watch_paused:
		watch_paused=false;battle.set_physics_process(watch_physics_before);board.presentation.set_process(watch_presentation_before)
	if result.result_id!=last_end_id:
		last_end_id=result.result_id
		if board.presentation.battle!=battle:board.presentation.attach(battle)
		if guild.state.game_over:
			# The tower run is lost: skip the battle's defeat and go straight to the tower failure.
			run_failed.emit.call_deferred()
		else:
			end_sequence=board.presentation.ensure_cinematic(result.end_reason)
			end_board_height=board.custom_minimum_size.y
			end_presenting=end_sequence.active
			end_overlay.begin(end_sequence,board)
			# The battle music fades out completely, then the victory or defeat music starts.
			if result.end_reason==BattleEndReason.Value.VICTORY:BackgroundMusic.play_after_silence(&"victory")
			elif result.end_reason in [BattleEndReason.Value.DEFEAT,BattleEndReason.Value.RUN_ENDED]:BackgroundMusic.play_after_silence(&"defeat")
	settlement_status = applied
	var names: Dictionary={BattleEndReason.Value.VICTORY:"승리",BattleEndReason.Value.DEFEAT:"패배",BattleEndReason.Value.RETREAT:"후퇴",BattleEndReason.Value.DRAW:"무승부",BattleEndReason.Value.RUN_ENDED:"탐험 종료"}
	status.text="%s · %.1f초"%[names[result.end_reason],result.elapsed]
	# Short lines only: the banner already names the outcome.
	result_label.text=status.text+"\n플레이어 HP "+ArenaUI.hp(guild.state.player_hp,guild.state.player_max_hp)+" · 길드원 %d명"%guild.living_members().size()
	if result.end_reason==BattleEndReason.Value.RETREAT:result_label.text+="\n적 HP·위치 유지"
	elif result.end_reason==BattleEndReason.Value.DEFEAT:result_label.text+="\n패배 · 플레이어 HP -20"
	if guild.state.game_over:result_label.text+="\n게임오버 · "+("플레이어 HP 소진" if guild.state.player_hp<=0 else "생존 길드원 없음")
	var losses: Dictionary=guild.state.death_losses_by_result_id.get(result.result_id,{})
	for id in losses:
		var member: GuildMemberState=guild.get_member(id)
		if member!=null:result_label.text+="\n%s 사망 · 플레이어 HP -%s"%[guild.definition(member.unit_type_id).display_name,ArenaUI.number(float(losses[id]))]
	var tint: Color=Color("93bd8d") if result.end_reason==BattleEndReason.Value.VICTORY else Color("edc08b") if result.end_reason==BattleEndReason.Value.RETREAT else Color("dc8d7c")
	result_panel.add_theme_stylebox_override("panel",ArenaUI.frame(ArenaUI.window_style(tint)))
	result_icon="crown" if result.end_reason==BattleEndReason.Value.VICTORY else "rest" if result.end_reason==BattleEndReason.Value.RETREAT else "boss"
	result_banner.reveal("victory" if result.end_reason==BattleEndReason.Value.VICTORY else "retreat" if result.end_reason==BattleEndReason.Value.RETREAT else "defeat")
	result_heading.queue_redraw()
	result_heading.text="전투 승리!" if result.end_reason==BattleEndReason.Value.VICTORY else "후퇴 완료" if result.end_reason==BattleEndReason.Value.RETREAT else "탐험 종료" if guild.state.game_over else "전투 패배"
	result_heading.add_theme_color_override("font_color",tint)
	result_label.add_theme_color_override("font_color",ArenaUI.TEXT)
	result_panel.show()
	next_button.disabled = applied != BattleSettlement.Status.APPLIED or guild.state.game_over or room.cleared
	retreat_button.disabled = true
	retreat_button.text = "후퇴 · 전투 종료"
	_refresh_roster()
	_update_room_hud()

## Room entry with 시련: once the room's own banner has played, the wallet's icons pop in one by
## one, their weather and the enemies' marks fade in on the field, and bands carry each trial's
## name and line along the bottom of the field; a tap skips.
const TRIAL_ENTRY_DELAY: float=1.8
func _play_trial_entry() -> void:
	var trials: Array[StringName]=_trials()
	board.trials=trials;board.trial_elite=TrialCatalog.trial_elite_id(room);board.field_objects=room.field_objects if room!=null else []
	board.trial_reveal=-TRIAL_ENTRY_DELAY if UiMotion.enabled else DeploymentBoard.TRIAL_FADE
	if trials.is_empty():return
	# After the room's own entry banner has played.
	room_hud.play_trial_intro(TRIAL_ENTRY_DELAY)
	var band: TrialBanner=TrialBanner.play(board,trials,TRIAL_ENTRY_DELAY)
	if band!=null:band.finished.connect(func():room_hud.settle_trials();board.trial_reveal=maxf(board.trial_reveal,DeploymentBoard.TRIAL_FADE))
## The 시련 entry bands end with the deployment.
func _end_trial_entry() -> void:
	for band in board.get_children():
		if band is TrialBanner:band.skip()
## 불리: the counters the member's basic attack runs into in this room.
func _trial_warning(member: GuildMemberState) -> Array:
	return TrialCatalog.basic_counters(_trials(),member.unit_type_id) if room!=null else []
## The room's trials in force (좁은 방 sleeps before 출정 확장).
func _trials() -> Array[StringName]:return TrialCatalog.active(room,guild.state)
## 좁은 방: one sortie place fewer; 구조물: their spots are taken.
## 최정예 (card): a loadout with fewer sortie places takes the last placed units back.
func _fit_sortie() -> void:
	if plan==null:return
	while not plan.entries().is_empty() and DeploymentRules.counted(guild,plan.entries())>_sortie_limit():plan.remove(plan.entries()[-1].member_id)
	if board!=null:board.queue_redraw()
func _sortie_limit() -> int:return ArenaRules.sortie(room,StrategyCardCatalog.room_sortie(guild.state,TrialCatalog.sortie_limit(GrowthRules.sortie_limit(guild.state),_trials()))) if room!=null else super()
func _sortie_note(limit: int) -> String:return " · 투기장" if ArenaRules.is_arena(room) else super(limit)
func _object_blockers() -> Array[Vector2]:return FieldObjects.points(room.field_objects) if room!=null else []
## 도망칠 길은 없다.
func _no_escape() -> bool:return room!=null and (&"no_escape" in _trials() or ArenaRules.is_arena(room))
func _update_room_hud() -> void:
	if room_hud == null or room == null:
		return
	var allies: int=guild.living_members().size();var opponents: int=room.living_enemies().size()
	if is_instance_valid(battle):allies=battle.units.filter(func(u):return u.original_team==battle.view_team and u.alive).size();opponents=battle.units.filter(func(u):return u.original_team==1-battle.view_team and u.alive).size()
	room_hud.battle=battle
	var trials: Array[StringName]=_trials()
	if room_hud.trials!=trials:room_hud.trials=trials
	room_hud.text="플레이어 HP %s · 아군 %d · 적 %d"%[ArenaUI.hp(guild.state.player_hp,guild.state.player_max_hp),allies,opponents]

func _process(delta: float) -> void:
	if retreat_hold>=0 and retreat_hold<HOLD:
		if not ArenaUI.is_held(retreat_button):retreat_hold=-1.0
		else:
			retreat_hold+=delta;retreat_button.queue_redraw()
			# Done: stays past HOLD so the release that follows is not read as a tap.
			if retreat_hold>=HOLD:_retreat();retreat_hold=HOLD
	status.battle=battle;status.combat_active=not board.editing;status.spectator_paused=watch_paused
	_refresh_ai_debug()
	if battle_cue!=null:battle_cue.observe(battle,delta)
	if passive_strip!=null:passive_strip.battle=battle if is_instance_valid(battle) else null
	super._process(delta)
	if session != null and is_instance_valid(battle) and battle.started and not battle.finished:
		retreat_button.disabled = session.retreat.check(battle, guild.state) != RetreatController.Code.OK
		retreat_button.text = "전체 후퇴" if not retreat_button.disabled else "후퇴까지 %d초" % maxi(0, ceili(20 - battle.clock.elapsed))
		# 도망칠 길은 없다: locked, but a press says why.
		if _no_escape():retreat_button.disabled=false;retreat_button.text="🔒 후퇴 불가"
		_update_room_hud()

	if not board.editing:
		for button in [start_button,remove_button,clear_button,restore_button,deploy_tools_button]:button.hide()
	else:
		start_button.show();deploy_tools_button.show()
		for button in [remove_button,clear_button,restore_button]:button.visible=debug_enabled
	var turning: TurningPointManager = battle.turning if is_instance_valid(battle) else null
	turning_panel.refresh(turning)
	# During a turning point the field ring follows the unit chosen (field or strip), ally or enemy.
	if turning!=null and turning.is_paused() and turning.current!=null:
		var chosen: BattleUnit=battle.find_actor(turning.current.selected_actor_id) if not turning.current.selected_actor_id.is_empty() else EnemyPlanExecutor.find_member(battle,turning.current.selected_member_id)
		board.selected_actor_id=chosen.actor_id() if chosen!=null and chosen.alive else ""
	character_debug_row.visible=board.editing and full_character_debug and debug_enabled
	_refresh_transcendence(0 if watch_paused else delta)
	turning_panel.debug_enabled=debug_enabled
	_refresh_selected()
	var paused: bool = turning != null and turning.is_paused()
	var finished: bool=is_instance_valid(battle) and battle.finished
	retreat_button.visible=not board.editing and not finished
	next_button.visible=is_instance_valid(battle) and battle.finished
	# Keep the map readable on mobile; debug deployment details return on resume.
	roster.get_parent().visible = board.editing and not paused
	deployment_legend.visible = board.editing and not paused and debug_enabled
	actions_home.visible = board.editing or (not paused and not finished)
	room_hud.visible = true
	status.visible = not paused and (not board.editing or debug_enabled)
	# Card choice first: the loadout replaces the deployment controls under the field.
	var choosing: bool=board.editing and card_stage
	loadout_panel.visible=choosing
	recards_button.visible=board.editing and not card_stage and guild.state.strategy_cards.any(func(c):return not c.consumed)
	if choosing:
		roster.get_parent().visible=false;tools_row.visible=false;actions_home.visible=false
	elif board.editing:tools_row.visible=true
	var stage: int=(1 if choosing else 0) if board.editing else -1
	if stage!=stage_shown:
		stage_shown=stage
		if stage==1:_stage_motion([loadout_panel],loadout_panel.slots.get_children()+loadout_panel.owned.get_children())
		elif stage==0:_stage_motion([roster.get_parent(),tools_row,actions_home],roster.get_children())
	battle_toolbar.visible=not board.editing and not finished and not paused
	for speed in speed_buttons:
		speed_buttons[speed].disabled=watch_paused or not is_instance_valid(battle) or battle.clock.state!=BattleClock.State.NORMAL;speed_buttons[speed].set_pressed_no_signal(is_instance_valid(battle) and int(battle.clock.speed)==speed)
	pause_button.disabled=not is_instance_valid(battle) or battle.finished or battle.clock.state!=BattleClock.State.NORMAL
	pause_button.text="▶" if watch_paused else "Ⅱ"
	if is_instance_valid(battle) and not battle.finished and not paused:status.text="전투 중   %02d:%02d   ·   아군 %d / 적 %d"%[int(battle.clock.elapsed)/60,int(battle.clock.elapsed)%60,battle.units.filter(func(u):return u.alive and u.original_team==battle.view_team).size(),battle.units.filter(func(u):return u.alive and u.original_team==1-battle.view_team).size()]
	status.get_parent().get_child(0).visible = not paused
	if end_sequence!=null:end_presenting=end_sequence.active
	end_overlay.visible=end_presenting
	if end_sequence!=null and end_sequence.complete:
		board.presentation.hide();end_sequence.release_visuals()
	if end_presenting:status.text=" "
	result_panel.visible=finished and not end_presenting;result_overlay.visible=finished and not end_presenting
	# In the result window the two actions share the row evenly.
	if finished and next_button.get_parent()!=result_actions:next_button.reparent(result_actions);next_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	elif not finished and next_button.get_parent()!=actions_home:next_button.reparent(actions_home);next_button.size_flags_horizontal=Control.SIZE_FILL
	if is_instance_valid(board.presentation):
		feedback.text=" · ".join(board.presentation.feed)
		if is_instance_valid(battle):
			var losses: Dictionary=guild.state.death_losses_by_result_id.get(battle.battle_result_id,{})
			if not losses.is_empty():feedback.text+=" · 플레이어 HP -"+ArenaUI.number(losses.values().reduce(func(a,b):return a+float(b),0.0))
		feedback.visible=debug_enabled and not feedback.text.is_empty() and not paused and not finished
	if paused:
		status.text = "전투 정지"
	var transcending: bool=is_instance_valid(battle) and battle.transcendence!=null and not battle.transcendence.cast.is_empty()
	trans_cutin.visible=transcending
	if transcending:
		selected_details.hide();feedback.hide()
		var cast: Dictionary=battle.transcendence.cast;var caster=battle.find_actor(cast.actor)
		trans_cutin_label.text="%s %s\n초월 · 검격" % ["DUNI ARENA",caster.data.display_name] if caster!=null else "초월 · 검격"
		trans_cutin.modulate.a=1-clampf((float(cast.time)-.72)/.3,0,1)
		for ui in [turning_panel,trans_scroll,room_hud,status,status.get_parent().get_child(0),roster.get_parent(),deployment_legend,start_button.get_parent()]:ui.visible=false
	if paused and retreat_button.get_parent() != turning_panel.heading.get_parent():
		retreat_button.reparent(turning_panel.heading.get_parent())
	elif not paused and retreat_button.get_parent() != battle_toolbar:
		retreat_button.reparent(battle_toolbar)
	if paused and (not full_character_debug or battle.transcendence==null or not battle.units.any(func(u):return battle.transcendence.ready(u))):trans_scroll.hide()
	_layout_arena()

func _debug_create_member() -> void:
	if not board.editing:return
	var member: GuildMemberState=guild.create_member(character_select.get_selected_id())
	if member!=null:_refresh_roster();status.text="Created %s / %s" % [member.member_id,guild.definition(member.unit_type_id).display_name]
func _debug_create_enemy() -> void:
	if not board.editing or room.cleared:return
	var point: Vector2=Vector2.ZERO
	for y in range(80,741,70):
		for x in range(470,741,70):
			var candidate:=Vector2(x,y)
			if room.living_enemies().all(func(e):return e.position.distance_to(candidate)>=58):point=candidate;break
		if point!=Vector2.ZERO:break
	if point==Vector2.ZERO:return
	room.add_enemy("enemy_debug_%03d" % room.enemy_state.size(),guild.definition(character_select.get_selected_id()),point)
	enemies=CombatPersistence.placements(room,guild);board.enemies=enemies;board.queue_redraw();_update_room_hud()
func _refresh_transcendence(dt: float) -> void:
	trans_scroll.visible=is_instance_valid(battle) and battle.started and not battle.finished and full_character_debug
	if not trans_scroll.visible:return
	if trans_row.get_child_count()==0:
		for u in battle.units:
			if u.source_member_id.is_empty() or guild.get_member(u.source_member_id)==null:continue
			var button:=ArenaCard.new();button.card_type="party";button.type_id=u.data.type_id;button.title=u.data.display_name;button.custom_minimum_size=Vector2(48,54);button.set_meta("actor",u.actor_id());button.show_member(guild,guild.get_member(u.source_member_id));button.subtitle=u.data.display_name;trans_row.add_child(button)
			button.gui_input.connect(_trans_button_input.bind(u.actor_id(),button))
	for button in trans_row.get_children():
		var u=battle.find_actor(button.get_meta("actor"))
		if u==null:continue
		button.text="%s · 초월 %d%% / 궁극기 %d%%
%s" % [u.data.display_name,int(u.transcendence_gauge),int(u.ultimate_gauge),"사망" if not u.alive else "준비 · 길게 눌러 방향 선택" if battle.transcendence.ready(u) else "충전 중"]
		button.description="초월 %d%% · %s"%[int(u.transcendence_gauge),"길게 눌러 시전" if battle.transcendence.ready(u) else "충전 중"];button.queue_redraw()
		button.hp=u.current_hp;button.hp_max=u.max_hp;button.gauge=u.transcendence_gauge;button.dead=not u.alive;button.status_text="초월 준비" if battle.transcendence.ready(u) else "";button.tooltip_text=button.text+"\nHP "+ArenaUI.hp(u.current_hp,u.max_hp)
		button.modulate=Color("cd9aff") if u.transcendence_gauge>=100 else Color.WHITE
	if not trans_press.is_empty():
		trans_press.held=float(trans_press.held)+dt
		if float(trans_press.held)>=.16 and not trans_press.get("activated",false):
			var u=battle.find_actor(trans_press.actor)
			trans_press.activated=battle.transcendence.begin(u,trans_press.origin)
			if trans_press.activated:battle.transcendence.update(trans_press.point)
func _trans_button_input(event: InputEvent,actor: String,button: Button) -> void:
	if watch_paused:return
	var pressed: bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed or event is InputEventScreenTouch and event.pressed
	if pressed and battle.transcendence.ready(battle.find_actor(actor)):
		var origin: Vector2=button.get_global_rect().get_center()
		trans_press={"actor":actor,"held":0.0,"origin":origin,"point":origin,"activated":false,"dragged":false}
func _input(event: InputEvent) -> void:
	super(event)
	if trans_press.is_empty() or not is_instance_valid(battle):return
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		trans_press.point=event.position
		if event.position.distance_to(trans_press.origin)>4:trans_press.dragged=true
		if trans_press.get("activated",false):battle.transcendence.update(event.position)
		elif event.position.distance_to(trans_press.origin)>12:trans_press.clear()
	elif (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed) or (event is InputEventScreenTouch and not event.pressed):
		if trans_press.get("activated",false):
			battle.transcendence.update(event.position if trans_press.dragged else trans_press.origin);battle.transcendence.release()
		trans_press.clear()

func _refresh_ai_debug() -> void:
	if not debug_enabled or not is_instance_valid(battle) or board.editing or ai_debug_actor.is_empty():ai_debug_panel.hide();return
	var unit=battle.find_actor(ai_debug_actor)
	if unit==null:ai_debug_panel.hide();return
	var state: Dictionary=unit.brain.debug_snapshot(unit)
	ai_debug_panel.position=Vector2(8,8);ai_debug_panel.size=Vector2(minf(350,board.size.x-18),0)
	ai_debug_label.text="AI Brain %s / %s\nTarget %s\nPlan %s · Entry %s\nIntent %s · commit %.2f\nDistance %.1f · danger %.2f / safe %.2f\nDesired (%.2f, %.2f)\nHeading (%.2f, %.2f)\nMovement %s · Ability %s\nReaction %s · stance %s"%[unit.data.display_name,unit.actor_id(),state.target,state.plan,state.entry,str(state.intent.get("at","—")),state.commit,state.desired_distance,state.danger,state.safe,unit.brain.desired_direction.x,unit.brain.desired_direction.y,unit.brain.heading.x,unit.brain.heading.y,state.movement_override,state.ability_override,state.reaction,state.stance]
	ai_debug_panel.show()

func toggle_debug() -> void:
	debug_enabled=not debug_enabled;debug_button.text="개발 정보 ON" if debug_enabled else "개발 정보 OFF"
	if board.presentation!=null:board.presentation.debug_enabled=debug_enabled
	_refresh_ai_debug()
func _refresh_selected() -> void:
	if selected_details==null:return
	var unit=battle.find_actor(ai_debug_actor) if is_instance_valid(battle) else null
	selected_details.visible=debug_enabled and unit!=null and not board.editing and not battle.finished and not battle.clock.is_turning_paused()
	if unit!=null:selected_details.text="%s %s · %s\nHP %s · 보호막 %d · 궁극기 %d%% · 초월 %d%%"%["",unit.data.display_name,ArenaUI.stance(unit.stance),ArenaUI.hp(unit.current_hp,unit.max_hp),ceili(unit.shield_hp),int(unit.ultimate_gauge),int(unit.transcendence_gauge)] + "\n" + CharacterVisuals.ABILITIES[unit.data.type_id]

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F3:toggle_debug();get_viewport().set_input_as_handled()

func _layout_arena() -> void:
	# Match the original play flow: status above the arena, actions below it.
	# Never dock all controls at the top-right, including on high-DPR phones.
	var margin: MarginContainer=arena_home.get_parent()
	desktop_dock=false;margin.offset_left=0;margin.offset_right=0
	_move_layout_child(room_hud,1)
	if not board.editing:
		_move_layout_child(status,2)
		_move_layout_child(board,3)
		_move_layout_child(trans_scroll,4)
		_move_layout_child(actions_home,5)
	else:
		_move_layout_child(board,2)
		_move_layout_child(loadout_panel,3)
		_move_layout_child(tools_row,3)
		_move_layout_child(roster.get_parent(),4)
		_move_layout_child(actions_home,5)
		_move_layout_child(status,6)
	var viewport: Vector2=get_viewport_rect().size
	var occupied: float=margin.get_theme_constant("margin_top")+margin.get_theme_constant("margin_bottom")
	var visible_count: int=0
	for child in arena_home.get_children():
		if child is Control and child.visible:
			visible_count+=1
			if child!=board:occupied+=child.get_combined_minimum_size().y
	occupied+=maxi(0,visible_count-1)*arena_home.get_theme_constant("separation")
	board.size_flags_vertical=Control.SIZE_FILL
	# On tall screens the square leaves spare height: give part of it to the board (scenery shows
	# around the square) so the controls below sit lower.
	var square: float=viewport.x-(24 if board.editing else 16);var room: float=maxf(80 if turning_panel.visible else 120,viewport.y-occupied)
	board.custom_minimum_size.y=room if room<=square else square+(room-square)*.45
	if end_presenting and end_board_height>0:board.custom_minimum_size.y=end_board_height
	var arena_rect: Rect2=board.board_rect()
	feedback.position=arena_rect.position+Vector2(10,maxf(0,arena_rect.size.y-42));feedback.size=Vector2(maxf(1,arena_rect.size.x-20),38)
	for strip in [trans_scroll,actions_home]:
		strip.size_flags_horizontal=Control.SIZE_FILL if board.editing else Control.SIZE_SHRINK_CENTER
		strip.custom_minimum_size.x=0 if board.editing else (viewport.x-16 if strip==actions_home else minf(board.custom_minimum_size.y,square))
	actions_home.alignment=FlowContainer.ALIGNMENT_END if board.editing else FlowContainer.ALIGNMENT_CENTER
	# Wide screens (UI rules 0: 900 and up): the deployment controls in one centred 800 column.
	var wide: bool=board.editing and viewport.x>=900
	for strip in [tools_row,roster.get_parent(),actions_home] if board.editing else [tools_row,roster.get_parent()]:
		strip.size_flags_horizontal=Control.SIZE_SHRINK_CENTER if wide else Control.SIZE_FILL;strip.custom_minimum_size.x=800 if wide else 0
	battle_toolbar.custom_minimum_size.x=viewport.x-16 if viewport.x<720 else minf(560,viewport.x-24)
	start_button.custom_minimum_size.x=(128 if viewport.x<720 else 180) if board.editing else 0
	if board.editing and start_button.get_index()!=actions_home.get_child_count()-1:actions_home.move_child(start_button,-1)
	result_panel.custom_minimum_size.x=minf(520,viewport.x-48)
	result_scroll.custom_minimum_size.y=clampf(maxf(result_label.get_minimum_size().y,result_label.get_line_count()*20.0)+4,24,minf(260,maxf(80,viewport.y-240)))

func _move_layout_child(child: Node,index: int) -> void:
	# Moving a Control every frame cancels a held mouse press. Reorder only on
	# a phase transition, then leave the control hierarchy stable while playing.
	if child.get_index()!=index:arena_home.move_child(child,index)

func _draw_result_emblem() -> void:
	ArenaIcon.draw(result_heading,Vector2(21,17),result_icon,28,Color.WHITE)

func _reset_ending() -> void:
	watch_paused=false;end_sequence=null;end_presenting=false;end_board_height=0;last_end_id=""
	if is_instance_valid(end_overlay):end_overlay.hide()

## Leaving the app mid-battle: the battle waits, paused, for the player's return (not in multi,
## where the other side keeps playing).
## Leaving the app pauses the battle (▶ resumes it). Not in the tutorial: its overlay lets only the
## step's own target be tapped, so ▶ could not be reached.
func pause_for_background() -> void:
	if not (self is MultiBattleScreen) and TutorialManager.active == null and is_instance_valid(battle) and not battle.finished and not board.editing and not watch_paused:_toggle_watch_pause()
func _toggle_watch_pause() -> void:
	if not is_instance_valid(battle) or battle.finished or battle.clock.state!=BattleClock.State.NORMAL:return
	# This is an unsaved spectator control at a frame boundary. No Clock, AI,
	# timer, RNG or persistent field is rewritten; TP/cast cannot enter here.
	if not watch_paused:
		watch_physics_before=battle.is_physics_processing();watch_presentation_before=board.presentation.is_processing()
		battle.set_physics_process(false);board.presentation.set_process(false);watch_paused=true
	else:
		battle.set_physics_process(watch_physics_before);board.presentation.set_process(watch_presentation_before);watch_paused=false

## Tapping an ally on the field during a turning point selects it in the strip as well.
func _select_from_field(actor_id: String) -> void:
	if not is_instance_valid(battle) or battle.turning==null or not battle.turning.is_paused() or battle.turning.current==null:return
	var unit=battle.find_actor(actor_id)
	if unit==null:
		var current: BattleUnit=EnemyPlanExecutor.find_member(battle,battle.turning.current.selected_member_id)
		if current!=null:board.selected_actor_id=current.actor_id()
		return
	turning_panel.select_actor(actor_id)

## 통계: every unit's damage, healing, kills and ultimates from the finished battle, as bars.
func _open_stats() -> void:
	if not is_instance_valid(battle) or battle.result==null:return
	if stats_dialog==null:stats_dialog=BattleStatsView.make_dialog(self)
	BattleStatsView.open(stats_dialog,self,battle.result.stats)

## Card choice <-> deployment: the rows that come in fade and scale up one after another and their
## cards turn over in reading order (UiMotion; nothing with UI animation off).
func _stage_motion(rows: Array,cards: Array) -> void:
	for i in range(rows.size()):
		if rows[i] is Control and rows[i].visible:UiMotion.pop(rows[i],i*Motion.STAGGER,.96)
	UiMotion.deal(cards.filter(func(c):return c is Control and c.visible))
