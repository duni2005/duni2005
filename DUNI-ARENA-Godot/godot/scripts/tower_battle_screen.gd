class_name TowerBattleScreen
extends RoomBattleScreen
## Adapter reuses deployment, TP, cards and transcendence UI with a real map room.
signal map_requested
signal presentation_requested(event: Dictionary)
signal main_menu_requested
signal battle_started
var presented_results: Dictionary={}
var tower_controller: TowerController
var management_dialog: AcceptDialog
var management_panel: GuildManagementPanel
var management_button: Button
var result_kicker: Label
var result_wallet: WalletBar
var result_emblem: PanelEmblem
var result_losses: Label
var result_rewards: Label
## 전투 보상: the item pick under the result summary.
var reward_row: ItemRewardRow
## The room whose 보물 수호자 chest has played.
var treasure_shown: String=""
var result_detail: VBoxContainer
var result_column: VBoxContainer
var retreat_scene: RetreatPresentation
var retreat_presenting: bool=false
var retreat_routed: bool=false
var result_revealed: bool=false
var reward_feedback: Dictionary={}
var records_button: Button
var records_dialog: AcceptDialog
var records_label: Label
var header_editing: bool=true
var starting_battle: bool=false
var loading_cover: ColorRect
var navigation_row: HBoxContainer
var navigation_title: Label
var menu_button: Button
var menu_dialog: AcceptDialog
func _ready() -> void:
	guild=tower_controller.guild;room=tower_controller.current_room()
	full_character_debug=true
	enemies=CombatPersistence.placements(room,guild)
	_build_ui();_build_tower_result();begin_deployment()
	retreat_scene=end_overlay
	var title: Label=status.get_parent().get_child(0);title.text="";title.custom_minimum_size.y=44
	navigation_row=HBoxContainer.new();title.add_child(navigation_row);navigation_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE);navigation_row.offset_top=0;navigation_row.offset_bottom=44
	navigation_title=Label.new();navigation_title.text=ArenaUI.room_title(room);navigation_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;navigation_title.add_theme_font_override("font",ArenaUI.heading_font());navigation_title.add_theme_font_size_override("font_size",19);navigation_title.clip_text=true;navigation_row.add_child(navigation_title);ArenaUI.fit_label(navigation_title,19);TitleFx.attach(navigation_title,TypeArt.word(&"battle")).play()
	next_button.pressed.disconnect(next_button.get_meta("bound_action"))
	ArenaUI.bind(next_button,_return_map)
	next_button.text="탐험 지도로"
	character_debug_row.hide()
	navigation_row.add_child(ArtifactWindow.button(func():return guild.state))
	management_button=ArenaUI.nav_button("guild",_open_management);navigation_row.add_child(management_button)
	menu_button=ArenaUI.nav_button("menu",_open_menu);navigation_row.add_child(menu_button)
	TutorialTargets.add("wallet",room_hud);TutorialTargets.add("guild_button",management_button);TutorialTargets.add("battle_menu",menu_button);TutorialTargets.add("to_map_button",next_button)
	menu_dialog=AcceptDialog.new();add_child(menu_dialog);var menu_actions:=VBoxContainer.new();menu_dialog.add_child(menu_actions);ArenaUI.dialog_header(menu_dialog,menu_actions,"메뉴");ArenaModalBackdrop.new().connect_window(menu_dialog,self)
	var home:=Button.new();home.text="메인화면";home.custom_minimum_size=Vector2(240,48);ArenaUI.with_icon(home,"home",22);ArenaUI.bind(home,func():if not starting_battle and board.editing:menu_dialog.hide();main_menu_requested.emit());menu_actions.add_child(home)
	management_dialog=AcceptDialog.new();management_dialog.title="전투 전 정비";management_dialog.get_ok_button().text="닫기";add_child(management_dialog)
	management_dialog.visibility_changed.connect(func():if not management_dialog.visible:TutorialEvents.emit("deploy_screen_entered"))
	# The large management page is created when opened, not during room entry.
	records_button=Button.new();records_button.text="참가자 · 기록";records_button.add_theme_font_size_override("font_size",11);ArenaUI.quiet(records_button);ArenaUI.bind(records_button,_open_records);navigation_row.add_child(records_button);records_button.hide()
	records_dialog=AcceptDialog.new();add_child(records_dialog);var record_column:=VBoxContainer.new();records_dialog.add_child(record_column);ArenaUI.dialog_header(records_dialog,record_column,"참가자 · 기록");var record_scroll:=ScrollContainer.new();record_scroll.custom_minimum_size=Vector2(250,230);record_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;record_column.add_child(record_scroll);records_label=Label.new();records_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;records_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;record_scroll.add_child(records_label);ArenaModalBackdrop.new().connect_window(records_dialog,self)
	deployment_legend.text="배치된 아군을 드래그해 이동할 수 있습니다."
	if room.room_type in [RoomType.BOSS,RoomType.MINIBOSS]:navigation_title.add_theme_color_override("font_color",ArenaUI.GOLD);status.text=""
