class_name Keywords
extends RefCounted
## 설명 규칙 (docs/rules/DESCRIPTION_RULES.md): game terms in item, strategy card and unit descriptions
## are drawn in their own colour with their icon in front; a number written right after the
## term ("보호막 20", "물리 피해 +5", "기절 1.5초") is coloured with it.
## Descriptions write the terms exactly as listed here (no "공격 속도", "실드", "체력").

## [word, icon, colour]. icon "stat/<key>" is a StatGlyph emblem (its colour by default), any
## other an ArenaIcon symbol. Longer words first, so "물리 방어력" wins over "방어력".
const TERMS = [
	# Longer words first: "치유 감소" before "치유".
	["치유 감소", "term_heal_cut", Color("ff8f9f")], ["치유감소", "term_heal_cut", Color("ff8f9f")], ["광란", "term_frenzy", Color("ff6f5c")],
	["물리·마법 피해", "stat/physical", Color("ffb38a")],
	["물리 방어력", "stat/armor", Color("e0b07a")], ["마법 방어력", "stat/magic_def", Color("a59bff")],
	["물리 피해", "stat/physical", Color("ff9f68")], ["마법 피해", "stat/magic", Color("8fb8ff")],
	["치명타 확률", "stat/crit", Color("ff7f8a")], ["치명타 피해량", "stat/crit_dmg", Color("ff6b9a")], ["치명타 피해", "stat/crit_dmg", Color("ff6b9a")], ["치명타", "stat/crit", Color("ff7f8a")],
	["받는 보호막 및 회복량", "stat/heal_in", Color("b6e8a0")], ["주는 보호막 및 회복량", "stat/heal_out", Color("7fe0a0")],
	["궁극기 충전률", "stat/ult_charge", Color("d7b6ff")], ["궁극기 충전", "stat/ult_charge", Color("d7b6ff")], ["궁극기 게이지", "stat/ult_charge", Color("d7b6ff")],
	["모든 속성", "stat/element", Color("ffb05e")], ["모든 스탯", "stat/tag", Color("c9d0e6")],
	["최대 HP", "stat/hp", Color("7fe0a0")], ["공격속도", "stat/atk_speed", Color("ffe08a")],
	["이동속도", "stat/move", Color("9fe08a")], ["공격력", "stat/attack", Color("ffd36b")],
	["받는 피해", "stat/defense", Color("ff8a8a")], ["방어력 관통", "stat/pierce", Color("ff8f6b")], ["방어력", "stat/defense", Color("a9c4e8")], ["사거리", "stat/range", Color("c8d4ec")],
	["궁극기", "stat/ult_dmg", Color("c49dff")], ["근접공격", "stat/melee", Color("ff9f68")],
	["투사체", "stat/projectile", Color("c8d4ec")], ["소용돌이", "stat/vortex", Color("7fc8ff")],
	["타겟팅", "stat/targeting", Color("ff7f8a")], ["소환수 피해", "stat/summon", Color("e0a0ff")], ["소환수 HP", "stat/summon", Color("e0a0ff")], ["소환수", "stat/summon", Color("e0a0ff")],
	["폭발", "stat/explosion", Color("ffa04a")], ["범위", "stat/area", Color("7fd0ff")], ["지속", "stat/dot", Color("c59bff")],
	["화염", "stat/fire", Color("ff8a4c")], ["얼음", "stat/ice", Color("9fe4ff")],
	["맹독", "stat/poison", Color("a6e05a")], ["바람", "stat/wind", Color("8fe8c8")],
	["빛", "stat/light", Color("ffe27a")], ["어둠", "stat/dark", Color("b08cff")], ["번개", "stat/lightning", Color("ffd94a")],
	["출혈", "term_bleed", Color("ff5f6d")], ["칼날", "stat/bleed", Color("c88cff")], ["회피", "stat/evade", Color("8fe3ff")], ["패링", "term_parry", Color("ffc874")], ["무적", "term_invincible", Color("ffe28a")], ["기본공격", "term_basic", Color("ffd9a0")], ["기본 공격", "term_basic", Color("ffd9a0")], ["치유불가", "term_noheal", Color("c77d8f")], ["부패", "unit/101", Color("9fbf3a")],
	["행운", "stat/luck", Color("7fe0c0")],
	# 상태 (status effects and their stacks).
	["보호막", "status/shield", Color("8fd0ff")], ["회복", "status/heal", Color("7fe0a0")],
	["화상", "stat/fire", Color("ff8a4c")], ["빙결", "status/frozen", Color("9fe4ff")],
	["동상", "status/frostbite", Color("9fe4ff")], ["감전", "status/shock", Color("ffd94a")],
	["침식", "status/erosion", Color("b08cff")], ["기절", "status/stun", Color("ffb05e")],
	["고정 피해", "stat/pierce", Color("ffffff")], ["제단의 저주", "altarCurse", Color("c77dff")], ["붉은 계약", "redContract", Color("ff6b6b")], ["초록 약물", "potion_green", Color("8fe36b")], ["붉은 약물", "potion_red", Color("ff6b6b")], ["은신", "term_stealth", Color("b8c4ff")],
	["둔화", "status/slow", Color("ffb05e")], ["속박", "status/rooted", Color("ffb05e")],
	["실명", "status/blind", Color("ff7f8a")], ["매혹", "status/charm", Color("ff8fc8")],
	["도발", "status/taunt", Color("ffb05e")], ["넉백", "status/knockback", Color("ffb05e")], ["놓침", "status/disarmed", Color("ffb05e")], ["피로", "status/slow", Color("c8a8a0")],
	# 자원.
	["플레이어 HP", "player_hp", Color("ff5a72")], ["마법 토큰", "status/magic_token", Color("c49dff")], ["골드", "gold", Color("ffd36b")], ["일당", "gold", Color("6ab8ff")], ["토큰", "gem", Color("8fd0ff")],
	# 게임 시스템 · 적 등급 (미니보스 before 보스).
	["터닝포인트", "term_turning", Color("c49dff")], ["전략카드", "term_card", Color("c8a4ff")], ["전략 카드", "term_card", Color("c8a4ff")], ["출정", "sortie", Color("8fd0ff")], ["부활", "revive", Color("ffd36b")], ["HP", "stat/hp", Color("7fe0a0")],
	["미니보스", "room_miniboss", Color("ff8a5c")], ["보스", "room_boss", Color("ff4d4d")], ["엘리트", "term_elite", Color("ffb05e")],
	# 여러 유닛 · 아이템이 같은 기능으로 함께 쓰는 상태 (이름만 같은 것은 넣지 않는다).
	["기류", "stat/wind", Color("8fe8c8")], ["상처", "term_wound", Color("ff5f6d")], ["재장전", "supply", Color("c8d4ec")], ["분열", "unit/35", Color("a6e05a")],
]
## Words that start like a term but are not one.
## Names and words that only contain a term: never marked.
const NOT_TERMS = ["지속되", "지속 시간", "지속시간", "지속적", "빛깔", "빛나", "빛난", "빛의 투지", "빛의 검", "빛의 시련", "어둠의 폭풍", "출혈의 칼날"]
## A term glued to the syllable before it is part of another word ("별빛", "녹빛"); glued to the
## one after it, it is a term only when that syllable is a particle or verb ending ("회복시킨다",
## "궁극기의"), not another word ("화염방사기", "폭발석").
const AFTER_OK = "가를의이을한시에하해할과은와되로된는으만마도"
## A value written right after a term: "+5", " 20", "-15%", " 1.5초", " ×1.3", "3스택".
const VALUE = "^ ?(?:[+\\-−×x]\\s?)?[0-9]+(?:\\.[0-9]+)?(?:%p|%|초|스택|명|회|번|G)?"
static var _value: RegEx
## A sum of gold written "500 G": marked as 골드 (its colour and icon).
const GOLD_SUM = "^[0-9][0-9,]*(?:\\.[0-9]+)? ?G(?![A-Za-z])"
static var _gold: RegEx
static var _gold_term: int = -1
static var _cache: Dictionary = {}

