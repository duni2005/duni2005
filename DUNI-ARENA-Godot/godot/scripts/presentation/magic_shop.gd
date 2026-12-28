class_name MagicShop
extends Control
## 마법 토큰 상점 (학회): opens over the result page of a battle fought with 학회 on, while the shop
## is open (SynergyCatalog.magic_shop). The guild's units in a strip on top (HP · level, as in the
## rooms), the offers in a grid that scrolls on its own, and the chosen one's picture, description
## and 구매 button underneath. Closes on ✕ or the backdrop.
signal bought
var controller: TowerController
var picked: String = ""
var panel: PanelContainer
var grid: GridContainer
var detail: VBoxContainer
var wallet: Label
var members: HBoxContainer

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
	var note := Label.new();note.text = "다음 전투 전까지 · 1개 ≈ 50 G";note.clip_text = true;note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS;note.add_theme_font_size_override("font_size", 11);note.add_theme_color_override("font_color", ArenaUI.MUTED);names.add_child(note)
	# Wallet: the token and the count, large, on a chip.
	var chip := PanelContainer.new();var chip_style: StyleBoxFlat = ArenaUI.box(Color("201c3c"), Color("8f8cff"));chip_style.set_corner_radius_all(18);chip_style.content_margin_left = 8;chip_style.content_margin_right = 12;chip.add_theme_stylebox_override("panel", chip_style);chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER;head.add_child(chip)
	var purse := HBoxContainer.new();purse.add_theme_constant_override("separation", 4);chip.add_child(purse)
	var coin := TextureRect.new();coin.texture = ArenaIcon.texture("magic_token");coin.custom_minimum_size = Vector2(26, 26);coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE;coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED;purse.add_child(coin)
	wallet = Label.new();wallet.add_theme_font_override("font", ArenaUI.numbers_font());wallet.add_theme_font_size_override("font_size", 22);wallet.add_theme_color_override("font_color", Color("ddd6ff"));purse.add_child(wallet)
	var close := ArenaUI.nav_button("close", queue_free);close.custom_minimum_size = Vector2(40, 40);head.add_child(close)
	# The guild's units (genuine list: scrolls sideways).
	var strip := ScrollContainer.new();strip.name = "Members";strip.custom_minimum_size.y = 92;strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;column.add_child(strip)
	members = HBoxContainer.new();members.add_theme_constant_override("separation", 4);strip.add_child(members)
	var list := ScrollContainer.new();list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;list.size_flags_vertical = Control.SIZE_EXPAND_FILL;column.add_child(list)
	grid = GridContainer.new();grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL;grid.add_theme_constant_override("h_separation", 6);grid.add_theme_constant_override("v_separation", 6);list.add_child(grid)
	var box := PanelContainer.new();box.add_theme_stylebox_override("panel", ArenaUI.frame(ArenaUI.card_style(Color("4b5a86"), Color("121a2c"))));column.add_child(box)
	detail = VBoxContainer.new();detail.add_theme_constant_override("separation", 4);box.add_child(detail)
	get_viewport().size_changed.connect(_layout);_layout();render()
	if UiMotion.enabled:panel.modulate.a = 0;create_tween().tween_property(panel, "modulate:a", 1.0, .18)

