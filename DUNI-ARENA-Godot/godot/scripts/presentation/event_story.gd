class_name EventStory
extends VBoxContainer
## The top of an event room: its square illustration and, on entering, its story in a text box
## under it. Tapping finishes the line being typed, then turns the page; after the last page (or
## 건너뛰기) the box goes away and `finished` fires, so the room can show its choices.
## Each room's picture is assets/ui/events/<key>.png; a room without one shows its colour.
signal finished

const STORIES: Dictionary = {
	&"rest": {"color": "34506e", "pages": [
		"긴 여정에 지쳐갈 무렵, 마침 편히 쉴 수 있을 만한 작은 공터를 발견했습니다.",
		"주변에는 위험한 기척도 느껴지지 않습니다. 잠시 짐을 내려놓고 숨을 돌리기에 안성맞춤인 장소였습니다.",
		"\"잠시 쉬어 가자. 앞으로는 더 험할 테니까.\""]},
	&"hotSpring": {"color": "2f7f8f", "pages": [
		"어두운 밤, 매서운 추위 속에서 몸을 웅크린 채 묵묵히 발걸음을 옮기고 있었습니다.",
		"그러던 중 어디선가 따뜻한 온기가 느껴졌습니다. 온기를 따라 발걸음을 옮기자, 눈앞에 김이 피어오르는 거대한 온천이 모습을 드러냈습니다.",
		"\"이런 곳에 온천이 있다니... 잠시 몸을 녹이고 가도 좋겠는데?\""]},
	&"gambler": {"color": "6e2f5e", "pages": [
		"기둥을 오르기 위해 무성하게 자란 덩굴을 걷어내던 중, 기둥 안쪽에서 수상한 공간을 발견했습니다.",
		"안으로 들어서자 갑자기 밝은 조명이 켜지며, 거대한 룰렛과 주사위들이 모습을 드러냈습니다. 마치 누군가를 기다리고 있었던 것처럼 말입니다."]},
	&"blacksmith": {"color": "7e4f24", "pages": [
		"위험천만한 절벽을 뛰어넘은 순간, 어디선가 망치질 소리가 울려 퍼졌습니다.",
		"소리를 따라가자, 작은 체구의 대장장이가 화로 앞에서 쇳덩이를 두드리고 있었습니다.",
		"일행의 장비를 유심히 살펴보던 대장장이는 이내 흥미로운 표정을 지었습니다.\n\"그 장비... 그렇게 두긴 아깝군!\""]},
	&"mangoSapling": {"color": "3e6e30", "pages": [
		"거대한 협곡을 탐험하던 중, 저 멀리서 희미하게 빛나는 황금빛을 발견했습니다.",
		"황금빛을 따라 발걸음을 옮기자, 그곳에는 눈부신 빛을 머금은 작은 묘목 하나가 자리하고 있었습니다."]},
	&"tokenShop": {"color": "2a4a8a", "pages": [
		"탑의 외곽을 지나던 중, 어딘가를 가리키고 있는 낡은 푸른 팻말을 발견했습니다.",
		"팻말이 가리키는 방향으로 발걸음을 옮기자, 찬란한 빛을 내뿜는 보석을 조심스레 닦고 있는 수상한 상인과 마주쳤습니다.",
		"상인은 보석을 손에 들어 올리며 의미심장한 미소를 지었습니다.
\"이 광석에 숨겨진 진짜 힘이 궁금하지 않나?\""]},
	&"prediction": {"color": "5a2a2a", "pages": [
		"폭포를 지나 거대한 동굴 안으로 들어서자, 그곳에는 동굴을 가득 채울 만큼 거대한 말판이 놓여 있었습니다.",
		"말판 위에는 금방이라도 움직일 것처럼 생생한 석상들이 여러 진영으로 나뉘어 배치되어 있었습니다.",
		"\"흠... 내가 보기엔 저쪽 진영이 더 강해 보이는데?\""]},
	&"redContract": {"color": "6e2a2a", "pages": [
		"어둠이 내려앉은 서재 안, 붉게 빛나는 양피지 한 장이 대리석 위에 놓여 있습니다.",
		"주변에는 아무도 없지만, 누군가 당신을 지켜보고 있다는 느낌이 듭니다.",
		"당신은 조심스럽게 양피지를 살펴봅니다.\n「 그대는 금제의 힘을 갈망하는가? 」"]},
	&"cathedral": {"color": "5a4a78", "pages": [
		"무너진 회랑을 지나자, 거대한 스테인드글라스 아래로 따스한 빛이 쏟아지는 성당이 나타났습니다.",
		"제단 위 촛불은 누군가 방금 켜 둔 것처럼 조용히 타오르고, 그 곁에는 주인 잃은 성배가 놓여 있었습니다.",
		"빛 속에서 맑은 목소리가 울렸습니다.\n\"기도하는 자에게는 안식을, 바치는 자에게는 가호를.\""]},
	&"innerMirror": {"color": "4a3a6e", "pages": [
		"희미한 안개가 깔린 어두운 공간. 그 한가운데에는 빛을 머금은 거울 하나가 놓여 있습니다.",
		"거울 표면은 물결처럼 일렁이고, 그 안에는 설명할 수 없는 무언가가 어렴풋이 비칩니다.",
		"이상하게도 눈을 뗄 수 없습니다. 마치 거울 너머의 무언가가 당신을 기다리고 있는 듯합니다."]},
	&"abandonedShop": {"color": "5a4a3a", "pages": [
		"무너진 계단을 돌아 내려가자, 먼지가 수북이 쌓인 작은 상점이 나타났습니다.",
		"주인은 오래전에 떠난 듯 아무도 없었지만, 진열대에는 아직 꾸러미 몇 개가 남아 있었습니다.",
		"\"하나쯤은 가져가도 괜찮겠지?\""]},
	&"witchHut": {"color": "3e2a52", "pages": [
		"덩굴로 뒤덮인 폐허를 지나던 중, 보랏빛 꽃이 흐드러진 정원과 커다란 마녀 모자를 쓴 탑을 발견했습니다.",
		"탑의 문을 열자 부글부글 끓는 가마솥 옆에서 늙은 마녀가 천천히 고개를 돌렸습니다. 선반 위에는 초록빛과 붉은빛 약병이 나란히 놓여 있었습니다.",
		"\"흐흐... 한 녀석에게만 맛보게 해 주지. 힘에는 언제나 대가가 따르는 법이란다.\""]},
	&"astrologer": {"color": "2a2c5e", "pages": [
		"별빛이 새어 드는 좁은 복도 끝, 천장 가득 별자리가 그려진 둥근 방이 나타났습니다.",
		"푸른 구슬 앞에 앉은 점성술사가 카드를 천천히 펼치며 고개를 들었습니다.",
		"\"별이 그대들을 이곳으로 이끌었군요. 신비로운 카드를 가져가겠습니까, 아니면 운명을 점쳐 볼까요?\""]},
	&"arena": {"color": "6e3a24", "pages": [
		"거대한 철문 너머에서 함성이 울려 퍼졌습니다. 문을 밀고 들어서자, 둥근 관중석을 가득 메운 관중들이 일제히 일행을 내려다보았습니다.",
		"모래 바닥 한가운데에는 온몸에 흉터가 가득한 투사가 무기를 고쳐 쥐고 있었습니다. 관중의 환호가 커질수록 그의 기세도 사나워졌습니다.",
		"\"여기까지 온 이상 그냥은 못 나가지. 관중석 자리값을 내든가, 모래 위로 한 명을 내보내라!\""]},
	&"altar": {"color": "4a3e6e", "pages": [
		"폭포 소리가 울리는 동굴 깊은 곳, 촛불이 일렁이는 오래된 제단이 황금빛을 내뿜고 있었습니다.",
		"제단 앞 돌판에는 희미한 글씨가 새겨져 있었습니다.\n\"힘을 원하는 자, 제단에 올라라. 단, 욕심이 지나치면 대가를 치르리라.\"",
		"제단에 오를 이는 단 한 명뿐입니다. 누구를 올려 보낼까요?"]},
	&"mushroom": {"color": "4a3a6e", "pages": [
		"축축한 이끼로 뒤덮인 동굴을 지나던 중, 어둠 속에서 희미하게 빛나는 무언가를 발견했습니다.",
		"가까이 다가가 보니, 동굴 가득 처음 보는 색깔의 버섯들이 자라나 있었습니다. 그중 하나가 유난히 커다랗고 탐스러워 보였습니다.",
		"\"냄새는... 꽤 좋은데? 한 입 정도는 괜찮지 않을까?\""]},
	&"supply": {"color": "7e6a1e", "pages": [
		"탑의 중심부에 자리한 거대한 구조물을 탐험하던 중, 벽 한쪽에서 작은 균열을 발견했습니다.",
		"수상함을 느껴 벽을 뜯어내자, 그 뒤로 숨겨진 작은 공간이 모습을 드러냈습니다.",
		"그 안에는 눈부신 황금빛을 내뿜는 보물상자 하나가 놓여 있었습니다!"]},
}
## What eating the mushroom tells, by outcome (TowerContentService.MUSHROOM_OUTCOMES).
const MUSHROOM_BITE: String = "당신은 버섯을 한입 크게 베어 물어봅니다..."
const MUSHROOM: Dictionary = {
	&"hurt20": "엄청나게 쓴맛이 밀려옵니다!\n모든 유닛이 큰 피해를 받았습니다.",
	&"hurt30": "속이 뒤집히는 듯한 고통이 몰려옵니다!\n모든 유닛이 매우 큰 피해를 받았습니다.",
	&"lose20": "갑자기 정신이 몽롱해집니다... 정신을 차려 보니 주머니가 가벼워져 있었습니다!\n골드와 토큰을 20% 잃었습니다.",
	&"heal50": "상쾌한 기운이 온몸에 퍼져 나갑니다!\n모든 유닛의 HP가 회복되었습니다.",
	&"gold1000": "버섯 속에서 딱딱한 것이 씹힙니다. 금화 뭉치였습니다!\n1000 골드를 획득했습니다.",
	&"gold2000": "매우 고급진 단맛이 느껴집니다!\n2000 골드를 획득했습니다.",
	&"tokens6": "입안에서 반짝이는 결정이 굴러 나옵니다!\n토큰 6개를 획득했습니다.",
	&"itemPack_epic": "버섯 뿌리 아래에 낡은 꾸러미 하나가 묻혀 있었습니다!\n영웅 아이템 꾸러미를 획득했습니다."}
