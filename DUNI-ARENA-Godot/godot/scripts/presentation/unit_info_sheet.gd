class_name UnitInfoSheet
extends Control
## Unit description sheet that slides up from the bottom: portrait, name, a one-line story, base
## and special stats as small icon + value chips, the unit's traits, basic attack, passive,
## ultimate and transcendence. Each skill can unfold its damage instances (kind, tags, base +
## ratio and the damage expected from the current stats). Opened by tapping an already selected
## unit; closes on the backdrop or ✕.
## Tabs: 능력 (traits and skills) and 스탯 (grouped); with a `subject` (a unit on the field, a
## placed enemy, or a guild member waiting to be placed) also 상태 — HP, ultimate and
## transcendence gauges, the items it wears (tap one for its card) and every 상태이상
## (StatusCatalog) the unit carries; a live battle unit refreshes as it changes. Behind it all,
## the grade's wave gradient and (희귀 up) its falling motes, as on the unit cards. Opened with the
## guild, a sideways swipe shows the next or previous member. An enemy's sheet is red and shows
## its level.
var type_id: int
var subject = null
var info_body: VBoxContainer
var stats_body: VBoxContainer
var status_body: VBoxContainer
## The guild whose members a sideways swipe steps through (null: no swipe).
var guild: GuildManager
var swipe_from: Vector2 = Vector2.INF
## The sheet's face behind the content: the unit cards' wave shader in the grade's tone.
var wave: ColorRect
var tab_buttons: Array[Button] = []
var refresh_wait: float = 0
## True when the subject is a unit on the field (it may be freed when the battle ends).
var live: bool = false
## The tab last chosen, kept for the next sheet.
static var last_tab: String = "ability"
var stats: UnitCombatStats
var member: GuildMemberState
var panel: PanelContainer
var backdrop: ColorRect
var item_detail: CardDetail
## Enemy sheets: a dark red window.
const ENEMY_BG := Color("2a1014")
const ENEMY_RIM := Color("a8434d")
func is_enemy() -> bool:
	return subject is EnemyRoomState or subject is BattleUnit and subject.team != (int(subject.battle.view_team) if subject.battle != null else 0) or stats != null and stats.level >= 0

## Shows the sheet over `host`'s window. `stats`/`member` add the member's own numbers and
## level; without them the unit's base numbers are shown.
static func open(host: Node, unit_type: int, unit_stats: UnitCombatStats = null, unit_member: GuildMemberState = null, unit_subject = null, unit_guild: GuildManager = null) -> UnitInfoSheet:
	if TutorialManager.blocks_unit_info():return null
	# An owned unit (guild member) always gets the 상태 tab, wherever the sheet is opened from.
	if unit_subject == null and unit_member != null:unit_subject = unit_member
	var sheet := UnitInfoSheet.new();sheet.type_id = unit_type;sheet.stats = unit_stats;sheet.member = unit_member;sheet.subject = unit_subject;sheet.live = unit_subject is BattleUnit
	if unit_member != null:sheet.guild = unit_guild
	host.get_window().add_child(sheet)
	return sheet

