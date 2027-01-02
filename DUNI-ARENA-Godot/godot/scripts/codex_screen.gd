class_name CodexScreen
extends Control
## 도감 from the main menu: every unit, item, strategy card, room event, damage tag, boss,
## 상태이상 (StatusCatalog) and enemy special strategy, as a
## card grid (the only part that scrolls) above a fixed detail panel (beside it on wide screens).
## Read-only: built from the same catalogues the game plays with.
signal closed
const TABS = [["unit","유닛"],["item","아이템"],["artifact","아티팩트"],["card","전략카드"],["event","이벤트"],["tag","피해태그"],["status","상태이상"],["boss","보스"],["plan","특수전략"],["trial","시련"],["synergy","시너지"]]
## 시련: what each kind does on top of its own description.
const TRIAL_RULES = {&"counter":"적이 받는 해당 피해 -60%", &"environment":"아군 · 적 모두에게 적용", &"empower":"그 방의 적에게만 적용", &"reward":"방이 어려워지는 대신 보상 증가", &"constraint":"플레이어의 선택지를 줄임", &"structure":"구조물 자리에는 유닛을 놓을 수 없음"}
## Rooms and events: [key, icon, name, description].
const EVENTS = [
	["battle","battle","전투","적을 모두 쓰러뜨리면 골드와 토큰을 얻는다. 지면 플레이어 HP가 줄고, 남은 적의 상태 그대로 다시 도전할 수 있다."],
	["miniboss","miniboss","미니보스","각 챕터 3층. 샷건 마스터가 정예로 호위와 함께 나온다. 보상 700 G · 토큰 2."],
	["boss","boss","챕터 보스","각 챕터 5층(5 · 10 · 15 · 20층). 왕실 전사가 혼자 나온다. 보상 1,000 G · 토큰 3, 쓰러뜨리면 다음 챕터가 열린다."],
	["recruit","recruit","길드원 모집","후보 5명 중 토큰으로 영입한다. 후보는 영입 가격(희귀도)별 확률로 뜨고, 리롤은 200 G."],
	["shop","shop","상점","아이템과 전략카드를 골드로 산다."],
	["rest","rest","길드 휴식소","넷 중 하나: 플레이어 HP +20 · 골드 400과 토큰 2 · 생존 유닛 HP +40% · 사망 유닛 최대 4명 부활(HP 20%)."],
	["hotSpring","hotSpring","온천","온천욕(생존 유닛 HP +10% · 궁극기 게이지 +10%) 또는 200 G 즉석 복권(긁어서 확인 · 1등 4%: 4,000 G · 토큰 17 · 전설 아이템 3개 · 고대 아이템)."],
	["supply","supply","보물상자","넷 중 하나: 플레이어 HP +10 · 길드 HP +17% · 골드 300과 토큰 1 · 숨은 보물(아이템 또는 카드)."],
	["prediction","prediction","전투 예측","AI끼리 싸우는 판에 50 · 100 · 200 G를 건다. 맞히면 2배와 토큰 1, 무승부면 원금."],
	["tokenShop","tokenShop","토큰 상점","토큰으로 부활 · 전원 회복 · 무작위 아이템 · 전략카드 · 완전 회복을 산다."],
	["blacksmith","blacksmith","대장장이","아이템을 +5까지 강화하고(일반 ~ 전설), 아이템 2종과 재각인을 팔며, 아이템을 상점 가격의 절반에 사 간다."],
	["mangoSapling","mangoSapling","망고나무 묘목","무료 부활 1회. 200 G 재물로 망고 신앙을 쌓고, 신앙이 있으면 축복으로 모두 바꿔 큰 골드를 받는다."],
	["gambler","gambler","도박꾼의 방","200 G씩 룰렛(꽝 ~ 1,000 G)과 주사위(3개 합 대결, 이기면 400 G)를 한 번씩."],
	["abandonedShop","abandonedShop","버려진 상점","둘 중 하나: 골드 또는 유닛 · 아이템 꾸러미 (7가지 중 하나가 나옴)."],
	["mushroom","mushroom","버섯 동굴","먹으면 8가지 중 하나: 유닛 피해 · 회복, 골드 · 토큰 획득 또는 손실, 영웅 아이템 꾸러미. 그냥 떠나도 된다."],
	["witchHut","witchHut","마녀 오두막","유닛 1명에게 약물 하나를 먹인다. 초록 약물: 최대 HP +500 · 공격력 -30%. 붉은 약물: 공격력 +25% · 받는 피해 +30%. 둘 다 영구이며 승급해도 남는다."],
	["altar","altar","제단","유닛 1명을 제단에 올려 힘을 받는다. 성공하면 레벨 +1 (확률 95% → 80% → 65% … 최소 5%), 실패하면 레벨 -5와 제단의 저주(받는 피해 +10%, 영구)."],
	["arena","arena","투기장","골드 600을 내고 관중석에 앉아 나가거나, 유닛 1명으로 그 층보다 훨씬 강한 엘리트 1명과 싸운다. 이기면 층(대전은 라운드)에 따라 골드를 얻는다. 후퇴할 수 없고, 이기든 지든 방이 끝난다."],
	["redContract","redContract","붉은 계약서","계약하기: 유닛 1명에게 붉은 계약(고대 아이템 4개까지 장착, 고대가 아닌 아이템 1개당 받는 피해 +15%, 승급해도 남음). 거래하기: 골드 1000으로 고대 아이템 꾸러미. 떠나도 된다."],
	["cathedral","cathedral","성당","기도한다: 사망 유닛 최대 3명이 HP 60%로 부활. 봉헌한다: 골드 500으로 십자 팬던트(전투마다 처음으로 치명적인 피해를 받은 아군이 HP 10%로 부활하고 무적 2초). 성배를 챙긴다: 주인 잃은 성배(아군 공격력 +10%, 받는 보호막 및 회복량 -15%). 떠나도 된다."],
	["innerMirror","innerMirror","내면의 거울","셋 중 하나. 직시한다: 유닛 1명의 복사본과 마음의 상흔(전투 시작 · 터닝포인트가 끝날 때 아군 최대 HP 5% 피해). 외면한다: 시선 회피(전략카드 수 -1). 부정한다: 플레이어 HP -20(대전 -15)과 거짓된 평온(출정 -1, 전투 시작 때 가장 강한 적 기절 5.5초)."],
	["astrologer","astrologer","점성술사의 방","토큰 8개로 무작위 특성 전략카드 4장 중 1장을 사거나, 점을 봐서 아티팩트 푸른 구(유닛이 승급할 때마다 골드 1000, 대전 1200)를 얻는다."]]
