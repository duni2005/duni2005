class_name TowerScreen
extends Control
signal main_menu_requested
## Dungeon map of the current floor, stairs to the next one, and tower cutscenes.
var controller := TowerController.new()
var wallet: WalletBar
var body: VBoxContainer
var map_scroll: DungeonMap
var cinematic: TowerCinematic
var room_buttons: Dictionary = {}
var content_screen: TowerContentScreen
var guild_dialog: AcceptDialog
var guild_panel: GuildManagementPanel
var battle_screen: TowerBattleScreen
var confirm_abandon: ConfirmationDialog
var failure: TowerFailure
var reward_dialog: AcceptDialog
var reward_panel: ConquestRewardPanel
var reward_title: Label
var new_button: Button
var abandon_button: Button
var resume_saved: bool=false
var save_label: Label
var manual_save_button: Button
var main_button: Button
var notice: Label
var menu_dialog: AcceptDialog
var menu_button: Button
var guild_button: Button
var fx: TowerSceneDirector
var watched_run: String=""
var known_floors: Dictionary={}
## Floor conquests, chapter clears and stair openings wait here until the map is on screen and idle.
var map_shows: Array[Dictionary]=[]
var known_unlocked: int=0
var map_rendered_run: String=""
var confirm_new: ConfirmationDialog
var confirm_ascend: ConfirmationDialog
func _exit_tree() -> void:controller.release_runtime_connections()
func _ready() -> void:
	ArenaUI.install(self)
	fx=TowerSceneDirector.new();add_child(fx)
	get_window().gui_embed_subwindows=true
	get_window().size_changed.connect(_fit_display)
	_fit_display()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin:=MarginContainer.new();margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(margin)
	for side in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+side,16)
	ArenaUI.safe_margin(margin)
	body=VBoxContainer.new();margin.add_child(body)
	var top:=HBoxContainer.new();top.custom_minimum_size.y=44;body.add_child(top)
	var heading:=Label.new();heading.name="TowerHeading";heading.text="두니 타워 · 탐험 지도";heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL;heading.add_theme_font_override("font",ArenaUI.heading_font());heading.add_theme_font_size_override("font_size",19);top.add_child(heading)
	top.add_child(ArtifactWindow.button(func():return controller.guild.state))
	guild_button=make_nav_button(top,"guild",open_guild);guild_button.custom_minimum_size=Vector2(44,44);guild_button.tooltip_text="유닛 / 인벤토리 / 강화"
	menu_button=make_nav_button(top,"menu",_open_menu);menu_button.custom_minimum_size=Vector2(44,44);menu_button.tooltip_text="메뉴";TutorialTargets.add("map_menu",menu_button)
	wallet=WalletBar.new();wallet.guild=controller.guild;body.add_child(wallet)
	menu_dialog=AcceptDialog.new();menu_dialog.title="메뉴";menu_dialog.get_ok_button().text="닫기";add_child(menu_dialog);ArenaModalBackdrop.new().connect_window(menu_dialog,self)
	var actions:=VBoxContainer.new();actions.custom_minimum_size.x=248;actions.add_theme_constant_override("separation",8);menu_dialog.add_child(actions);ArenaUI.dialog_header(menu_dialog,actions,"메뉴")
	new_button=make_button(actions,"새 런",_request_new_run)
	abandon_button=make_button(actions,"탐험 포기",func():menu_dialog.hide();confirm_abandon.popup_centered())
	ArenaUI.danger(abandon_button)
	if controller.save_manager!=null:
		manual_save_button=make_button(actions,"저장",_manual_save)
		main_button=make_button(actions,"메인으로",_main_menu)
		save_label=Label.new();save_label.add_theme_font_size_override("font_size",11);save_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;save_label.mouse_filter=Control.MOUSE_FILTER_IGNORE;save_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT);save_label.offset_left=-250;save_label.offset_top=-22;add_child(save_label)
		controller.save_manager.status_changed.connect(_save_status)
	map_scroll=DungeonMap.new();map_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_child(map_scroll)
	# 길드 계획 in the map's bottom right corner (대전: right over the player's own icon).
	var plan: Button=GuildPlanWindow.button(func():GuildPlanWindow.open(get_tree(),controller.guild));map_scroll.add_child(plan)
	plan.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT);plan.offset_left=-72;plan.offset_top=-70;plan.offset_right=-8;plan.offset_bottom=-8
	map_scroll.stairs_pressed.connect(_stairs_pressed);map_scroll.reward_pressed.connect(show_reward)
	TutorialTargets.provide("next_floor_room",func():return Rect2() if not map_scroll.stairs.is_visible_in_tree() or map_scroll.building() or map_scroll.unlocking() else TutorialTargets.control_rect(map_scroll.stairs),self)
	var sky: Control=map_scroll.make_backdrop();add_child(sky);move_child(sky,margin.get_index())
	var cinematic_layer:=CanvasLayer.new();cinematic_layer.layer=1050;add_child(cinematic_layer)
	cinematic=TowerCinematic.new();cinematic.theme=ArenaUI.get_theme();cinematic_layer.add_child(cinematic);cinematic.finished.connect(_cinematic_done)
	map_scroll.hold=cinematic.active
	notice=Label.new();notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;body.add_child(notice);notice.add_theme_font_size_override("font_size",12);notice.hide()
	confirm_abandon=ConfirmationDialog.new();confirm_abandon.title="탐험 포기";confirm_abandon.dialog_text="탐험을 포기하면 바로 타워 정복 실패로 처리되고,\n지금까지의 진행은 이어할 수 없습니다.\n정말 포기하겠습니까?";confirm_abandon.ok_button_text="포기하기";confirm_abandon.cancel_button_text="계속 탐험";add_child(confirm_abandon);ArenaUI.confirm(confirm_abandon,self,true)
	confirm_abandon.confirmed.connect(func():if controller.abandon(true):show_map())
	confirm_ascend=ConfirmationDialog.new();confirm_ascend.title="다음 층";confirm_ascend.dialog_text="아직 클리어하지 않은 방이 있습니다.\n다음 층으로 이동하겠습니까?";confirm_ascend.ok_button_text="이동";confirm_ascend.cancel_button_text="취소";add_child(confirm_ascend);ArenaUI.confirm(confirm_ascend,self)
	confirm_ascend.confirmed.connect(_ascend)
	reward_dialog=AcceptDialog.new();reward_dialog.title="층 정복 보상";add_child(reward_dialog)
	var reward_column:=VBoxContainer.new();reward_column.add_theme_constant_override("separation",18);reward_dialog.add_child(reward_column)
	ArenaUI.dialog_header(reward_dialog,reward_column,"층 정복 보상");reward_title=reward_column.get_child(0).get_child(0)
	reward_panel=ConquestRewardPanel.new();reward_panel.custom_minimum_size.x=280;reward_column.add_child(reward_panel)
	ArenaModalBackdrop.new().connect_window(reward_dialog,self)
	confirm_new=ConfirmationDialog.new();confirm_new.title="새 런";confirm_new.dialog_text="저장된 탐험을 새 런으로 교체하겠습니까?";confirm_new.ok_button_text="교체";confirm_new.cancel_button_text="취소";add_child(confirm_new);ArenaUI.confirm(confirm_new,self,true);confirm_new.confirmed.connect(new_run)
	if not resume_saved:new_run()
	guild_dialog=AcceptDialog.new();guild_dialog.title="유닛";guild_dialog.get_ok_button().text="닫기";add_child(guild_dialog)
	guild_panel=GuildManagementPanel.new();guild_panel.controller=controller;guild_dialog.add_child(guild_panel);guild_panel.modified.connect(_refresh_wallet);guild_panel.promoted.connect(func(e):guild_dialog.hide();_present_content(e);reopen_guild=controller.tutorial)
	# Closing 길드관리 on the map is back on the map.
	guild_dialog.visibility_changed.connect(func():if not guild_dialog.visible and controller.guild.state.tower.phase==&"route":TutorialEvents.emit("map_entered"))
	guild_panel.home_requested.connect(_main_menu)
	if resume_saved:route_loaded()