func _layout() -> void:
	var view: Vector2 = get_viewport_rect().size
	panel.custom_minimum_size = Vector2.ZERO;panel.size = Vector2(minf(560, view.x - 16), minf(view.y - 32, 760));panel.position = (view - panel.size) * .5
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
	for child in members.get_children():members.remove_child(child);child.queue_free()
	for member in controller.guild.all_members():
		var c := ArenaCard.new();c.card_type = "mini_member";c.type_id = member.unit_type_id;c.subtitle = "%s · Lv.%d" % [ArenaUI.member_label(member.member_id), member.level];c.hp = member.current_hp;c.hp_max = controller.guild.member_max_hp(member);c.dead = not member.is_alive();c.custom_minimum_size = Vector2(70, 88);c.show_member(controller.guild, member);c.strip_style = true;members.add_child(c)
	for child in grid.get_children():grid.remove_child(child);child.queue_free()
	for child in detail.get_children():detail.remove_child(child);child.queue_free()
	var offers: Array = shop.get("offers", [])
	if offers.is_empty():
		var closed := Label.new();closed.text = "지금은 상점이 닫혀 있습니다.\n학회를 켠 전투가 끝나면 열립니다.";closed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;closed.add_theme_color_override("font_color", ArenaUI.MUTED);detail.add_child(closed);return
	if not offers.any(func(o):return o.id == picked):picked = offers[0].id
	for o in offers:
		var card := OfferCard.new();card.name = o.id;card.offer = o;card.title = _offer_title(o);card.custom_minimum_size = Vector2(80, 96);card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		o.price = SynergyCatalog.magic_price(o);card.picked = o.id == picked;card.affordable = SynergyCatalog.magic_tokens(run) >= int(o.price)
		var id: String = o.id;ArenaUI.bind(card, func():picked = id;call_deferred("render"));grid.add_child(card)
	var chosen: Dictionary = offers.filter(func(o):return o.id == picked)[0]
	var row := HBoxContainer.new();row.add_theme_constant_override("separation", 10);detail.add_child(row)
	var picture := OfferPicture.new();picture.offer = chosen;picture.custom_minimum_size = Vector2(64, 64);picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN;row.add_child(picture)
	var words := VBoxContainer.new();words.size_flags_horizontal = Control.SIZE_EXPAND_FILL;words.add_theme_constant_override("separation", 2);row.add_child(words)
	var top := HBoxContainer.new();top.add_theme_constant_override("separation", 6);words.add_child(top)
	var name_label := Label.new();name_label.text = _offer_title(chosen);name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL;name_label.clip_text = true;name_label.add_theme_font_override("font", ArenaUI.heading_font());name_label.add_theme_font_size_override("font_size", 16);name_label.add_theme_color_override("font_color", OfferCard.tint(chosen).lightened(.3));top.add_child(name_label)
	var tag := Label.new();tag.text = OfferCard.tag(chosen);tag.add_theme_font_size_override("font_size", 11);tag.add_theme_color_override("font_color", OfferCard.tint(chosen));top.add_child(tag)
	var text := Label.new();text.text = _offer_text(chosen);text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;text.max_lines_visible = 3;text.add_theme_font_size_override("font_size", 12);text.add_theme_color_override("font_color", Color("dfe5f5"));words.add_child(text)
	var buy := Button.new();buy.name = "Buy";buy.custom_minimum_size.y = 44;detail.add_child(buy)
	if chosen.bought:buy.text = "구매 완료";buy.disabled = true
	else:
		buy.disabled = SynergyCatalog.magic_tokens(run) < int(chosen.price);ArenaUI.price_button(buy, "", "magic_token", int(chosen.price))
		ArenaUI.bind(buy, _buy.bind(String(chosen.id)))

func _buy(id: String) -> void:
	var result: Dictionary = SynergyCatalog.magic_buy(controller.guild, id, controller.content)
	if not result.ok:
		wallet.text = "길드 인원이 가득 찼습니다 · 길드를 확장하세요" if result.code == "guild_full" else "구매할 수 없습니다";return
	# Saved at once, like any other purchase.
	controller._autosave();bought.emit()
	call_deferred("render")

## The chosen offer's picture, large, on a glow of its colour.
class OfferPicture extends Control:
	var offer: Dictionary
	func _draw() -> void:
		var col: Color = OfferCard.tint(offer);var mid: Vector2 = size * .5
		draw_style_box(ArenaUI.box(Color(col, .14), Color(col, .6)), Rect2(Vector2.ZERO, size))
		VfxArt.glow(self, mid, 30, col, .25)
		OfferCard.draw_art(self, offer, mid, 1.6, 1.0)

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
	## The offer's art centred on `mid` (scale 1 = the grid card's size).
	static func draw_art(c: CanvasItem, o: Dictionary, mid: Vector2, k: float, dim: float) -> void:
		match String(o.category):
			"unit":UnitIcon.draw(c, Rect2(mid - Vector2(17, 17) * k, Vector2(34, 34) * k), int(o.kind), dim)
			"card":StrategyCardArt.draw(c, Rect2(mid - Vector2(13, 17) * k, Vector2(26, 34) * k), String(o.kind), "ready", "", 0, 0)
			"heal":ArenaIcon.draw(c, mid, "heart", 30 * k, Color(1, 1, 1, dim))
			"exp":ArenaIcon.draw(c, mid, "star", 30 * k, Color(1, 1, 1, dim))
			_:ArenaIcon.draw(c, mid, String(o.kind), 30 * k, Color(1, 1, 1, dim))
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
		if String(offer.category) == "item":VfxArt.glow(self, mid, 24, col, .18 * dim)
		draw_art(self, offer, mid, 1.0, dim)
		draw_string(font, Vector2(4, 72), title, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 11, Color(Color("eef1fa"), dim))
		# Price: the token and the number (red when short); bought shows 구매 완료.
		if sold:draw_string(font, Vector2(4, size.y - 8), "구매 완료", HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 10, ArenaUI.MUTED);return
		var price: String = str(int(offer.price));var pw: float = font.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x;var x: float = (size.x - (16 + 4 + pw)) * .5
		draw_texture_rect(ArenaIcon.texture("magic_token"), Rect2(x, size.y - 22, 16, 16), false)
		draw_string(font, Vector2(x + 20, size.y - 9), price, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ddd6ff") if affordable else ArenaUI.DANGER)

