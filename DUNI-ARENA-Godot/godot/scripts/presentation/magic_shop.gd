class_name MagicShop
extends Control
## 마법 토큰 상점 (학회): opens over the result page of a battle fought with 학회 on, while the shop
## is open (SynergyCatalog.magic_shop). A framed head shows the shop level and the 마법 토큰 held;
## tabs like the shop room's pick what the shelf shows: 학술 훈련 (학회 stat upgrades), 유닛 영입,
## 무작위 상품, 특별 상품 (the 아티팩트 and 상점 강화). Goods are shop cards (units: recruit cards)
## with a violet 구매 button under each; tapping a card shows it in full: a unit its unit sheet,
## an item / pack / strategy card its card, the rest a short window. Nothing scrolls.
signal bought
var controller: TowerController
var panel: PanelContainer
var tabs: HBoxContainer
var hint: Label
var shelf: GridContainer
var shelf_box: CenterContainer
## The window's height so far: it never shrinks between tabs (reset when the screen resizes).
var fit_h: float = 0
var fit_view := Vector2.ZERO
var wallet: Label
var level_label: Label
var note: Label
var detail: CardDetail
var detail_offer: String = ""
var info: Control
var tab: String = "stat"
const TABS := [["stat", "학술 훈련"], ["unit", "유닛 영입"], ["random", "무작위 상품"], ["special", "특별 상품"]]
const UPGRADE_TEXT := "마법 토큰 상점을 강화하면, 더 다양하고 뛰어난 상품들이 판매됩니다!"

