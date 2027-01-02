class_name GuildManagementPanel
extends PanelContainer
## Presentation only; ownership/growth operations go through TowerController.
signal modified
var controller: TowerController
var selected_member_id: String = ""
var roster: GridContainer
var details: Label
var inventory_grid: GridContainer
var status: Label
var upgrade_button: Button
var pending_item_id: int = 0
## The detail of an item or a strategy card (the card enlarged; 장착 / 사용 for items).
var card_detail: CardDetail
var pending_member_id: String = ""
var close_button: Button
var active_tab: String="guild"
## The upgrade tab shows one half at a time so it fits any screen: "unit" (the selected member's
## EXP) or "guild" (promotion and guild expansion).
var upgrade_view: String="unit"
var upgrade_switch: HBoxContainer
## The unit's upgrade card and guild growth: stacked on a phone, side by side on a wide screen.
var upgrade_pair: BoxContainer
var upgrade_views: Dictionary={}
var tabs: Dictionary={}
var roster_scroll: ScrollContainer
var inventory_scroll: ScrollContainer
var column: VBoxContainer
var prebattle_room: RoomState
var header_room: RoomState
var page_frame: PanelContainer
var upgrade_frame: PanelContainer
var upgrade_summary: UpgradeSummary
var inventory_heading: HBoxContainer
var inventory_name: Label
var inventory_count: Label
var page_action: Button
var menu_dialog: AcceptDialog
var menu_button: Button
var page_title: Label
signal home_requested
## A promotion finished; the event drives the promotion cutscene.
signal promoted(event: Dictionary)
var level_up_button: Button
var growth_frame: PanelContainer
var promote_button: Button
var sortie_button: Button
var sortie_caption: Label
var roster_button: Button
var roster_caption: Label
var odds_button: Button
var odds_caption: Label
## 모집 강화 gauge under the caption; held button: seconds held (-1 = up) and whether it repeated.
var odds_gauge: ProgressBar
var odds_hold: float=-1.0
var odds_repeated: bool=false
const ODDS_HOLD_DELAY: float=.35
const ODDS_HOLD_STEP: float=.07
var promotion_dialog: PromotionDialog
func _ready() -> void:
 theme=ArenaUI.get_theme();var outer:=StyleBoxFlat.new();outer.bg_color=ArenaUI.BACKGROUND;add_theme_stylebox_override("panel",outer)
 custom_minimum_size.x=280
 var margin:=MarginContainer.new();add_child(margin);ArenaUI.safe_margin(margin)
 column=VBoxContainer.new();margin.add_child(column);column.add_theme_constant_override("separation",6)
 var window: Window=get_window()
 # Inside a room's tab the room already keeps the safe margin.
 if not window is AcceptDialog:
  for side in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+side,0)
  # The room's rounded frame shows through (no square backdrop at its corners).
  add_theme_stylebox_override("panel",StyleBoxEmpty.new())
 if window is AcceptDialog:
  window.borderless=true;window.get_ok_button().hide();window.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
  var heading:=HBoxContainer.new();heading.custom_minimum_size.y=44;column.add_child(heading)
  var context_room: RoomState=prebattle_room if prebattle_room!=null else header_room
  page_title=Label.new();page_title.text=ArenaUI.room_title(context_room) if context_room!=null else "길드 관리";page_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;page_title.add_theme_font_override("font",ArenaUI.heading_font());page_title.add_theme_font_size_override("font_size",19);page_title.clip_text=true;heading.add_child(page_title);ArenaUI.fit_label(page_title,19)
  var title_fx:=TitleFx.attach(page_title,TypeArt.word(&"guild"));window.about_to_popup.connect(func():title_fx.play())
  close_button=ArenaUI.nav_button("close",window.hide);close_button.tooltip_text="배치로 돌아가기" if prebattle_room!=null else "유닛 창 닫기";heading.add_child(close_button)
  menu_button=ArenaUI.nav_button("menu",_open_page_menu);heading.add_child(menu_button);TutorialTargets.add("guild_menu",menu_button)
  var wallet:=WalletBar.new();wallet.guild=controller.guild;column.add_child(wallet);TutorialTargets.add("guild_wallet",wallet)
  # Shown again after the balance changed elsewhere: start from the current figures, not the old ones.
  window.about_to_popup.connect(func():wallet.guild=controller.guild;wallet.snap())
  # The page is opaque and full-size: the screen under it stops drawing while it is open.
  var host: CanvasItem=window.get_parent() as CanvasItem
  if host!=null:window.visibility_changed.connect(func():if is_instance_valid(host):RenderingServer.canvas_item_set_visible(host.get_canvas_item(),not window.visible and host.visible))
 page_frame=PanelContainer.new();page_frame.size_flags_vertical=Control.SIZE_EXPAND_FILL;column.add_child(page_frame)
 # Inside a room's tab the page sits in the room's own frame: tighter margins, compact summary.
 var embedded: bool=not window is AcceptDialog
 var style: StyleBoxFlat=ArenaUI.card_style(ArenaUI.CARD_LINE,ArenaUI.PANEL);style.content_margin_left=9 if embedded else 12;style.content_margin_right=9 if embedded else 12;style.content_margin_top=8 if embedded else 14;style.content_margin_bottom=8 if embedded else 12;page_frame.add_theme_stylebox_override("panel",ArenaUI.frame(style))
 var content:=VBoxContainer.new();content.add_theme_constant_override("separation",2 if embedded else 6);page_frame.add_child(content)
 if prebattle_room!=null:
  var row:=HBoxContainer.new();content.add_child(row)
  var labels:=VBoxContainer.new();labels.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(labels)
  var title:=Label.new();title.text="전투 전 정비";title.add_theme_font_override("font",ArenaUI.heading_font());title.add_theme_font_size_override("font_size",20);labels.add_child(title)
  var enemies:=Label.new();enemies.text="적 %d명 · %s"%[prebattle_room.living_enemies().size(),prebattle_room.encounter.formation if prebattle_room.encounter!=null else "전열"];enemies.add_theme_font_size_override("font_size",12);enemies.add_theme_color_override("font_color",ArenaUI.GOLD);labels.add_child(enemies)
  page_action=Button.new();page_action.text="배치하기";ArenaUI.with_icon(page_action,"play",12,true);page_action.custom_minimum_size=Vector2(102,44);ArenaUI.primary(page_action);ArenaUI.bind(page_action,window.hide);row.add_child(page_action)
 var tab_row:=HBoxContainer.new();content.add_child(tab_row);tab_row.visible=window is AcceptDialog
 var definitions: Array=[["inventory","장비"],["upgrade","강화"]] if prebattle_room!=null else [["guild","유닛목록"],["inventory","장비"],["upgrade","강화"]]
 for pair in definitions:
  var tab:=Button.new();tab.text=pair[1];tab.toggle_mode=true;tab.custom_minimum_size.y=48;tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL;ArenaUI.bind(tab,show_tab.bind(pair[0]));tab_row.add_child(tab);tabs[pair[0]]=tab
  ArenaUI.tab(tab)
 upgrade_switch=HBoxContainer.new();upgrade_switch.alignment=BoxContainer.ALIGNMENT_CENTER;content.add_child(upgrade_switch)
 for pair in [["unit","유닛 강화"],["guild","길드 성장"]]:
  # A slim switch (not ArenaUI.bind, which makes buttons 44 px tall).
  var view:=Button.new();view.text=pair[1];view.toggle_mode=true;view.custom_minimum_size=Vector2(118,32);view.pressed.connect(show_upgrade_view.bind(pair[0]));upgrade_switch.add_child(view);upgrade_views[pair[0]]=view
  ArenaUI.tab(view)
 roster_scroll=ScrollContainer.new();roster_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;content.add_child(roster_scroll)
 roster=GridContainer.new();roster.columns=2;roster_scroll.add_child(roster)
 content.add_child(HSeparator.new())
 inventory_heading=HBoxContainer.new();content.add_child(inventory_heading)
 inventory_name=Label.new();inventory_name.add_theme_font_override("font",ArenaUI.heading_font());inventory_name.size_flags_horizontal=Control.SIZE_EXPAND_FILL;inventory_heading.add_child(inventory_name)
 inventory_count=Label.new();inventory_count.visible=false;inventory_count.add_theme_font_size_override("font_size",11);inventory_count.add_theme_color_override("font_color",ArenaUI.MUTED);inventory_heading.add_child(inventory_count)
 details=Label.new();details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;details.add_theme_font_size_override("font_size",12);content.add_child(details)
 upgrade_frame=PanelContainer.new();upgrade_frame.add_theme_stylebox_override("panel",_upgrade_frame_style(embedded));content.add_child(upgrade_frame)
 var upgrade_column:=VBoxContainer.new();upgrade_column.add_theme_constant_override("separation",6 if embedded else 10);upgrade_frame.add_child(upgrade_column)
 upgrade_summary=UpgradeSummary.new();upgrade_summary.compact=embedded;upgrade_column.add_child(upgrade_summary)
 # Experience: one pack at a time, or exactly the packs the next level needs.
 var exp_row:=HBoxContainer.new();exp_row.add_theme_constant_override("separation",10);upgrade_column.add_child(exp_row)
 upgrade_button=Button.new();upgrade_button.custom_minimum_size.y=44;upgrade_button.add_theme_font_size_override("font_size",12);upgrade_button.clip_text=true;upgrade_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;upgrade_button.size_flags_stretch_ratio=1.2;ArenaUI.bind(upgrade_button,_upgrade);upgrade_button.custom_minimum_size.y=38;exp_row.add_child(upgrade_button)
 level_up_button=Button.new();level_up_button.custom_minimum_size.y=44;level_up_button.add_theme_font_size_override("font_size",13);level_up_button.clip_text=true;level_up_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;ArenaUI.primary(level_up_button);ArenaUI.bind(level_up_button,_level_up);level_up_button.custom_minimum_size.y=38;exp_row.add_child(level_up_button)
 status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.add_theme_font_size_override("font_size",12);content.add_child(status)
 inventory_scroll=ScrollContainer.new();inventory_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;inventory_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;content.add_child(inventory_scroll)
 # The empty-slot padding depends on the visible height.
 inventory_scroll.resized.connect(func():if active_tab=="inventory" and is_inside_tree():render.call_deferred())
 # Guild growth, right under the member card: promotion, then guild expansion (sortie size,
 # roster size, recruit odds), one row each (icon, name, what it does, action button on the right).
 growth_frame=PanelContainer.new();growth_frame.add_theme_stylebox_override("panel",_upgrade_frame_style(embedded));content.add_child(growth_frame);content.move_child(growth_frame,upgrade_frame.get_index()+1)
 upgrade_pair=BoxContainer.new();upgrade_pair.vertical=true;upgrade_pair.add_theme_constant_override("separation",3 if embedded else 8);content.add_child(upgrade_pair);content.move_child(upgrade_pair,upgrade_frame.get_index())
 for frame in [upgrade_frame,growth_frame]:frame.reparent(upgrade_pair);frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var growth_column:=VBoxContainer.new();growth_column.add_theme_constant_override("separation",5 if embedded else 10);growth_frame.add_child(growth_column)
 # 승급 sits with the level buttons (its reason shows when tapped while unavailable).
 promote_button=Button.new();promote_button.text="승급";promote_button.custom_minimum_size=Vector2(56,44);ArenaUI.secondary(promote_button);promote_button.add_theme_font_size_override("font_size",13);ArenaUI.bind(promote_button,_open_promotion);promote_button.custom_minimum_size.y=38;exp_row.add_child(promote_button)
 ArenaUI.why(promote_button,"같은 유닛·같은 성급 3명이 모이면 승급할 수 있습니다")
 var expansion_title:=Label.new();expansion_title.text="길드 확장";expansion_title.add_theme_font_override("font",ArenaUI.heading_font());expansion_title.add_theme_font_size_override("font_size",14);expansion_title.add_theme_color_override("font_color",Color("e8d6a6"));growth_column.add_child(expansion_title)
 var sortie: Array=_growth_row(growth_column,"sortie","출정 가능 수",_expand.bind(&"sortie_upgrade"));sortie_button=sortie[0];sortie_caption=sortie[1]
 var roster_row: Array=_growth_row(growth_column,"roster","길드 인원 한도",_expand.bind(&"roster_upgrade"));roster_button=roster_row[0];roster_caption=roster_row[1]
 var odds: Array=_growth_row(growth_column,"recruit_odds","모집 강화",_odds_tap);odds_button=odds[0];odds_caption=odds[1]
 growth_badges={&"sortie_upgrade":sortie[2],&"roster_upgrade":roster_row[2],&"odds_upgrade":odds[2]}
 # One line, shrunk to fit (a second line would make a phone's 강화 tab scroll).
 odds_caption.autowrap_mode=TextServer.AUTOWRAP_OFF;odds_caption.clip_text=true;odds_caption.resized.connect(_fit_line.bind(odds_caption))
 # Each buy is 100 G into the gauge; holding the button keeps buying.
 odds_gauge=ProgressBar.new();odds_gauge.show_percentage=false;odds_gauge.custom_minimum_size=Vector2(0,14);odds_caption.get_parent().add_child(odds_gauge)
 var back:=StyleBoxFlat.new();back.bg_color=Color(0,0,0,.35);back.set_corner_radius_all(7);odds_gauge.add_theme_stylebox_override("background",back)
 var fill:=StyleBoxFlat.new();fill.bg_color=ArenaUI.GOLD;fill.set_corner_radius_all(7);odds_gauge.add_theme_stylebox_override("fill",fill)
 var gauge_text:=Label.new();gauge_text.name="Text";gauge_text.set_anchors_preset(Control.PRESET_FULL_RECT);gauge_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;gauge_text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;gauge_text.add_theme_font_size_override("font_size",10);gauge_text.add_theme_color_override("font_outline_color",Color.BLACK);gauge_text.add_theme_constant_override("outline_size",3);odds_gauge.add_child(gauge_text)
 odds_button.button_down.connect(func():odds_hold=0.0;odds_repeated=false)
 odds_button.button_up.connect(func():odds_hold=-1.0)
 inventory_grid=GridContainer.new();inventory_grid.columns=4;inventory_grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL;inventory_grid.add_theme_constant_override("h_separation",6);inventory_grid.add_theme_constant_override("v_separation",6);inventory_scroll.add_child(inventory_grid)
 promotion_dialog=PromotionDialog.new();promotion_dialog.controller=controller;add_child(promotion_dialog);ArenaModalBackdrop.new().connect_window(promotion_dialog,self)
 promotion_dialog.promoted.connect(func(event):status.text="";modified.emit();call_deferred("render");promoted.emit(event))
 var detail_layer:=CanvasLayer.new();detail_layer.layer=70;add_child(detail_layer)
 card_detail=CardDetail.new();detail_layer.add_child(card_detail);card_detail.action_pressed.connect(func(_id):_confirm_item())
 if window is AcceptDialog:
  menu_dialog=AcceptDialog.new();menu_dialog.title="메뉴";add_child(menu_dialog);var list:=VBoxContainer.new();menu_dialog.add_child(list);ArenaUI.dialog_header(menu_dialog,list,"메뉴")
  var home:=Button.new();home.text="메인화면";home.alignment=HORIZONTAL_ALIGNMENT_LEFT;home.custom_minimum_size=Vector2(240,54);ArenaUI.with_icon(home,"home",24);ArenaUI.bind(home,func():menu_dialog.hide();home_requested.emit());list.add_child(home);ArenaModalBackdrop.new().connect_window(menu_dialog,self)
 _register_targets()
 # A page shown again (길드관리 on the map after a room's own) points the tutorial back at it.
 if window is AcceptDialog:window.about_to_popup.connect(_register_targets);window.about_to_popup.connect(_play_entrance)
 set_meta("own_entrance",true)
 render()
