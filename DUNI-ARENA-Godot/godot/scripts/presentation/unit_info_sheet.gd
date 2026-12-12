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
## a faint wash from the bottom and rising motes in the rarity's colour. Opened with the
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
## Background motes rising in the rarity's colour: [x 0-1, height risen, speed, size, length].
var motes: Array = []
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
	return subject is EnemyRoomState or subject is BattleUnit and subject.team != 0 or stats != null and stats.level >= 0

## Shows the sheet over `host`'s window. `stats`/`member` add the member's own numbers and
## level; without them the unit's base numbers are shown.
static func open(host: Node, unit_type: int, unit_stats: UnitCombatStats = null, unit_member: GuildMemberState = null, unit_subject = null, unit_guild: GuildManager = null) -> UnitInfoSheet:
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
	panel.draw.connect(_draw_backdrop)
	for i in range(18):motes.append(_mote(randf()))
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
	var w: float = minf(560, view.x);var h: float = minf(view.y * .84, 760)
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
	if stats == null:stats = UnitCombatStats.from_table(data)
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
	var pages := VBoxContainer.new();pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL;scroll.add_child(pages)
	var body := VBoxContainer.new();body.size_flags_horizontal = Control.SIZE_EXPAND_FILL;body.add_theme_constant_override("separation", 8);pages.add_child(body);info_body = body
	stats_body = VBoxContainer.new();stats_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL;stats_body.add_theme_constant_override("separation", 8);pages.add_child(stats_body)
	status_body = VBoxContainer.new();status_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL;status_body.add_theme_constant_override("separation", 8);pages.add_child(status_body)
	_stat_sections(stats_body, data)
	var traits: Array = TacticalMind.trait_names(data).filter(func(t):return UnitLore.TRAITS.has(t))
	var trait_text: String = "\n".join(traits.map(func(t):return "[b]%s[/b]  %s" % [t, UnitLore.TRAITS[t]]))
	if member != null:trait_text += "\n[color=#8fe3ff]현재 성향 · %s[/color]  %s" % [ArenaUI.stance(member.stance), ArenaUI.STANCE_HELP.get(member.stance, "")]
	body.add_child(_section("guild", "행동성향", trait_text, Color("8fe3ff")))
	body.add_child(_section("battle", "기본공격", UnitLore.attack(type_id), Color("f3d48e"), _instances(&"basic"), UnitLore.effects(type_id, &"basic")))
	body.add_child(_section("evade", "패시브", UnitLore.passive(type_id), Color("9fe08a"), _instances(&"passive"), UnitLore.effects(type_id, &"passive")))
	body.add_child(_section("charge", "궁극기", UnitLore.ultimate(type_id), Color("c49dff"), _instances(&"ultimate"), UnitLore.effects(type_id, &"ultimate")))
	body.add_child(_section("star", "초월 스킬", UnitLore.TRANSCENDENCE, Color("ff9ec4"), _instances(&"transcend")))
	# Units on the field (and a swipe to the next member) reopen on the last tab; others start on 능력.
	_show_tab(last_tab if live or has_meta("swapped") else "ability")

func _show_tab(key: String) -> void:
	if subject == null and key == "status":key = "ability"
	last_tab = key
	for b in tab_buttons:b.set_pressed_no_signal(b.get_meta("tab") == key)
	info_body.visible = key == "ability";stats_body.visible = key == "stats";status_body.visible = key == "status"
	if key == "status":_render_status()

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

## Behind the content: a faint wash of the rarity's colour from the bottom and motes of it rising
## from the bottom, fading as they go.
func _mote(progress: float) -> Array:
	return [randf(), progress, randf_range(18, 38), randf_range(1.2, 2.6), randf_range(.45, .8)]
var shade: StyleBoxFlat
func _draw_backdrop() -> void:
	var rect := Rect2(Vector2.ZERO, panel.size);var col: Color = UnitRarity.color(type_id)
	# The wash rises from the bottom edge (the sheet's square side) over its lower half.
	var top: float = rect.size.y * .5
	panel.draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(rect.size.x, top), rect.end, Vector2(0, rect.size.y)]), PackedColorArray([Color(col, 0), Color(col, 0), Color(col, .08), Color(col, .08)]))
	# Darker toward the top: a shade fading down over the upper half, inside the rounded top corners.
	if shade == null:
		shade = StyleBoxFlat.new();shade.draw_center = false;shade.border_blend = true;shade.bg_color = Color(0, 0, 0, 0);shade.border_color = Color(0, 0, 0, .32)
		shade.corner_radius_top_left = ArenaUI.RADIUS_WINDOW - 2;shade.corner_radius_top_right = ArenaUI.RADIUS_WINDOW - 2
	var inner: Rect2 = rect.grow(-2);shade.border_width_top = int(inner.size.y * .5);panel.draw_style_box(shade, inner)
	for m in motes:
		var risen: float = m[1];var fade: float = sin(clampf(risen / m[4], 0, 1) * PI)
		if fade <= 0:continue
		var at := Vector2(16 + m[0] * (rect.size.x - 32), rect.size.y - risen * rect.size.y)
		panel.draw_circle(at, m[3] * 2.2, Color(col, .06 * fade));panel.draw_circle(at, m[3], Color(col.lightened(.3), .5 * fade))