## Damage tags: [key, icon, description].
const TAGS = [
	[&"physical","stat/physical","물리 피해량으로 계산하고 방어력 · 물리 방어력으로 줄어든다."],
	[&"magic","stat/magic","마법 피해량으로 계산하고 방어력 · 마법 방어력으로 줄어든다."],
	[&"fire","stat/fire","화염 공격은 50% 확률로 화염 2스택(최대 10). 0.5초마다 1스택씩 타며 지속 피해를 주고, 불붙은 유닛 곁의 아군도 그을린다(스택은 옮지 않음)."],
	[&"ice","stat/ice","얼음 공격은 50% 확률로 빙결 1스택(4초간 새로 안 쌓이면 녹음). 10스택이면 4초 기절, 풀리면 4초 동상: 받는 피해 +10%, 빙결 대신 추가 피해 5. 빙결·동상 중엔 쌓이지 않는다."],
	[&"lightning","stat/lightning","번개 피해는 20% 확률로 감전 1스택(유닛에 따라 추가 감전), 5스택이면 2초 기절(기절 중엔 쌓이지 않음). 번개 공격은 준 피해의 60%를 가까운 다른 적에게 최대 5번 튕긴다."],
	[&"poison","stat/poison","맹독 공격은 50% 확률로 맹독 1스택. 스택은 전투 내내 남아 매초 스택당 1 마법 지속 피해. 중독된 유닛은 주는 보호막 및 회복량 -40% · 받는 보호막 및 회복량 -40%."],
	[&"wind","stat/wind","바람 공격마다 기류 스택(최대 10): 공격속도 +5%, 바람 피해 +3%씩. 직접 공격에 HP가 깎이면 0(지속 피해·보호막은 제외). 맞은 적은 2초간 둔화·공격속도 -20%."],
	[&"light","stat/light","빛 피해의 10%만큼 공격한 유닛 주변 아군(자신 포함) 회복. 맞은 적에 광휘 표식, 다른 유닛이 직접 공격으로 터뜨리면 그 유닛이 최대 HP 5% 회복."],
	[&"bleed","stat/bleed","출혈 공격은 출혈 2스택. 출혈 스택이 있는 유닛은 피해를 받을 때마다 스택당 3 추가 피해를 받고 스택이 1 줄어든다."],
	[&"dark","stat/dark","맞으면 2초 침식: 이동 외 행동(공격·패링·회피·궁극기)마다 마법 피해 6, 받는 치명타 피해 +25%. 어둠 표식을 다른 유닛이 직접 공격으로 터뜨리면 그 공격 피해 +20%."],
	[&"explosion","stat/explosion","폭발 태그. 폭발 피해 보너스가 붙는다."],
	[&"area","stat/area","범위 태그. 여러 적을 한 번에 맞히는 공격."],
	[&"projectile","stat/projectile","투사체 태그. 날아가 맞히는 공격."],
	[&"dot","stat/dot","지속 태그. 시간을 두고 반복해서 맞히는 공격."],
	[&"melee","stat/melee","근접공격 태그. 가까이 붙어 베고 찌르고 치는 공격."],
	[&"vortex","stat/vortex","소용돌이 태그. 소용돌이 형태의 공격."],
	[&"targeting","stat/targeting","타겟팅 태그. 대상을 지정해 쫓아가는 공격. 움직여서 피할 수 없다."],
	[&"summon","stat/summon","소환수 태그. 소환수가 주는 공격. 소환수는 소환한 유닛의 소환수 관련 스탯(소환수 피해 · 소환수 HP · 소환수 수치)만 물려받는다."]]