func _register_targets() -> void:
 TutorialTargets.add("guild_upgrade_tab",tabs["upgrade"]);TutorialTargets.add("deploy_limit_buy",sortie_button);TutorialTargets.add("warrior_levelup",level_up_button)
 TutorialTargets.add("promote_button",promote_button);TutorialTargets.add("equip_button",card_detail.action)
 if close_button!=null:TutorialTargets.add("close_button",close_button)
 if page_action!=null:TutorialTargets.add("go_deploy_button",page_action)
func _open_page_menu() -> void:
 if TutorialManager.active!=null:TutorialManager.active.open_menu();return
 menu_dialog.popup_centered(Vector2i(mini(300,get_viewport_rect().size.x-50),145))
func show_tab(tab: String) -> void:
 active_tab="inventory" if prebattle_room!=null and tab=="guild" else tab;render();call_deferred("_fit_dialog");_play_entrance()
 if active_tab=="upgrade":TutorialEvents.emit("guild_upgrade_opened")
 if active_tab=="inventory":TutorialEvents.emit("inventory_opened")
## Each tab's entrance: the unit list fades in one card after another; the inventory's member strip
## does too while its cells grow in one by one; 강화's panels rise.
var _entrance_frame: int=-100
func _play_entrance() -> void:
 # Showing the tab and opening its window both ask for it: play it once.
 if Engine.get_process_frames()-_entrance_frame<10:return
 _entrance_frame=Engine.get_process_frames()
 if active_tab=="upgrade":UiMotion.entrance([roster_scroll]+upgrade_pair.get_children(),"rise");return
 UiMotion.entrance(roster.get_children(),"fade")
 if active_tab=="inventory" and UiMotion.enabled and is_inside_tree():
  # The empty slots are added once the scroll area has its new height: grow every cell after that.
  inventory_grid.modulate.a=0
  await get_tree().process_frame
  await get_tree().process_frame
  inventory_grid.modulate.a=1;UiMotion.entrance(inventory_grid.get_children(),"grow")