## During the tutorial the menu is the tutorial's own (메인으로 / 건너뛰기).
func _open_menu() -> void:
	if TutorialManager.active!=null:TutorialManager.active.open_menu()
	else:menu_dialog.popup_centered(Vector2i(280,0))
func _request_new_run() -> void:
	menu_dialog.hide()
	if controller.save_manager==null:new_run()
	else:confirm_new.popup_centered()
func _save_status(result: SaveLoadResult) -> void:
	if save_label==null:return
	save_label.text="저장됨" if result.ok() else "전투가 끝난 후 저장할 수 있습니다." if result.code==SaveLoadResult.Code.BUSY else "저장 실패 · "+result.detail
func _manual_save() -> void:
	controller.save_manager.manual_save(controller)
func _main_menu() -> void:
	if controller.save_manager==null:main_menu_requested.emit();return
	if not controller.save_manager.safe(controller):return
	if controller.save_manager.manual_save(controller).ok():main_menu_requested.emit()
func route_loaded() -> void:
	var phase: StringName=controller.guild.state.tower.phase
	if phase in [&"route",&"gameover",&"result"]:
		# A result is already settled. Display stored room status, never settle again.
		show_map()
		if phase==&"result":
			var node: RoomState=controller.current_room()
			# A win saved before its item was picked: pick (or skip) here, then go on.
			if controller.content!=null and controller.content.pending_reward(node):
				var row:=ItemRewardRow.new();row.with_stats=false;body.add_child(row);row.setup(node.item_choices,&"",ItemRewards.reward_odds(node))
				row.picked.connect(func(kind):
					if not controller.content_action(&"pick_reward",{"kind":kind}).ok:return
					row.queue_free()
					if ClearRewards.item_kind(kind)!=&"":ItemGainShow.play(self,ClearRewards.item_kind(kind)).finished.connect(func():if controller.return_map():show_map())
					elif controller.return_map():show_map())
			else:make_button(body,"정산 완료 · 지도로 계속",func():if controller.return_map():show_map())
	else:_show_selected_room()
	_show_item_notice()