func _ensure_room() -> void:
	pass # The route owns the encounter, never recreate or grant debug cards.
func start_battle() -> void:
	if not board.editing or starting_battle:return
	starting_battle=true;start_button.disabled=true;_end_trial_entry()
	UiTransition.play("battle");BackgroundMusic.play(BackgroundMusic.battle_track(room.room_type))
	_reset_ending();result_revealed=false;reward_feedback.clear();retreat_routed=false
	for icon in trans_row.get_children():trans_row.remove_child(icon);icon.queue_free()
	trans_press.clear()
	battle=BattleManager.new();battle.auto_start=false;board.add_child(battle)
	var accepted: bool
	if tower_controller.save_manager!=null and tower_controller.save_manager.background_enabled:
		loading_cover=ColorRect.new();loading_cover.color=Color(0,0,0,.28);loading_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);loading_cover.z_index=100;add_child(loading_cover)
		var loading:=Label.new();loading.text="전투 준비 중…";loading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;loading.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);loading_cover.add_child(loading)
		# Paint feedback before capture; physics has not begun and input is locked.
		await get_tree().process_frame
		accepted=await tower_controller.start_battle_async(plan,battle)
		loading_cover.queue_free();loading_cover=null
	else:accepted=tower_controller.start_battle(plan,battle)
	starting_battle=false
	if not accepted:
		board.remove_child(battle);battle.queue_free();battle=null
		status.text="시작 전 저장 실패 · "+tower_controller.save_manager.last_result.detail if tower_controller.save_manager!=null and not tower_controller.save_manager.last_result.ok() else "생존 길드원을 유효한 위치에 배치하세요."
		start_button.disabled=false;return
	session=tower_controller.session;session.settled.connect(_room_finished)
	board.battle=battle;board.editing=false
	for button in [start_button,clear_button,remove_button,restore_button]:button.disabled=true
	_refresh_roster();_update_room_hud()
	battle_started.emit();TutorialEvents.emit("battle_started")
func _room_finished(result: BattleResult,applied: BattleSettlement.Status) -> void:
	super._room_finished(result,applied)
	TutorialEvents.emit("battle_won" if result.end_reason==BattleEndReason.Value.VICTORY else "battle_lost")
	next_button.disabled=applied!=BattleSettlement.Status.APPLIED
	next_button.text="탐험 지도로"
	_format_result(result)
	retreat_presenting=result.end_reason==BattleEndReason.Value.RETREAT and end_presenting
	room_hud.updates_suspended=end_presenting;result_wallet.updates_suspended=end_presenting
	if not presented_results.has(result.result_id):
		presented_results[result.result_id]=true
		if room.reward_claimed and result.end_reason==BattleEndReason.Value.VICTORY:
			reward_feedback={"point":ArenaUI.control_center(board),"gold":room.gold_reward,"tokens":room.token_reward}
func _return_map() -> void:
	if tower_controller.return_map():map_requested.emit()
func _process(delta: float) -> void:
	super._process(delta)
	if result_column!=null:result_column.custom_minimum_size.x=minf(420,get_viewport_rect().size.x-72)
	retreat_presenting=end_presenting and is_instance_valid(battle) and battle.result!=null and battle.result.end_reason==BattleEndReason.Value.RETREAT
	if end_presenting:
		result_overlay.hide();next_button.disabled=true
	elif is_instance_valid(battle) and battle.finished and not result_revealed:
		result_revealed=true;room_hud.updates_suspended=false;result_wallet.updates_suspended=false
		if result_column!=null:
			UiMotion.pop(result_column,0,.94,Motion.ENTER)
			var outcome: StringName=&"victory" if room.cleared else &"retreat" if battle.result.end_reason==BattleEndReason.Value.RETREAT else &"defeat"
			TitleFx.attach(result_heading,TypeArt.word(outcome)).play(.08)
		# A retreat shows its result page too (like a defeat); 탐험 지도로 then goes back to the map.
		next_button.disabled=room.cleared and not room.item_choices.is_empty() and room.item_choice==&"";result_column.modulate.a=0
		var reveal:=create_tween();reveal.tween_property(result_column,"modulate:a",1.0,.25)
		if not reward_feedback.is_empty():presentation_requested.emit(reward_feedback);reward_feedback.clear()
	character_debug_row.hide()
	if management_button!=null:management_button.visible=board.editing
	# The tutorial keeps its way out during the fight too.
	if menu_button!=null:menu_button.visible=board.editing or TutorialManager.active!=null
	if header_editing!=board.editing:
		header_editing=board.editing
		navigation_title.text=ArenaUI.room_title(room);ArenaUI.fit_label(navigation_title,19 if board.editing else 14)
	# A height-bound (landscape) arena grows when the fight slims the wallet;
	# tall phones are width-bound and keep the full wallet.
	var viewport: Vector2=get_viewport_rect().size;var slim: bool=not board.editing and viewport.x>viewport.y*.8
	if room_hud.compact!=slim:room_hud.compact=slim
	if records_button!=null:records_button.visible=not board.editing and not end_presenting and is_instance_valid(battle) and not battle.finished
