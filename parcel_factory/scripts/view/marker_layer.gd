extends Node2D
## 설비 위 작은 표시: 전력 등(초록·노랑·빨강), 레시피 결과물 아이콘, 진행 막대(가동 중일 때만, 아래쪽 초록),
## 상태 아이콘(오른쪽 위 8×8: 재료 부족·출력 막힘·전력·레시피 없음·물 부족 — 정보창과 같은 StatusIcons),
## 공급기·감지기·분류기가 고른 아이템, 선택 테두리, 설치 고스트. 시뮬레이션 상태는 읽기만 해요.
## 화면 확대가 STATUS_MIN_ZOOM 미만이면 상태 아이콘은 숨겨요.

const TILE := 32.0
const LAMP := 6.0        # 전력 등 크기 (3도트)
const ICON := 16.0       # 8×8 아이콘 2배
const BAR := 2.0         # 진행 막대 두께 (1도트)
const GHOST_ALPHA := 0.55
const STATUS_MIN_ZOOM := 0.8
const NIGHT_BUBBLE_ON := "작업 컴퓨터"   # 밤에 '!' 정산 안내를 띄우는 설비
const StatusIcons := preload("res://scripts/view/status_icons.gd")
const REFRESH_SEC := 0.1   # 전력 등·진행 막대는 0.1초마다 (고스트·선택이 바뀌면 바로)

var world = null
var _t := 0.0
var _last_ui := []
var _shift := Vector2.ZERO   # 고스트를 칸에서 이만큼(px) 밀어 그려요 (옮기기 실패 때 제자리로 스르륵)


func _process(dt: float) -> void:
	_t += dt
	var ui := [world.ghost.duplicate(), world.selected, world.buildings.revision]
	if _t >= REFRESH_SEC or ui != _last_ui:
		_t = 0.0
		_last_ui = ui
		queue_redraw()


