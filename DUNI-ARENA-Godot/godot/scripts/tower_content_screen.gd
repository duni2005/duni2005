class_name TowerContentScreen
extends Control
## Functional room UI. Cards/choices only invoke ID-based domain operations.
signal map_requested
signal abandon_requested
signal presentation_requested(event: Dictionary)
signal main_menu_requested
## 투기장: the fight was chosen, the room's deployment takes over.
signal battle_requested
var battle_cue: BattleCueOverlay
var prediction_end: RetreatPresentation
var wallet: WalletBar
var controller: TowerController
var heading: Label
var status: Label
var column: VBoxContainer
var scroll: ScrollContainer
var content_box: VBoxContainer
var map_button: Button
var footer_gap: Control
const FOOTER_LIFT: float=49
var abandon_button: Button
var guild_dialog: AcceptDialog
var guild_panel: GuildManagementPanel
var revive_selection: Array[String] = []
var selecting_revive: bool = false
## What the member picker is choosing for: &"rest" (up to REST_REVIVE_LIMIT dead members),
## &"revive" (one dead member, token shop), &"restore" (one hurt living member, token shop) or
## &"mango" (one dead member, mango sapling).
var pick_mode: StringName = &"rest"
var board: DeploymentBoard
## Watch speed for the prediction battle (1×/2×/4×), shown under its field while it runs.
var speed_row: HBoxContainer
var speed_buttons: Dictionary={}
## 일시정지 for the watched prediction battle.
var pause_button: Button
var watch_paused: bool=false
var battle: BattleManager
var rendered_prediction_finished: bool = false
## "예측 실패 · N팀 전멸" + 빠른 종료 while the prediction battle runs on without the picked team.
var fail_row: HBoxContainer
var content_tab: String="goods"
## Shop and recruit rooms share the guild's inventory and upgrade tabs.
const SHOP_TABS=[["goods","아이템/전략카드"],["inventory","장비"],["upgrade","강화"]]
const RECRUIT_TABS=[["recruit","모집"],["dismiss","길드원 추방"],["inventory","장비"],["upgrade","강화"]]
const BLACKSMITH_TABS=[["enhance","아이템 강화"],["shop","상점"],["sell","판매"]]
## Blacksmith: the item chosen on the 강화 tab.
var forge_pick: int=0
## Gambler's room: the game just played (its result animates once) and its toast, held until the
## animation ends so the wallet and toast do not give the result away.
var gamble_fresh: StringName=&""
var gamble_toast: Dictionary={}
var motion_tab: String=""
var emblem: PanelEmblem
var deal_cards: bool=false
var content_tabs: HBoxContainer
## The product detail (the card enlarged with its 구매 button) and the offer it shows.
var offer_detail: CardDetail
var detail_offer: String=""
## 점성술사의 방: the window of the 특성 card tapped, with its 고르기 button.
var astro_detail: CardDetail
var astro_pick: StringName=&""
var offers_grid: GridContainer
var content_menu: AcceptDialog
var storage_status: Label
var room_frame: PanelContainer
var room_title: Label
var party_strip: ScrollContainer
var party_members: HBoxContainer
var event_grid: GridContainer
var revive_dialog: AcceptDialog
var revival_units: HBoxContainer
var revival_count: Label
var revive_confirm: Button
var guild_button: Button
var menu_button: Button
var map_footer: CenterContainer
var footer_width: float=-1
## Event rooms whose story has been read this visit (room id -> true).
## The room's illustration, shrunk after layout if the room would not fit.
var stage_art: EventStory
## The room's choices sit under its illustration as small cards.
var compact_choices: bool=false
func _ready() -> void:
	ArenaUI.install(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin:=MarginContainer.new();margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(margin)
	for side in ["left","top","right","bottom"]:margin.add_theme_constant_override("margin_"+side,16)
	ArenaUI.safe_margin(margin)
	column=VBoxContainer.new();margin.add_child(column)
	var top:=HBoxContainer.new();top.custom_minimum_size.y=44;column.add_child(top)
	heading=Label.new();heading.add_theme_font_override("font",ArenaUI.heading_font());heading.add_theme_font_size_override("font_size",19);heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL;heading.clip_text=true;top.add_child(heading);TitleFx.attach(heading).play()
	top.add_child(ArtifactWindow.button(func():return controller.guild.state))
	guild_button=ArenaUI.nav_button("guild",_open_guild);top.add_child(guild_button)
	menu_button=ArenaUI.nav_button("menu",_open_menu);top.add_child(menu_button);TutorialTargets.add("content_menu",menu_button)
	wallet=WalletBar.new();wallet.guild=controller.guild;column.add_child(wallet)
	room_frame=PanelContainer.new();room_frame.size_flags_vertical=Control.SIZE_EXPAND_FILL;column.add_child(room_frame)
	room_frame.add_theme_stylebox_override("panel",ArenaUI.frame(ArenaUI.card_style(ArenaUI.CARD_LINE,ArenaUI.PANEL)))
	emblem=PanelEmblem.new();room_frame.add_child(emblem)
	var room_column:=VBoxContainer.new();room_frame.add_child(room_column)
	var actions:=HBoxContainer.new();room_column.add_child(actions)
	room_title=Label.new();room_title.text=RoomType.LABELS[controller.current_room().room_type];room_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;room_title.add_theme_font_override("font",ArenaUI.heading_font());room_title.add_theme_font_size_override("font_size",20);room_title.add_theme_color_override("font_color",ArenaUI.GOLD);actions.add_child(room_title)
	var rule:=StyleBoxFlat.new();rule.bg_color=Color.TRANSPARENT;rule.content_margin_bottom=5;room_title.add_theme_stylebox_override("normal",rule)
	# The gold rule under the title is drawn by its TitleFx, out from the centre.
	TitleFx.attach(room_title,TypeArt.room_word(controller.current_room()),true).play(.1)
	map_footer=CenterContainer.new();column.add_child(map_footer)
	map_button=button(map_footer,"지도로",_return_map);map_button.custom_minimum_size.y=48;TutorialTargets.add("to_map_button",map_button);ArenaUI.primary(map_button);ArenaUI.with_icon(map_button,"play",12,true)
	# Lift the footer to the deploy screen's "전투 시작" height.
	footer_gap=Control.new();footer_gap.custom_minimum_size.y=FOOTER_LIFT;footer_gap.mouse_filter=Control.MOUSE_FILTER_IGNORE;column.add_child(footer_gap)
	status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.add_theme_font_size_override("font_size",12);room_column.add_child(status)
	content_menu=AcceptDialog.new();content_menu.title="메뉴";content_menu.get_ok_button().text="닫기";add_child(content_menu);ArenaModalBackdrop.new().connect_window(content_menu,self)
	var menu_actions:=VBoxContainer.new();content_menu.add_child(menu_actions);ArenaUI.dialog_header(content_menu,menu_actions,"메뉴")
	abandon_button=button(menu_actions,"탐험 포기",func():content_menu.hide();abandon_requested.emit())
	var home: Button=button(menu_actions,"메인화면",func():if not _watch_running():content_menu.hide();main_menu_requested.emit())
	# Same icons as the map menu.
	ArenaUI.with_icon(abandon_button,"give_up",16);ArenaUI.with_icon(home,"home",16)
	if controller.save_manager!=null:
		storage_status=Label.new();storage_status.text="";storage_status.add_theme_font_size_override("font_size",11);storage_status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;storage_status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT);storage_status.offset_left=-250;storage_status.offset_top=-20;add_child(storage_status)
		controller.save_manager.status_changed.connect(_storage_status)
	content_tabs=HBoxContainer.new();room_column.add_child(content_tabs)
	var forge: bool=controller.current_room().event_type==TowerController.BLACKSMITH
	var recruiting: bool=controller.current_room().room_type==RoomType.RECRUIT
	if forge:content_tab="enhance"
	elif recruiting:content_tab="recruit"
	for pair in BLACKSMITH_TABS if forge else RECRUIT_TABS if recruiting else SHOP_TABS:
		var tab:=Button.new();tab.text=pair[1];tab.toggle_mode=true;tab.custom_minimum_size.y=36;tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL;tab.set_meta("tab",pair[0]);ArenaUI.tab(tab);content_tabs.add_child(tab)
		# A long label (아이템/전략카드, 길드원 추방) shrinks on a phone and takes a wider share of the row.
		if pair[1].length()>5 and get_viewport_rect().size.x<500:tab.add_theme_font_size_override("font_size",12);tab.size_flags_stretch_ratio=1.5
		tab.pressed.connect(func():content_tab=pair[0];render())
		if pair[0]=="inventory":TutorialTargets.add("inventory_button",tab)
	scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;room_column.add_child(scroll)
	content_box=VBoxContainer.new();content_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content_box.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.add_child(content_box)
	party_strip=ScrollContainer.new();party_strip.custom_minimum_size.y=92;party_strip.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;room_column.add_child(party_strip);room_column.move_child(party_strip,1)
	party_members=HBoxContainer.new();party_strip.add_child(party_members)
	revive_dialog=AcceptDialog.new();revive_dialog.title="사망 유닛 부활";revive_dialog.get_ok_button().text="부활";add_child(revive_dialog);ArenaModalBackdrop.new().connect_window(revive_dialog,self)
	var revival_column:=VBoxContainer.new();revive_dialog.add_child(revival_column);ArenaUI.dialog_header(revive_dialog,revival_column,"사망 유닛 부활")
	var revival_scroll:=ScrollContainer.new();revival_scroll.custom_minimum_size=Vector2(270,180);revival_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;revival_column.add_child(revival_scroll)
	revival_units=HBoxContainer.new();revival_scroll.add_child(revival_units)
	var revival_footer:=HBoxContainer.new();revival_column.add_child(revival_footer)
	revival_count=Label.new();revival_count.size_flags_horizontal=Control.SIZE_EXPAND_FILL;revival_footer.add_child(revival_count)
	revive_confirm=button(revival_footer,"부활",_confirm_revive);revive_confirm.custom_minimum_size=Vector2(112,44);ArenaUI.primary(revive_confirm);ArenaUI.with_icon(revive_confirm,"revive",28)
	revive_dialog.canceled.connect(func():selecting_revive=false;revive_selection.clear())
	guild_dialog=AcceptDialog.new();guild_dialog.title="길드 / 인벤토리";guild_dialog.get_ok_button().text="닫기";add_child(guild_dialog)
	guild_panel=GuildManagementPanel.new();guild_panel.controller=controller;guild_panel.header_room=controller.current_room();guild_dialog.add_child(guild_panel);guild_panel.modified.connect(refresh_wallet);guild_panel.promoted.connect(func(e):guild_dialog.hide();presentation_requested.emit(e));guild_panel.home_requested.connect(func():main_menu_requested.emit())
	render()
func _storage_status(result: SaveLoadResult) -> void:
	storage_status.text="저장 완료" if result.ok() else "전투 종료 후 저장할 수 있습니다." if result.code==SaveLoadResult.Code.BUSY else "저장 실패 · "+result.detail
func button(parent: Node,text: String,callback: Callable,name: String="") -> Button:
	var b:=ArenaCard.new() if parent==content_box else Button.new();b.text=text;b.custom_minimum_size.y=44;ArenaUI.bind(b,callback);if name!="":b.name=name
	if b is ArenaCard:
		b.card_type="choice";b.title=text.split("\n")[0];b.title=ArenaUI.plain(b.title);b.description="\n".join(text.split("\n").slice(1));b.kind={"player":"player_hp","resources":"gold","guild":"guild","Revival":"rest","bathe":"rest","Reroll":"recruit","Promote":"guild","PromotionDone":"guild","Watch":"battle"}.get(name,"event");b.custom_minimum_size.y=70
	parent.add_child(b);return b
func clear(node: Node) -> void:
	for child in node.get_children():node.remove_child(child);child.queue_free()
func refresh_wallet() -> void:
	var run: RunState=controller.guild.state;var room: RoomState=controller.current_room()
	heading.text=ArenaUI.room_title(room);ArenaUI.fit_label(heading,19)
func _open_guild() -> void:
	if _watch_running():return
	guild_panel.show_tab("guild");guild_dialog.popup(ArenaUI.page_rect(self))
func _open_menu() -> void:
	if TutorialManager.active!=null:TutorialManager.active.open_menu()
	elif not _watch_running():content_menu.popup_centered(Vector2i(280,0))
func _watch_running() -> bool:
	return is_instance_valid(battle) and (not battle.finished or not rendered_prediction_finished)