func show_upgrade_view(view: String) -> void:
 upgrade_view=view;render()
func _fit_dialog() -> void:
 await get_tree().process_frame
 await get_tree().process_frame
 var window: Window=get_window();var root_window: Window=get_tree().root
 if window!=root_window and window is AcceptDialog:
  var target: Rect2i=ArenaUI.page_rect(self)
  if window.size!=target.size or window.position!=target.position:window.size=target.size;window.position=target.position
func _process(_dt: float) -> void:
 _hold_item(_dt)
 _hold_odds(_dt)
 # Columns from the card's minimum width (UI rules 0-2): unit cards 148, item cards 76.
 roster.columns=clampi(int(size.x/156),2,8) if active_tab=="guild" else maxi(1,controller.guild.all_members().size())
 inventory_grid.columns=clampi(int(size.x/86),4,12)
 upgrade_pair.vertical=size.x<900
## Inventory: long-press an item, then slide it onto a unit card above to equip (or use) it there.
## A quick swipe still scrolls; a quick tap still opens the item.
const ITEM_HOLD: float = .3
var item_hold: Dictionary = {}
var item_ghost: DragGhost
func _input(event: InputEvent) -> void:
 var press: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT or event is InputEventScreenTouch
 if item_hold.is_empty():
  # The tutorial teaches equipping with the info sheet's button; a drag would skip its steps.
  if press and event.pressed and TutorialManager.active == null and active_tab == "inventory" and inventory_scroll.is_visible_in_tree() and inventory_scroll.get_global_rect().has_point(event.position) and controller.content.can_manage():
   for card in inventory_grid.get_children():
    if card is ArenaCard and String(card.name).begins_with("item_") and card.slot_kind != "equipped" and card.get_global_rect().has_point(event.position):
     item_hold = {"item": int(String(card.name).trim_prefix("item_")), "card": card, "origin": event.position, "point": event.position, "held": 0.0, "active": false}
     item_scroll_lock = {"at": inventory_scroll.scroll_vertical, "until": INF}
  return
 if event is InputEventMouseMotion or event is InputEventScreenDrag:
  item_hold.point = event.position
  if item_hold.active:
   if event.position.distance_to(item_hold.origin) > 14 and is_instance_valid(item_hold.card):item_hold.card.set_meta("drag_canceled", true)
   item_ghost.follow(_item_ghost_point());var over: ArenaCard = _unit_under(_item_ghost_point())
   item_ghost.target = over.get_global_rect() if over != null else Rect2()
   get_viewport().set_input_as_handled()
  elif event.position.distance_to(item_hold.origin) > 14:
   # Up towards the units picks the item at once; any other way scrolls the list.
   var moved: Vector2 = event.position - item_hold.origin
   if moved.y < 0 and -moved.y > absf(moved.x) and _pick_item():
    item_hold.card.set_meta("drag_canceled", true);item_ghost.follow(_item_ghost_point());get_viewport().set_input_as_handled()
   else:item_hold.clear();item_scroll_lock.clear()
 elif press and not event.pressed:
  if item_hold.active:
   if is_instance_valid(item_hold.card):item_hold.card.modulate.a = 1
   var over: ArenaCard = _unit_under(_item_ghost_point()) if item_hold.point.distance_to(item_hold.origin) > 14 else null
   _clear_fit()
   if over != null and _drop_item(over):item_ghost.land(over.get_global_rect().get_center())
   else:item_ghost.back()
   # The list stays where it was: no fling left over from the drag.
   item_scroll_lock.until = Time.get_ticks_msec() + 400;get_viewport().set_input_as_handled()
  else:item_scroll_lock.clear()
  item_hold.clear()