func _update_room_hud() -> void:
	super._update_room_hud()

func _open_management() -> void:
	if not board.editing or starting_battle:return
	if management_panel==null:
		management_panel=GuildManagementPanel.new();management_panel.controller=tower_controller;management_panel.prebattle_room=room;management_dialog.add_child(management_panel)
		management_panel.home_requested.connect(func():main_menu_requested.emit())
		management_panel.modified.connect(func():_refresh_roster();_update_room_hud())
		management_panel.promoted.connect(func(e):management_dialog.hide();presentation_requested.emit(e))
	management_panel.show_tab("inventory");management_dialog.popup(ArenaUI.page_rect(self))
	TutorialEvents.emit("guild_menu_opened")
func _open_menu() -> void:
	if TutorialManager.active!=null:TutorialManager.active.open_menu()
	elif board.editing and not starting_battle:menu_dialog.popup_centered(Vector2i(280,0))

func _open_records() -> void:
	if not is_instance_valid(battle):return
	var lines: Array[String]=[]
	for unit in battle.units:lines.append("%s %s · %s"%["아군" if unit.original_team==0 else "적",unit.data.display_name,ArenaUI.hp(unit.current_hp,unit.max_hp) if unit.alive else "사망"])
	if not board.presentation.feed.is_empty():lines.append("\n최근 기록\n"+"\n".join(board.presentation.feed))
	records_label.text="\n".join(lines);records_dialog.popup_centered(Vector2i(mini(380,int(get_viewport_rect().size.x)-32),mini(420,int(get_viewport_rect().size.y)-80)))