const TYPE_TIME: float = .028
## Breaks lines only between words (a Korean word is never split across two lines).
func _wrap(line: String) -> String:
	var font: Font = text.get_theme_font("font");var fs: int = text.get_theme_font_size("font_size")
	var width: float = box.custom_minimum_size.x - 32
	var out: PackedStringArray = []
	for part in line.split("\n"):
		var row: String = ""
		for word in part.split(" ", false):
			var next: String = word if row == "" else row + " " + word
			if row != "" and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:out.append(row);row = word
			else:row = next
		out.append(row)
	return "\n".join(out)
const ART_PATH: String = "res://assets/ui/events/%s.png"
static var ROUND: Shader = _round_shader()
static func _round_shader() -> Shader:
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform float radius = 0.05;\nvoid fragment(){\n\tvec2 d = abs(UV - 0.5) - (0.5 - radius);\n\tfloat m = length(max(d, 0.0)) - radius;\n\tCOLOR = texture(TEXTURE, UV);\n\tCOLOR.a *= 1.0 - smoothstep(-0.004, 0.004, m);\n}"
	return sh

var key: StringName
var side: float = 200
var art: Panel
var box: PanelContainer
var text: Label
var more: Label
var skip: Button
var page: int = -1
var typing: Tween
var done: bool = false
## Pages told instead of the room's own (the eaten mushroom).
var lines: Array = []
## Leave with the illustration too (the blacksmith's dialogue gives way to its whole shop).
var art_leaves: bool = false