func _ready() -> void:
	# Added straight to the window, so it carries the game's theme itself.
	theme = ArenaUI.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter = Control.MOUSE_FILTER_STOP;z_index = 50;add_to_group(DragScroll.MODAL)
	backdrop = ColorRect.new();backdrop.color = Color(0, 0, .02, .6);backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(backdrop)
	backdrop.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:close())
	panel = PanelContainer.new()
	# A bottom sheet: the window frame, open at the bottom edge.
	var style: StyleBoxFlat = ArenaUI.window_style(ENEMY_RIM if is_enemy() else ArenaUI.WINDOW_RIM, ENEMY_BG if is_enemy() else ArenaUI.PANEL);style.corner_radius_bottom_left = 0;style.corner_radius_bottom_right = 0;style.border_width_bottom = 0
	style.content_margin_top = 8;style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", ArenaUI.frame(style));add_child(panel)
	_add_wave(style.bg_color)
	var column := VBoxContainer.new();column.add_theme_constant_override("separation", 8);panel.add_child(column)
	_build(column)
	TutorialEvents.emit("unit_info_opened", {"unit_type": type_id, "side": "enemy" if is_enemy() else "ally"})
	get_viewport().size_changed.connect(_layout);_layout()
	# Wrapped labels report a tall minimum before their width is known, which stretched the sheet
	# past the screen (the end of the page could not be scrolled into view): fit it again.
	panel.minimum_size_changed.connect(func():call_deferred("_layout"));call_deferred("_layout")
	# Slide up from below (not when a swipe swapped the unit).
	if UiMotion.enabled and not has_meta("swapped"):
		var rest: float = panel.position.y;panel.position.y = size.y;backdrop.modulate.a = 0
		var t := create_tween().set_parallel(true)
		t.tween_property(panel, "position:y", rest, .32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_property(backdrop, "modulate:a", 1.0, .2)

## Tutorial events: the sheet opened (whose unit) and closed (once, however it goes).
var closed_reported: bool = false
func _report_closed() -> void:
	if not closed_reported:closed_reported = true;TutorialEvents.emit("unit_info_closed")
func _exit_tree() -> void:_report_closed()

func _layout() -> void:
	var view: Vector2 = get_viewport_rect().size
	var w: float = minf(560, view.x);var h: float = minf(view.y * .95, 760)
	var y: float = panel.position.y if panel.position.y > view.y - h + 1 else view.y - h # keep a running slide-up
	panel.size = Vector2(w, h);panel.position = Vector2((view.x - w) * .5, y)

func close() -> void:
	_report_closed()
	if not UiMotion.enabled:queue_free();return
	var t := create_tween().set_parallel(true)
	t.tween_property(panel, "position:y", get_viewport_rect().size.y, .22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(backdrop, "modulate:a", 0.0, .22)
	t.chain().tween_callback(queue_free)

## "◆◆◆ 희귀" chip in the rarity colour.
func _rarity_chip() -> Control:
	var chip := Control.new();var label: String = UnitRarity.label(type_id);var col: Color = UnitRarity.color(type_id)
	var font: Font = get_theme_default_font();var text_w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	chip.custom_minimum_size = Vector2(UnitRarity.pips_width(type_id, 3) + text_w + 19, 20);chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.draw.connect(func():
		chip.draw_style_box(ArenaUI.box(Color(col, .16), Color(col, .7)), Rect2(Vector2.ZERO, chip.size))
		UnitRarity.draw_pips(chip, Vector2(8.4, chip.size.y * .5), type_id, 3)
		chip.draw_string(font, Vector2(UnitRarity.pips_width(type_id, 3) + 12, chip.size.y * .5 + 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col.lightened(.25)))
	return chip

func _build(column: VBoxContainer) -> void:
	var data: UnitData = CharacterCatalog.all()[type_id]
	if stats == null:stats = UnitCombatStats.leveled(data, 0)
	# Header (UI rules 6, like every window): the unit's name and rarity on the left, 닫기 on the
	# right, a line under them.
	var top := HBoxContainer.new();top.add_theme_constant_override("separation", 8);column.add_child(top)
	var name_label := Label.new();name_label.text = data.display_name + ("  " + "★".repeat(member.stars) if member != null and member.stars > 0 else "")
	name_label.add_theme_font_override("font", ArenaUI.heading_font());name_label.add_theme_font_size_override("font_size", 19);name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_color_override("font_color", Color("ffb3b3") if is_enemy() else ArenaUI.TEXT);top.add_child(name_label)
	top.add_child(_rarity_chip())
	var spacer := Control.new();spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL;top.add_child(spacer)
	var close_button := ArenaUI.close_button(close);top.add_child(close_button)
	TutorialTargets.add("unit_info_close", close_button);TutorialTargets.add("unit_info_sheet", self)
	column.add_child(HSeparator.new())
	# Portrait (rarity ring), level and damage line, story, 시너지.
	var head := HBoxContainer.new();head.add_theme_constant_override("separation", 12);column.add_child(head)
	var portrait := Control.new();portrait.custom_minimum_size = Vector2(64, 64);portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.draw.connect(func():
		var c := Vector2(32, 32);var ring: Color = UnitRarity.color(type_id)
		portrait.draw_circle(c, 30, Color("0b1120"));UnitIcon.draw(portrait, Rect2(c - Vector2(27, 27), Vector2(54, 54)), type_id)
		portrait.draw_arc(c, 30, 0, TAU, 48, ring, 2, true))
	head.add_child(portrait)
	var names := VBoxContainer.new();names.size_flags_horizontal = Control.SIZE_EXPAND_FILL;names.add_theme_constant_override("separation", 4);names.alignment = BoxContainer.ALIGNMENT_CENTER;head.add_child(names)
	var line := Label.new();line.add_theme_font_size_override("font_size", 12);line.add_theme_color_override("font_color", ArenaUI.TEXT)
	var enemy_level: int = stats.level if stats != null else -1
	line.text = ("%s · Lv.%d" % [ArenaUI.member_label(member.member_id), member.level] if member != null else "적 · Lv.%d" % enemy_level if enemy_level >= 0 else "적" if is_enemy() else "기본 능력치") + "  ·  " + CharacterCatalog.damage_label(type_id) + " 피해" + ("  ·  약점 %s" % CharacterCatalog.ELEMENT_NAMES[CharacterCatalog.weakness(type_id)[0]] if not CharacterCatalog.weakness(type_id).is_empty() else "")
	if is_enemy():line.add_theme_color_override("font_color", Color("ffb3b3"))
	names.add_child(line)
	var story := Label.new();story.text = UnitLore.story(type_id);story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;story.add_theme_font_size_override("font_size", 12);story.add_theme_color_override("font_color", ArenaUI.MUTED);names.add_child(story)
	# 시너지: emblem + name; tapping one opens its description.
	if not SynergyCatalog.of(type_id).is_empty():names.add_child(SynergyView.chips(type_id, 12))
	column.add_child(_key_numbers(data))
	var tabs := HBoxContainer.new();tabs.add_theme_constant_override("separation", 6);column.add_child(tabs)
	var pairs: Array = [["ability", "능력"], ["stats", "스탯"]] + ([["status", "상태"]] if subject != null else [])
	for pair in pairs:
		var b := Button.new();b.text = pair[1];b.toggle_mode = true;b.custom_minimum_size.y = ArenaUI.TOUCH;b.size_flags_horizontal = Control.SIZE_EXPAND_FILL;b.set_meta("tab", pair[0]);ArenaUI.tab(b)
		b.add_theme_font_size_override("font_size", 14);b.pressed.connect(_show_tab.bind(pair[0]));tabs.add_child(b);tab_buttons.append(b)
	# Everything below the header scrolls.
	var scroll := ScrollContainer.new();scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER;column.add_child(scroll)
	var pages := VBoxContainer.new();pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL;pages.size_flags_vertical = Control.SIZE_EXPAND_FILL;scroll.add_child(pages)
	var body := VBoxContainer.new();body.size_flags_horizontal = Control.SIZE_EXPAND_FILL;body.size_flags_vertical = Control.SIZE_EXPAND_FILL;body.add_theme_constant_override("separation", 8);pages.add_child(body);info_body = body
	stats_body = VBoxContainer.new();stats_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL;stats_body.add_theme_constant_override("separation", 8);pages.add_child(stats_body)
	status_body = VBoxContainer.new();status_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL;status_body.add_theme_constant_override("separation", 8);pages.add_child(status_body)
	_stat_sections(stats_body, data)
	_ability_page(body)
	# Units on the field (and a swipe to the next member) reopen on the last tab; others start on 능력.
	_show_tab(last_tab if live or has_meta("swapped") else "ability")

func _show_tab(key: String) -> void:
	if subject == null and key == "status":key = "ability"
	last_tab = key
	for b in tab_buttons:b.set_pressed_no_signal(b.get_meta("tab") == key)
	info_body.visible = key == "ability";stats_body.visible = key == "stats";status_body.visible = key == "status"
	if key == "status":_render_status()
	# The page's sections rise in one after another.
	var body: VBoxContainer = info_body if key == "ability" else stats_body if key == "stats" else status_body
	UiMotion.entrance(body.get_children(), "rise")

## Sideways swipe over the sheet (guild members only): the next or previous member, same tab.
func _input(event: InputEvent) -> void:
	if guild == null or member == null or (item_detail != null and item_detail.visible):return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:swipe_from = event.position if panel.get_global_rect().has_point(event.position) else Vector2.INF;return
		if swipe_from == Vector2.INF:return
		var d: Vector2 = event.position - swipe_from;swipe_from = Vector2.INF
		if absf(d.x) > 70 and absf(d.x) > absf(d.y) * 2:_step(-1 if d.x > 0 else 1)
func _step(direction: int) -> void:
	var members: Array = guild.all_members()
	var at: int = members.find(member)
	if members.size() < 2 or at < 0:return
	var next: GuildMemberState = members[posmod(at + direction, members.size())]
	var sheet := UnitInfoSheet.new();sheet.type_id = next.unit_type_id;sheet.stats = guild.member_stats(next);sheet.member = next;sheet.subject = next;sheet.guild = guild;sheet.set_meta("swapped", true)
	closed_reported = true;get_parent().add_child(sheet);queue_free()

## Worn items, one compact row per slot (an empty slot says so); tap an item for its card.
func _gear_rows() -> Array:
	var worn: Array = stats.items if stats != null else []
	var limit: int = maxi(worn.size(), GuildMemberCombatStats.equipment_limit(member) if member != null else worn.size())
	var out: Array = [_heading("장비  %d / %d" % [worn.size(), limit], null)]
	if limit == 0:
		var bare := Label.new();bare.text = "장착한 아이템이 없습니다.";bare.add_theme_font_size_override("font_size", 11);bare.add_theme_color_override("font_color", ArenaUI.MUTED);out.append(bare)
		return out
	var grid := GridContainer.new();grid.columns = 2;grid.add_theme_constant_override("h_separation", 8);grid.add_theme_constant_override("v_separation", 8);out.append(grid)
	for i in range(limit):
		var item: ItemData = worn[i] if i < worn.size() else null
		var row := PanelContainer.new();row.size_flags_horizontal = Control.SIZE_EXPAND_FILL;grid.add_child(row)
		var line := HBoxContainer.new();line.add_theme_constant_override("separation", 8);row.add_child(line)
		if item == null:
			var empty := Control.new();empty.custom_minimum_size = Vector2(40, 40)
			empty.draw.connect(func():
				var box: StyleBoxFlat = ArenaUI.box(Color(0, 0, 0, .25), Color.TRANSPARENT);box.set_corner_radius_all(8);empty.draw_style_box(box, Rect2(Vector2.ZERO, empty.size))
				var c: Vector2 = empty.size * .5;var mark := Color(ArenaUI.MUTED, .5)
				empty.draw_line(c - Vector2(6, 0), c + Vector2(6, 0), mark, 2);empty.draw_line(c - Vector2(0, 6), c + Vector2(0, 6), mark, 2))
			line.add_child(empty)
			var text := Label.new();text.text = "빈 슬롯";text.size_flags_vertical = Control.SIZE_SHRINK_CENTER;text.add_theme_font_size_override("font_size", 12);text.add_theme_color_override("font_color", ArenaUI.MUTED);line.add_child(text)
			continue
		var grade: Color = ItemCatalog.grade_color(item.kind)
		var slot: Button = _item_slot(item);slot.custom_minimum_size = Vector2(40, 40);line.add_child(slot)
		var texts := VBoxContainer.new();texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL;texts.alignment = BoxContainer.ALIGNMENT_CENTER;texts.add_theme_constant_override("separation", 0);line.add_child(texts)
		var name_label := Label.new();name_label.text = item.display_name;name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS;name_label.custom_minimum_size.x = 40;name_label.add_theme_font_override("font", ArenaUI.heading_font());name_label.add_theme_font_size_override("font_size", 12);name_label.add_theme_color_override("font_color", grade.lightened(.3));texts.add_child(name_label)
		var tag := Label.new();tag.text = ItemCatalog.grade_name(item.kind);tag.add_theme_font_size_override("font_size", 11);tag.add_theme_color_override("font_color", ArenaUI.MUTED);texts.add_child(tag)
	return out

## The grade's wave gradient (and from 희귀 up its motes) over the sheet's face, under the content:
## a ColorRect sized to the whole panel inside its outline (again after every container sort,
## which would otherwise squeeze it into the content margins).
func _add_wave(face: Color) -> void:
	var tier: int = UnitRarity.grade(type_id)
	wave = ColorRect.new();wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new();m.shader = ArenaCard.WAVE_SHADER;wave.material = m
	m.set_shader_parameter("face", face);m.set_shader_parameter("tone", Color(ArenaCard.GRADE_TONES.get(tier, Color(0, 0, 0, 0)), .75))
	m.set_shader_parameter("lip", 0.0);m.set_shader_parameter("radius", float(ArenaUI.RADIUS_WINDOW - 2));m.set_shader_parameter("seed", randf() * 50)
	m.set_shader_parameter("speed", 1.0 if UiMotion.enabled else 0.0)
	m.set_shader_parameter("sparkle", float(ArenaCard.GRADE_SPARKLE.get(tier, 0.0)));m.set_shader_parameter("spark_color", UnitRarity.color(type_id).lightened(.35))
	panel.add_child(wave, false, Node.INTERNAL_MODE_FRONT)
	panel.sort_children.connect(_fit_wave);_fit_wave()
func _fit_wave() -> void:
	wave.position = Vector2.ONE;wave.size = panel.size - Vector2(2, 1)
	var m: ShaderMaterial = wave.material
	m.set_shader_parameter("box_size", wave.size);m.set_shader_parameter("face_size", panel.size - Vector2(4, 2))
## A live battle unit's status follows the fight while the 상태 tab is open.
func _process(dt: float) -> void:
	if not live or not is_instance_valid(subject) or status_body == null or not status_body.visible:return
	refresh_wait += dt
	if refresh_wait >= .3:refresh_wait = 0;_render_status()

## Current HP / ultimate / transcendence gauges, then every 상태이상 with its kind, value and a line
## of explanation.
func _render_status() -> void:
	for child in status_body.get_children():status_body.remove_child(child);child.queue_free()
	if live and not is_instance_valid(subject):return
	var data: UnitData = CharacterCatalog.all()[type_id]
	var hp: float = 0;var hp_max: float = 1;var ult = null;var trans = null
	if subject is BattleUnit:
		hp = subject.current_hp;hp_max = subject.max_hp;ult = subject.ultimate_gauge;trans = subject.transcendence_gauge
	elif subject is GuildMemberState:
		hp = subject.current_hp;hp_max = stats.max_hp;ult = subject.ultimate_gauge;trans = subject.transcendence_gauge
	elif subject is EnemyRoomState:
		hp = subject.current_hp;hp_max = subject.max_hp(data);ult = subject.ultimate_gauge
	if data.ultimate_windup < 0:ult = null
	var dead: bool = subject is BattleUnit and not subject.alive
	# Gauges on one card: HP across, 궁극기 and 초월 side by side under it.
	status_body.add_child(_heading("현재 상태" + ("  ·  사망" if dead else ""), null))
	var meters := PanelContainer.new();status_body.add_child(meters)
	var meter_column := VBoxContainer.new();meter_column.add_theme_constant_override("separation", 8);meters.add_child(meter_column)
	meter_column.add_child(_gauge("hp", "HP", hp, hp_max, "%s / %s" % [ArenaUI.number(hp), ArenaUI.number(hp_max)], Color("ff5f6d") if hp < hp_max * .3 else Color("6fdc8c"), 6))
	var pair := HBoxContainer.new();pair.add_theme_constant_override("separation", 12);meter_column.add_child(pair)
	pair.add_child(_gauge("ult_dmg", "궁극기", float(ult) if ult != null else 0.0, 100, "%d%%" % roundi(float(ult)) if ult != null else "없음", Color("ffd36b") if ult != null and float(ult) >= 100 else Color("a77bff"), 4))
	pair.add_child(_gauge("transcend", "초월", float(trans) if trans != null else 0.0, 100, "%d%%" % roundi(float(trans)) if trans != null else "—", Color("ff7fb0"), 4))
	for node in _gear_rows():status_body.add_child(node)
	var rows: Array[Dictionary] = StatusCatalog.collect(subject, stats, type_id)
	status_body.add_child(_heading("상태이상  %d" % rows.size(), null))
	if rows.is_empty():
		var none := Label.new();none.text = "걸려 있는 상태이상이 없습니다.";none.add_theme_font_size_override("font_size", 11);none.add_theme_color_override("font_color", ArenaUI.MUTED);status_body.add_child(none)
	for row in rows:status_body.add_child(_status_row(row.key, row.value))

## A worn item: its icon in a slot framed in its grade colour; a tap shows its card.
func _item_slot(item: ItemData) -> Control:
	var slot := Button.new();slot.custom_minimum_size = Vector2(52, 52);slot.flat = true;slot.focus_mode = Control.FOCUS_NONE;slot.tooltip_text = item.display_name
	var grade: Color = ItemCatalog.grade_color(item.kind)
	slot.draw.connect(func():
		var box: StyleBoxFlat = ArenaUI.box(Color("0c1322"), grade);box.set_border_width_all(2);box.set_corner_radius_all(8)
		slot.draw_style_box(box, Rect2(Vector2.ZERO, slot.size))
		ArenaIcon.draw(slot, slot.size * .5, String(item.kind), slot.size.x * .68, Color.WHITE))
	slot.pressed.connect(func():
		if item_detail == null:
			var layer := CanvasLayer.new();layer.layer = 90;add_child(layer)
			item_detail = CardDetail.new();layer.add_child(item_detail)
		item_detail.open_item(0, item.kind, item))
	return slot

## A gauge: icon and caption on the left, the value on the right in the gauge's colour, the
## gradient bar under them.
func _gauge(icon: String, caption: String, value: float, maximum: float, text: String, tint: Color, bar_h: float = 8) -> Control:
	var bar := Control.new();bar.custom_minimum_size = Vector2(0, 24 + bar_h);bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.draw.connect(func():
		StatGlyph.draw(bar, Vector2(8, 9), icon, 15, tint)
		bar.draw_string(get_theme_default_font(), Vector2(21, 14), caption, HORIZONTAL_ALIGNMENT_LEFT, bar.size.x * .5, 12, ArenaUI.MUTED)
		bar.draw_string(ArenaUI.numbers_font(), Vector2(0, 15), text, HORIZONTAL_ALIGNMENT_RIGHT, bar.size.x, 14, tint.lightened(.25))
		ArenaUI.bar(bar, Rect2(Vector2(0, 21), Vector2(bar.size.x, bar_h)), clampf(value / maxf(.001, maximum), 0, 1), tint, Color(0, 0, 0, .35)))
	return bar

func _status_row(key: StringName, value: String) -> PanelContainer:
	var tint: Color = StatusCatalog.kind_color(key);var e: Array = StatusCatalog.entry(key)
	var card := PanelContainer.new()
	var column := VBoxContainer.new();column.add_theme_constant_override("separation", 2);card.add_child(column)
	var row := HBoxContainer.new();row.add_theme_constant_override("separation", 6);column.add_child(row)
	var glyph := Control.new();glyph.custom_minimum_size = Vector2(18, 18);glyph.draw.connect(func():ArenaIcon.draw(glyph, Vector2(9, 9), e[2], 16, tint));row.add_child(glyph)
	var title := Label.new();title.text = e[0];title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 14);title.add_theme_color_override("font_color", Color("eef1fa"));row.add_child(title)
	row.add_child(_chip(StatusCatalog.kind_label(key), tint))
	var spacer := Control.new();spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL;row.add_child(spacer)
	# A long value (시너지 lines) gets a wrapped line of its own instead of widening the sheet.
	var wide: bool = value.length() > 14
	if not value.is_empty():
		var v := Label.new();v.text = value;v.add_theme_font_override("font", ArenaUI.numbers_font());v.add_theme_font_size_override("font_size", 13 if wide else 15);v.add_theme_color_override("font_color", tint.lightened(.2))
		if wide:v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;column.add_child(v)
		else:row.add_child(v)
	column.add_child(Keywords.label(e[3], 12, ArenaUI.MUTED))
	return card
func _instances(skill: StringName) -> Array:
	return UnitStatTable.instances(type_id).filter(func(d):return d.skill == skill)

## Base stats in groups (생존, 공격, 기타), four to a row; the special stats unfold under them
## with "전체 보기".
func _stat_sections(body: VBoxContainer, data: UnitData) -> void:
	var interval: float = data.attack_interval / stats.attack_speed
	var none: bool = data.attack_interval <= 0 or data.attack_range <= 0
	# Grouped: 생존, 공격, 기타.
	var groups: Array = [
		["생존", Color("7fe0a0"), [["hp", "최대 HP", ArenaUI.number(stats.max_hp)], ["defense", "방어력", ArenaUI.number(stats.defense + stats.armor)], ["armor", "물리 방어력", ArenaUI.number(stats.physical_defense)], ["magic_def", "마법 방어력", ArenaUI.number(stats.magic_defense)], ["evade", "회피", String.num(UnitStatTable.evasion(stats), 1)]]],
		["공격", Color("ff9f68"), [["attack", "공격력", _pct(stats.attack)], ["physical", "물리 피해", str(roundi(stats.physical_damage))], ["magic", "마법 피해", str(roundi(stats.magic_damage))], ["atk_speed", "공격속도", "—" if none else String.num(1.0 / interval, 2)], ["range", "사거리", "—" if none else ArenaUI.number(data.attack_range)], ["crit", "치명타 확률", _pct(stats.crit)], ["crit_dmg", "치명타 피해량", _pct(stats.crit_damage)], ["pierce", "방어력 관통", _pct(stats.defense_pen)]]],
		["기타", Color("8fd0ff"), [["move", "이동속도", ArenaUI.number(stats.speed)], ["luck", "행운", String.num(stats.luck, 1)]]],
	]
	var extra := VBoxContainer.new();extra.add_theme_constant_override("separation", 6);extra.visible = false
	var more := Button.new();more.text = "전체 보기";more.flat = true;more.custom_minimum_size = Vector2(80, 32);more.add_theme_font_size_override("font_size", 12);more.add_theme_color_override("font_color", Color("8fe3ff"))
	more.pressed.connect(func():extra.visible = not extra.visible;more.text = "접기" if extra.visible else "전체 보기")
	for i in range(groups.size()):
		body.add_child(_heading(groups[i][0], more if i == 0 else null, groups[i][1]))
		body.add_child(_grid(groups[i][2]))
	body.add_child(extra)
	var special: Array = [["heal_out", "주는 보호막 및 회복량", _pct(stats.healing_power)], ["heal_in", "받는 보호막 및 회복량", _pct(stats.healing_received)], ["ult_dmg", "궁극기", "+%d" % roundi(float(stats.flat.get(UnitStatTable.ULTIMATE_STAT, 0)))], ["ult_charge", "궁극기 충전률", _pct(stats.ultimate_power)], ["element", "모든 속성", "+%d" % roundi(float(stats.flat.get(UnitStatTable.ELEMENT_STAT, 0)))], ["summon", "소환수 피해", _pct(stats.summon_damage)], ["summon", "소환수 HP", _pct(stats.summon_hp)]]
	var folded: Array = []
	for tag in UnitStatTable.ELEMENTS + UnitStatTable.DAMAGE_TAGS:
		if tag == &"summon":continue
		# 정수 스텟: flat points per tag and element.
		var value: float = float(stats.flat.get(tag, 0))
		(special if not is_zero_approx(value) else folded).append([String(tag), UnitStatTable.TAG_NAMES[tag], "+%d" % roundi(value)])
	# Special stats (all of them, bonuses at 0% included) only after 전체 보기.
	extra.add_child(_heading("특수 스탯", null, Color("c59bff")))
	extra.add_child(_grid(special + folded))
func _pct(value: float) -> String:return "%d%%" % roundi(value * 100)
## The four numbers at a glance: HP, 공격력, 마법 and 물리 피해, each with its icon, its own
## outline and its colour.
func _key_numbers(_data: UnitData) -> Control:
	var items: Array = [["hp", "HP", ArenaUI.number(stats.max_hp), Color("7fe0a0")], ["attack", "공격력", _pct(stats.attack), Color("ffd36b")],
		["magic", "마법", str(roundi(stats.magic_damage)), Color("8fb8ff")], ["physical", "물리", str(roundi(stats.physical_damage)), Color("ff9f68")]]
	var row := HBoxContainer.new();row.add_theme_constant_override("separation", 6)
	for it in items:
		var cell := Control.new();cell.custom_minimum_size = Vector2(0, 44);cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL;row.add_child(cell)
		var tint: Color = it[3]
		cell.draw.connect(func():
			var box: StyleBoxFlat = ArenaUI.box(Color(tint.darkened(.75), .55), Color(tint, .7));box.set_border_width_all(2);box.set_corner_radius_all(10);box.anti_aliasing = true
			cell.draw_style_box(ArenaUI.frame(box, 0), Rect2(Vector2.ZERO, cell.size))
			StatGlyph.draw(cell, Vector2(14, cell.size.y * .5), it[0], 18, tint)
			cell.draw_string(get_theme_default_font(), Vector2(25, 17), it[1], HORIZONTAL_ALIGNMENT_LEFT, cell.size.x - 27, 11, Color(tint, .8))
			cell.draw_string(ArenaUI.numbers_font(), Vector2(25, 35), it[2], HORIZONTAL_ALIGNMENT_LEFT, cell.size.x - 27, 16, tint.lightened(.3)))
	return row
func _heading(text: String, side: Control, tint: Color = Color("a9b6d6")) -> PanelContainer:
	# The same thin colour band as the skill cards' headers, washed in from the left.
	var band := PanelContainer.new();var band_style := StyleBoxEmpty.new();band_style.content_margin_left = 8;band_style.content_margin_right = 4
	band.add_theme_stylebox_override("panel", band_style)
	band.draw.connect(func():_band(band, Rect2(Vector2.ZERO, band.size), 8, Color(tint, .24), Color(tint, 0)))
	var row := HBoxContainer.new();row.custom_minimum_size.y = 24;band.add_child(row)
	var label := Label.new();label.text = text;label.size_flags_horizontal = Control.SIZE_EXPAND_FILL;label.size_flags_vertical = Control.SIZE_SHRINK_CENTER;label.add_theme_font_override("font", ArenaUI.heading_font());label.add_theme_font_size_override("font_size", 12);label.add_theme_color_override("font_color", tint.lightened(.2));row.add_child(label)
	if side != null:row.add_child(side)
	return band
## Stat chips, three to a row.
func _grid(rows: Array) -> GridContainer:
	var grid := GridContainer.new();grid.columns = 3;grid.add_theme_constant_override("h_separation", 6);grid.add_theme_constant_override("v_separation", 6)
	for row in rows:grid.add_child(_stat_chip(row[0], row[1], row[2]))
	return grid
## A stat on the card surface: icon, name (caption) and value.
var chip_style: StyleBox
func _stat_chip(icon: String, caption: String, value: String) -> Control:
	if chip_style == null:
		var flat: StyleBoxFlat = ArenaUI.card_style();flat.set_corner_radius_all(8);chip_style = ArenaUI.frame(flat, .7)
	var chip := Control.new();chip.custom_minimum_size = Vector2(0, 36);chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip.draw.connect(func():
		chip.draw_style_box(chip_style, Rect2(Vector2.ZERO, chip.size))
		StatGlyph.draw(chip, Vector2(15, chip.size.y * .5), icon, 18)
		chip.draw_string(get_theme_default_font(), Vector2(28, 14), caption, HORIZONTAL_ALIGNMENT_LEFT, chip.size.x - 30, 11, ArenaUI.MUTED)
		chip.draw_string(ArenaUI.numbers_font(), Vector2(28, 30), value, HORIZONTAL_ALIGNMENT_LEFT, chip.size.x - 30, 14, ArenaUI.TEXT))
	return chip
## 능력 page: the 행동성향 as round badges in a row (tap one for its description), then the four
## skills down the left edge and the chosen one's card beside them (패시브 first).
## [key, kind, emblem, label colour, tile face, wave tone]: 패시브 white, 기본공격 blue, 궁극기 gold,
## 초월 purple rising into red.
const SKILLS = [[&"passive", "패시브", &"passive", Color("eef2fa"), Color("5d667a"), Color("e8eef8")], [&"basic", "기본공격", &"basic", Color("8fcaff"), Color("1c468e"), Color("5cb2ff")], [&"ultimate", "궁극기", &"ult_dmg", Color("ffd66b"), Color("7a4c0e"), Color("ffcf47")], [&"transcend", "초월 스킬", &"transcend", Color("e9a0dc"), Color("4e2380"), Color("ee3f5c")]]
## Placeholder emblems for the 행동성향 (stat icons) until each has its own art.
const TRAIT_ICONS = {"근접형": &"melee", "대치형": &"range", "후열": &"projectile", "엄호형": &"defense", "방황형": &"move", "고정": &"armor", "의존형": &"heal_out", "회피형": &"evade", "신중형": &"magic_def", "기습형": &"crit", "은둔형": &"dark", "약자멸시": &"targeting", "폴짝": &"wind", "비전투": &"heal_in", "기회주의": &"crit_dmg"}
var skill_tabs: Dictionary = {}
var skill_pages: Dictionary = {}
func _ability_page(body: VBoxContainer) -> void:
	# 행동성향 in a rounded well of the skill card's tone.
	var trait_well := PanelContainer.new();var trait_style: StyleBoxFlat = ArenaUI.box(Color(0, 0, 0, .28), Color(1, 1, 1, .08));trait_style.set_corner_radius_all(ArenaUI.RADIUS_CARD)
	trait_style.content_margin_left = 8;trait_style.content_margin_right = 10;trait_style.content_margin_top = 8;trait_style.content_margin_bottom = 6
	trait_well.add_theme_stylebox_override("panel", trait_style);body.add_child(trait_well)
	var trait_row := HBoxContainer.new();trait_row.add_theme_constant_override("separation", 6);trait_well.add_child(trait_row)
	var caption := Label.new();caption.text = "행동성향";caption.custom_minimum_size.x = 60;caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;caption.add_theme_font_size_override("font_size", 12);caption.add_theme_color_override("font_color", ArenaUI.MUTED);trait_row.add_child(caption)
	var badges := HFlowContainer.new();badges.size_flags_horizontal = Control.SIZE_EXPAND_FILL;badges.add_theme_constant_override("h_separation", 4);badges.add_theme_constant_override("v_separation", 4);trait_row.add_child(badges)
	# 역할 first: what grows most a level.
	badges.add_child(_trait_badge(UnitRole.role_name(type_id), "역할 · " + UnitRole.role_name(type_id), UnitRole.describe(type_id), UnitRole.icon(type_id), UnitRole.color(type_id)))
	for t in TacticalMind.trait_names(CharacterCatalog.all()[type_id]).filter(func(t):return UnitLore.TRAITS.has(t)):
		badges.add_child(_trait_badge(t, t, UnitLore.TRAITS[t], TRAIT_ICONS.get(t, &"stance"), Color("c9d0e6")))
	if member != null:
		var stance: String = ArenaUI.stance(member.stance)
		badges.add_child(_trait_badge(stance, "현재 성향 · " + stance, ArenaUI.STANCE_HELP.get(member.stance, ""), &"stance", Color("8fe3ff")))
	# The skill card's well reaches left round the chosen skill (one shape), and slides to the
	# next one when another is picked.
	var split := HBoxContainer.new();split.size_flags_vertical = Control.SIZE_EXPAND_FILL;split.add_theme_constant_override("separation", 0);body.add_child(split);skill_split = split
	var tabs := VBoxContainer.new();tabs.add_theme_constant_override("separation", 0);split.add_child(tabs);skill_column = tabs
	var pages := PanelContainer.new();pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL;skill_card = pages
	var well := StyleBoxEmpty.new()
	well.content_margin_left = 12;well.content_margin_right = 12;well.content_margin_top = 10;well.content_margin_bottom = 12
	pages.add_theme_stylebox_override("panel", well);split.add_child(pages)
	split.draw.connect(_draw_skill_well);split.sort_children.connect(split.queue_redraw)
	# A long skill scrolls inside the card; the sheet itself stays put.
	var card_scroll := ScrollContainer.new();card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;card_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER;pages.add_child(card_scroll);skill_scroll = card_scroll
	var stack := VBoxContainer.new();stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL;card_scroll.add_child(stack)
	for skill in SKILLS:
		tabs.add_child(_skill_tab(skill))
		var page := _skill_page(skill);stack.add_child(page);skill_pages[skill[0]] = page
	_pick_skill(&"passive", false)
var skill_split: Control
var skill_column: Control
var skill_card: Control
var skill_scroll: ScrollContainer
var chosen_skill: StringName = &""
## The well's tab slides from `well_from` (y in the split) to the chosen skill as `well_t` runs 0 → 1.
var well_from: float = 0
var well_t: float = 1
var well_tween: Tween
func _pick_skill(key: StringName, animate: bool = true) -> void:
	if animate and chosen_skill != &"" and chosen_skill != key and UiMotion.enabled:
		well_from = _well_tab_y();well_t = 0
		if well_tween != null:well_tween.kill()
		well_tween = create_tween();well_tween.tween_method(func(v: float):well_t = v;skill_split.queue_redraw(), 0.0, 1.0, .28)
	chosen_skill = key
	if skill_scroll != null:skill_scroll.scroll_vertical = 0
	for k in skill_pages:
		skill_pages[k].visible = k == key;skill_tabs[k].set_pressed_no_signal(k == key)
		var tile: SkillTile = skill_tabs[k].get_meta("tile")
		var grow: float = 1.0 if k == key else 0.0
		if animate and UiMotion.enabled:create_tween().tween_property(tile, "grow", grow, .24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:tile.grow = grow
	if skill_split != null:skill_split.queue_redraw()
	if animate:UiMotion.entrance([skill_pages[key]], "rise")
## Where the well's tab sits now (y of its top edge in the split).
func _well_tab_y() -> float:
	var target: float = skill_column.position.y + skill_tabs[chosen_skill].position.y
	return lerpf(well_from, target, Motion.out_expo(well_t)) if well_t < 1 else target
## The card's well and its tab round the chosen skill, drawn as one shape: rounded outer corners,
## soft inner fillets where the tab meets the card.
func _draw_skill_well() -> void:
	if chosen_skill == &"" or not skill_tabs.has(chosen_skill):return
	var c: Control = skill_split;var card: Rect2 = Rect2(skill_card.position, skill_card.size)
	var tab_h: float = skill_tabs[chosen_skill].size.y;var y0: float = _well_tab_y()
	var tab := Rect2(Vector2(skill_column.position.x, y0), Vector2(card.position.x - skill_column.position.x, tab_h))
	var r: float = ArenaUI.RADIUS_CARD;var f: float = 8.0
	if card.size.x < r * 2 or card.size.y < r * 2 or tab.size.x < r * 2:return # not laid out yet
	var pts := PackedVector2Array()
	var arc := func(center: Vector2, from: float, to: float, radius: float):
		for i in range(7):pts.append(center + Vector2.from_angle(lerpf(from, to, i / 6.0)) * radius)
	var x0: float = card.position.x;var x1: float = card.end.x;var top: float = card.position.y;var bottom: float = card.end.y
	# Tab top-left, then along its top to the card (a fillet, or straight on when level with it).
	arc.call(Vector2(tab.position.x + r, tab.position.y + r), PI, PI * 1.5, r)
	if tab.position.y > top + r + f:
		arc.call(Vector2(x0 - f, tab.position.y - f), PI * .5, 0.0, f)
		arc.call(Vector2(x0 + r, top + r), PI, PI * 1.5, r)
	arc.call(Vector2(x1 - r, top + r), PI * 1.5, TAU, r)
	arc.call(Vector2(x1 - r, bottom - r), 0.0, PI * .5, r)
	if tab.end.y < bottom - r - f:
		arc.call(Vector2(x0 + r, bottom - r), PI * .5, PI, r)
		arc.call(Vector2(x0 - f, tab.end.y + f), 0.0, -PI * .5, f)
	arc.call(Vector2(tab.position.x + r, tab.end.y - r), PI * .5, PI, r)
	var fill: Color = Color(0, 0, 0, .28)
	c.draw_colored_polygon(pts, fill)
	var outline := pts.duplicate();outline.append(pts[0])
	c.draw_polyline(outline, Color(1, 1, 1, .08), 1.5, true)
## One 행동성향: its emblem in a ring, the name under it.
func _trait_badge(label: String, title: String, text: String, icon: StringName, tint: Color) -> Button:
	var b := Button.new();b.flat = true;b.custom_minimum_size = Vector2(54, 58);b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var font: Font = get_theme_default_font()
	b.draw.connect(func():
		var c := Vector2(b.size.x * .5, 19)
		b.draw_circle(c, 18, Color(tint, .14));b.draw_arc(c, 18, 0, TAU, 40, Color(tint, .7), 2, true)
		StatGlyph.draw(b, c, icon, 21, tint)
		b.draw_string(font, Vector2(0, 53), label, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 11, ArenaUI.TEXT))
	b.pressed.connect(_trait_popup.bind(title, text, icon, tint))
	return b
## The 행동성향 description in a small card over the sheet; any tap closes it.
func _trait_popup(title: String, text: String, icon: StringName, tint: Color) -> void:
	var cover := Control.new();cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);cover.mouse_filter = Control.MOUSE_FILTER_STOP;add_child(cover)
	var dim := ColorRect.new();dim.color = Color(0, 0, .02, .45);dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);dim.mouse_filter = Control.MOUSE_FILTER_IGNORE;cover.add_child(dim)
	cover.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:cover.queue_free())
	var card := PanelContainer.new();var style: StyleBoxFlat = ArenaUI.window_style(Color(tint, .8));style.content_margin_left = 14;style.content_margin_right = 14;style.content_margin_top = 12;style.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", style);card.mouse_filter = Control.MOUSE_FILTER_IGNORE;cover.add_child(card)
	var box := VBoxContainer.new();box.add_theme_constant_override("separation", 8);card.add_child(box)
	var head := HBoxContainer.new();head.add_theme_constant_override("separation", 8);box.add_child(head)
	var glyph := Control.new();glyph.custom_minimum_size = Vector2(28, 28);glyph.draw.connect(func():StatGlyph.draw(glyph, Vector2(14, 14), icon, 24, tint));head.add_child(glyph)
	var name_label := Label.new();name_label.text = title;name_label.add_theme_font_override("font", ArenaUI.heading_font());name_label.add_theme_font_size_override("font_size", 16);name_label.add_theme_color_override("font_color", tint.lightened(.2));head.add_child(name_label)
	var body := Label.new();body.text = text;body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;body.add_theme_font_size_override("font_size", 13);body.add_theme_color_override("font_color", ArenaUI.TEXT);box.add_child(body)
	# The text gets its width up front, so it wraps to its real height and the card hugs it.
	var w: float = minf(320, size.x - 32);body.custom_minimum_size.x = w - 28
	var fit := func():
		if is_instance_valid(card):card.size = Vector2(w, 0);card.size = Vector2(w, card.get_combined_minimum_size().y);card.position = (size - card.size) * .5
	fit.call();fit.call_deferred()
