class_name CardLoadoutPanel
extends VBoxContainer
## 전투 전 카드 선택: shown under the field before deployment in a battle room. Up to
## ArtifactCatalog.loadout_size (StrategyCardTuning.LOADOUT_SIZE; 시선 회피 -1) owned cards go into the slots; cards on cooldown are dimmed with
## "N승 후" and cannot be chosen. Tapping an owned card or a slot opens the large card with 넣기 / 빼기.
## Dragging: the card follows the finger all the way. An owned card let go over the slots goes into the
## nearest one (a card already there and those after it move one slot on); with every slot full it
## goes back to the hand. A slotted card let go below the slots goes into the hand where it was let
## go (the cards there slide aside to make room); let go over the slots it moves to the nearest one.
## A slotted card is not shown in the hand.
## 이전 구성 refills the last confirmed choice (cards gone or on cooldown stay out); 확정 stores the
## choice in the run (card_loadout and last_card_loadout) and hands over to deployment.
## Owned cards start sorted by grade, then 액티브 → 패시브 (then ready first); a card dragged back from
## a slot keeps the place it was let go at. The tabs 전체 / 액티브 / 패시브 filter them. A passive takes a slot like any card and applies for the whole battle.
signal confirmed
var guild: GuildManager
func _size() -> int:return ArtifactCatalog.loadout_size(guild.state) if guild != null else StrategyCardTuning.LOADOUT_SIZE
var chosen: Array[int] = []
## The hand's order (card ids, slotted ones included but not shown).
var hand: Array[int] = []
## A card on its way back to the hand: its new thumb stays hidden until it lands.
var incoming: int = 0
var title: Label
var previous_button: Button
var confirm_button: Button
var slots: HBoxContainer
var owned: HBoxContainer
var owned_scroll: ScrollContainer
var detail: CardDetail
var detail_layer: CanvasLayer
## Owned row filter: &"all", &"active" or &"passive".
var filter: StringName = &"all"
var tabs: Dictionary = {}
## Cards flying between the owned row and the slots.
var flights: Flights
const SLOT := Vector2(60, 86)
const OWNED := Vector2(68, 96)

func _ready() -> void:
	add_theme_constant_override("separation", 4)
	var row := HBoxContainer.new();row.add_theme_constant_override("separation", 6);add_child(row)
	title = Label.new();title.size_flags_horizontal = Control.SIZE_EXPAND_FILL;title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 15);title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER;row.add_child(title)
	previous_button = Button.new();previous_button.text = "이전 구성";previous_button.custom_minimum_size = Vector2(0, ArenaUI.TOUCH);previous_button.add_theme_font_size_override("font_size", 13);ArenaUI.quiet(previous_button);ArenaUI.bind(previous_button, fill_previous);row.add_child(previous_button)
	confirm_button = Button.new();confirm_button.text = "확정";confirm_button.custom_minimum_size = Vector2(96, ArenaUI.TOUCH);ArenaUI.primary(confirm_button);ArenaUI.with_icon(confirm_button, "play", 12, true);ArenaUI.bind(confirm_button, confirm);row.add_child(confirm_button)
	slots = HBoxContainer.new();slots.alignment = BoxContainer.ALIGNMENT_CENTER;slots.add_theme_constant_override("separation", 6);add_child(slots)
	for i in range(_size()):
		var s := CardThumb.new();s.custom_minimum_size = SLOT;s.slot_index = i;s.panel = self;s.pressed.connect(_slot_pressed.bind(i));s.dropped.connect(_slot_dropped.bind(i));slots.add_child(s)
	var tab_row := HBoxContainer.new();tab_row.alignment = BoxContainer.ALIGNMENT_END;tab_row.add_theme_constant_override("separation", 4);add_child(tab_row)
	for key in [&"all", &"active", &"passive"]:
		var tab := Button.new();tab.text = {&"all":"전체", &"active":"액티브", &"passive":"패시브"}[key];tab.toggle_mode = true;tab.custom_minimum_size = Vector2(52, 32)
		ArenaUI.filter(tab);ArenaUI.bind(tab, set_filter.bind(key));tab.custom_minimum_size.y = 32;tab_row.add_child(tab);tabs[key] = tab
	owned_scroll = ScrollContainer.new();owned_scroll.custom_minimum_size.y = OWNED.y + 4;owned_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;owned_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER;add_child(owned_scroll)
	owned = HBoxContainer.new();owned.add_theme_constant_override("separation", 6);owned_scroll.add_child(owned)
	detail_layer = CanvasLayer.new();detail_layer.layer = 70;add_child(detail_layer)
	detail = CardDetail.new();detail_layer.add_child(detail);detail.action_pressed.connect(_detail_action)
	TutorialTargets.add("card_insert_button", detail.action);TutorialTargets.add("card_confirm_button", confirm_button)
	flights = Flights.new();detail_layer.add_child(flights)
	get_viewport().size_changed.connect(_fit);_fit()