## A live battle unit's status follows the fight while the 상태 tab is open.
func _process(dt: float) -> void:
	if UiMotion.enabled and panel != null:
		for i in range(motes.size()):
			var m: Array = motes[i];m[1] += dt * m[2] / maxf(1, panel.size.y)
			if m[1] > m[4]:motes[i] = _mote(0)
		panel.queue_redraw()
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
	meter_column.add_child(_gauge("heart", "HP", hp, hp_max, "%s / %s" % [ArenaUI.number(hp), ArenaUI.number(hp_max)], Color("ff5f6d") if hp < hp_max * .3 else Color("6fdc8c"), 6))
	var pair := HBoxContainer.new();pair.add_theme_constant_override("separation", 12);meter_column.add_child(pair)
	pair.add_child(_gauge("charge", "궁극기", float(ult) if ult != null else 0.0, 100, "%d%%" % roundi(float(ult)) if ult != null else "없음", Color("ffd36b") if ult != null and float(ult) >= 100 else Color("a77bff"), 4))
	pair.add_child(_gauge("star", "초월", float(trans) if trans != null else 0.0, 100, "%d%%" % roundi(float(trans)) if trans != null else "—", Color("ff7fb0"), 4))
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
		ArenaIcon.draw(bar, Vector2(8, 9), icon, 15, tint)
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
	var text := Label.new();text.text = e[3];text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;text.add_theme_font_size_override("font_size", 12);text.add_theme_color_override("font_color", ArenaUI.MUTED);column.add_child(text)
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
		["생존", Color("7fe0a0"), [["heart", "최대 HP", ArenaUI.number(stats.max_hp)], ["shield", "방어력", ArenaUI.number(stats.defense + stats.armor)], ["leatherArmor", "물리 방어력", ArenaUI.number(stats.physical_defense)], ["defense", "마법 방어력", ArenaUI.number(stats.magic_defense)], ["evade", "회피", String.num(UnitStatTable.evasion(stats), 1)]]],
		["공격", Color("ff9f68"), [["woodSword", "공격력", _pct(stats.attack)], ["woodSword", "물리 피해", ArenaUI.number(stats.physical_damage)], ["staff", "마법 피해", ArenaUI.number(stats.magic_damage)], ["hawkFeather", "공격속도", "—" if none else String.num(1.0 / interval, 2)], ["flag", "사거리", "—" if none else ArenaUI.number(data.attack_range)], ["redThorn", "치명타 확률", _pct(stats.crit)], ["fang", "치명타 피해량", _pct(stats.crit_damage)]]],
		["기타", Color("8fd0ff"), [["boots", "이동속도", ArenaUI.number(stats.speed)], ["wheel_fortune", "행운", String.num(stats.luck, 1)]]],
	]
	var extra := VBoxContainer.new();extra.add_theme_constant_override("separation", 6);extra.visible = false
	var more := Button.new();more.text = "전체 보기";more.flat = true;more.custom_minimum_size = Vector2(80, 32);more.add_theme_font_size_override("font_size", 12);more.add_theme_color_override("font_color", Color("8fe3ff"))
	more.pressed.connect(func():extra.visible = not extra.visible;more.text = "접기" if extra.visible else "전체 보기")
	for i in range(groups.size()):
		body.add_child(_heading(groups[i][0], more if i == 0 else null, groups[i][1]))
		body.add_child(_grid(groups[i][2]))
	body.add_child(extra)
	var special: Array = [["warmNecklace", "주는 치유량", _pct(stats.healing_power)], ["greenNecklace", "받는 치유량", _pct(stats.healing_received)], ["charge", "궁극기 피해량", _pct(stats.ult_damage)], ["currentOrb", "궁극기 충전률", _pct(stats.ultimate_power)], ["ether", "속성 피해", _pct(stats.element_power)], ["fang", "소환수 피해", _pct(stats.summon_damage)], ["heart", "소환수 HP", _pct(stats.summon_hp)]]
	var folded: Array = []
	for tag in UnitStatTable.ELEMENTS + UnitStatTable.DAMAGE_TAGS:
		if tag == &"summon":continue
		var value: float = float(stats.element_bonus.get(tag, 0)) + float(stats.tag_bonus.get(tag, 0))
		(special if not is_zero_approx(value) else folded).append(["ether" if tag in UnitStatTable.ELEMENTS else "dragonHeart", UnitStatTable.TAG_NAMES[tag] + " 피해", "+" + _pct(value)])
	# Special stats (all of them, bonuses at 0% included) only after 전체 보기.
	extra.add_child(_heading("특수 스탯", null, Color("c59bff")))
	extra.add_child(_grid(special + folded))