var tab: String = "unit"
var selected: String = ""
var tab_buttons: Dictionary = {}
var grid: GridContainer
var scroll: ScrollContainer
var body: BoxContainer
var detail: PanelContainer
var detail_icon: Control
var detail_title: Label
var detail_sub: Label
var detail_text: Label
## The detail text shown with each game term in its colour and icon (detail_text only holds it).
var detail_rich: RichTextLabel
## Step rows (시너지), a muted line (얻는 곳, 조건...) and a red 대가 line under the text.
var detail_steps: VBoxContainer
var detail_meta: Label
var detail_cost: Label
var detail_units: HFlowContainer
var detail_action: Button
var icon_kind: String = ""
var icon_unit: int = -1
## 시너지 tab: the emblem shown in the detail panel.
var icon_synergy: StringName = &""
## What the detail panel's 상세 정보 button opens (unit sheet, synergy sheet); empty: hidden.
var detail_open: Callable = Callable()
## Event rooms the 체험하기 button opens in a test run.
const TRIAL_EVENTS = ["hotSpring", "supply", "prediction", "tokenShop", "blacksmith", "mangoSapling", "gambler", "abandonedShop", "mushroom", "witchHut", "altar", "astrologer", "innerMirror", "redContract", "cathedral"]
var trial_screen: TowerContentScreen

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);theme = ArenaUI.get_theme()
	var back := ColorRect.new();back.color = ArenaUI.BACKGROUND;back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(back)
	var margin := MarginContainer.new();margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(margin)
	for side in ["left", "right", "top", "bottom"]:margin.add_theme_constant_override("margin_" + side, 14)
	ArenaUI.safe_margin(margin)
	var column := VBoxContainer.new();column.add_theme_constant_override("separation", 8);margin.add_child(column)
	var header := HBoxContainer.new();column.add_child(header)
	var title := Label.new();title.text = "도감";title.size_flags_horizontal = Control.SIZE_EXPAND_FILL;title.add_theme_font_override("font", ArenaUI.heading_font());title.add_theme_font_size_override("font_size", 22);header.add_child(title)
	TitleFx.attach(title, "CODEX").play()
	header.add_child(ArenaUI.nav_button("close", func():closed.emit()))
	# The tabs in one row that scrolls sideways (a genuine list), without a bar.
	var tab_scroll := ScrollContainer.new();tab_scroll.name = "TabScroll";tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER;tab_scroll.custom_minimum_size.y = 40;column.add_child(tab_scroll)
	var tabs := HBoxContainer.new();tabs.name = "Tabs";tabs.add_theme_constant_override("separation", 6);tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL;tab_scroll.add_child(tabs)
	for pair in TABS:
		var button := Button.new();button.text = pair[1];button.toggle_mode = true;button.custom_minimum_size = Vector2(maxf(64, 16 + 14 * pair[1].length()), 36);button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ArenaUI.tab(button);tabs.add_child(button);ArenaUI.bind(button, show_tab.bind(pair[0]));tab_buttons[pair[0]] = button
		# Narrow phone tabs: thin side margins so the selected (raised) label is not cut.
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var style: StyleBox = button.get_theme_stylebox(state)
			if style != null:style.content_margin_left = 2;style.content_margin_right = 2
	# The grid scrolls; the detail panel stays put (below on a phone, beside on a wide screen).
	var wide: bool = get_viewport_rect().size.x >= 700
	body = HBoxContainer.new() if wide else VBoxContainer.new();body.size_flags_vertical = Control.SIZE_EXPAND_FILL;body.add_theme_constant_override("separation", 10);column.add_child(body)
	scroll = ScrollContainer.new();scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL;scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL;body.add_child(scroll)
	grid = GridContainer.new();grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL;grid.add_theme_constant_override("h_separation", 6);grid.add_theme_constant_override("v_separation", 6);scroll.add_child(grid)
	_build_detail(wide)
	show_tab("unit")

