class_name ItemRewardRow
extends VBoxContainer
## 클리어 보상: the offered rewards (ClearRewards entries: items, strategy cards, gold, tokens, player
## HP, members' HP) as cards with their grade, 보상 받기 and 통계. The cards
## flip in one after another; 영웅 and above burst in their grade colour as they turn, 전설 adds a
## short gold flourish. A tap chooses a card (arms 받기); tapping the chosen card again opens it
## enlarged (items and strategy cards; CardDetail). 받기 takes it. `picked` carries the entry.
signal picked(kind: StringName)
signal stats_requested
## Shows the 통계 button under 아이템 받기 (the battle result page has one).
var with_stats: bool = true
var stats_button: Button
const FLIP: float = Motion.ENTER
const GAP: float = .22
var cards: Array[ArenaCard] = []
var take_button: Button
var detail: CardDetail
var looking: StringName = &""
var looking_index: int = -1
var bursts: Array[Dictionary] = []
var age: float = 0
var flips: Array[Tween] = []

func setup(kinds: Array, chosen: StringName, odds: Dictionary = {}) -> void:
	add_theme_constant_override("separation", 8)
	var title := Label.new();title.text = "보상 · 1개 선택" if chosen == &"" else "보상";title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 14);title.add_theme_color_override("font_color", ArenaUI.GOLD);add_child(title)
	if not odds.is_empty() and chosen == &"":add_child(GradeOddsRow.make(odds))
	var row := HBoxContainer.new();row.add_theme_constant_override("separation", 6);row.alignment = BoxContainer.ALIGNMENT_CENTER;add_child(row)
	for i in range(kinds.size()):
		var kind: StringName = kinds[i];var card := _reward_card(kind);card.name = "reward_%d" % i
		card.custom_minimum_size = Vector2(0, 100);card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.toggle_mode = true;card.selected = chosen == kind;card.set_pressed_no_signal(card.selected)
		# After the pick the cards stay readable: the others just fade and stop taking taps.
		if chosen != &"":card.mouse_filter = Control.MOUSE_FILTER_IGNORE;card.modulate.a = 1.0 if chosen == kind else .45
		ArenaUI.bind(card, _look.bind(i));row.add_child(card);cards.append(card)
	# The chosen card enlarged (second tap).
	var layer := CanvasLayer.new();layer.layer = 70;add_child(layer)
	detail = CardDetail.new();layer.add_child(detail)
	# 통계 and 보상 받기 (armed by tapping a card) on one row. No skip: one reward is always taken.
	var buttons := HBoxContainer.new();buttons.add_theme_constant_override("separation", 8);add_child(buttons)
	take_button = Button.new();take_button.name = "Take";take_button.text = "보상 받기";take_button.custom_minimum_size = Vector2(0, 48);take_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL;ArenaUI.primary(take_button)
	take_button.disabled = true;take_button.visible = chosen == &"";ArenaUI.bind(take_button, func():if looking != &"":_pick(looking))
	stats_button = Button.new();stats_button.name = "Stats";stats_button.text = "통계";stats_button.custom_minimum_size = Vector2(96, 48);ArenaUI.quiet(stats_button)
	stats_button.visible = with_stats;ArenaUI.bind(stats_button, func():stats_requested.emit());buttons.add_child(stats_button);buttons.add_child(take_button)
	if chosen == &"" and UiMotion.enabled:_flip_in()

## Cards turn over one after another (edge-on to face up); a high grade bursts as it lands.
func _flip_in() -> void:
	for i in range(cards.size()):
		var card: ArenaCard = cards[i];card.modulate.a = 0
		card.resized.connect(func():card.pivot_offset = card.size * .5)
		var t := create_tween();t.tween_interval(i * GAP);flips.append(t)
		t.tween_callback(func():card.pivot_offset = card.size * .5;card.scale = Vector2(0, 1);card.modulate.a = 1)
		Motion.enter_curve(t.tween_property(card, "scale", Vector2.ONE, FLIP))
		var grade: StringName = card.item_grade
		if ItemTuning.GRADES.find(grade) >= ItemTuning.GRADES.find(&"epic"):
			t.tween_callback(_burst.bind(card, grade))
	set_process(true)
## The burst is drawn by a layer inside the card, above it and its neighbours, without taking taps.
func _burst(card: ArenaCard, grade: StringName) -> void:
	var fx := Control.new();fx.mouse_filter = Control.MOUSE_FILTER_IGNORE;fx.z_index = 5;card.add_child(fx)
	var b: Dictionary = {"fx":fx, "color":ItemTuning.GRADE_COLORS[grade], "age":0.0, "gold":grade == &"legendary", "size":card.size}
	fx.draw.connect(_draw_burst.bind(b));bursts.append(b)
	set_process(true)
