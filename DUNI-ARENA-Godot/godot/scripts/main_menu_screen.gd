class_name MainMenuScreen
extends Control
## Title screen over a layered landscape with the distant tower: the DUNI ARENA wordmark, 플레이 and
## 도감 / 튜토리얼 / 설정. 플레이 opens a window of four picture buttons (모험 떠나기 / 멀티 대전 / 전투 예측 / 커스텀 전투).
## With a save, 모험 떠나기 opens a window to continue or start over; without one it starts at once. Entering the tower dives the camera into it.
## TowerScreen remains the actual game view.
var save_manager:=SaveManager.new(SaveManager.DEFAULT_PATH,true)
var tower_screen: TowerScreen
var menu: VBoxContainer
var tower_button: Button
var new_button: Button
var continue_button: Button
var custom_button: Button
var custom_screen: CustomBattleScreen
var multi_button: Button
var multi_screen: MultiLobbyScreen
var prediction_button: Button
var prediction_screen: PredictionModeScreen
var status: Label
var menu_margin: MarginContainer
var scenery: TitleScenery
var tower_dialog: AcceptDialog
var overwrite_dialog: ConfirmationDialog
var tutorial_dialog: ConfirmationDialog
var settings_button: Button
var play_button: Button
var play_sheet: Control
var play_panel: PanelContainer
var tower_note: Label
var quit_dialog: ConfirmationDialog
var tutorial_button: Button
var codex_button: Button
var codex_screen: CodexScreen
var settings_dialog: AcceptDialog
var version_label: Label
## The menu column's width.
const COLUMN: int = 328
## The logo screen plays once, when the app starts on this scene.
static var splash_shown: bool=false
func _ready() -> void:
	ArenaUI.install(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_window().gui_embed_subwindows=true;get_tree().auto_accept_quit=false
	BackgroundMusic.play(&"menu")
	get_window().close_requested.connect(_close)
	scenery=TitleScenery.new();add_child(scenery)
	var margin:=MarginContainer.new();menu_margin=margin;margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(margin)
	for side in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+side,16)
	ArenaUI.safe_margin(margin)
	menu=VBoxContainer.new();margin.add_child(menu);menu.add_theme_constant_override("separation",14)
	# The logo, then 플레이 (the one main button) with 도감 / 튜토리얼 / 설정 under it; 플레이 opens
	# a sheet with the four ways to play.
	var lift:=Control.new();lift.custom_minimum_size.y=24;menu.add_child(lift)
	menu.add_child(_wordmark())
	var open:=Control.new();open.size_flags_vertical=Control.SIZE_EXPAND_FILL;open.size_flags_stretch_ratio=1.4;menu.add_child(open)
	play_button=_menu_button(menu,"플레이","battle",open_play,true);play_button.custom_minimum_size.y=64;play_button.add_theme_font_size_override("font_size",22);ArenaUI.with_icon(play_button,"battle",28)
	var row:=HBoxContainer.new();row.add_theme_constant_override("separation",12);menu.add_child(row)
	codex_button=_menu_button(row,"도감","book",open_codex,false)
	tutorial_button=_menu_button(row,"튜토리얼","flag",_tutorial_pressed,false)
	settings_button=_menu_button(row,"설정","settings",open_settings,false)
	for button in [codex_button,tutorial_button,settings_button]:button.add_theme_font_size_override("font_size",14);button.add_theme_constant_override("icon_max_width",18)
	tutorial_button.visible=TutorialManager.is_completed() # a first player meets it through 플레이
	# The buttons sit a little below the middle, not at the very bottom.
	var under:=Control.new();under.size_flags_vertical=Control.SIZE_EXPAND_FILL;menu.add_child(under)
	_build_play_sheet()
	version_label=Label.new();version_label.text="v"+str(ProjectSettings.get_setting("application/config/version","dev"));version_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;version_label.add_theme_font_size_override("font_size",12);version_label.add_theme_color_override("font_color",Color(1,1,1,.55));menu.add_child(version_label)
	_build_tower_dialog()
	_build_settings()
	overwrite_dialog=ConfirmationDialog.new();overwrite_dialog.title="새로하기";overwrite_dialog.dialog_text="저장된 탐험을 새 게임으로 교체하겠습니까?";overwrite_dialog.ok_button_text="교체";overwrite_dialog.cancel_button_text="취소";add_child(overwrite_dialog);ArenaUI.confirm(overwrite_dialog,self,true);overwrite_dialog.confirmed.connect(new_game)
	tutorial_dialog=ConfirmationDialog.new();tutorial_dialog.title="튜토리얼";tutorial_dialog.dialog_text="튜토리얼을 처음부터 다시 진행할까요?";tutorial_dialog.ok_button_text="확인";tutorial_dialog.cancel_button_text="취소";add_child(tutorial_dialog);ArenaUI.confirm(tutorial_dialog,self);tutorial_dialog.confirmed.connect(restart_tutorial)
	get_window().size_changed.connect(_fit_menu);_fit_menu()
	refresh()
	if not splash_shown and get_tree().current_scene==self and DisplayServer.get_name()!="headless":
		splash_shown=true;scenery.entry=0;menu.modulate.a=0
		var splash:=SplashOverlay.new();add_child(splash);splash.fading.connect(_reveal)
	else:_reveal()