static func open(host: Node, tower: TowerController) -> MagicShop:
	var shop := MagicShop.new();shop.controller = tower;host.get_window().add_child(shop);return shop

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter = Control.MOUSE_FILTER_STOP;z_index = 55;add_to_group(DragScroll.MODAL);theme = ArenaUI.get_theme()
	var backdrop := ColorRect.new();backdrop.color = Color(0, 0, .02, .7);backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(backdrop)
	backdrop.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:queue_free())
	panel = PanelContainer.new();var style: StyleBoxFlat = ArenaUI.window_style();style.border_color = SynergyCatalog.color_of(SynergyCatalog.MAGIC);panel.add_theme_stylebox_override("panel", style);add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:margin.add_theme_constant_override("margin_" + side, 8)
	panel.add_child(margin)
	var column := VBoxContainer.new();column.add_theme_constant_override("separation", 8);margin.add_child(column)
	# Head: one framed bar (like the shop room's wallet bar) with the emblem, name, level, wallet, ✕.
	var frame := PanelContainer.new();frame.name = "Head";var frame_style: StyleBoxFlat = ArenaUI.box(Color("15132b"), Color(SynergyCatalog.color_of(SynergyCatalog.MAGIC), .55))
	frame_style.set_border_width_all(2);frame_style.set_corner_radius_all(ArenaUI.RADIUS_CARD);for side in [SIDE_LEFT, SIDE_RIGHT]:frame_style.set_content_margin(side, 10)
	for side in [SIDE_TOP, SIDE_BOTTOM]:frame_style.set_content_margin(side, 6)
	frame.add_theme_stylebox_override("panel", frame_style);column.add_child(frame)
	var head := HBoxContainer.new();head.add_theme_constant_override("separation", 8);frame.add_child(head)
	var emblem := Control.new();emblem.custom_minimum_size = Vector2(36, 36);emblem.draw.connect(func():SynergyCatalog.draw_badge(emblem, Vector2(18, 18), 17, SynergyCatalog.MAGIC, true, 15));head.add_child(emblem)
	var names := VBoxContainer.new();names.size_flags_horizontal = Control.SIZE_EXPAND_FILL;names.alignment = BoxContainer.ALIGNMENT_CENTER;names.add_theme_constant_override("separation", -2);head.add_child(names)
	var title := Label.new();title.text = "마법 토큰 상점";title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 17);title.add_theme_color_override("font_color", Color("ddd6ff"));names.add_child(title)
	level_label = Label.new();level_label.name = "Level";level_label.add_theme_font_override("font", ArenaUI.heading_font());level_label.add_theme_font_size_override("font_size", 12);level_label.add_theme_color_override("font_color", Color("b8aaff"));names.add_child(level_label)
	var purse := HBoxContainer.new();purse.add_theme_constant_override("separation", 4);head.add_child(purse)
	var coin := TextureRect.new();coin.texture = ArenaIcon.texture("magic_token");coin.custom_minimum_size = Vector2(28, 28);coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE;coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED;purse.add_child(coin)
	wallet = Label.new();wallet.name = "Wallet";wallet.add_theme_font_override("font", ArenaUI.numbers_font());wallet.add_theme_font_size_override("font_size", 24);wallet.add_theme_color_override("font_color", Color("e6d8ff"));purse.add_child(wallet)
	var close := ArenaUI.nav_button("close", queue_free);close.custom_minimum_size = Vector2(38, 38);head.add_child(close)
	# Tabs, as in the shop room.
	tabs = HBoxContainer.new();tabs.name = "Tabs";tabs.add_theme_constant_override("separation", 6);column.add_child(tabs)
	for pair in TABS:
		var b := Button.new();b.name = pair[0];b.text = pair[1];b.toggle_mode = true;b.custom_minimum_size.y = 36;b.size_flags_horizontal = Control.SIZE_EXPAND_FILL;b.clip_text = true;ArenaUI.tab(b);tabs.add_child(b)
		var key: String = pair[0];b.pressed.connect(func():tab = key;render())
	hint = Label.new();hint.name = "Hint";hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;hint.add_theme_font_size_override("font_size", 12);hint.add_theme_color_override("font_color", Color("b8aaff"));column.add_child(hint)
	shelf_box = CenterContainer.new();shelf_box.size_flags_vertical = Control.SIZE_EXPAND_FILL;column.add_child(shelf_box)
	shelf = GridContainer.new();shelf.name = "Shelf";shelf.add_theme_constant_override("h_separation", 10);shelf.add_theme_constant_override("v_separation", 12);shelf_box.add_child(shelf)
	note = Label.new();note.name = "Note";note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;note.add_theme_font_size_override("font_size", 11);note.add_theme_color_override("font_color", ArenaUI.MUTED);note.text = "카드를 누르면 자세히 볼 수 있습니다 · 다음 전투 전까지";column.add_child(note)
	var layer := CanvasLayer.new();layer.layer = 70;add_child(layer)
	detail = CardDetail.new();detail.name = "OfferDetail";detail.price_icon = "magic_token";layer.add_child(detail)
	detail.action_pressed.connect(func(_id):_buy(detail_offer);detail.hide())
	get_viewport().size_changed.connect(render);render()
	if UiMotion.enabled:panel.modulate.a = 0;create_tween().tween_property(panel, "modulate:a", 1.0, .18)

## The window as tall as its content (never past the screen), centred.
func _fit() -> void:
	var view: Vector2 = get_viewport_rect().size
	if view != fit_view:fit_view = view;fit_h = 0
	fit_h = maxf(fit_h, panel.get_combined_minimum_size().y)
	panel.size = Vector2(panel.size.x, minf(view.y - 16, fit_h));panel.position = (view - panel.size) * .5

func _run() -> RunState:return controller.guild.state
func _offers() -> Array:return SynergyCatalog.magic_shop(_run()).get("offers", [])
static func in_tab(o: Dictionary, key: String) -> bool:
	match key:
		"stat":return o.category == "stat"
		"unit":return o.category == "unit"
		"special":return o.category == "artifact"
	return not o.category in ["stat", "unit", "artifact"]