## Shown once after continuing a save the 0.94 item conversion changed (refunded items).
func _show_item_notice() -> void:
	var note: String=controller.guild.state.item_notice
	if note.is_empty():return
	controller.guild.state.item_notice="";controller.request_save()
	var dialog:=AcceptDialog.new();dialog.title="아이템 개편 안내";dialog.dialog_text=note;dialog.get_ok_button().text="확인";add_child(dialog);ArenaUI.confirm(dialog,self)
	dialog.confirmed.connect(dialog.queue_free);dialog.popup_centered(Vector2i(mini(360,int(get_viewport_rect().size.x)-24),0))
## The run is over: the tower failure screen takes over. Leaving it to the main menu deletes the
## save (nothing to continue); 다시하기 starts a fresh run in its place.
func show_failure() -> void:
	if is_instance_valid(failure) or not controller.guild.state.game_over:return
	failure=TowerFailure.new();add_child(failure);failure.open(controller)
	failure.main_menu.connect(func():
		if controller.save_manager!=null:controller.save_manager.discard()
		main_menu_requested.emit())
	failure.retry.connect(func():
		BackgroundMusic.reset(&"tower");new_run())
func show_notice(text: String) -> void:
	if notice!=null:notice.text=text;notice.modulate=ArenaUI.GOLD;notice.visible=not text.is_empty()
func make_nav_button(parent: Node,kind: String,callback: Callable) -> Button:
	var button:=ArenaUI.nav_button(kind,callback);parent.add_child(button);return button
func make_button(parent: Node,text: String,callback: Callable) -> Button:
	var button:=Button.new();button.text=text;button.custom_minimum_size=Vector2(0,44);var symbol: String={"새 런":"restart","탐험 포기":"give_up","저장":"save","메인으로":"home"}.get(text,"");
	if not symbol.is_empty():ArenaUI.with_icon(button,symbol)
	ArenaUI.bind(button,callback);parent.add_child(button);return button
func new_run() -> void:
	# Active attempts cannot be disposed via an unrelated navigation button.
	if controller.guild!=null and controller.guild.state.tower.phase in [&"deploy",&"battle",&"event_active"]:return
	if is_instance_valid(failure):failure.queue_free();failure=null
	if is_instance_valid(battle_screen):remove_child(battle_screen);battle_screen.queue_free();battle_screen=null
	var seed_value: int=Time.get_ticks_usec()
	controller.new_run(seed_value,seed_value^0x35a921)
	show_map()