## The DUNI ARENA logo, as wide as the menu column.
const LOGO := "res://assets/ui/title_logo.png"
func _wordmark() -> TextureRect:
	var logo:=TextureRect.new();logo.texture=load(LOGO);logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size=Vector2(0,COLUMN*577.0/1000.0);logo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return logo
func _menu_button(parent: Container,text: String,icon: String,callback: Callable,primary: bool) -> Button:
	var button:=Button.new();button.text=text;button.custom_minimum_size.y=48;button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;button.add_theme_font_override("font",ArenaUI.heading_font());button.add_theme_font_size_override("font_size",16)
	ArenaUI.with_icon(button,icon,24);parent.add_child(button);ArenaUI.bind(button,callback)
	if primary:
		ArenaUI.primary(button)
	else:ArenaUI.style_button(button,Color("1b2644",.94))
	return button
## The play sheet: a bottom sheet over a dimmed menu with one big card per mode. Tapping outside
## or dragging the sheet down closes it.
func _build_play_sheet() -> void:
	play_sheet=Control.new();play_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);play_sheet.hide();add_child(play_sheet);ArenaUI.on_back(play_sheet,close_play)
	var dim:=ColorRect.new();dim.color=Color(ArenaUI.BACKGROUND,.72);dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);play_sheet.add_child(dim)
	dim.gui_input.connect(func(e: InputEvent):if e is InputEventMouseButton and e.pressed:close_play())
	play_panel=PanelContainer.new();play_sheet.add_child(play_panel)
	play_panel.add_theme_stylebox_override("panel",ArenaUI.frame(ArenaUI.window_style()))
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",12);play_panel.add_child(column)
	var title:=Label.new();title.text="플레이";title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;title.add_theme_font_override("font",ArenaUI.heading_font());title.add_theme_font_size_override("font_size",18);column.add_child(title)
	var grid:=GridContainer.new();grid.columns=2;grid.add_theme_constant_override("h_separation",12);grid.add_theme_constant_override("v_separation",12);column.add_child(grid)
	tower_button=_mode_card(grid,"모험 떠나기","res://assets/ui/play/adventure.png",enter_tower)
	tower_note=tower_button.get_meta("note")
	multi_button=_mode_card(grid,"멀티 대전","res://assets/ui/play/multi.png",open_multi)
	prediction_button=_mode_card(grid,"전투 예측","res://assets/ui/play/prediction.png",open_prediction)
	custom_button=_mode_card(grid,"커스텀 전투","res://assets/ui/play/custom.svg",open_custom,Color("2c4688"))
	resized.connect(_place_sheet)
