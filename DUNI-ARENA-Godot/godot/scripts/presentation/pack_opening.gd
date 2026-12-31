class_name PackOpening
extends Control
## 꾸러미 열기: the screen dims and the pack shows big; a tap bursts it open (light and a wave) and
## the choices deal in with 새로고침 and 획득. A tap chooses a card, a second tap on it opens its
## info. The choices take taps only a moment after they appear (the opening tap never picks one).
## The pack is used up when one is taken; leaving before that keeps it (same choices) in the bag.
signal finished(outcome: Dictionary)
const BURST: float = .7
const ARM: float = .35
var controller: TowerController
var item_id: int
var kind: StringName
var col: Color
var t: float = 0
var opened_at: float = -1
var armed_at: float = -1
var chosen: int = -1
var box: VBoxContainer
var row: HBoxContainer
var reroll_button: Button
var take_button: Button
var cards: Array[ArenaCard] = []
var detail: CardDetail

static func open(host: Node, content_controller: TowerController, pack_id: int) -> PackOpening:
	var show := PackOpening.new();show.controller = content_controller;show.item_id = pack_id
	show.kind = content_controller.content.inventory.get_item(pack_id).kind;show.col = PackRules.color(show.kind)
	host.get_window().add_child(show);return show

func _ready() -> void:
	theme = ArenaUI.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter = Control.MOUSE_FILTER_STOP;z_index = 45;add_to_group(DragScroll.MODAL)
	gui_input.connect(_tap)
	detail = CardDetail.new();detail.z_index = 5;add_child(detail)

## Mouse release only: a phone's touch also arrives as an emulated click.
func _tap(event: InputEvent) -> void:
	if opened_at < 0 and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		opened_at = t;get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	t += dt
	if opened_at >= 0 and box == null and t - opened_at >= (BURST if UiMotion.enabled else 0.0):_build()
	if armed_at >= 0 and t >= armed_at:
		armed_at = -1
		for card in cards:card.mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _draw() -> void:
	var view: Vector2 = size;var c := Vector2(view.x * .5, view.y * .42)
	draw_rect(Rect2(Vector2.ZERO, view), Color(0, 0, 0, .78 * clampf(t / .2, 0, 1)))
	var font: Font = ArenaUI.heading_font()
	if opened_at < 0:
		# The pack pops in, breathes and glows in its grade colour.
		var k: float = clampf(t / .4, 0, 1);var pop: float = 1 + 1.70158 * pow(k - 1, 3) + .70158 * pow(k - 1, 2)
		var s: float = minf(190, view.x * .5) * pop * (1 + .03 * sin(t * 4))
		VfxArt.glow(self, c, s * .9, Color(col, .45), .6)
		draw_pack(self, c, s, kind)
		var name_text: String = ItemCatalog.get_item(kind).display_name
		draw_string_outline(font, Vector2(0, c.y + s * .62 + 20), name_text, HORIZONTAL_ALIGNMENT_CENTER, view.x, 22, 6, Color(0, 0, 0, .8))
		draw_string(font, Vector2(0, c.y + s * .62 + 20), name_text, HORIZONTAL_ALIGNMENT_CENTER, view.x, 22, col.lightened(.3))
		var a: float = .55 + .45 * sin(t * 3.5)
		draw_string(get_theme_default_font(), Vector2(0, c.y + s * .62 + 50), "터치하여 열기", HORIZONTAL_ALIGNMENT_CENTER, view.x, 15, Color(ArenaUI.TEXT, a))
		return
	# The burst: a flash, the pack swelling away, waves and sparks running out.
	var b: float = clampf((t - opened_at) / BURST, 0, 1)
	if b < 1:
		var s0: float = minf(190, view.x * .5) * (1 + b * .5)
		draw_pack(self, c, s0, kind, 1 - b)
		VfxArt.glow(self, c, 120 + b * 260, Color(col.lightened(.4), (1 - b) * .9), 1)
		for i in range(3):
			var w: float = clampf(b * 1.4 - i * .18, 0, 1)
			if w > 0 and w < 1:draw_arc(c, 40 + w * maxf(view.x, view.y) * .6, 0, TAU, 96, Color(col.lightened(.3), (1 - w) * .8), 6 * (1 - w) + 1, true)
		for i in range(14):
			var dir := Vector2.RIGHT.rotated(TAU * i / 14.0 + .3);var d: float = 30 + b * 220
			draw_line(c + dir * d, c + dir * (d + 26 * (1 - b)), Color(ArenaUI.GOLD, 1 - b), 3, true)
	else:VfxArt.glow(self, c, 260, Color(col, .14), .5)