## `text` cut into pieces: {text, term (index into TERMS, -1 for plain text)}. A term piece holds
## its value too.
## Synergy names, marked only as "<이름> 시너지" (e.g. "환상 시너지가 1 오른다"): the synergy's colour and
## emblem. Their term indices follow TERMS ([name, "synergy/<key>", colour]).
static var _synergies: Array = []
static func synergy_terms() -> Array:
	if _synergies.is_empty():
		for key in SynergyCatalog.DEFS:_synergies.append([str(SynergyCatalog.DEFS[key].name), "synergy/" + String(key), SynergyCatalog.DEFS[key].color])
		_synergies.sort_custom(func(a, b):return str(a[0]).length() > str(b[0]).length())
	return _synergies
## [word, icon, colour] of a term index (TERMS, then the synergy names).
static func entry(term: int) -> Array:return TERMS[term] if term < TERMS.size() else synergy_terms()[term - TERMS.size()]
static func spans(text: String) -> Array:
	if _cache.has(text):return _cache[text]
	if _cache.size() > 4000:_cache.clear()
	_cache[text] = _spans(text)
	return _cache[text]
static func _spans(text: String) -> Array:
	if _value == null:_value = RegEx.create_from_string(VALUE)
	if _gold == null:
		_gold = RegEx.create_from_string(GOLD_SUM)
		for k in range(TERMS.size()):
			if TERMS[k][0] == "골드":_gold_term = k
	# No-break spaces (CardFace keeps a term on one line with them) match as spaces.
	var probe: String = text.replace("\u00a0", " ")
	var out: Array = [];var plain: String = "";var i: int = 0
	while i < text.length():
		var hit: int = -1
		# A named effect "[이름]" is a name: its words are not marked.
		if probe[i] == "[" and probe.find("]", i) > i and not "\n" in probe.substr(i, probe.find("]", i) - i):
			var close: int = probe.find("]", i) + 1;plain += text.substr(i, close - i);i = close;continue
		# "<시너지 이름> 시너지": the name is marked as that synergy.
		var syn: int = -1
		if i == 0 or not _syllable(probe[i - 1]):
			var rows: Array = synergy_terms()
			for j in range(rows.size()):
				var sn: String = rows[j][0]
				if probe.substr(i, sn.length()) == sn and probe.substr(i + sn.length(), 4) == " 시너지":syn = j;break
		if syn >= 0:
			if not plain.is_empty():out.append({"text": plain, "term": -1});plain = ""
			out.append({"text": text.substr(i, str(synergy_terms()[syn][0]).length()), "term": TERMS.size() + syn});i += str(synergy_terms()[syn][0]).length();continue
		var skip: int = 0
		for w in _names().get(probe[i], []):
			if probe.substr(i, w.length()) == w:skip = w.length();break
		if skip > 0:plain += text.substr(i, skip);i += skip;continue
		if i > 0 and _syllable(probe[i - 1]):plain += text[i];i += 1;continue
		if probe[i] >= "0" and probe[i] <= "9" and (i == 0 or not (probe[i - 1] >= "0" and probe[i - 1] <= "9") and probe[i - 1] != "."):
			var g: RegExMatch = _gold.search(probe.substr(i))
			if g != null:
				if not plain.is_empty():out.append({"text": plain, "term": -1});plain = ""
				out.append({"text": text.substr(i, g.get_end()), "term": _gold_term});i += g.get_end();continue
		for k in range(TERMS.size()):
			var w: String = TERMS[k][0]
			if probe.substr(i, w.length()) == w:hit = k;break
		if hit >= 0:
			var after: String = probe.substr(i + TERMS[hit][0].length(), 1)
			if _syllable(after) and not after in AFTER_OK:hit = -1
		if hit < 0:plain += text[i];i += 1;continue
		if not plain.is_empty():out.append({"text": plain, "term": -1});plain = ""
		var n: int = TERMS[hit][0].length()
		var m: RegExMatch = _value.search(probe.substr(i + n))
		if m != null:n += m.get_end()
		out.append({"text": text.substr(i, n), "term": hit});i += n
	if not plain.is_empty():out.append({"text": plain, "term": -1})
	return out
