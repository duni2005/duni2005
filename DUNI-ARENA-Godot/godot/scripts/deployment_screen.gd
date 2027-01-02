class_name DeploymentScreen
extends Control
## Debug session flow. Owns presentation and calls settlement on completed results;
## deployment data/rules have no dependency on this screen.
@export var debug_comparison_minimal: bool = false
var guild := GuildManager.new()
var plan: DeploymentPlan
var board: DeploymentBoard
var status: BattleStatusLine
var roster: HBoxContainer
var start_button: Button
var clear_button: Button
var remove_button: Button
var restore_button: Button
var next_button: Button
var deploy_tools: PopupMenu
var deploy_tools_button: Button
var undo_button: Button
var redo_button: Button
var erase_button: Button
var tools_row: HBoxContainer
var tool_mode_label: Label
var sortie_label: Label
var sortie_box: VBoxContainer
var sortie_caption: Label
var undo_history: Array[Array]=[]
var redo_history: Array[Array]=[]
var edit_before: Array=[]
var roster_refresh_pending: bool=false
## Allies on the field at the last placement change (the tutorial counts placements).
var tutorial_placed: int=0
var tool_view_state: Array=[]
var battle: BattleManager
var settlement := BattleSettlement.new()
var settlement_status: BattleSettlement.Status = BattleSettlement.Status.INVALID_RESULT
var enemies: Array[Dictionary] = []
## 시너지 of the units placed now, down the right edge of the screen while placing.
var synergy_tracker: SynergyView.Tracker

func _ready() -> void:
	for index in range(6):
		var member: GuildMemberState = guild.create_member(0 if index < 3 else 1)
		member.current_hp -= index * 5
		member.ultimate_gauge = index * 7
		member.transcendence_gauge = index * 3
	enemies = [
		{"data": BattleManager.WARRIOR, "team": 1, "position": Vector2(640, 260)},
		{"data": BattleManager.WARRIOR, "team": 1, "position": Vector2(640, 540)},
		{"data": BattleManager.ARCHER, "team": 1, "position": Vector2(720, 400)},
	]
	_build_ui()
	begin_deployment()