## Wide screens (UI rules 0: 900 and up): one centred column instead of spreading to the edges.
func _fit() -> void:
	var wide: bool = get_viewport_rect().size.x >= 900
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER if wide else Control.SIZE_FILL;custom_minimum_size.x = 640 if wide else 0

## Fresh choice for this entry (empty; 이전 구성 refills it).
func open(manager: GuildManager) -> void:
	guild = manager;chosen.clear();hand.clear();render()

## The owned cards a loadout may hold: not consumed, cooldown cards included (shown dimmed).
func _owned() -> Array[StrategyCardInstance]:
	var out: Array[StrategyCardInstance] = []
	for card in guild.state.strategy_cards:
		if not card.consumed and StrategyCardCatalog.get_card(card.kind) != null:out.append(card)
	return out

func render() -> void:
	if guild == null:return
	chosen.assign(chosen.filter(func(id): var c: StrategyCardInstance = guild.state.get_strategy_card(id);return c != null and StrategyCardExecutor.availability(c)))
	if title == null:return
	var limit: int = mini(_size(), _owned().filter(func(c): return StrategyCardExecutor.availability(c)).size())
	title.text = "전략카드 선택  %d / %d" % [chosen.size(), _size()]
	previous_button.disabled = _previous().is_empty() or _previous() == chosen
	for i in range(slots.get_child_count()):
		var s: CardThumb = slots.get_child(i);s.visible = i < _size()
		var id: int = chosen[i] if i < chosen.size() else 0
		var card: StrategyCardInstance = guild.state.get_strategy_card(id) if id != 0 else null
		# (a slot card let go is taken up by the change: no spring back from where it was dropped)
		s.drag = Vector2.ZERO;s.drag_vel = Vector2.ZERO;s.drag_goal = Vector2.ZERO
		s.card_kind = card.kind if card != null else &"";s.card_id = id;s.state = "ready";s.note = "";s.wins = 0;s.locked = i >= maxi(limit, chosen.size());s.queue_redraw()
	# Where each hand card was: after the new layout they slide from there to their new place.
	var was: Dictionary = {}
	for child in owned.get_children():
		if child is CardThumb and child.is_visible_in_tree():was[child.card_id] = child.get_global_rect().position
		owned.remove_child(child);child.queue_free()
	for key in tabs:tabs[key].set_pressed_no_signal(key == filter)
	var cards: Array[StrategyCardInstance] = _owned()
	cards.sort_custom(_before)
	_merge_hand(cards)
	var by_id: Dictionary = {}
	for card in cards:by_id[card.card_id] = card
	var made: Array[CardThumb] = []
	for id in hand:
		var card: StrategyCardInstance = by_id[id]
		var passive: bool = StrategyCardCatalog.get_card(card.kind).passive()
		if id in chosen or filter == &"active" and passive or filter == &"passive" and not passive:continue
		var t := CardThumb.new();t.custom_minimum_size = OWNED;t.panel = self;t.card_kind = card.kind;t.card_id = card.card_id;t.wins = card.wins_left;t.owned_scroll = owned_scroll
		t.hidden_until_land = id == incoming;made.append(t)
		t.state = "waiting" if card.wins_left > 0 else "ready"
		t.note = "%d승 후" % card.wins_left if card.wins_left > 0 else ""
		t.pressed.connect(_owned_pressed.bind(card.card_id));t.dropped.connect(_owned_dropped.bind(card.card_id));owned.add_child(t)
		TutorialTargets.add("loadout_card:%s" % card.kind, t)
	if not was.is_empty() and UiMotion.enabled and is_inside_tree():_slide_hand.call_deferred(was, made)