## Names never marked, by first letter (longest first): NOT_TERMS and every skill, item,
## strategy card, status, synergy and unit name that holds a term ("칼날 부메랑", "화염 구체") but
## is not one itself.
static var _name_index: Dictionary = {}
static func _names() -> Dictionary:
	if not _name_index.is_empty():return _name_index
	var names: Array = NOT_TERMS.duplicate()
	for text in UnitLore.ATTACK:
		var at: int = str(text).find(": ")
		if at > 0 and at <= 12:names.append(str(text).substr(0, at))
	for text in UnitLore.PASSIVE + UnitLore.ULTIMATE:
		if "\n" in str(text):names.append(str(text).get_slice("\n", 0))
	for k in ItemCatalog.current() + ItemCatalog.SPECIAL:names.append(ItemCatalog.get_item(k).display_name)
	for k in StrategyCardCatalog.DEFINITIONS:names.append(StrategyCardCatalog.get_card(k).display_name)
	for e in StatusCatalog.ENTRIES.values():
		if not str(e[0]).ends_with(" 스택"):names.append(str(e[0]))
	for d in SynergyCatalog.DEFS.values():names.append(str(d.name))
	for d in CharacterCatalog.all().values():names.append(str(d.display_name))
	var words: Array = TERMS.map(func(t):return t[0])
	for w in names:
		w = str(w).strip_edges()
		# A summary sentence ("얼음 폭풍을 일으킨다.") is not a name.
		if w.length() < 2 or w.ends_with(".") or w in words or not TERMS.any(func(t):return str(t[0]) in w):continue
		if not _name_index.has(w[0]):_name_index[w[0]] = []
		if not w in _name_index[w[0]]:_name_index[w[0]].append(w)
	for k in _name_index:_name_index[k].sort_custom(func(a, b):return a.length() > b.length())
	return _name_index