func _build_ui() -> void:
	ArenaUI.install(self)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	add_child(margin)
	ArenaUI.safe_margin(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)
	var title := Label.new()
	title.text = "전투 준비 · 길드원 배치"
	title.add_theme_font_size_override("font_size", 16)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.y = 24
	column.add_child(title)
	status = BattleStatusLine.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y = 18
	status.add_theme_font_size_override("font_size",12)
	column.add_child(status)
	var actions := HFlowContainer.new()
	column.add_child(actions)
	start_button = _button(actions, "전투 시작", start_battle)
	remove_button = _button(actions, "배치 해제", remove_selected)
	clear_button = _button(actions, "초기화", clear_draft)
	restore_button = _button(actions, "진형 복원", restore_formation)
	next_button = _button(actions, "다음 배치", begin_deployment)
	tools_row=HBoxContainer.new();actions.add_child(tools_row);tools_row.add_theme_constant_override("separation",4)
	undo_button=_tool(tools_row,"undo","실행 취소",undo_draft)
	redo_button=_tool(tools_row,"redo","다시 실행",redo_draft)
	erase_button=_tool(tools_row,"eraser","지우개 · 배치된 유닛을 눌러 해제",toggle_eraser);erase_button.toggle_mode=true
	deploy_tools_button=erase_button # Retained inspection handle; no popup action.
	var clear_tool: Button=_tool(tools_row,"clear_all","모두 지우기",clear_draft);clear_tool.name="ClearAll"
	tool_mode_label=Label.new();tool_mode_label.add_theme_font_size_override("font_size",11);tools_row.add_child(tool_mode_label)
	# Sortie count: a big "3/4" under a small 출정 caption.
	sortie_box=VBoxContainer.new();sortie_box.add_theme_constant_override("separation",-4);sortie_box.alignment=BoxContainer.ALIGNMENT_CENTER;tools_row.add_child(sortie_box)
	sortie_caption=Label.new();sortie_caption.text="출정";sortie_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;sortie_caption.add_theme_font_size_override("font_size",11);sortie_caption.add_theme_color_override("font_color",ArenaUI.MUTED);sortie_box.add_child(sortie_caption)
	sortie_label=Label.new();sortie_label.name="Sortie";sortie_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;sortie_label.add_theme_font_override("font",ArenaUI.numbers_font());sortie_label.add_theme_font_size_override("font_size",26);sortie_box.add_child(sortie_label)
	deploy_tools=PopupMenu.new();add_child(deploy_tools)
	for label in ["선택 길드원 배치 해제","전체 배치 초기화","마지막 진형 복원"]:deploy_tools.add_item(label)
	deploy_tools.id_pressed.connect(func(id):
		if id==0:remove_selected()
		elif id==1:clear_draft()
		elif id==2:restore_formation())
	board = DeploymentBoard.new()
	board.name = "Board"
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.custom_minimum_size = Vector2(0, 240)
	board.selection_changed.connect(_selection_changed)
	board.unit_info_requested.connect(_open_unit_info)
	var field:=ArenaFieldBackdrop.new();field.board=board;add_child(field)
	board.placement_changed.connect(_placement_changed)
	board.edit_started.connect(_begin_edit)
	board.edit_finished.connect(_commit_edit)
	column.add_child(board)
	synergy_tracker=SynergyView.Tracker.new();add_child(synergy_tracker)
	var legend := Label.new()
	legend.text = "길드원 선택 → 아군 영역을 터치하세요. 배치된 아군은 드래그해서 옮길 수 있습니다."
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(legend)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 126
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	roster = HBoxContainer.new()
	roster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(roster)
	_register_tutorial_targets(scroll)

## Tutorial targets on the placing screen: the unit cards, the sortie count, the ally placing zone,
## the start button and the first enemy still standing.
func _register_tutorial_targets(cards: Control) -> void:
	TutorialTargets.add("unit_card_panel",cards);TutorialTargets.add("deploy_count",sortie_label);TutorialTargets.add("battle_start_button",start_button)
	# Allies on the field, and how many can go (the living members, up to the sortie limit).
	TutorialTargets.provide_value("deploy_placed",func():return plan.entries().size() if plan!=null else 0,self)
	TutorialTargets.provide_value("deploy_max",func():return mini(guild.all_members().filter(func(m):return m.current_hp>0).size(),_sortie_limit()) if guild!=null else 0,self)
	TutorialTargets.provide("deploy_zone",func():
		if not board.is_visible_in_tree() or not board.editing:return Rect2()
		var xf: Transform2D=board.get_global_transform()*board.edit_canvas()
		var a: Vector2=xf*DeploymentRules.MIN_POSITION;var b: Vector2=xf*DeploymentRules.MAX_POSITION
		return Rect2(a.min(b),(b-a).abs()).intersection(TutorialTargets.control_rect(board)),self)
	TutorialTargets.provide("enemy_any",func():
		if not board.is_visible_in_tree() or not board.editing:return Rect2()
		# The placing screen lists the living enemies only.
		if enemies.is_empty():return Rect2()
		var xf: Transform2D=board.get_global_transform()*board.edit_canvas()
		var r: float=30*xf.get_scale().x;return Rect2(xf*enemies[0].position-Vector2(r,r),Vector2(r,r)*2),self)