## Keeps the hand order: cards no longer owned leave it, new ones go in at their sorted place.
func _merge_hand(sorted_cards: Array[StrategyCardInstance]) -> void:
	var ids: Array = sorted_cards.map(func(c):return c.card_id)
	hand.assign(hand.filter(func(id):return id in ids))
	for k in range(ids.size()):
		if ids[k] in hand:continue
		# Before the first card already in the hand that sorts after it.
		var at: int = hand.size()
		for j in range(k + 1, ids.size()):
			if ids[j] in hand:at = hand.find(ids[j]);break
		hand.insert(at, ids[k])
## Once laid out: the hand cards that changed place slide over from where they were.
func _slide_hand(was: Dictionary, made: Array[CardThumb]) -> void:
	await get_tree().process_frame
	for t in made:
		if not is_instance_valid(t) or not was.has(t.card_id):continue
		var d: Vector2 = was[t.card_id] - t.get_global_rect().position
		if d.length() > 1:t.slide = d;t.set_process(true)
## By grade (전설 → 일반, then 특성), then 액티브 before 패시브, ready before waiting, the order
## they were got.
static func _before(a: StrategyCardInstance, b: StrategyCardInstance) -> bool:
	var ra: int = StrategyCardCatalog.grade_order(a.kind);var rb: int = StrategyCardCatalog.grade_order(b.kind)
	if ra != rb:return ra < rb
	var pa: bool = StrategyCardCatalog.get_card(a.kind).passive();var pb: bool = StrategyCardCatalog.get_card(b.kind).passive()
	if pa != pb:return pb
	if a.wins_left != b.wins_left:return a.wins_left < b.wins_left
	return a.card_id < b.card_id
func set_filter(key: StringName) -> void:
	filter = key;render()

## The last confirmed loadout, cards still owned and ready, in its order.
func _previous() -> Array[int]:
	var out: Array[int] = []
	for id in guild.state.last_card_loadout:
		var c: StrategyCardInstance = guild.state.get_strategy_card(id)
		if c != null and StrategyCardExecutor.availability(c) and out.size() < _size():out.append(id)
	return out
func fill_previous() -> void:
	chosen = _previous();render()

## 넣기 (the large card): into the first free slot.
func add(id: int) -> bool:
	return _insert(id, chosen.size(), _owned_rect(id))
## Into slot `at` (the card there and those after it move one slot on), flying from `from`.
func _insert(id: int, at: int, from: Rect2) -> bool:
	var c: StrategyCardInstance = guild.state.get_strategy_card(id)
	if c == null or not StrategyCardExecutor.availability(c) or id in chosen or chosen.size() >= _size():return false
	var before: Dictionary = _slot_rects()
	chosen.insert(clampi(at, 0, chosen.size()), id);render();TutorialEvents.emit("card_slotted", {"card_id": String(c.kind)})
	_land(id, from);_shift(before, id)
	return true
## Out of its slot and back into the hand (just before hand card `before_id` when given, at the end
## for -1, else where it was), flying
## from `from`; the slots close up and the hand cards slide aside to make room.
func remove(id: int, from: Rect2 = Rect2(), before_id: int = 0) -> void:
	var c: StrategyCardInstance = guild.state.get_strategy_card(id);var i: int = chosen.find(id)
	if i < 0:return
	if from.size.x <= 0:from = slots.get_child(i).get_global_rect()
	var before: Dictionary = _slot_rects()
	if before_id != 0 and before_id != id and id in hand:
		hand.erase(id);hand.insert(hand.find(before_id) if before_id in hand else hand.size(), id)
	chosen.erase(id)
	var flying: bool = c != null and UiMotion.enabled and is_instance_valid(flights) and is_inside_tree()
	if flying:incoming = id
	render();incoming = 0
	_shift(before, 0)
	if flying:_fly_home.call_deferred(id, c.kind, from)