func render() -> void:
	var run: RunState = _run();var lv: int = MagicShopRules.level(run);var view: Vector2 = get_viewport_rect().size;var wide: bool = view.x >= 760
	wallet.text = str(SynergyCatalog.magic_tokens(run));level_label.text = "상점 Lv.%d / %d" % [lv, MagicShopRules.MAX_LEVEL]
	for b in tabs.get_children():
		b.set_pressed_no_signal(b.name == tab)
		# Four tabs on a phone: smaller text, 무작위 상품 a little wider.
		if view.x < 500:b.add_theme_font_size_override("font_size", 11);b.size_flags_stretch_ratio = 1.25 if b.name == "random" else 1.0
	var width: float = minf(900 if wide else 560, view.x - 12);panel.custom_minimum_size = Vector2.ZERO;panel.size = Vector2(width, 0)
	for child in shelf.get_children():shelf.remove_child(child);child.queue_free()
	var offers: Array = _offers().filter(func(o):return in_tab(o, tab))
	var members: int = controller.guild.roster_count();var limit: int = GrowthRules.roster_limit(run)
	hint.text = {"stat": "모든 학회 유닛에게 영구 적용", "unit": "학회 유닛 · 길드 %d/%d" % [members, limit], "random": "상점 레벨이 오를수록 더 좋은 상품", "special": "마법 토큰 수입 아티팩트 · 상점 강화"}[tab]
	if _offers().is_empty():hint.text = "지금은 상점이 닫혀 있습니다. 학회를 켠 전투가 끝나면 열립니다."
	var count: int = offers.size() + (1 if tab == "special" else 0)
	# A phone shows three cards a row (four as two by two); a wide screen four in one row.
	var cols: int = clampi(count, 1, 4) if wide else 2 if count == 4 else clampi(count, 1, 3);shelf.columns = cols
	var per_row: int = 4 if wide else 3
	var inner: float = width - 16 - 28
	var w: float = floorf(minf(200, (inner - 10 * (per_row - 1)) / per_row));var h: float = clampf(w * 1.5, 160, 250)
	# The tallest tab sets the shelf's height, so the window keeps its size between tabs.
	var most: int = 1
	for key in ["stat", "unit", "random", "special"]:most = maxi(most, _offers().filter(func(o):return in_tab(o, key)).size() + (1 if key == "special" else 0))
	var rows: int = 1 if wide or most <= 3 else 2
	if rows == 2:h = minf(h, floorf((view.y - 290) / 2.0) - 44)
	# Two by two: wider cards.
	if cols == 2 and count == 4:w = floorf(minf(140, (inner - 10) / 2.0))
	shelf_box.custom_minimum_size.y = rows * (h + 38) + (rows - 1) * 12
	for o in offers:shelf.add_child(_cell(o, Vector2(w, h)))
	if tab == "special" and not _offers().is_empty():shelf.add_child(_upgrade_cell(Vector2(w, h)))
	call_deferred("_fit")

func _cell(o: Dictionary, size_: Vector2) -> VBoxContainer:
	var run: RunState = _run();var cell := VBoxContainer.new();cell.name = String(o.id);cell.add_theme_constant_override("separation", 6)
	o["price"] = MagicShopRules.price(o)
	var card: ArenaCard = unit_card(o) if o.category == "unit" else product_card(run, o)
	card.name = "Card";card.custom_minimum_size = size_;cell.add_child(card)
	var id: String = o.id;ArenaUI.bind(card, _show.bind(id))
	var buy := _buy_button(cell, size_.x)
	if o.bought:buy.text = "구매 완료";buy.disabled = true
	else:
		ArenaUI.price_button(buy, "", "magic_token", int(o.price), 14);buy.custom_minimum_size.x = size_.x * .78
		buy.disabled = SynergyCatalog.magic_tokens(run) < int(o.price)
		ArenaUI.bind(buy, _buy.bind(id))
	return cell
func _buy_button(cell: Control, w: float) -> Button:
	var buy := Button.new();buy.name = "Buy";buy.custom_minimum_size = Vector2(w * .78, 32);buy.size_flags_horizontal = Control.SIZE_SHRINK_CENTER;cell.add_child(buy);return buy
