class_name MagicShop
extends Control
## 마법 토큰 상점 (학회): opens over the result page of a battle fought with 학회 on, while the shop
## is open (SynergyCatalog.magic_shop). The head shows the shop level and the 마법 토큰 held; the
## stock (MagicShopRules) sits in four sections of cards: 학회 스탯 강화, 무작위 상품, 학회 유닛
## and 특별 (the 아티팩트 and 상점 강화). Each card has its 구매 button under it; tapping the card
## shows it in full: a unit its unit sheet, an item / pack / strategy card its card, the rest a
## short window. Nothing scrolls but a section's row of cards. Closes on ✕ or the backdrop.
signal bought
var controller: TowerController
var panel: PanelContainer
var sections: GridContainer
var wallet: Label
var level_label: Label
var note: Label
var detail: CardDetail
var detail_offer: String = ""
var info: Control
## A card's size: set by _layout from the width (four cards a row always fit).
var card_size := Vector2(76, 88)
const BUY_H: float = 28

static func open(host: Node, tower: TowerController) -> MagicShop:
	var shop := MagicShop.new();shop.controller = tower;host.get_window().add_child(shop);return shop

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter = Control.MOUSE_FILTER_STOP;z_index = 55;add_to_group(DragScroll.MODAL);theme = ArenaUI.get_theme()
	var backdrop := ColorRect.new();backdrop.color = Color(0, 0, .02, .7);backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(backdrop)
	backdrop.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:queue_free())
	panel = PanelContainer.new();var style: StyleBoxFlat = ArenaUI.window_style();style.border_color = SynergyCatalog.color_of(SynergyCatalog.MAGIC);panel.add_theme_stylebox_override("panel", style);add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:margin.add_theme_constant_override("margin_" + side, 10)
	panel.add_child(margin)
	var column := VBoxContainer.new();column.add_theme_constant_override("separation", 6);margin.add_child(column)
	var head := HBoxContainer.new();head.add_theme_constant_override("separation", 8);column.add_child(head)
	var emblem := Control.new();emblem.custom_minimum_size = Vector2(34, 34);emblem.draw.connect(func():SynergyCatalog.draw_badge(emblem, Vector2(17, 17), 16, SynergyCatalog.MAGIC, true, 14));head.add_child(emblem)
	var names := VBoxContainer.new();names.size_flags_horizontal = Control.SIZE_EXPAND_FILL;names.add_theme_constant_override("separation", -2);head.add_child(names)
	var title := Label.new();title.text = "마법 토큰 상점";title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 17);title.add_theme_color_override("font_color", Color("ddd6ff"));names.add_child(title)
	level_label = Label.new();level_label.name = "Level";level_label.add_theme_font_override("font", ArenaUI.heading_font());level_label.add_theme_font_size_override("font_size", 12);level_label.add_theme_color_override("font_color", Color("b8aaff"));names.add_child(level_label)
	# Wallet: the token and the count, large, on a chip.
	var chip := PanelContainer.new();var chip_style: StyleBoxFlat = ArenaUI.box(Color("201c3c"), Color("8f8cff"));chip_style.set_corner_radius_all(18);chip_style.content_margin_left = 8;chip_style.content_margin_right = 12;chip.add_theme_stylebox_override("panel", chip_style);head.add_child(chip)
	var purse := HBoxContainer.new();purse.add_theme_constant_override("separation", 4);chip.add_child(purse)
	var coin := TextureRect.new();coin.texture = ArenaIcon.texture("magic_token");coin.custom_minimum_size = Vector2(24, 24);coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE;coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED;purse.add_child(coin)
	wallet = Label.new();wallet.name = "Wallet";wallet.add_theme_font_override("font", ArenaUI.numbers_font());wallet.add_theme_font_size_override("font_size", 20);wallet.add_theme_color_override("font_color", Color("ddd6ff"));purse.add_child(wallet)
	var close := ArenaUI.nav_button("close", queue_free);close.custom_minimum_size = Vector2(38, 38);head.add_child(close)
	sections = GridContainer.new();sections.name = "Sections";sections.size_flags_vertical = Control.SIZE_EXPAND_FILL;sections.add_theme_constant_override("h_separation", 12);sections.add_theme_constant_override("v_separation", 6);column.add_child(sections)
	note = Label.new();note.name = "Note";note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;note.add_theme_font_size_override("font_size", 11);note.add_theme_color_override("font_color", ArenaUI.MUTED);note.text = "카드를 누르면 자세히 볼 수 있습니다 · 다음 전투 전까지";column.add_child(note)
	var layer := CanvasLayer.new();layer.layer = 70;add_child(layer)
	detail = CardDetail.new();detail.name = "OfferDetail";detail.price_icon = "magic_token";layer.add_child(detail)
	detail.action_pressed.connect(func(_id):_buy(detail_offer);detail.hide())
	get_viewport().size_changed.connect(_layout);_layout();render()
	if UiMotion.enabled:panel.modulate.a = 0;create_tween().tween_property(panel, "modulate:a", 1.0, .18)