## A reward that closes the room plays its effect first; the room waits (and takes no taps) until then.
var leaving: bool=false
func _action(action: StringName,options: Dictionary={}) -> void:
	if leaving:return
	var result: Dictionary=controller.content_action(action,options)
	status.text=outcome_text(result.get("outcome",{})) if result.ok else "사용 불가 · "+ArenaUI.reason(String(result.code).to_upper())
	if result.ok:
		# Spending already shows in the wallet animation and the action's toast; no "GOLD -n" line.
		status.text=""
		# The lottery ticket is scratched over the room before anything else shows.
		if action==&"event" and options.get("choice")==&"lottery":
			leaving=true;wallet.updates_suspended=true
			await LotteryShow.open(get_tree(),result.outcome,_lottery_text(result.outcome)).finished
			if not is_instance_valid(self):return
			leaving=false;wallet.updates_suspended=false
		# A reroll deals the new candidates face-down and flips them over.
		if action==&"reroll":deal_cards=true
		_present_action(action,result.get("outcome",{}))
	if not result.ok and result.code==&"guild_full":
		status.text="길드를 확장해 길드 인원을 늘리세요"
		presentation_requested.emit({"title":"길드 인원이 가득 찼습니다","icon":"guild","detail":"길드를 확장해 길드 인원을 늘리세요"})
	if result.ok and controller.guild.state.tower.phase==&"deploy":battle_requested.emit();return
	if result.ok and controller.guild.state.tower.phase==&"route":
		var wait: float=RewardBurst.play(get_tree(),RewardBurst.kinds_of(result.get("outcome",{})),get_tree().root.get_meta("action_point",get_viewport_rect().size*.5))
		if wait>0:
			leaving=true;map_button.disabled=true
			await get_tree().create_timer(wait).timeout
			if not is_instance_valid(self):return
		map_requested.emit()
	else:call_deferred("render")
static func outcome_text(outcome: Dictionary) -> String:
	var parts: Array[String]=[]
	for pair in [["gold","GOLD +"],["tokens","TOKEN +"],["gold_spent","GOLD -"],["tokens_spent","TOKEN -"],["gold_lost","GOLD -"],["tokens_lost","TOKEN -"],["hp_gained","HP +"],["player_hp_gained","플레이어 HP +"],["payout","GOLD +"]]:
		if outcome.has(pair[0]):parts.append(pair[1]+ArenaUI.number(float(outcome[pair[0]])))
	if outcome.has("reward"):parts.append("보상: "+String(outcome.reward))
	if outcome.has("result"):parts.append("예측: "+String(outcome.result))
	if outcome.has("member_id"):parts.append("새 길드원 "+ArenaUI.member_label(String(outcome.member_id)))
	if outcome.has("item_id") or outcome.has("items"):parts.append("아이템 획득")
	if outcome.has("card_id"):parts.append("전략카드 획득")
	return " · ".join(parts) if not parts.is_empty() else "완료"
func render() -> void:
	ArenaCard.carry_lifts(content_box);refresh_wallet();clear(content_box)
	event_grid=null
	var current: RoomState=controller.current_room()
	room_title.text=ArenaUI.EVENT_NAMES.get(current.event_type,RoomType.LABELS[current.room_type])
	emblem.icon=String(current.room_type) if current.room_type!=RoomType.EVENT else String(current.event_type)
	emblem.mode="room";emblem.mood="";emblem.tint=Color("c9b27a");emblem.caption="%d층 · %d번 방"%[current.floor_index+1,current.lane+1];emblem.visible=not content_tab in ["inventory","upgrade"]
	# A short phone's 강화 tab needs the room title's line (the header above names the room).
	room_title.get_parent().visible=not (content_tab=="upgrade" and get_viewport_rect().size.y<800)
	party_strip.visible=current.room_type==RoomType.REST or current.event_type in [&"hotSpring",&"supply",&"tokenShop",&"mangoSapling"]
	if party_strip.visible:_refresh_party()
	status.visible=not status.text.is_empty()
	var node: RoomState=controller.current_room();var phase: StringName=controller.guild.state.tower.phase
	content_tabs.visible=node.room_type in [RoomType.SHOP,RoomType.RECRUIT] or node.event_type==TowerController.BLACKSMITH and phase==&"event_active"
	for tab in content_tabs.get_children():tab.button_pressed=tab.get_meta("tab")==content_tab
	map_button.disabled=not controller.can_leave()
	# The original hides the map action until an event has actually resolved.
	map_button.visible=node.room_type!=RoomType.EVENT or node.cleared
	map_button.text="지도로"
	# The token shop and the blacksmith are left like a shop: the button ends the event and returns to the map.
	if node.event_type in [&"tokenShop",TowerController.BLACKSMITH,&"mangoSapling",&"gambler"] and phase==&"event_active":map_button.visible=true;map_button.disabled=false;map_button.text="상점 나가기" if node.event_type==&"tokenShop" else "지도로"
	map_footer.visible=map_button.visible;footer_gap.visible=map_footer.visible
	abandon_button.disabled=controller.guild.state.game_over or is_instance_valid(battle) and not battle.finished
	# A new room, tab or phase plays that window's own entrance once (re-renders after a purchase do not).
	var page: String="%d|%s|%s"%[node.get_instance_id(),content_tab,phase]
	var entering: bool=motion_tab!=page;motion_tab=page;content_box.set_meta("own_entrance",true)
	if phase==&"cleared":
		_result("star","완료한 방","보상 수령 완료",ArenaUI.GOLD,[]);return
	# Event rooms open on their illustration and story; the choices come after it.
	var story_key: StringName=_story_key(node)
	var staged: bool=EventStory.has(story_key) and phase in [&"event_active",&"rest"] and not (node.event!=null and node.event.resolved)
	compact_choices=staged
	# The tutorial points at the choices at once: no story box in its way.
	stage_art=null
	# 멀티 대전: no event story text, the room opens on its choices at once.
	if staged and not controller.story_seen.has(node.room_id) and not controller.tutorial and not controller.guild.state.run_id.begins_with("pvp_"):
		_render_story(node,story_key);_fit_art();return
	if staged and not story_key in ART_LEAVES:stage_art=EventStory.new().setup(story_key,_art_side(node,false),false);content_box.add_child(stage_art);_fit_art()
	if node.room_type in [RoomType.RECRUIT,RoomType.SHOP] and content_tab in ["inventory","upgrade"]:_guild_panel(content_tab)
	elif node.room_type==RoomType.RECRUIT and content_tab=="dismiss":render_dismiss()
	elif node.room_type==RoomType.RECRUIT:render_recruit(node)
	elif node.room_type==RoomType.SHOP:render_shop(node)
	elif node.room_type==RoomType.REST:render_rest()
	elif node.event_type==&"prediction":render_prediction(node)
	else:render_event(node)
	if entering and not (node.room_type in [RoomType.RECRUIT,RoomType.SHOP] and content_tab in ["inventory","upgrade"]):
		var style: String="flip" if node.room_type==RoomType.RECRUIT and content_tab!="dismiss" else "slide" if content_tab=="dismiss" else "drop" if node.room_type==RoomType.SHOP else "grow" if node.room_type==RoomType.REST or node.room_type==RoomType.EVENT and node.event_type!=TowerController.BLACKSMITH else "rise"
		_enter(style)
## The window's entrance, once the screen change and the room's entry banner no longer cover it
## (the window stays hidden until then).
func _enter(style: String) -> void:
	var page: String=motion_tab
	var left: float=await TowerSceneDirector.entry_wait(self)
	if not is_instance_valid(self) or motion_tab!=page:return
	if left>0:
		content_box.modulate.a=0
		await get_tree().create_timer(left).timeout
		if not is_instance_valid(self):return
		content_box.modulate.a=1
		if motion_tab!=page:return
	UiMotion.entrance(UiMotion.cells(content_box),style)
## Candidates in one row (TowerContentService.RECRUIT_SLOTS) that fits without scrolling. Tapping a card opens the unit's info
## sheet; only its 영입 button buys. The guild's head count sits by the reroll.
func render_recruit(node: RoomState) -> void:
	var view: Vector2=get_viewport_rect().size
	var grid:=GridContainer.new();grid.name="Candidates";grid.columns=TowerContentService.RECRUIT_SLOTS;grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var gap: int=10 if view.x>=600 else 5
	grid.add_theme_constant_override("h_separation",gap);grid.add_theme_constant_override("v_separation",10)
	# Room round the cards for a highlight's glow (GuildPlanWindow.Glow.REACH): the scroll would cut it.
	var reach: int=int(GuildPlanWindow.Glow.REACH);var room_box:=MarginContainer.new()
	for side in ["left","right","top","bottom"]:room_box.add_theme_constant_override("margin_"+side,reach)
	var center:=CenterContainer.new();content_box.add_child(room_box);room_box.add_child(center);center.add_child(grid);TutorialTargets.add("recruit_panel",grid)
	# The recruit grade odds (모집 강화 level), then reroll centred under the recruit cards.
	content_box.add_child(GradeOddsRow.units(GrowthRules.recruit_odds(controller.guild.state)))
	var reroll_row:=HBoxContainer.new();reroll_row.alignment=BoxContainer.ALIGNMENT_CENTER;reroll_row.add_theme_constant_override("separation",12);content_box.add_child(reroll_row)
	var width: float=minf(170,(minf(940,view.x)-46-reach*2-gap*4)/TowerContentService.RECRUIT_SLOTS);var height: float=clampf(view.y-560,190,250)
	for offer in node.recruit.offers:
		var data: UnitData=controller.guild.definition(offer.unit_type_id)
		var cell:=VBoxContainer.new();cell.add_theme_constant_override("separation",6);grid.add_child(cell)
		var b:=ArenaCard.new();b.text=data.display_name+" · 정보";b.card_type="recruit";b.type_id=offer.unit_type_id;b.title=data.display_name;b.description=" / ".join(data.tags);b.stats_summary="HP %d · ATK %s"%[int(UnitBalance.max_hp(data)),ArenaUI.number(data.attack)];b.sold=offer.purchased;b.name=offer.offer_id;b.synergies=SynergyCatalog.of(offer.unit_type_id)
		b.tooltip_text="눌러서 유닛 정보 보기";b.custom_minimum_size=Vector2(width,height-42);cell.add_child(b)
		var unit_type: int=offer.unit_type_id;ArenaUI.bind(b,func():UnitInfoSheet.open(self,unit_type));TutorialTargets.add("recruit_card:%d"%unit_type,b)
		# 길드 계획: a planned candidate glows gold, one the guild already has white.
		# A planned or owned candidate glows in its grade's colour.
		if not offer.purchased and (unit_type in controller.guild.state.guild_plan or controller.guild.all_members().any(func(m):return m.unit_type_id==unit_type)):b.add_child(GuildPlanWindow.Glow.new(UnitRarity.color(unit_type)))
		var buy:=Button.new();buy.name="Buy";buy.custom_minimum_size=Vector2(width*.78,32);buy.size_flags_horizontal=Control.SIZE_SHRINK_CENTER;cell.add_child(buy)
		if offer.purchased:buy.text="완료";buy.disabled=true
		else:
			# A full guild still taps through, to show what to do about it.
			buy.disabled=controller.guild.state.tokens<offer.token_price;ArenaUI.price_button(buy,"","gem",offer.token_price,14);buy.custom_minimum_size.x=width*.78
			ArenaUI.bind(buy,_action.bind(&"recruit",{"offer_id":offer.offer_id}));buy.custom_minimum_size.y=32
		TutorialTargets.add("recruit_buy:%d"%unit_type,buy)
	var count:=Label.new();count.name="GuildCount";var members: int=controller.guild.roster_count();var limit: int=GrowthRules.roster_limit(controller.guild.state)
	count.text="길드 %d/%d"%[members,limit];count.add_theme_font_size_override("font_size",13);count.add_theme_color_override("font_color",ArenaUI.DANGER if members>=limit else ArenaUI.MUTED);reroll_row.add_child(count)
	var locked: bool=controller.content.recruit_locked()
	var reroll: Button=button(reroll_row,"리롤 · %d G"%TowerContentService.REROLL_COST,_action.bind(&"reroll"),"Reroll");reroll.disabled=locked or controller.guild.state.gold<TowerContentService.REROLL_COST;ArenaUI.price_button(reroll,"리롤","gold",TowerContentService.REROLL_COST)
	# 잠금: keeps these candidates for the next recruit room.
	var lock: Button=button(reroll_row,"잠김" if locked else "잠금",_action.bind(&"lock_recruit"),"Lock");ArenaUI.quiet(lock,locked);ArenaUI.with_icon(lock,"locked",16);lock.custom_minimum_size.x=84
	# 길드 계획 at the bottom right; closing it shows the new glow on the candidates.
	var spacer:=Control.new();spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL;spacer.mouse_filter=Control.MOUSE_FILTER_IGNORE;content_box.add_child(spacer)
	var plan_row:=HBoxContainer.new();plan_row.alignment=BoxContainer.ALIGNMENT_END;content_box.add_child(plan_row)
	plan_row.add_child(GuildPlanWindow.button(func():GuildPlanWindow.open(get_tree(),controller.guild).closed.connect(func():if is_inside_tree():render())))
	if deal_cards:deal_cards=false;UiMotion.deal(grid.get_children())