func _process(dt: float) -> void:
	age += dt
	for b in bursts:
		b.age = float(b.age) + dt
		if float(b.age) >= (1.1 if b.gold else .7):b.fx.queue_free()
		else:b.fx.queue_redraw()
	bursts = bursts.filter(func(b):return float(b.age) < (1.1 if b.gold else .7))
	if bursts.is_empty() and age > cards.size() * GAP + FLIP + .1:set_process(false)
func _draw_burst(b: Dictionary) -> void:
	var overlay: Control = b.fx
	if true:
		var t: float = float(b.age) / (1.1 if b.gold else .7);var at: Vector2 = b.size * .5;var col: Color = b.color;var fade: float = 1 - t
		VfxArt.glow(overlay, at, 70 + 50 * t, col, .55 * fade)
		overlay.draw_arc(at, 30 + 90 * Motion.out_expo(t), 0, TAU, 48, Color(col, .8 * fade), 3, true)
		for k in range(10):
			var dir := Vector2.from_angle(k * TAU / 10 + .3);overlay.draw_line(at + dir * (24 + 40 * t), at + dir * (40 + 80 * t), Color(col.lightened(.3), .7 * fade), 2, true)
		if b.gold:
			# 전설: a gold glint sweeps across the card and sparks rise.
			var size: Vector2 = b.size;var x: float = lerpf(-size.x * .6, size.x * .6, Motion.out_quint(minf(1, t * 1.6)))
			overlay.draw_line(at + Vector2(x - 12, -size.y * .45), at + Vector2(x + 12, size.y * .45), Color(1, .95, .7, .7 * fade), 6, true)
			for k in range(8):
				var s: float = fposmod(k * .37 + t, 1.0);overlay.draw_circle(at + Vector2((k - 3.5) * size.x / 8, size.y * (.4 - s)), 2.5 * fade + 1, Color(1, .9, .5, fade))

## One reward as a card: an item (grade frame, effect), a strategy card (the card itself) or an
## amount (its icon, "골드 +350", the grade).
static func _reward_card(entry: StringName) -> ArenaCard:
	var card := ArenaCard.new();card.card_type = "product";card.set_meta("reward", entry)
	var r: Dictionary = ClearRewards.parse(entry);var grade: StringName = ClearRewards.grade(entry)
	card.title = ClearRewards.title(entry);card.text = card.title;card.kind = ClearRewards.icon(entry)
	match r.type:
		&"item":
			var data: ItemData = ItemCatalog.get_item(r.value)
			card.slot_kind = "item";card.tag_text = "소모품" if data.consumable else ItemCatalog.grade_name(r.value) + " 아이템"
			card.item_grade = data.grade if not data.consumable else &"";card.rarity = ItemCatalog.grade_color(r.value) if not data.consumable else Color(0, 0, 0, 0)
		# A strategy card: its icon and name like the others (no rule text), tagged 전략카드.
		&"card":card.slot_kind = "item";card.tag_text = "전략카드"
		_:
			card.slot_kind = "item";card.tag_text = ItemTuning.GRADE_NAMES.get(grade, "");card.item_grade = grade;card.rarity = ItemTuning.GRADE_COLORS.get(grade, Color(0, 0, 0, 0))
	return card

## First tap: choose the card and arm 받기; a second tap on it: the card enlarged.
func _look(index: int) -> void:
	# A tap while the cards are still turning skips to the end.
	if flips.any(func(t: Tween):return t.is_valid() and t.is_running()):
		for t in flips:
			if t.is_valid():t.custom_step(10.0)
		cards[index].set_pressed_no_signal(false);return
	var kind: StringName = cards[index].get_meta("reward")
	if looking_index == index:
		var r: Dictionary = ClearRewards.parse(kind)
		if r.type == &"item":detail.open_item(0, r.value, ItemCatalog.get_item(r.value))
		elif r.type == &"card":detail.open(0, r.value)
	looking = kind;looking_index = index
	for i in range(cards.size()):cards[i].selected = i == index;cards[i].set_pressed_no_signal(cards[i].selected);cards[i].queue_redraw()
	take_button.disabled = false;take_button.text = "보상 받기 · " + ClearRewards.title(kind)
func _pick(kind: StringName) -> void:
	picked.emit(kind)