func show_map() -> void:
	BackgroundMusic.play(&"tower")
	if is_instance_valid(content_screen) or is_instance_valid(battle_screen):UiTransition.play("back",TypeArt.word(&"map"))
	if is_instance_valid(content_screen):remove_child(content_screen);content_screen.queue_free();content_screen=null
	if is_instance_valid(battle_screen):remove_child(battle_screen);battle_screen.queue_free();battle_screen=null
	body.get_parent().show();map_scroll.show()
	var placeholder = body.get_node_or_null("RoomPlaceholder")
	if placeholder != null: body.remove_child(placeholder);placeholder.queue_free()
	var run: RunState=controller.guild.state;var state: TowerRunState=run.tower
	wallet.guild=controller.guild
	# Room transactions were already animated in the room's own wallet.
	wallet.snap();UiMotion.enter.call_deferred(self)
	var heading: Label=body.find_child("TowerHeading",true,false)
	if heading!=null:TitleFx.attach(heading,TypeArt.word(&"tower")).play()
	if body.find_child("TowerHeading",true,false)!=null:body.find_child("TowerHeading",true,false).text="두니 타워 · 탐험 지도"
	# Prior transactions were already shown in their room. Do not leak raw IDs
	# or prediction enum strings as a permanent footer over the map.
	if notice!=null:notice.hide()
	wallet.text="두니 타워 · %s\n플레이어 HP %.0f / %.0f   🪙 %d   💎 %d   생존 %d/%d"%["게임오버" if run.game_over else "정복 완료" if state.conquered else "탐험 지도",run.player_hp,run.player_max_hp,run.gold,run.tokens,controller.guild.living_members().size(),controller.guild.all_members().size()]
	wallet.text+="\n챕터 %d · 최고 해금 %d층"%[state.current_chapter,state.unlocked_floor+1]
	if run.game_over:show_notice("게임오버 · "+("탐험 포기" if String(state.result)=="abandon" else "플레이어 HP 소진" if run.player_hp<=0 else "생존 길드원 없음"))
	if run.game_over:wallet.text+="\n"+ ("탐험을 포기했습니다." if String(state.result)=="abandon" else "플레이어 HP가 소진되었습니다." if run.player_hp<=0 else "생존 길드원이 없습니다.")
	if run.game_over:call_deferred("show_failure")
	abandon_button.disabled=run.game_over
	if map_rendered_run!=run.run_id or room_buttons.size()!=state.map.rooms.size():
		for card in room_buttons.values():card.queue_free()
		room_buttons.clear();map_rendered_run=run.run_id;map_scroll.floor_index=-1
		for floor in state.map.floors:
			for id in floor.room_ids:
				var button:=ArenaCard.new();button.card_type="dungeon_room";button.toggle_mode=true
				ArenaUI.bind(button,select_room.bind(id));map_scroll.add_room(id,button);room_buttons[id]=button
				# Tutorial target: the room's button, once the floor's build has finished.
				TutorialTargets.provide("room:"+id,func():return Rect2() if not is_instance_valid(button) or not button.is_visible_in_tree() or map_scroll.building() or map_scroll.unlocking() else TutorialTargets.control_rect(button),self)
	_refresh_map_cards()
	map_scroll.play_unfold()
	TutorialTargets.add("guild_button",guild_button) # the map's own (a room screen has another)
	TutorialEvents.emit("map_entered")