## One mode: a square picture button (a thicker rim along its bottom so it reads as raised), its
## name under it. It sinks while held.
func _mode_card(parent: Container,name_text: String,picture_path: String,callback: Callable,wave: Color=Color(0,0,0,0)) -> Button:
	var card:=Button.new();card.tooltip_text=name_text;card.flat=true;parent.add_child(card);ArenaUI.bind(card,func():close_play();callback.call())
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:card.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var box:=VBoxContainer.new();box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);box.add_theme_constant_override("separation",6);box.mouse_filter=Control.MOUSE_FILTER_IGNORE;card.add_child(box)
	var tile:=Panel.new();tile.name="Tile";tile.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW;tile.mouse_filter=Control.MOUSE_FILTER_IGNORE;box.add_child(tile)
	var mask:=StyleBoxFlat.new();mask.bg_color=Color.WHITE;mask.set_corner_radius_all(ArenaUI.RADIUS_BUTTON);tile.add_theme_stylebox_override("panel",mask)
	# A picture without its own background (커스텀 전투) sits on the rising-wave card shader in `wave`.
	if wave.a>0:
		var back:=ColorRect.new();back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);back.mouse_filter=Control.MOUSE_FILTER_IGNORE;tile.add_child(back)
		var m:=ShaderMaterial.new();m.shader=ArenaCard.WAVE_SHADER;back.material=m
		m.set_shader_parameter("face",wave.darkened(.3));m.set_shader_parameter("tone",Color(Color.from_hsv(wave.h,minf(1,wave.s*1.1),minf(1,wave.v*1.6)),.85));m.set_shader_parameter("lip",0.0);m.set_shader_parameter("radius",float(ArenaUI.RADIUS_BUTTON))
		m.set_shader_parameter("speed",1.0 if UiMotion.enabled else 0.0)
		back.resized.connect(func():m.set_shader_parameter("box_size",back.size);m.set_shader_parameter("face_size",back.size-Vector2(2,2)))
	var picture:=TextureRect.new();picture.texture=load(picture_path);picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);picture.mouse_filter=Control.MOUSE_FILTER_IGNORE;tile.add_child(picture)
	# The rim: the colour round the picture's edge (darker; the wave colour for 커스텀 전투), 2 round and 6 along the bottom, over it.
	var edge:=Panel.new();edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);edge.mouse_filter=Control.MOUSE_FILTER_IGNORE;tile.add_child(edge)
	var line:=StyleBoxFlat.new();line.draw_center=false;line.set_corner_radius_all(ArenaUI.RADIUS_BUTTON);line.set_border_width_all(2);line.border_width_bottom=6;line.border_color=(wave if wave.a>0 else _edge_color(picture.texture)).darkened(.5);line.anti_aliasing=true
	edge.add_theme_stylebox_override("panel",line);card.set_meta("rim",line)
	var label:=Label.new();label.text=name_text;label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;label.add_theme_font_override("font",ArenaUI.heading_font());label.add_theme_font_size_override("font_size",17);label.mouse_filter=Control.MOUSE_FILTER_IGNORE;box.add_child(label)
	var note:=Label.new();note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;note.add_theme_font_size_override("font_size",11);note.add_theme_color_override("font_color",ArenaUI.MUTED);note.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;note.mouse_filter=Control.MOUSE_FILTER_IGNORE;box.add_child(note)
	card.set_meta("note",note)
	card.button_down.connect(func():_press_card(card,true))
	card.button_up.connect(func():_press_card(card,false))
	return card
## The average colour of a picture's outer band (6 px in), for the rim round it.
static func _edge_color(texture: Texture2D) -> Color:
	var img: Image=texture.get_image();if img.is_compressed():img.decompress()
	var w: int=img.get_width();var h: int=img.get_height();var sum:=Color(0,0,0,0);var n: int=0
	for i in range(0,w,4):
		for y in [6,h-7]:sum+=img.get_pixel(i,y);n+=1
	for i in range(0,h,4):
		for x in [6,w-7]:sum+=img.get_pixel(x,i);n+=1
	return Color(sum.r/n,sum.g/n,sum.b/n)
