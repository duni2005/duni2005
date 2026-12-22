class_name CardLoadoutPanel
extends VBoxContainer
## 전투 전 카드 선택: shown under the field before deployment in a battle room. Up to
## StrategyCardTuning.LOADOUT_SIZE owned cards go into the slots; cards on cooldown are dimmed with
## "N승 후" and cannot be chosen. Tapping an owned card or a slot opens the large card with 넣기 / 빼기;
## swiping an owned card up puts it in, swiping a slotted card down takes it out.
## 이전 구성 refills the last confirmed choice (cards gone or on cooldown stay out); 확정 stores the
## choice in the run (card_loadout and last_card_loadout) and hands over to deployment.
## Owned cards are sorted by grade, then 액티브 → 패시브 (then ready first); the tabs 전체 / 액티브 / 패시브 filter
## them. A passive takes a slot like any card and applies for the whole battle.
signal confirmed
var guild: GuildManager
var chosen: Array[int] = []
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
	for i in range(StrategyCardTuning.LOADOUT_SIZE):
		var s := CardThumb.new();s.custom_minimum_size = SLOT;s.slot_index = i;s.panel = self;s.pressed.connect(_slot_pressed.bind(i));s.swiped.connect(_slot_swiped.bind(i));slots.add_child(s)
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
	guild = manager;chosen.clear();render()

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
	var limit: int = mini(StrategyCardTuning.LOADOUT_SIZE, _owned().filter(func(c): return StrategyCardExecutor.availability(c)).size())
	title.text = "전략카드 선택  %d / %d" % [chosen.size(), StrategyCardTuning.LOADOUT_SIZE]
	previous_button.disabled = _previous().is_empty() or _previous() == chosen
	for i in range(slots.get_child_count()):
		var s: CardThumb = slots.get_child(i)
		var id: int = chosen[i] if i < chosen.size() else 0
		var card: StrategyCardInstance = guild.state.get_strategy_card(id) if id != 0 else null
		s.card_kind = card.kind if card != null else &"";s.card_id = id;s.state = "ready";s.note = "";s.wins = 0;s.locked = i >= maxi(limit, chosen.size());s.queue_redraw()
	for child in owned.get_children():owned.remove_child(child);child.queue_free()
	for key in tabs:tabs[key].set_pressed_no_signal(key == filter)
	var cards: Array[StrategyCardInstance] = _owned()
	cards.sort_custom(_before)
	for card in cards:
		var passive: bool = StrategyCardCatalog.get_card(card.kind).passive()
		if filter == &"active" and passive or filter == &"passive" and not passive:continue
		var t := CardThumb.new();t.custom_minimum_size = OWNED;t.panel = self;t.card_kind = card.kind;t.card_id = card.card_id;t.wins = card.wins_left
		t.state = "waiting" if card.wins_left > 0 else "chosen" if card.card_id in chosen else "ready"
		t.note = "%d승 후" % card.wins_left if card.wins_left > 0 else ""
		t.pressed.connect(_owned_pressed.bind(card.card_id));t.swiped.connect(_owned_swiped.bind(card.card_id));owned.add_child(t)
		TutorialTargets.add("loadout_card:%s" % card.kind, t)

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
		if c != null and StrategyCardExecutor.availability(c) and out.size() < StrategyCardTuning.LOADOUT_SIZE:out.append(id)
	return out
func fill_previous() -> void:
	chosen = _previous();render()

func add(id: int) -> bool:
	var c: StrategyCardInstance = guild.state.get_strategy_card(id)
	if c == null or not StrategyCardExecutor.availability(c) or id in chosen or chosen.size() >= StrategyCardTuning.LOADOUT_SIZE:return false
	var from: Rect2 = _owned_rect(id);var slot: CardThumb = slots.get_child(chosen.size())
	var lifted: CardThumb = _owned_thumb(id)
	if lifted != null:from.position += lifted.last_drag
	chosen.append(id);render();TutorialEvents.emit("card_slotted", {"card_id": String(c.kind)})
	if from.size.x > 0 and is_instance_valid(flights):slot.hidden_until_land = true;slot.queue_redraw();flights.fly(c.kind, from, slot.get_global_rect(), slot)
	return true
