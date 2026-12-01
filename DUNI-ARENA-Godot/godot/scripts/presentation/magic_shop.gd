class_name MagicShop
extends Control
## 마법 토큰 상점 (마법길드): opens over the result page after a won 미니보스 or 보스 room while the
## shop is open (SynergyCatalog.magic_shop). Offers in a grid that scrolls on its own; the chosen
## one's description and its 구매 button stay underneath. Closes on ✕ or the backdrop.
signal bought
var controller: TowerController
var picked: String = ""
var panel: PanelContainer
var grid: GridContainer
var detail: VBoxContainer
var wallet: Label

static func open(host: Node, tower: TowerController) -> MagicShop:
	var shop := MagicShop.new();shop.controller = tower;host.get_window().add_child(shop);return shop

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter = Control.MOUSE_FILTER_STOP;z_index = 55;add_to_group(DragScroll.MODAL)
	var backdrop := ColorRect.new();backdrop.color = Color(0, 0, .02, .65);backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(backdrop)
	backdrop.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:queue_free())
	panel = PanelContainer.new();var style: StyleBoxFlat = ArenaUI.window_style();style.border_color = SynergyCatalog.color_of(SynergyCatalog.MAGIC);panel.add_theme_stylebox_override("panel", style);add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:margin.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(margin)
	var column := VBoxContainer.new();column.add_theme_constant_override("separation", 8);margin.add_child(column)
	var head := HBoxContainer.new();head.add_theme_constant_override("separation", 8);column.add_child(head)
	var emblem := Control.new();emblem.custom_minimum_size = Vector2(36, 36);emblem.draw.connect(func():SynergyCatalog.draw_badge(emblem, Vector2(18, 18), 17, SynergyCatalog.MAGIC, true, 15));head.add_child(emblem)
	var names := VBoxContainer.new();names.size_flags_horizontal = Control.SIZE_EXPAND_FILL;names.add_theme_constant_override("separation", 0);head.add_child(names)
	var title := Label.new();title.text = "마법 토큰 상점";title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 18);title.add_theme_color_override("font_color", Color("ddd6ff"));names.add_child(title)
	var note := Label.new();note.text = "마법 토큰 1개 ≈ 50 G · 다음 전투 전까지";note.add_theme_font_size_override("font_size", 11);note.add_theme_color_override("font_color", ArenaUI.MUTED);names.add_child(note)
	# Wallet: the token and the count, large.
	var purse := HBoxContainer.new();purse.add_theme_constant_override("separation", 4);head.add_child(purse)
	var coin := TextureRect.new();coin.texture = ArenaIcon.texture("magic_token");coin.custom_minimum_size = Vector2(26, 26);coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE;coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED;purse.add_child(coin)
	wallet = Label.new();wallet.add_theme_font_override("font", ArenaUI.numbers_font());wallet.add_theme_font_size_override("font_size", 22);wallet.add_theme_color_override("font_color", Color("ddd6ff"));purse.add_child(wallet)
	var close := ArenaUI.nav_button("close", queue_free);close.custom_minimum_size = Vector2(40, 40);head.add_child(close)
	var list := ScrollContainer.new();list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;list.size_flags_vertical = Control.SIZE_EXPAND_FILL;column.add_child(list)
	grid = GridContainer.new();grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL;grid.add_theme_constant_override("h_separation", 6);grid.add_theme_constant_override("v_separation", 6);list.add_child(grid)
	var box := PanelContainer.new();box.add_theme_stylebox_override("panel", ArenaUI.card_style(Color("4b5a86"), Color("121a2c")));column.add_child(box)
	detail = VBoxContainer.new();detail.add_theme_constant_override("separation", 4);box.add_child(detail)
	get_viewport().size_changed.connect(_layout);_layout();render()
	if UiMotion.enabled:panel.modulate.a = 0;create_tween().tween_property(panel, "modulate:a", 1.0, .18)

func _layout() -> void:
	var view: Vector2 = get_viewport_rect().size
	panel.size = Vector2(minf(560, view.x - 16), minf(view.y - 32, 680));panel.position = (view - panel.size) * .5
	grid.columns = clampi(int((panel.size.x - 40) / 88), 3, 6)

func _offer_title(o: Dictionary) -> String:
	match String(o.category):
		"item":return ItemCatalog.get_item(StringName(o.kind)).display_name
		"card":return StrategyCardCatalog.get_card(StringName(o.kind)).display_name
		"unit":return CharacterCatalog.all()[int(o.kind)].display_name
		"heal":return "전체 회복"
	return "경험치 묶음"
func _offer_text(o: Dictionary) -> String:
	match String(o.category):
		"item":return ItemCatalog.get_item(StringName(o.kind)).description
		"card":return StrategyCardCatalog.get_card(StringName(o.kind)).description
		"unit":return "새 길드원으로 영입합니다. " + UnitLore.story(int(o.kind))
		"heal":return "살아 있는 모든 유닛의 HP를 최대 HP의 30% 회복합니다."
	return "모든 유닛이 경험치 60을 얻습니다."