## Once the hand is laid out: the card flies into its new place there.
func _fly_home(id: int, kind: StringName, from: Rect2) -> void:
	await get_tree().process_frame
	var back: CardThumb = _owned_thumb(id)
	if back == null:return
	var to: Rect2 = _owned_rect(id)
	if to.size.x <= 0:back.hidden_until_land = false;back.queue_redraw();return
	flights.fly(kind, from, to, back, 0, false)
## Where a card let go at screen x goes in the hand: before the first shown hand card right of it
## (its id), or -1 for the end.
func _hand_place(x: float) -> int:
	for t in owned.get_children():
		if t is CardThumb and not t.is_queued_for_deletion() and t.get_global_rect().get_center().x > x:return t.card_id
	return -1
## Slot `i`'s card to slot `to`, flying from `from` (the others close up / make room).
func _move(i: int, to: int, from: Rect2) -> void:
	var id: int = chosen[i];var before: Dictionary = _slot_rects()
	chosen.remove_at(i);chosen.insert(clampi(to, 0, chosen.size()), id);render()
	_land(id, from);_shift(before, id)
## Each slotted card's screen rect, by card id.
func _slot_rects() -> Dictionary:
	var out: Dictionary = {}
	for i in range(chosen.size()):out[chosen[i]] = slots.get_child(i).get_global_rect()
	return out
## The card `id` flies from `from` into its slot.
func _land(id: int, from: Rect2) -> void:
	var i: int = chosen.find(id);var c: StrategyCardInstance = guild.state.get_strategy_card(id)
	if i < 0 or c == null or from.size.x <= 0 or not is_instance_valid(flights):return
	var slot: CardThumb = slots.get_child(i);slot.hidden_until_land = true;slot.queue_redraw()
	flights.fly(c.kind, from, slot.get_global_rect(), slot, 14)
## The other slotted cards that changed slot slide over to their new one (flat, quick, no burst).
func _shift(before: Dictionary, skip: int) -> void:
	if not is_instance_valid(flights):return
	for i in range(chosen.size()):
		var id: int = chosen[i];var slot: CardThumb = slots.get_child(i)
		if id == skip or not before.has(id) or before[id].position.is_equal_approx(slot.get_global_rect().position):continue
		slot.hidden_until_land = true;slot.queue_redraw()
		flights.fly(guild.state.get_strategy_card(id).kind, before[id], slot.get_global_rect(), slot, 0, false)
## The slot nearest a screen x (across the whole row, empty slots included).
func _nearest_slot(x: float) -> int:
	var best: int = 0;var dist: float = INF
	for i in range(slots.get_child_count()):
		var d: float = absf(slots.get_child(i).get_global_rect().get_center().x - x)
		if d < dist:dist = d;best = i
	return best
## Let go over the slots (or close above / below them).
func _over_slots(at: Vector2) -> bool:
	return at.y < slots.get_global_rect().end.y + 22
func _owned_thumb(id: int) -> CardThumb:
	for t in owned.get_children():
		if t is CardThumb and t.card_id == id and not t.is_queued_for_deletion():return t
	return null
func _owned_rect(id: int) -> Rect2:
	var t: CardThumb = _owned_thumb(id)
	if t == null or not t.is_visible_in_tree():return Rect2()
	var r: Rect2 = t.get_global_rect()
	# Scrolled out of view: it flies from (or to) the row's edge.
	var view: Rect2 = owned_scroll.get_global_rect()
	if r.size.x <= 1:return Rect2(Vector2(view.position.x, view.position.y), OWNED)
	r.position.x = clampf(r.position.x, view.position.x - r.size.x * .5, view.end.x - r.size.x * .5)
	return r