## A skill on the left edge: its tile and kind; the chosen one is larger and lit, the others dim.
func _skill_tab(skill: Array) -> Button:
	var b := Button.new();b.toggle_mode = true;b.flat = true;b.custom_minimum_size = Vector2(80, 78);b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var tint: Color = skill[3]
	var tile := SkillTile.new(skill, 52);tile.mouse_filter = Control.MOUSE_FILTER_IGNORE;b.add_child(tile);b.set_meta("tile", tile)
	var label := Label.new();label.text = skill[1];label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;label.add_theme_font_size_override("font_size", 11);label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(label)
	# The tile grows (40 → 52 px) and brightens as `grow` runs to 1; the name takes the skill's colour.
	var place := func():
		# The name sits right under the tile; tile and name stay centred in the button together.
		var side: float = lerpf(40, 52, tile.grow);var top: float = maxf(0, (b.size.y - side - 13) * .5)
		label.position = Vector2(0, top + side - 3);label.size = Vector2(b.size.x, 15)
		tile.size = Vector2(side, side);tile._fit();tile.position = Vector2((b.size.x - side) * .5, top);tile.modulate = Color(1, 1, 1, lerpf(.6, 1, clampf(tile.grow, 0, 1)))
		label.add_theme_color_override("font_color", ArenaUI.MUTED.lerp(tint, clampf(tile.grow, 0, 1)))
	tile.grown.connect(place);b.resized.connect(place)
	b.pressed.connect(_pick_skill.bind(skill[0]))
	skill_tabs[skill[0]] = b
	return b