func remove(id: int) -> void:
	var c: StrategyCardInstance = guild.state.get_strategy_card(id);var i: int = chosen.find(id)
	var from: Rect2 = Rect2(slots.get_child(i).get_global_rect().position + slots.get_child(i).last_drag, slots.get_child(i).size) if i >= 0 else Rect2()
	chosen.erase(id);render()
	var to: Rect2 = _owned_rect(id)
	if c != null and from.size.x > 0 and to.size.x > 0 and is_instance_valid(flights):
		var back: CardThumb = _owned_thumb(id)
		if back != null:back.hidden_until_land = true;back.queue_redraw()
		flights.fly(c.kind, from, to, back)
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
	else:detail.open(id, c.kind, "넣기", chosen.size() < StrategyCardTuning.LOADOUT_SIZE);TutorialEvents.emit("card_selected", {"card_id": String(c.kind)})
func _slot_pressed(i: int) -> void:
	if i >= chosen.size():return
	var c: StrategyCardInstance = guild.state.get_strategy_card(chosen[i])
	if c != null:detail.open(c.card_id, c.kind, "빼기")
func _owned_swiped(up: bool, id: int) -> void:
	if up and not id in chosen:add(id)
	elif not up and id in chosen:remove(id)
func _slot_swiped(up: bool, i: int) -> void:
	if not up and i < chosen.size():remove(chosen[i])
func _detail_action(id: int) -> void:
	if id in chosen:remove(id)
	else:add(id)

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
	## The card being dragged, drawn here over everything (the owned row clips its own children).
	var held: Dictionary = {}
	func _ready() -> void:mouse_filter = Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	func fly(kind: StringName, from: Rect2, to: Rect2, lands_on) -> void:
		if not UiMotion.enabled:
			if is_instance_valid(lands_on):lands_on.hidden_until_land = false;lands_on.pop = 1.0;lands_on.queue_redraw()
			return
		list.append({"kind":kind, "from":from, "to":to, "age":0.0, "on":lands_on, "tilt":-.18 if to.position.y < from.position.y else .18})
		set_process(true)
	func _process(dt: float) -> void:
		for f in list:
			f.age = float(f.age) + dt
			if float(f.age) >= FLY and is_instance_valid(f.on):
				f.on.hidden_until_land = false;f.on.pop = 1.0;f.on.queue_redraw()
				UiBurst.on(f.on, f.on.size * .5, "place", StrategyCardCatalog.color_of(f.kind).lightened(.2))
		list = list.filter(func(f):return float(f.age) < FLY)
		queue_redraw()
		if list.is_empty():set_process(false)
	func hold(by: Object, kind: StringName, center: Vector2, size: Vector2, rot: float, grow: float, glow: Color) -> void:
		held = {"by":by.get_instance_id(), "kind":kind, "center":center, "size":size, "rot":rot, "grow":grow, "glow":glow};queue_redraw()
	func release(by: Object) -> void:
		if not held.is_empty() and int(held.by) == by.get_instance_id():held = {};queue_redraw()
	func _draw() -> void:
		if not held.is_empty():
			draw_set_transform(held.center, held.rot, Vector2.ONE * float(held.grow))
			if held.glow.a > 0:VfxArt.glow(self, Vector2.ZERO, held.size.x * .9, held.glow, .35)
			StrategyCardArt.draw(self, Rect2(-held.size * .5, held.size), String(held.kind), "selected")
			draw_set_transform(Vector2.ZERO)
		for f in list:
			var k: float = clampf(float(f.age) / FLY, 0, 1);var e: float = Motion.out_quint(k)
			var a: Rect2 = f.from;var b: Rect2 = f.to
			var c: Vector2 = a.get_center().lerp(b.get_center(), e) + Vector2(0, -46 * sin(k * PI))
			var size: Vector2 = a.size.lerp(b.size, e) * (1 + .18 * sin(k * PI))
			draw_set_transform(c, float(f.tilt) * sin(k * PI), Vector2.ONE)
			StrategyCardArt.draw(self, Rect2(-size * .5, size), String(f.kind), "selected")
		draw_set_transform(Vector2.ZERO)