func _owned_pressed(id: int) -> void:
	var c: StrategyCardInstance = guild.state.get_strategy_card(id)
	if c == null:return
	if c.wins_left > 0:detail.open(id, c.kind, "", true, c.wins_left);return
	if id in chosen:detail.open(id, c.kind, "빼기")
	else:detail.open(id, c.kind, "넣기", chosen.size() < _size());TutorialEvents.emit("card_selected", {"card_id": String(c.kind)})
func _slot_pressed(i: int) -> void:
	if i >= chosen.size():return
	var c: StrategyCardInstance = guild.state.get_strategy_card(chosen[i])
	if c != null:detail.open(c.card_id, c.kind, "빼기")
## An owned card let go at `at` (its centre on screen); nothing taken: it springs back to the hand.
func _owned_dropped(at: Vector2, rect: Rect2, id: int) -> void:
	if id in chosen or not _over_slots(at):return
	_insert(id, _nearest_slot(at.x), rect)
## A slotted card let go: below the slots back to the hand, over them to the nearest slot.
func _slot_dropped(at: Vector2, rect: Rect2, i: int) -> void:
	if i >= chosen.size():return
	if not _over_slots(at):remove(chosen[i], rect, _hand_place(at.x))
	else:
		var to: int = mini(_nearest_slot(at.x), chosen.size() - 1)
		if to != i:_move(i, to, rect)
func _detail_action(id: int) -> void:
	if id in chosen:remove(id)
	else:add(id)

## A card was touched: any other card still held by an earlier touch lets go (it glides back).
func let_go_others(by: CardThumb) -> void:
	for row in [slots, owned]:
		for t in row.get_children():
			if t is CardThumb and t != by:t.let_go()
## The choice goes into the run; deployment comes next.
func confirm() -> void:
	guild.state.card_loadout.assign(chosen)
	guild.state.last_card_loadout.assign(chosen)
	confirmed.emit();TutorialEvents.emit("card_selection_confirmed")

## Flying cards: from `from` to `to` (screen rects) in FLY seconds along a raised arc, growing a
## little at the top and tilting; the card it lands on pops.
class Flights extends Control:
	const FLY: float = .32
	var list: Array = []
	## The cards being dragged or gliding back, drawn here over everything (the owned row clips its
	## own children), by the thumb's instance id.
	var held: Dictionary = {}
	func _ready() -> void:mouse_filter = Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	func fly(kind: StringName, from: Rect2, to: Rect2, lands_on, arc: float = 46, burst: bool = true) -> void:
		if not UiMotion.enabled:
			if is_instance_valid(lands_on):lands_on.hidden_until_land = false;lands_on.pop = 1.0;lands_on.queue_redraw()
			return
		list.append({"kind":kind, "from":from, "to":to, "age":0.0, "on":lands_on, "arc":arc, "burst":burst, "tilt":(-.18 if to.position.y < from.position.y else .18) * (1.0 if arc > 0 else 0.0)})
		set_process(true)
	func _process(dt: float) -> void:
		# A dragged card whose thumb is hidden or gone (the panel closed mid-glide) is dropped: this
		# layer does not hide with the panel, so it would stay on the next screen.
		for key in held.keys():
			var by: Object = instance_from_id(key)
			if not is_instance_valid(by) or not by.is_visible_in_tree():held.erase(key)
		for f in list:
			f.age = float(f.age) + dt
			if float(f.age) >= FLY and is_instance_valid(f.on):
				f.on.hidden_until_land = false;f.on.queue_redraw()
				if f.burst:f.on.pop = 1.0;UiBurst.on(f.on, f.on.size * .5, "place", StrategyCardCatalog.color_of(f.kind).lightened(.2))
		list = list.filter(func(f):return float(f.age) < FLY)
		queue_redraw()
		if list.is_empty() and held.is_empty():set_process(false)
	func hold(by: Object, kind: StringName, center: Vector2, size: Vector2, rot: float, grow: float, glow: Color) -> void:
		held[by.get_instance_id()] = {"kind":kind, "center":center, "size":size, "rot":rot, "grow":grow, "glow":glow};queue_redraw();set_process(true)
	func release(by: Object) -> void:
		if held.erase(by.get_instance_id()):queue_redraw()
	func _draw() -> void:
		for h in held.values():
			draw_set_transform(h.center, h.rot, Vector2.ONE * float(h.grow))
			if h.glow.a > 0:VfxArt.glow(self, Vector2.ZERO, h.size.x * .9, h.glow, .35)
			StrategyCardArt.draw(self, Rect2(-h.size * .5, h.size), String(h.kind), "selected")
			draw_set_transform(Vector2.ZERO)
		for f in list:
			var k: float = clampf(float(f.age) / FLY, 0, 1);var e: float = Motion.out_quint(k)
			var a: Rect2 = f.from;var b: Rect2 = f.to
			var c: Vector2 = a.get_center().lerp(b.get_center(), e) + Vector2(0, -float(f.arc) * sin(k * PI))
			var size: Vector2 = a.size.lerp(b.size, e) * (1 + (.18 if float(f.arc) > 0 else 0.0) * sin(k * PI))
			draw_set_transform(c, float(f.tilt) * sin(k * PI), Vector2.ONE)
			StrategyCardArt.draw(self, Rect2(-size * .5, size), String(f.kind), "selected")
		draw_set_transform(Vector2.ZERO)