## While an item is pressed or carried, the inventory list does not move under it.
var item_scroll_lock: Dictionary = {}
func _hold_item(delta: float) -> void:
 if not item_scroll_lock.is_empty():
  if Time.get_ticks_msec() > float(item_scroll_lock.until):item_scroll_lock.clear()
  elif is_instance_valid(inventory_scroll):inventory_scroll.scroll_vertical = int(item_scroll_lock.at)
 if item_hold.is_empty() or item_hold.active:return
 item_hold.held += delta
 if item_hold.held >= ITEM_HOLD:_pick_item()
func _pick_item() -> bool:
 if not is_instance_valid(item_hold.card):return false
 item_hold.active = true;item_hold.card.modulate.a = .45
 if OS.has_feature("mobile") and GameSettings.vibration:Input.vibrate_handheld(20)
 if item_ghost == null:item_ghost = DragGhost.new();item_ghost.radius = 28;add_child(item_ghost)
 item_ghost.item_kind = String(item_hold.card.kind);item_ghost.pick(item_hold.card.get_global_rect().get_center(), _item_ghost_point())
 _show_fit(StringName(item_hold.card.kind))
 return true
## 아이템 가이드: while an item is held, each unit card shows how well it suits that unit.
func _show_fit(kind: StringName) -> void:
 var item: ItemData = ItemCatalog.get_item(kind)
 for card in roster.get_children():
  var member: GuildMemberState = controller.guild.get_member(String(card.name)) if card is ArenaCard else null
  var verdict: int = ItemFit.judge(item, member.unit_type_id) if member != null else ItemFit.NONE
  if verdict != ItemFit.NONE:card.add_child(ItemFit.Badge.new(verdict))
func _clear_fit() -> void:
 for card in roster.get_children():
  var badge: Node = card.get_node_or_null("ItemFit")
  if badge != null:card.remove_child(badge);badge.queue_free()
## The icon floats above the finger so the unit under it stays in sight.
func _item_ghost_point() -> Vector2:return item_hold.point - Vector2(0, 50)
## The unit card nearest the point, counting a margin of DROP_MARGIN round each card (and the
## roster), so a drop just off a card still lands on it.
const DROP_MARGIN: float = 36
func _unit_under(at: Vector2) -> ArenaCard:
 if not roster.get_parent().get_global_rect().grow(DROP_MARGIN).has_point(at):return null
 var best: ArenaCard = null;var best_d: float = INF
 for card in roster.get_children():
  if not (card is ArenaCard and card.is_visible_in_tree()):continue
  var rect: Rect2 = card.get_global_rect()
  # Cards scrolled out of the roster's view do not count.
  if not rect.grow(DROP_MARGIN).has_point(at) or not roster.get_parent().get_global_rect().intersects(rect):continue
  var d: float = (at - at.clamp(rect.position, rect.end)).length()
  if d < best_d:best_d = d;best = card
 return best
## Equips (or uses) the held item on that unit; false when it was refused.
func _drop_item(card: ArenaCard) -> bool:
 var result: Dictionary = controller.content_action(&"equip", {"item_id": item_hold.item, "member_id": String(card.name)})
 status.text = "장비 적용" if result.ok else "장비 적용 불가 · " + {&"slots_full": "장비 칸 가득 참", &"ancient_limit": "고대 한도", &"no_equipment": "장착한 장비 없음"}.get(result.code, String(result.code))
 if result.ok:_landed_fx(String(card.name))
 selected_member_id = String(card.name);modified.emit();call_deferred("render")
 return result.ok
## The 강화 page's card frames; tighter inside a room's tab so the page fits without scrolling.
func _upgrade_frame_style(embedded: bool) -> StyleBox:
 var style: StyleBox=ArenaUI.frame(ArenaUI.card_style())
 if embedded:
  for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:style.set_content_margin(side,minf(style.get_content_margin(side),8))
 return style
