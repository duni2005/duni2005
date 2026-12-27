class_name CustomBattleScreen
extends Control
## Custom battle (web "커스텀 전투"): free placement of any character for up to four teams or
## free-for-all, per-unit stance and items, then a full battle where every unit can use
## transcendence. No run, gold or save is touched.
signal closed
var setup := CustomBattleSetup.new()
var battle: BattleManager
var board: CustomBattleBoard
var selected_type: int = -1
var selected_team: int = CustomBattleSetup.SOLO
var erasing: bool = false
var trans_press: Dictionary = {}
var watch_paused: bool = false
var unit_id: int = -1
var unit_tab: String = "stance"
var item_choice: StringName = &""
## Grade tab of the unit item picker.
var item_grade_tab: StringName = &"common"
var title_label: Label
var cost_row: HBoxContainer
var setup_controls: VBoxContainer
var team_buttons: Dictionary = {}
var synergy_row: HFlowContainer
var eraser_button: Button
var clear_button: Button
var library_row: HBoxContainer
## The library's cards (two to a column, 전설 first).
var library_cards: Array[ArenaCard] = []
var summary: Label
var validation: Label
var start_button: Button
## 사각 정원 size: tap to cycle 소 → 중 → 대.
var map_button: Button
var battle_header: HBoxContainer
var setup_header: HBoxContainer
var status_line: BattleStatusLine
var trans_scroll: ScrollContainer
var trans_row: HBoxContainer
var battle_toolbar: HBoxContainer
var pause_button: Button
var speed_buttons: Dictionary = {}
var winner_panel: PanelContainer
var winner_title: Label
var winner_detail: Label
var unit_dialog: AcceptDialog
var unit_body: VBoxContainer
var info_dialog: AcceptDialog
var info_label: Label
var records_dialog: AcceptDialog
var records_label: Label
## 터닝포인트 (by hand): every active card, no time limit, any unit as the target.
var turning_button: Button
var endgame_button: Button
var turning_panel: TurningPointPanel

