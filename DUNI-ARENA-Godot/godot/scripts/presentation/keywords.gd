class_name Keywords
extends RefCounted
## 설명 규칙 (docs/rules/DESCRIPTION_RULES.md): game terms in item, strategy card and unit descriptions
## are drawn in their own colour with their icon in front; a number written right after the
## term ("보호막 20", "물리 피해 +5", "기절 1.5초") is coloured with it.
## Descriptions write the terms exactly as listed here (no "공격 속도", "실드", "체력").

## [word, icon, colour]. icon "stat/<key>" is a StatGlyph emblem (its colour by default), any
## other an ArenaIcon symbol. Longer words first, so "물리 방어력" wins over "방어력".
const TERMS = [
	["물리·마법 피해", "stat/physical", Color("ffb38a")],
	["물리 방어력", "stat/armor", Color("e0b07a")], ["마법 방어력", "stat/magic_def", Color("a59bff")],
	["물리 피해", "stat/physical", Color("ff9f68")], ["마법 피해", "stat/magic", Color("8fb8ff")],
	["치명타 확률", "stat/crit", Color("ff7f8a")], ["치명타 피해량", "stat/crit_dmg", Color("ff6b9a")], ["치명타 피해", "stat/crit_dmg", Color("ff6b9a")],
	["받는 치유량", "stat/heal_in", Color("b6e8a0")], ["주는 치유량", "stat/heal_out", Color("7fe0a0")],
	["받는 치유", "stat/heal_in", Color("b6e8a0")], ["주는 치유", "stat/heal_out", Color("7fe0a0")],
	["궁극기 충전률", "stat/ult_charge", Color("d7b6ff")], ["궁극기 충전", "stat/ult_charge", Color("d7b6ff")], ["궁극기 게이지", "stat/ult_charge", Color("d7b6ff")],
	["모든 속성", "stat/element", Color("ffb05e")], ["모든 스탯", "stat/tag", Color("c9d0e6")],
	["최대 HP", "stat/hp", Color("7fe0a0")], ["공격속도", "stat/atk_speed", Color("ffe08a")],
	["이동속도", "stat/move", Color("9fe08a")], ["공격력", "stat/attack", Color("ffd36b")],
	["방어력 관통", "stat/pierce", Color("ff8f6b")], ["방어력", "stat/defense", Color("a9c4e8")], ["사거리", "stat/range", Color("c8d4ec")],
	["궁극기", "stat/ult_dmg", Color("c49dff")], ["근접공격", "stat/melee", Color("ff9f68")],
	["투사체", "stat/projectile", Color("c8d4ec")], ["소용돌이", "stat/vortex", Color("7fc8ff")],
	["타겟팅", "stat/targeting", Color("ff7f8a")], ["소환수 피해", "stat/summon", Color("e0a0ff")], ["소환수 HP", "stat/summon", Color("e0a0ff")], ["소환수", "stat/summon", Color("e0a0ff")],
	["폭발", "stat/explosion", Color("ffa04a")], ["범위", "stat/area", Color("7fd0ff")],
	["화염", "stat/fire", Color("ff8a4c")], ["얼음", "stat/ice", Color("9fe4ff")],
	["맹독", "stat/poison", Color("a6e05a")], ["바람", "stat/wind", Color("8fe8c8")],
	["빛", "stat/light", Color("ffe27a")], ["어둠", "stat/dark", Color("b08cff")], ["번개", "stat/lightning", Color("ffd94a")],
	["출혈", "stat/bleed", Color("ff5f6d")], ["칼날", "stat/bleed", Color("c88cff")], ["응시", "status/blind", Color("ffe6a0")], ["파수꾼의 보호", "status/shield", Color("fff0b0")], ["울려퍼지는 메아리", "status/shield", Color("8ad6c8")], ["요동치는 격류", "status/blind", Color("9fe6d8")], ["울림", "status/shield", Color("8ad6c8")], ["별의 잔향", "status/heal", Color("ffd451")], ["징조", "status/erosion", Color("ff4a55")], ["격류", "status/blind", Color("9fe6d8")], ["회피", "stat/evade", Color("8fe3ff")],
	["행운", "stat/luck", Color("7fe0c0")],
	# 상태 (status effects and their stacks).
	["보호막", "status/shield", Color("8fd0ff")], ["회복", "status/heal", Color("7fe0a0")],
	["화상", "status/burn", Color("ff8a4c")], ["빙결", "status/frozen", Color("9fe4ff")],
	["동상", "status/frostbite", Color("9fe4ff")], ["감전", "status/shock", Color("ffd94a")],
	["침식", "status/erosion", Color("b08cff")], ["기절", "status/stun", Color("ffb05e")],
	["고정 피해", "stat/pierce", Color("ffffff")], ["은신", "ghostCloak", Color("b8c4ff")],
	["둔화", "status/slow", Color("ffb05e")], ["속박", "status/rooted", Color("ffb05e")],
	["실명", "status/blind", Color("ff7f8a")], ["매혹", "status/charm", Color("ff8fc8")],
	["도발", "status/taunt", Color("ffb05e")], ["넉백", "status/knockback", Color("ffb05e")], ["놓침", "status/disarmed", Color("ffb05e")], ["피로", "status/slow", Color("c8a8a0")],
	# 자원.
	["플레이어 HP", "player_hp", Color("ff5a72")], ["마법 토큰", "status/magic_token", Color("c49dff")], ["골드", "gold", Color("ffd36b")], ["일당", "gold", Color("6ab8ff")], ["토큰", "gem", Color("8fd0ff")],
]
## Words that start like a term but are not one.
## Names and words that only contain a term: never marked.
const NOT_TERMS = ["빛깔", "빛나", "빛난", "빛의 투지", "빛의 검", "빛의 시련", "어둠의 폭풍", "출혈의 칼날"]
## A term glued to the syllable before it is part of another word ("별빛", "녹빛"); glued to the
## one after it, it is a term only when that syllable is a particle or verb ending ("회복시킨다",
## "궁극기의"), not another word ("화염방사기", "폭발석").
const AFTER_OK = "가를의이을한시에하해할과은와되로된는으만마도"
## A value written right after a term: "+5", " 20", "-15%", " 1.5초", " ×1.3", "3스택".
const VALUE = "^ ?(?:[+\\-−×x]\\s?)?[0-9]+(?:\\.[0-9]+)?(?:%p|%|초|스택|명|회|번|G)?"
static var _value: RegEx
static var _cache: Dictionary = {}