func _build_detail(wide: bool) -> void:
	detail = PanelContainer.new();detail.name = "Detail";detail.add_theme_stylebox_override("panel", ArenaUI.frame(ArenaUI.card_style(Color("4b5a86"), Color("121a2c"))))
	detail.custom_minimum_size = Vector2(340, 0) if wide else Vector2(0, 214);body.add_child(detail)
	var box := VBoxContainer.new();box.add_theme_constant_override("separation", 6);detail.add_child(box)
	var top := HBoxContainer.new();top.add_theme_constant_override("separation", 10);box.add_child(top)
	detail_icon = Control.new();detail_icon.custom_minimum_size = Vector2(52, 52);detail_icon.draw.connect(_draw_detail_icon);top.add_child(detail_icon)
	var names := VBoxContainer.new();names.size_flags_horizontal = Control.SIZE_EXPAND_FILL;names.alignment = BoxContainer.ALIGNMENT_CENTER;top.add_child(names)
	detail_title = Label.new();detail_title.add_theme_font_override("font", ArenaUI.heading_font());detail_title.add_theme_font_size_override("font_size", 18);names.add_child(detail_title)
	detail_sub = Label.new();detail_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;detail_sub.add_theme_font_size_override("font_size", 11);detail_sub.add_theme_color_override("font_color", ArenaUI.MUTED);names.add_child(detail_sub)
	detail_action = Button.new();detail_action.text = "상세 정보";detail_action.custom_minimum_size = Vector2(96, 40);ArenaUI.secondary(detail_action);top.add_child(detail_action)
	ArenaUI.bind(detail_action, func():if detail_open.is_valid():detail_open.call())
	detail_text = Label.new();detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;detail_text.add_theme_font_size_override("font_size", 13);detail_text.add_theme_constant_override("line_spacing", 2);detail_text.add_theme_color_override("font_color", Color("dfe6f6"));box.add_child(detail_text)
	detail_rich = Keywords.label("", 13, Color("dfe6f6"));detail_rich.add_theme_constant_override("line_separation", 2);box.add_child(detail_rich)
	detail_steps = VBoxContainer.new();detail_steps.add_theme_constant_override("separation", 10);box.add_child(detail_steps)
	detail_cost = Label.new();detail_cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;detail_cost.add_theme_font_size_override("font_size", 12);detail_cost.add_theme_color_override("font_color", ArenaUI.COST_RED);box.add_child(detail_cost)
	detail_meta = Label.new();detail_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;detail_meta.add_theme_font_size_override("font_size", 11);detail_meta.add_theme_color_override("font_color", ArenaUI.MUTED);box.add_child(detail_meta)
	detail_units = HFlowContainer.new();detail_units.add_theme_constant_override("h_separation", 4);detail_units.add_theme_constant_override("v_separation", 4);box.add_child(detail_units)

func _draw_detail_icon() -> void:
	var c := Vector2(26, 26)
	if icon_synergy != &"":SynergyCatalog.draw_badge(detail_icon, c, 24, icon_synergy, true, 20);return
	if icon_unit >= 0:
		detail_icon.draw_circle(c, 25, Color("0b1120"));UnitIcon.draw(detail_icon, Rect2(c - Vector2(22, 22), Vector2(44, 44)), icon_unit)
		detail_icon.draw_arc(c, 25, 0, TAU, 40, UnitRarity.color(icon_unit), 2, true)
	elif not icon_kind.is_empty():
		detail_icon.draw_circle(c, 25, Color("0b1120"));detail_icon.draw_arc(c, 25, 0, TAU, 40, ArenaUI.GOLD, 1.5, true)
		ArenaIcon.draw(detail_icon, c, icon_kind, 34, Color.WHITE)