func render() -> void:
	var run: RunState = controller.guild.state;var shop: Dictionary = SynergyCatalog.magic_shop(run)
	wallet.text = str(SynergyCatalog.magic_tokens(run))
	for child in grid.get_children():grid.remove_child(child);child.queue_free()
	for child in detail.get_children():detail.remove_child(child);child.queue_free()
	var offers: Array = shop.get("offers", [])
	if offers.is_empty():
		var closed := Label.new();closed.text = "지금은 상점이 닫혀 있습니다.\n미니보스 · 챕터 보스를 이기면 열립니다.";closed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;closed.add_theme_color_override("font_color", ArenaUI.MUTED);detail.add_child(closed);return
	if not offers.any(func(o):return o.id == picked):picked = offers[0].id
	for o in offers:
		var card := OfferCard.new();card.name = o.id;card.offer = o;card.title = _offer_title(o);card.custom_minimum_size = Vector2(80, 96);card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.picked = o.id == picked;card.affordable = SynergyCatalog.magic_tokens(run) >= int(o.price)
		var id: String = o.id;ArenaUI.bind(card, func():picked = id;call_deferred("render"));grid.add_child(card)
	var chosen: Dictionary = offers.filter(func(o):return o.id == picked)[0]
	var top := HBoxContainer.new();top.add_theme_constant_override("separation", 6);detail.add_child(top)
	var name_label := Label.new();name_label.text = _offer_title(chosen);name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL;name_label.clip_text = true;name_label.add_theme_font_override("font", ArenaUI.heading_font());name_label.add_theme_font_size_override("font_size", 16);name_label.add_theme_color_override("font_color", OfferCard.tint(chosen).lightened(.3));top.add_child(name_label)
	var tag := Label.new();tag.text = OfferCard.tag(chosen);tag.add_theme_font_size_override("font_size", 11);tag.add_theme_color_override("font_color", OfferCard.tint(chosen));top.add_child(tag)
	var text := Label.new();text.text = _offer_text(chosen);text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;text.max_lines_visible = 3;text.add_theme_font_size_override("font_size", 12);text.add_theme_color_override("font_color", Color("dfe5f5"));detail.add_child(text)
	var buy := Button.new();buy.name = "Buy";buy.custom_minimum_size.y = 44;detail.add_child(buy)
	if chosen.bought:buy.text = "구매 완료";buy.disabled = true
	else:
		buy.disabled = SynergyCatalog.magic_tokens(run) < int(chosen.price);ArenaUI.price_button(buy, "구매", "magic_token", int(chosen.price))
		ArenaUI.bind(buy, _buy.bind(String(chosen.id)))

func _buy(id: String) -> void:
	var result: Dictionary = SynergyCatalog.magic_buy(controller.guild, id, controller.content)
	if not result.ok:
		wallet.text = "길드 인원이 가득 찼습니다 · 길드를 확장하세요" if result.code == "guild_full" else "구매할 수 없습니다";return
	# Saved at once, like any other purchase.
	controller._autosave();bought.emit()
	call_deferred("render")

## One offer: a category chip, the icon, the name on one line and the price in 마법 토큰.
class OfferCard extends Button:
	var offer: Dictionary
	var title: String
	var picked: bool = false
	var affordable: bool = true
	static func tag(o: Dictionary) -> String:
		match String(o.category):
			"item":return ItemCatalog.grade_name(StringName(o.kind))
			"card":return "전략카드"
			"unit":return "유닛 · " + UnitRarity.label(int(o.kind))
		return "소모품"
	static func tint(o: Dictionary) -> Color:
		match String(o.category):
			"item":return ItemCatalog.grade_color(StringName(o.kind))
			"card":return Color("c49dff")
			"unit":return UnitRarity.color(int(o.kind))
		return Color("83efc4")
	func _ready() -> void:
		flat = true;focus_mode = Control.FOCUS_NONE;mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	func _draw() -> void:
		var col: Color = tint(offer);var sold: bool = offer.bought;var dim: float = .4 if sold else 1.0
		var box := ArenaUI.box(Color("1c1a33") if picked else Color("121a2c"), Color("b8aaff") if picked else Color(col, .55))
		box.set_border_width_all(2 if picked else 1);box.set_corner_radius_all(ArenaUI.RADIUS_CARD);draw_style_box(box, Rect2(Vector2.ZERO, size))
		var font: Font = ArenaUI.heading_font();var t: String = tag(offer)
		var tw: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 10
		draw_style_box(ArenaUI.box(Color(col, .22), Color(col, .7)), Rect2(5, 5, minf(tw, size.x - 10), 14))
		draw_string(font, Vector2(10, 15.5), t, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 9, Color(col.lightened(.4), dim))
		var mid := Vector2(size.x * .5, 41)
		match String(offer.category):
			"unit":UnitIcon.draw(self, Rect2(mid - Vector2(17, 17), Vector2(34, 34)), int(offer.kind), dim)
			"card":StrategyCardArt.draw(self, Rect2(mid - Vector2(13, 17), Vector2(26, 34)), String(offer.kind), "ready", "", 0, 0)
			"heal":ArenaIcon.draw(self, mid, "heart", 30, Color(1, 1, 1, dim))
			"exp":ArenaIcon.draw(self, mid, "star", 30, Color(1, 1, 1, dim))
			_:
				VfxArt.glow(self, mid, 24, col, .18 * dim);ArenaIcon.draw(self, mid, String(offer.kind), 30, Color(1, 1, 1, dim))
		draw_string(font, Vector2(4, 72), title, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 11, Color(Color("eef1fa"), dim))
		# Price: the token and the number (red when short); bought shows 구매 완료.
		if sold:draw_string(font, Vector2(4, size.y - 8), "구매 완료", HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 10, ArenaUI.MUTED);return
		var price: String = str(int(offer.price));var pw: float = font.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x;var x: float = (size.x - (16 + 4 + pw)) * .5
		draw_texture_rect(ArenaIcon.texture("magic_token"), Rect2(x, size.y - 22, 16, 16), false)
		draw_string(font, Vector2(x + 20, size.y - 9), price, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ddd6ff") if affordable else ArenaUI.DANGER)