## `text` cut into pieces: {text, term (index into TERMS, -1 for plain text)}. A term piece holds
## its value too.
static func spans(text: String) -> Array:
	if _cache.has(text):return _cache[text]
	if _cache.size() > 4000:_cache.clear()
	_cache[text] = _spans(text)
	return _cache[text]
static func _spans(text: String) -> Array:
	if _value == null:_value = RegEx.create_from_string(VALUE)
	# No-break spaces (CardFace keeps a term on one line with them) match as spaces.
	var probe: String = text.replace("\u00a0", " ")
	var out: Array = [];var plain: String = "";var i: int = 0
	while i < text.length():
		var hit: int = -1
		# A named effect "[이름]" is a name: its words are not marked.
		if probe[i] == "[" and probe.find("]", i) > i and not "\n" in probe.substr(i, probe.find("]", i) - i):
			var close: int = probe.find("]", i) + 1;plain += text.substr(i, close - i);i = close;continue
		var skip: int = 0
		for w in NOT_TERMS:
			if probe.substr(i, w.length()) == w:skip = w.length();break
		if skip > 0:plain += text.substr(i, skip);i += skip;continue
		if i > 0 and _syllable(probe[i - 1]):plain += text[i];i += 1;continue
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
static func _syllable(c: String) -> bool:return not c.is_empty() and c.unicode_at(0) >= 0xAC00 and c.unicode_at(0) <= 0xD7A3
static func color(term: int) -> Color:return TERMS[term][2]
static func icon(term: int) -> Texture2D:
	var key: String = TERMS[term][1]
	return StatGlyph.texture(StringName(key.substr(5))) if key.begins_with("stat/") else ArenaIcon.texture(key)
## Draws the term's icon (size px, centred at `at`) in its colour.
static func draw_icon(c: CanvasItem, at: Vector2, term: int, size: float, alpha: float = 1) -> void:
	var key: String = TERMS[term][1]
	if key.begins_with("stat/"):StatGlyph.draw(c, at, StringName(key.substr(5)), size, Color(color(term), alpha))
	else:ArenaIcon.draw(c, at, key, size, Color(color(term), alpha))
## The text as RichTextLabel BBCode: each term with its icon image in front, in its colour.
static func bbcode(text: String, icon_px: int = 14) -> String:
	var out: String = ""
	for s in spans(text):
		var t: String = str(s.text).replace("[", "[lb]")
		if int(s.term) < 0:out += t;continue
		# A term never breaks over two lines: no-break spaces and word joiners inside it.
		t = "\u2060".join(t.replace(" ", "\u00a0").split(""))
		var tex: Texture2D = icon(int(s.term));var hex: String = color(int(s.term)).to_html(false)
		# A painted stat icon keeps its own colours; a one-colour one takes the term's colour.
		var icon_key: String = TERMS[int(s.term)][1]
		var tint: String = "ffffff" if icon_key.begins_with("status/") or (icon_key.begins_with("stat/") and StatGlyph.painted(StringName(icon_key.substr(5)))) else hex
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