func _build_tower_result() -> void:
	# Tower results are a page with the existing wallet, not a modal over combat.
	for control in [result_heading,result_scroll,result_actions,result_banner]:control.get_parent().remove_child(control)
	# The tower page shows the heading itself (the base window puts it on the banner's ribbon).
	result_heading.show();result_banner.heading=null
	for child in result_overlay.get_children():result_overlay.remove_child(child);child.queue_free()
	result_overlay.color=ArenaUI.BACKGROUND
	var margin:=MarginContainer.new();margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);result_overlay.add_child(margin);ArenaUI.safe_margin(margin)
	var column:=VBoxContainer.new();margin.add_child(column)
	var heading:=Label.new();heading.text="%d층 · %d번 방 · %s"%[room.floor_index+1,room.lane+1,RoomType.LABELS[room.room_type]];heading.custom_minimum_size.y=44;heading.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;heading.add_theme_font_override("font",ArenaUI.heading_font());heading.add_theme_font_size_override("font_size",19);column.add_child(heading)
	result_wallet=WalletBar.new();result_wallet.guild=guild;column.add_child(result_wallet)
	result_wallet.trial_pressed.connect(func(id: StringName,at: Vector2):TrialPopup.show(self,[id],at))
	result_panel=PanelContainer.new();result_panel.size_flags_vertical=Control.SIZE_EXPAND_FILL;result_panel.add_theme_stylebox_override("panel",ArenaUI.frame(ArenaUI.window_style()));column.add_child(result_panel)
	result_emblem=PanelEmblem.new();result_emblem.mode="result";result_panel.add_child(result_emblem)
	# The title near the top; the picture takes the height left between it and the numbers.
	var center:=MarginContainer.new();center.add_theme_constant_override("margin_top",10);center.add_theme_constant_override("margin_bottom",10);result_panel.add_child(center)
	result_column=VBoxContainer.new();result_column.add_theme_constant_override("separation",8);result_column.size_flags_horizontal=Control.SIZE_SHRINK_CENTER;result_column.size_flags_vertical=Control.SIZE_SHRINK_BEGIN;center.add_child(result_column)
	result_banner.hide();result_column.add_child(result_banner)
	result_kicker=Label.new();result_kicker.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;result_kicker.add_theme_font_override("font",ArenaUI.numbers_font());result_kicker.add_theme_font_size_override("font_size",16);result_kicker.add_theme_color_override("font_color",ArenaUI.ACCENT);result_column.add_child(result_kicker)
	# The English kicker repeats the heading: kept for its state, not shown.
	result_kicker.hide()
	result_heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;result_heading.add_theme_font_override("font",ArenaUI.heading_font());result_heading.add_theme_font_size_override("font_size",30);result_heading.add_theme_color_override("font_color",Color("eef1fa"));result_column.add_child(result_heading)
	var summary_center:=CenterContainer.new();result_column.add_child(summary_center)
	var summary:=PanelContainer.new();summary.custom_minimum_size=Vector2(240,0);var summary_style:=ArenaUI.card_style();summary_style.content_margin_left=14;summary_style.content_margin_right=14;summary_style.content_margin_top=6;summary_style.content_margin_bottom=6;summary.add_theme_stylebox_override("panel",ArenaUI.frame(summary_style));summary_center.add_child(summary)
	result_detail=VBoxContainer.new();result_detail.alignment=BoxContainer.ALIGNMENT_CENTER;result_detail.add_theme_constant_override("separation",4);summary.add_child(result_detail)
	# Losses on one red line; rewards under a gold heading, bright and outlined so they read on the panel.
	result_losses=Label.new();result_losses.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;result_losses.add_theme_font_size_override("font_size",14);result_losses.add_theme_color_override("font_color",Color("ff9aa2"));_outline(result_losses);result_detail.add_child(result_losses)
	result_reward_head=Label.new();result_reward_head.text="승리 보상";result_reward_head.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;result_reward_head.add_theme_font_override("font",ArenaUI.heading_font());result_reward_head.add_theme_font_size_override("font_size",14);result_reward_head.add_theme_color_override("font_color",ArenaUI.GOLD);_outline(result_reward_head);result_detail.add_child(result_reward_head)
	# The text above is kept in plain labels (hidden); these show it with icons, colours, one item a line.
	result_subtitle=Label.new();result_subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;result_subtitle.add_theme_font_size_override("font_size",14);result_subtitle.add_theme_color_override("font_color",ArenaUI.MUTED);result_subtitle.visible=false
	result_column.add_child(result_subtitle);result_column.move_child(result_subtitle,result_heading.get_index()+1)
	result_art=ResultArt.new();result_art.custom_minimum_size=Vector2(260,150);result_column.add_child(result_art);result_column.move_child(result_art,result_subtitle.get_index()+1)
	result_loss_rich=ResultLines.label(13);result_detail.add_child(result_loss_rich)
	result_reward_rich=ResultLines.label(14);result_detail.add_child(result_reward_rich)
	result_rewards=Label.new();result_rewards.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;result_rewards.add_theme_font_size_override("font_size",14);result_rewards.add_theme_constant_override("line_spacing",3);result_rewards.add_theme_color_override("font_color",Color("b8f5cf"));_outline(result_rewards);result_rewards.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;result_rewards.custom_minimum_size.x=250;result_detail.add_child(result_rewards)
	result_column.add_child(result_scroll);result_scroll.hide();result_column.add_child(result_actions)
	result_column.add_theme_constant_override("separation",12)
	next_button.custom_minimum_size.x=210;ArenaUI.with_icon(next_button,"play",14,true)