## A skill emblem drawn like a unit card: a rounded tile whose face is the cards' wave shader in
## the skill's colours, a darker lip under it, a 2px rim fading down into a deeper shade, and the
## emblem in white with a soft shadow.
class SkillTile extends Control:
	signal grown
	## 0 resting, 1 chosen (the skill list animates it; it may overshoot a little).
	var grow: float = 0:
		set(v):grow = v;grown.emit()
	var skill: Array
	var wave: ColorRect
	func _init(skill_entry: Array, side: float) -> void:
		skill = skill_entry;size = Vector2(side, side);StatGlyph.flat_texture(skill[2])
		wave = ColorRect.new();wave.show_behind_parent = true;wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new();m.shader = ArenaCard.WAVE_SHADER;wave.material = m
		m.set_shader_parameter("face", skill[4]);m.set_shader_parameter("tone", Color(skill[5], .85));m.set_shader_parameter("lip_color", Color(skill[4]).darkened(.55))
		m.set_shader_parameter("seed", randf() * 50);m.set_shader_parameter("speed", 1.0 if UiMotion.enabled else 0.0)
		add_child(wave, false, Node.INTERNAL_MODE_FRONT)
		resized.connect(_fit);_fit()
	func _lip() -> float:return maxf(2, size.y * .07)
	func _radius() -> float:return size.x * .26
	func _fit() -> void:
		var face: Vector2 = size - Vector2(2, 2 + _lip())
		wave.size = size;var m: ShaderMaterial = wave.material
		m.set_shader_parameter("box_size", size);m.set_shader_parameter("face_size", face);m.set_shader_parameter("radius", _radius());m.set_shader_parameter("lip", _lip())
		queue_redraw()
	func _draw() -> void:
		var face := Rect2(Vector2.ONE, size - Vector2(2, 2 + _lip()))
		var rim: Array = ArenaUI.rim_line(face, _radius(), 2, Color(skill[3]).lightened(.15))
		draw_polyline_colors(rim[0], rim[1], 2, true)
		var c: Vector2 = face.get_center();var icon: float = face.size.x * .72
		StatGlyph.draw_flat(self, c + Vector2(0, icon * .05), skill[2], icon, Color(0, 0, 0, .4))
		StatGlyph.draw_flat(self, c, skill[2], icon, Color.WHITE)