func _layout() -> void:
	var view: Vector2 = get_viewport_rect().size;var wide: bool = view.x >= 760
	sections.columns = 2 if wide else 1
	var width: float = minf(900 if wide else 460, view.x - 12)
	var style: StyleBox = panel.get_theme_stylebox("panel")
	var inner: float = width - 20 - style.get_margin(SIDE_LEFT) - style.get_margin(SIDE_RIGHT)
	var section: float = (inner - 12) / 2.0 if wide else inner
	var w: float = clampf(floorf((section - 18) / 4.0), 62, 104);var new_size := Vector2(w, roundf(clampf(w * 1.12, 80, 112)))
	var changed: bool = new_size != card_size;card_size = new_size
	panel.custom_minimum_size = Vector2.ZERO;panel.size = Vector2(width, 0)
	if changed and is_instance_valid(sections) and sections.get_child_count() > 0:render()
	call_deferred("_fit")
## The window as tall as its content (never past the screen), centred.
func _fit() -> void:
	var view: Vector2 = get_viewport_rect().size
	panel.size = Vector2(panel.size.x, minf(view.y - 16, panel.get_combined_minimum_size().y));panel.position = (view - panel.size) * .5

func _run() -> RunState:return controller.guild.state
func _offers() -> Array:return SynergyCatalog.magic_shop(_run()).get("offers", [])

func render() -> void:
	var run: RunState = _run();var lv: int = MagicShopRules.level(run)
	wallet.text = str(SynergyCatalog.magic_tokens(run));level_label.text = "상점 Lv.%d / %d" % [lv, MagicShopRules.MAX_LEVEL]
	for child in sections.get_children():sections.remove_child(child);child.queue_free()
	var offers: Array = _offers()
	if offers.is_empty():
		var closed := Label.new();closed.text = "지금은 상점이 닫혀 있습니다.\n학회를 켠 전투가 끝나면 열립니다.";closed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;closed.add_theme_color_override("font_color", ArenaUI.MUTED);sections.add_child(closed);return
	_section("학회 스탯 강화", "모든 학회 유닛 · 영구", offers.filter(func(o):return o.category == "stat"), "Stats")
	_section("무작위 상품", "", offers.filter(func(o):return not o.category in ["stat", "unit", "artifact"]), "Random")
	_section("학회 유닛", "", offers.filter(func(o):return o.category == "unit"), "Units")
	_section("특별", "마법 토큰 수입 강화 · 상점 강화", offers.filter(func(o):return o.category == "artifact"), "Special", true)
	call_deferred("_fit")