## A card in a slot or in the owned row (drawn with StrategyCardArt).
class CardThumb extends Control:
	signal pressed
	## A mostly vertical drag past SWIPE: true up, false down.
	signal swiped(up: bool)
	const SWIPE: float = 36.0
	var panel
	## The drag offset (follows the finger, springs back on release), a landing pop, and hidden
	## while a card is still flying in.
	var drag: Vector2 = Vector2.ZERO
	var drag_vel: Vector2 = Vector2.ZERO
	## Where the finger wants the card (drag eases toward it), and how far it was lifted when a
	## swipe let it go (the card flies on from there).
	var drag_goal: Vector2 = Vector2.ZERO
	var last_drag: Vector2 = Vector2.ZERO
	var held: bool = false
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
	func _gui_input(event: InputEvent) -> void:
		var press: bool = event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)
		if press and event.pressed:down = event.position;held = true;drag_goal = Vector2.ZERO
		elif press and not event.pressed and down.is_finite():
			var move: Vector2 = event.position - down
			held = false;down = Vector2.INF
			if absf(move.y) >= SWIPE and absf(move.y) > absf(move.x) * 1.2:last_drag = drag;drag = Vector2.ZERO;drag_vel = Vector2.ZERO;swiped.emit(move.y < 0);last_drag = Vector2.ZERO
			elif move.length() < 12:pressed.emit()
			set_process(true);queue_redraw()
		elif (event is InputEventScreenDrag or event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT) and down.is_finite() and card_kind != &"":
			# A vertical drag lifts the card with the finger (a little sideways sway, a tilt); past a
			# swipe it pulls on with growing resistance instead of stopping dead.
			var move: Vector2 = event.position - down
			var over: float = maxf(0, absf(move.y) - SWIPE);var reach: float = SWIPE * 1.5
			drag_goal = Vector2(12 * tanh(move.x / 48), signf(move.y) * (minf(absf(move.y), SWIPE) + reach * (1 - exp(-over / reach)))) if absf(move.y) > absf(move.x) else Vector2.ZERO
			set_process(true);queue_redraw()
	func _process(dt: float) -> void:
		pop = maxf(0, pop - dt * 4)
		if held:drag = drag.lerp(drag_goal, 1 - exp(-dt * 28)) if UiMotion.enabled else drag_goal
		elif not held and drag != Vector2.ZERO:
			# Let go short of a swipe: it springs back with a little overshoot.
			drag_vel = (drag_vel + (-drag) * 260.0 * dt) * pow(.002, dt);drag += drag_vel * dt
			if drag.length() < .4 and drag_vel.length() < 4:drag = Vector2.ZERO;drag_vel = Vector2.ZERO
		queue_redraw()
		if pop <= 0 and (held or drag == Vector2.ZERO) and not held:set_process(false)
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
				flights.hold(self, card_kind, get_global_rect().get_center() + drag, r.size, drag.x * .012, grow, StrategyCardCatalog.color_of(card_kind) if past else Color(0, 0, 0, 0))
				draw_style_box(ArenaUI.box(Color(1, 1, 1, .03), Color(1, 1, 1, .25)), r);return
			flights.release(self)
		draw_set_transform(size * .5 + drag, drag.x * .012, Vector2.ONE * grow)
		var rr := Rect2(-r.size * .5, r.size)
		if past:VfxArt.glow(self, Vector2.ZERO, r.size.x * .9, StrategyCardCatalog.color_of(card_kind), .35)
		StrategyCardArt.draw(self, rr, String(card_kind), "selected" if state == "chosen" or past else state, note, wins)
		draw_set_transform(Vector2.ZERO)
		r = Rect2(Vector2(1, 1), size - Vector2(2, 2))
		if state == "chosen":
			# In a slot already: a gold rim, a shade and a check mark set it apart from the others.
			draw_rect(r, Color(0, 0, 0, .35))
			var rim: StyleBoxFlat = ArenaUI.box(Color(0, 0, 0, 0), ArenaUI.GOLD);rim.draw_center = false;rim.set_border_width_all(3);rim.set_corner_radius_all(6)
			draw_style_box(rim, r.grow(1))
			var at := Vector2(size.x * .5, size.y * .5);var cr: float = minf(size.x, size.y) * .2
			draw_circle(at, cr, ArenaUI.GOLD)
			draw_polyline(PackedVector2Array([at + Vector2(-cr * .45, 0), at + Vector2(-cr * .1, cr * .38), at + Vector2(cr * .5, -cr * .35)]), Color("1a1408"), maxf(2, cr * .22), true)