## Only the current floor's rooms are on the sheet; earlier floors are behind the party.
func _refresh_map_cards() -> void:
	var run: RunState=controller.guild.state;var state: TowerRunState=run.tower;var depth: int=controller.current_floor()
	for floor in state.map.floors:
		for id in floor.room_ids:
			var room: RoomState=state.map.get_room(id);var button: ArenaCard=room_buttons[id]
			var kind: String=RoomType.LABELS.get(room.visible_kind(),"미탐험")
			if (room.discovered or room.publicly_visible) and room.room_type==RoomType.EVENT:kind=ArenaUI.EVENT_NAMES.get(room.event_type,kind)
			var marker: String="√ 클리어" if room.cleared else "소비 완료" if room.consumed else "방문함" if room.visited else "발견" if room.discovered or room.publicly_visible else "탐험 가능"
			button.text="%d번 방\n%s\n%s"%[room.lane+1,kind,marker];button.title=kind;button.subtitle="%d"%(room.lane+1);button.status_text=marker
			button.kind=String(room.event_type) if (room.discovered or room.publicly_visible) and room.room_type==RoomType.EVENT else String(room.visible_kind()) if room.visible_kind()!=&"" else "hidden"
			button.sold=room.cleared;button.spent=room.consumed or room.cleared and RoomType.is_combat(room.room_type)
			button.locked=id in controller.locked_rooms
			button.set_pressed_no_signal(id==state.selected_room_id);button.disabled=floor.floor_index!=depth or run.game_over or button.locked
			button.queue_redraw()
	var floor: FloorState=state.map.floors[depth]
	map_scroll.title="%d층 · %s"%[depth+1,TowerSceneDirector.CHAPTER_NAMES.get(floor.chapter_index,"")]
	map_scroll.chapter=floor.chapter_index
	map_scroll.progress=_floor_progress(floor,state)
	map_scroll.reward_button.text="층 정복 보상"+(" √" if floor.conquered else "");map_scroll.reward_button.fraction=float(floor.cleared_count)/maxi(1,floor.room_ids.size());map_scroll.reward_button.queue_redraw()
	map_scroll.show_floor(depth,floor.room_ids,run.run_id)
	# A stair opening still waiting for its cutscene keeps the stairs shut until it plays.
	map_scroll.set_stairs(controller.can_ascend() and not map_shows.any(func(e):return e.kind=="unlock" and e.floor==depth+1))
func _floor_progress(floor: FloorState,state: TowerRunState) -> String:
	var text: String="클리어 %d / %d"%[floor.cleared_count,floor.room_ids.size()]
	if controller.can_ascend():return text+"  ·  다음 층 계단이 열렸습니다"
	if floor.floor_index<state.map.floors.size()-1:
		text+="  ·  다음 층 %d / %d"%[mini(floor.cleared_count,floor.required_clear_count),floor.required_clear_count]
		var milestone: String=TowerController.milestone_name(state.map,floor)
		if milestone!="":text+=" + "+milestone
	return text
## Stairs with rooms still uncleared on this floor ask first.
func _stairs_pressed() -> void:
	var floor: FloorState=controller.guild.state.tower.map.floors[controller.current_floor()]
	if floor.cleared_count<floor.room_ids.size():confirm_ascend.popup_centered()
	else:_ascend()
## Stairs: climb to the next floor. Crossing into a new chapter plays the chapter-clear cutscene.
func _ascend() -> void:
	var before: int=controller.guild.state.tower.current_chapter
	if not controller.ascend():return
	var after: int=controller.guild.state.tower.current_chapter
	# A loading screen covers the climb with the tower theme playing on. The chapter clear already
	# played on the map when the boss fell; a new chapter opens on its title shot.
	var enter_chapter:=func():
		if after>before:_chapter_banner(after,false)
		TutorialEvents.emit("floor_entered",{"floor":controller.current_floor()+1})
		_payday(false)
	LoadingScreen.run(self,show_map,enter_chapter,true)
## 챕터 입장 / 클리어: a text banner over the map instead of the old cutscenes.
func _chapter_banner(chapter: int,cleared: bool) -> void:
	if fx==null or chapter<1:return
	var cname: String=TowerSceneDirector.CHAPTER_NAMES.get(chapter,"")
	if cleared:fx.enqueue({"kind":"chapter","key":"chapter_clear:%d"%chapter,"kicker":"CHAPTER %d  ·  CLEAR"%chapter,"title":"%s 정복"%cname,"detail":"다음 챕터로 오르는 계단이 열렸습니다"})
	else:fx.enqueue({"kind":"chapter","key":"chapter_enter:%d:%d"%[chapter,Time.get_ticks_msec()],"kicker":"CHAPTER %d"%chapter,"title":cname,"detail":""})
func _cinematic_done() -> void:
	# After a chapter clear the victory music fades out fully, then the tower theme resumes.
	if cinematic.mode=="clear":BackgroundMusic.play(&"tower")
	map_scroll.play_unfold()