## 상점 강화: the next level as a card; its button raises the shop.
func _upgrade_cell(size_: Vector2) -> VBoxContainer:
	var run: RunState = _run();var cost: int = MagicShopRules.upgrade_cost(run);var cell := VBoxContainer.new();cell.name = "Upgrade";cell.add_theme_constant_override("separation", 6)
	var card := ArenaCard.new();card.name = "Card";card.card_type = "product";card.slot_kind = "item";card.kind = "magic_token";card.title = "상점 강화";card.rarity = Color("ffd36b")
	card.tag_text = "최대 레벨" if cost < 0 else "Lv.%d → %d" % [MagicShopRules.level(run), MagicShopRules.level(run) + 1];card.description = UPGRADE_TEXT
	card.custom_minimum_size = size_;cell.add_child(card);ArenaUI.bind(card, _show_upgrade)
	var buy := _buy_button(cell, size_.x)
	if cost < 0:buy.text = "최대 레벨";buy.disabled = true
	else:
		ArenaUI.price_button(buy, "", "magic_token", cost, 14);buy.custom_minimum_size.x = size_.x * .78
		buy.disabled = SynergyCatalog.magic_tokens(run) < cost;ArenaUI.bind(buy, _upgrade)
	return cell
## A 학회 unit as the recruit room's card.
static func unit_card(o: Dictionary) -> ArenaCard:
	var type_id: int = int(o.kind);var data: UnitData = CharacterCatalog.all()[type_id]
	var b := ArenaCard.new();b.card_type = "recruit";b.type_id = type_id;b.title = data.display_name;b.text = data.display_name + " · 정보";b.description = " / ".join(data.tags)
	b.stats_summary = "HP %d · ATK %s" % [int(UnitBalance.max_hp(data)), ArenaUI.number(data.attack)];b.sold = o.bought;b.synergies = SynergyCatalog.of(type_id);return b
## Every other offer as the shop room's product card.
static func product_card(run: RunState, o: Dictionary) -> ArenaCard:
	var b := ArenaCard.new();b.card_type = "product";b.sold = o.bought;b.title = title_of(o);b.slot_kind = "item"
	match String(o.category):
		"card":
			var card: StrategyCardData = StrategyCardCatalog.get_card(StringName(o.kind));b.slot_kind = "card";b.kind = String(o.kind);b.description = card.description;b.tag_text = "전략카드";b.rule_text = card.rule_line()
		"item", "pack":
			var item: ItemData = ItemCatalog.get_item(StringName(o.kind));b.kind = String(o.kind);b.description = ItemCatalog.body_text(item)
			b.tag_text = "꾸러미" if o.category == "pack" else ItemCatalog.grade_name(StringName(o.kind));b.rarity = Art.tint(o)
			if o.category == "item":b.item_grade = item.grade
		_:
			b.kind = Art.icon(o);b.tag_text = Art.tag(o);b.rarity = Art.tint(o);b.description = short_of(run, o)
	return b
## The line on a product card (the full text is in its window).
static func short_of(run: RunState, o: Dictionary) -> String:
	match String(o.category):
		"stat":return "+%d%s · 영구" % [roundi(float(o.amount)), "%" if MagicShopRules.STATS[o.kind][2] else ""]
		"artifact":return String(ArtifactCatalog.DEFS[StringName(o.kind)].text)
	return text_of(run, o)

static func title_of(o: Dictionary) -> String:
	match String(o.category):
		"stat":return String(MagicShopRules.STATS[o.kind][0])
		"item", "pack":return ItemCatalog.get_item(StringName(o.kind)).display_name
		"card":return StrategyCardCatalog.get_card(StringName(o.kind)).display_name
		"unit":return CharacterCatalog.all()[int(o.kind)].display_name
		"artifact":return ArtifactCatalog.name_of(StringName(o.kind))
		"heal":return "HP 회복"
		"exp":return "경험치"
		"revive":return "유닛 부활"
	return ""