func clear(node: Node) -> void:
 for child in node.get_children():node.remove_child(child);child.queue_free()
func render() -> void:
 var guild: GuildManager=controller.guild
 if guild.get_member(selected_member_id)==null:selected_member_id=guild.all_members()[0].member_id if not guild.all_members().is_empty() else ""
 for key in tabs:tabs[key].button_pressed=key==active_tab
 var main_list: bool=active_tab=="guild"
 roster_scroll.custom_minimum_size.y=220 if main_list else 103
 roster_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED if main_list else ScrollContainer.SCROLL_MODE_AUTO
 roster.size_flags_horizontal=Control.SIZE_EXPAND_FILL if main_list else Control.SIZE_SHRINK_BEGIN
 roster_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL if main_list else Control.SIZE_FILL
 roster_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO if main_list else ScrollContainer.SCROLL_MODE_DISABLED
 var upgrading: bool=active_tab=="upgrade"
 # 강화 is one page: the unit's upgrade card, then guild growth in the space below it.
 details.visible=false;upgrade_frame.visible=upgrading;growth_frame.visible=upgrading;inventory_heading.visible=active_tab=="inventory"
 upgrade_switch.visible=false;roster_scroll.visible=true
 for key in upgrade_views:upgrade_views[key].button_pressed=key==upgrade_view
 inventory_scroll.visible=active_tab=="inventory";status.visible=not status.text.is_empty()
 if active_tab=="inventory":inventory_scroll.custom_minimum_size.y=0
 # Cards are reused across renders: re-adding them reshapes every Korean label, which is what
 # made each tap (select, tab, upgrade) stall on phones.
 var members: Array=guild.all_members()
 if roster.get_children().map(func(c):return String(c.name))!=members.map(func(m):return m.member_id):
  clear(roster)
  for member in members:
   var card:=ArenaCard.new();card.name=member.member_id;card.toggle_mode=true;ArenaUI.bind(card,_select.bind(member.member_id));roster.add_child(card)
 for member in members:
  var data: UnitData=guild.definition(member.unit_type_id);var stats: UnitCombatStats=guild.member_stats(member)
  var button: ArenaCard=roster.get_node(NodePath(member.member_id))
  # Assigned once: an unchanged label is not reshaped.
  button.text="%s %s%s\nLv.%d · %s\n❤️ %d/%d\n%s"%[data.emoji,data.display_name,"⭐".repeat(member.stars),member.level,ArenaUI.member_label(member.member_id),ceili(member.current_hp),int(stats.max_hp),"사망 · 배치 불가" if not member.is_alive() else ArenaUI.stance(member.stance)]
  button.card_type="member";button.type_id=member.unit_type_id;button.title=data.display_name;button.subtitle="%s · Lv. %d"%[ArenaUI.member_label(member.member_id),member.level];button.hp=member.current_hp;button.hp_max=stats.max_hp;button.stars=member.stars;button.dead=not member.is_alive()
  button.show_member(guild,member,stats.max_hp);button.strip_style=not main_list
  button.status_text=ArenaUI.stance(member.stance)+" · 장비 %d/%d"%[button.equipment_kinds.size(),GuildMemberCombatStats.equipment_limit(member)]
  button.card_type="member" if active_tab=="guild" else "mini_member"
  button.custom_minimum_size=Vector2(0 if main_list else 70,152 if main_list else 98);button.size_flags_horizontal=Control.SIZE_EXPAND_FILL if main_list else Control.SIZE_FILL;button.set_pressed_no_signal(member.member_id==selected_member_id);button.queue_redraw()
 var selected: GuildMemberState=guild.get_member(selected_member_id)
 if selected==null:return
 var stats: UnitCombatStats=guild.member_stats(selected);var items: Array[ItemInstance]=controller.content.inventory.equipped(selected_member_id)
 details.text="%s%s · Lv.%d · %s 피해\nHP %d/%d · 장비 %d/%d\n공격력 %d%% · 물리 %s · 마법 %s · 방어 %s · 이동 %s\n%s"%[guild.definition(selected.unit_type_id).display_name,"★".repeat(selected.stars),selected.level,CharacterCatalog.damage_label(selected.unit_type_id),ceili(selected.current_hp),int(stats.max_hp),items.size(),GuildMemberCombatStats.equipment_limit(selected),roundi(stats.attack*100),ArenaUI.number(stats.physical_damage),ArenaUI.number(stats.magic_damage),ArenaUI.number(stats.defense+stats.armor),ArenaUI.number(stats.speed)," / ".join(items.map(func(i):return ItemCatalog.get_item(i.kind).display_name))]
 if active_tab=="upgrade" and not GrowthRules.at_cap(selected):
  var preview: GuildMemberState=GuildMemberState.new();preview.unit_type_id=selected.unit_type_id;preview.level=selected.level+1;preview.stars=selected.stars;preview.member_id=selected.member_id;preview.fang_kills=selected.fang_kills;preview.potions=selected.potions.duplicate()
  var next: UnitCombatStats=GuildMemberCombatStats.assemble(guild.definition(selected.unit_type_id),preview,controller.content.inventory)
  details.text+="\n다음 강화 · Lv. %d → %d\nHP %s → %s · 물리 %s → %s · 마법 %s → %s\n방어 %s → %s · 이동 %s → %s"%[selected.level,selected.level+1,ArenaUI.number(stats.max_hp),ArenaUI.number(next.max_hp),ArenaUI.number(stats.physical_damage),ArenaUI.number(next.physical_damage),ArenaUI.number(stats.magic_damage),ArenaUI.number(next.magic_damage),ArenaUI.number(stats.defense),ArenaUI.number(next.defense),ArenaUI.number(stats.speed),ArenaUI.number(next.speed)]
 inventory_name.text="%s · %d/%d"%[guild.definition(selected.unit_type_id).display_name,items.size(),GuildMemberCombatStats.equipment_limit(selected)]
 var owned_cards: Array=guild.state.strategy_cards.filter(func(c):return not c.consumed)
 inventory_count.text="장비 %d · 소모품 %d · 장착 %d · 전략카드 %d"%[controller.content.inventory.available().filter(func(i):return not ItemCatalog.get_item(i.kind).consumable).size(),controller.content.inventory.available().filter(func(i):return ItemCatalog.get_item(i.kind).consumable).size(),guild.state.inventory.filter(func(i):return not i.consumed and not i.equipped_to_member_id.is_empty()).size(),owned_cards.size()]
 upgrade_summary.member_name=guild.definition(selected.unit_type_id).display_name;upgrade_summary.type_id=selected.unit_type_id;upgrade_summary.level=selected.level;upgrade_summary.hp=selected.current_hp;upgrade_summary.max_hp=stats.max_hp
 upgrade_summary.exp_progress=GrowthRules.exp_progress(selected.total_exp);upgrade_summary.exp_needed=GrowthRules.exp_to_next(selected.level);upgrade_summary.total_exp=selected.total_exp;upgrade_summary.slot_gain=GuildMemberCombatStats.level_slots(selected.level+1)-GuildMemberCombatStats.level_slots(selected.level);upgrade_summary.next_slot_level=GuildMemberCombatStats.next_slot_level(selected.level);upgrade_summary.queue_redraw()
 var pack: int=GrowthRules.pack_cost(selected.level);var level_cost: int=GrowthRules.packs_to_level(selected.total_exp)*pack
 var capped: bool=GrowthRules.at_cap(selected)
 upgrade_button.text="최대 레벨" if capped else "EXP +%d · %dG"%[GrowthRules.EXP_PACK,pack];upgrade_button.disabled=capped or guild.state.gold<pack or not controller.content.can_manage()
 level_up_button.text="★1 승급 시 해제" if capped else "레벨업 · %dG"%level_cost;level_up_button.disabled=capped or guild.state.gold<level_cost or not controller.content.can_manage()
 var can_promote: bool=guild.living_members().any(controller.content.promotion_eligible)
 promote_button.disabled=not controller.content.can_manage() or not can_promote
 var sortie_cost: int=GrowthRules.sortie_cost(guild.state);var limit: int=GrowthRules.sortie_limit(guild.state)
 sortie_caption.text="최대 출정 %d명 (최대치)"%limit if sortie_cost<0 else "출정 %d명 → %d명"%[limit,limit+1]
 sortie_button.disabled=sortie_cost<0 or guild.state.gold<sortie_cost or not controller.content.can_manage();_price(sortie_button,sortie_cost)
 var roster_cost: int=GrowthRules.roster_cost(guild.state);var roster_limit: int=GrowthRules.roster_limit(guild.state)
 roster_caption.text="인원 %d/%d (최대치)"%[members.size(),roster_limit] if roster_cost<0 else "인원 %d/%d · 한도 %d → %d명"%[members.size(),roster_limit,roster_limit,roster_limit+GrowthRules.ROSTER_STEP]
 roster_button.disabled=roster_cost<0 or guild.state.gold<roster_cost or not controller.content.can_manage();_price(roster_button,roster_cost)
 _render_odds()
 # Slots in reading order: spare equipment, consumables, equipped gear, ready cards, waiting cards.
 var spare: Array=controller.content.inventory.available().filter(func(i):return not ItemCatalog.get_item(i.kind).consumable)
 var consumables: Array=controller.content.inventory.available().filter(func(i):return ItemCatalog.get_item(i.kind).consumable)
 var worn: Array=guild.state.inventory.filter(func(i):return not i.consumed and not i.equipped_to_member_id.is_empty())
 var cards: Array=guild.state.strategy_cards.filter(func(c):return not c.consumed)
 var ready: Array=cards.filter(func(c):return StrategyCardExecutor.availability(c))
 var waiting: Array=cards.filter(func(c):return not StrategyCardExecutor.availability(c))
 # Slots are kept per item/card and only created for new ones: adding a slot reshapes its label.
 var pool: Dictionary={}
 for child in inventory_grid.get_children():pool[String(child.name)]=child
 var order: Array[Control]=[]
 for group in [[spare,"equipment"],[consumables,"consumable"],[worn,"equipped"]]:
  for instance in group[0]:
   var key: String="item_%d"%instance.item_id;var button: ArenaCard=pool.get(key);pool.erase(key)
   if button==null:button=ArenaCard.new();button.name=key;ArenaUI.bind(button,_inspect.bind(instance.item_id))
   var data: ItemData=ItemCatalog.of(instance);button.kind=String(instance.kind);button.title=data.display_name;button.description=data.description;button.text="%s %s · 설명 / %s"%[data.emoji,data.display_name,"사용" if data.consumable else "장착"]
   button.status_text="아이템";button.card_type="slot";button.slot_kind=group[1];button.rarity=ItemCatalog.instance_color(instance) if not data.consumable else PackRules.color(instance.kind) if PackRules.is_pack(instance.kind) else Color(0,0,0,0);button.custom_minimum_size=Vector2(60,72);button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;button.tooltip_text=data.description;button.item_grade=data.grade if not data.consumable else &""
   if group[1]=="equipped":
    var owner: GuildMemberState=guild.get_member(instance.equipped_to_member_id)
    button.owner_type=owner.unit_type_id if owner!=null else -1;button.price=ArenaUI.member_label(instance.equipped_to_member_id)+" 장착" if owner!=null else "장착 중"
   else:button.price="소모" if data.consumable else "장비"
   if group[1]=="equipment":TutorialTargets.add("inventory_item:%s"%instance.kind,button)
   button.queue_redraw();order.append(button)
 for card in ready+waiting:
  var data: StrategyCardData=StrategyCardCatalog.get_card(card.kind);var on_hold: bool=card in waiting
  var key: String="card_%d_%s"%[card.card_id,on_hold];var button: ArenaCard=pool.get(key);pool.erase(key)
  if button==null:button=ArenaCard.new();button.name=key;ArenaUI.bind(button,_inspect_card.bind(data,on_hold,card.wins_left))
  button.kind=String(card.kind);button.title=data.display_name;button.description=data.description;button.text="🃏 %s · 전략카드"%data.display_name;button.status_text="전략"
  button.price="%d승 후"%card.wins_left if on_hold else data.kind_text();button.card_wins=card.wins_left
  button.card_type="slot";button.slot_kind="cooldown" if on_hold else "strategy";button.custom_minimum_size=Vector2(60,72);button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;button.tooltip_text=data.description
  button.queue_redraw();order.append(button)
 # Empty slots fill only the rows that fit, so the grid scrolls only when items need it.
 var rows: int=maxi(1,int((inventory_scroll.size.y+6)/70)) if inventory_scroll.size.y>40 else 4
 for i in range(maxi(0,maxi(rows*inventory_grid.columns,ceili(order.size()/float(inventory_grid.columns))*inventory_grid.columns)-order.size())):
  var key: String="empty_%d"%i;var empty: Control=pool.get(key);pool.erase(key)
  if empty==null:empty=PanelContainer.new();empty.name=key;empty.custom_minimum_size=Vector2(60,72);empty.size_flags_horizontal=Control.SIZE_EXPAND_FILL;empty.mouse_filter=Control.MOUSE_FILTER_IGNORE;empty.add_theme_stylebox_override("panel",ArenaUI.box(Color("0b0f1a"),Color("1b2236")))
  order.append(empty)
 for node in pool.values():inventory_grid.remove_child(node);node.queue_free()
 for i in range(order.size()):
  if order[i].get_parent()==null:inventory_grid.add_child(order[i])
  inventory_grid.move_child(order[i],i)