func _pct(value: float) -> String:return "%d%%" % roundi(value * 100)
## The four numbers at a glance: HP, 공격력, 마법 and 물리 피해, each with its icon, its own
## outline and its colour.
func _key_numbers(_data: UnitData) -> Control:
	var items: Array = [["heart", "HP", ArenaUI.number(stats.max_hp), Color("7fe0a0")], ["battle", "공격력", _pct(stats.attack), Color("ffd36b")],
		["staff", "마법", ArenaUI.number(stats.magic_damage), Color("8fb8ff")], ["woodSword", "물리", ArenaUI.number(stats.physical_damage), Color("ff9f68")]]
	var row := HBoxContainer.new();row.add_theme_constant_override("separation", 6)
	for it in items:
		var cell := Control.new();cell.custom_minimum_size = Vector2(0, 44);cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL;row.add_child(cell)
		var tint: Color = it[3]
		cell.draw.connect(func():
			var box: StyleBoxFlat = ArenaUI.box(Color(tint.darkened(.75), .55), Color(tint, .7));box.set_border_width_all(2);box.set_corner_radius_all(10);box.anti_aliasing = true
			cell.draw_style_box(ArenaUI.frame(box, 0), Rect2(Vector2.ZERO, cell.size))
			ArenaIcon.draw(cell, Vector2(13, cell.size.y * .5), it[0], 15, tint)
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
		ArenaIcon.draw(chip, Vector2(14, chip.size.y * .5), icon, 14, Color.WHITE)
		chip.draw_string(get_theme_default_font(), Vector2(28, 14), caption, HORIZONTAL_ALIGNMENT_LEFT, chip.size.x - 30, 11, ArenaUI.MUTED)
		chip.draw_string(ArenaUI.numbers_font(), Vector2(28, 30), value, HORIZONTAL_ALIGNMENT_LEFT, chip.size.x - 30, 14, ArenaUI.TEXT))
	return chip