static func _syllable(c: String) -> bool:return not c.is_empty() and c.unicode_at(0) >= 0xAC00 and c.unicode_at(0) <= 0xD7A3
static func color(term: int) -> Color:return entry(term)[2]
static func icon(term: int) -> Texture2D:
	var key: String = entry(term)[1]
	if key.begins_with("synergy/"):return SynergyCatalog.icon_of(StringName(key.substr(8)))
	return StatGlyph.texture(StringName(key.substr(5))) if key.begins_with("stat/") else ArenaIcon.texture(key)
## Draws the term's icon (size px, centred at `at`) in its colour.
static func draw_icon(c: CanvasItem, at: Vector2, term: int, size: float, alpha: float = 1) -> void:
	var key: String = entry(term)[1]
	if key.begins_with("synergy/"):
		var tex: Texture2D = icon(term)
		if tex != null:c.draw_texture_rect(tex, Rect2(at - Vector2.ONE * size * .55, Vector2.ONE * size * 1.1), false, Color(1, 1, 1, alpha))
		return
	if key.begins_with("stat/"):StatGlyph.draw(c, at, StringName(key.substr(5)), size, Color(color(term), alpha))
	else:ArenaIcon.draw(c, at, key, size, Color(color(term), alpha))
## 도움말 "(…)"과 쿨타임은 연한 회색, 용어에 붙지 않은 수치("2배", "+30%", "3번")는 연보라
## (docs/rules/DESCRIPTION_RULES.md 5-7). A cooldown "(쿨타임 6초)" / "(적마다 쿨타임 3초)" is
## shown as the hourglass and "6초" / "적마다 3초".
const FAINT := Color("9aa3b6")
const NUMBER := Color("c9a8ff")
const COOLDOWN = "\\(((?:적마다|소환수마다)[ \u00a0])?쿨타임[ \u00a0]([0-9]+(?:\\.[0-9]+)?초)\\)"
const NUMBER_RE = "[+\\-−×]?[0-9]+(?:\\.[0-9]+)?(?:%p|%|초|배|발|번|명|개|스택|회|G|마리|장|단계|층)?"
static var _cool: RegEx
static var _number: RegEx
## `text` as pieces {text, kind ("term", "num", "plain", "cool"), term, aside (inside "(…)")}.
## depth: how many "(" are open before the text (a wrapped line goes on inside them).
static func pieces(text: String, depth: int = 0) -> Array:
	if _cool == null:_cool = RegEx.create_from_string(COOLDOWN);_number = RegEx.create_from_string(NUMBER_RE)
	var out: Array = [];var at: int = 0
	for m in _cool.search_all(text):
		depth = _plain_pieces(text.substr(at, m.get_start() - at), depth, out)
		out.append({"text": m.get_string(1) + m.get_string(2), "kind": "cool", "term": -1, "aside": true});at = m.get_end()
	_plain_pieces(text.substr(at), depth, out)
	return out