## 길드원 추방: pick a unit (its own scrolling grid; tap it again for its unit sheet), see what it
## wears, then pay to send it away;
## its gear goes back to the inventory. The last living unit cannot be sent away.
var dismiss_pick: String=""
func render_dismiss() -> void:
	var guild: GuildManager=controller.guild;var members: Array=guild.all_members()
	if members.is_empty():_hint("길드원이 없습니다.");return
	if guild.get_member(dismiss_pick)==null:dismiss_pick=members[0].member_id
	_section("길드원 추방 · 장비는 인벤토리로 돌아옵니다")
	var list:=ScrollContainer.new();list.name="DismissList";list.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;list.size_flags_vertical=Control.SIZE_EXPAND_FILL;list.custom_minimum_size.y=140;content_box.add_child(list)
	var grid:=GridContainer.new();grid.columns=clampi(int((get_viewport_rect().size.x-60)/84),4,9);grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL;grid.add_theme_constant_override("h_separation",6);grid.add_theme_constant_override("v_separation",6);list.add_child(grid)
	for member in members:
		var stats: UnitCombatStats=guild.member_stats(member)
		var card:=ArenaCard.new();card.name=member.member_id;card.card_type="mini_member";card.type_id=member.unit_type_id;card.subtitle="%s · Lv.%d"%[ArenaUI.member_label(member.member_id),member.level];card.hp=member.current_hp;card.hp_max=stats.max_hp;card.dead=not member.is_alive()
		card.custom_minimum_size=Vector2(70,88);card.size_flags_horizontal=Control.SIZE_EXPAND_FILL;card.show_member(guild,member,stats.max_hp);card.toggle_mode=true;card.set_pressed_no_signal(member.member_id==dismiss_pick)
		# Tapping the chosen unit again opens its unit sheet (as in the guild screen).
		var id: String=member.member_id;var m: GuildMemberState=member
		ArenaUI.bind(card,func():
			if id==dismiss_pick:card.set_pressed_no_signal(true);UnitInfoSheet.open(self,m.unit_type_id,guild.member_stats(m),m,null,guild);return
			dismiss_pick=id;call_deferred("render"));grid.add_child(card)
	var picked: GuildMemberState=guild.get_member(dismiss_pick);var data: UnitData=guild.definition(picked.unit_type_id);var gear: Array=controller.content.inventory.equipped(dismiss_pick)
	var panel:=PanelContainer.new();panel.name="DismissDetail";panel.add_theme_stylebox_override("panel",ArenaUI.frame(ArenaUI.card_style(Color("86504b"),Color("1c1416"))));content_box.add_child(panel)
	var box:=VBoxContainer.new();box.add_theme_constant_override("separation",4);panel.add_child(box)
	var title:=Label.new();title.text="%s%s · Lv.%d"%[data.display_name," "+"★".repeat(picked.stars) if picked.stars>0 else "",picked.level];title.add_theme_font_override("font",ArenaUI.heading_font());title.add_theme_font_size_override("font_size",16);title.add_theme_color_override("font_color",UnitRarity.color(picked.unit_type_id).lightened(.2));box.add_child(title)
	_forge_line(box,"상태","%s · HP %d/%d"%[ArenaUI.member_label(picked.member_id),ceili(picked.current_hp),int(guild.member_stats(picked).max_hp)] if picked.is_alive() else "%s · 사망"%ArenaUI.member_label(picked.member_id))
	_forge_line(box,"토큰 반환","+%d"%TowerContentService.dismiss_refund(picked.unit_type_id))
	_forge_line(box,"장비","없음" if gear.is_empty() else " · ".join(gear.map(func(i):return ItemCatalog.of(i).display_name))+" → 인벤토리로")
	var go:=Button.new();go.name="Dismiss";go.custom_minimum_size.y=44
	if not controller.content.can_dismiss(picked):
		_forge_line(box,"추방","마지막 생존 길드원은 추방할 수 없습니다.",ArenaUI.DANGER);go.text="추방 불가";go.disabled=true
	else:
		go.disabled=controller.guild.state.gold<TowerContentService.DISMISS_COST;ArenaUI.price_button(go,"추방","gold",TowerContentService.DISMISS_COST);ArenaUI.bind(go,_action.bind(&"dismiss",{"member_id":picked.member_id}))
	box.add_child(go)
## The guild's inventory or upgrade page inside a shop or recruit room.
func _guild_panel(tab: String) -> void:
	var panel:=GuildManagementPanel.new();panel.controller=controller;panel.size_flags_vertical=Control.SIZE_EXPAND_FILL;content_box.add_child(panel);panel.show_tab(tab);panel.modified.connect(refresh_wallet);panel.promoted.connect(presentation_requested.emit)
## Items and strategy cards on one shelf, three to a row (the shelf scrolls when it is long).
## Tapping a product opens its description; only its 구매 button (or the one in the description)
## buys. Copies of one product share a card ("×2"): it sells the next copy still on the shelf.
func render_shop(node: RoomState) -> void:
	var all: Array=node.shop.offers.filter(func(o):return o.category==&"equipment")+node.shop.offers.filter(func(o):return o.category==&"card")
	var stock: Array=[];var copies: Dictionary={}
	for offer in all:
		var key: String="%s:%s"%[offer.category,offer.kind]
		if not copies.has(key):copies[key]=[];stock.append(key)
		copies[key].append(offer)
	var view: Vector2=get_viewport_rect().size
	# Wide screens (UI rules 0: 900 and up) show the whole shelf in one row of six.
	var cols: int=6 if view.x>=900 else 3
	var width: float=floorf(minf(210,(minf(view.x,1120 if cols==6 else 760)-68-12*(cols-3))/cols));var height: float=clampf(width*1.55,190,250)
	offers_grid=GridContainer.new();offers_grid.name="Shelf";offers_grid.columns=cols;offers_grid.add_theme_constant_override("h_separation",12);offers_grid.add_theme_constant_override("v_separation",16)
	var center:=CenterContainer.new();center.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content_box.add_child(center);center.add_child(offers_grid)
	# The grade odds share a line with 리롤 (200 G, +150 G each time in this shop).
	# A phone has no room for both on one line: the odds, then 리롤 under them on the right.
	var top:=BoxContainer.new();top.vertical=view.x<520;top.add_theme_constant_override("separation",8);content_box.add_child(top);content_box.move_child(top,center.get_index())
	var odds: GradeOddsRow=GradeOddsRow.make(ItemRewards.run_odds(controller.guild.state,node.floor_index));odds.size_flags_horizontal=Control.SIZE_EXPAND_FILL;top.add_child(odds)
	var cost: int=TowerContentService.shop_reroll_cost(node)
	var reroll: Button=button(top,"리롤 · %d G"%cost,_action.bind(&"shop_reroll"),"ShopReroll");reroll.custom_minimum_size.y=36;reroll.disabled=controller.guild.state.gold<cost;ArenaUI.price_button(reroll,"리롤","gold",cost)
	if top.vertical:reroll.size_flags_horizontal=Control.SIZE_SHRINK_END
	for key in stock:
		var left: Array=copies[key].filter(func(o):return not o.purchased)
		var offer: ShopOffer=left[0] if not left.is_empty() else copies[key].back()
		var cell:=VBoxContainer.new();cell.add_theme_constant_override("separation",6);offers_grid.add_child(cell);TutorialTargets.add("shop_item:%s"%offer.kind,cell)
		var b:=_offer_card(offer,left.size());b.custom_minimum_size=Vector2(width,height);cell.add_child(b)
		ArenaUI.bind(b,_show_offer.bind(offer.offer_id))
		var buy:=Button.new();buy.name="Buy";buy.custom_minimum_size=Vector2(width*.78,32);buy.size_flags_horizontal=Control.SIZE_SHRINK_CENTER;cell.add_child(buy)
		if offer.purchased:buy.text="구매 완료";buy.disabled=true
		else:
			ArenaUI.price_button(buy,"","gold",offer.gold_price,14);buy.custom_minimum_size.x=width*.78
			buy.disabled=controller.guild.state.gold<offer.gold_price
			ArenaUI.bind(buy,_action.bind(&"buy",{"offer_id":offer.offer_id}));buy.custom_minimum_size.y=32
## One product as a card (no price on it: the 구매 button under it carries the price).
func _offer_card(offer: ShopOffer,left: int) -> ArenaCard:
	var item: ItemData=ItemCatalog.get_item(offer.kind) if offer.category==&"equipment" else null
	var card: StrategyCardData=StrategyCardCatalog.get_card(offer.kind) if offer.category==&"card" else null
	var b:=ArenaCard.new();b.name=offer.offer_id;b.card_type="product";b.kind=String(offer.kind);b.sold=offer.purchased;b.copies=left
	b.text=(item.display_name if item!=null else card.display_name)+" · 설명"
	if item!=null:
		b.slot_kind="item";b.title=item.display_name;b.description=ItemCatalog.body_text(item)
		b.tag_text="소모품" if item.consumable else ItemCatalog.grade_name(offer.kind)
		if not item.consumable:b.rarity=ItemCatalog.grade_color(offer.kind);b.item_grade=item.grade
	else:
		b.slot_kind="card";b.title=card.display_name;b.description=card.description;b.tag_text="전략카드";b.rule_text=_card_rule(card)
	b.tooltip_text=b.description
	return b
static func _card_rule(card: StrategyCardData) -> String:
	return card.rule_line()
## The product's description window, with its own 구매 button.
func _show_offer(offer_id: String) -> void:
	var node: RoomState=controller.current_room();var offer: ShopOffer=null
	for o in node.shop.offers:
		if o.offer_id==offer_id:offer=o
	if offer==null:return
	if offer_detail==null:
		var layer:=CanvasLayer.new();layer.layer=70;add_child(layer)
		offer_detail=CardDetail.new();offer_detail.name="OfferDetail";layer.add_child(offer_detail)
		offer_detail.action_pressed.connect(func(_id):_action(&"buy",{"offer_id":detail_offer}))
		TutorialTargets.add("shop_detail_buy",offer_detail.action)
	detail_offer=offer.offer_id
	# The product enlarged as its card; the one button under it buys it (none once sold).
	var text: String="" if offer.purchased else "구매";var can: bool=controller.guild.state.gold>=offer.gold_price
	if offer.category==&"card":offer_detail.open(0,offer.kind,text,can,0,offer.gold_price)
	else:offer_detail.open_item(0,offer.kind,ItemCatalog.get_item(offer.kind),Color(0,0,0,0),text,can,offer.gold_price)
func _refresh_party() -> void:
	clear(party_members)
	for member in controller.guild.all_members():
		var c:=ArenaCard.new();c.card_type="mini_member";c.type_id=member.unit_type_id;c.subtitle="%s · Lv.%d"%[ArenaUI.member_label(member.member_id),member.level];c.hp=member.current_hp;c.hp_max=controller.guild.member_max_hp(member);c.dead=not member.is_alive();c.custom_minimum_size=Vector2(70,88);c.show_member(controller.guild,member);c.strip_style=true;party_members.add_child(c)
## Option grid sized so the room never needs scrolling: two columns on a phone (three for three
## or five options), one row of up to five on a wide screen.
## Rooms whose own page fills the screen: the illustration leaves with the story.
const ART_LEAVES: Array[StringName]=[TowerController.BLACKSMITH,&"prediction",&"tokenShop"]
func _story_key(node: RoomState) -> StringName:return &"rest" if node.room_type==RoomType.REST else node.event_type
func _render_story(node: RoomState,key: StringName) -> void:
	party_strip.visible=false;content_tabs.visible=false
	var stage: EventStory=EventStory.new().setup(key,_art_side(node,true),true,get_viewport_rect().size.x-72)
	stage.art_leaves=key in ART_LEAVES;stage.name="EventStory";stage_art=stage
	content_box.add_child(stage);stage.finished.connect(_story_done.bind(node.room_id))
	_play_story(stage)
## The story starts once the screen change and the room banner are out of the way.
func _play_story(stage: EventStory) -> void:
	var left: float=await TowerSceneDirector.entry_wait(self)
	if not is_instance_valid(stage):return
	if left>0:
		stage.modulate.a=0
		await get_tree().create_timer(left).timeout
		if not is_instance_valid(stage):return
		stage.modulate.a=1
	stage.play()
func _story_done(id: String) -> void:
	controller.story_seen[id]=true;render()
	# The choices take no taps for 0.6 s (a tap meant for the story must not pick one).
	var guard:=Control.new();guard.name="StoryGuard";guard.mouse_filter=Control.MOUSE_FILTER_STOP;guard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(guard)
	get_tree().create_timer(.6).timeout.connect(guard.queue_free)
	UiMotion.entrance(UiMotion.cells(event_grid) if event_grid!=null else UiMotion.cells(content_box),"rise")
## The illustration's side: one size for every event room on a screen (room for the party strip
## and two rows of small choices under it, one row on a wide screen); the story keeps that size.
## Rooms whose picture leaves after the story show it bigger, with only the story box under it.
func _art_side(node: RoomState,story: bool) -> float:
	var view: Vector2=get_viewport_rect().size
	var below: float=170.0
	if not (story and _story_key(node) in ART_LEAVES):
		var rows: int=1 if view.x>=700 else 2
		below=rows*COMPACT_OPTION+(rows-1)*6+16+28+96
		if not story and node.event_type==&"gambler" and node.event!=null and not node.event.outcome.get("last","").is_empty():below+=210
	return clampf(minf(view.x-80,view.y-330-below),96,300)
const COMPACT_OPTION: float=70
## After layout: the illustration takes the height left over (grows into free space, shrinks if
## the room would need more than the screen), so it is as big as it can be and nothing scrolls.
func _fit_art() -> void:
	for i in range(3):
		await get_tree().process_frame
		if not is_instance_valid(stage_art) or not is_instance_valid(scroll):return
		var free: float=scroll.size.y-content_box.get_combined_minimum_size().y-4
		var cap: float=minf(300,get_viewport_rect().size.x-80)
		var next: float=clampf(stage_art.side+free,80,cap)
		if absf(next-stage_art.side)<1:return
		stage_art.resize(next)
func _option_count(node: RoomState) -> int:
	if node.room_type==RoomType.REST:return 3 if controller.content.pvp() else 4
	match node.event_type:
		&"gambler":return 2
		&"tokenShop":return 7
		&"mangoSapling":return 3 if &"bless" in node.event.choices else 2
	return maxi(1,node.event.choices.size())
