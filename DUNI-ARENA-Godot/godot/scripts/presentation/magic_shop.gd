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
	var names := VBoxContainer.new();names.size_flags_horizontal = Control.SIZE_EXPAND_FILL;head.add_child(names)
	var title := Label.new();title.text = "마법 토큰 상점";title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 18);title.add_theme_color_override("font_color", Color("c9c7ff"));names.add_child(title)
	wallet = Label.new();wallet.add_theme_font_size_override("font_size", 12);wallet.add_theme_color_override("font_color", ArenaUI.MUTED);names.add_child(wallet)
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
	wallet.text = "보유 마법 토큰 %d · 마법 토큰 1개 ≈ 50 G" % SynergyCatalog.magic_tokens(run)
	for child in grid.get_children():grid.remove_child(child);child.queue_free()
	for child in detail.get_children():detail.remove_child(child);child.queue_free()
	var offers: Array = shop.get("offers", [])
	if offers.is_empty():
		var closed := Label.new();closed.text = "지금은 상점이 닫혀 있습니다.\n미니보스 · 챕터 보스를 이기면 열립니다.";closed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;closed.add_theme_color_override("font_color", ArenaUI.MUTED);detail.add_child(closed);return
	if not offers.any(func(o):return o.id == picked):picked = offers[0].id
	for o in offers:
		var card := ArenaCard.new();card.name = o.id;card.toggle_mode = true;card.custom_minimum_size = Vector2(72, 80);card.size_flags_horizontal = Control.SIZE_EXPAND_FILL;card.sold = o.bought
		var cat: String = String(o.category)
		if cat == "unit":card.card_type = "library";card.type_id = int(o.kind);card.title = _offer_title(o);card.custom_minimum_size.y = 88
		else:
			card.card_type = "slot";card.title = _offer_title(o);card.slot_kind = "strategy" if cat == "card" else "equipment" if cat == "item" else "consumable"
			card.kind = String(o.kind) if cat in ["item", "card"] else ("heal" if cat == "heal" else "star")
			if cat == "item":card.rarity = ItemCatalog.grade_color(StringName(o.kind));card.item_grade = ItemCatalog.grade_of(StringName(o.kind))
		card.price = "구매 완료" if o.bought else "마법 %d" % int(o.price);card.text = card.title
		card.set_pressed_no_signal(o.id == picked);card.selected = o.id == picked
		var id: String = o.id;ArenaUI.bind(card, func():picked = id;call_deferred("render"));grid.add_child(card)
	var chosen: Dictionary = offers.filter(func(o):return o.id == picked)[0]
	var name_label := Label.new();name_label.text = _offer_title(chosen);name_label.add_theme_font_override("font", ArenaUI.heading_font());name_label.add_theme_font_size_override("font_size", 16);name_label.add_theme_color_override("font_color", ItemCatalog.grade_color(StringName(chosen.kind)) if chosen.category == "item" else Color("e6e4ff"));detail.add_child(name_label)
	var text := Label.new();text.text = _offer_text(chosen);text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;text.add_theme_font_size_override("font_size", 12);text.add_theme_color_override("font_color", Color("dfe5f5"));detail.add_child(text)
	var buy := Button.new();buy.name = "Buy";buy.custom_minimum_size.y = 44;detail.add_child(buy)
	if chosen.bought:buy.text = "구매 완료";buy.disabled = true
	else:
		buy.text = "구매 · 마법 토큰 %d" % int(chosen.price);ArenaUI.primary(buy);buy.disabled = SynergyCatalog.magic_tokens(run) < int(chosen.price)
		ArenaUI.bind(buy, _buy.bind(String(chosen.id)))

func _buy(id: String) -> void:
	var result: Dictionary = SynergyCatalog.magic_buy(controller.guild, id, controller.content)
	if not result.ok:
		wallet.text = "길드 인원이 가득 찼습니다 · 길드를 확장하세요" if result.code == "guild_full" else "구매할 수 없습니다";return
	# Saved at once, like any other purchase.
	controller._autosave();bought.emit()
	call_deferred("render")