func show_tab(key: String) -> void:
	tab = key;selected = ""
	for k in tab_buttons:tab_buttons[k].button_pressed = k == key
	for child in grid.get_children():grid.remove_child(child);child.queue_free()
	# Each tab's entries grow in one after another once built.
	(func():UiMotion.entrance(grid.get_children(), "grow")).call_deferred()
	var width: float = get_viewport_rect().size.x - (380 if get_viewport_rect().size.x >= 700 else 30)
	match key:
		"unit":
			grid.columns = maxi(3, int(width / 80))
			var types: Array = UnitRarity.sorted(CharacterCatalog.all().keys())
			for type in types:_unit_card(type, "")
		"boss":
			grid.columns = maxi(3, int(width / 80))
			# Every chapter has the same boss now: one card each.
			var chapter_bosses: Array = []
			for type in TowerMapGenerator.CHAPTER_BOSS.values():
				if not type in chapter_bosses:chapter_bosses.append(type);_unit_card(type, "boss")
			_unit_card(CharacterCatalog.STEEL_COMMANDER, "boss")
			for type in TowerMapGenerator.BOSS_POOL:_unit_card(type, "boss")
			for type in TowerMapGenerator.MINIBOSS_TYPES:_unit_card(type, "miniboss")
			_unit_card(CharacterCatalog.GIANT_SLIME, "miniboss")
			for type in TowerMapGenerator.FRONT:_unit_card(type, "miniboss")
		"item":
			grid.columns = maxi(4, int(width / 74))
			# 소모품 (재각인, 꾸러미) first, then grade order (일반 → 고대), catalog order within a grade.
			var all_items: Array = ItemCatalog.current() + ItemCatalog.SPECIAL
			var used: Array = all_items.filter(func(k):return ItemCatalog.get_item(k).consumable)
			for kind in used.filter(func(k):return not PackRules.is_pack(k)) + Array(PackRules.kinds()):
				var pack: ItemData = ItemCatalog.get_item(kind);var pc: Color = PackRules.color(kind) if PackRules.is_pack(kind) else ItemCatalog.grade_color(kind)
				var pcard: ArenaCard = _card(String(kind), "slot", String(kind), pack.display_name, "소모품", pc, Vector2(66, 72));pcard.item_grade = pack.grade
			for kind in all_items.filter(func(k):return not ItemCatalog.get_item(k).consumable):
				var data: ItemData = ItemCatalog.get_item(kind)
				var card: ArenaCard = _card(String(kind), "slot", String(kind), data.display_name, ItemCatalog.grade_name(kind), ItemCatalog.grade_color(kind), Vector2(66, 72));card.item_grade = data.grade
		"artifact":
			grid.columns = maxi(3, int(width / 96))
			for grade in ArtifactCatalog.GRADES:
				for id in ArtifactCatalog.DEFS:
					if ArtifactCatalog.grade_of(id) == grade:_card(String(id), "slot", String(ArtifactCatalog.DEFS[id].icon), ArtifactCatalog.name_of(id), ArtifactCatalog.GRADE_NAMES[grade], ArtifactCatalog.color_of(id), Vector2(86, 72))
		"card":
			grid.columns = maxi(3, int(width / 112))
			# 액티브 then 패시브; within each, 소모 → 일반 → 쿨타임 (shorter first), then catalog order.
			var kinds: Array = StrategyCardCatalog.DEFINITIONS.keys()
			var rank := func(k): var d: StrategyCardData = StrategyCardCatalog.get_card(k);return StrategyCardCatalog.rarity_rank(k) * 10000 + (1000 if d.passive() else 0) + [&"consume", &"normal", &"cooldown"].find(d.cooldown_type) * 100 + d.cooldown_wins * 10
			var order: Array = kinds.duplicate()
			order.sort_custom(func(x, y): return rank.call(x) < rank.call(y) if rank.call(x) != rank.call(y) else kinds.find(x) < kinds.find(y))
			for kind in order:
				var data: StrategyCardData = StrategyCardCatalog.get_card(kind)
				var c: ArenaCard = _card(String(kind), "product", String(kind), data.display_name, "%d G" % data.gold_price, Color(0, 0, 0, 0), Vector2(104, 196));c.slot_kind = "card";c.description = data.description;c.rule_text = data.rule_line()
		"event":
			grid.columns = maxi(3, int(width / 96))
			for row in EVENTS:_card(row[0], "slot", row[1], row[2], "", Color(0, 0, 0, 0), Vector2(86, 72))
		"tag":
			grid.columns = maxi(3, int(width / 96))
			for row in TAGS:
				var key_name: StringName = row[0]
				_card(String(key_name), "slot", row[1], UnitStatTable.KIND_NAMES.get(key_name, UnitStatTable.TAG_NAMES.get(key_name, "")), "%d종" % _dealers(key_name).size(), Color("ffd36b") if key_name in UnitStatTable.ELEMENTS else Color(0, 0, 0, 0), Vector2(86, 72))
		"status":
			grid.columns = maxi(3, int(width / 96))
			for kind in StatusCatalog.KIND_ORDER:
				for status in StatusCatalog.ENTRIES:
					var e: Array = StatusCatalog.ENTRIES[status]
					if e[1] == kind and status in StatusCatalog.COMMON:_card(String(status), "slot", e[2], e[0], StatusCatalog.kind_label(status), StatusCatalog.kind_color(status), Vector2(86, 72))
		"trial":
			grid.columns = maxi(3, int(width / 96))
			for kind in TrialCatalog.KINDS:
				for id in TrialCatalog.of_kind(kind):_card(String(id), "slot", str(TrialCatalog.info(id).icon), TrialCatalog.name_of(id), TrialCatalog.KIND_NAMES[kind], TrialCatalog.KIND_COLORS[kind], Vector2(86, 72))
		"synergy":
			grid.columns = maxi(3, int(width / 96))
			for syn in SynergyCatalog.ORDER:_card(String(syn), "synergy", String(syn), SynergyCatalog.name_of(syn), "%d종 · %s" % [SynergyCatalog.units_of(syn).size(), " / ".join(SynergyCatalog.steps(syn).map(func(n):return str(n)))], SynergyCatalog.color_of(syn), Vector2(86, 80))
		"plan":
			grid.columns = maxi(3, int(width / 96))
			for grade in StrategyCardTuning.TIER_ORDER:
				for kind in EnemyTurningPlan.NAMES:
					if EnemyTurningPlan.TIERS[kind] == grade:_card(String(kind), "slot", EnemyTurningPlan.ICONS[kind], EnemyTurningPlan.NAMES[kind], EnemyTurningPlan.TIER_NAMES[grade], EnemyStrategyView.TIER_COLORS[grade], Vector2(86, 72))
	scroll.scroll_vertical = 0
	if grid.get_child_count() > 0:_select(String(grid.get_child(0).name))