## How many "(" are still open after `text` (from `depth`).
static func depth_after(text: String, depth: int = 0) -> int:
	for ch in text:
		if ch == "(":depth += 1
		elif ch == ")":depth = maxi(0, depth - 1)
	return depth
static func _plain_pieces(text: String, depth: int, out: Array) -> int:
	if text.is_empty():return depth
	for s in spans(text):
		if int(s.term) >= 0:out.append({"text": s.text, "kind": "term", "term": int(s.term), "aside": depth > 0});continue
		var buf: String = ""
		for ch in str(s.text):
			if ch == "(":_numbers(buf, depth > 0, out);buf = "(";depth += 1
			elif ch == ")":buf += ")";_numbers(buf, true, out);buf = "";depth = maxi(0, depth - 1)
			else:buf += ch
		_numbers(buf, depth > 0, out)
	return depth
static func _numbers(text: String, aside: bool, out: Array) -> void:
	if text.is_empty():return
	var at: int = 0
	for m in _number.search_all(text):
		# A digit glued to a word before it ("7속성" stays a number; "x2" too) is still a number.
		if m.get_start() > at:out.append({"text": text.substr(at, m.get_start() - at), "kind": "plain", "term": -1, "aside": aside})
		out.append({"text": m.get_string(), "kind": "num", "term": -1, "aside": aside});at = m.get_end()
	if at < text.length():out.append({"text": text.substr(at), "kind": "plain", "term": -1, "aside": aside})
## A piece's colour (plain text: `base`).
static func piece_color(p: Dictionary, base: Color) -> Color:
	match str(p.kind):
		"term":return color(int(p.term))
		"num":return NUMBER.lerp(FAINT, .45) if p.aside else NUMBER
		"cool":return FAINT
	return FAINT if p.aside else base
static func cooldown_icon() -> Texture2D:return ArenaIcon.texture("cooldown")
## The text as RichTextLabel BBCode: each term with its icon image in front, in its colour.
static func bbcode(text: String, icon_px: int = 14) -> String:
	var out: String = ""
	for p in pieces(text):
		var t: String = str(p.text).replace("[", "[lb]")
		match str(p.kind):
			"plain":
				out += "[color=#%s]%s[/color]" % [FAINT.to_html(false), t] if p.aside else t
			"num":
				out += "[color=#%s]%s[/color]" % [piece_color(p, FAINT).to_html(false), t]
			"cool":
				var hex: String = FAINT.to_html(false)
				out += "[color=#%s][img width=%d height=%d color=#%s]%s[/img]\u2060%s[/color]" % [hex, icon_px, icon_px, hex, cooldown_icon().resource_path, "\u2060".join(t.replace(" ", "\u00a0").split(""))]
			"term":
				# A term never breaks over two lines: no-break spaces and word joiners inside it.
				t = "\u2060".join(t.replace(" ", "\u00a0").split(""))
				var tex: Texture2D = icon(int(p.term));var hex: String = color(int(p.term)).to_html(false)
				# A painted icon keeps its own colours (as ArenaIcon.draw shows it); a one-colour stat icon takes the term's colour.
				var icon_key: String = entry(int(p.term))[1]
				var tint: String = hex if icon_key.begins_with("stat/") and not StatGlyph.painted(StringName(icon_key.substr(5))) else "ffffff"
				if tex != null and not tex.resource_path.is_empty():out += "[img width=%d height=%d color=#%s]%s[/img]\u2060" % [icon_px, icon_px, tint, tex.resource_path]
				out += "[color=#%s]%s[/color]" % [hex, t]
	return out
## A RichTextLabel that shows `text` with the terms marked, wrapped, as tall as its text.
static func label(text: String, font_size: int, base: Color) -> RichTextLabel:
	var l := RichTextLabel.new();l.bbcode_enabled = true;l.fit_content = true;l.scroll_active = false
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("normal_font_size", font_size);l.add_theme_color_override("default_color", base)
	l.text = bbcode(text, font_size + 2)
	return l