## The short line under the name in the short window.
static func line_of(run: RunState, o: Dictionary) -> String:
	match String(o.category):
		"stat":return "학술 훈련 · +%d%s" % [roundi(float(o.amount)), "%" if MagicShopRules.STATS[o.kind][2] else ""]
		"heal", "exp", "revive":return "소모품"
		"artifact":return "아티팩트 · " + ArtifactCatalog.GRADE_NAMES[ArtifactCatalog.grade_of(StringName(o.kind))]
	return ""
## The full text of the offers shown in the short window.
static func text_of(run: RunState, o: Dictionary) -> String:
	match String(o.category):
		"stat":
			var now: float = MagicShopRules.stat_total(run, String(o.kind))
			return "모든 학회 유닛(지금 있는 유닛과 앞으로 얻을 유닛)이 영구히 %s를 얻는다.\n지금까지: %s" % [MagicShopRules.stat_line(o.kind, float(o.amount)), MagicShopRules.stat_line(o.kind, now)]
		"heal":return "살아 있는 모든 유닛이 최대 HP의 %d%%를 회복한다." % roundi(float(o.get("amount", .3)) * 100)
		"exp":return "모든 유닛이 경험치 +%d를 얻는다." % int(o.get("amount", 60))
		"revive":return "쓰러진 유닛 1명을 골라 HP %d%%로 부활시킨다." % roundi(float(o.get("amount", MagicShopRules.REVIVE_HP)) * 100)
		"artifact":
			var d: Dictionary = ArtifactCatalog.DEFS[StringName(o.kind)]
			return "%s\n\n%s" % [d.text, d.flavor]
	return ""

## A card tapped: a unit opens its sheet; an item, pack or strategy card its card with a 구매
## button; the rest a short window with the text and the button.
func _show(id: String) -> void:
	var o: Dictionary = {}
	for x in _offers():
		if x.id == id:o = x
	if o.is_empty():return
	var run: RunState = _run();var can: bool = not o.bought and SynergyCatalog.magic_tokens(run) >= int(o.price);var action: String = "" if o.bought else "구매"
	detail_offer = id
	match String(o.category):
		"unit":UnitInfoSheet.open(self, int(o.kind))
		"item", "pack":detail.open_item(0, StringName(o.kind), ItemCatalog.get_item(StringName(o.kind)), Color(0, 0, 0, 0), action, can, int(o.price))
		"card":detail.open(0, StringName(o.kind), action, can, 0, int(o.price))
		_:_info(title_of(o), line_of(run, o), text_of(run, o), o, int(o.price), can and not o.bought, _buy.bind(id), o.bought)
func _show_upgrade() -> void:
	var run: RunState = _run();var cost: int = MagicShopRules.upgrade_cost(run)
	_info("상점 강화", "Lv.%d → %d" % [MagicShopRules.level(run), MagicShopRules.level(run) + 1] if cost >= 0 else "최대 레벨", UPGRADE_TEXT, {"category": "upgrade", "kind": "upgrade", "bought": cost < 0}, maxi(cost, 0), cost >= 0 and SynergyCatalog.magic_tokens(run) >= cost, _upgrade, cost < 0)