## Held: the picture sinks a little and its bottom rim thins; let go and it springs back.
func _press_card(card: Button,down: bool) -> void:
	var tile: Control=card.find_child("Tile",true,false);var line: StyleBoxFlat=card.get_meta("rim")
	line.border_width_bottom=3 if down else 6
	tile.pivot_offset=tile.size*.5
	if not UiMotion.enabled:tile.scale=Vector2.ONE*(.96 if down else 1.0);return
	create_tween().set_trans(Tween.TRANS_BACK if not down else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(tile,"scale",Vector2.ONE*(.95 if down else 1.0),.1 if down else .22)
## The window in the middle: as wide as the phone allows (16 from the edges, 420 at most), the
## pictures square.
func _place_sheet() -> void:
	if play_panel==null:return
	var view: Vector2=size;var width: float=minf(view.x-32,420)
	var side: float=floorf((width-32-12)*.5)
	for card in [tower_button,multi_button,prediction_button,custom_button]:
		card.custom_minimum_size=Vector2(side,0);card.find_child("Tile",true,false).custom_minimum_size=Vector2(side,side)
		card.custom_minimum_size.y=card.get_child(0).get_combined_minimum_size().y
	play_panel.custom_minimum_size.x=width;play_panel.reset_size()
	play_panel.position=((view-play_panel.size)*.5).round();play_panel.pivot_offset=play_panel.size*.5
func open_play() -> void:
	tower_note.text=""
	var saved: SaveLoadResult=SaveMenuPreview.read(save_manager.path)
	if saved.ok() and String(saved.metadata.get("phase",""))!="gameover":tower_note.text="이어하기 · 챕터 %d · %d층"%[saved.metadata.chapter,saved.metadata.floor]
	play_sheet.show();_place_sheet()
	if not UiMotion.enabled:return
	# The window grows out from the middle, then the four buttons pop up one after another.
	play_sheet.modulate.a=0;play_panel.scale=Vector2.ONE*.9
	var t:=create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(play_sheet,"modulate:a",1.0,.16).set_trans(Tween.TRANS_LINEAR);t.tween_property(play_panel,"scale",Vector2.ONE,.26)
	var cards: Array=[tower_button,multi_button,prediction_button,custom_button]
	for i in cards.size():
		var box: Control=cards[i].get_child(0);box.modulate.a=0;box.position.y=18
		t.tween_property(box,"modulate:a",1.0,.18).set_delay(.08+i*.05).set_trans(Tween.TRANS_LINEAR);t.tween_property(box,"position:y",0.0,.3).set_delay(.08+i*.05)
func close_play() -> void:
	if not play_sheet.visible:return
	if not UiMotion.enabled:play_sheet.hide();return
	var t:=create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(play_sheet,"modulate:a",0.0,.12);t.tween_property(play_panel,"scale",Vector2.ONE*.94,.12)
	t.chain().tween_callback(func():play_sheet.hide();play_sheet.modulate.a=1;play_panel.scale=Vector2.ONE)
## Android back at the lobby.
func ask_quit() -> void:
	if quit_dialog==null:
		quit_dialog=ConfirmationDialog.new();quit_dialog.title="종료";quit_dialog.dialog_text="게임을 종료할까요?";quit_dialog.ok_button_text="종료";quit_dialog.cancel_button_text="취소";add_child(quit_dialog);ArenaUI.confirm(quit_dialog,self);quit_dialog.confirmed.connect(_close)
	quit_dialog.popup_centered()
## Continue / start over, shown when 타워 입장 finds a save.
func _build_tower_dialog() -> void:
	tower_dialog=AcceptDialog.new();tower_dialog.title="두니 타워";tower_dialog.get_ok_button().text="닫기";add_child(tower_dialog);ArenaModalBackdrop.new().connect_window(tower_dialog,self)
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",14);column.custom_minimum_size.x=290;tower_dialog.add_child(column);ArenaUI.dialog_header(tower_dialog,column,"두니 타워")
	var card:=PanelContainer.new();card.add_theme_stylebox_override("panel",ArenaUI.frame(ArenaUI.card_style()));column.add_child(card)
	status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;status.add_theme_font_size_override("font_size",12);status.add_theme_color_override("font_color",Color("c9d0e6"));status.custom_minimum_size.x=264;card.add_child(status)
	continue_button=Button.new();continue_button.text="이어하기";continue_button.custom_minimum_size.y=54;continue_button.add_theme_font_override("font",ArenaUI.heading_font());continue_button.add_theme_font_size_override("font_size",17);column.add_child(continue_button);ArenaUI.bind(continue_button,continue_run);ArenaUI.primary(continue_button)
	new_button=Button.new();new_button.text="새로하기";new_button.custom_minimum_size.y=48;new_button.add_theme_font_size_override("font_size",15);column.add_child(new_button);ArenaUI.bind(new_button,_request_new)
func _fit_menu() -> void:
	var window: Window=get_window()
	var logical: Vector2i=ArenaUI.fit_window(window)
	if menu_margin!=null:
		ArenaUI.safe_margin(menu_margin)
		# Portrait: a centred column (16 from the edges on a phone). Wide screens move it to the left
		# so the tower stays clear.
		var inset: int=maxi(16,(logical.x-COLUMN)/2)
		var left: int=inset if logical.x<=logical.y else maxi(24,logical.x/16)
		menu_margin.add_theme_constant_override("margin_left",left);menu_margin.add_theme_constant_override("margin_right",maxi(16,logical.x-left-COLUMN))
## Scenery rises in and the menu fades in after it.
func _reveal() -> void:
	scenery.play_entry()
	if not UiMotion.enabled:menu.modulate.a=1;return
	menu.modulate.a=0;var t:=create_tween();t.tween_interval(.9);t.tween_property(menu,"modulate:a",1.0,.6)
func refresh() -> void:
	continue_button.disabled=true;tutorial_button.visible=TutorialManager.is_completed()
	_show_metadata(SaveMenuPreview.read(save_manager.path))
	call_deferred("_validate_preview")
func _validate_preview() -> void:
	var saved: SaveLoadResult=save_manager.metadata();continue_button.disabled=not saved.ok()
	_show_metadata(saved)
func has_save() -> bool:
	if not (FileAccess.file_exists(save_manager.path) or FileAccess.file_exists(save_manager.path+".backup")):return false
	# A failed run has nothing to continue: its save is cleared the first time the menu looks.
	var header: SaveLoadResult=SaveMenuPreview.read(save_manager.path)
	if header.ok() and String(header.metadata.get("phase",""))=="gameover":save_manager.discard();return false
	return true
func enter_tower() -> void:
	if is_instance_valid(tower_screen):return
	# A first play (no tower run saved, tutorial not finished) goes through the tutorial first.
	if not TutorialManager.is_completed() and not has_save():open_tutorial(true);return
	if has_save():refresh();tower_dialog.popup_centered(Vector2i(mini(360,int(get_viewport_rect().size.x)-28),0))
	else:new_game()
func _show_metadata(saved: SaveLoadResult) -> void:
	if saved.ok():
		var m: Dictionary=saved.metadata
		var phases: Dictionary={"route":"탐험 지도","deploy":"전투 전 배치","gameover":"종료된 탐험","result":"정산 완료","content_result":"이벤트 결과","event_active":"이벤트","shop":"상점","recruit":"길드원 모집","rest":"휴식소","battle_checkpoint":"전투 시작 전","cleared":"클리어"}
		status.text="챕터 %d · %d층 · %s\n플레이어 HP %.0f   골드 %d   토큰 %d\n길드원 %d명 · 생존 %d명%s%s"%[m.chapter,m.floor,phases.get(m.phase,"탐험"),m.player_hp,m.gold,m.tokens,m.guild_count,m.living_guild_count,"\n타워 정복 완료" if m.tower_conquered else "","\n백업에서 복구할 수 있습니다." if saved.from_backup else ""]
		status.text += "\n마지막 저장 · " + Time.get_datetime_string_from_unix_time(int(m.timestamp)).replace("T"," ") + " UTC"
	else:status.text="저장된 탐험이 없습니다." if saved.code==SaveLoadResult.Code.FILE_NOT_FOUND else "저장을 읽을 수 없습니다 · "+SaveLoadResult.Code.keys()[saved.code]
func _request_new() -> void:
	if has_save():overwrite_dialog.popup_centered()
	else:new_game()
func new_game() -> void:
	if is_instance_valid(tower_screen):return
	var controller:=TowerController.new();save_manager.attach(controller)
	var seed_value: int=Time.get_ticks_usec()
	if not controller.new_run(seed_value,seed_value^0x35a921):return
	if not save_manager.flush_autosave().ok():status.text="새 게임 저장 실패 · "+save_manager.last_result.detail;tower_dialog.popup_centered();return
	_dive_into(controller)
func continue_run() -> void:
	if is_instance_valid(tower_screen):return
	var loaded: SaveLoadResult=save_manager.load_controller()
	if not loaded.ok():status.text="이어하기 실패 · "+loaded.detail;continue_button.disabled=true;return
	_dive_into(loaded.controller,"이전 정상 저장에서 복구했습니다." if loaded.from_backup else "")
## The camera dives into the tower, a loading screen covers the hand-over, then the run opens
## (all at once without UI motion). The tower theme starts from the top on each entry.
func _dive_into(controller: TowerController,notice: String="") -> void:
	tower_dialog.hide();overwrite_dialog.hide()
	var open:=func():
		BackgroundMusic.reset(&"tower")
		LoadingScreen.run(self,func():
			open_tower(controller)
			if not notice.is_empty():tower_screen.show_notice(notice))
	if not UiMotion.enabled:open.call();return
	_set_menu_disabled(true)
	create_tween().tween_property(menu,"modulate:a",0.0,.3)
	scenery.dive_finished.connect(open,CONNECT_ONE_SHOT);scenery.play_dive()
func _set_menu_disabled(on: bool) -> void:
	for button in [play_button,tower_button,custom_button,multi_button,prediction_button,codex_button,tutorial_button,settings_button]:button.disabled=on
func open_custom() -> void:
	if is_instance_valid(custom_screen) or is_instance_valid(prediction_screen) or is_instance_valid(tower_screen):return
	_set_menu_disabled(true)
	LoadingScreen.run(self,func():
		menu.get_parent().hide();scenery.hide();_set_menu_disabled(false)
		custom_screen=CustomBattleScreen.new();add_child(custom_screen)
		custom_screen.closed.connect(func():call_deferred("close_custom"))
		BackgroundMusic.play(&"battle"))
## 전투 예측: random AI battles to call, with a reroll before each one.
func open_prediction() -> void:
	if is_instance_valid(custom_screen) or is_instance_valid(prediction_screen) or is_instance_valid(tower_screen):return
	_set_menu_disabled(true)
	LoadingScreen.run(self,func():
		menu.get_parent().hide();scenery.hide();_set_menu_disabled(false)
		prediction_screen=PredictionModeScreen.new();add_child(prediction_screen)
		prediction_screen.closed.connect(func():call_deferred("close_prediction"))
		BackgroundMusic.play(&"battle"))
func close_prediction() -> void:
	UiTransition.play("back",TypeArt.word(&"menu"));BackgroundMusic.play(&"menu")
	if is_instance_valid(prediction_screen):remove_child(prediction_screen);prediction_screen.queue_free();prediction_screen=null
	menu.get_parent().show();scenery.show();_reveal()
## 도감: a full page over the title screen.
func open_codex() -> void:
	if is_instance_valid(codex_screen) or is_instance_valid(custom_screen) or is_instance_valid(prediction_screen) or is_instance_valid(tower_screen):return
	UiTransition.play("forward","CODEX");menu.get_parent().hide();scenery.hide()
	codex_screen=CodexScreen.new();add_child(codex_screen);codex_screen.closed.connect(func():call_deferred("close_codex"))
func close_codex() -> void:
	UiTransition.play("back",TypeArt.word(&"menu"))
	if is_instance_valid(codex_screen):remove_child(codex_screen);codex_screen.queue_free();codex_screen=null
	menu.get_parent().show();scenery.show();_reveal()
## 멀티 대전: matching over the server, or practice against the bot.
func open_multi() -> void:
	if is_instance_valid(multi_screen) or is_instance_valid(custom_screen) or is_instance_valid(prediction_screen) or is_instance_valid(tower_screen):return
	_set_menu_disabled(true)
	LoadingScreen.run(self,func():
		menu.get_parent().hide();scenery.hide();_set_menu_disabled(false)
		multi_screen=MultiLobbyScreen.new();add_child(multi_screen)
		multi_screen.closed.connect(func():call_deferred("close_multi"))
		BackgroundMusic.play(&"tower"))
func close_multi() -> void:
	UiTransition.play("back",TypeArt.word(&"menu"));BackgroundMusic.play(&"menu")
	if is_instance_valid(multi_screen):remove_child(multi_screen);multi_screen.queue_free();multi_screen=null
	menu.get_parent().show();scenery.show();_reveal()
func close_custom() -> void:
	UiTransition.play("back",TypeArt.word(&"menu"));BackgroundMusic.play(&"menu")
	if is_instance_valid(custom_screen):remove_child(custom_screen);custom_screen.queue_free();custom_screen=null
	menu.get_parent().show();scenery.show();_reveal()
func open_tower(controller: TowerController) -> void:
	UiTransition.play("forward",TypeArt.word(&"tower"));BackgroundMusic.play(&"tower")
	menu.get_parent().hide();scenery.hide()
	if is_instance_valid(tower_screen):remove_child(tower_screen);tower_screen.queue_free()
	tower_screen=load("res://scenes/tower.tscn").instantiate();tower_screen.controller=controller;tower_screen.resume_saved=true;add_child(tower_screen)
	tower_screen.main_menu_requested.connect(func():call_deferred("return_menu"))
## 튜토리얼: before it is finished the button goes on from the last checkpoint (or starts it);
## once finished it asks first and starts over.
func _tutorial_pressed() -> void:
	if TutorialManager.is_completed():tutorial_dialog.popup_centered()
	else:open_tutorial(true)
func restart_tutorial() -> void:
	open_tutorial();TutorialEvents.emit("tutorial_restarted")
## 튜토리얼: the tutorial's own tower run (built from its scenario data, kept only in the tutorial's
## own file, never in the game's save) with the tutorial steering it. `resume`: from the last
## checkpoint (a closed game, a lost battle); otherwise from the first step. Finished, it goes back
## to the menu.
func open_tutorial(resume: bool=false) -> void:
	if is_instance_valid(custom_screen) or is_instance_valid(prediction_screen) or is_instance_valid(tower_screen):return
	var scenario: Dictionary=TutorialManager.load_scenario("chapter0")
	if scenario.is_empty():return
	_set_menu_disabled(true)
	if not resume:DirAccess.remove_absolute(ProjectSettings.globalize_path(TutorialManager.SAVE_PATH))
	var manager:=TutorialManager.new();manager.scenario=scenario
	manager.restart_requested.connect(func():return_menu();open_tutorial(true))
	manager.finished.connect(func():call_deferred("return_menu"))
	LoadingScreen.run(self,func():
		var controller: TowerController=TutorialManager.saved_controller(scenario)
		open_tower(controller if controller!=null else TutorialWorld.build(scenario.get("world",{})))
		manager.tower_screen=tower_screen;tower_screen.add_child(manager),manager.begin)
func return_menu() -> void:
	UiTransition.play("back",TypeArt.word(&"menu"));BackgroundMusic.play(&"menu")
	if is_instance_valid(tower_screen):remove_child(tower_screen);tower_screen.queue_free();tower_screen=null
	menu.get_parent().show();scenery.show();_set_menu_disabled(false);refresh();_reveal()
## 설정 window: 게임플레이 / 그래픽 / 소리 tabs. Every change is saved at once (GameSettings).
var settings_pages: Dictionary = {}
var settings_tabs: Dictionary = {}
const SETTINGS_TABS:=[["screen","화면"],["sound","소리"],["control","조작"],["access","접근성"],["etc","기타"]]
func _build_settings() -> void:
	settings_dialog=AcceptDialog.new();settings_dialog.title="설정";settings_dialog.get_ok_button().text="닫기";add_child(settings_dialog);ArenaModalBackdrop.new().connect_window(settings_dialog,self)
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",14);column.custom_minimum_size.x=290;settings_dialog.add_child(column);ArenaUI.dialog_header(settings_dialog,column,"설정")
	var tabs:=HBoxContainer.new();tabs.add_theme_constant_override("separation",8);column.add_child(tabs)
	for pair in SETTINGS_TABS:
		var b:=Button.new();b.name="Tab_"+pair[0];b.text=pair[1];b.toggle_mode=true;b.custom_minimum_size.y=ArenaUI.TOUCH;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;ArenaUI.tab(b);b.add_theme_font_size_override("font_size",13);b.clip_text=true
		b.pressed.connect(show_settings_tab.bind(pair[0]));tabs.add_child(b);settings_tabs[pair[0]]=b
		var page:=VBoxContainer.new();page.name="Page_"+pair[0];page.add_theme_constant_override("separation",12);page.custom_minimum_size.y=200;column.add_child(page);settings_pages[pair[0]]=page
	var screen: VBoxContainer=settings_pages.screen
	screen.add_child(_choice_row("fps_limit","프레임 제한","낮추면 배터리와 발열이 줄어듭니다.",["30","60","무제한"],GameSettings.FPS_CHOICES))
	screen.add_child(_choice_row("particles","파티클 품질","낮추면 이펙트 입자가 줄어 가벼워집니다.",GameSettings.PARTICLE_LEVELS,[0,1,2]))
	screen.add_child(_toggle_row("shader_effects","셰이더 이펙트","끄면 충격파 · 불길 · 번개를 단순한 도형으로 그립니다."))
	var snd: VBoxContainer=settings_pages.sound
	for row in [["master","마스터 볼륨"],["music","배경음악"],["sfx","효과음"]]:snd.add_child(_volume_row(row[0],row[1]))
	settings_pages.control.add_child(_toggle_row("vibration","진동","버튼을 누를 때 짧게 진동합니다."))
	var access: VBoxContainer=settings_pages.access
	access.add_child(_choice_row("shake_level","화면 흔들림","타격과 연출 때 화면이 흔들리는 세기.",GameSettings.SHAKE_LEVELS,[0,1,2,3]))
	access.add_child(_toggle_row("damage_numbers","피해량 표시","전투 중 피해 숫자를 띄웁니다. 회복 숫자는 항상 보입니다."))
	access.add_child(_toggle_row("motion","UI 애니메이션","화면 전환과 등장 연출을 켭니다."))
	var about:=Label.new();about.text="DUNI ARENA · v"+str(ProjectSettings.get_setting("application/config/version","dev"));about.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;about.add_theme_font_size_override("font_size",11);about.add_theme_color_override("font_color",ArenaUI.MUTED);settings_pages.etc.add_child(about)
	show_settings_tab("screen")
func show_settings_tab(key: String) -> void:
	for k in settings_pages:settings_pages[k].visible=k==key;settings_tabs[k].set_pressed_no_signal(k==key)
func _setting_texts(title: String,hint: String) -> VBoxContainer:
	var texts:=VBoxContainer.new();texts.size_flags_horizontal=Control.SIZE_EXPAND_FILL;texts.add_theme_constant_override("separation",0)
	var label:=Label.new();label.text=title;texts.add_child(label)
	if not hint.is_empty():
		var small:=Label.new();small.text=hint;small.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;small.custom_minimum_size.x=200;small.add_theme_font_size_override("font_size",11);small.add_theme_color_override("font_color",ArenaUI.MUTED);texts.add_child(small)
	return texts
func _toggle_row(key: String,title: String,hint: String) -> Control:
	var line:=HBoxContainer.new();line.add_child(_setting_texts(title,hint))
	var toggle:=CheckButton.new();toggle.name=key;toggle.button_pressed=GameSettings.value(key);line.add_child(toggle)
	toggle.toggled.connect(func(on: bool):GameSettings.set_value(key,on))
	return line
## A label and a row of segmented choices (화면 흔들림, 프레임 제한, 파티클 품질).
func _choice_row(key: String,title: String,hint: String,labels: Array,values: Array) -> Control:
	var box:=VBoxContainer.new();box.name=key;box.add_theme_constant_override("separation",6);box.add_child(_setting_texts(title,hint))
	var row:=HBoxContainer.new();row.add_theme_constant_override("separation",8);box.add_child(row)
	var buttons: Array[Button]=[]
	for i in range(labels.size()):
		var b:=Button.new();b.text=labels[i];b.toggle_mode=true;b.custom_minimum_size.y=ArenaUI.TOUCH;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.add_theme_font_size_override("font_size",12);ArenaUI.tab(b)
		b.set_pressed_no_signal(GameSettings.value(key)==values[i]);row.add_child(b);buttons.append(b)
		var v=values[i]
		b.pressed.connect(func():
			GameSettings.set_value(key,v)
			for other in buttons:other.set_pressed_no_signal(other==b))
	return box
## A volume slider with its percentage.
func _volume_row(key: String,title: String) -> Control:
	var box:=VBoxContainer.new();box.name=key;box.add_theme_constant_override("separation",4)
	var head:=HBoxContainer.new();box.add_child(head);head.add_child(_setting_texts(title,""))
	var amount:=Label.new();amount.text="%d%%"%roundi(float(GameSettings.value(key))*100);amount.add_theme_font_override("font",ArenaUI.numbers_font());amount.add_theme_color_override("font_color",ArenaUI.GOLD);head.add_child(amount)
	var slider:=HSlider.new();slider.min_value=0;slider.max_value=100;slider.step=5;slider.value=roundi(float(GameSettings.value(key))*100);slider.custom_minimum_size.y=32;box.add_child(slider)
	slider.value_changed.connect(func(v: float):amount.text="%d%%"%roundi(v);GameSettings.set_value(key,v/100.0))
	return box
func open_settings() -> void:
	settings_dialog.popup_centered(Vector2i(mini(360,int(get_viewport_rect().size.x)-28),0))
func _close() -> void:
	# Flush already-built safe snapshots; a live battle leaves its checkpoint intact.
	save_manager.flush_autosave();get_tree().quit()