func _event_choices(count: int=2) -> GridContainer:
	var center:=CenterContainer.new();content_box.add_child(center);var width: float=get_viewport_rect().size.x;var wide: bool=width>=700
	# Small cards under an illustration keep two columns on a phone, so each shows its text and price.
	event_grid=GridContainer.new();event_grid.columns=mini(count,5) if wide else 2 if compact_choices else 3 if count in [3,5] else 2;event_grid.add_theme_constant_override("h_separation",8);event_grid.add_theme_constant_override("v_separation",6 if compact_choices else 8);event_grid.custom_minimum_size.x=minf(800 if wide else 580,width-50);center.add_child(event_grid);return event_grid
func _choice(parent: Node,id: String,title: String,detail: String,icon: String,callback: Callable,price: String="") -> ArenaCard:
	var c:=ArenaCard.new();c.name=id;c.text=title+" · "+detail;c.card_type="event_option";c.kind=icon;c.title=title;c.description=detail;c.price=price;c.size_flags_horizontal=Control.SIZE_EXPAND_FILL;c.custom_minimum_size=Vector2(0,COMPACT_OPTION if compact_choices else 154 if not price.is_empty() else 120);ArenaUI.bind(c,callback);parent.add_child(c);return c
func render_rest() -> void:
	var content: TowerContentService=controller.content
	var grid: GridContainer=_event_choices(3 if content.pvp() else 4)
	if not content.pvp():_choice(grid,"player","플레이어 회복","HP +%d"%TowerContentService.REST_PLAYER_HP,"player_hp",_action.bind(&"rest",{"choice":&"player"}))
	_choice(grid,"resources","자원 획득","골드 +%d · 토큰 +%d"%[TowerContentService.REST_GOLD,TowerContentService.REST_TOKENS],"gold",_action.bind(&"rest",{"choice":&"resources"}))
	var heal: ArenaCard=_choice(grid,"guild","생존 유닛 회복","HP +%d%%"%roundi(content.rest_heal()*100),"rest",_action.bind(&"rest",{"choice":&"guild"}))
	TutorialTargets.add("rest_heal_option",heal)
	var revive:=_choice(grid,"Revival","사망 유닛 부활","최대 %d명 · HP %d%%"%[content.rest_revive_limit(),roundi(content.rest_revive_hp()*100)],"revive",_show_revive.bind(&"rest"))
	revive.disabled=controller.guild.all_members().all(func(m):return m.is_alive())
func _pick_limit() -> int:return controller.content.rest_revive_limit() if pick_mode==&"rest" else TowerContentService.CATHEDRAL_REVIVE_LIMIT if pick_mode==&"cathedral" else 1
func _show_revive(mode: StringName=&"rest") -> void:
	pick_mode=mode;selecting_revive=true;revive_selection.clear()
	var witch: bool=mode in WITCH_PICKS
	var title: String="계약할 유닛" if mode==&"contract" else "복사할 유닛" if mode==&"mirror" else "제단에 오를 유닛" if mode==&"altar" else "약물을 먹일 유닛" if witch else "유닛 HP 전부 회복" if mode==&"restore" else "사망 유닛 부활"
	revive_dialog.title=title;revive_confirm.text="계약" if mode==&"contract" else "직시" if mode==&"mirror" else "오르기" if mode==&"altar" else "먹이기" if witch else "회복" if mode==&"restore" else "부활"
	var heading: Label=revive_dialog.get_child(0).get_child(0).get_child(0) if revive_dialog.get_child(0).get_child_count()>0 else null
	if heading!=null:heading.text=title
	_refresh_revive()
	revive_dialog.popup_centered(Vector2i(mini(520,int(get_viewport_rect().size.x)-32),300))
func _confirm_revive() -> void:
	if pick_mode==&"rest":_action(&"rest",{"choice":&"revive","members":revive_selection.duplicate()})
	elif pick_mode==&"cathedral" and not revive_selection.is_empty():_action(&"event",{"choice":&"pray","members":revive_selection.duplicate()})
	elif pick_mode==&"contract" and not revive_selection.is_empty():_action(&"event",{"choice":&"sign","member_id":revive_selection[0]})
	elif pick_mode==&"mirror" and not revive_selection.is_empty():_action(&"event",{"choice":&"face","member_id":revive_selection[0]})
	elif pick_mode==&"altar" and not revive_selection.is_empty():_action(&"altar",{"choice":&"climb","member_id":revive_selection[0]})
	elif pick_mode in WITCH_PICKS and not revive_selection.is_empty():_action(&"event",{"choice":WITCH_PICKS[pick_mode],"member_id":revive_selection[0]})
	elif pick_mode==&"mango" and not revive_selection.is_empty():_action(&"mango",{"choice":&"revive","member_id":revive_selection[0]})
	elif not revive_selection.is_empty():_action(&"token_shop",{"choice":pick_mode,"member_id":revive_selection[0]})
	revive_dialog.hide()
func _refresh_revive() -> void:
	clear(revival_units)
	for member in controller.guild.all_members():
		if pick_mode in [&"restore",&"altar",&"mirror",&"contract"] or pick_mode in WITCH_PICKS:
			# Living members who are missing HP; any unit for a 마녀 오두막 약물, the 제단 or the 거울.
			if pick_mode in WITCH_PICKS or pick_mode in [&"altar",&"mirror",&"contract"]:
				if GuildManager.is_tower(member) or pick_mode==&"contract" and GuildMemberCombatStats.contracted(member):continue
			elif not member.is_alive() or member.current_hp>=controller.guild.member_max_hp(member):continue
			var card:=ArenaCard.new();card.name=member.member_id;card.card_type="member";card.custom_minimum_size=Vector2(108,156);card.show_member(controller.guild,member);card.subtitle="Lv.%d"%member.level;card.selected=member.member_id in revive_selection;ArenaUI.bind(card,_toggle_revive.bind(member.member_id));revival_units.add_child(card)
			continue
		if member.is_alive():continue
		var maximum: float=controller.guild.member_max_hp(member)
		var hp: float=roundf(maximum*(TowerContentService.CATHEDRAL_REVIVE_HP if pick_mode==&"cathedral" else .2)*controller.guild.member_stats(member).healing_received)
		var c:=ArenaCard.new();c.name=member.member_id;c.card_type="revival_member";c.type_id=member.unit_type_id;c.title=controller.guild.definition(member.unit_type_id).display_name;c.stats_summary="Lv.%d"%member.level;c.description="HP %s / %s"%[ArenaUI.number(hp),ArenaUI.number(maximum)];c.custom_minimum_size=Vector2(108,156);c.show_member(controller.guild,member);c.selected=member.member_id in revive_selection;c.disabled=_pick_limit()>1 and revive_selection.size()>=_pick_limit() and not c.selected;ArenaUI.bind(c,_toggle_revive.bind(member.member_id));revival_units.add_child(c)
	revival_count.text="%d / %d명 선택"%[revive_selection.size(),_pick_limit()];revive_confirm.disabled=revive_selection.is_empty()
func _toggle_revive(id: String) -> void:
	if id in revive_selection:revive_selection.erase(id)
	elif _pick_limit()==1:revive_selection=[id]
	elif revive_selection.size()<_pick_limit():revive_selection.append(id)
	call_deferred("_refresh_revive")
## Token shop: five offers bought with tokens, each up to its limit; 상점 나가기 ends the event.
func render_token_shop(node: RoomState) -> void:
	var grid: GridContainer=_event_choices(7);var guild: GuildManager=controller.guild;var tokens: int=guild.state.tokens
	var offers: Array=[[&"revive","유닛 부활","1명 · HP %d%%"%roundi(controller.content.token_revive_hp()*100),"revive"],[&"heal","전체 회복","전원 HP +%d%%"%roundi(controller.content.token_heal()*100),"rest"],[&"item","무작위 아이템","아이템 1개","supply"],[&"card","전략카드","무작위 1장","event"],[&"restore","완전 회복","1명 HP 전부","heart"],[&"goldBuy","골드 구매","골드 +%s"%ArenaUI.grouped(int(controller.content.token_offer(&"goldBuy").gold)),"gold"],[&"tokenBuy","토큰 구매","토큰 +1","gem"]]
	for row in offers:
		var choice: StringName=row[0];var offer: Dictionary=controller.content.token_offer(choice);var bought: int=int(node.event.purchases.get(String(choice),0));var limit: int=int(offer.limit)
		var left: String="%d/%d"%[limit-bought,limit] if limit>0 else "무제한"
		var callback: Callable=_show_revive.bind(choice) if choice in [&"revive",&"restore"] else _action.bind(&"token_shop",{"choice":choice})
		var gold_cost: int=int(offer.get("gold_cost",0))
		var card: ArenaCard=_choice(grid,"Token_"+String(choice),row[1],"%s\n%s"%[row[2],left],row[3],callback,"%s G"%ArenaUI.grouped(gold_cost) if gold_cost>0 else "토큰 %d"%int(offer.tokens))
		var target: bool=true
		if choice==&"revive":target=guild.all_members().any(func(m):return not m.is_alive())
		elif choice==&"restore":target=guild.living_members().any(func(m):return m.current_hp<guild.member_max_hp(m))
		elif choice==&"heal":target=not guild.living_members().is_empty()
		card.disabled=(limit>0 and bought>=limit) or tokens<int(offer.tokens) or guild.state.gold<gold_cost or not target
## Mango sapling: a free revive, and either an offering for one faith stack or (when the party
## arrived with faith) the blessing that turns all of it into gold. 지도로 ends the event.
func render_mango(node: RoomState) -> void:
	var run: RunState=controller.guild.state;var faith: int=run.mango_faith
	var left:=func(choice: StringName) -> int:return int(TowerContentService.MANGO_LIMITS[choice].limit)-int(node.event.purchases.get(String(choice),0))
	var picked: bool=not TowerContentService.mango_open(node.event)
	_section("망고 신앙 %d스택"%faith)
	var grid: GridContainer=_event_choices(3 if &"bless" in node.event.choices else 2)
	var revive: ArenaCard=_choice(grid,"MangoRevive","아군 1명 부활","","revive",_show_revive.bind(&"mango"))
	revive.disabled=left.call(&"revive")<=0 or controller.guild.all_members().all(func(m):return m.is_alive())
	var offer: ArenaCard=_choice(grid,"MangoOffer","재물 올리기","신앙 +1","mangoSapling",_action.bind(&"mango",{"choice":&"offer"}),"%d G"%TowerContentService.MANGO_OFFERING)
	offer.disabled=picked or run.gold<TowerContentService.MANGO_OFFERING
	if &"bless" in node.event.choices:
		var bless: ArenaCard=_choice(grid,"MangoBless","축복 받기","신앙 소모 · 골드 +%s"%ArenaUI.grouped(TowerContentService.blessing_gold(faith)),"gold",_action.bind(&"mango",{"choice":&"bless"}))
		bless.disabled=picked or faith<=0
## Gambler's room: roulette and dice, GAMBLE_COST each, once per visit; results stay on show.
func render_gambler(node: RoomState) -> void:
	var run: RunState=controller.guild.state;var cost: int=TowerContentService.GAMBLE_COST
	var grid: GridContainer=_event_choices(2)
	var rows: Array=[[&"roulette","룰렛","무작위 보상 (꽝 포함)","event"],[&"dice","주사위","이기면 2배 · 비기면 반환","gambler"]]
	for row in rows:
		var played: bool=int(node.event.purchases.get(String(row[0]),0))>=int(TowerContentService.GAMBLE_LIMITS[row[0]].limit)
		var card: ArenaCard=_choice(grid,"Gamble_"+String(row[0]),row[1],"사용 완료" if played else row[2],row[3],_action.bind(&"gamble",{"choice":row[0]}),"%d G"%cost)
		card.disabled=played or run.gold<cost
	# Only the latest game's result is on show, so the room fits one screen.
	var last: StringName=StringName(node.event.outcome.get("last",""));var result: Dictionary=node.event.outcome.get(String(last),{})
	if result.is_empty():return
	var show:=GambleShow.new();show.game=last;show.outcome=result;show.size_flags_vertical=Control.SIZE_EXPAND_FILL;content_box.add_child(show)
	# A re-render while it plays starts it over; the flag clears only when it has been seen.
	var fresh: bool=gamble_fresh==last;show.finished.connect(_gamble_shown.bind(fresh));show.play(fresh)
func _gamble_shown(fresh: bool) -> void:
	if not fresh:return
	gamble_fresh=&"";wallet.updates_suspended=false
	if not gamble_toast.is_empty():presentation_requested.emit(gamble_toast);gamble_toast={}