## The short window: the card's art, name, tag and text, one 구매 button.
func _info(heading: String, tag: String, body: String, o: Dictionary, price: int, enabled: bool, action: Callable, done: bool) -> void:
	if is_instance_valid(info):info.queue_free()
	info = Control.new();info.name = "Info";info.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);info.mouse_filter = Control.MOUSE_FILTER_STOP;info.z_index = 5;add_child(info)
	var dim := ColorRect.new();dim.color = Color(.01, .02, .05, .75);dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);info.add_child(dim)
	var shut: Control = info
	dim.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and not e.pressed:shut.queue_free())
	var box := PanelContainer.new();var style: StyleBoxFlat = ArenaUI.window_style();style.border_color = Art.tint(o);box.add_theme_stylebox_override("panel", style);info.add_child(box)
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:m.add_theme_constant_override("margin_" + side, 14)
	box.add_child(m)
	var col := VBoxContainer.new();col.add_theme_constant_override("separation", 8);m.add_child(col)
	var row := HBoxContainer.new();row.add_theme_constant_override("separation", 10);col.add_child(row)
	var pic := OfferPicture.new();pic.offer = o;pic.custom_minimum_size = Vector2(64, 64);row.add_child(pic)
	var words := VBoxContainer.new();words.size_flags_horizontal = Control.SIZE_EXPAND_FILL;words.alignment = BoxContainer.ALIGNMENT_CENTER;row.add_child(words)
	var name_label := Label.new();name_label.text = heading;name_label.add_theme_font_override("font", ArenaUI.heading_font());name_label.add_theme_font_size_override("font_size", 18);name_label.add_theme_color_override("font_color", Art.tint(o).lightened(.35));words.add_child(name_label)
	var tag_label := Label.new();tag_label.text = tag;tag_label.add_theme_font_size_override("font_size", 12);tag_label.add_theme_color_override("font_color", ArenaUI.MUTED);words.add_child(tag_label)
	var width: float = minf(400, get_viewport_rect().size.x - 32)
	var text := RichTextLabel.new();text.name = "Text";text.bbcode_enabled = true;text.fit_content = true;text.scroll_active = false;text.custom_minimum_size.x = width - 64;text.text = Keywords.bbcode(body);text.add_theme_font_size_override("normal_font_size", 13);col.add_child(text)
	var buy := Button.new();buy.name = "Buy";buy.custom_minimum_size = Vector2(0, 44);col.add_child(buy)
	if done:buy.text = "구매 완료" if o.category != "upgrade" else "최대 레벨";buy.disabled = true
	else:
		ArenaUI.price_button(buy, "구매" if o.category != "upgrade" else "강화", "magic_token", price);buy.disabled = not enabled
		ArenaUI.bind(buy, func():shut.queue_free();action.call())
	box.custom_minimum_size.x = width
	_center.call_deferred(box)

func _buy(id: String) -> void:
	var o: Dictionary = {}
	for x in _offers():
		if x.id == id:o = x
	if o.get("category", "") == "revive":_pick_revive(id);return
	_finish(SynergyCatalog.magic_buy(controller.guild, id, controller.content))
## 부활: the fallen units as cards; the one tapped comes back.
func _pick_revive(id: String) -> void:
	var fallen: Array = controller.guild.all_members().filter(func(m):return not m.is_alive())
	if fallen.is_empty():note.text = "쓰러진 유닛이 없습니다";return
	if is_instance_valid(info):info.queue_free()
	info = Control.new();info.name = "Revive";info.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);info.mouse_filter = Control.MOUSE_FILTER_STOP;info.z_index = 5;add_child(info)
	var dim := ColorRect.new();dim.color = Color(.01, .02, .05, .75);dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);info.add_child(dim)
	var shut: Control = info
	dim.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and not e.pressed:shut.queue_free())
	var box := PanelContainer.new();box.add_theme_stylebox_override("panel", ArenaUI.window_style());info.add_child(box)
	var col := VBoxContainer.new();col.add_theme_constant_override("separation", 8);box.add_child(col)
	var h := Label.new();h.text = "부활시킬 유닛을 고르세요";h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;h.add_theme_font_override("font", ArenaUI.heading_font());col.add_child(h)
	var strip := ScrollContainer.new();strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;strip.custom_minimum_size = Vector2(minf(420, get_viewport_rect().size.x - 40), 96);col.add_child(strip)
	var row := HBoxContainer.new();row.add_theme_constant_override("separation", 4);strip.add_child(row)
	for member in fallen:
		var c := ArenaCard.new();c.card_type = "mini_member";c.type_id = member.unit_type_id;c.subtitle = "%s · Lv.%d" % [ArenaUI.member_label(member.member_id), member.level];c.hp = 0;c.hp_max = controller.guild.member_max_hp(member);c.dead = true;c.custom_minimum_size = Vector2(80, 90);row.add_child(c)
		var mid: String = member.member_id
		ArenaUI.bind(c, func():shut.queue_free();_finish(SynergyCatalog.magic_buy(controller.guild, id, controller.content, mid)))
	_center.call_deferred(box)