func select_room(id: String) -> void:
	if is_instance_valid(battle_screen) or is_instance_valid(content_screen):return
	var target: RoomState=controller.guild.state.tower.map.get_room(id)
	var discovered: bool=target!=null and not target.discovered
	var origin: Vector2=room_buttons[id].get_global_rect().get_center() if room_buttons.has(id) else get_viewport_rect().size*.5
	get_tree().root.set_meta("action_point",origin)
	var code: TowerNavigationPolicy.Code=controller.select_room(id)
	if code==TowerNavigationPolicy.Code.COMPLETED:fx.toast("이미 완료한 방입니다","flag");return
	if code!=TowerNavigationPolicy.Code.OK:show_notice("지금은 이 방에 들어갈 수 없습니다.");return
	_show_selected_room()
	TutorialEvents.emit("room_entered",{"room_id":id})
	if discovered and target!=null:
		_update_fx_context()
		fx.enqueue({"kind":"entry","room_id":id,"key":"entry:"+id,"icon":{"battle":"room_battle"}.get(String(target.room_type),String(target.room_type)) if target.room_type!=RoomType.EVENT else String(target.event_type),"title":RoomType.LABELS[target.room_type],"word":TypeArt.room_word(target),"detail":"%d층 · %d번 방"%[target.floor_index+1,target.lane+1]})
		_discovery_flight(id,origin)
func _show_selected_room() -> void:
	if is_instance_valid(battle_screen) or is_instance_valid(content_screen):return
	var room: RoomState=controller.current_room()
	UiTransition.play("forward",TypeArt.room_word(room) if room!=null else "")
	# Battle rooms have their own music (miniboss and chapter boss rooms their own again); every
	# other room keeps the tower theme.
	BackgroundMusic.play(BackgroundMusic.battle_track(room.room_type) if controller.guild.state.tower.phase==&"deploy" else &"tower")
	if controller.guild.state.tower.phase==&"deploy":
		body.get_parent().hide()
		battle_screen=TowerBattleScreen.new();battle_screen.tower_controller=controller;add_child(battle_screen);battle_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		battle_screen.map_requested.connect(func():call_deferred("show_map"))
		battle_screen.presentation_requested.connect(_present_content)
		battle_screen.main_menu_requested.connect(_main_menu)
		battle_screen.run_failed.connect(show_failure)
	else:
		body.get_parent().hide()
		content_screen=TowerContentScreen.new();content_screen.controller=controller;add_child(content_screen)
		content_screen.map_requested.connect(func():call_deferred("show_map"))
		content_screen.abandon_requested.connect(func():confirm_abandon.popup_centered())
		content_screen.main_menu_requested.connect(_main_menu)
		content_screen.presentation_requested.connect(_present_content)
		content_screen.battle_requested.connect(_arena_battle)
## 투기장: its fight was chosen: the room's deployment in place of its page.
func _arena_battle() -> void:
	if is_instance_valid(content_screen):remove_child(content_screen);content_screen.queue_free();content_screen=null
	_show_selected_room()
func show_reward(depth: int) -> void:
	var floor: FloorState=controller.floor_reward(depth)
	if floor==null:return
	reward_title.text="%d층 정복 보상"%(depth+1);reward_panel.set_floor(floor,controller.guild.state.tower.map)
	reward_dialog.popup_centered(Vector2i(mini(390,int(get_viewport_rect().size.x)-28),390))

func _refresh_wallet() -> void:
	wallet.guild=controller.guild
	if body.find_child("TowerHeading",true,false)!=null:body.find_child("TowerHeading",true,false).text="두니 타워 · 탐험 지도"
	wallet.text="두니 타워 · 탐험 지도\n플레이어 HP %.0f / %.0f   🪙 %d   💎 %d   생존 %d/%d"%[controller.guild.state.player_hp,controller.guild.state.player_max_hp,controller.guild.state.gold,controller.guild.state.tokens,controller.guild.living_members().size(),controller.guild.all_members().size()]
func open_guild() -> void:
	if controller.guild.state.tower.phase!=&"route" or controller.guild.state.game_over:return
	guild_panel.show_tab("guild");guild_dialog.popup(ArenaUI.page_rect(self))
	TutorialEvents.emit("guild_menu_opened")

func _fit_display() -> void:
	# Tower UI uses the actual window width; the battle board keeps 800 logical units.
	ArenaUI.fit_window(get_window())

func _find_wallet(node: Node) -> WalletBar:
	if node is WalletBar and node.visible:return node
	for child in node.get_children():
		var found: WalletBar=_find_wallet(child)
		if found!=null:return found
	return null