func _button(parent: Node, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	if text=="전투 시작":ArenaUI.primary(button);ArenaUI.with_icon(button,"play",12,true)
	button.custom_minimum_size.y = 42
	ArenaUI.bind(button,callback)
	parent.add_child(button)
	return button

func _refresh_roster() -> void:
	# Never remove a Button while its GUI pressed callback is on the stack.
	if roster_refresh_pending:return
	roster_refresh_pending=true
	call_deferred("_rebuild_roster")

func _rebuild_roster() -> void:
	roster_refresh_pending=false
	# 승급 consumes its two materials: a placed unit that left the guild comes off the field.
	for entry in plan.entries():
		if guild.get_member(entry.member_id)==null:plan.remove(entry.member_id);board.queue_redraw()
	var ids: Array=[]
	for member in guild.all_members():
		ids.append(member.member_id)
		var data: UnitData = guild.definition(member.unit_type_id)
		var placed: bool = plan.get_entry(member.member_id) != null
		var label: String = "%s %s %s\nHP %s\n%s · %s" % [data.emoji,data.display_name,ArenaUI.member_label(member.member_id),ArenaUI.hp(member.current_hp,guild.member_max_hp(member)),ArenaUI.stance(member.stance),"사망 · 배치 불가" if not member.is_alive() else "배치됨" if placed else "대기"]
		var button: ArenaCard=roster.get_node_or_null(member.member_id)
		if button==null:
			button=ArenaCard.new();button.name=member.member_id;ArenaUI.bind(button,_roster_pressed.bind(member.member_id));roster.add_child(button)
			var card: ArenaCard=button
			card.gui_input.connect(func(e: InputEvent):
				if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:card.set_meta("press_at",e.position))
		button.trial_warning=_trial_warning(member)
		button.text=label;button.card_type="deploy_member";button.show_member(guild,member);button.deployed=placed;button.subtitle="%s · Lv.%d"%[ArenaUI.member_label(member.member_id),member.level];button.status_text=ArenaUI.stance(member.stance)+(" · 배치됨" if placed else " · 대기")
		button.name = member.member_id
		button.custom_minimum_size = Vector2(88, 122)
		button.toggle_mode = true
		button.set_pressed_no_signal(member.member_id == board.selected_id)
		# 사냥 허가증: dimmed in a chapter boss room, with the reason on the card.
		var locked: bool=DeploymentRules.boss_locked(guild,member)
		if locked:button.status_text="사냥 허가증 · 보스 방 불가";button.tooltip_text="사냥 허가증을 낀 유닛은 챕터 보스 방에 출정할 수 없습니다."
		# 감시탑: only while the 감시자 step allows one more (a placed one can still move).
		var tower_off: bool=GuildManager.is_tower(member) and not placed and DeploymentRules.towers(guild,plan.entries())>=tower_allow
		if tower_off:button.status_text="감시자 필요";button.tooltip_text="감시자 시너지 단계만큼 배치할 수 있습니다."
		button.disabled = not board.editing or not member.is_alive() or locked or tower_off
		button.queue_redraw()
	for child in roster.get_children():
		if child.name not in ids:roster.remove_child(child);child.queue_free()
	_update_tools()

## Field taps: an ally shows its own numbers, an enemy its preview numbers or base stats.
func _open_unit_info(unit_type: int, member_id: String, stats: UnitCombatStats, subject=null) -> void:
	var member: GuildMemberState=guild.get_member(member_id) if not member_id.is_empty() else null
	# A battle unit (an enemy in the fight) shows its own numbers: level, items and rank included.
	if stats==null and member==null and subject is BattleUnit:stats=subject.combat_stats
	UnitInfoSheet.open(self,unit_type,stats if stats!=null else guild.member_stats(member) if member!=null else null,member,subject)
## Tapping the selected roster unit again opens its description sheet. Picking a unit card while
## the eraser is on puts the eraser away and selects that unit.
## This battle's sortie limit (a room's 좁은 방 lowers it) and the board points field objects
## take up (none outside battle rooms).
func _sortie_limit() -> int:return GrowthRules.sortie_limit(guild.state)
## After "출정": why the limit is lower than the guild's.
func _sortie_note(limit: int) -> String:return " · 좁은 방 -%d"%(GrowthRules.sortie_limit(guild.state)-limit) if limit<GrowthRules.sortie_limit(guild.state) else ""
func _object_blockers() -> Array[Vector2]:return []
## The 카운터 시련 a member's basic attack runs into (none outside battle rooms).
func _trial_warning(_member: GuildMemberState) -> Array:return []
func _roster_pressed(member_id: String) -> void:
	var member: GuildMemberState=guild.get_member(member_id)
	# The 불리 mark explains itself instead of selecting the unit.
	var card: ArenaCard=roster.get_node_or_null(member_id)
	if card!=null and not card.trial_warning.is_empty() and card.warning_rect().grow(4).has_point(card.get_meta("press_at",Vector2(-99,-99))):
		card.set_meta("press_at",Vector2(-99,-99));card.set_pressed_no_signal(member_id==board.selected_id)
		TrialPopup.show(self,card.trial_warning,card.get_global_transform()*card.warning_rect().get_center(),"불리 · 기본공격이 이 시련에 막혀 피해가 60% 줄어듭니다");return
	if board.erase_mode:
		board.erase_mode=false;erase_button.set_pressed_no_signal(false);status.text="선택한 유닛을 배치하세요.";board.select(member_id);_update_tools();return
	if member_id==board.selected_id and member!=null:UnitInfoSheet.open(self,member.unit_type_id,guild.member_stats(member),member,member,guild);_refresh_roster();return
	board.select(member_id)

## Slide a unit card up onto the field (or long-press it first): the unit is placed (or moved)
## where its icon is let go. A sideways swipe still scrolls the cards; a quick tap still selects.
const CARD_HOLD: float = .3
var card_hold: Dictionary = {}
var card_ghost: DragGhost
func _input(event: InputEvent) -> void:
	var press: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT or event is InputEventScreenTouch
	if card_hold.is_empty():
		if press and event.pressed and board.editing and roster.is_visible_in_tree() and roster.get_parent().get_global_rect().has_point(event.position):
			for card in roster.get_children():
				if card is ArenaCard and not card.disabled and card.get_global_rect().has_point(event.position):
					card_hold = {"member": String(card.name), "card": card, "origin": event.position, "point": event.position, "held": 0.0, "active": false}
		return
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		card_hold.point = event.position
		if card_hold.active:
			# Moved once lifted: no longer a tap on the card.
			if event.position.distance_to(card_hold.origin) > 14 and is_instance_valid(card_hold.card):card_hold.card.set_meta("drag_canceled", true)
			card_ghost.follow(_ghost_point());get_viewport().set_input_as_handled()
		elif event.position.distance_to(card_hold.origin) > 14:
			var moved: Vector2 = event.position - card_hold.origin
			if moved.y < 0 and -moved.y > absf(moved.x) and _pick_card():
				card_hold.card.set_meta("drag_canceled", true);card_ghost.follow(_ghost_point());get_viewport().set_input_as_handled()
			else:card_hold.clear()
	elif press and not event.pressed:
		if card_hold.active:
			if is_instance_valid(card_hold.card):card_hold.card.modulate.a = 1
			# Let go where it was picked up: a plain (slow) tap on the card.
			if card_hold.point.distance_to(card_hold.origin) <= 14:card_ghost.back()
			elif _drop_card():card_ghost.land(_ghost_point())
			else:card_ghost.back()
		card_hold.clear()
func _hold_card(delta: float) -> void:
	if card_hold.is_empty() or card_hold.active:return
	card_hold.held += delta
	if card_hold.held >= CARD_HOLD:_pick_card()
## Lifts the held card's unit into the ghost; false (and let go) when it cannot be placed.
func _pick_card() -> bool:
	if not board.editing or not is_instance_valid(card_hold.card):return false
	var member: GuildMemberState = guild.get_member(card_hold.member)
	if member == null or not member.is_alive():card_hold.clear();return false
	card_hold.active = true;card_hold.card.modulate.a = .45
	if OS.has_feature("mobile") and GameSettings.vibration:Input.vibrate_handheld(20)
	if card_ghost == null:card_ghost = DragGhost.new();add_child(card_ghost)
	card_ghost.unit_type = member.unit_type_id
	card_ghost.radius = maxf(24, 25 * board.pixels_per_unit()) if board.presentation != null else 24.0
	board.select(card_hold.member);card_ghost.pick(card_hold.card.get_global_rect().get_center(), _ghost_point())
	return true
## The icon floats above the finger so the drop spot stays in sight.
func _ghost_point() -> Vector2:return card_hold.point - Vector2(0, card_ghost.radius + 22)
## Places (or moves) the held unit under the icon; false when it was let go off the field or the
## spot was refused.
func _drop_card() -> bool:
	var local: Vector2 = board.get_global_transform().affine_inverse() * _ghost_point()
	if not board.editing or not board.board_rect().has_point(local):return false
	var id: String = card_hold.member;var point: Vector2 = board.logical_point(local)
	board.edit_started.emit()
	var error: DeploymentRules.Code = plan.move(id, point) if plan.get_entry(id) != null else plan.place(id, point)
	if error == DeploymentRules.Code.OK:board.land_fx(plan.get_entry(id).position)
	board.placement_changed.emit(error);board.edit_finished.emit();board.queue_redraw()
	return error == DeploymentRules.Code.OK
func begin_deployment() -> void:
	# No leaving active battles; this is next completed battle, not retreat/retry.
	if is_instance_valid(battle) and not battle.finished:
		return
	if is_instance_valid(battle):
		board.remove_child(battle)
		battle.queue_free()
		battle = null
	board.battle = null
	var blockers: Array[Vector2] = []
	for enemy in enemies:
		blockers.append(enemy.position)
	blockers.append_array(_object_blockers())
	plan = DeploymentPlan.new(guild, blockers);plan.sortie_rule=_sortie_limit
	board.plan = plan
	board.enemies = enemies
	board.editing = true
	board.selected_id = ""
	var restored: int = plan.restore(guild.state.last_formation)
	undo_history.clear();redo_history.clear();board.erase_mode=false;erase_button.set_pressed_no_signal(false)
	status.text = "아군 영역에 배치하세요. 이전 진형 %d명 복원" % restored
	for button in [start_button, clear_button, remove_button, restore_button]:
		button.disabled = false
	next_button.disabled = true
	_refresh_roster()
	board.play_entrance();_delay_entrance()
## The units come onto the field once the screen change and the room's entry banner have cleared.
func _delay_entrance() -> void:
	var left: float = await TowerSceneDirector.entry_wait(self)
	if left > 0 and is_instance_valid(board):board.delay_entrance(left)

func _selection_changed(member_id: String) -> void:
	status.text = "%s %s 선택 · 이동할 위치를 터치하세요." % [guild.definition(guild.get_member(member_id).unit_type_id).display_name,ArenaUI.member_label(member_id)]
	_refresh_roster()

func _placement_changed(error: DeploymentRules.Code) -> void:
	status.text = "배치가 변경되었습니다." if error == DeploymentRules.Code.OK else ArenaUI.reason(DeploymentRules.Code.keys()[error])
	# More than the sortie limit: a warning pops up too (the status line is easy to miss).
	if error == DeploymentRules.Code.SORTIE_FULL:
		ArenaToast.show_text(get_tree(), "출정 가능 수는 %d명입니다" % _sortie_limit())
	var placed: int=plan.entries().size()
	if error==DeploymentRules.Code.OK and placed!=tutorial_placed:TutorialEvents.emit("unit_placed",{"count":placed})
	elif error!=DeploymentRules.Code.OK:TutorialEvents.emit("placement_rejected",{"reason":"deploy_limit" if error==DeploymentRules.Code.SORTIE_FULL else String(DeploymentRules.Code.keys()[error]).to_lower()})
	tutorial_placed=placed
	_refresh_roster()

func remove_selected() -> void:
	if not board.editing:
		return
	_begin_edit();status.text = "이번 전투 배치를 해제했습니다." if plan.remove(board.selected_id) else "선택한 길드원이 아직 배치되지 않았습니다.";_commit_edit()
	_refresh_roster()

func clear_draft() -> void:
	if board.editing:
		_begin_edit()
		plan.clear()
		_commit_edit()
		status.text = "배치 초기화 · 길드원 상태는 유지됩니다."
		_refresh_roster()

func restore_formation() -> void:
	if board.editing:
		_begin_edit()
		status.text = "이전 진형에서 생존 길드원 %d명을 복원했습니다." % plan.restore(guild.state.last_formation)
		_commit_edit()
		_refresh_roster()

func start_battle() -> void:
	if not board.editing:
		return
	battle = BattleManager.new()
	if debug_comparison_minimal:
		battle.common_combat_enabled=false
		battle.full_characters_enabled=false
	battle.auto_start = false
	board.add_child(battle)
	battle.battle_finished.connect(_finished)
	if not plan.launch(battle, enemies):
		board.remove_child(battle)
		battle.queue_free()
		battle = null
		status.text = "생존 길드원을 유효한 위치에 배치하세요."
		return
	board.battle = battle
	board.editing = false
	for button in [start_button, clear_button, remove_button, restore_button]:
		button.disabled = true
	_refresh_roster()

func _finished(result: BattleResult) -> void:
	settlement_status = settlement.apply(result, guild)
	status.text = "%s | %.1f s | settlement: %s. Next deployment restores survivors at their START positions." % ["DRAW" if result.draw else "BLUE WINS" if result.winner_team == 0 else "RED WINS", result.elapsed, BattleSettlement.Status.keys()[settlement_status]]
	next_button.disabled = settlement_status != BattleSettlement.Status.APPLIED
	_refresh_roster()

func _process(delta: float) -> void:
	_update_tools()
	_update_synergies()
	_hold_card(delta)
## The tracker follows the placed units and sits at the screen's right edge, from the board's top.
func _update_synergies() -> void:
	if synergy_tracker==null:return
	SynergyView.run=guild.state
	var placing: bool=board.editing and plan!=null
	if not placing:synergy_tracker.visible=false;return
	var types: Array=[]
	for entry in plan.entries():
		var member: GuildMemberState=guild.get_member(entry.member_id)
		if member!=null:types.append(member.unit_type_id)
	var view: Vector2=get_viewport_rect().size
	synergy_tracker.show_types(types,view.x>=700,board.get_global_rect().size.y-40);synergy_tracker.visible=not synergy_tracker.rows.is_empty()
	var jet: bool=synergy_tracker.rows.any(func(r):return r.key==SynergyCatalog.JET and r.tier>0)
	if jet!=board.offering_circle:board.offering_circle=jet;board.queue_redraw()
	var king: bool=synergy_tracker.rows.any(func(r):return r.key==SynergyCatalog.GLADIATOR and r.tier>0)
	if king!=board.king_spot:board.king_spot=king;board.queue_redraw()
	_sync_towers()
	# 금단의 기술: its 특수 gear follows the placed units' step.
	if guild.state.tower!=null:
		var forbidden: Array=synergy_tracker.rows.filter(func(r):return r.key==SynergyCatalog.FORBIDDEN)
		var gear: Dictionary=SynergyCatalog.sync_forbidden(guild.state,int(forbidden[0].tier) if not forbidden.is_empty() else 0)
		if gear.changed:_on_forbidden_gear(gear.first)
	synergy_tracker.reset_size()
	synergy_tracker.position=Vector2(view.x-synergy_tracker.size.x-6,board.get_global_rect().position.y+28)
	if is_instance_valid(battle) and battle.started and not battle.finished:
		status.text = "전투 %.1f초 · %d×" % [battle.clock.elapsed,int(battle.clock.speed)]

## 백색 눈 (감시자): the guild gets its 감시탑, the roster opens them, and 감시탑 beyond the step's count
## leave the field.
var tower_allow: int = 0
func _sync_towers() -> void:
	var step: int=SynergyCatalog.watcher_step(guild,plan.entries())
	var made: Array=SynergyCatalog.sync_watch(guild,step)
	var removed: Array=plan.trim_towers()
	var allow: int=SynergyCatalog.tower_count(step)
	if not removed.is_empty():status.text="감시자 단계가 내려가 감시탑 %d개의 배치가 취소되었습니다."%removed.size();board.queue_redraw()
	if board.tower_line!=(allow>0):board.tower_line=allow>0;board.queue_redraw()
	if not made.is_empty() or not removed.is_empty() or allow!=tower_allow:tower_allow=allow;_refresh_roster()

## 금단의 장비 came or went: the roster shows the new gear; one won for the first time is shown off.
func _on_forbidden_gear(first: Array) -> void:
	_refresh_roster()
	if not first.is_empty():ItemGainShow.play(self,first[0])
func _tool(parent: Node,kind: String,hint: String,callback: Callable) -> Button:
	var b:=DeploymentToolButton.new();b.tool_kind=kind;b.name=kind;b.tooltip_text=hint;ArenaUI.bind(b,callback);parent.add_child(b);return b
func _draft() -> Array:
	var rows: Array=[]
	if plan!=null:
		for entry in plan.entries():rows.append({"id":entry.member_id,"position":entry.position})
	return rows
func _begin_edit() -> void:edit_before=_draft()
func _commit_edit() -> void:
	if edit_before!=_draft():undo_history.append(edit_before.duplicate(true));redo_history.clear()
	if undo_history.size()>64:undo_history.pop_front()
	_update_tools()
func _apply_draft(rows: Array) -> void:
	plan.clear()
	for row in rows:plan.place(row.id,row.position)
	board.queue_redraw();_refresh_roster()
func undo_draft() -> void:
	if not board.editing or undo_history.is_empty():return
	redo_history.append(_draft());_apply_draft(undo_history.pop_back());status.text="배치를 한 단계 되돌렸습니다.";_update_tools()
func redo_draft() -> void:
	if not board.editing or redo_history.is_empty():return
	undo_history.append(_draft());_apply_draft(redo_history.pop_back());status.text="배치를 다시 적용했습니다.";_update_tools()
func toggle_eraser() -> void:
	if not board.editing:return
	board.erase_mode=erase_button.button_pressed;status.text="해제할 유닛을 누르세요." if board.erase_mode else "선택한 유닛을 배치하세요."
func _update_tools() -> void:
	if undo_button==null or board==null:return
	var view_state: Array=[board.editing,undo_history.size(),redo_history.size(),plan.entries().size() if plan!=null else 0,board.erase_mode,_sortie_limit()]
	if view_state==tool_view_state:return
	tool_view_state=view_state
	sortie_box.visible=board.editing;tools_row.visible=board.editing;undo_button.disabled=not board.editing or undo_history.is_empty();redo_button.disabled=not board.editing or redo_history.is_empty()
	tools_row.get_node("ClearAll").disabled=not board.editing or plan==null or plan.entries().is_empty()
	for tool in [undo_button,redo_button,erase_button,tools_row.get_node("ClearAll")]:tool.queue_redraw()
	if tool_mode_label!=null:tool_mode_label.text="지우개 켜짐" if board.erase_mode else "";tool_mode_label.add_theme_color_override("font_color",ArenaUI.GOLD)
	# Units sent out of the guild's sortie limit; full turns gold.
	var placed: int=DeploymentRules.counted(guild,plan.entries()) if plan!=null else 0;var limit: int=_sortie_limit()
	sortie_label.text="%d/%d"%[placed,limit];sortie_caption.text="출정"+_sortie_note(limit)
	sortie_label.add_theme_color_override("font_color",ArenaUI.GOLD if placed>=limit else ArenaUI.TEXT)