func _select(id: String) -> void:
 # Tapping the unit that is already selected opens its description sheet.
 var member: GuildMemberState=controller.guild.get_member(id)
 if id==selected_member_id and member!=null:UnitInfoSheet.open(self,member.unit_type_id,controller.guild.member_stats(member),member,null,controller.guild);call_deferred("render");return
 selected_member_id=id;call_deferred("render")
func _upgrade() -> void:
 get_tree().root.set_meta("action_point",ArenaUI.control_center(upgrade_button))
 var before: int=_level_of(selected_member_id)
 var result: Dictionary=controller.content_action(&"upgrade",{"member_id":selected_member_id});status.text="" if result.ok else "강화 불가 · "+String(result.code)
 _level_fx(selected_member_id,before);modified.emit();call_deferred("render")
func _level_up() -> void:
 get_tree().root.set_meta("action_point",ArenaUI.control_center(level_up_button))
 var before: int=_level_of(selected_member_id)
 var result: Dictionary=controller.content_action(&"level_up",{"member_id":selected_member_id});status.text="" if result.ok else "레벨업 불가 · "+String(result.code)
 _level_fx(selected_member_id,before);modified.emit();call_deferred("render")
func _level_of(id: String) -> int:
 var member: GuildMemberState=controller.guild.get_member(id);return member.level if member!=null else 0