func _unit_card(type: int, rank: String) -> void:
	var data: UnitData = CharacterCatalog.all()[type]
	var card := ArenaCard.new();card.name = ("%s_%d" % [rank, type]) if not rank.is_empty() else str(type);card.card_type = "library";card.type_id = type;card.title = data.display_name;card.price = "";card.kind = rank
	card.text = data.display_name;card.custom_minimum_size = Vector2(72, 88);card.toggle_mode = true;card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ArenaUI.bind(card, _select.bind(String(card.name)));grid.add_child(card)
	# Its synergies as small emblems down the card's left edge, under the name.
	var keys: Array = SynergyCatalog.of(type) if rank.is_empty() else []
	if not keys.is_empty():
		var marks := Control.new();marks.mouse_filter = Control.MOUSE_FILTER_IGNORE;marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);card.add_child(marks)
		marks.draw.connect(func():
			for i in range(keys.size()):SynergyCatalog.draw_badge(marks, Vector2(12, 36 + i * 17), 8, keys[i], true, 9))
func _card(key: String, kind: String, icon: String, title: String, caption: String, color: Color, min_size: Vector2) -> ArenaCard:
	var card := ArenaCard.new();card.name = key.replace("+", "_");card.set_meta("key", key);card.card_type = kind;card.kind = icon;card.title = title;card.price = caption;card.rarity = color;card.text = title
	card.custom_minimum_size = min_size;card.size_flags_horizontal = Control.SIZE_EXPAND_FILL;card.toggle_mode = true
	ArenaUI.bind(card, _select.bind(String(card.name)));grid.add_child(card);return card

## Units that deal damage of this kind or tag (any of their damage instances).
func _dealers(tag: StringName) -> Array:
	var out: Array = []
	for type in CharacterCatalog.all():
		for spec in UnitStatTable.instances(type):
			if spec.key == &"transcend":continue
			if spec.kind == tag or tag in spec.tags:out.append(type);break
	return out