static func has(k: StringName) -> bool:return STORIES.has(k)
static func pages_of(k: StringName) -> Array:return STORIES[k].pages
func _pages() -> Array:return lines if not lines.is_empty() else pages_of(key)

## `story` false: the illustration alone (the room after its story was seen).
func setup(k: StringName, square: float, story: bool, max_width: float = 520) -> EventStory:
	key = k;side = square
	alignment = BoxContainer.ALIGNMENT_CENTER;add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var holder := CenterContainer.new();add_child(holder)
	art = Panel.new();art.custom_minimum_size = Vector2.ONE * side;art.mouse_filter = Control.MOUSE_FILTER_PASS
	var look := StyleBoxFlat.new();look.bg_color = Color(STORIES[k].color);look.set_corner_radius_all(14)
	# No light rim: a dark outline, thicker at the bottom, gives it the raised look of the other UI.
	look.border_color = Color("0b0e17");look.set_border_width_all(3);look.border_width_bottom = 9
	art.add_theme_stylebox_override("panel", look)
	# The room's illustration (assets/ui/events/<key>.png) when it has one: inside the same frame,
	# corners rounded by a mask, the dark outline drawn over it.
	var path: String = ART_PATH % String(k)
	if ResourceLoader.exists(path):
		var pic := TextureRect.new();pic.texture = load(path);pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE;pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);pic.offset_bottom = -6;pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mask := ShaderMaterial.new();mask.shader = ROUND;mask.set_shader_parameter("radius", 14.0 / side);pic.material = mask
		art.add_child(pic)
		var rim := Panel.new();rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var edge: StyleBoxFlat = look.duplicate();edge.draw_center = false;rim.add_theme_stylebox_override("panel", edge);art.add_child(rim)
	holder.add_child(art)
	if story:
		var row := CenterContainer.new();add_child(row)
		box = PanelContainer.new();box.custom_minimum_size = Vector2(minf(maxf(side * 1.6, 280), minf(520, max_width)), 0);box.mouse_filter = Control.MOUSE_FILTER_STOP
		var frame := StyleBoxFlat.new();frame.bg_color = Color("141a28", .96);frame.set_corner_radius_all(12)
		frame.border_color = Color(ArenaUI.GOLD, .7);frame.set_border_width_all(2);frame.content_margin_left = 14;frame.content_margin_right = 14;frame.content_margin_top = 10;frame.content_margin_bottom = 8
		box.add_theme_stylebox_override("panel", frame);row.add_child(box)
		var col := VBoxContainer.new();col.add_theme_constant_override("separation", 2);col.mouse_filter = Control.MOUSE_FILTER_IGNORE;box.add_child(col)
		text = Label.new();text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;text.custom_minimum_size.y = 62
		text.add_theme_font_size_override("font_size", 14);text.add_theme_color_override("font_color", Color("eef1fa"));text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(text)
		var foot := HBoxContainer.new();foot.mouse_filter = Control.MOUSE_FILTER_IGNORE;col.add_child(foot)
		more = Label.new();more.size_flags_horizontal = Control.SIZE_EXPAND_FILL;more.add_theme_font_size_override("font_size", 11)
		more.add_theme_color_override("font_color", ArenaUI.MUTED);more.mouse_filter = Control.MOUSE_FILTER_IGNORE;foot.add_child(more)
		skip = Button.new();skip.text = "건너뛰기";skip.flat = true;skip.custom_minimum_size = Vector2(72, 32)
		skip.add_theme_font_size_override("font_size", 11);skip.add_theme_color_override("font_color", ArenaUI.MUTED);foot.add_child(skip)
		skip.pressed.connect(close)
		box.modulate.a = 0
	return self