func render_event(node: RoomState) -> void:
	if node.event_type==&"tokenShop":render_token_shop(node);return
	if node.event_type==TowerController.BLACKSMITH:render_blacksmith(node);return
	if node.event_type==&"mangoSapling":render_mango(node);return
	if node.event_type==&"gambler":render_gambler(node);return
	if node.event_type==&"abandonedShop" and not node.event.resolved:render_abandoned(node);return
	if node.event_type==&"mushroom":render_mushroom(node);return
	if node.event_type==&"witchHut":render_witch(node);return
	if node.event_type==&"altar":render_altar(node);return
	if node.event_type==&"astrologer":render_astrologer(node);return
	if node.event_type==&"arena":render_arena(node);return
	if node.event_type==&"innerMirror":render_mirror(node);return
	if node.event_type==&"redContract":render_contract(node);return
	if node.event_type==&"cathedral":render_cathedral(node);return
	if node.event.resolved:
		if node.event.selected_choice==&"bathe":_result("hotSpring","온천욕 완료","따뜻한 온천에서 생존 유닛들이 회복했습니다.",Color("7fd8e8"),["HP +10%","궁극기 게이지 +10%"])
		else:
			var o: Dictionary=node.event.outcome;var miss: bool=StringName(o.get("reward",&""))==&"miss"
			_result("gold","1등 당첨!" if o.get("won",false) else "꽝" if miss else "복권 보상","온천 복권 1등에 당첨되었습니다." if o.get("won",false) else "다음 기회에 다시 도전하세요." if miss else "온천 복권에서 보상을 얻었습니다.",ArenaUI.GOLD if not miss else Color("8a8fa8"),[] if miss else [_lottery_text(o)])
		return
	var grid: GridContainer=_event_choices(node.event.choices.size())
	var options: Dictionary={&"bathe":["온천에 들어가기","HP +10% · 궁극기 +10%","hotSpring"],&"lottery":["온천 즉석 복권","긁어서 확인 · 1등 4%","gold"],&"heal":["플레이어 회복","HP +10","player_hp"],&"guild":["생존 유닛 회복","HP +17%","rest"],&"gold":["자원 획득","골드 +300 · 토큰 +1","gold"],&"loot":["무작위 아이템" if node.event.treasure_kind==&"item" else "무작위 전략카드","아이템 1개" if node.event.treasure_kind==&"item" else "전략카드 1장","supply" if node.event.treasure_kind==&"item" else "prediction"]}
	for choice in node.event.choices:
		var data: Array=options[choice];var c:=_choice(grid,String(choice),data[0],data[1],data[2],_action.bind(&"event",{"choice":choice}),"%d G"%TowerContentService.HOT_SPRING_COST if choice==&"lottery" else "")
		if node.event_type==&"hotSpring" and not compact_choices:c.custom_minimum_size.y=146
		c.disabled=choice==&"lottery" and controller.guild.state.gold<TowerContentService.HOT_SPRING_COST
## 붉은 계약서: 계약하기 (a unit, picked in the unit dialog), 거래하기 (1000 G for a 고대 아이템
## 꾸러미) or 떠난다; then the result page.
func render_contract(node: RoomState) -> void:
	var e: EventState=node.event;var price: int=TowerContentService.CONTRACT_GOLD
	if e.resolved:
		var o: Dictionary=e.outcome
		if o.get("choice")==&"sign":
			_result("redContract","붉은 계약","%s의 이름이 붉은 계약서에 새겨졌습니다. 승급해도 계약은 남습니다."%controller.guild.definition(int(o.unit_type)).display_name,Color("ff6b6b"),["고대 아이템 %d개까지 장착"%GuildMemberCombatStats.CONTRACT_ANCIENT,"고대가 아닌 아이템 1개당 받는 피해 +%d%%"%roundi(GuildMemberCombatStats.CONTRACT_TAKEN*100)],[int(o.unit_type)])
		elif o.get("choice")==&"trade":
			_result(String(TowerContentService.CONTRACT_PACK),"거래 성사","금화를 받은 양피지가 타오르며 꾸러미 하나를 남겼습니다.",ItemTuning.GRADE_COLORS[&"ancient"],["고대 아이템 꾸러미 획득","-%s G"%ArenaUI.grouped(price)])
		else:_result("star","완료한 방","보상 수령 완료",ArenaUI.GOLD,[])
		return
	var grid: GridContainer=_event_choices(3)
	var sign: ArenaCard=_choice(grid,"sign","계약하기","유닛 1명 · 고대 4개까지","redContract",_show_revive.bind(&"contract"))
	sign.disabled=not controller.guild.all_members().any(func(m):return not GuildManager.is_tower(m) and not GuildMemberCombatStats.contracted(m))
	var trade: ArenaCard=_choice(grid,"trade","거래하기","고대 아이템 꾸러미",String(TowerContentService.CONTRACT_PACK),_action.bind(&"event",{"choice":&"trade"}),"%s G"%ArenaUI.grouped(price))
	trade.disabled=controller.guild.state.gold<price
	_choice(grid,"leave","떠난다","아무것도 하지 않는다","boots",_action.bind(&"event",{"choice":&"leave"}))
## 성당: 기도한다 (dead units, picked in the unit dialog), 봉헌한다 (골드 for 십자 팬던트), 성배를
## 챙긴다 (주인 잃은 성배) or 떠난다; then the result page.
const CATHEDRAL_CHOICES: Dictionary = {&"offer": "봉헌한다", &"grail": "성배를 챙긴다"}
func render_cathedral(node: RoomState) -> void:
	var e: EventState=node.event;var price: int=TowerContentService.CATHEDRAL_GOLD
	if e.resolved:
		var o: Dictionary=e.outcome
		if o.get("choice")==&"pray":
			var types: Array[int]=[]
			for id in o.get("revived",[]):
				var m: GuildMemberState=controller.guild.get_member(id)
				if m!=null:types.append(m.unit_type_id)
			_result("revive","기도","따스한 빛이 쓰러진 동료들을 감싸자, 그들이 다시 눈을 떴습니다.",Color("fff1b8"),["%d명 부활 · HP %d%%"%[types.size(),roundi(TowerContentService.CATHEDRAL_REVIVE_HP*100)]],types)
			return
		var id: StringName=StringName(o.get("artifact",""))
		if not ArtifactCatalog.DEFS.has(id):_result("star","완료한 방","보상 수령 완료",ArenaUI.GOLD,[]);return
		var chips: Array=["아티팩트 %s 획득"%ArtifactCatalog.name_of(id)]
		if o.has("gold_spent"):chips.append("-%s G"%ArenaUI.grouped(int(o.gold_spent)))
		var text: String="봉헌함에 금화를 바치자, 빛나는 십자 팬던트가 손에 내려앉았습니다." if o.choice==&"offer" else "성배를 집어 들자 힘이 차올랐지만, 어딘가 차가운 기운이 스며들었습니다."
		_result(String(ArtifactCatalog.DEFS[id].icon),ArtifactCatalog.name_of(id),text,ArtifactCatalog.color_of(id),chips)
		return
	var grid: GridContainer=_event_choices(e.choices.size())
	for choice in e.choices:
		if choice==&"pray":
			var pray: ArenaCard=_choice(grid,"pray","기도한다","사망 유닛 최대 %d명 · HP %d%%"%[TowerContentService.CATHEDRAL_REVIVE_LIMIT,roundi(TowerContentService.CATHEDRAL_REVIVE_HP*100)],"revive",_show_revive.bind(&"cathedral"))
			pray.disabled=controller.guild.all_members().all(func(m):return m.is_alive())
		elif choice==&"leave":_choice(grid,"leave","떠난다","아무것도 하지 않는다","boots",_action.bind(&"event",{"choice":&"leave"}))
		else:
			var artifact: StringName=TowerContentService.CATHEDRAL_ARTIFACTS[choice]
			var card: ArenaCard=_choice(grid,String(choice),CATHEDRAL_CHOICES[choice],ArtifactCatalog.name_of(artifact),String(ArtifactCatalog.DEFS[artifact].icon),_action.bind(&"event",{"choice":choice}),"%s G"%ArenaUI.grouped(price) if choice==&"offer" else "")
			if choice==&"offer":card.disabled=controller.guild.state.gold<price
## 내면의 거울: 직시한다 (a unit's copy, picked in the unit dialog), 외면한다 or 부정한다, each with
## its 아티팩트; then the result page.
const MIRROR_CHOICES: Dictionary = {
	&"face": ["직시한다", "유닛 1명 복사"], &"avert": ["외면한다", ""], &"deny": ["부정한다", ""]}
func render_mirror(node: RoomState) -> void:
	var e: EventState=node.event;var cost: int=controller.content.mirror_hp_cost()
	if e.resolved:
		var o: Dictionary=e.outcome;var id: StringName=StringName(o.get("artifact",""))
		if not ArtifactCatalog.DEFS.has(id):_result("star","완료한 방","보상 수령 완료",ArenaUI.GOLD,[]);return
		var chips: Array=["아티팩트 %s 획득"%ArtifactCatalog.name_of(id)];var types: Array[int]=[]
		var text: String={&"face":"거울 속에서 %s의 복사본이 걸어 나왔습니다.",&"avert":"거울에서 눈을 돌리자, 그림자는 조용히 어둠 속으로 사라졌습니다.",&"deny":"거울에 금이 가며, 섬뜩할 만큼 고요한 평온이 찾아왔습니다."}[StringName(o.choice)]
		if o.choice==&"face":
			text=text%controller.guild.definition(int(o.unit_type)).display_name;types.append(int(o.unit_type));chips.push_front("유닛 복사")
		if o.has("player_hp_lost"):chips.push_front("플레이어 HP -%d"%int(o.player_hp_lost))
		_result(String(ArtifactCatalog.DEFS[id].icon),ArtifactCatalog.name_of(id),text,ArtifactCatalog.color_of(id),chips,types)
		return
	if e.choices==[&"leave"]:
		var only: GridContainer=_event_choices(1);_choice(only,"leave","떠나기","거울은 더 이상 아무것도 비추지 않는다","boots",_action.bind(&"event",{"choice":&"leave"}));return
	var grid: GridContainer=_event_choices(e.choices.size())
	for choice in e.choices:
		var data: Array=MIRROR_CHOICES[choice];var artifact: StringName=TowerContentService.MIRROR_ARTIFACTS[choice]
		var detail: String=("%s · "%data[1] if data[1]!="" else "")+ArtifactCatalog.name_of(artifact)
		if choice==&"deny":detail="플레이어 HP -%d · %s"%[cost,ArtifactCatalog.name_of(artifact)]
		var callback: Callable=_show_revive.bind(&"mirror") if choice==&"face" else _action.bind(&"event",{"choice":choice})
		var card: ArenaCard=_choice(grid,String(choice),data[0],detail,String(ArtifactCatalog.DEFS[artifact].icon),callback)
		card.disabled=choice==&"face" and controller.content.guild_full() or choice==&"deny" and controller.guild.state.player_hp<=cost
## 투기장: 관중석에 앉기 (pay and leave) or 투기장에 들어간다 (one unit against its champion).
func render_arena(node: RoomState) -> void:
	var grid: GridContainer=_event_choices(2);var seat: int=ArenaRules.SEAT_GOLD
	var watch: ArenaCard=_choice(grid,"watch","관중석에 앉기","골드를 내고 방에서 나간다","gold",_action.bind(&"event",{"choice":&"watch"}),"%s G"%ArenaUI.grouped(seat))
	watch.disabled=controller.guild.state.gold<seat
	var reward: int=ArenaRules.gold(maxi(0,node.floor_index),controller.content.pvp())
	_choice(grid,"fight","투기장에 들어간다","1명 출정 · 승리 시 %s G"%ArenaUI.grouped(reward),"arena",_action.bind(&"event",{"choice":&"fight"}))
## 버려진 상점: its two offers (gold or 꾸러미).
func render_abandoned(node: RoomState) -> void:
	var grid: GridContainer=_event_choices(2)
	for choice in node.event.choices:
		var data: Array=_abandoned_text(choice)
		_choice(grid,String(choice),data[0],data[1],data[2],_action.bind(&"event",{"choice":choice}))
## 버섯 동굴: 수상한 버섯 먹기 or 떠나기; once eaten, what it did is told over the cave picture,
## then its result page with the good or the bad picture.
const MUSHROOM_RESULTS: Dictionary = {
	&"hurt20": ["엄청난 쓴맛!", "skull", "ff8a8a"], &"hurt30": ["독버섯!", "skull", "ff8a8a"], &"lose20": ["몽롱한 맛...", "skull", "ff8a8a"],
	&"heal50": ["상쾌한 맛!", "stat/hp", "7fe0a0"], &"gold1000": ["금화 버섯!", "gold", "f0d490"], &"gold2000": ["고급진 단맛!", "gold", "f0d490"],
	&"tokens6": ["반짝이는 맛!", "gem", "9fd0ff"], &"itemPack_epic": ["숨겨진 꾸러미!", "itemPack_epic", "c59bff"]}