## The pack's painted bag (assets/ui/packs/<kind>.png); a pack without one (고대 아이템) gets a box
## in its grade colour with a ribbon and a bow. Also the inventory icon (ArenaIcon.draw).
static var arts: Dictionary = {}
static func art(pack_kind: StringName) -> Texture2D:
	if not arts.has(pack_kind):
		var path: String = "res://assets/ui/packs/%s.png" % pack_kind
		arts[pack_kind] = load(path) if ResourceLoader.exists(path) else null
	return arts[pack_kind]
static func draw_pack(c: CanvasItem, at: Vector2, s: float, pack_kind: StringName, alpha: float = 1) -> void:
	var painted: Texture2D = art(pack_kind)
	if painted != null:
		c.draw_texture_rect(painted, Rect2(at - Vector2(s, s) * .5, Vector2(s, s)), false, Color(1, 1, 1, alpha));return
	var tint: Color = PackRules.color(pack_kind)
	var body := Rect2(at + Vector2(-s * .38, -s * .26), Vector2(s * .76, s * .66))
	var face := StyleBoxFlat.new();face.bg_color = Color(tint.darkened(.62), alpha);face.border_color = Color(tint, alpha)
	face.set_border_width_all(maxi(1, int(s * .035)));face.set_corner_radius_all(int(s * .09));c.draw_style_box(face, body)
	var lid := Rect2(at + Vector2(-s * .43, -s * .36), Vector2(s * .86, s * .16))
	var top: StyleBoxFlat = face.duplicate();top.bg_color = Color(tint.darkened(.4), alpha);top.set_corner_radius_all(int(s * .06));c.draw_style_box(top, lid)
	var ribbon := Color(tint.lightened(.35), alpha)
	c.draw_rect(Rect2(at + Vector2(-s * .06, -s * .36), Vector2(s * .12, s * .76)), ribbon)
	for side in [-1, 1]:
		c.draw_arc(at + Vector2(side * s * .13, -s * .44), s * .1, 0, TAU, 24, ribbon, maxf(1.5, s * .04), true)
	c.draw_circle(at + Vector2(0, -s * .4), s * .06, ribbon)
	# The sign: a head and shoulders for units, a gem for items.
	var mark := Vector2(at.x, at.y + s * .1);var ink := Color(1, 1, 1, .9 * alpha)
	var plate := Color(tint.darkened(.62), alpha);c.draw_circle(mark, s * .16, plate);c.draw_arc(mark, s * .16, 0, TAU, 32, Color(tint, alpha), maxf(1, s * .025), true)
	if PackRules.is_unit(pack_kind):
		c.draw_circle(mark + Vector2(0, -s * .04), s * .05, ink);c.draw_arc(mark + Vector2(0, s * .1), s * .085, PI, TAU, 16, ink, maxf(1.5, s * .035), true)
	else:
		c.draw_colored_polygon(PackedVector2Array([mark + Vector2(0, -s * .1), mark + Vector2(s * .08, 0), mark + Vector2(0, s * .1), mark + Vector2(-s * .08, 0)]), ink)

## The choices, 새로고침 and 획득, under the burst.
func _build() -> void:
	box = VBoxContainer.new();box.set_anchors_and_offsets_preset(Control.PRESET_CENTER);box.grow_horizontal = Control.GROW_DIRECTION_BOTH;box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 12);box.alignment = BoxContainer.ALIGNMENT_CENTER;add_child(box);move_child(box, 0)
	var title := Label.new();title.text = "%s · 1개 선택" % ItemCatalog.get_item(kind).display_name;title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 18);title.add_theme_color_override("font_color", col.lightened(.3));box.add_child(title)
	row = HBoxContainer.new();row.alignment = BoxContainer.ALIGNMENT_CENTER;row.add_theme_constant_override("separation", 8);box.add_child(row)
	var buttons := HBoxContainer.new();buttons.alignment = BoxContainer.ALIGNMENT_CENTER;buttons.add_theme_constant_override("separation", 10);box.add_child(buttons)
	reroll_button = Button.new();reroll_button.name = "Reroll";reroll_button.custom_minimum_size = Vector2(150, 48);buttons.add_child(reroll_button)
	ArenaUI.bind(reroll_button, _reroll)
	take_button = Button.new();take_button.name = "Take";take_button.text = "획득";take_button.custom_minimum_size = Vector2(150, 48);ArenaUI.primary(take_button);buttons.add_child(take_button)
	ArenaUI.bind(take_button, _take)
	_deal(PackRules.choices(_pack()))