func _draw() -> void:
	## 색 사각형(전력 등·막대·바탕) → 상태 아이콘 → 아이템 아이콘 순서로 한꺼번에 그려요
	## (섞어 그리면 그리기 묶음이 끊겨 폰에서 느려져요)
	var f: Factory = world.factory
	var vis: Rect2 = world.visible_rect()
	var items := Art.tex("items8")
	var ui := Art.tex("ui_icons")
	var night: bool = f.is_night()   # 밤엔 모두 멈춰 있어서 전력 등·진행 막대·상태 아이콘을 숨기고, 작업 컴퓨터에 '!'
	var show_status: bool = get_viewport().get_canvas_transform().x.x >= STATUS_MIN_ZOOM and not night
	var bang := []        # 밤: '!' 말풍선을 띄울 작업 컴퓨터 칸 사각형
	var rects := []      # [사각형, 색]
	var ui_icons := []   # [사각형, 원본 칸]
	var item_icons := [] # [사각형, 원본 칸]
	var ink := Palette.c(Palette.INK)
	# 목록: [설비, 칸 사각형] — 레일이 아닌 설비만 (building_layer가 설치·철거 때만 다시 만들어요)
	for e in world.buildings.others:
		var r: Rect2 = e[1]
		if not vis.intersects(r) or f.held.has(e[0]):
			continue
		var b = e[0]
		if night:
			if b.name == NIGHT_BUBBLE_ON:
				bang.append(r)
		var lamp := -1
		if not night and b.needs_power():
			var m: float = b.power_mult()
			lamp = Palette.RED if m <= 0.0 else (Palette.YELLOW if m < 1.0 else Palette.GREEN)
		elif not night and b is Generator:
			lamp = Palette.GREEN if b.running() else Palette.RED
		if lamp >= 0:
			var p := r.position + Vector2(3, 3)
			rects.append([Rect2(p - Vector2(1, 1), Vector2(LAMP + 2, LAMP + 2)), ink])
			rects.append([Rect2(p, Vector2(LAMP, LAMP)), Palette.c(lamp)])
		# 진행 막대: 가동 중일 때만 (멈추면 숨겨요)
		var k: float = StatusIcons.progress(b)
		if k >= 0.0 and b.is_active() and not b.broken and not night:
			var bar := Rect2(r.position + Vector2(3, r.size.y - 4), Vector2(r.size.x - 6, BAR + 2))
			rects.append([bar, Color(ink, 0.8)])
			rects.append([Rect2(bar.position + Vector2(1, 1), Vector2((bar.size.x - 2) * k, BAR)), Palette.c(Palette.LIME)])
		if show_status:
			var st: Dictionary = StatusIcons.classify(b)
			var si: int = SpriteGen.UI_ICONS.find(st["icon"])
			if si >= 0 and st["icon"] != StatusIcons.RUNNING:
				var sr := Rect2(Vector2(r.end.x - ICON - 1, r.position.y + 1), Vector2(ICON, ICON))
				rects.append([sr.grow(1), Color(ink, 0.85)])
				ui_icons.append([sr, Rect2(si * 8, 0, 8, 8)])
		var icon := ""
		if b is Machine and b.recipe != null:
			icon = b.recipe["out"].keys()[0]
		elif b is InfiniteSource:
			icon = b.item_id
		elif b is Detector or b is Sorter:
			icon = b.selected if b is Detector else b.filter_item
		if icon != "":
			var ir := Rect2(r.end - Vector2(ICON + 2, ICON + 6), Vector2(ICON, ICON))   # 진행 막대 위
			rects.append([ir.grow(1), Color(ink, 0.7)])
			item_icons.append([ir, Art.item_region(icon, 8)])
	for e in rects:
		draw_rect(e[0], e[1])
	for e in ui_icons:
		draw_texture_rect_region(ui, e[0], e[1])
	for e in item_icons:
		draw_texture_rect_region(items, e[0], e[1])
	for r in bang:
		_plate(Vector2(r.get_center().x, r.position.y - 16), "!  정산", Palette.c(Palette.YELLOW), ThemeDB.fallback_font)
	if world.selected != null and f.buildings.has(world.selected):
		var s = world.selected
		draw_rect(world.cell_rect(s.pos, s.size).grow(1), Palette.c(Palette.LIGHT), false, 2.0)
	_draw_ghost()


func _draw_ghost() -> void:
	var g: Dictionary = world.ghost
	if g.is_empty():
		return
	if g.has("build"):
		_draw_build_plan(g)
		return
	# 디버그 설치 팔레트의 한 칸 미리보기
	var def: Dictionary = g["def"]
	var rot: int = g["rot"]
	var tint := Palette.c(Palette.LIME) if g["ok"] else Palette.c(Palette.RED)
	var r := _ghost_sprite(def, g["pos"], rot, rot, tint)
	draw_rect(r, tint, false, 2.0)


func _ghost_sprite(def: Dictionary, pos: Vector2i, rot: int, row: int, tint: Color) -> Rect2:
	## 반투명 설비 그림 (돌림·레일 모양 반영). 그린 칸 사각형을 돌려줘요
	var s: Vector2i = def["size"]
	var fs := Vector2i(s.y, s.x) if rot % 2 == 1 else s
	var r: Rect2 = world.cell_rect(pos, fs)
	r.position += _shift
	var key := Art.building_key(def["name"])
	if def["kind"] in Factory.LAYER_KINDS:
		var lc := {"wire": Palette.YELLOW, "pipe": Palette.CYAN, "water": Palette.BLUE}
		var c := Palette.c(lc.get(def["kind"], Palette.G4))
		draw_rect(r.grow(-11), Color(c, 0.85))
		draw_rect(r, Color(tint, 0.18))
		return r
	if key == "" or key == "trash_heap":
		draw_rect(r, Color(tint, 0.4))
		return r
	var tex := Art.tex(key)
	var fw := float(tex.get_width()) / SpriteGen.FRAMES
	var fh := float(tex.get_height()) / Art.vframes(key)
	var sheet_row := 0
	var angle := 0.0
	if key.begins_with("rail_"):
		sheet_row = row
	elif key in Art.DIRECTIONAL:
		angle = rot * PI * 0.5
	var size := Vector2(s) * TILE
	draw_set_transform(r.get_center(), angle, Vector2.ONE)
	draw_texture_rect_region(tex, Rect2(-size * 0.5, size), Rect2(0, sheet_row * fh, fw, fh), Color(tint.lerp(Color.WHITE, 0.4), GHOST_ALPHA))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return r