func render_mushroom(node: RoomState) -> void:
	if not node.event.resolved:
		var grid: GridContainer=_event_choices(2)
		_choice(grid,"eat","수상한 버섯 먹기","무슨 일이 일어날지 모른다","mushroom",_action.bind(&"event",{"choice":&"eat"}))
		_choice(grid,"leave","떠나기","다시 올 수 없다","boots",_action.bind(&"event",{"choice":&"leave"}))
		return
	var o: Dictionary=node.event.outcome;var pick: StringName=StringName(o.get("mushroom",&""))
	if not MUSHROOM_RESULTS.has(pick):_result("star","완료한 방","보상 수령 완료",ArenaUI.GOLD,[]);return
	var seen: String=node.room_id+":mushroom"
	# 멀티 대전 tells no story: the result at once.
	if not controller.story_seen.has(seen) and not controller.guild.state.run_id.begins_with("pvp_"):
		map_button.visible=false;map_footer.visible=false;footer_gap.visible=false
		var stage: EventStory=EventStory.new().setup(&"mushroom",_art_side(node,true),true,get_viewport_rect().size.x-72)
		stage.lines=[EventStory.MUSHROOM_BITE,EventStory.MUSHROOM[pick]];stage.name="EventStory";stage_art=stage
		content_box.add_child(stage);stage.finished.connect(func():controller.story_seen[seen]=true;render())
		_play_story(stage);_fit_art();return
	var data: Array=MUSHROOM_RESULTS[pick];var chips: Array=[]
	match pick:
		&"hurt20",&"hurt30":chips=["모든 유닛 HP -%d%%"%(20 if pick==&"hurt20" else 30)]
		&"heal50":chips=["모든 유닛 HP +50%"]
		&"lose20":chips=["골드 -%s"%ArenaUI.grouped(int(o.get("gold_lost",0))),"토큰 -%d"%int(o.get("tokens_lost",0))]
		&"tokens6":chips=["토큰 +6"]
		&"itemPack_epic":chips=[_event_reward_text(o)]
		_:chips=["골드 +%s"%ArenaUI.grouped(int(o.get("gold",0)))]
	# The result card shows the good or the bad picture (assets/ui/results).
	_result(data[1],data[0],String(EventStory.MUSHROOM[pick]).get_slice("\n",1),Color(data[2]),chips,[],"","mushroom_bad" if pick in TowerContentService.MUSHROOM_BAD else "mushroom_good")
## 마녀 오두막: one 약물 for one unit (picked in the unit dialog), then its result page.
const WITCH_PICKS: Dictionary = {&"witch_green": &"green", &"witch_red": &"red"}
const WITCH_POTIONS: Dictionary = {
	&"green": ["초록 약물", "potion_green", "8fe36b", ["최대 HP +500", "공격력 -30% (영구)"]],
	&"red": ["붉은 약물", "potion_red", "ff6b6b", ["공격력 +25%", "받는 피해 +30% (영구)"]]}
func render_witch(node: RoomState) -> void:
	if not node.event.resolved:
		var grid: GridContainer=_event_choices(2)
		for choice in [&"green",&"red"]:
			var data: Array=WITCH_POTIONS[choice]
			_choice(grid,String(choice),data[0],"\n".join(data[3]),data[1],_show_revive.bind(StringName("witch_"+String(choice))))
		return
	var o: Dictionary=node.event.outcome;var data: Array=WITCH_POTIONS.get(StringName(o.get("choice",&"")),[])
	if data.is_empty():_result("star","완료한 방","보상 수령 완료",ArenaUI.GOLD,[]);return
	var who: String=controller.guild.definition(int(o.get("unit_type",0))).display_name if o.has("unit_type") else "유닛"
	_result(data[1],data[0],"%s에게 %s을 먹였습니다. 승급해도 효과가 남습니다."%[who,data[0]],Color(data[2]),data[3])
## 제단: 제단에 오르기 (a unit, picked in the unit dialog) or 떠나기; on the altar, 제단의 힘을 받기
## (its AltarRite plays) as long as it succeeds, or 제단에서 내려오기. A failure shows its result page.
func render_altar(node: RoomState) -> void:
	var e: EventState=node.event
	if e.resolved:
		var o: Dictionary=e.outcome;var who: String=controller.guild.definition(int(o.get("unit_type",0))).display_name
		_result("altarCurse","제단의 저주","%s의 레벨이 %d 내려가고 저주를 받았습니다."%[who,TowerContentService.ALTAR_LEVEL_LOSS],Color("c77dff"),["Lv.%d → Lv.%d"%[int(o.get("level_before",0)),int(o.get("level",0))],"받는 피해 +10% (영구)"])
		return
	var grid: GridContainer=_event_choices(2)
	if &"climb" in e.choices:
		_choice(grid,"climb","제단에 오르기","유닛 1명을 올린다","altar",_show_revive.bind(&"altar"))
		_choice(grid,"leave","떠나기","다시 올 수 없다","boots",_action.bind(&"event",{"choice":&"leave"}))
		return
	var m: GuildMemberState=controller.guild.get_member(String(e.outcome.get("member_id","")))
	var chance: int=TowerContentService.altar_chance(int(e.outcome.get("successes",0)))
	_choice(grid,"power","제단의 힘을 받기","성공 확률 %d%%\n성공 Lv+1 · 실패 Lv-5"%chance,"altar",_altar_power)
	_choice(grid,"descend","제단에서 내려오기","%s Lv.%d · 방을 나간다"%[controller.guild.definition(m.unit_type_id).display_name if m!=null else "유닛",m.level if m!=null else 0],"boots",_action.bind(&"event",{"choice":&"descend"}))
## 점성술사의 방: 신비로운 카드 구매 (토큰 8, then one of 4 특성 cards), 점을 보기 (푸른 구) or 떠나기;
## once paid, the cards lie open and a tap shows one with its 고르기 button.
func render_astrologer(node: RoomState) -> void:
	var e: EventState=node.event
	if e.resolved:
		var o: Dictionary=e.outcome
		if o.has("card_id"):
			var card: StrategyCardInstance=controller.guild.state.get_strategy_card(int(o.card_id))
			var kind: StringName=card.kind if card!=null else &""
			_result("term_card","신비로운 카드","점성술사가 건넨 카드에 별빛이 스며들었습니다.",Color("a98cff"),[StrategyCardCatalog.get_card(kind).display_name+" 획득" if kind!=&"" else "전략카드 획득","토큰 -%d"%TowerContentService.ASTRO_COST])
		elif o.has("artifact"):
			_result("artifact_blue_orb","푸른 구","\"그대들이 자랄수록 별은 더 큰 보답을 내릴 것입니다.\"",ArtifactCatalog.color_of(ArtifactCatalog.BLUE_ORB),["아티팩트 푸른 구 획득","승급할 때마다 골드 %s"%ArenaUI.grouped(int(ArtifactCatalog.DEFS[ArtifactCatalog.BLUE_ORB]["pvp_gold" if controller.content.pvp() else "gold"]))])
		else:_result("star","완료한 방","보상 수령 완료",ArenaUI.GOLD,[])
		return
	var cards: Array=e.choices.filter(func(c):return String(c).begins_with("card:"))
	if e.outcome.get("paid",false):
		_section("특성 전략카드 1장을 고르세요")
		var view: Vector2=get_viewport_rect().size;var cols: int=4 if view.x>=700 else 2
		var center:=CenterContainer.new();content_box.add_child(center)
		var grid:=GridContainer.new();grid.columns=cols;grid.add_theme_constant_override("h_separation",8);grid.add_theme_constant_override("v_separation",8);center.add_child(grid)
		var width: float=minf(150,(minf(900,view.x)-40-8*(cols-1))/cols)
		for choice in cards:
			var card: ArenaCard=ItemRewardRow._reward_card(choice);card.name="Astro_"+String(choice).substr(5)
			card.custom_minimum_size=Vector2(width,width*(1.3 if cols==4 else 1.05));ArenaUI.bind(card,_show_astro.bind(StringName(choice)));grid.add_child(card)
		# 새로고침: other cards for 1000 G, then 2000 G, 3000 G ...
		var cost: int=controller.content.astro_reroll_cost(e);var reroll:=Button.new();reroll.name="AstroReroll";reroll.custom_minimum_size=Vector2(minf(260,view.x-48),44)
		ArenaUI.price_button(reroll,"새로고침","gold",cost,15);reroll.disabled=controller.guild.state.gold<cost;reroll.pressed.connect(_action.bind(&"event",{"choice":&"reroll"}))
		var row:=CenterContainer.new();row.add_child(reroll);content_box.add_child(row)
		return
	var grid: GridContainer=_event_choices(3 if &"fortune" in e.choices else 2)
	var buy: ArenaCard=_choice(grid,"buy","신비로운 카드 구매","특성 전략카드 %d장 중 1장"%cards.size(),"card",_action.bind(&"event",{"choice":&"buy"}),"토큰 %d"%TowerContentService.ASTRO_COST)
	buy.disabled=cards.is_empty() or controller.guild.state.tokens<TowerContentService.ASTRO_COST
	if &"fortune" in e.choices:_choice(grid,"fortune","점을 보기","아티팩트 푸른 구 획득","artifact_blue_orb",_action.bind(&"event",{"choice":&"fortune"}))
	_choice(grid,"leave","떠나기","다시 올 수 없다","boots",_action.bind(&"event",{"choice":&"leave"}))
func _show_astro(choice: StringName) -> void:
	if astro_detail==null:
		var layer:=CanvasLayer.new();layer.layer=70;add_child(layer)
		astro_detail=CardDetail.new();astro_detail.name="AstroDetail";layer.add_child(astro_detail)
		astro_detail.action_pressed.connect(func(_id):astro_detail.hide();_action(&"event",{"choice":astro_pick}))
	astro_pick=choice;astro_detail.open(0,StringName(String(choice).substr(5)),"고르기")
## Plays the rite over the room before it shows what came of it.
func _altar_power() -> void:
	if leaving:return
	var result: Dictionary=controller.content_action(&"altar",{"choice":&"power"})
	if not result.ok:status.text="사용 불가 · "+ArenaUI.reason(String(result.code).to_upper());return
	leaving=true;wallet.updates_suspended=true
	await AltarRite.open(get_tree(),result.outcome).finished
	if not is_instance_valid(self):return
	leaving=false;wallet.updates_suspended=false
	render()
## [title, detail, icon] of a 버려진 상점 offer.
static func _abandoned_text(choice: StringName) -> Array:
	var offer: Dictionary=TowerContentService.abandoned_offer(choice)
	if offer.gold>0:return ["%s G"%ArenaUI.grouped(offer.gold),"골드 획득","gold"]
	var unit: bool=PackRules.is_unit(offer.kind)
	var detail: String="유닛 %d명 중 1명"%PackRules.UNIT_CHOICES if unit else "아이템 %d개 중 1개"%PackRules.ITEM_CHOICES
	return [ItemCatalog.get_item(offer.kind).display_name+(" ×%d"%offer.count if offer.count>1 else ""),detail,String(offer.kind)]
## The lottery's reward: item names when it gave items.
func _lottery_text(outcome: Dictionary) -> String:
	return _event_reward_text(outcome) if outcome.has("items") else LotteryShow.reward_name(outcome.get("reward",""))
func _event_reward_text(outcome: Dictionary) -> String:
	if outcome.has("member_id"):
		var member: GuildMemberState=controller.guild.get_member(outcome.member_id)
		return controller.guild.definition(member.unit_type_id).display_name+" 영입" if member!=null else "길드원 영입"
	var names: Array[String]=[]
	var ids: Array=outcome.get("items",[outcome.item_id] if outcome.has("item_id") else [])
	for id in ids:
		var item: ItemInstance=controller.content.inventory.get_item(id)
		if item!=null:names.append(ItemCatalog.of(item).display_name)
	if not names.is_empty():return " · ".join(names)
	if outcome.has("card_id"):return StrategyCardCatalog.get_card(controller.guild.state.get_strategy_card(outcome.card_id).kind).display_name+" 전략카드"
	return outcome_text(outcome)
func render_prediction(node: RoomState) -> void:
	var state: PredictionState=node.event.prediction
	if state.status==&"resolved":
		var picked: Array[int]=[]
		for team in state.teams:
			if team.team==state.picked_team:picked.assign(team.types)
		var caption: String="예측한 팀 · %d팀"%(state.picked_team+1)
		if state.result==&"correct":_result("crown","예측 성공!","%d팀의 승리를 맞혔습니다."%(state.picked_team+1),ArenaUI.GOLD,["골드 +%d"%state.payout,"토큰 +1"],picked,caption,"prediction_success")
		elif state.result==&"draw":_result("prediction","무승부","승부가 나지 않아 판돈을 돌려받았습니다.",Color("9fb4d8"),["골드 +%d (반환)"%state.stake],picked,caption,"prediction_draw")
		else:_result("skull","예측 실패!","%d팀이 승리하지 못했습니다."%(state.picked_team+1),Color("ff8a8a"),["골드 -%d"%state.stake],picked,caption,"prediction_failure")
		return
	_section("예측 · "+PredictionRules.label(state)+" · "+ArenaMap.label(PredictionRules.map_for(state)))
	PredictionTeamGrid.build(content_box,state,state.picked_team,_pick_prediction)
	_section("판돈 선택")
	var row:=HBoxContainer.new();content_box.add_child(row)
	for stake in [50,100,200]:
		var b:=ArenaCard.new();b.name="stake_%d"%stake;b.text="GOLD %d"%stake;b.card_type="stake";b.title="%d G"%stake;b.custom_minimum_size=Vector2(0,44);b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.toggle_mode=true;b.selected=state.stake==stake;b.set_pressed_no_signal(b.selected);b.disabled=controller.guild.state.gold<stake;row.add_child(b);ArenaUI.bind(b,_stake_prediction.bind(stake))
	# Payout rules as three small chips.
	var odds:=HBoxContainer.new();odds.alignment=BoxContainer.ALIGNMENT_CENTER;odds.add_theme_constant_override("separation",6);content_box.add_child(odds)
	for pair in [["성공 +%d G · 토큰 1"%(state.stake*2),ArenaUI.GOLD],["실패 -%d G"%state.stake,Color("ff8a8a")],["무승부 반환",Color("9fb4d8")]]:
		var chip:=Label.new();chip.text=pair[0];chip.add_theme_font_size_override("font_size",11);chip.add_theme_color_override("font_color",pair[1])
		var box: StyleBoxFlat=ArenaUI.box(Color(pair[1],.12),Color(pair[1],.5));box.set_corner_radius_all(10);box.content_margin_left=8;box.content_margin_right=8;box.content_margin_top=3;box.content_margin_bottom=3;chip.add_theme_stylebox_override("normal",box);odds.add_child(chip)
	var start:=Button.new();start.name="Watch";start.text="%d G 걸고 관전하기"%state.stake;start.custom_minimum_size.y=52;ArenaUI.primary(start);ArenaUI.with_icon(start,"battle",14);ArenaUI.bind(start,_start_prediction);content_box.add_child(start)
	start.disabled=state.picked_team<0 or controller.guild.state.gold<state.stake
	# Say why it is not ready instead of a red disabled label.
	start.add_theme_color_override("font_disabled_color",ArenaUI.MUTED)
	if state.picked_team<0:start.text="승리할 팀을 먼저 선택하세요"
	elif controller.guild.state.gold<state.stake:start.text="골드가 부족합니다"