## The chosen skill: emblem, its name and kind on top, then the description, its damage instances
## and effects.
func _skill_page(skill: Array) -> VBoxContainer:
	var key: StringName = skill[0];var tint: Color = skill[3]
	var instances: Array = _instances(key);var effects: Array = UnitLore.effects(type_id, key) if key != &"transcend" else []
	var text: String = {&"passive": UnitLore.passive(type_id), &"basic": UnitLore.attack(type_id), &"ultimate": UnitLore.ultimate(type_id), &"transcend": UnitLore.TRANSCENDENCE}[key]
	var lines: PackedStringArray = text.split("\n")
	# A passive's first line is its name; the others are named after their first damage hit.
	var title: String = skill[1]
	# A passive, or an ultimate with no damage line, is titled by the first line of its text.
	if (key == &"passive" or (key == &"ultimate" and instances.is_empty())) and lines.size() > 1:title = lines[0];lines = lines.slice(1)
	elif not instances.is_empty() and not str(instances[0].label).is_empty():title = RegEx.create_from_string(" ?\\(.*\\)").sub(str(instances[0].label), "").replace(" · ", " ")
	# A basic attack written "이름: 요약" shows the name as the title, not twice.
	if key == &"basic" and lines[0].find(": ") in range(1, 13):title = lines[0].get_slice(": ", 0);lines[0] = lines[0].substr(lines[0].find(": ") + 2)
	# An ultimate whose first line is just its name already shown as the title.
	elif lines.size() > 1 and lines[0].strip_edges() == title:lines = lines.slice(1)
	var page := VBoxContainer.new();page.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new();head.add_theme_constant_override("separation", 10);page.add_child(head)
	var emblem := SkillTile.new(skill, 44);emblem.custom_minimum_size = Vector2(44, 44);emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(emblem)
	var names := VBoxContainer.new();names.add_theme_constant_override("separation", 0);names.alignment = BoxContainer.ALIGNMENT_CENTER;names.size_flags_horizontal = Control.SIZE_EXPAND_FILL;head.add_child(names)
	var name_label := Label.new();name_label.text = title;name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;name_label.add_theme_font_override("font", ArenaUI.heading_font());name_label.add_theme_font_size_override("font_size", 16);name_label.add_theme_color_override("font_color", ArenaUI.TEXT);names.add_child(name_label)
	var kind := Label.new();kind.text = skill[1];kind.add_theme_font_size_override("font_size", 11);kind.add_theme_color_override("font_color", tint);names.add_child(kind)
	var rule := ColorRect.new();rule.color = Color(tint, .35);rule.custom_minimum_size.y = 1;page.add_child(rule)
	# "· " lines are one effect each, a little smaller and indented.
	for line in lines:
		var bullet: bool = line.begins_with("· ")
		# 설명 규칙: game terms in their colour with their icon (Keywords).
		var label: RichTextLabel = Keywords.label(line, 12 if bullet else 13, ArenaUI.MUTED if bullet or line == "없음" else Color("eef1fa"))
		if bullet:
			var indent := MarginContainer.new();indent.add_theme_constant_override("margin_left", 6);indent.add_child(label);page.add_child(indent)
		else:page.add_child(label)
	if instances.is_empty() and effects.is_empty():return page
	var list := VBoxContainer.new();list.add_theme_constant_override("separation", 6)
	list.add_child(HSeparator.new())
	for d in instances:list.add_child(_instance_row(d))
	for e in effects:list.add_child(_effect_row(e))
	page.add_child(list)
	return page