const LIBRARY_CARD := Vector2(66,80)
func _ready() -> void:
	ArenaUI.install(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin:=MarginContainer.new();margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(margin);ArenaUI.safe_margin(margin)
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",8);margin.add_child(column)
	# Setup header: title, settings summary, back to the main menu.
	setup_header=HBoxContainer.new();setup_header.custom_minimum_size.y=44;column.add_child(setup_header)
	title_label=Label.new();title_label.text="커스텀 전투";title_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;title_label.add_theme_font_override("font",ArenaUI.heading_font());title_label.add_theme_font_size_override("font_size",20);title_label.add_theme_color_override("font_color",ArenaUI.GOLD);setup_header.add_child(title_label);TitleFx.attach(title_label,TypeArt.word(&"custom")).play()
	var info:=_button(setup_header,"ⓘ 맵 · 모드",_show_settings);ArenaUI.quiet(info)
	trial_button=_button(setup_header,"시련",_show_trials);ArenaUI.quiet(trial_button)
	var home:=_button(setup_header,"메인으로",func():closed.emit());ArenaUI.quiet(home);ArenaUI.on_back(home)
	# Battle header: back to setup, mode label, records.
	battle_header=HBoxContainer.new();battle_header.custom_minimum_size.y=44;column.add_child(battle_header);battle_header.hide()
	var back:=_button(battle_header,"← 전투 설정",return_setup);ArenaUI.quiet(back)
	var mode:=Label.new();mode.text="커스텀 전투";mode.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;mode.size_flags_horizontal=Control.SIZE_EXPAND_FILL;mode.add_theme_font_override("font",ArenaUI.heading_font());battle_header.add_child(mode)
	var records:=_button(battle_header,"참가자 · 기록",_show_records);ArenaUI.quiet(records)
	# Team spending (temporary card costs, unlimited funds).
	cost_row=HBoxContainer.new();cost_row.add_theme_constant_override("separation",4);column.add_child(cost_row)
	# Each team's active 시너지 (its own placed units), next to the costs.
	synergy_row=HFlowContainer.new();synergy_row.name="Synergies";synergy_row.add_theme_constant_override("h_separation",8);synergy_row.add_theme_constant_override("v_separation",2);column.add_child(synergy_row)
	status_line=BattleStatusLine.new();column.add_child(status_line);status_line.hide()
	board=CustomBattleBoard.new();board.setup=setup;board.size_flags_vertical=Control.SIZE_EXPAND_FILL;board.custom_minimum_size=Vector2(0,260);column.add_child(board)
	board.unit_info_requested.connect(func(unit_type,_member,_stats,subject):UnitInfoSheet.open(self,unit_type,subject.combat_stats if subject is BattleUnit else null,null,subject))
	var field:=ArenaFieldBackdrop.new();field.board=board;add_child(field)
	board.empty_tapped.connect(_place);board.unit_tapped.connect(_unit_tapped);board.unit_moved.connect(_move)
	turning_panel=TurningPointPanel.new();turning_panel.name="TurningPointPanel";turning_panel.board=board;turning_panel.size_flags_vertical=Control.SIZE_FILL;column.add_child(turning_panel)
	board.battle_unit_selected.connect(func(actor_id):
		if is_instance_valid(battle) and battle.turning!=null and battle.turning.is_paused():turning_panel.select_actor(actor_id))
	# Setup controls: teams, tools, character library, footer.
	setup_controls=VBoxContainer.new();setup_controls.add_theme_constant_override("separation",8);column.add_child(setup_controls)
	var tools:=HBoxContainer.new();tools.add_theme_constant_override("separation",4);setup_controls.add_child(tools)
	for i in range(CustomBattleSetup.TEAM_ORDER.size()):
		var team: int=CustomBattleSetup.TEAM_ORDER[i]
		# Narrow phones drop the number so the five team names fit.
		var b:=_button(tools,CustomBattleSetup.TEAM_NAMES[team] if get_viewport_rect().size.x<440 else "%d %s"%[i+1,CustomBattleSetup.TEAM_NAMES[team]],_select_team.bind(team));b.toggle_mode=true;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.add_theme_font_size_override("font_size",12);b.clip_text=true;b.custom_minimum_size.x=36;_team_style(b,team);team_buttons[team]=b
	eraser_button=_button(tools,"",_toggle_eraser);eraser_button.toggle_mode=true;eraser_button.tooltip_text="지우개 · 유닛을 눌러 삭제";eraser_button.custom_minimum_size.x=44;ArenaUI.with_icon(eraser_button,"eraser",18);ArenaUI.quiet(eraser_button)
	clear_button=_button(tools,"",_clear);clear_button.tooltip_text="전체 삭제";clear_button.custom_minimum_size.x=44;ArenaUI.with_icon(clear_button,"clear_all",18);ArenaUI.quiet(clear_button)
	# The character library: two rows, by grade (전설 first), scrolled sideways.
	var library:=ScrollContainer.new();library.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;library.custom_minimum_size.y=LIBRARY_CARD.y*2+6;setup_controls.add_child(library)
	library_row=HBoxContainer.new();library_row.add_theme_constant_override("separation",6);library.add_child(library_row)
	var catalog: Dictionary=CharacterCatalog.all()
	var types: Array=UnitRarity.sorted(range(catalog.size()),true)
	var column_box: VBoxContainer
	for type in types:
		var data: UnitData=catalog[type]
		if library_cards.size()%2==0:column_box=VBoxContainer.new();column_box.add_theme_constant_override("separation",6);library_row.add_child(column_box)
		var card:=ArenaCard.new();card.card_type="library";card.type_id=type;card.title=data.display_name;card.price=str(int(data.base_gold_cost));card.text="%s 선택 · %d G"%[data.display_name,int(data.base_gold_cost)];card.custom_minimum_size=LIBRARY_CARD;card.toggle_mode=true;card.name="type_%d"%type
		ArenaUI.bind(card,_select_type.bind(type));column_box.add_child(card);library_cards.append(card)
	var footer:=HBoxContainer.new();setup_controls.add_child(footer)
	var texts:=VBoxContainer.new();texts.size_flags_horizontal=Control.SIZE_EXPAND_FILL;texts.add_theme_constant_override("separation",0);footer.add_child(texts)
	summary=Label.new();summary.add_theme_font_size_override("font_size",13);texts.add_child(summary)
	validation=Label.new();validation.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;validation.add_theme_font_size_override("font_size",11);validation.add_theme_color_override("font_color",ArenaUI.MUTED);texts.add_child(validation)
	map_button=_button(footer,"",_cycle_map);map_button.custom_minimum_size=Vector2(64,52);map_button.add_theme_font_size_override("font_size",13);ArenaUI.quiet(map_button)
	start_button=_button(footer,"전투 시작",start_battle);start_button.custom_minimum_size=Vector2(124,52);ArenaUI.primary(start_button);ArenaUI.with_icon(start_button,"play",12,true)
	# Battle controls: transcendence for every unit, pause / speed / rematch.
	trans_scroll=ScrollContainer.new();trans_scroll.set_meta("hold_drag",true);trans_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;trans_scroll.custom_minimum_size.y=60;column.add_child(trans_scroll);trans_scroll.hide()
	trans_row=HBoxContainer.new();trans_row.add_theme_constant_override("separation",6);trans_scroll.add_child(trans_row)
	battle_toolbar=HBoxContainer.new();column.add_child(battle_toolbar);battle_toolbar.hide()
	var kill_feed:=KillFeed.new();kill_feed.board=board;kill_feed.status=status_line;add_child(kill_feed)
	pause_button=_button(battle_toolbar,"Ⅱ",_toggle_pause);pause_button.custom_minimum_size=Vector2(ArenaUI.TOUCH,ArenaUI.TOUCH);pause_button.add_theme_font_size_override("font_size",18);ArenaUI.quiet(pause_button)
	var lead:=Control.new();lead.size_flags_horizontal=Control.SIZE_EXPAND_FILL;battle_toolbar.add_child(lead)
	var speeds:=HBoxContainer.new();speeds.add_theme_constant_override("separation",4);battle_toolbar.add_child(speeds)
	for speed in [1,2,4]:
		var s:=_button(speeds,"%d×"%speed,_set_speed.bind(speed));s.toggle_mode=true;s.custom_minimum_size=Vector2(40,ArenaUI.TOUCH);s.add_theme_font_size_override("font_size",14);ArenaUI.tab(s);speed_buttons[speed]=s
	var trail:=Control.new();trail.size_flags_horizontal=Control.SIZE_EXPAND_FILL;battle_toolbar.add_child(trail)
	var rematch:=_button(battle_toolbar,"다시 전투",start_battle);ArenaUI.with_icon(rematch,"redo",14);rematch.custom_minimum_size.x=104;rematch.add_theme_font_size_override("font_size",11);ArenaUI.quiet(rematch)
	_build_winner();_build_dialogs()
	var overlay:=TranscendenceOverlay.new();overlay.screen=self;add_child(overlay)
	refresh()

func _button(parent: Node,text: String,callback: Callable) -> Button:
	var b:=Button.new();b.text=text;b.custom_minimum_size.y=44;ArenaUI.bind(b,callback);parent.add_child(b);return b
func _team_style(b: Button,team: int) -> void:
	var color: Color=CustomBattleSetup.team_color(team)
	# Raised chips like every button; the selected team sinks in, filled with its colour.
	ArenaUI.style_button(b,Color("1a2338"))
	for state in ["pressed","hover_pressed"]:b.add_theme_stylebox_override(state,ArenaUI.raised(color.darkened(.45),state))
	for name in ["font_color","font_hover_color","font_focus_color"]:b.add_theme_color_override(name,Color(color,.85))
	for name in ["font_pressed_color","font_hover_pressed_color"]:b.add_theme_color_override(name,Color.WHITE)

func _build_winner() -> void:
	winner_panel=PanelContainer.new();winner_panel.z_index=25;add_child(winner_panel);winner_panel.hide()
	var style: StyleBoxFlat=ArenaUI.window_style(Color("a88a4a"),Color(ArenaUI.PANEL,.97));style.content_margin_left=24;style.content_margin_right=24;style.content_margin_top=18;style.content_margin_bottom=18;winner_panel.add_theme_stylebox_override("panel",style)
	var col:=VBoxContainer.new();col.add_theme_constant_override("separation",10);winner_panel.add_child(col)
	var kicker:=Label.new();kicker.text="BATTLE COMPLETE";kicker.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;kicker.add_theme_font_override("font",ArenaUI.numbers_font());kicker.add_theme_color_override("font_color",ArenaUI.ACCENT);col.add_child(kicker)
	winner_title=Label.new();winner_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;winner_title.add_theme_font_override("font",ArenaUI.heading_font());winner_title.add_theme_font_size_override("font_size",28);col.add_child(winner_title)
	winner_detail=Label.new();winner_detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;winner_detail.add_theme_color_override("font_color",ArenaUI.MUTED);col.add_child(winner_detail)
	var row:=HBoxContainer.new();row.alignment=BoxContainer.ALIGNMENT_CENTER;row.add_theme_constant_override("separation",10);col.add_child(row)
	var again:=_button(row,"다시 전투",start_battle);ArenaUI.with_icon(again,"redo",16);again.custom_minimum_size.x=130;ArenaUI.primary(again)
	var back:=_button(row,"전투 설정",return_setup);back.custom_minimum_size.x=110
	var numbers:=_button(row,"통계",_open_stats);numbers.custom_minimum_size.x=84;ArenaUI.quiet(numbers)
var trial_button: Button
var trial_dialog: AcceptDialog
var trial_grid: GridContainer
## 시련 picker: up to TrialCatalog.MAX_TRIALS, each trial once, the room limits kept.
func _show_trials() -> void:
	if trial_dialog==null:
		trial_dialog=AcceptDialog.new();add_child(trial_dialog);trial_dialog.min_size=Vector2i(300,0)
		var col:=VBoxContainer.new();trial_dialog.add_child(col);ArenaUI.dialog_header(trial_dialog,col,"시련 (최대 %d개)"%TrialCatalog.MAX_TRIALS);ArenaModalBackdrop.new().connect_window(trial_dialog,self)
		var note:=Label.new();note.text="카운터 최대 %d개 · 강인함과 해루석 보호막은 함께 켤 수 없습니다. 시련 피해는 %d층 기준입니다."%[TrialCatalog.MAX_COUNTERS,TrialCatalog.CUSTOM_FLOOR];note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;note.custom_minimum_size.x=280;note.add_theme_font_size_override("font_size",11);note.add_theme_color_override("font_color",ArenaUI.MUTED);col.add_child(note)
		trial_grid=GridContainer.new();trial_grid.columns=3;trial_grid.add_theme_constant_override("h_separation",4);trial_grid.add_theme_constant_override("v_separation",4);col.add_child(trial_grid)
	_render_trials();_popup(trial_dialog)
func _render_trials() -> void:
	for child in trial_grid.get_children():trial_grid.remove_child(child);child.queue_free()
	for kind in TrialCatalog.KINDS:
		for id in TrialCatalog.of_kind(kind):
			var on: bool=id in setup.trials
			var b:=Button.new();b.text=TrialCatalog.name_of(id);b.toggle_mode=true;b.set_pressed_no_signal(on);b.custom_minimum_size=Vector2(92,34);b.add_theme_font_size_override("font_size",11)
			b.add_theme_color_override("font_color",TrialCatalog.color_of(id));b.add_theme_color_override("font_pressed_color",Color.WHITE);b.tooltip_text=str(TrialCatalog.info(id).get("text",""))
			b.disabled=not on and not TrialCatalog.allowed(id,setup.trials)
			b.pressed.connect(func():
				if id in setup.trials:setup.trials.erase(id)
				elif TrialCatalog.allowed(id,setup.trials):setup.trials.append(id)
				_render_trials.call_deferred();_update_trial_button())
			trial_grid.add_child(b)
func _update_trial_button() -> void:
	if trial_button!=null:trial_button.text="시련" if setup.trials.is_empty() else "시련 %d"%setup.trials.size()
func _build_dialogs() -> void:
	unit_dialog=AcceptDialog.new();add_child(unit_dialog);unit_dialog.min_size=Vector2i(300,0)
	var col:=VBoxContainer.new();unit_dialog.add_child(col);ArenaUI.dialog_header(unit_dialog,col,"유닛 설정");ArenaModalBackdrop.new().connect_window(unit_dialog,self)
	unit_body=VBoxContainer.new();unit_body.add_theme_constant_override("separation",8);col.add_child(unit_body)
	info_dialog=AcceptDialog.new();add_child(info_dialog)
	var info_col:=VBoxContainer.new();info_dialog.add_child(info_col);ArenaUI.dialog_header(info_dialog,info_col,"캐릭터 정보");ArenaModalBackdrop.new().connect_window(info_dialog,self)
	info_label=Label.new();info_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;info_label.custom_minimum_size.x=280;info_col.add_child(info_label)
	records_dialog=AcceptDialog.new();add_child(records_dialog)
	var rec_col:=VBoxContainer.new();records_dialog.add_child(rec_col);ArenaUI.dialog_header(records_dialog,rec_col,"참가자 · 기록");ArenaModalBackdrop.new().connect_window(records_dialog,self)
	var scroll:=ScrollContainer.new();scroll.custom_minimum_size=Vector2(280,300);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;rec_col.add_child(scroll)
	records_label=Label.new();records_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;records_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(records_label)

func _popup(dialog: AcceptDialog) -> void:
	dialog.popup_centered(Vector2i(mini(380,int(get_viewport_rect().size.x)-24),0));call_deferred("_fit",dialog)
func _fit(dialog: AcceptDialog) -> void:
	# Wrapped text can over-grow a window on its first layout pass; shrink it to its content.
	await get_tree().process_frame
	if not dialog.visible:return
	# Back to the popup width (a tab with long lines may have widened it), never under the content.
	var width: int=maxi(ceili(dialog.get_contents_minimum_size().x),mini(380,int(get_viewport_rect().size.x)-24))
	dialog.size=Vector2i(width,0);await get_tree().process_frame
	dialog.size=Vector2i(width,ceili(dialog.get_contents_minimum_size().y));dialog.move_to_center()
# ---- Setup ----
func refresh() -> void:
	for child in cost_row.get_children():cost_row.remove_child(child);child.queue_free()
	for team in CustomBattleSetup.TEAM_ORDER:
		var chip:=Label.new();chip.text="%s %s G"%[CustomBattleSetup.TEAM_NAMES[team],ArenaUI.grouped(setup.team_spending(team))];chip.size_flags_horizontal=Control.SIZE_EXPAND_FILL;chip.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;chip.add_theme_font_size_override("font_size",11)
		chip.add_theme_color_override("font_color",CustomBattleSetup.team_color(team));cost_row.add_child(chip)
	var funds:=Label.new();funds.text="자금 ∞";funds.add_theme_font_size_override("font_size",11);funds.add_theme_color_override("font_color",ArenaUI.MUTED);cost_row.add_child(funds)
	_refresh_synergies()
	for team in team_buttons:team_buttons[team].set_pressed_no_signal(team==selected_team and not erasing)
	eraser_button.set_pressed_no_signal(erasing);clear_button.disabled=setup.entries.is_empty()
	for card in library_cards:card.set_pressed_no_signal(card.type_id==selected_type and not erasing);card.queue_redraw()
	summary.text="%d명 · %d개 진영"%[setup.entries.size(),setup.faction_count()]
	map_button.text="맵 %s"%["소","중","대"][setup.map];map_button.tooltip_text=ArenaMap.label(setup.map)
	if validation.get_meta("sticky",false):validation.set_meta("sticky",false)
	elif erasing:validation.text="지울 유닛을 누르세요."
	elif selected_type<0:validation.text="카드를 선택하고 맵에 배치하세요."
	else:validation.text="%s · %s 배치 · 다시 누르면 정보"%[CharacterCatalog.all()[selected_type].display_name,"개인" if selected_team<0 else CustomBattleSetup.TEAM_NAMES[selected_team]+" 팀"]
	board.queue_redraw()
## Per team (개인 units each stand alone): its name, then an emblem with the count for every
## synergy it has turned on; tapping one opens the synergy's sheet.
func _refresh_synergies() -> void:
	for child in synergy_row.get_children():synergy_row.remove_child(child);child.queue_free()
	for team in CustomBattleSetup.TEAM_ORDER:
		if team<0:continue
		var types: Array=setup.entries.filter(func(e):return int(e.team)==team).map(func(e):return int(e.type))
		var rows: Array=SynergyCatalog.summary(types).filter(func(r):return r.tier>0)
		if rows.is_empty():continue
		var group:=HBoxContainer.new();group.add_theme_constant_override("separation",3);synergy_row.add_child(group)
		var name_label:=Label.new();name_label.text=CustomBattleSetup.TEAM_NAMES[team];name_label.add_theme_font_size_override("font_size",11);name_label.add_theme_color_override("font_color",CustomBattleSetup.team_color(team));group.add_child(name_label)
		for row in rows:group.add_child(SynergyView.Mini.new(row))
	synergy_row.visible=synergy_row.get_child_count()>0
func _cycle_map() -> void:
	setup.map=(setup.map+1)%ArenaMap.SIDES.size();_say(ArenaMap.label(setup.map)+" · 전투 시작 시 이 크기로 펼쳐집니다.");refresh()
func _say(text: String) -> void:
	validation.text=text;validation.set_meta("sticky",true)
func _select_team(team: int) -> void:
	selected_team=team;erasing=false;refresh()
func _select_type(type: int) -> void:
	if selected_type==type and not erasing:UnitInfoSheet.open(self,type);refresh();return
	selected_type=type;erasing=false;refresh()
func _toggle_eraser() -> void:
	erasing=not erasing;refresh()
func _clear() -> void:
	setup.clear();refresh()
func _place(point: Vector2) -> void:
	if erasing:return
	if selected_type<0:_say("먼저 하단에서 캐릭터 카드를 선택하세요.");refresh();return
	var error: String=setup.add(selected_type,selected_team,point)
	if not error.is_empty():_say(error)
	refresh()
func _move(id: int,point: Vector2) -> void:
	var error: String=setup.move(id,point)
	if not error.is_empty():_say(error)
	refresh()
func _unit_tapped(id: int) -> void:
	if erasing:setup.remove(id);refresh();return
	unit_id=id;unit_tab="stance";item_choice=&"";_render_unit();_popup(unit_dialog)
func _show_settings() -> void:
	info_dialog.get_child(0).get_child(0).get_child(0).text="맵 · 모드"
	info_label.text="전투 맵 · "+ArenaMap.label(setup.map)+"\n장애물 없는 정사각형 정원. 소 · 중 · 대 세 크기 (맵 버튼으로 변경)\n\n전투 모드 · 최후의 생존자\n마지막까지 남은 개인 또는 팀이 승리합니다.\n\n커스텀 전투 자금은 무제한입니다. 카드 가격은 임시 비용이며 팀별 합계만 기록합니다."
	_popup(info_dialog)
func _render_unit() -> void:
	for child in unit_body.get_children():unit_body.remove_child(child);child.queue_free()
	var entry: Dictionary=setup.get_entry(unit_id)
	if entry.is_empty():unit_dialog.hide();return
	var data: UnitData=CharacterCatalog.all()[int(entry.type)]
	var head:=HBoxContainer.new();head.add_theme_constant_override("separation",10);unit_body.add_child(head)
	var portrait:=TextureRect.new();portrait.texture=UnitIcon.texture(int(entry.type));portrait.custom_minimum_size=Vector2(48,48);portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;head.add_child(portrait)
	var names:=VBoxContainer.new();names.size_flags_horizontal=Control.SIZE_EXPAND_FILL;names.add_theme_constant_override("separation",0);head.add_child(names)
	var name_label:=Label.new();name_label.text="%s #%d"%[data.display_name,int(entry.id)];name_label.add_theme_font_override("font",ArenaUI.heading_font());name_label.add_theme_font_size_override("font_size",17);names.add_child(name_label)
	var team_label:=Label.new();team_label.text="개인" if int(entry.team)<0 else CustomBattleSetup.TEAM_NAMES[int(entry.team)]+" 팀";team_label.add_theme_font_size_override("font_size",12);team_label.add_theme_color_override("font_color",CustomBattleSetup.faction_color(CustomBattleSetup.faction_of(entry),int(entry.type)));names.add_child(team_label)
	# 레벨: the guild's growth per level (− / + or drag).
	var level_row:=HBoxContainer.new();level_row.add_theme_constant_override("separation",6);unit_body.add_child(level_row)
	var level_label:=Label.new();level_label.custom_minimum_size.x=52;level_label.add_theme_font_override("font",ArenaUI.numbers_font());level_label.add_theme_font_size_override("font_size",18);level_label.add_theme_color_override("font_color",ArenaUI.GOLD)
	var slider:=HSlider.new();slider.min_value=0;slider.max_value=CustomBattleSetup.MAX_LEVEL;slider.step=1;slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL;slider.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var minus:=_button(level_row,"−",func():slider.value-=1);minus.custom_minimum_size.x=44;ArenaUI.quiet(minus)
	level_row.add_child(slider)
	var plus:=_button(level_row,"+",func():slider.value+=1);plus.custom_minimum_size.x=44;ArenaUI.quiet(plus)
	level_row.add_child(level_label)
	slider.set_value_no_signal(CustomBattleSetup.level_of(entry));level_label.text="Lv.%d"%CustomBattleSetup.level_of(entry)
	slider.value_changed.connect(func(v):
		setup.set_level(unit_id,int(v));level_label.text="Lv.%d"%int(v)
		if is_instance_valid(stat_label):stat_label.text=_stat_text(entry)
		board.queue_redraw())
	var tabs:=HBoxContainer.new();unit_body.add_child(tabs)
	for pair in [["stance","행동성향"],["items","아이템"]]:
		var t:=_button(tabs,pair[1],func():unit_tab=pair[0];_render_unit());t.toggle_mode=true;t.size_flags_horizontal=Control.SIZE_EXPAND_FILL;ArenaUI.tab(t);t.set_pressed_no_signal(unit_tab==pair[0])
	if unit_tab=="stance":
		for stance in CombatStance.VALUES:
			var b:=_button(unit_body,"%s\n%s"%[ArenaUI.stance(stance),ArenaUI.STANCE_HELP[stance]],func():setup.set_stance(unit_id,stance);_render_unit();board.queue_redraw())
			b.toggle_mode=true;b.custom_minimum_size=Vector2(280,52);b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;b.alignment=HORIZONTAL_ALIGNMENT_LEFT;b.add_theme_font_size_override("font_size",13);ArenaUI.tab(b);b.set_pressed_no_signal(entry.stance==stance)
	else:
		_render_items(entry)
	var info:=_button(unit_body,"캐릭터 정보 보기 ⓘ",func():unit_dialog.hide();UnitInfoSheet.open(self,int(entry.type),setup.stats_for(entry)));ArenaUI.quiet(info)
	if unit_dialog.visible:call_deferred("_fit",unit_dialog)

## The item tab: what the unit wears (tap to take off), its stats, then the items of one grade
## (tap to choose, 장착 to wear). Choosing an item changes only the cells, the detail and the
## button, so the item list keeps its scroll.
var stat_label: Label
var item_cells: Dictionary = {}
var item_detail: Label
var item_equip: Button
var item_scroll: ScrollContainer
## The item list's scroll, kept when the tab is drawn again (장착 / 해제).
var item_scroll_at: int = 0
func _render_items(entry: Dictionary) -> void:
	var worn_row:=HBoxContainer.new();worn_row.add_theme_constant_override("separation",6);unit_body.add_child(worn_row)
	var worn_title:=Label.new();worn_title.text="장착 %d"%entry.items.size();worn_title.add_theme_font_size_override("font_size",12);worn_title.add_theme_color_override("font_color",ArenaUI.MUTED);worn_title.custom_minimum_size.x=44;worn_row.add_child(worn_title)
	# Worn items: icon chips in rows (a long list scrolls, two rows tall).
	var worn_scroll:=ScrollContainer.new();worn_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;worn_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL;worn_row.add_child(worn_scroll)
	var worn:=HFlowContainer.new();worn.size_flags_horizontal=Control.SIZE_EXPAND_FILL;worn.add_theme_constant_override("h_separation",4);worn.add_theme_constant_override("v_separation",4);worn_scroll.add_child(worn)
	if entry.items.is_empty():
		var none:=Label.new();none.text="없음 · 아래에서 골라 장착";none.add_theme_font_size_override("font_size",12);none.add_theme_color_override("font_color",ArenaUI.MUTED);none.custom_minimum_size.y=40;none.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;worn.add_child(none)
	for i in range(entry.items.size()):
		var kind: StringName=entry.items[i]
		var chip:=_item_cell(worn,kind,func():item_scroll_at=item_scroll.scroll_vertical;setup.unequip(unit_id,i);_render_unit();board.queue_redraw())
		chip.toggle_mode=false;chip.tooltip_text="%s · 눌러서 해제"%ItemCatalog.get_item(kind).display_name;chip.custom_minimum_size=Vector2(40,40)
	worn_scroll.custom_minimum_size.y=40 if entry.items.size()<=6 else 84
	stat_label=Label.new();stat_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;stat_label.custom_minimum_size.x=280;stat_label.text=_stat_text(entry);stat_label.add_theme_font_size_override("font_size",12);stat_label.add_theme_color_override("font_color",ArenaUI.HP);unit_body.add_child(stat_label)
	# Items by grade, one tab per grade.
	var grades:=HBoxContainer.new();grades.add_theme_constant_override("separation",3);unit_body.add_child(grades)
	for grade in ItemTuning.GRADES:
		var g:=_button(grades,ItemTuning.GRADE_NAMES[grade],func():item_grade_tab=grade;item_scroll_at=0;_render_unit());g.toggle_mode=true;g.size_flags_horizontal=Control.SIZE_EXPAND_FILL;g.clip_text=true;g.custom_minimum_size=Vector2(40,36);ArenaUI.filter(g)
		g.add_theme_color_override("font_color",ItemTuning.GRADE_COLORS[grade]);g.add_theme_color_override("font_pressed_color",ItemTuning.GRADE_COLORS[grade].lightened(.4));g.set_pressed_no_signal(item_grade_tab==grade)
	# The grade's items: six a row, three rows tall (a longer grade scrolls, like an inventory).
	var kinds: Array=CustomBattleSetup.equippable_items().filter(func(k):return ItemCatalog.grade_of(k)==item_grade_tab)
	item_scroll=ScrollContainer.new();item_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;item_scroll.custom_minimum_size.y=mini(3,ceili(kinds.size()/6.0))*50;unit_body.add_child(item_scroll)
	var grid:=GridContainer.new();grid.columns=6;grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL;grid.add_theme_constant_override("h_separation",4);grid.add_theme_constant_override("v_separation",4);item_scroll.add_child(grid)
	item_cells.clear()
	for kind in kinds:
		var cell:=_item_cell(grid,kind,_choose_item.bind(kind));cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL;item_cells[kind]=cell
	# The chosen item: its name and effect, and 장착.
	item_detail=Label.new();item_detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;item_detail.custom_minimum_size=Vector2(280,52);item_detail.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;item_detail.add_theme_font_size_override("font_size",12);unit_body.add_child(item_detail)
	item_equip=_button(unit_body,"장착",func():
		if item_choice==&"":return
		item_scroll_at=item_scroll.scroll_vertical;setup.equip(unit_id,item_choice);_render_unit();board.queue_redraw());ArenaUI.primary(item_equip)
	if item_choice!=&"" and ItemCatalog.grade_of(item_choice)!=item_grade_tab:item_choice=&""
	_show_choice()
	_keep_scroll.call_deferred(item_scroll,item_scroll_at)
func _keep_scroll(scroll: ScrollContainer,at: int) -> void:
	# After the list's first layout (a scroll set before it has its size is clamped to 0).
	await get_tree().process_frame
	if is_instance_valid(scroll):scroll.scroll_vertical=at
## An item icon in its grade's frame.
func _item_cell(parent: Node,kind: StringName,callback: Callable) -> Button:
	var item: ItemData=ItemCatalog.get_item(kind);var tint: Color=ItemTuning.GRADE_COLORS[item.grade]
	var c:=_button(parent,"",callback);c.toggle_mode=true;c.custom_minimum_size=Vector2(44,46);c.tooltip_text=item.display_name;c.icon=ArenaIcon.texture(String(kind));c.expand_icon=true;c.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;c.vertical_icon_alignment=VERTICAL_ALIGNMENT_CENTER
	c.add_theme_constant_override("icon_max_width",28)
	var normal: StyleBoxFlat=ArenaUI.box(Color(tint.darkened(.82),1),Color(tint,.75));normal.set_border_width_all(2);normal.set_corner_radius_all(8)
	var picked: StyleBoxFlat=ArenaUI.box(Color(tint.darkened(.55),1),tint.lightened(.3));picked.set_border_width_all(2);picked.set_corner_radius_all(8)
	for state in ["normal","hover","focus","disabled"]:c.add_theme_stylebox_override(state,normal)
	for state in ["pressed","hover_pressed"]:c.add_theme_stylebox_override(state,picked)
	return c
func _choose_item(kind: StringName) -> void:
	item_choice=&"" if item_choice==kind else kind
	_show_choice()
func _show_choice() -> void:
	for kind in item_cells:item_cells[kind].set_pressed_no_signal(kind==item_choice)
	item_equip.disabled=item_choice==&""
	if item_choice==&"":
		item_detail.text="아이템을 눌러 고르세요.";item_detail.add_theme_color_override("font_color",ArenaUI.MUTED);return
	var picked: ItemData=ItemCatalog.get_item(item_choice)
	item_detail.text="%s · %s"%[picked.display_name,picked.description];item_detail.add_theme_color_override("font_color",ItemCatalog.grade_color(item_choice).lightened(.35))
func _stat_text(entry: Dictionary) -> String:
	var stats: UnitCombatStats=setup.stats_for(entry)
	return "%s 피해 · HP %d · 공격력 %d%% · 물리 %s · 마법 %s · 방어 %s%s"%[CharacterCatalog.damage_label(int(entry.type)),int(stats.max_hp),roundi(stats.attack*100),ArenaUI.number(stats.physical_damage),ArenaUI.number(stats.magic_damage),ArenaUI.number(stats.defense+stats.armor)," · 치유 +%d%%"%int(round((stats.healing_power-1)*100)) if stats.healing_power>1 else ""]

# ---- Battle ----
func start_battle() -> void:
	var error: String=setup.validate()
	if not error.is_empty():_say(error);refresh();return
	UiTransition.play("battle")
	_dispose_battle()
	battle=BattleManager.new();battle.auto_start=false;battle.custom_mode=true;board.add_child(battle)
	battle.trials.assign(setup.trials)
	# A boss's own 시련 comes with it.
	for entry in setup.entries:
		var p: Dictionary={"type_id":int(entry.type)}
		if TrialCatalog.BOSS_TRIALS.has(p.type_id) and not TrialCatalog.BOSS_TRIALS[p.type_id] in battle.trials:battle.trials.append(TrialCatalog.BOSS_TRIALS[p.type_id])
	battle.trial_floor=TrialCatalog.CUSTOM_FLOOR
	if not battle.start_battle(setup.placements(),int(Time.get_ticks_usec()&0x7fffffff),setup.map):
		_dispose_battle();_say("전투를 시작할 수 없습니다.");refresh();return
	for i in range(setup.entries.size()):
		battle.units[i].stance=setup.entries[i].stance
		# Web custom mode is a transcendence practice ground: every unit starts charged.
		battle.units[i].transcendence_gauge=100
	board.battle=battle;board.editing=false;watch_paused=false;trans_press.clear()
	# The result belongs to this battle only: a rematch or return drops a pending result.
	winner_for=null;winner_wait=0
	battle.battle_finished.connect(_battle_ended.bind(battle))
	for child in trans_row.get_children():trans_row.remove_child(child);child.queue_free()
	var refill:=_button(trans_row,"초월 충전",_refill);refill.custom_minimum_size=Vector2(60,56);refill.add_theme_font_size_override("font_size",11);refill.tooltip_text="생존 유닛의 초월 게이지 충전";ArenaUI.quiet(refill)
	turning_button=_button(trans_row,"터닝\n포인트",open_turning_point);turning_button.name="TurningPoint";turning_button.custom_minimum_size=Vector2(60,56);turning_button.add_theme_font_size_override("font_size",11);turning_button.tooltip_text="모든 전략카드를 쓰는 터닝포인트";ArenaUI.quiet(turning_button)
	endgame_button=_button(trans_row,"종료\n단계",_force_endgame);endgame_button.name="Endgame";endgame_button.custom_minimum_size=Vector2(60,56);endgame_button.add_theme_font_size_override("font_size",11);endgame_button.tooltip_text="게임 종료 단계를 바로 시작";ArenaUI.quiet(endgame_button)
	for u in battle.units:
		var card:=ArenaCard.new();card.card_type="party";card.type_id=u.data.type_id;card.title=u.data.display_name;card.custom_minimum_size=Vector2(48,56);card.set_meta("actor",u.actor_id());trans_row.add_child(card)
		card.gui_input.connect(_trans_input.bind(u.actor_id(),card))
	status_line.battle=battle;status_line.combat_active=true
	_set_phase(true);_set_speed(1)
## Battle whose result is waiting to be shown, and how long it has waited. The panel opens once the
## final kill's slow motion has played (WINNER_DELAY), not after the whole ending cinematic.
var winner_for: BattleManager=null
var winner_wait: float=0
const WINNER_DELAY: float=1.4
func _battle_ended(_result,which: BattleManager) -> void:
	if which==battle:winner_for=which;winner_wait=0
func _dispose_battle() -> void:
	winner_for=null;winner_wait=0
	# A paused spectator view must not survive the battle: resume drawing and drop every effect,
	# or the old battle's units and effects stay frozen on screen.
	watch_paused=false;pause_button.text="Ⅱ";status_line.spectator_paused=false
	if board.presentation!=null:board.presentation.set_process(true);board.presentation.cleanup()
	if is_instance_valid(battle):
		if battle.get_parent()!=null:battle.get_parent().remove_child(battle)
		battle.queue_free()
	battle=null;board.battle=null;winner_panel.hide();turning_panel.refresh(null)
func return_setup() -> void:
	UiTransition.play("back",TypeArt.word(&"custom"))
	_dispose_battle();board.editing=true;trans_press.clear();_set_phase(false);refresh()
func _set_phase(fighting: bool) -> void:
	setup_header.visible=not fighting;cost_row.visible=not fighting;setup_controls.visible=not fighting;synergy_row.visible=not fighting and synergy_row.get_child_count()>0
	battle_header.visible=fighting;status_line.visible=fighting;trans_scroll.visible=fighting;battle_toolbar.visible=fighting
	if not fighting:unit_dialog.hide()
func _set_speed(speed: int) -> void:
	if is_instance_valid(battle):battle.clock.set_speed(float(speed))
	for s in speed_buttons:speed_buttons[s].set_pressed_no_signal(s==speed)
## Leaving the app mid-battle pauses it.
func pause_for_background() -> void:
	if is_instance_valid(battle) and not battle.finished and not watch_paused and is_visible_in_tree():_toggle_pause()
func _toggle_pause() -> void:
	if not is_instance_valid(battle) or battle.finished:return
	watch_paused=not watch_paused
	battle.set_physics_process(not watch_paused);board.presentation.set_process(not watch_paused)
	pause_button.text="▶" if watch_paused else "Ⅱ";status_line.spectator_paused=watch_paused
## 터닝포인트: the battle slows to a hold with every active card in hand (each stays playable),
## no time limit and no fixed side (TurningPointManager.sandbox); 전투 재개 goes on.
func open_turning_point() -> void:
	if not is_instance_valid(battle) or battle.finished or battle.ending:return
	if watch_paused:_toggle_pause()
	if battle.turning==null:
		var guild:=GuildManager.new()
		for kind in StrategyCardCatalog.DEFINITIONS:
			var data: StrategyCardData=StrategyCardCatalog.get_card(kind)
			if not data.passive() and not kind in SANDBOX_OFF:guild.state.card_loadout.append(guild.state.give_strategy_card(kind).card_id)
		battle.turning=TurningPointManager.new(battle,guild);battle.turning.sandbox=true;battle.turning.no_time_limit=true
	battle.turning.sandbox_request=true
## Cards with nothing to work on here: enemy special strategies (교란, 차단, 해제 마법서, 역이용)
## and the other player of 멀티 대전 (역습 준비, 모방).
const SANDBOX_OFF: Array[StringName]=[&"disrupt",&"block",&"seal",&"usurp",&"counter",&"mimic"]
## 종료 단계: 게임 종료 단계 starts now.
func _force_endgame() -> void:
	if not is_instance_valid(battle) or battle.finished or EndgamePhase.active(battle):return
	battle.endgame_at=battle.clock.elapsed
func _refill() -> void:
	if not is_instance_valid(battle):return
	for u in battle.units:
		if u.alive:u.transcendence_gauge=100
func _show_winner() -> void:
	if not is_instance_valid(battle) or battle.result==null:return
	var winner: int=battle.result.winner_team
	var left: Array=battle.units.filter(func(u):return u.alive)
	if winner<0 or left.is_empty():winner_title.text="무승부"
	elif winner<CustomBattleSetup.SOLO_FACTION_BASE:winner_title.text=CustomBattleSetup.TEAM_NAMES[winner]+" 팀 승리"
	else:winner_title.text=left[0].data.display_name+" 승리"
	winner_title.add_theme_color_override("font_color",ArenaUI.GOLD if left.size()>0 else Color("eef1fa"))
	winner_detail.text="%d초의 전투 · %d명 생존"%[int(battle.clock.elapsed),left.size()]
	winner_panel.show();winner_panel.reset_size()
	winner_panel.position=(get_viewport_rect().size-winner_panel.size)*.5
func _show_records() -> void:
	if not is_instance_valid(battle):return
	var lines: Array[String]=[]
	for u in battle.units:
		var side: String=CustomBattleSetup.TEAM_NAMES[u.original_team] if u.original_team<CustomBattleSetup.SOLO_FACTION_BASE else "개인"
		lines.append("%s · %s · %s"%[side,u.data.display_name,ArenaUI.hp(u.current_hp,u.max_hp) if u.alive else "사망"])
	if not board.presentation.feed.is_empty():lines.append("\n최근 기록\n"+"\n".join(board.presentation.feed))
	records_label.text="\n".join(lines);_popup(records_dialog)

func _process(dt: float) -> void:
	if not is_instance_valid(battle) or board.editing:return
	var turning: TurningPointManager=battle.turning
	turning_panel.refresh(turning)
	var holding: bool=turning_panel.visible
	trans_scroll.visible=not holding;battle_toolbar.visible=not holding
	if is_instance_valid(endgame_button):endgame_button.disabled=battle.finished or battle.ending or EndgamePhase.active(battle)
	if is_instance_valid(turning_button):turning_button.disabled=battle.finished or battle.ending or turning!=null and turning.current!=null and not turning.current.resolved
	if holding and turning.is_paused() and turning.current!=null:board.selected_actor_id=turning.current.selected_actor_id
	if winner_for!=null:
		if winner_for!=battle or not battle.finished:winner_for=null
		else:
			winner_wait+=dt
			if winner_wait>=WINNER_DELAY:winner_for=null;_show_winner()
	for card in trans_row.get_children():
		if not card is ArenaCard:continue
		var u=battle.find_actor(card.get_meta("actor"))
		if u==null:continue
		# Redrawn only when something on it changed.
		var ready: bool=battle.transcendence.ready(u);var sig: Array=[u.current_hp,u.max_hp,u.transcendence_gauge,u.alive,ready]
		if card.get_meta("sig",[])==sig:continue
		card.set_meta("sig",sig)
		card.hp=u.current_hp;card.hp_max=u.max_hp;card.gauge=u.transcendence_gauge;card.dead=not u.alive
		card.status_text="초월 준비" if ready else "";card.modulate=Color("cd9aff") if ready else Color.WHITE;card.queue_redraw()
	if not trans_press.is_empty():
		trans_press.held=float(trans_press.held)+dt
		if float(trans_press.held)>=.16 and not trans_press.get("activated",false):
			trans_press.activated=battle.transcendence.begin(battle.find_actor(trans_press.actor),trans_press.origin)
			if trans_press.activated:battle.transcendence.update(trans_press.point)
func _trans_input(event: InputEvent,actor: String,card: Control) -> void:
	if watch_paused or not is_instance_valid(battle):return
	var pressed: bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed or event is InputEventScreenTouch and event.pressed
	if pressed and battle.transcendence.ready(battle.find_actor(actor)):
		var origin: Vector2=card.get_global_rect().get_center()
		trans_press={"actor":actor,"held":0.0,"origin":origin,"point":origin,"activated":false,"dragged":false}
func _input(event: InputEvent) -> void:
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

## 통계: every unit's damage, healing, kills and ultimates from the finished battle, as bars.
var stats_dialog: AcceptDialog
func _open_stats() -> void:
	if not is_instance_valid(battle) or battle.result==null:return
	if stats_dialog==null:stats_dialog=BattleStatsView.make_dialog(self)
	BattleStatsView.open(stats_dialog,self,battle.result.stats)