func _select(node_name: String) -> void:
	selected = node_name
	for child in grid.get_children():
		child.set_pressed_no_signal(String(child.name) == node_name);child.selected = String(child.name) == node_name;child.queue_redraw()
	var card: ArenaCard = grid.get_node_or_null(NodePath(node_name))
	if card == null:return
	icon_unit = -1;icon_kind = "";icon_synergy = &"";detail_open = Callable()
	detail_meta.text = "";detail_cost.text = ""
	for child in detail_units.get_children():child.queue_free()
	for child in detail_steps.get_children():child.queue_free()
	var key: String = card.get_meta("key", node_name)
	match tab:
		"unit", "boss":
			var type: int = card.type_id;var data: UnitData = CharacterCatalog.all()[type];icon_unit = type
			detail_title.text = data.display_name
			detail_sub.text = ("보스 · %s 피해" % CharacterCatalog.damage_label(type)) if type in CharacterCatalog.BOSS_TYPES else ("소환수 · %s 피해" % CharacterCatalog.damage_label(type)) if type in CharacterCatalog.SUMMON_TYPES else "%s · 영입 %d토큰 · %s 피해" % [UnitRarity.label(type), UnitRarity.price(type), CharacterCatalog.damage_label(type)]
			var text: String = "“%s”" % UnitLore.story(type)
			if tab == "boss":text = _boss_line(type, card.kind)
			elif type == CharacterCatalog.WILD_BEAST:text += "\n야생 시너지가 켜진 전투마다 참전합니다."
			elif type == CharacterCatalog.APOSTLE:text += "\n신앙 유닛이 3명 쓰러지면 맵 중앙에 나타납니다."
			elif type == CharacterCatalog.MANA_ROAR:text += "\n마나 가디언이 궁극기로 소환합니다."
			detail_text.text = text
			detail_meta.text = "HP %d" % int(UnitBalance.max_hp(data)) + ("  ·  약점 %s" % CharacterCatalog.ELEMENT_NAMES[CharacterCatalog.weakness(type)[0]] if not CharacterCatalog.weakness(type).is_empty() else "")
			if not SynergyCatalog.of(type).is_empty():detail_units.add_child(SynergyView.chips(type, 12))
			detail_open = func():UnitInfoSheet.open(self, type)
		"item":
			var kind := StringName(key);var data: ItemData = ItemCatalog.get_item(kind);icon_kind = key
			detail_title.text = data.display_name;detail_title.add_theme_color_override("font_color", ItemCatalog.grade_color(kind))
			detail_sub.text = ("%s · 소모품" % PackRules.grade_name(kind) if PackRules.is_pack(kind) else "소모품") if data.consumable else "%s 등급" % ItemCatalog.grade_name(kind)
			if PackRules.is_pack(kind):detail_title.add_theme_color_override("font_color", PackRules.color(kind))
			detail_text.text = "";detail_steps.add_child(ItemCardArt.details(data, 13, ItemCatalog.grade_color(kind)))
			detail_cost.text = ItemCatalog.cost_text(kind)
			detail_meta.text = _item_source(kind, data)
		"artifact":
			var id := StringName(key);var ad: Dictionary = ArtifactCatalog.DEFS[id];icon_kind = String(ad.icon)
			detail_title.text = ad.name;detail_title.add_theme_color_override("font_color", ArtifactCatalog.color_of(id))
			detail_sub.text = "%s 아티팩트" % ArtifactCatalog.GRADE_NAMES[ArtifactCatalog.grade_of(id)]
			detail_text.text = ad.text;detail_meta.text = "\"%s\"" % ad.flavor
		"card":
			var data: StrategyCardData = StrategyCardCatalog.get_card(StringName(key));icon_kind = key
			detail_title.text = data.display_name;detail_title.add_theme_color_override("font_color", StrategyCardCatalog.color_of(StringName(key)))
			detail_sub.text = "%s · %s · %d G" % [StrategyCardCatalog.rarity_name(StringName(key)), data.rule_line(), data.gold_price]
			detail_text.text = data.description
		"event":
			for row in EVENTS:
				if row[0] == key:icon_kind = row[1];detail_title.text = row[2];detail_text.text = row[3]
			detail_sub.text = "방 종류" if key in ["battle", "miniboss", "boss", "recruit", "shop", "rest"] else "이벤트 방"
			if key in TRIAL_EVENTS:detail_open = try_event.bind(StringName(key))
		"tag":
			for row in TAGS:
				if String(row[0]) == key:icon_kind = row[1];detail_title.text = card.title + " 피해";detail_text.text = row[2]
			var dealers: Array = _dealers(StringName(key))
			detail_sub.text = ("피해 종류" if key in ["physical", "magic"] else "속성" if StringName(key) in UnitStatTable.ELEMENTS else "피해 태그") + " · 유닛 %d종" % dealers.size()
			_faces(dealers.slice(0, 24))
		"status":
			var e: Array = StatusCatalog.entry(StringName(key));icon_kind = e[2]
			detail_title.text = e[0];detail_title.add_theme_color_override("font_color", StatusCatalog.kind_color(StringName(key)))
			detail_sub.text = StatusCatalog.kind_label(StringName(key))
			detail_text.text = e[3]
		"plan":
			var kind := StringName(key);var grade: StringName = EnemyTurningPlan.TIERS[kind];icon_kind = EnemyTurningPlan.ICONS[kind]
			detail_title.text = EnemyTurningPlan.NAMES[kind];detail_title.add_theme_color_override("font_color", EnemyStrategyView.TIER_COLORS[grade])
			var users: Array = CharacterCatalog.all().keys().filter(func(t):return EnemyTurningPlan.usable(kind, t))
			var who: String = "보스급" if grade == EnemyTurningPlan.HIGH else "보스 외 적" if grade in [EnemyTurningPlan.NORMAL, EnemyTurningPlan.CAUTION] else "모든 적"
			detail_sub.text = "%s 등급 · %s" % [EnemyTurningPlan.TIER_NAMES[grade], who]
			var info: Array = EnemyTurningPlan.INFO[kind]
			detail_text.text = info[0];detail_meta.text = "조건: " + info[1]
			if EnemyTurningPlan.NEEDS.has(kind):_faces(users.slice(0, 24))
		"trial":
			var id := StringName(key);var kind: StringName = TrialCatalog.kind_of(id);icon_kind = str(TrialCatalog.info(id).icon)
			detail_title.text = TrialCatalog.name_of(id);detail_title.add_theme_color_override("font_color", TrialCatalog.color_of(id))
			detail_sub.text = "%s 시련 · %d층부터" % [TrialCatalog.KIND_NAMES[kind], TrialCatalog.first_floor(id)]
			detail_text.text = TrialCatalog.info(id).text;detail_meta.text = TRIAL_RULES[kind]
		"synergy":
			var syn := StringName(key);var d: Dictionary = SynergyCatalog.DEFS[syn];icon_synergy = syn
			detail_title.text = d.name;detail_title.add_theme_color_override("font_color", d.color.lightened(.3))
			detail_sub.text = "유닛 %d종 · 단계 %s" % [d.units.size(), " / ".join(d.steps.map(func(n):return str(n)))]
			detail_text.text = ""
			detail_steps.add_child(SynergyView.describe(syn, 13));detail_steps.add_child(SynergyView.step_rows(syn, 0, 12))
			_faces(d.units)
			detail_open = func():SynergyView.open_detail(self, syn)
	detail_action.visible = detail_open.is_valid()
	detail_action.text = "체험하기" if tab == "event" else "상세 정보"
	detail_steps.visible = detail_steps.get_child_count() > 0
	# A unit's story is plain text: no term colours or icons there.
	detail_rich.text = detail_text.text if tab in ["unit", "boss"] else Keywords.bbcode(detail_text.text);detail_rich.visible = not detail_text.text.is_empty();detail_text.visible = false
	detail_meta.visible = not detail_meta.text.is_empty();detail_cost.visible = not detail_cost.text.is_empty()
	if tab not in ["item", "artifact", "card", "status", "plan", "trial", "synergy"]:detail_title.remove_theme_color_override("font_color")
	detail_icon.queue_redraw()