## Gold and tokens count up from 0 on the first line of the reward text (once per result).
var counted_result: String=""
func _count_up(gold: int,tokens: int) -> void:
	if not UiMotion.enabled or counted_result==battle.result.result_id:return
	counted_result=battle.result.result_id
	var label: Label=result_rewards
	var write:=func(k: float):
		if not is_instance_valid(label):return
		var lines: PackedStringArray=label.text.split("\n");lines[0]="골드 +%s · 토큰 +%d"%[ArenaUI.grouped(roundi(gold*k)),roundi(tokens*k)];label.text="\n".join(lines);_sync_rich()
	write.call(0.0)
	create_tween().tween_method(write,0.0,1.0,.8).set_delay(.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
var result_reward_head: Label
var result_subtitle: Label
var result_art: ResultArt
## After layout the picture takes the height the page has left (so nothing scrolls). It keeps
## measuring for a second (the page can still be hidden or filling in); only the latest run acts.
var fit_run: int=0
## The lowest bottom edge of a control and the controls shown inside it (a row can spill past its box).
static func _lowest(c: Control) -> float:
	var y: float=c.get_global_rect().end.y
	for child in c.get_children():
		if child is Control and child.visible:y=maxf(y,_lowest(child))
	return y
func _fit_result_art() -> void:
	fit_run+=1;var run: int=fit_run
	# The page may show only after the end-of-battle show: wait for it (up to ~10 s), then measure.
	var shown: int=0
	for i in range(600):
		await get_tree().process_frame;await get_tree().process_frame
		if run!=fit_run or not is_instance_valid(result_art):return
		if not result_art.is_visible_in_tree():continue
		shown+=1
		if shown>30:return
		# Free height: from the lowest shown row to the page's bottom edge
		# (the screen's bottom, not the panel's: the panel grows with what it holds).
		var used: float=_lowest(result_column)
		var free: float=result_overlay.get_global_rect().end.y-40-used
		var next: float=clampf(result_art.custom_minimum_size.y+free,60,minf(210,get_viewport_rect().size.x*.5))
		if absf(next-result_art.custom_minimum_size.y)>=1:result_art.custom_minimum_size.y=next
var result_loss_rich: RichTextLabel
## The screen width the result box's lines leave free (panel and box margins).
const RESULT_SIDE := 100.0
var result_reward_rich: RichTextLabel
## The plain result lines shown again with icons and colours.
func _sync_rich() -> void:
	if result_loss_rich==null:return
	result_losses.self_modulate.a=0;result_rewards.self_modulate.a=0
	# The box keeps inside the screen: its lines take only the items that fit.
	var room_x: float=get_viewport_rect().size.x-RESULT_SIDE
	result_loss_rich.visible=result_losses.visible;result_loss_rich.text=ResultLines.bbcode(result_losses.text,13,2,room_x,13)
	result_reward_rich.visible=result_rewards.visible;result_reward_rich.text=ResultLines.bbcode(result_rewards.text,14,2,room_x,14)
	# The plain labels only hold the text (and the effects attached to them): no height of their own.
	for l in [result_losses,result_rewards]:l.custom_minimum_size.y=0;l.clip_text=true;l.size.y=0
static func _outline(label: Label) -> void:label.add_theme_color_override("font_outline_color",Color(0,0,0,.7));label.add_theme_constant_override("outline_size",3)
func _format_result(result: BattleResult) -> void:
	var victory: bool=room.cleared
	var trials: Array[StringName]=TrialCatalog.active(room,guild.state)
	if result_wallet.trials!=trials:result_wallet.trials=trials
	if result_emblem!=null:result_emblem.tint=Color("f0d490") if victory else Color("8a96c8");result_emblem.mood="gold" if victory else "red"
	result_kicker.text="ROOM CLEAR" if victory else "RETREAT" if result.end_reason==BattleEndReason.Value.RETREAT else "EXPLORATION ENDED" if guild.state.game_over else "TRY AGAIN"
	var retreat: bool=result.end_reason==BattleEndReason.Value.RETREAT
	result_heading.text="전투 승리!" if victory else "후퇴" if retreat else "전투 패배"
	result_heading.add_theme_font_size_override("font_size",44)
	result_heading.add_theme_color_override("font_color",ArenaUI.GOLD if victory else Color("9fc4ff") if retreat else ArenaUI.DANGER)
	result_subtitle.text="" if victory else "탐험이 종료되었습니다" if guild.state.game_over else "안전하게 빠져나왔습니다" if retreat else "길드원을 정비해 다시 도전하세요"
	result_subtitle.visible=result_subtitle.text!=""
	result_art.key="victory" if victory else "retreat" if retreat else "defeat";result_art.icon="crown" if victory else "rest" if retreat else "skull"
	result_art.accent=ArenaUI.GOLD if victory else Color("9fc4ff") if retreat else ArenaUI.DANGER;result_art.queue_redraw()
	result_kicker.add_theme_color_override("font_color",ArenaUI.ACCENT if victory else ArenaUI.DANGER if guild.state.game_over else ArenaUI.MUTED)
	result_panel.add_theme_stylebox_override("panel",ArenaUI.frame(ArenaUI.window_style(Color("a88a4a") if victory else ArenaUI.WINDOW_RIM)))
	var losses: Dictionary=guild.state.death_losses_by_result_id.get(result.result_id,{})
	var death_loss: float=losses.values().reduce(func(a,b):return a+float(b),0.0)
	var penalty: float=20 if result.end_reason==BattleEndReason.Value.DEFEAT else 0
	# 빚 계약 (passive card): a lost or left battle costs more player HP.
	var debt: Dictionary=battle.get_meta("debt_result",{}) if is_instance_valid(battle) else {}
	penalty+=float(debt.get("hp",0))
	result_losses.text="유닛 손실 %d명 · 플레이어 HP -%s"%[result.dead_member_ids.size(),ArenaUI.number(death_loss+penalty)]
	# Nothing lost: no loss line after a win.
	result_losses.visible=not result.dead_member_ids.is_empty() or death_loss+penalty>0
	# A battle left or lost with nothing lost still says so (the box is never empty).
	if not result_losses.visible and not victory:result_losses.text="손실 없음";result_losses.visible=true
	result_losses.add_theme_color_override("font_color",ArenaUI.DANGER)
	result_rewards.visible=room.reward_claimed and victory
	if result_rewards.visible:
		var equipment_gold: int=0
		for id in result.surviving_member_ids:equipment_gold+=int(result.member_victory_gold.get(id,0))
		result_rewards.text="골드 +%s · 토큰 +%d"%[ArenaUI.grouped(room.gold_reward+equipment_gold),room.token_reward]
		_count_up(room.gold_reward+equipment_gold,room.token_reward)
	if result.bounty_gold>0:
		result_rewards.text=(result_rewards.text+"\n" if result_rewards.visible else "")+"현상금 +%d G"%result.bounty_gold;result_rewards.visible=true
	if room.cleared and room.item_choice!=&"" and room.item_choice!=&"skip" and ClearRewards.valid(room.item_choice):
		result_rewards.text=(result_rewards.text+"\n" if result_rewards.visible else "")+"보상: "+ClearRewards.title(room.item_choice);result_rewards.visible=true
	if result.greed_gold>0:
		result_rewards.text=(result_rewards.text+"\n" if result_rewards.visible else "")+"탐욕 +%d G"%result.greed_gold;result_rewards.visible=true
	# 현상금 · 빚 계약 (strategy cards): their gold.
	var card_gold: Array=[]
	var bounty_paid: int=int(battle.get_meta("card_bounty_gold",0)) if is_instance_valid(battle) else 0
	if bounty_paid>0:card_gold.append("현상금 카드 +%d G"%bounty_paid)
	if int(debt.get("gold",0))>0:card_gold.append("빚 계약 +%d G"%int(debt.gold))
	var win_cards: Dictionary=battle.get_meta("win_cards",{}) if is_instance_valid(battle) else {}
	for kind in win_cards:card_gold.append("%s +%d G · 토큰 +%d"%[StrategyCardCatalog.get_card(kind).display_name,int(win_cards[kind].gold),int(win_cards[kind].tokens)])
	if not card_gold.is_empty():result_rewards.text=(result_rewards.text+"\n" if result_rewards.visible else "")+" · ".join(card_gold);result_rewards.visible=true
	# 망고 도시락 (passive card): the survivors' healing, with a heal effect over the result.
	var lunch: Dictionary=battle.get_meta("lunchbox_healed",{}) if is_instance_valid(battle) else {}
	if not lunch.is_empty():
		result_rewards.text=(result_rewards.text+"\n" if result_rewards.visible else "")+"망고 도시락 · %d명 HP +%d"%[lunch.size(),roundi(lunch.values().reduce(func(x,y):return x+float(y),0.0))];result_rewards.visible=true
		if not result_rewards.has_node("LunchHeal"):var heal:=LunchHeal.new();heal.name="LunchHeal";result_rewards.add_child(heal)
	# 시너지 results on one line (크리스마스 선물, 신성, 월급, 마법 토큰), each with its own effect.
	var syn_parts: Array=[]
	var gift: Dictionary=battle.get_meta("christmas_gift",{}) if is_instance_valid(battle) else {}
	if not gift.is_empty():
		syn_parts.append("선물 "+String(gift.text))
		if not result_rewards.has_node("GiftPop"):var pop:=GiftPop.new();pop.name="GiftPop";result_rewards.add_child(pop)
	var light: int=int(battle.get_meta("light_result",0)) if is_instance_valid(battle) else 0
	if light>0:
		syn_parts.append("신성 +%d"%light)
		if not result_rewards.has_node("LightPop"):var glow:=LightPop.new();glow.name="LightPop";result_rewards.add_child(glow)
	var city: Dictionary=battle.get_meta("city_result",{}) if is_instance_valid(battle) else {}
	if city.has("text"):
		syn_parts.append(String(city.text))
		if city.get("paid",false) and not result_rewards.has_node("CoinPop"):var coins:=CoinPop.new();coins.name="CoinPop";result_rewards.add_child(coins)
	var magic: Dictionary=battle.get_meta("magic_result",{}) if is_instance_valid(battle) else {}
	if magic.has("text"):syn_parts.append(String(magic.text))
	var luck: Dictionary=battle.get_meta("luck_result",{}) if is_instance_valid(battle) else {}
	if luck.has("text"):syn_parts.append(String(luck.text))
	if not syn_parts.is_empty():
		result_rewards.text=(result_rewards.text+"\n" if result_rewards.visible else "")+" · ".join(syn_parts);result_rewards.visible=true
	var magic_open: bool=SynergyCatalog.magic_shop(guild.state).get("open",false)
	# The 마법 토큰 상점 gets its own row under 통계 · 탐험 지도로, so that row keeps its width.
	if magic_open and shop_button==null:
		shop_button=Button.new();shop_button.name="MagicShop";shop_button.text="마법 토큰 상점";shop_button.size_flags_horizontal=Control.SIZE_SHRINK_CENTER;ArenaUI.with_icon(shop_button,"magic_token",18)
		ArenaUI.bind(shop_button,func():MagicShop.open(self,tower_controller).bought.connect(func():_update_wallet_after_shop()));result_column.add_child(shop_button)
	if shop_button!=null:shop_button.custom_minimum_size=Vector2(minf(420,get_viewport_rect().size.x-56),48);result_column.move_child(shop_button,result_actions.get_index()+1)
	# The heading only over a won room's rewards.
	# No heading over the rewards: "골드 +N · 토큰 +N" reads on its own.
	result_reward_head.visible=false
	result_label.hide();result_banner.hide()
	_show_item_reward()
	_sync_rich();_fit_result_art()
	# Tutorial: no rewards; the result keeps only the way back to the map.
	if tower_controller.tutorial:
		result_rewards.hide();result_reward_head.hide();result_reward_rich.hide()
		for child in result_actions.get_children():child.visible=child==next_button
	_sync_shop_button()
## The 마법 토큰 상점 button shows with the result buttons while the shop is open (never in the tutorial).
var shop_button: Button
func _sync_shop_button() -> void:
	if shop_button==null:return
	shop_button.visible=result_actions.visible and SynergyCatalog.magic_shop(guild.state).get("open",false) and not tower_controller.tutorial
## Tutorial: no 시너지, so no tracker either.
func _update_synergies() -> void:
	if tower_controller!=null and tower_controller.tutorial:
		if synergy_tracker!=null:synergy_tracker.visible=false
		return
	super._update_synergies()
## The clear reward of a won room. While it waits for a pick the page shows the three cards with
## 보상 받기 and 통계 only (no skip, no map button); a taken item gets its 획득 show, then the
## usual result (통계 · 탐험 지도로) comes back with the reward listed.
func _show_item_reward() -> void:
	if is_instance_valid(reward_row):reward_row.queue_free();reward_row=null
	var pending: bool=room.cleared and not room.item_choices.is_empty() and room.item_choice==&""
	result_actions.visible=not pending;_sync_shop_button()
	if not pending:return
	reward_row=ItemRewardRow.new();reward_row.custom_minimum_size.x=minf(420,get_viewport_rect().size.x-56)
	result_column.add_child(reward_row);result_column.move_child(reward_row,result_actions.get_index())
	reward_row.setup(room.item_choices,&"",ItemRewards.reward_odds(room))
	reward_row.picked.connect(_pick_item_reward);reward_row.stats_requested.connect(_open_stats)
	next_button.disabled=true
	# 보물 수호자: the chest opens first (once per room), then the cards come up.
	if &"treasure_guard" in room.trials and UiMotion.enabled and treasure_shown!=room.room_id:
		treasure_shown=room.room_id;reward_row.modulate.a=0
		var row: ItemRewardRow=reward_row
		TreasureChestShow.play(result_overlay).finished.connect(func():
			if is_instance_valid(row):row.modulate.a=1;UiMotion.pop(row,0,.9,Motion.ENTER))
func _pick_item_reward(kind: StringName) -> void:
	var result: Dictionary=tower_controller.content_action(&"pick_reward",{"kind":kind})
	if not result.ok:return
	if is_instance_valid(reward_row):reward_row.queue_free();reward_row=null
	result_wallet.updates_suspended=false
	var done:=func():
		if is_instance_valid(battle) and battle.result!=null:_format_result(battle.result)
		else:_show_item_reward()
		next_button.disabled=false
		if result_column!=null:UiMotion.pop(result_column,0,.96,Motion.ENTER)
	# An item gets its 획득 show; other rewards land at once (the wallet shows gold and tokens).
	if ClearRewards.item_kind(kind)!=&"":ItemGainShow.play(result_overlay,ClearRewards.item_kind(kind)).finished.connect(done)
	else:done.call()

## 망고 도시락's heal on the result: green light and rising plus signs over the rewards (1.6 s;
## shown at once and still with UI animation off).
## The wallet follows purchases in the 마법 토큰 상점.
func _update_wallet_after_shop() -> void:
	if result_wallet!=null and result_wallet.has_method("refresh"):result_wallet.refresh()
## 도시 월급 정산: coins shower over the reward lines.
class CoinPop extends Control:
	var age: float = 0
	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE;set_anchors_preset(Control.PRESET_FULL_RECT)
		if not GameSettings.motion:age=1.2
	func _process(dt: float) -> void:
		if GameSettings.motion:age+=dt
		if age>2.0:set_process(false)
		queue_redraw()
	func _draw() -> void:
		var fade: float=1-clampf((age-1.3)/.7,0,1)
		for i in range(12):
			var x: float=size.x*(.08+.07*i);var y: float=-10+fmod(age*180+i*37,size.y+20)
			draw_circle(Vector2(x,y),5,Color(ArenaUI.GOLD,fade));draw_arc(Vector2(x,y),5,0,TAU,12,Color(Color("8a6a2a"),fade),1.2)
## 신성 gained (찬란한 혜성): golden rays sweep the reward lines.
class LightPop extends Control:
	var age: float = 0
	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE;set_anchors_preset(Control.PRESET_FULL_RECT)
		if not GameSettings.motion:age=1.2
	func _process(dt: float) -> void:
		if GameSettings.motion:age+=dt
		if age>2.4:set_process(false)
		queue_redraw()
	func _draw() -> void:
		var a: float=sin(clampf(age/2.4,0,1)*PI);var mid:=Vector2(size.x*.5,size.y-14)
		VfxArt.glow(self,mid,size.x*.5,Color("ffe27a"),.3*a)
		for i in range(7):
			var ang: float=-PI*.5+(i-3)*.3+age*.3;draw_line(mid,mid+Vector2.from_angle(ang)*(60+20*a),Color(Color("fff3c0"),.5*a),2)
		VfxArt.star(self,mid+Vector2(-size.x*.3,-10),9*a,Color("fff3c0"),a);VfxArt.star(self,mid+Vector2(size.x*.32,-16),7*a,Color("ffe27a"),a)
## 크리스마스 선물: a red gift box hops up, its lid flies off and gold sparkles burst out.
class GiftPop extends Control:
	var age: float = 0
	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE;set_anchors_preset(Control.PRESET_FULL_RECT)
		if not GameSettings.motion:age=1.0
	func _process(dt: float) -> void:
		if GameSettings.motion:age+=dt
		if age>2.2:set_process(false)
		queue_redraw()
	func _draw() -> void:
		var k: float=clampf(age/.5,0,1);var open: float=clampf((age-.45)/.35,0,1);var fade: float=1-clampf((age-1.6)/.6,0,1)
		var at:=Vector2(size.x-26,size.y-16-sin(k*PI)*10);var box:=Rect2(at-Vector2(11,9),Vector2(22,18))
		draw_rect(box,Color("d8344a"));draw_rect(Rect2(at.x-2,box.position.y,4,18),Color("ffd65c"))
		var lid:=Rect2(at+Vector2(-13,-14)+Vector2(10,-26)*open,Vector2(26,6));draw_set_transform(lid.get_center(),open*.9,Vector2.ONE)
		draw_rect(Rect2(-lid.size*.5,lid.size),Color("e8485e"));draw_rect(Rect2(Vector2(-2,-3),Vector2(4,6)),Color("ffd65c"));draw_set_transform(Vector2.ZERO)
		if open>0 and fade>0:
			VfxArt.glow(self,at+Vector2(0,-8),40,Color("ffd65c"),.4*fade)
			for i in range(9):
				var a: float=-PI*.5+(i-4)*.32;var p: Vector2=at+Vector2(0,-8)+Vector2.from_angle(a)*(8+46*open)
				VfxArt.star(self,p,5*fade,Color("fff1c8"),fade)
class LunchHeal extends Control:
	var age: float = 0
	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE;set_anchors_preset(Control.PRESET_FULL_RECT)
		if not GameSettings.motion:age=.8
	func _process(dt: float) -> void:
		if GameSettings.motion:age+=dt
		if age>1.6:queue_free()
		queue_redraw()
	func _draw() -> void:
		var k: float=clampf(age/1.6,0,1);var a: float=sin(k*PI)
		VfxArt.glow(self,Vector2(size.x*.3,size.y-10),70,ArenaUI.HP,.35*a)
		ArenaIcon.draw(self,Vector2(size.x-18,size.y-12),"lunchbox",22,Color(1,1,1,a))
		for i in range(6):
			var p:=Vector2(size.x*(.1+.15*i),size.y-4-(30+i*7)*k)
			draw_line(p-Vector2(4,0),p+Vector2(4,0),Color(ArenaUI.HP,a),2);draw_line(p-Vector2(0,4),p+Vector2(0,4),Color(ArenaUI.HP,a),2)