func _draw_build_plan(g: Dictionary) -> void:
	var font := ThemeDB.fallback_font
	var cells: Array = g.get("cells", [])
	var bounds := Rect2()
	_shift = g.get("shift", Vector2.ZERO)
	for i in cells.size():
		var e: Dictionary = cells[i]
		var def: Dictionary = e.get("def", g.get("def", {}))   # 옮기기 묶음은 칸마다 설비가 달라요
		var tint := Palette.c(Palette.LIME) if e["ok"] else Palette.c(Palette.RED)
		var r := _ghost_sprite(def, e["pos"], e["rot"], e["row"], tint)
		bounds = r if i == 0 else bounds.merge(r)
		if not e["ok"]:
			draw_rect(r, Color(Palette.c(Palette.RED), 0.25))
		draw_rect(r, tint, false, 3.0 if not e["ok"] else 2.0)
		if not g["line"]:
			_io_marks(def, r, e["rot"])
	_shift = Vector2.ZERO
	# A 깃발
	var a = g.get("anchor")
	if a != null:
		var base: Vector2 = world.cell_rect(a).position + Vector2(6, 28)
		draw_line(base, base - Vector2(0, 22), Palette.c(Palette.INK), 3.0)
		draw_colored_polygon(PackedVector2Array([base - Vector2(0, 22), base - Vector2(-14, 17), base - Vector2(0, 12)]), Palette.c(Palette.RED))
		_plate(base + Vector2(10, -30), "A", Palette.c(Palette.PAPER), font)
	if cells.is_empty():
		return
	# 이유(빨강) · 칸 수·분당 입출력(작게)
	var reason: String = g.get("reason", "")
	if reason != "":
		var lift := 40.0 if a != null else 14.0   # A 깃발 글자와 겹치지 않게
		_plate(Vector2(bounds.get_center().x, bounds.position.y - lift), reason, Palette.c(Palette.PINK), font)
	var label: String = g.get("label", "")
	if label != "":
		_plate(Vector2(bounds.get_center().x, bounds.end.y + 16), label, Palette.c(Palette.PAPER), font)


func _io_marks(def: Dictionary, r: Rect2, rot: int) -> void:
	## 방향 화살표 + 입출력: 앞(출력) 초록 삼각형, 뒤(입력) 파란 막대
	var d := Vector2(Building.DIRV[rot])
	var c := r.get_center()
	var half := r.size * 0.5
	var key := Art.building_key(def["name"])
	if not (key.begins_with("rail_") or key in Art.DIRECTIONAL):
		return
	var tip := c + d * (absf(d.x) * half.x + absf(d.y) * half.y + 8.0)
	var side := Vector2(-d.y, d.x) * 7.0
	draw_colored_polygon(PackedVector2Array([tip, tip - d * 9.0 + side, tip - d * 9.0 - side]), Palette.c(Palette.LIME))
	var back := c - d * (absf(d.x) * half.x + absf(d.y) * half.y + 4.0)
	draw_line(back - side, back + side, Palette.c(Palette.CYAN), 4.0)
	draw_line(c - d * 6.0, c + d * 8.0, Color(Palette.c(Palette.PAPER), 0.9), 3.0)


func _plate(center: Vector2, text: String, col: Color, font: Font) -> void:
	var fs := 13
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 12.0
	var r := Rect2(center - Vector2(w * 0.5, 10), Vector2(w, 18))
	draw_rect(r, Color(Palette.c(Palette.INK), 0.85))
	draw_string(font, r.position + Vector2(6, 14), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