## Small unit faces under the detail text.
func _faces(types: Array) -> void:
	for type in UnitRarity.sorted(types):
		var face := Control.new();face.custom_minimum_size = Vector2(26, 26);var t: int = type;face.tooltip_text = CharacterCatalog.all()[t].display_name
		face.draw.connect(func():UnitIcon.draw(face, Rect2(Vector2.ZERO, Vector2(26, 26)), t));detail_units.add_child(face)
## 보스 tab: where the unit fights.
func _boss_line(type: int, rank: String) -> String:
	if type == CharacterCatalog.BLACK_HUNTER:return "2챕터 보스 · 10층에 혼자 나옵니다.\n전용 시련 '사냥꾼의 안개': 아군에게 치유 감소 80%.\n터닝포인트마다 '연막'과 '단검 세례'를 번갈아 씁니다."
	if type == CharacterCatalog.STEEL_KNIGHT:return "3챕터 보스 '강철 기사단' · 15층에 5명이 함께 나옵니다.\n모두 행동불능이 되면 강철기사단장으로 합쳐집니다."
	if type == CharacterCatalog.STEEL_COMMANDER:return "강철기사 5명이 합쳐져 나옵니다 (15층).\nHP 20% 이하에서 강철기사 2명을 부르고, 모든 적에게 치유불가를 겁니다."
	if type in TowerMapGenerator.CHAPTER_BOSS.values():return "챕터 보스 · 5 · 20층에 혼자 나옵니다.\nHP 50% 이하에서 전사 4명을 부르고, 20초 뒤 살아 있는 근위대를 흡수해 1명당 HP 10% 회복.\n터닝포인트마다 '도약 후 내려치기'와 '왕실의 축복'을 번갈아 씁니다."
	if type == CharacterCatalog.GIANT_SLIME:return "2챕터 미니보스 방에 정예로 나옵니다.\n쓰러질 때마다 폭발하며 분열합니다 (최대 4번).\n터닝포인트마다 분열한 슬라임 모두가 '물컹한 박치기'를 씁니다."
	if type in TowerMapGenerator.MINIBOSS_TYPES:return "1 · 3 · 4챕터 미니보스 방에 정예로 나옵니다.\n터닝포인트마다 '폭발 슬러그 탄약'을 씁니다."
	return "챕터 보스 후보 (지금은 나오지 않음)" if rank == "boss" else "미니보스 후보 (지금은 나오지 않음)"
## Where an item comes from and what it sells for, in one line.
func _item_source(kind: StringName, data: ItemData) -> String:
	if PackRules.is_pack(kind):return "보상 · 이벤트 · 열면 사라진다"
	if data.consumable:return "보상 · 상점 %d G · 쓰면 사라진다" % data.gold_price
	match data.grade:
		&"ancient":return "커스텀 전투 전용 · 유닛당 1개"
		&"special":return "금단의 기술 시너지로만 획득 · 판매 · 강화 불가"
		&"legendary":return "보상 · 상점 %d G · 판매 %d G · 런에 하나만" % [data.gold_price, ItemCatalog.sell_price(kind)]
	return "보상 · 상점 %d G · 판매 %d G" % [data.gold_price, ItemCatalog.sell_price(kind)]

## 체험하기: the event room in a throwaway run (never saved) with test resources — plenty of gold
## and tokens, faith, a few items, a fallen and a hurt unit. Leaving the room returns here.
func try_event(kind: StringName) -> void:
	if is_instance_valid(trial_screen):return
	var c := TowerController.new();var seed_value: int = randi();c.new_run(seed_value, seed_value ^ 0x5a17)
	var state: RunState = c.guild.state;state.gold = 10000;state.tokens = 50;state.mango_faith = 3
	for i in range(4):c.content.inventory.give(ItemRewards.one(c.content.rng, state, 4))
	var members: Array = c.guild.all_members()
	if members.size() > 1:members[0].current_hp = 0;members[1].current_hp *= .5
	var map: TowerMapState = state.tower.map;var picked: String = ""
	for f in map.floors:
		for id in f.room_ids:
			if picked == "" and TowerNavigationPolicy.check(state, id) == TowerNavigationPolicy.Code.OK:picked = id
	var room: RoomState = map.get_room(picked);room.room_type = RoomType.EVENT;room.event_type = kind
	c.select_room(picked)
	trial_screen = TowerContentScreen.new();trial_screen.controller = c;trial_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(trial_screen)
	for done in [trial_screen.map_requested, trial_screen.abandon_requested, trial_screen.main_menu_requested]:done.connect(func():_end_trial.call_deferred())
	trial_screen.presentation_requested.connect(func(e):if e.has("title"):ArenaToast.show_text(get_tree(), e.title + (" · " + str(e.detail) if str(e.get("detail", "")) != "" else "")))

func _end_trial() -> void:
	if is_instance_valid(trial_screen):trial_screen.queue_free()
	trial_screen = null