func _pack() -> ItemInstance:return controller.content.inventory.get_item(item_id)
## Lays out the choice cards; they take taps only after ARM seconds.
func _deal(picks: Array) -> void:
	for card in cards:card.queue_free()
	cards.clear();chosen = -1
	var view: Vector2 = get_viewport_rect().size;var count: int = maxi(1, picks.size())
	var width: float = minf(170, (minf(900, view.x) - 24 - 8 * (count - 1)) / count);var height: float = clampf(view.y * .34, 150, 250)
	for i in range(picks.size()):
		var card: ArenaCard
		if PackRules.is_unit(kind):
			var data: UnitData = controller.guild.definition(int(picks[i]))
			card = ArenaCard.new();card.card_type = "recruit";card.type_id = int(picks[i]);card.title = data.display_name;card.text = data.display_name
			card.description = " / ".join(data.tags);card.stats_summary = "HP %d · ATK %s" % [int(UnitBalance.max_hp(data)), ArenaUI.number(data.attack)];card.synergies = SynergyCatalog.of(int(picks[i]))
		else:card = ItemRewardRow._reward_card(picks[i])
		card.name = "choice_%d" % i;card.custom_minimum_size = Vector2(width, height);card.toggle_mode = true;card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ArenaUI.bind(card, _choose.bind(i));row.add_child(card);cards.append(card)
		if UiMotion.enabled:
			card.modulate.a = 0;var tw := card.create_tween();tw.tween_interval(i * .12);tw.tween_property(card, "modulate:a", 1.0, .2)
	armed_at = t + ARM + (picks.size() * .12 if UiMotion.enabled else 0.0)
	_refresh()

func _refresh() -> void:
	var pack: ItemInstance = _pack();var cost: int = PackRules.reroll_cost(pack)
	if cost < 0:reroll_button.text = "새로고침 끝";reroll_button.icon = null;ArenaUI.quiet(reroll_button);reroll_button.disabled = true
	else:
		ArenaUI.price_button(reroll_button, "새로고침", "gold", cost, 15);reroll_button.disabled = controller.guild.state.gold < cost
	take_button.disabled = chosen < 0

func _choose(index: int) -> void:
	if armed_at >= 0:return
	var picks: Array = PackRules.choices(_pack())
	if chosen == index:
		if PackRules.is_unit(kind):UnitInfoSheet.open(self, int(picks[index]))
		else:detail.open_item(0, picks[index], ItemCatalog.get_item(picks[index]))
	chosen = index
	for i in range(cards.size()):cards[i].selected = i == index;cards[i].set_pressed_no_signal(cards[i].selected);cards[i].queue_redraw()
	_refresh()

func _reroll() -> void:
	if armed_at >= 0:return
	var result: Dictionary = controller.content_action(&"pack_reroll", {"item_id":item_id})
	if result.ok:_deal(result.outcome.choices)
	else:ArenaToast.show_text(get_tree(), "골드가 부족합니다" if result.code == &"funds" else "새로고침할 수 없습니다")

func _take() -> void:
	if armed_at >= 0 or chosen < 0:return
	var result: Dictionary = controller.content_action(&"pack_take", {"item_id":item_id, "index":chosen})
	if not result.ok:
		ArenaToast.show_text(get_tree(), "길드 인원이 가득 찼습니다" if result.code == &"guild_full" else "받을 수 없습니다");return
	var picks: Array = PackRules.choices(_pack())
	var got: String = controller.guild.definition(int(picks[chosen])).display_name if PackRules.is_unit(kind) else ItemCatalog.get_item(picks[chosen]).display_name
	ArenaToast.show_text(get_tree(), "%s 획득" % got)
	finished.emit(result);queue_free()