## A new side for the picture (the room shrinks it to fit the screen).
func resize(s: float) -> void:
	side = s;art.custom_minimum_size = Vector2.ONE * s
	for c in art.get_children():
		if c is TextureRect and c.material is ShaderMaterial:c.material.set_shader_parameter("radius", 14.0 / s)
## The entrance: the picture grows in, the box rises, the first line types.
func play() -> void:
	if not is_inside_tree():return
	art.pivot_offset = art.custom_minimum_size * .5;art.scale = Vector2.ONE * .9;art.modulate.a = 0
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(art, "scale", Vector2.ONE, .35);t.tween_property(art, "modulate:a", 1.0, .25)
	if box == null:return
	await get_tree().create_timer(.18).timeout
	if not is_instance_valid(box):return
	box.position.y += 14
	var b := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	b.tween_property(box, "modulate:a", 1.0, .22);b.tween_property(box, "position:y", box.position.y - 14, .25)
	await b.finished
	_next()

## A tap anywhere on the screen moves the story on (buttons, 건너뛰기 among them, keep their own taps).
func _input(e: InputEvent) -> void:
	if done or box == null or not is_visible_in_tree() or box.modulate.a < .5:return
	# A touch also arrives as an emulated mouse click: take only the click, so one tap is one step
	# (two steps at once showed the next page whole instead of typing it).
	var up: bool = e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed
	if up and not _on_button(get_tree().root, e.position):advance()
static func _on_button(n: Node, at: Vector2) -> bool:
	if n is CanvasItem and not n.visible:return false
	if n is BaseButton and n.is_visible_in_tree() and not n.disabled and n.mouse_filter != Control.MOUSE_FILTER_IGNORE and n.get_global_rect().has_point(at):return true
	for c in n.get_children():
		if _on_button(c, at):return true
	return false
## Finish the line, or the next page, or the end.
func advance() -> void:
	if done or box == null:return
	if typing != null and typing.is_running():
		typing.kill();text.visible_ratio = 1;_mark();return
	_next()
func _next() -> void:
	var all: Array = _pages()
	page += 1
	if page >= all.size():close();return
	text.text = _wrap(String(all[page]));text.visible_ratio = 0;more.text = ""
	typing = create_tween();typing.tween_property(text, "visible_ratio", 1.0, TYPE_TIME * String(all[page]).length())
	typing.finished.connect(_mark)
func _mark() -> void:
	if is_instance_valid(more):more.text = "▼ 눌러서 계속" if page < _pages().size() - 1 else "▼ 눌러서 닫기"
## The box (and, for the blacksmith, the picture) leaves; then `finished`.
func close() -> void:
	if done:return
	done = true
	if typing != null:typing.kill()
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if box != null:
		t.tween_property(box, "modulate:a", 0.0, .2);t.tween_property(box, "position:y", box.position.y + 16, .2)
	if art_leaves:
		art.pivot_offset = art.size * .5
		t.tween_property(art, "modulate:a", 0.0, .25);t.tween_property(art, "scale", Vector2.ONE * .92, .25)
	await t.finished
	finished.emit()
