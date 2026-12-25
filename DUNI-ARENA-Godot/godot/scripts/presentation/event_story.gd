class_name EventStory
extends VBoxContainer
## The top of an event room: its square illustration and, on entering, its story in a text box
## under it. Tapping finishes the line being typed, then turns the page; after the last page (or
## 건너뛰기) the box goes away and `finished` fires, so the room can show its choices.
## The illustrations are placeholders (one colour each) until the art comes.
signal finished

const STORIES: Dictionary = {
	&"rest": {"color": "34506e", "pages": [
		"탑 중턱, 길드 깃발이 꽂힌 작은 휴식소가 보인다.",
		"모닥불 곁에서 길드원들이 무기를 내려놓고 숨을 고른다.",
		"잠시 쉬어 가자. 다음 층은 더 험할 테니까."]},
	&"hotSpring": {"color": "2f7f8f", "pages": [
		"바위 틈에서 따뜻한 김이 피어오른다. 숨겨진 온천이다.",
		"온천 주인이 웃으며 복권 한 장을 흔들어 보인다.",
		"몸을 담글까, 운을 시험해 볼까?"]},
	&"gambler": {"color": "6e2f5e", "pages": [
		"어두운 방 한가운데, 룰렛이 천천히 돌아가고 있다.",
		"\"어서 오시게. 오늘은 운이 좋아 보이는군.\"",
		"도박꾼이 주사위를 굴리며 눈을 가늘게 뜬다."]},
	&"blacksmith": {"color": "7e4f24", "pages": [
		"망치 소리가 탑 안에 울려 퍼진다.",
		"\"무기가 많이 상했구먼. 내가 손봐 주지.\"",
		"대장장이가 불꽃 튀는 모루 앞에서 손짓한다."]},
	&"mangoSapling": {"color": "3e6e30", "pages": [
		"돌바닥을 뚫고 작은 망고나무 묘목이 자라 있다.",
		"잎사귀 사이로 은은한 빛이 새어 나온다.",
		"정성을 바치면 언젠가 보답할지도 모른다."]},
	&"tokenShop": {"color": "2a4a8a", "pages": [
		"푸른 보석이 가득 진열된 작은 노점이 보인다.",
		"\"토큰만 있으면 뭐든 내어 드리지요.\"",
		"상인이 토큰 저울을 내밀며 눈을 반짝인다."]},
	&"prediction": {"color": "5a2a2a", "pages": [
		"함성 소리가 들린다. 탑 안의 작은 투기장이다.",
		"두 팀이 결투를 앞두고 서로를 노려보고 있다.",
		"\"어느 쪽이 이길 것 같나? 한번 걸어 보게.\""]},
	&"supply": {"color": "7e6a1e", "pages": [
		"먼지 쌓인 보물상자가 방 구석에 놓여 있다.",
		"자물쇠는 이미 녹슬어 부서져 있다.",
		"안에서 무엇이 나올까?"]},
}
const TYPE_TIME: float = .028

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
## Leave with the illustration too (the blacksmith's dialogue gives way to its whole shop).
var art_leaves: bool = false

static func has(k: StringName) -> bool:return STORIES.has(k)
static func pages_of(k: StringName) -> Array:return STORIES[k].pages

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
		box.gui_input.connect(_tap);art.gui_input.connect(_tap)
		box.modulate.a = 0
	return self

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

func _tap(e: InputEvent) -> void:
	if done:return
	var up: bool = (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed) or (e is InputEventScreenTouch and not e.pressed)
	if up:advance()
## Finish the line, or the next page, or the end.
func advance() -> void:
	if done or box == null:return
	if typing != null and typing.is_running():
		typing.kill();text.visible_ratio = 1;_mark();return
	_next()
func _next() -> void:
	var all: Array = pages_of(key)
	page += 1
	if page >= all.size():close();return
	text.text = all[page];text.visible_ratio = 0;more.text = ""
	typing = create_tween();typing.tween_property(text, "visible_ratio", 1.0, TYPE_TIME * String(all[page]).length())
	typing.finished.connect(_mark)
func _mark() -> void:
	if is_instance_valid(more):more.text = "▼ 눌러서 계속" if page < pages_of(key).size() - 1 else "▼ 눌러서 닫기"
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