## A card in a slot or in the owned row (drawn with StrategyCardArt).
class CardThumb extends Control:
	signal pressed
	## Let go after a drag: the card's centre and its rect on screen where the finger left it.
	signal dropped(at: Vector2, rect: Rect2)
	## How far the finger moves before the card lifts (less is a tap).
	const LIFT: float = 10.0
	## Lifted this far the card glows (it is clearly being moved).
	const SWIPE: float = 36.0
	var panel
	## The owned row's scroll: a sideways drag there scrolls the row instead of lifting the card.
	var owned_scroll: ScrollContainer
	## The drag offset (follows the finger, springs back on release), a landing pop, and hidden
	## while a card is still flying in.
	var drag: Vector2 = Vector2.ZERO
	var drag_vel: Vector2 = Vector2.ZERO
	## Where the finger is (drag eases toward it).
	var drag_goal: Vector2 = Vector2.ZERO
	## Moved in the hand: drawn this far from its place, easing to it (the hand making room).
	var slide: Vector2 = Vector2.ZERO
	var held: bool = false
	var dragging: bool = false
	var pop: float = 0
	var hidden_until_land: bool = false
	var card_kind: StringName = &""
	var card_id: int = 0
	var state: String = "ready"
	var note: String = ""
	var locked: bool = false
	var wins: int = 0
	var slot_index: int = -1
	var down: Vector2 = Vector2.INF
	func _ready() -> void:mouse_filter = Control.MOUSE_FILTER_PASS
	func _exit_tree() -> void:
		if panel != null and is_instance_valid(panel.flights):panel.flights.release(self)
	## A card that may be picked up: a slotted card, or a ready owned card not in a slot yet.
	func _movable() -> bool:
		return card_kind != &"" and not hidden_until_land and (slot_index >= 0 or (wins <= 0 and state != "waiting"))
	func _gui_input(event: InputEvent) -> void:
		var press: bool = event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)
		if press and event.pressed:
			down = event.position;held = true;dragging = false;drag_goal = Vector2.ZERO
			if panel != null:panel.let_go_others(self)
		elif press and not event.pressed and down.is_finite():
			var move: Vector2 = event.position - down
			held = false;down = Vector2.INF
			if dragging:
				# The card is where the finger left it: the panel takes it from there (or it springs back).
				dragging = false;drag = move;drag_goal = move;accept_event()
				dropped.emit(get_global_rect().get_center() + move, Rect2(get_global_rect().position + move, size))
			elif move.length() < 12:pressed.emit()
			set_process(true);queue_redraw()
		elif (event is InputEventScreenDrag or event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT) and down.is_finite() and _movable():
			var move: Vector2 = event.position - down
			# In the owned row a mostly sideways drag scrolls the row; anything else lifts the card.
			if not dragging and move.length() >= LIFT and (owned_scroll == null or absf(move.y) >= absf(move.x) * .8):dragging = true
			if dragging:drag_goal = move;accept_event();set_process(true);queue_redraw()
	## Another card was touched: a drag still held here ends and the card glides back to its place.
	func let_go() -> void:
		if not held and not dragging:return
		held = false;dragging = false;down = Vector2.INF;set_process(true);queue_redraw()
	func _process(dt: float) -> void:
		pop = maxf(0, pop - dt * 4)
		slide = slide.lerp(Vector2.ZERO, 1 - exp(-dt * 16)) if slide.length() > .5 else Vector2.ZERO
		if held and dragging:drag = drag.lerp(drag_goal, 1 - exp(-dt * 45)) if UiMotion.enabled else drag_goal
		elif not held and drag != Vector2.ZERO:
			# Let go and not taken: it glides back to its place with a little overshoot.
			if not UiMotion.enabled:drag = Vector2.ZERO
			drag_vel = (drag_vel + (-drag) * 160.0 * dt) * pow(.004, dt);drag += drag_vel * dt
			if drag.length() < .4 and drag_vel.length() < 4:drag = Vector2.ZERO;drag_vel = Vector2.ZERO
		queue_redraw()
		if pop <= 0 and drag == Vector2.ZERO and slide == Vector2.ZERO and not held:set_process(false)
	## A slight lean toward where the finger is heading (the card trails it a little).
	func _tilt() -> float:return clampf((drag_goal.x - drag.x) * .01, -.14, .14) if held else clampf(drag_vel.x * .0008, -.1, .1)
	func _draw() -> void:
		var r := Rect2(Vector2(1, 1), size - Vector2(2, 2))
		# Not dragged (or the card just left this slot): drop any lifted copy on the overlay.
		if (card_kind == &"" or hidden_until_land or drag == Vector2.ZERO) and panel != null and is_instance_valid(panel.flights):panel.flights.release(self)
		if card_kind == &"":
			# An empty slot is a dark well, as every other empty slot (inventory, gear).
			var box: StyleBoxFlat = ArenaUI.box(Color(0, 0, 0, .18 if locked else .3), Color.TRANSPARENT);box.set_corner_radius_all(8);box.set_border_width_all(0)
			draw_style_box(box, r)
			draw_string(get_theme_default_font(), Vector2(0, size.y * .5 + 6), "" if locked else "+", HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(ArenaUI.MUTED, .5))
			return
		if hidden_until_land:return
		var lift: float = clampf(absf(drag.y) / (SWIPE * 2), 0, 1)
		var grow: float = 1 + .08 * lift + .12 * sin(pop * PI)
		var past: bool = absf(drag.y) >= SWIPE
		# Dragged: drawn on the panel's overlay so the row's edge does not cut it; a faint ghost stays.
		var flights = panel.flights if panel != null and is_instance_valid(panel.flights) else null
		if flights != null:
			if drag != Vector2.ZERO:
				flights.hold(self, card_kind, get_global_rect().get_center() + drag, r.size, _tilt(), grow, StrategyCardCatalog.color_of(card_kind) if past else Color(0, 0, 0, 0))
				draw_style_box(ArenaUI.box(Color(1, 1, 1, .03), Color(1, 1, 1, .25)), r);return
			flights.release(self)
		draw_set_transform(size * .5 + drag + slide, _tilt(), Vector2.ONE * grow)
		var rr := Rect2(-r.size * .5, r.size)
		if past:VfxArt.glow(self, Vector2.ZERO, r.size.x * .9, StrategyCardCatalog.color_of(card_kind), .35)
		StrategyCardArt.draw(self, rr, String(card_kind), "selected" if past else state, note, wins)
		draw_set_transform(Vector2.ZERO)