## One section: its heading and a row of cards (the row alone may scroll sideways).
func _section(heading: String, hint: String, offers: Array, key: String, upgrade: bool = false) -> void:
	var box := VBoxContainer.new();box.name = key;box.add_theme_constant_override("separation", 3);box.size_flags_horizontal = Control.SIZE_EXPAND_FILL;sections.add_child(box)
	var top := HBoxContainer.new();top.add_theme_constant_override("separation", 6);box.add_child(top)
	var h := Label.new();h.text = heading;h.add_theme_font_override("font", ArenaUI.heading_font());h.add_theme_font_size_override("font_size", 13);h.add_theme_color_override("font_color", Color("e6e0ff"));top.add_child(h)
	if not hint.is_empty():
		var t := Label.new();t.text = hint;t.clip_text = true;t.size_flags_horizontal = Control.SIZE_EXPAND_FILL;t.add_theme_font_size_override("font_size", 10);t.add_theme_color_override("font_color", ArenaUI.MUTED);top.add_child(t)
	var strip := ScrollContainer.new();strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER;strip.custom_minimum_size.y = card_size.y + 4 + BUY_H;box.add_child(strip)
	var row := HBoxContainer.new();row.name = "Row";row.add_theme_constant_override("separation", 6);strip.add_child(row)
	for o in offers:row.add_child(_cell(o))
	if upgrade:row.add_child(_upgrade_cell())

func _cell(o: Dictionary) -> VBoxContainer:
	var run: RunState = _run();var cell := VBoxContainer.new();cell.name = String(o.id);cell.add_theme_constant_override("separation", 4)
	o["price"] = MagicShopRules.price(o)
	var card := OfferCard.new();card.name = "Card";card.offer = o;card.title = title_of(o);card.line = line_of(run, o);card.custom_minimum_size = card_size;cell.add_child(card)
	var id: String = o.id;ArenaUI.bind(card, _show.bind(id))
	var buy := Button.new();buy.name = "Buy";buy.custom_minimum_size = Vector2(card_size.x, BUY_H);cell.add_child(buy)
	if o.bought:buy.text = "구매 완료";buy.disabled = true;buy.add_theme_font_size_override("font_size", 11)
	else:
		ArenaUI.price_button(buy, "", "magic_token", int(o.price), 14);buy.custom_minimum_size = Vector2(card_size.x, BUY_H)
		buy.disabled = SynergyCatalog.magic_tokens(run) < int(o.price)
		ArenaUI.bind(buy, _buy.bind(id))
	_slim(buy)
	return cell

## A 구매 button as low as BUY_H (the price chip's own margins would make it taller).
static func _slim(buy: Button) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb: StyleBox = buy.get_theme_stylebox(state)
		if sb == null:continue
		# price_button made these for this button alone: set in place (a copy would lose its frame).
		sb.content_margin_top = 0;sb.content_margin_bottom = 0
## 상점 강화: the next level as a card; its button raises the shop.
func _upgrade_cell() -> VBoxContainer:
	var run: RunState = _run();var cost: int = MagicShopRules.upgrade_cost(run);var cell := VBoxContainer.new();cell.name = "Upgrade";cell.add_theme_constant_override("separation", 4)
	var card := OfferCard.new();card.name = "Card";card.offer = {"id": "upgrade", "category": "upgrade", "kind": "upgrade", "bought": cost < 0};card.title = "상점 강화"
	card.line = "최대 레벨" if cost < 0 else "Lv.%d → %d" % [MagicShopRules.level(run), MagicShopRules.level(run) + 1];card.custom_minimum_size = card_size;cell.add_child(card)
	ArenaUI.bind(card, _show_upgrade)
	var buy := Button.new();buy.name = "Buy";buy.custom_minimum_size = Vector2(card_size.x, BUY_H);cell.add_child(buy)
	if cost < 0:buy.text = "최대";buy.disabled = true;buy.add_theme_font_size_override("font_size", 11)
	else:
		ArenaUI.price_button(buy, "", "magic_token", cost, 14);buy.custom_minimum_size = Vector2(card_size.x, BUY_H)
		buy.disabled = SynergyCatalog.magic_tokens(run) < cost;ArenaUI.bind(buy, _upgrade)
	_slim(buy)
	return cell