## A unit that went up a level: its card glows gold and light rises through it.
func _level_fx(id: String,before: int) -> void:
 var card: Control=roster.get_node_or_null(id)
 if card!=null and _level_of(id)>before:UiBurst.on(card,Vector2.ZERO,"level")
## Something landed on a unit (an item): a burst on its card.
func _landed_fx(id: String) -> void:
 var card: Control=roster.get_node_or_null(id)
 if card!=null:UiBurst.on(card,card.size*.5,"place")
## One growth row: icon, name and caption on the left, the action button on the right; returns
## [button, caption].
## A growth button: its price as a chip, or 최대 once maxed.
## 모집 강화: level (Lv.1 = odds_level 0), the two rarest grades now and next, and the gauge.
func _render_odds() -> void:
 var state: RunState=controller.guild.state;var cost: int=GrowthRules.odds_cost(state);var now: Dictionary=GrowthRules.recruit_odds(state);var level: int=state.odds_level+1
 odds_caption.text="Lv.%d (최대) · 영웅 %d%% · 전설 %d%%"%[level,now[4],now[5]] if cost<0 else "Lv.%d → %d · 영웅 %d→%d%% · 전설 %d→%d%%"%[level,level+1,now[4],GrowthRules.RECRUIT_ODDS[level][4],now[5],GrowthRules.RECRUIT_ODDS[level][5]]
 odds_gauge.max_value=maxi(cost,1);odds_gauge.value=odds_gauge.max_value if cost<0 else state.odds_progress
 (odds_gauge.get_node("Text") as Label).text="최대" if cost<0 else "%d / %d"%[state.odds_progress,cost];_fit_line(odds_caption)
 var was: bool=odds_button.disabled
 odds_button.disabled=cost<0 or state.gold<GrowthRules.ODDS_STEP or not controller.content.can_manage()
 if cost<0 or not odds_button.has_node("PriceRow") or was!=odds_button.disabled:_price(odds_button,-1 if cost<0 else GrowthRules.ODDS_STEP)
func _fit_line(label: Label) -> void:
 if label.size.x<=0:return
 var font: Font=label.get_theme_font("font");var fs: int=11
 while fs>8 and font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>label.size.x:fs-=1
 label.add_theme_font_size_override("font_size",fs)
func _price(button: Button,cost: int) -> void:
 var old: Node=button.get_node_or_null("PriceRow")
 if old!=null:button.remove_child(old);old.queue_free()
 if cost<0:button.text="최대";ArenaUI.secondary(button);return
 ArenaUI.price_button(button,"","gold",cost,14);button.custom_minimum_size=Vector2(80,34);button.reset_size()
func _growth_row(column: VBoxContainer,icon: String,label: String,callback: Callable) -> Array:
 var row:=HBoxContainer.new();row.add_theme_constant_override("separation",10);column.add_child(row)
 var badge:=TextureRect.new();badge.texture=ArenaIcon.texture(icon);badge.custom_minimum_size=Vector2(24,24);badge.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;badge.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;badge.size_flags_vertical=Control.SIZE_SHRINK_CENTER;row.add_child(badge)
 var text:=VBoxContainer.new();text.add_theme_constant_override("separation",1);text.size_flags_horizontal=Control.SIZE_EXPAND_FILL;text.alignment=BoxContainer.ALIGNMENT_CENTER;row.add_child(text)
 var title:=Label.new();title.text=label;title.add_theme_font_override("font",ArenaUI.heading_font());title.add_theme_font_size_override("font_size",13);text.add_child(title);ArenaUI.line_band_behind(title)
 var caption:=Label.new();caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;caption.add_theme_font_size_override("font_size",11);caption.add_theme_color_override("font_color",ArenaUI.MUTED);text.add_child(caption)
 var button:=Button.new();button.size_flags_vertical=Control.SIZE_SHRINK_CENTER;ArenaUI.bind(button,callback);button.custom_minimum_size=Vector2(80,34);row.add_child(button)
 return [button,caption,badge]