## Finished-room page: replaces the room content and the panel watermark.
func _result(icon: String,title: String,detail: String,accent: Color,chips: Array,types: Array[int]=[],caption: String="",art: String="") -> void:
	# The panel behind the card shows the result's ray fan and its background mood.
	emblem.mode="result";emblem.mood=ResultCard.mood_of(art);emblem.tint=Color("f0d490") if emblem.mood=="gold" else Color("8a96c8");emblem.visible=true
	var card:=ResultCard.new();card.art=art;card.icon=icon;card.title=title;card.detail=detail;card.accent=accent;card.chips.assign(chips);card.types=types;card.types_caption=caption;content_box.add_child(card)
func _section(text: String) -> void:
	var label:=Label.new();label.text=text;label.add_theme_font_override("font",ArenaUI.heading_font());label.add_theme_font_size_override("font_size",15);label.add_theme_color_override("font_color",Color("e8d6a6"))
	var rule:=StyleBoxFlat.new();rule.bg_color=Color.TRANSPARENT;rule.border_color=Color(ArenaUI.GOLD,.2);rule.border_width_bottom=1;rule.content_margin_top=6;rule.content_margin_bottom=3;label.add_theme_stylebox_override("normal",rule);content_box.add_child(label)
func _pick_prediction(team: int) -> void:controller.choose_prediction_team(team);call_deferred("render")
func _stake_prediction(stake: int) -> void:controller.choose_prediction_stake(stake);call_deferred("render")
## 빠른 종료: the picked team is gone, so end the watch at once (the stake is already lost).
func _quick_end_prediction() -> void:
	if is_instance_valid(battle) and PredictionModeScreen.picked_wiped(battle,controller.current_room().event.prediction.picked_team):
		# The ending plays on the presentation, so a paused view resumes first.
		watch_paused=PredictionModeScreen.set_paused(battle,board,false,pause_button)
		battle.finish_with_reason(BattleEndReason.Value.DEFEAT,-1)
func _start_prediction() -> void:
	battle=BattleManager.new();battle.auto_start=false
	board=DeploymentBoard.new();board.editing=false;board.size_flags_vertical=Control.SIZE_EXPAND_FILL;board.custom_minimum_size.y=240;column.add_child(board);board.add_child(battle)
	if not controller.start_prediction(battle):column.remove_child(board);board.queue_free();board=null;battle=null;status.text="예측 시작 불가";return
	board.battle=battle;room_frame.hide();scroll.hide();refresh_wallet();map_button.disabled=true;abandon_button.disabled=true
	speed_row=HBoxContainer.new();speed_row.alignment=BoxContainer.ALIGNMENT_END;speed_row.add_theme_constant_override("separation",4);column.add_child(speed_row);column.move_child(speed_row,board.get_index()+1)
	watch_paused=false;pause_button=Button.new();pause_button.name="Pause";pause_button.text="Ⅱ 일시정지";pause_button.custom_minimum_size=Vector2(96,40);pause_button.add_theme_font_size_override("font_size",12)
	ArenaUI.bind(pause_button,func():if is_instance_valid(battle) and not battle.finished:watch_paused=PredictionModeScreen.set_paused(battle,board,not watch_paused,pause_button));ArenaUI.quiet(pause_button);speed_row.add_child(pause_button)
	var label:=Label.new();label.text="배속";label.add_theme_font_size_override("font_size",11);label.add_theme_color_override("font_color",ArenaUI.MUTED);speed_row.add_child(label)
	speed_buttons.clear()
	for speed in [1,2,4]:
		var choice:=Button.new();choice.name="Speed%d"%speed;choice.text="%d×"%speed;choice.toggle_mode=true;choice.custom_minimum_size=Vector2(44,40);choice.add_theme_font_size_override("font_size",13)
		ArenaUI.bind(choice,func():if is_instance_valid(battle):battle.clock.set_speed(float(speed)));ArenaUI.quiet(choice);speed_row.add_child(choice);speed_buttons[speed]=choice
	fail_row=PredictionModeScreen.make_fail_row(column,controller.current_room().event.prediction.picked_team,_quick_end_prediction);column.move_child(fail_row,speed_row.get_index()+1)
	if battle_cue==null:battle_cue=BattleCueOverlay.new();battle_cue.subtitle="예측한 팀이 이길까요?";add_child(battle_cue)
	battle_cue.board=board
	presentation_requested.emit({"point":get_tree().root.get_meta("action_point",get_viewport_rect().size*.5)})
func _process(_delta: float) -> void:
	var width: float=get_viewport_rect().size.x
	if width!=footer_width:footer_width=width;map_button.custom_minimum_size.x=maxf(0,minf(520,width-32))
	var watching: bool=_watch_running()
	guild_button.disabled=watching;menu_button.disabled=watching and TutorialManager.active==null
	map_footer.visible=map_button.visible and not watching;footer_gap.visible=map_footer.visible
	if battle_cue!=null:battle_cue.observe(battle,_delta)
	for speed in speed_buttons:
		var choice: Button=speed_buttons[speed]
		choice.disabled=not is_instance_valid(battle) or battle.finished or battle.clock.state!=BattleClock.State.NORMAL
		choice.set_pressed_no_signal(is_instance_valid(battle) and int(battle.clock.speed)==speed)
	if is_instance_valid(pause_button):pause_button.disabled=not is_instance_valid(battle) or battle.finished
	if is_instance_valid(fail_row):fail_row.visible=PredictionModeScreen.picked_wiped(battle,controller.current_room().event.prediction.picked_team) if controller.current_room()!=null and controller.current_room().event!=null and controller.current_room().event.prediction!=null else false
	if is_instance_valid(battle) and battle.finished and not rendered_prediction_finished:
		if prediction_end==null:
			if board.presentation.battle!=battle:board.presentation.attach(battle)
			prediction_end=RetreatPresentation.new();add_child(prediction_end)
			var sequence: BattleCinematicState=board.presentation.ensure_cinematic(battle.result.end_reason)
			var outcome: StringName=controller.current_room().event.prediction.result
			sequence.kind="prediction_success" if outcome==&"correct" else "prediction_draw" if outcome==&"draw" else "prediction_failure"
			prediction_end.begin(sequence,board);wallet.updates_suspended=true
		if not prediction_end.sequence.complete:return
		prediction_end.hide();wallet.updates_suspended=false
		rendered_prediction_finished=true;map_button.disabled=false;room_frame.show();scroll.show()
		presentation_requested.emit({"title":"승부예측 완료","icon":"gold","point":ArenaUI.control_center(board)})
		if is_instance_valid(board):column.remove_child(board);board.queue_free();board=null
		if is_instance_valid(speed_row):speed_row.queue_free();speed_row=null;speed_buttons.clear();pause_button=null;watch_paused=false
		if is_instance_valid(fail_row):fail_row.queue_free();fail_row=null
		call_deferred("render")
func _return_map() -> void:
	if leaving:return
	var node: RoomState=controller.current_room()
	if node!=null and node.event_type in [&"tokenShop",TowerController.BLACKSMITH,&"mangoSapling",&"gambler"] and not node.cleared and controller.guild.state.tower.phase==&"event_active":
		# A refused leave (already finished this visit) must not keep the player in the room.
		controller.content_action(&"event",{"choice":&"leave"})
	if controller.return_map():map_requested.emit()

func _present_action(action: StringName,outcome: Dictionary) -> void:
	var event: Dictionary=outcome.duplicate(true);event["point"]=get_tree().root.get_meta("action_point",get_viewport_rect().size*.5)
	if action in [&"buy",&"enhance",&"forge_buy",&"recruit",&"token_shop"]:SparkleBurst.at(get_tree(),event.point)
	if action==&"recruit" and outcome.has("member_id"):
		var member: GuildMemberState=controller.guild.get_member(outcome.member_id)
		if member==null:return
		event.merge({"kind":"recruit","key":"%s:%s:%d"%[action,member.member_id,member.stars],"title":controller.guild.definition(member.unit_type_id).display_name,"type":member.unit_type_id,"stars":member.stars,"slots":GuildMemberCombatStats.equipment_limit(member)})
	elif action==&"buy":
		var gained: Dictionary=outcome.duplicate();gained.erase("gold_spent");gained.erase("tokens_spent")
		event.merge({"title":"구매 완료","icon":"shop","detail":outcome_text(gained)})
	elif action==&"shop_reroll":event.merge({"title":"새로운 상품","icon":"shop","detail":"리롤 완료"})
	elif action==&"reroll":event.merge({"title":"새로운 모집 후보","icon":"recruit","detail":"리롤 완료"})
	elif action==&"token_shop":event.merge({"title":"토큰 상점","icon":"gem","detail":_token_detail(outcome)})
	elif action==&"enhance":event.merge({"title":"강화 성공","icon":"anvil","detail":_item_name(outcome.item_id)})
	elif action==&"gamble":
		# Shown when the wheel or the dice stop.
		gamble_fresh=StringName(outcome.choice);wallet.updates_suspended=true
		var reward: String=GambleShow.SLOT_LABELS.get(outcome.get("reward",&""),"") if outcome.choice==&"roulette" else {&"win":"승리",&"draw":"무승부",&"lose":"패배"}[outcome.result]
		if outcome.has("item_id") or outcome.has("card_id"):reward=_event_reward_text(outcome)
		gamble_toast=event.merged({"title":"룰렛" if outcome.choice==&"roulette" else "주사위","icon":"gambler","detail":reward});return
	elif action==&"mango":
		match StringName(outcome.get("choice",&"")):
			&"revive":event.merge({"title":"유닛 부활","icon":"mangoSapling","detail":"망고나무 아래에서 되살아났습니다"})
			&"offer":event.merge({"title":"망고 신앙 +1","icon":"mangoSapling","detail":"보유 신앙 %d"%int(outcome.faith)})
			&"bless":event.merge({"title":"망고 나무의 축복","icon":"gold","detail":"신앙 %d · +%s G"%[int(outcome.faith_spent),ArenaUI.grouped(int(outcome.gold))]})
	elif action==&"forge_buy":event.merge({"title":"구매 완료","icon":"anvil","detail":_item_name(outcome.item_id)})
	elif action==&"sell":event.merge({"title":"판매 완료","icon":"gold","detail":"+%d G"%int(outcome.gold)})
	elif action==&"dismiss":
		var returned: int=outcome.get("returned",[]).size()
		event.merge({"title":"길드원 추방","icon":"guild","detail":controller.guild.definition(int(outcome.type)).display_name+(" · 장비 %d개 인벤토리로"%returned if returned>0 else "")})
	elif action==&"event" and TowerContentService.ABANDONED_OFFERS.any(func(pair):return StringName(outcome.get("choice","")) in pair):
		event.merge({"title":"버려진 상점","icon":"abandonedShop","detail":_abandoned_text(StringName(outcome.choice))[0]+" 획득"})
	elif action==&"event" and outcome.get("choice")==&"watch":event.merge({"title":"관중석","icon":"arena","detail":"-%s G"%ArenaUI.grouped(ArenaRules.SEAT_GOLD)})
	elif action==&"event" and outcome.get("choice")==&"fight":return
	# 버섯 동굴 tells its own outcome (or the room is simply left): no toast.
	elif action==&"event" and controller.current_room()!=null and controller.current_room().event_type in [&"mushroom",&"witchHut",&"altar",&"astrologer",&"innerMirror",&"redContract",&"cathedral"]:return
	elif action==&"event" and outcome.get("choice")==&"lottery":event.merge({"title":"1등 당첨!" if outcome.get("won",false) else "온천 복권","icon":"gold","detail":_lottery_text(outcome)})
	elif action in [&"rest",&"event"]:event.merge({"title":"휴식 완료" if action==&"rest" else "이벤트 완료","icon":"rest" if action==&"rest" else "event","detail":outcome_text(outcome)})
	presentation_requested.emit(event)
func _item_name(id: int) -> String:
	var item: ItemInstance=controller.content.inventory.get_item(id)
	return ItemCatalog.of(item).display_name if item!=null else ""
## Blacksmith: 강화 (희귀 · 영웅 · 전설 to +5) and 판매 (any item, half its shop price). Both tabs
## list every owned item, worn ones included, in a grid that scrolls on its own; the chosen item's
## details and its one action button stay in a panel under it.
func render_blacksmith(_node: RoomState) -> void:
	match content_tab:
		"sell":_render_sell()
		"shop":_render_forge_shop()
		_:_render_enhance()