static func title_of(o: Dictionary) -> String:
	match String(o.category):
		"stat":return String(MagicShopRules.STATS[o.kind][0])
		"item":return ItemCatalog.get_item(StringName(o.kind)).display_name
		"pack":return "%s 꾸러미" % PackRules.grade_name(StringName(o.kind))
		"card":return StrategyCardCatalog.get_card(StringName(o.kind)).display_name
		"unit":return CharacterCatalog.all()[int(o.kind)].display_name
		"artifact":return ArtifactCatalog.name_of(StringName(o.kind))
		"heal":return "HP 회복"
		"exp":return "경험치"
		"revive":return "유닛 부활"
	return ""
## The short line under the card's name.
static func line_of(run: RunState, o: Dictionary) -> String:
	match String(o.category):
		"stat":return "+%d%s" % [roundi(float(o.amount)), "%" if MagicShopRules.STATS[o.kind][2] else ""]
		"heal":return "HP %d%%" % roundi(float(o.get("amount", .3)) * 100)
		"exp":return "+%d" % int(o.get("amount", 60))
		"revive":return "HP %d%%" % roundi(float(o.get("amount", MagicShopRules.REVIVE_HP)) * 100)
		"unit":return UnitRarity.label(int(o.kind))
		"item", "pack":return ItemCatalog.grade_name(StringName(o.kind)) if o.category == "item" else "꾸러미"
		"card":return "전략카드"
		"artifact":return ArtifactCatalog.GRADE_NAMES[ArtifactCatalog.grade_of(StringName(o.kind))]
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
static func upgrade_text(run: RunState) -> String:
	var lv: int = MagicShopRules.level(run)
	if lv >= MagicShopRules.MAX_LEVEL:return "상점이 최대 레벨입니다."
	var nx: int = lv + 1;var lines: Array = []
	lines.append("학회 스탯 강화 %d개 · 무작위 상품 %d개 · 학회 유닛 %d개" % [MagicShopRules.STAT_SLOTS[nx - 1], MagicShopRules.RANDOM_SLOTS[nx - 1], MagicShopRules.UNIT_SLOTS[nx - 1]])
	lines.append("스탯 강화량: %s → %s (예시)" % [MagicShopRules.stat_line("magic", MagicShopRules.stat_amount("magic", lv)), MagicShopRules.stat_line("magic", MagicShopRules.stat_amount("magic", nx))])
	var odds: Array = MagicShopRules.UNIT_ODDS[nx - 1];var parts: Array = []
	for i in range(odds.size()):
		if float(odds[i]) > 0:parts.append("%s %d%%" % [UnitRarity.NAMES[i + 1], roundi(float(odds[i]))])
	lines.append("학회 유닛: " + " · ".join(parts))
	var items: Array = []
	for g in MagicShopRules.ITEM_ODDS[nx - 1]:items.append("%s %d%%" % [ItemTuning.GRADE_NAMES[g], roundi(float(MagicShopRules.ITEM_ODDS[nx - 1][g]))])
	lines.append("무작위 아이템: " + " · ".join(items))
	match nx:
		2:lines.append("새 상품: 희귀 아이템 꾸러미")
		3:lines.append("새 상품: 영웅 · 전설 아이템 꾸러미, 유닛 부활, 아티팩트 [성과]")
		4:lines.append("새 상품: 아티팩트 [결말]")
	lines.append("강화하면 바로 새 레벨의 상품으로 바뀝니다.")
	return "\n".join(lines)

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
	_info("상점 강화", "Lv.%d → %d" % [MagicShopRules.level(run), MagicShopRules.level(run) + 1] if cost >= 0 else "최대 레벨", upgrade_text(run), {"category": "upgrade", "kind": "upgrade", "bought": cost < 0}, maxi(cost, 0), cost >= 0 and SynergyCatalog.magic_tokens(run) >= cost, _upgrade, cost < 0)