## A rounded band filled left to right from `left` to `right`.
func _band(c: CanvasItem, rect: Rect2, radius: float, left: Color, right: Color) -> void:
	var points := PackedVector2Array();var colors := PackedColorArray()
	var centres: Array = [rect.position + Vector2(radius, radius), Vector2(rect.end.x - radius, rect.position.y + radius), rect.end - Vector2(radius, radius), Vector2(rect.position.x + radius, rect.end.y - radius)]
	for k in range(4):
		for i in range(7):points.append(centres[k] + Vector2.from_angle(PI + PI * .5 * (k + i / 6.0)) * radius)
	for p in points:colors.append(left.lerp(right, clampf((p.x - rect.position.x) / maxf(1, rect.size.x), 0, 1)))
	c.draw_polygon(points, colors)
## One damage instance: name, kind and tag chips, "base + N% of the damage stat" and the damage
## expected from the current stats before the target's defense.
func _instance_row(d: Dictionary) -> Control:
	var box := VBoxContainer.new();box.add_theme_constant_override("separation", 3)
	# Name on the left, the expected damage (current stats, 공격력 included) on the right.
	var head := HBoxContainer.new();box.add_child(head)
	var title := Label.new();title.text = d.label;title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 13);title.add_theme_color_override("font_color", Color("eef1fa"));head.add_child(title)
	var formula := Label.new();formula.name = "Formula";formula.add_theme_font_override("font", ArenaUI.numbers_font());formula.add_theme_font_size_override("font_size", 15);formula.add_theme_color_override("font_color", ArenaUI.GOLD)
	formula.text = "특수" if float(d.ratio) <= 0 else "%d" % roundi(UnitStatTable.estimate(d, stats, stats.physical_damage, stats.magic_damage, type_id))
	formula.size_flags_vertical = Control.SIZE_SHRINK_CENTER;head.add_child(formula)
	# 정수 스텟: the chips on their own line, each with the share it counts for
	# ("기본 20", "물리 280%", "범위 60%", "궁극기 60%").
	var line := HFlowContainer.new();line.add_theme_constant_override("h_separation", 4);line.add_theme_constant_override("v_separation", 4);box.add_child(line)
	var c: float = UnitStatTable.coef(type_id, d);var share: String = " %d%%" % roundi(c * 100) if c > 0 else ""
	if float(d.base) > 0:line.add_child(_chip("기본 %d" % roundi(float(d.base)), Color("d8dde8")))
	line.add_child(_chip(UnitStatTable.KIND_NAMES[d.kind] + (" %d%%" % roundi(float(d.ratio) * 100) if float(d.ratio) > 0 else ""), Color("ff9f68") if d.kind == &"physical" else Color("7fb2ff")))
	for tag in d.tags:line.add_child(_chip(UnitStatTable.TAG_NAMES[tag] + share, Color("ffd36b") if tag in UnitStatTable.ELEMENTS else Color("a9b6d6")))
	if d.skill == &"ultimate":line.add_child(_chip("궁극기" + share, Color("c49dff")))
	return box