func _center(box: Control) -> void:
	if not is_instance_valid(box):return
	box.reset_size();box.position = (get_viewport_rect().size - box.size) * .5
func _upgrade() -> void:
	var rng: RandomNumberGenerator = controller.content.rng if controller.content != null else RandomNumberGenerator.new()
	_finish(MagicShopRules.upgrade(controller.guild, rng))
func _finish(result: Dictionary) -> void:
	if not result.ok:
		note.text = {"guild_full": "길드 인원이 가득 찼습니다 · 길드를 확장하세요", "funds": "마법 토큰이 부족합니다"}.get(String(result.code), "구매할 수 없습니다");return
	note.text = String(result.get("text", "상점 Lv.%d" % int(result.get("level", 0))))
	# Saved at once, like any other purchase.
	controller._autosave();bought.emit()
	call_deferred("render")
	call_deferred("_fit")

## An offer's art, large, on a glow of its colour (the short window).
class OfferPicture extends Control:
	var offer: Dictionary
	func _draw() -> void:
		var col: Color = Art.tint(offer);var mid: Vector2 = size * .5
		draw_style_box(ArenaUI.box(Color(col, .14), Color(col, .6)), Rect2(Vector2.ZERO, size))
		VfxArt.glow(self, mid, 30, col, .25)
		Art.draw_art(self, offer, mid, 1.5, 1.0)

## The art, colour and tag of an offer that is not an item, card or unit.
class Art extends RefCounted:
	static func tag(o: Dictionary) -> String:
		match String(o.category):
			"stat":return "학술 훈련"
			"item":return "아이템"
			"pack":return "꾸러미"
			"card":return "전략카드"
			"unit":return "유닛"
			"artifact":return "아티팩트"
			"upgrade":return "상점"
		return "소모품"
	static func tint(o: Dictionary) -> Color:
		match String(o.category):
			"stat":return SynergyCatalog.color_of(SynergyCatalog.MAGIC)
			"item", "pack":return ItemCatalog.grade_color(StringName(o.kind)) if o.category == "item" else PackRules.color(StringName(o.kind))
			"card":return Color("c49dff")
			"unit":return UnitRarity.color(int(o.kind))
			"artifact":return ArtifactCatalog.color_of(StringName(o.kind))
			"upgrade":return Color("ffd36b")
		return Color("83efc4")
	static func icon(o: Dictionary) -> String:
		match String(o.category):
			"stat":return {"attack": "stat/attack", "magic": "stat/magic", "hp": "stat/hp", "defense": "stat/defense", "atk_speed": "stat/atk_speed", "element": "stat/element"}.get(String(o.kind), "star")
			"heal":return "status/heal"
			"exp":return "exp"
			"revive":return "revive"
			"artifact":return String(ArtifactCatalog.DEFS[StringName(o.kind)].icon)
			"upgrade":return "magic_token"
		return String(o.kind)
	## The offer's art centred on `mid` (k = 1: the card's size).
	static func draw_art(c: CanvasItem, o: Dictionary, mid: Vector2, k: float, dim: float) -> void:
		match String(o.category):
			"unit":UnitIcon.draw(c, Rect2(mid - Vector2(19, 19) * k, Vector2(38, 38) * k), int(o.kind), dim)
			"card":StrategyCardArt.draw(c, Rect2(mid - Vector2(14, 18) * k, Vector2(28, 36) * k), String(o.kind), "ready", "", 0, 0)
			_:ArenaIcon.draw(c, mid, icon(o), 32 * k, Color(1, 1, 1, dim))