func _current_wallet() -> WalletBar:
	for dialog in [guild_dialog,content_screen.guild_dialog if is_instance_valid(content_screen) else null,battle_screen.management_dialog if is_instance_valid(battle_screen) else null]:
		if is_instance_valid(dialog) and dialog.visible:
			var nested: WalletBar=_find_wallet(dialog)
			if nested!=null:return nested
	if is_instance_valid(battle_screen) and battle_screen.result_overlay.visible:return battle_screen.result_wallet
	return content_screen.wallet if is_instance_valid(content_screen) else battle_screen.room_hud if is_instance_valid(battle_screen) else wallet
func _wallet_point(kind: String) -> Vector2:return _current_wallet().anchor(kind)
func _resource_origin() -> Vector2:
	if is_instance_valid(battle_screen) and is_instance_valid(battle_screen.battle) and not battle_screen.board.editing:return ArenaUI.control_center(battle_screen.board)
	if is_instance_valid(content_screen) and is_instance_valid(content_screen.board):return ArenaUI.control_center(content_screen.board)
	return get_tree().root.get_meta("action_point",get_viewport_rect().size*.5)
func _update_fx_context() -> void:
	if controller.guild==null or fx==null:return
	var state: TowerRunState=controller.guild.state.tower
	fx.context(controller.guild.state.run_id,state.selected_room_id,String(state.phase))
func _process(_dt: float) -> void:
	_update_fx_context()
	if controller.guild==null or fx==null:return
	var run: RunState=controller.guild.state;var state: TowerRunState=run.tower
	if watched_run!=run.run_id:
		watched_run=run.run_id;known_floors.clear();map_shows.clear();known_unlocked=state.unlocked_floor
		for floor in state.map.floors:known_floors[floor.floor_index]=floor.conquered
		fx.rebase_wallet(run.gold,run.tokens)
		# A fresh run opens on the tower intro; a resumed one on its chapter's title shot.
		if not run.game_over and state.phase==&"route":_chapter_banner(state.current_chapter,false)
		return
	if is_instance_valid(battle_screen) and battle_screen.end_presenting:return
	if is_instance_valid(content_screen) and is_instance_valid(content_screen.battle) and content_screen.battle.finished and not content_screen.rendered_prediction_finished:return
	fx.sync_wallet(_current_wallet(),_resource_origin())
	for floor in state.map.floors:
		if floor.conquered and not known_floors.get(floor.floor_index,false):
			known_floors[floor.floor_index]=true
			var reward: String={&"heal":"전체 길드 HP +20%",&"tokens":"토큰 +2",&"item":"아이템 획득"}.get(floor.bonus,"")
			map_shows.append({"kind":"conquest","floor":floor.floor_index,"detail":"플레이어 HP 회복\n"+reward})
	# Each newly unlocked floor: a chapter clear first when it starts a new chapter, then the stairs.
	while known_unlocked<state.unlocked_floor and known_unlocked+1<state.map.floors.size():
		known_unlocked+=1
		var next: FloorState=state.map.floors[known_unlocked];var previous: FloorState=state.map.floors[known_unlocked-1]
		if next.chapter_index>previous.chapter_index:map_shows.append({"kind":"chapter","chapter":next.chapter_index})
		map_shows.append({"kind":"unlock","floor":known_unlocked,"chapter":next.chapter_index,"new_chapter":next.chapter_index>previous.chapter_index})
	_play_map_shows()
	_report_shows()
	# The screen's own UI steps aside while a cutscene plays.
	var shown: float=0.0 if cinematic.active() else 1.0
	body.get_parent().modulate.a=move_toward(body.get_parent().modulate.a,shown,_dt*3)
## Tutorial: tells when a show has finished (층 정복, 계단 개방, 영입 / 승급).
var shown_kind: String=""
var was_unlocking: bool=false
const SHOW_SEQUENCES={"conquest":"floor_conquered","recruit":"recruit_reveal","promotion":"promote"}
## Tutorial: 길드관리 opens again once the promotion show is over (the tutorial goes on there).
var reopen_guild: bool=false
func _report_shows() -> void:
	var kind: String=String(fx.active.get("kind",""))
	if kind!=shown_kind:
		if SHOW_SEQUENCES.has(shown_kind):TutorialEvents.emit("sequence_finished",{"sequence_id":SHOW_SEQUENCES[shown_kind]})
		if shown_kind=="promotion" and reopen_guild:reopen_guild=false;open_guild()
		shown_kind=kind
	if was_unlocking and not map_scroll.unlocking():TutorialEvents.emit("sequence_finished",{"sequence_id":"next_floor_open"})
	was_unlocking=map_scroll.unlocking()