## A titled card: icon, coloured title, wrapped text (BBCode allowed); with damage instances, a
## "자세히 보기" toggle unfolds one row per instance.
func _section(icon: String, title: String, text: String, tint: Color, instances: Array = [], effects: Array = []) -> PanelContainer:
	# The card (the common card surface) holds, inside its margin, a header band (icon, name,
	# 자세히 보기) washed in the skill's colour from the left and the text on a darker well.
	var card := PanelContainer.new()
	var stack := VBoxContainer.new();stack.add_theme_constant_override("separation", 4);card.add_child(stack)
	var band := PanelContainer.new();var band_style := StyleBoxEmpty.new()
	band_style.content_margin_left = 8;band_style.content_margin_right = 4;band_style.content_margin_top = 0;band_style.content_margin_bottom = 0
	band.add_theme_stylebox_override("panel", band_style);stack.add_child(band)
	band.draw.connect(func():_band(band, Rect2(Vector2.ZERO, band.size), 8, Color(tint, .28), Color(tint, 0)))
	var well := PanelContainer.new();var well_style: StyleBoxFlat = ArenaUI.box(Color(0, 0, 0, .28), Color.TRANSPARENT);well_style.set_border_width_all(0)
	well_style.set_corner_radius_all(8)
	well_style.content_margin_left = 10;well_style.content_margin_right = 10;well_style.content_margin_top = 8;well_style.content_margin_bottom = 8
	well.add_theme_stylebox_override("panel", well_style);stack.add_child(well)
	var column := VBoxContainer.new();column.add_theme_constant_override("separation", 4);well.add_child(column)
	var row := HBoxContainer.new();row.add_theme_constant_override("separation", 8);row.custom_minimum_size.y = 24;band.add_child(row)
	var glyph := Control.new();glyph.custom_minimum_size = Vector2(20, 20);glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	glyph.draw.connect(func():ArenaIcon.draw(glyph, Vector2(10, 10), icon, 18, tint));row.add_child(glyph)
	var heading := Label.new();heading.text = title;heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER;heading.add_theme_font_override("font", ArenaUI.heading_font());heading.add_theme_font_size_override("font_size", 14);heading.add_theme_color_override("font_color", tint);row.add_child(heading)
	# Plain wrapped labels: a fitted RichTextLabel reported too little height for long texts, so
	# the end of the sheet could not be scrolled to. "[b]x[/b]" marks a line's bold lead-in and
	# "[color=#rrggbb]...[/color]" a coloured line.
	# The first line is the summary; "· " lines are one effect each, a little smaller and indented.
	for line in text.split("\n"):
		var tint_line: Color = Color("eef1fa")
		var plain: String = line
		var colour := RegEx.create_from_string("^\\[color=(#[0-9a-fA-F]{6})\\](.*?)\\[/color\\](.*)$").search(plain)
		if colour != null:tint_line = Color(colour.get_string(1));plain = colour.get_string(2) + colour.get_string(3)
		plain = plain.replace("[b]", "").replace("[/b]", " ·")
		var bullet: bool = plain.begins_with("· ")
		if plain == "없음":tint_line = ArenaUI.MUTED
		var label := Label.new();label.text = plain;label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_font_size_override("font_size", 12);label.add_theme_color_override("font_color", ArenaUI.MUTED if bullet else tint_line)
		if bullet:
			var indent := MarginContainer.new();indent.add_theme_constant_override("margin_left", 6);indent.add_child(label);column.add_child(indent)
		else:column.add_child(label)
	if instances.is_empty() and effects.is_empty():return card
	var heading_spacer := Control.new();heading_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL;row.add_child(heading_spacer)
	var list := VBoxContainer.new();list.visible = false;list.add_theme_constant_override("separation", 6);column.add_child(list)
	list.add_child(HSeparator.new())
	for d in instances:list.add_child(_instance_row(d))
	for e in effects:list.add_child(_effect_row(e))
	var more := Button.new();more.text = "자세히 보기";more.flat = true;more.custom_minimum_size = Vector2(88, 24);more.add_theme_font_size_override("font_size", 12);more.add_theme_color_override("font_color", tint)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:more.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	more.pressed.connect(func():list.visible = not list.visible;more.text = "접기" if list.visible else "자세히 보기")
	row.add_child(more)
	return card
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
	var line := HFlowContainer.new();line.add_theme_constant_override("h_separation", 4);line.add_theme_constant_override("v_separation", 4);box.add_child(line)
	var title := Label.new();title.text = d.label;title.add_theme_font_size_override("font_size", 13);title.add_theme_color_override("font_color", Color("eef1fa"));line.add_child(title)
	line.add_child(_chip(UnitStatTable.KIND_NAMES[d.kind], Color("ff9f68") if d.kind == &"physical" else Color("7fb2ff")))
	for tag in d.tags:line.add_child(_chip(UnitStatTable.TAG_NAMES[tag], Color("ffd36b") if tag in UnitStatTable.ELEMENTS else Color("a9b6d6")))
	var stat_name: String = UnitStatTable.KIND_NAMES[d.kind] + " 피해"
	var parts: Array = []
	if d.base > 0:parts.append(ArenaUI.number(d.base))
	if d.ratio > 0:parts.append("%s의 %d%%" % [stat_name, roundi(d.ratio * 100)])
	var formula := Label.new();formula.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;formula.add_theme_font_size_override("font_size", 11);formula.add_theme_color_override("font_color", ArenaUI.MUTED)
	formula.text = "%s  →  예상 %d" % [" + ".join(parts), roundi(UnitStatTable.estimate(d, stats, stats.physical_damage, stats.magic_damage))]
	box.add_child(formula)
	return box
## One heal / shield / buff / debuff / control effect: its name, a kind chip and the numbers.
const EFFECT_COLORS = {"회복": Color("7fe0a0"), "보호막": Color("8fd0ff"), "강화": Color("ffd36b"), "약화": Color("ff7f8a"), "제어": Color("ffb05e"), "기타": Color("a9b6d6")}
func _effect_row(e: Array) -> Control:
	var box := VBoxContainer.new();box.add_theme_constant_override("separation", 3)
	var line := HFlowContainer.new();line.add_theme_constant_override("h_separation", 4);line.add_theme_constant_override("v_separation", 4);box.add_child(line)
	var title := Label.new();title.text = e[2];title.add_theme_font_size_override("font_size", 13);title.add_theme_color_override("font_color", Color("eef1fa"));line.add_child(title)
	line.add_child(_chip(e[1], EFFECT_COLORS.get(e[1], Color("a9b6d6"))))
	var detail := Label.new();detail.text = e[3];detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;detail.add_theme_font_size_override("font_size", 11);detail.add_theme_color_override("font_color", ArenaUI.MUTED);box.add_child(detail)
	return box
func _chip(text: String, tint: Color) -> PanelContainer:
	var chip := PanelContainer.new()
	var style: StyleBoxFlat = ArenaUI.box(Color(tint, .14), Color(tint, .6));style.content_margin_left = 6;style.content_margin_right = 6;style.content_margin_top = 1;style.content_margin_bottom = 1
	chip.add_theme_stylebox_override("panel", style)
	var label := Label.new();label.text = text;label.add_theme_font_size_override("font_size", 11);label.add_theme_color_override("font_color", tint);chip.add_child(label)
	return chip