## The growth rows' icons (a buy makes its icon pulse).
var growth_badges: Dictionary={}
func _expand(action: StringName) -> void:
 var button: Button={&"sortie_upgrade":sortie_button,&"roster_upgrade":roster_button,&"odds_upgrade":odds_button}[action]
 get_tree().root.set_meta("action_point",ArenaUI.control_center(button))
 var state: RunState=controller.guild.state;var before: Array=[GrowthRules.sortie_limit(state),GrowthRules.roster_limit(state),state.odds_level+1]
 var result: Dictionary=controller.content_action(action);status.text="" if result.ok else "길드 확장 불가 · "+String(result.code)
 if result.ok:
  _pulse(growth_badges.get(action))
  # A new level: the level-up show (a hold on 모집 강화 stops there).
  if action==&"sortie_upgrade":GrowthLevelUp.open(get_tree(),"sortie","출정 가능 수","출정 %d명 → %d명"%[before[0],GrowthRules.sortie_limit(state)])
  elif action==&"roster_upgrade":GrowthLevelUp.open(get_tree(),"roster","길드 인원 한도","한도 %d명 → %d명"%[before[1],GrowthRules.roster_limit(state)])
  elif result.get("outcome",{}).get("leveled",false):
   odds_hold=-1.0;var odds: Dictionary=GrowthRules.recruit_odds(state)
   GrowthLevelUp.open(get_tree(),"recruit_odds","모집 강화","Lv.%d → Lv.%d · 영웅 %d%% · 전설 %d%%"%[before[2],state.odds_level+1,odds[4],odds[5]])
 modified.emit();call_deferred("render")
## A growth icon swells, glows and settles (a buy went through).
func _pulse(badge) -> void:
 if not badge is Control or not UiMotion.enabled:return
 badge.pivot_offset=badge.size*.5;badge.z_index=2
 var tw: Tween=badge.create_tween();tw.tween_property(badge,"scale",Vector2.ONE*1.55,.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
 tw.parallel().tween_property(badge,"modulate",Color(1.6,1.5,1.1),.09)
 tw.tween_property(badge,"scale",Vector2.ONE,.32).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
 tw.parallel().tween_property(badge,"modulate",Color.WHITE,.32)
 UiBurst.on(badge,badge.size*.5,"place",ArenaUI.GOLD)
## A tap buys once; a hold buys every ODDS_HOLD_STEP after ODDS_HOLD_DELAY (the release then buys nothing more).
func _odds_tap() -> void:
 if not odds_repeated:_expand(&"odds_upgrade")
 odds_repeated=false
func _hold_odds(dt: float) -> void:
 if odds_hold<0:return
 if odds_button.disabled or not odds_button.is_visible_in_tree():odds_hold=-1.0;return
 var before: float=odds_hold;odds_hold+=dt
 if odds_hold<ODDS_HOLD_DELAY:return
 var steps: int=int((odds_hold-ODDS_HOLD_DELAY)/ODDS_HOLD_STEP)-(int((before-ODDS_HOLD_DELAY)/ODDS_HOLD_STEP) if before>=ODDS_HOLD_DELAY else -1)
 for i in range(steps):
  if odds_button.disabled:break
  odds_repeated=true;_expand(&"odds_upgrade");_render_odds()
func _open_promotion() -> void:promotion_dialog.open(selected_member_id)
## An item opens as the item card; under it one button for the unit selected now: 장착 or 사용
## (disabled with the reason when it cannot: slots full, a second 고대, already worn).
func _inspect(id: int) -> void:
 var item: ItemInstance=controller.content.inventory.get_item(id);var data: ItemData=ItemCatalog.of(item)
 TutorialEvents.emit("item_info_opened",{"item_id":String(item.kind)})
 var color: Color=Color(0,0,0,0) if data.consumable else ItemCatalog.instance_color(item)
 if not item.equipped_to_member_id.is_empty():
  pending_item_id=0
  var owner: GuildMemberState=controller.guild.get_member(item.equipped_to_member_id)
  card_detail.open_item(id,item.kind,data,color,"장착 중",false,0,owner.unit_type_id if owner!=null else -1);return
 # 꾸러미: used from the bag (no unit needed).
 if PackRules.is_pack(item.kind):
  pending_item_id=id;card_detail.open_item(id,item.kind,data,PackRules.color(item.kind),"사용하기",controller.content.can_manage());return
 pending_item_id=id;pending_member_id=selected_member_id
 var member: GuildMemberState=controller.guild.get_member(selected_member_id)
 if member==null:card_detail.open_item(id,item.kind,data,color);return
 var used: int=controller.content.inventory.equipped(selected_member_id).size();var limit: int=GuildMemberCombatStats.equipment_limit(member)
 # 고대: one per unit.
 var ancient_full: bool=data.grade==&"ancient" and controller.content.inventory.equipped(selected_member_id).filter(func(g):return ItemCatalog.grade_of(g.kind)==&"ancient").size()>=GuildMemberCombatStats.ancient_limit(member)
 var full: bool=not data.consumable and used>=limit
 var label: String="장비 칸 가득 참" if full else "고대는 %d개까지"%GuildMemberCombatStats.ancient_limit(member) if ancient_full else "사용" if data.consumable else "장착"
 card_detail.open_item(id,item.kind,data,color,label,controller.content.can_manage() and not full and not ancient_full,0,member.unit_type_id)
## A strategy card opens as the large card (no button: cards are chosen before a battle).
func _inspect_card(data: StrategyCardData,on_hold: bool=false,wins_left: int=0) -> void:
 pending_item_id=0
 card_detail.open(0,data.kind,"",true,wins_left if on_hold else 0)
func _confirm_item() -> void:
 if pending_item_id==0:return
 var pack: ItemInstance=controller.content.inventory.get_item(pending_item_id)
 if pack!=null and PackRules.is_pack(pack.kind):
  var opened: Dictionary=controller.content_action(&"open_pack",{"item_id":pending_item_id});pending_item_id=0
  if not opened.ok:ArenaToast.show_text(get_tree(),"길드 인원이 가득 찼습니다" if opened.code==&"guild_full" else "지금은 사용할 수 없습니다");return
  PackOpening.open(self,controller,opened.outcome.item_id).finished.connect(func(_outcome):modified.emit();render())
  return
 var result: Dictionary=controller.content_action(&"equip",{"item_id":pending_item_id,"member_id":pending_member_id});status.text="장비 적용" if result.ok else "장비 적용 불가 · "+String(result.code)
 if result.ok:_landed_fx(pending_member_id)
 pending_item_id=0;modified.emit();call_deferred("render")