## Plays the next waiting map presentation once the map is on screen with nothing else running.
## Without cutscenes (tests, motion off) they resolve at once: the stairs simply open.
func _play_map_shows() -> void:
	if map_shows.is_empty():return
	if not TowerCinematic.auto_play():
		for show in map_shows:
			if show.kind=="conquest":fx.enqueue({"kind":"conquest","key":"floor:%d"%show.floor,"floor":show.floor+1,"title":"%d층 정복"%(show.floor+1),"detail":show.detail,"icon":"crown"})
			if show.kind=="unlock":TutorialEvents.emit("sequence_finished",{"sequence_id":"next_floor_open"})
		map_shows.clear();if map_scroll.is_visible_in_tree():_refresh_map_cards()
		return
	var state: TowerRunState=controller.guild.state.tower
	if is_instance_valid(content_screen) or is_instance_valid(battle_screen) or not map_scroll.is_visible_in_tree() or state.phase!=&"route" or controller.guild.state.game_over:return
	if cinematic.active() or not fx.active.is_empty() or not fx.queue.is_empty() or map_scroll.building() or map_scroll.unlocking() or get_tree().root.get_children().any(func(n):return n is LoadingScreen):return
	var show: Dictionary=map_shows.pop_front()
	match show.kind:
		"conquest":fx.enqueue({"kind":"conquest","key":"floor:%d"%show.floor,"floor":show.floor+1,"title":"%d층 정복"%(show.floor+1),"detail":show.detail,"icon":"crown"})
		"chapter":_chapter_banner(show.chapter-1,true)
		"unlock":
			# Only the stairs on the floor being shown can open on screen.
			if show.floor==controller.current_floor()+1:
				var chapter_name: String=TowerSceneDirector.CHAPTER_NAMES.get(show.chapter,"")
				if show.new_chapter:map_scroll.play_unlock("챕터 %d 개방"%show.chapter,"CHAPTER %d  ·  OPEN"%show.chapter,"%s · %d층으로 오르는 계단이 열렸습니다"%[chapter_name,show.floor+1])
				else:map_scroll.play_unlock("%d층 개방"%(show.floor+1),"FLOOR %d  ·  OPEN"%(show.floor+1),"계단으로 다음 층에 오를 수 있습니다")
			_refresh_map_cards()
func _present_content(event: Dictionary) -> void:
	_update_fx_context()
	var origin: Vector2=event.get("point",_resource_origin())
	fx.sync_wallet(_current_wallet(),origin,event)
	if event.get("kind","") in ["recruit","promotion"]:
		fx.enqueue({"kind":event.kind,"room_id":controller.guild.state.tower.selected_room_id,"key":event.get("key",""),"title":event.title,"type":event.type,"stars":event.get("stars",0),"detail":"길드원 영입" if event.kind=="recruit" else "승급 완료 · Lv.%d · 장비 %d칸"%[event.get("level",0),event.get("slots",3)],"delay":.5 if event.kind=="recruit" else 0})
	elif event.has("title"):fx.toast(event.title,event.get("icon","event"),event.get("detail",""))

func _discovery_flight(id: String,origin: Vector2) -> void:
	# New room Controls need a container layout pass before their wallet has a rect.
	await get_tree().process_frame
	if fx!=null and controller.guild.state.tower.selected_room_id==id and controller.guild.state.tower.phase!=&"battle":fx.sync_wallet(_current_wallet(),origin)
## 도시의 영웅 일당: 청산 or 유지 (on entering a floor; 대전: each even round), once per moment.
func _payday(pvp: bool,moment: String="") -> void:
	var run: RunState=controller.guild.state
	if SynergyCatalog.salary(run)<=0:return
	var key: String=moment if not moment.is_empty() else "floor:%d"%controller.current_floor()
	if String(run.synergy_state.get("payday",""))==key or has_node("Payday"):return
	run.synergy_state["payday"]=key
	SynergyView.open_payday(self,run,controller.generator.rng,pvp,func(text: String):
		if not text.is_empty():fx.toast(text,"gold")
		show_map())