## One heal / shield / buff / debuff / control effect: its name, a kind chip and the numbers.
const EFFECT_COLORS = {"회복": Color("7fe0a0"), "보호막": Color("8fd0ff"), "강화": Color("ffd36b"), "약화": Color("ff7f8a"), "제어": Color("ffb05e"), "기타": Color("a9b6d6")}
func _effect_row(e: Array) -> Control:
	var box := VBoxContainer.new();box.add_theme_constant_override("separation", 3)
	var line := HFlowContainer.new();line.add_theme_constant_override("h_separation", 4);line.add_theme_constant_override("v_separation", 4);box.add_child(line)
	var title := Label.new();title.text = e[2];title.add_theme_font_size_override("font_size", 13);title.add_theme_color_override("font_color", Color("eef1fa"));line.add_child(title)
	line.add_child(_chip(e[1], EFFECT_COLORS.get(e[1], Color("a9b6d6"))))
	box.add_child(Keywords.label(e[3], 11, ArenaUI.MUTED))
	return box
func _chip(text: String, tint: Color) -> PanelContainer:
	var chip := PanelContainer.new()
	var style: StyleBoxFlat = ArenaUI.box(Color(tint, .14), Color(tint, .6));style.content_margin_left = 6;style.content_margin_right = 6;style.content_margin_top = 1;style.content_margin_bottom = 1
	chip.add_theme_stylebox_override("panel", style)
	var label := Label.new();label.text = text;label.add_theme_font_size_override("font_size", 11);label.add_theme_color_override("font_color", tint);chip.add_child(label)
	return chip