func _hint(text: String) -> void:
	var label:=Label.new();label.text=text;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;label.add_theme_font_size_override("font_size",11);label.add_theme_color_override("font_color",ArenaUI.MUTED);label.custom_minimum_size.y=48;content_box.add_child(label)
## Columns for a grid of item slots: as many as the width allows, four to eight.
func _slot_columns() -> int:return clampi(int((get_viewport_rect().size.x-60)/86),4,8)
func _grid(columns: int) -> GridContainer:
	var grid:=GridContainer.new();grid.columns=columns;grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL;grid.add_theme_constant_override("h_separation",6);grid.add_theme_constant_override("v_separation",6);content_box.add_child(grid);return grid
## An inventory slot for an owned item; a worn item shows its wearer's face (not shaded).
func _item_slot(parent: Node,item: ItemInstance,caption: String,callback: Callable) -> ArenaCard:
	var data: ItemData=ItemCatalog.of(item);var owner: GuildMemberState=controller.guild.get_member(item.equipped_to_member_id) if not item.equipped_to_member_id.is_empty() else null
	var card:=ArenaCard.new();card.name="item_%d"%item.item_id;card.card_type="slot";card.slot_kind="equipped" if owner!=null else "consumable" if data.consumable else "equipment";card.equipped_plain=true;card.kind=String(item.kind);card.title=data.display_name;card.description=data.description;card.text=data.display_name
	card.rarity=ItemCatalog.instance_color(item) if not data.consumable else Color(0,0,0,0);card.item_grade=data.grade if not data.consumable else &"";card.owner_type=owner.unit_type_id if owner!=null else -1;card.price=caption;card.tooltip_text=data.description
	card.custom_minimum_size=Vector2(60,72);card.size_flags_horizontal=Control.SIZE_EXPAND_FILL;ArenaUI.bind(card,callback);parent.add_child(card);return card
## Every owned item (worn ones too), for the blacksmith's grids.
func _owned_items() -> Array:return controller.guild.state.inventory.filter(func(i):return not i.consumed)
## The forge page: a heading, the item grid (its own scroll, taking the free height) and the
## detail panel; returns [grid, detail box].
func _forge_page(heading: String) -> Array:
	_section(heading)
	var list:=ScrollContainer.new();list.name="ForgeList";list.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;list.size_flags_vertical=Control.SIZE_EXPAND_FILL;list.custom_minimum_size.y=140;content_box.add_child(list)
	var grid:=GridContainer.new();grid.columns=_slot_columns();grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL;grid.add_theme_constant_override("h_separation",6);grid.add_theme_constant_override("v_separation",6);list.add_child(grid)
	var panel:=PanelContainer.new();panel.name="ForgeDetail";panel.add_theme_stylebox_override("panel",ArenaUI.frame(ArenaUI.card_style(Color("4b5a86"),Color("121a2c"))));content_box.add_child(panel)
	var box:=VBoxContainer.new();box.add_theme_constant_override("separation",4);panel.add_child(box)
	return [grid,box]
## The detail panel's title row: the item's name in its grade colour, its grade and who wears it.
func _forge_title(box: VBoxContainer,item: ItemInstance) -> void:
	var data: ItemData=ItemCatalog.of(item)
	var row:=HBoxContainer.new();box.add_child(row)
	var title:=Label.new();title.text=data.display_name;title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;title.clip_text=true;title.add_theme_font_override("font",ArenaUI.heading_font());title.add_theme_font_size_override("font_size",16);title.add_theme_color_override("font_color",ItemCatalog.instance_color(item));row.add_child(title)
	var owner: GuildMemberState=controller.guild.get_member(item.equipped_to_member_id) if not item.equipped_to_member_id.is_empty() else null
	var tag:=Label.new();tag.text=("소모품" if data.consumable else ItemCatalog.grade_name(item.kind))+(" · %s 장착 중"%ArenaUI.member_label(owner.member_id) if owner!=null else "");tag.add_theme_font_size_override("font_size",11);tag.add_theme_color_override("font_color",ArenaUI.MUTED);row.add_child(tag)
## One line of the detail panel: a short muted label and its text.
func _forge_line(box: VBoxContainer,label: String,text: String,color: Color=Color("dfe5f5")) -> void:
	var line:=RichTextLabel.new();line.bbcode_enabled=true;line.fit_content=true;line.scroll_active=false;line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;line.add_theme_font_size_override("normal_font_size",12);line.add_theme_font_size_override("bold_font_size",12)
	line.text="[color=#%s][b]%s[/b][/color]  [color=#%s]%s[/color]"%[ArenaUI.MUTED.to_html(false),label,color.to_html(false),text];box.add_child(line)
## Why an item cannot be enhanced ("" when it can, or is only at the top level).
func _enhance_block(item: ItemInstance) -> String:
	var data: ItemData=ItemCatalog.get_item(item.kind)
	if data.consumable:return "소모품은 강화할 수 없습니다."
	if not data.grade in ItemTuning.ENHANCE_GRADES:return "%s 아이템은 강화할 수 없습니다."%ItemCatalog.grade_name(item.kind)
	return ""
func _render_enhance() -> void:
	var items: Array=_owned_items()
	if items.is_empty():_hint("가진 아이템이 없습니다.");return
	# Enhanceable first (higher grade first), then the ones at +5, then the ones that cannot be.
	var rank:=func(i: ItemInstance) -> int:return 2 if not _enhance_block(i).is_empty() else 1 if i.enhance>=ItemCatalog.MAX_ENHANCE else 0
	items.sort_custom(func(a,b):return [rank.call(a),-ItemCatalog.grade_rank(a.kind),a.item_id]<[rank.call(b),-ItemCatalog.grade_rank(b.kind),b.item_id])
	if not items.any(func(i):return i.item_id==forge_pick):forge_pick=items[0].item_id
	var page: Array=_forge_page("아이템 강화 · 일반 · 희귀 · 영웅 · 전설 아이템을 +%d까지"%ItemCatalog.MAX_ENHANCE)
	for item in items:
		var blocked: bool=not _enhance_block(item).is_empty()
		var caption: String="강화 불가" if blocked else "최대" if item.enhance>=ItemCatalog.MAX_ENHANCE else "+%d → +%d"%[item.enhance,item.enhance+1]
		var slot: ArenaCard=_item_slot(page[0],item,caption,func():forge_pick=item.item_id;call_deferred("render"));slot.selected=item.item_id==forge_pick;slot.blocked=blocked
	var picked: ItemInstance=controller.content.inventory.get_item(forge_pick);var level: int=picked.enhance;var box: VBoxContainer=page[1]
	_forge_title(box,picked)
	var go:=Button.new();go.name="Enhance";go.custom_minimum_size.y=44
	var why: String=_enhance_block(picked)
	if not why.is_empty():
		_forge_line(box,"효과",ItemCatalog.of(picked).description);_forge_line(box,"강화",why,ArenaUI.DANGER)
		go.text="강화 불가";go.disabled=true
	elif level>=ItemCatalog.MAX_ENHANCE:
		_forge_line(box,"강화","최대 단계 +%d · 스탯 +%d%%"%[level,roundi(ItemCatalog.ENHANCE_BOOST[level]*100)],ArenaUI.GOLD);_forge_line(box,"효과",ItemCatalog.of(picked).description)
		go.text="최대 강화";go.disabled=true
	else:
		_forge_line(box,"단계","+%d → [color=#%s]+%d[/color] · 스탯 +%d%% → [color=#%s]+%d%%[/color]"%[level,ArenaUI.GOLD.to_html(false),level+1,roundi(ItemCatalog.ENHANCE_BOOST[level]*100),ArenaUI.GOLD.to_html(false),roundi(ItemCatalog.ENHANCE_BOOST[level+1]*100)])
		_forge_line(box,"강화 후",ItemCatalog.enhanced(picked.kind,level+1).description)
		var cost: int=ItemCatalog.ENHANCE_COSTS[level];ArenaUI.price_button(go,"강화","gold",cost);ArenaUI.bind(go,_action.bind(&"enhance",{"item_id":picked.item_id}));go.disabled=controller.guild.state.gold<cost
	box.add_child(go)
## Blacksmith 상점: two items for the floor and a 재각인, each once, at its shop price.
var forge_shop_pick: int=0
func _render_forge_shop() -> void:
	var stock: Array=controller.content.blacksmith_stock()
	if stock.is_empty():_hint("오늘은 판매할 물건이 없습니다.");return
	if not stock.any(func(o):return o.index==forge_shop_pick):forge_shop_pick=stock[0].index
	var page: Array=_forge_page("상점 · 무작위 아이템 2종 · 재각인")
	for o in stock:
		var data: ItemData=ItemCatalog.get_item(o.kind)
		var card:=ArenaCard.new();card.name="forge_shop_%d"%o.index;card.card_type="slot";card.slot_kind="consumable" if data.consumable else "equipment";card.kind=String(o.kind);card.title=data.display_name;card.text=data.display_name
		card.rarity=ItemCatalog.grade_color(o.kind) if not data.consumable else Color(0,0,0,0);card.item_grade=data.grade if not data.consumable else &"";card.price="구매 완료" if o.sold else "%d G"%ItemCatalog.price(o.kind);card.sold=o.sold
		card.custom_minimum_size=Vector2(60,72);card.size_flags_horizontal=Control.SIZE_EXPAND_FILL;card.selected=o.index==forge_shop_pick
		var index: int=o.index;ArenaUI.bind(card,func():forge_shop_pick=index;call_deferred("render"));page[0].add_child(card)
	var chosen: Dictionary=stock.filter(func(o):return o.index==forge_shop_pick)[0];var item: ItemData=ItemCatalog.get_item(chosen.kind);var box: VBoxContainer=page[1]
	var title:=Label.new();title.text=item.display_name;title.add_theme_font_override("font",ArenaUI.heading_font());title.add_theme_font_size_override("font_size",16);title.add_theme_color_override("font_color",ItemCatalog.grade_color(chosen.kind));box.add_child(title)
	_forge_line(box,"효과",item.description)
	var go:=Button.new();go.name="ForgeBuy";go.custom_minimum_size.y=44;box.add_child(go)
	if chosen.sold:go.text="구매 완료";go.disabled=true
	else:
		var price: int=ItemCatalog.price(chosen.kind);go.disabled=controller.guild.state.gold<price;ArenaUI.price_button(go,"","gold",price);ArenaUI.bind(go,_action.bind(&"forge_buy",{"index":chosen.index}))
	content_box.add_child(GradeOddsRow.make(ItemRewards.run_odds(controller.guild.state,controller.current_room().floor_index)))
## Blacksmith 판매: the chosen item goes for half its shop price; a worn one comes off first.
var sell_pick: int=0
func _render_sell() -> void:
	# 금단의 장비 (특수) cannot be sold.
	var items: Array=_owned_items().filter(func(i):return ItemCatalog.sell_price(i.kind)>0)
	if items.is_empty():_hint("판매할 아이템이 없습니다.");return
	# Spare items first, cheapest grade first; worn items last.
	items.sort_custom(func(a,b):return [int(not a.equipped_to_member_id.is_empty()),ItemCatalog.grade_rank(a.kind),a.item_id]<[int(not b.equipped_to_member_id.is_empty()),ItemCatalog.grade_rank(b.kind),b.item_id])
	if not items.any(func(i):return i.item_id==sell_pick):sell_pick=items[0].item_id
	var page: Array=_forge_page("판매 · 상점 가격의 %d%%"%roundi(ItemTuning.SELL_RATE*100))
	for item in items:
		var slot: ArenaCard=_item_slot(page[0],item,"+%d G"%ItemCatalog.sell_price(item.kind),func():sell_pick=item.item_id;call_deferred("render"));slot.selected=item.item_id==sell_pick;slot.name="sell_%d"%item.item_id
	var picked: ItemInstance=controller.content.inventory.get_item(sell_pick);var box: VBoxContainer=page[1]
	_forge_title(box,picked)
	_forge_line(box,"효과",ItemCatalog.of(picked).description)
	if not picked.equipped_to_member_id.is_empty():_forge_line(box,"주의","장착 중인 아이템입니다. 판매하면 장착이 풀립니다.",ArenaUI.DANGER)
	var go:=Button.new();go.name="Sell";go.custom_minimum_size.y=44;ArenaUI.price_button(go,"판매","gold",ItemCatalog.sell_price(picked.kind));ArenaUI.bind(go,func():ArenaUI.ask(self,"판매","%s%s 판매합니다.\n아이템은 사라지고 %s G를 받습니다."%[ItemCatalog.of(picked).display_name,ArenaUI.object_particle(ItemCatalog.of(picked).display_name),ArenaUI.grouped(ItemCatalog.sell_price(picked.kind))],"판매",_action.bind(&"sell",{"item_id":picked.item_id})));box.add_child(go)
func _token_detail(outcome: Dictionary) -> String:
	match StringName(outcome.get("choice",&"")):
		&"revive":return "유닛 부활"
		&"heal":return "모든 유닛 HP +5%"
		&"restore":return "HP 전부 회복"
		&"goldBuy":return "골드 +%s"%ArenaUI.grouped(int(outcome.get("gold",0)))
		&"tokenBuy":return "토큰 +1"
	return _event_reward_text(outcome)