## The short window: the card's art, name, tag and text, one 구매 button.
func _info(heading: String, tag: String, body: String, o: Dictionary, price: int, enabled: bool, action: Callable, done: bool) -> void:
	if is_instance_valid(info):info.queue_free()
	info = Control.new();info.name = "Info";info.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);info.mouse_filter = Control.MOUSE_FILTER_STOP;info.z_index = 5;add_child(info)
	var dim := ColorRect.new();dim.color = Color(.01, .02, .05, .75);dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);info.add_child(dim)
	var shut: Control = info
	dim.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and not e.pressed:shut.queue_free())
	var box := PanelContainer.new();var style: StyleBoxFlat = ArenaUI.window_style();style.border_color = OfferCard.tint(o);box.add_theme_stylebox_override("panel", style);info.add_child(box)
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:m.add_theme_constant_override("margin_" + side, 14)
	box.add_child(m)
	var col := VBoxContainer.new();col.add_theme_constant_override("separation", 8);m.add_child(col)
	var row := HBoxContainer.new();row.add_theme_constant_override("separation", 10);col.add_child(row)
	var pic := OfferPicture.new();pic.offer = o;pic.custom_minimum_size = Vector2(64, 64);row.add_child(pic)
	var words := VBoxContainer.new();words.size_flags_horizontal = Control.SIZE_EXPAND_FILL;words.alignment = BoxContainer.ALIGNMENT_CENTER;row.add_child(words)
	var name_label := Label.new();name_label.text = heading;name_label.add_theme_font_override("font", ArenaUI.heading_font());name_label.add_theme_font_size_override("font_size", 18);name_label.add_theme_color_override("font_color", OfferCard.tint(o).lightened(.35));words.add_child(name_label)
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
		var col: Color = OfferCard.tint(offer);var mid: Vector2 = size * .5
		draw_style_box(ArenaUI.box(Color(col, .14), Color(col, .6)), Rect2(Vector2.ZERO, size))
		VfxArt.glow(self, mid, 30, col, .25)
		OfferCard.draw_art(self, offer, mid, 1.5, 1.0)

## One offer as a card: a tag chip, the art, the name and a short line; dimmed once bought.
class OfferCard extends Button:
	var offer: Dictionary
	var title: String
	var line: String
	static func tag(o: Dictionary) -> String:
		match String(o.category):
			"stat":return "강화"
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
			"heal":return "heart"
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
	func _ready() -> void:
		flat = true;focus_mode = Control.FOCUS_NONE;mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	func _draw() -> void:
		var col: Color = tint(offer);var sold: bool = offer.get("bought", false);var dim: float = .4 if sold else 1.0
		var box := ArenaUI.box(Color("171a31"), Color(col, .75));box.set_border_width_all(2);box.set_corner_radius_all(ArenaUI.RADIUS_CARD);draw_style_box(box, Rect2(Vector2.ZERO, size))
		draw_rect(Rect2(3, 3, size.x - 6, 3), Color(col, .45 * dim))
		var font: Font = ArenaUI.heading_font();var t: String = tag(offer)
		var tw: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 10
		draw_style_box(ArenaUI.box(Color(col, .22), Color(col, .7)), Rect2(5, 8, minf(tw, size.x - 10), 14))
		draw_string(font, Vector2(10, 18.5), t, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 9, Color(col.lightened(.4), dim))
		var k: float = clampf(minf(size.x / 76.0, (size.y - 52) / 36.0), .8, 1.4)
		var mid := Vector2(size.x * .5, 24 + (size.y - 54) * .5)
		VfxArt.glow(self, mid, 24 * k, col, .18 * dim)
		draw_art(self, offer, mid, k, dim)
		var fs: int = (11 if title.length() <= 6 else 10) + (1 if size.x >= 90 else 0)
		draw_string(font, Vector2(3, size.y - 18), title, HORIZONTAL_ALIGNMENT_CENTER, size.x - 6, fs, Color(Color("eef1fa"), dim))
		draw_string(font, Vector2(3, size.y - 6), line, HORIZONTAL_ALIGNMENT_CENTER, size.x - 6, 10, Color(col.lightened(.35), .9 * dim))
		if sold:
			var band := Rect2(Vector2(0, mid.y - 10), Vector2(size.x, 20));draw_rect(band, Color(0, 0, 0, .6))
			draw_string(font, Vector2(0, band.get_center().y + 4), "구매 완료" if offer.category != "upgrade" else "최대", HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Color("c9d0e6"))
