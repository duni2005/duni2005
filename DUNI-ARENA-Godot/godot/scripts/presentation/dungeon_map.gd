class_name DungeonMap
extends Control
## The current floor seen from above as a great round tower: a crenellated stone wall ring with
## four slate-roofed turrets around a grass meadow in the battlefield's greens, and blue sky with
## flat drifting clouds beyond the wall. Rooms are round daises joined by paved roads; once the floor's clear
## requirement is met, a stairway room opens in its reserved spot.
## A floor shown for the first time builds itself: the camera shows the whole tower, the rooms rise
## one by one (boss rooms last, under a pillar of light with a rune circle and a shake), the
## paths draw between them, then the camera closes in. A tap skips it. Drag to move the
## camera, pinch or wheel to zoom.
signal stairs_pressed
signal reward_pressed(depth: int)
const GOLD := Color("c9a560")
const HEADER: float = 72
## Painted map art: the floating island the floor stands on, two small islets, the sky behind
## and the room daises' stone button.
const ISLAND := preload("res://assets/ui/map/island.png")
const ISLETS := [preload("res://assets/ui/map/islet_a.png"), preload("res://assets/ui/map/islet_b.png")]
const SKY := preload("res://assets/ui/map/sky.jpg")
## The island art's meadow ellipse (inside the wall), in image pixels.
const MEADOW_C := Vector2(515.5, 445.5)
const MEADOW_R := Vector2(440, 385)
const PAD: float = 18
const MAX_ZOOM: float = 2.2
## Build timing (seconds).
const TOWER_IN: float = .5
const ROOM_GAP: float = .2
const BOSS_GAP: float = .42
const POP: float = .4
const PATH_GAP: float = .12
const PATH_DRAW: float = .4
const ZOOM_IN: float = .8
var floor_index: int = -1
var shown_depth: int = -1
var chapter: int = 1
var run_id: String = ""
var title: String = ""
var progress: String = ""
var room_cards: Dictionary = {} # room id -> ArenaCard, every floor; only this floor's are shown
var layout_rects: Dictionary = {} # room id or "stairs" -> card rect in world units (1 unit = 1 px at rest)
var edges: Array = [] # [id, id, bend] paths; bend bows the path sideways (share of its length)
var stairs: ArenaCard
var reward_button: ConquestRewardButton
var stairs_open: bool = false
var stairs_age: float = 0
var age: float = 0
## Camera: the world point at the view's centre, and the zoom (1 = rest).
var cam := Vector2.ZERO
var zoom: float = 1
## World units per island image pixel.
var isle_scale: float = .5
var layout_size := Vector2.ZERO
var floor_ids: Array = []
## Clips the world to the whole screen width and down to the screen's bottom (the map's own rect sits
## inside the page margins, which would cut a zoomed island off short of the screen edges).
var clip: Control
var world: Control # camera space: the tower, its paths and the room cards
var fx: Control # above the rooms: build bursts
var hud: Control # the header over the sky
## True while something covers the map (a chapter cinematic); the build waits for it.
var hold: Callable
var built: Dictionary = {} # "run:depth" floors whose build has played
var pending: bool = false
var build_t: float = -1 # seconds into the build, -1 when idle
var build_end: float = 0
var appear: Dictionary = {} # id -> build time it rises
var path_start: Array = [] # per edge: build time its path starts drawing
var zoom_from: float = 1
var shake: float = 0
var clouds: Array = [] # [position 0..1, scale, speed]
var drag_sum: float = 0
var drag_time: int = 0
## Stairs opening (on the map, when the next floor or chapter unlocks): seconds into it, -1 idle.
const UNLOCK: float = 3.2
var unlock_t: float = -1
var unlock_title: String = ""
var unlock_kicker: String = ""
var unlock_detail: String = ""
var unlock_from := Vector2.ZERO
var touches: Dictionary = {} # touch index -> position, kept for every touch (cards swallow some releases)
var touch_prev: Dictionary = {} # touch index -> position before its latest drag

## The smallest meadow (radius, px) rooms are laid out on.
const MIN_MEADOW: float = 90
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS;texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	clip = Control.new();clip.name = "Clip";clip.clip_contents = true;clip.mouse_filter = Control.MOUSE_FILTER_IGNORE;add_child(clip)
	world = Control.new();world.name = "World";world.mouse_filter = Control.MOUSE_FILTER_IGNORE;world.draw.connect(_draw_world);clip.add_child(world)
	stairs = ArenaCard.new();stairs.name = "Stairs";stairs.card_type = "stairs";stairs.title = "다음 층";stairs.visible = false
	ArenaUI.bind(stairs, func():if build_t < 0:stairs_pressed.emit());world.add_child(stairs)
	fx = Control.new();fx.name = "Fx";fx.mouse_filter = Control.MOUSE_FILTER_IGNORE;fx.draw.connect(_draw_fx);world.add_child(fx)
	hud = Control.new();hud.name = "Hud";hud.mouse_filter = Control.MOUSE_FILTER_IGNORE;hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);hud.draw.connect(_draw_hud);add_child(hud)
	reward_button = ConquestRewardButton.new();reward_button.custom_minimum_size = Vector2(0, 38);reward_button.text = "층 정복 보상"
	ArenaUI.bind(reward_button, func():reward_pressed.emit(floor_index));add_child(reward_button)
	reward_button.custom_minimum_size.y = 38 # fits inside the floor's panel (bind asks for 48)
	var rng := RandomNumberGenerator.new();rng.seed = 7
	for i in range(10):clouds.append([Vector2(rng.randf(), rng.randf()), rng.randf_range(.6, 1.3), rng.randf_range(4, 11)])
	resized.connect(_place)

func add_room(id: String, card: ArenaCard) -> void:
	room_cards[id] = card;world.add_child(card);card.visible = false;world.move_child(fx, -1)

## Show one floor. Layout is seeded by run and floor so it never shuffles between visits.
func show_floor(depth: int, ids: Array, run: String) -> void:
	if depth == floor_index and run == run_id:return
	shown_depth = depth;run_id = run;zoom = 1;show_floor_ids(ids);cam = rest_cam()
func show_floor_ids(ids: Array) -> void:
	floor_index = shown_depth;floor_ids = ids;layout_rects.clear();edges.clear();layout_size = view().size
	var v: Rect2 = view()
	if v.size.x < 60 or v.size.y < 60:
		# Not laid out yet: the first real size lays the floor out.
		layout_size = Vector2.ZERO
		for id in room_cards:room_cards[id].visible = false
		return
	var rng := RandomNumberGenerator.new();rng.seed = hash("%s:%d" % [run_id, shown_depth])
	# The whole island fits the resting view, cliff included.
	isle_scale = minf(v.size.x * .96 / ISLAND.get_width(), v.size.y * .94 / ISLAND.get_height())
	# A view too small to hold the rooms (a screen still settling its size) waits for a real size:
	# a floor laid out cramped there would keep its piled-up rooms.
	if meadow_radius() < MIN_MEADOW:
		layout_size = Vector2.ZERO
		for id in room_cards:room_cards[id].visible = false
		return
	# Rooms fill the meadow. Bigger rooms go first; each takes the best of a few random spots
	# (furthest from the others), and the set shrinks a little until everything fits.
	var keys: Array = ids.duplicate();keys.append("stairs")
	keys.sort_custom(func(a, b):return _big(a) and not _big(b))
	var rx: float = meadow_radius();var ry: float = rx * MEADOW_R.y / MEADOW_R.x;var scale: float = 1.0
	# A room's dais and its name ribbon never touch another room's (the last try keeps the roomiest
	# spot it found rather than giving up).
	const TRIES := 14
	var names: Dictionary = {}
	for key in keys:names[key] = _name_width(key)
	for attempt in range(TRIES):
		layout_rects.clear();var ok: bool = true;var last: bool = attempt == TRIES - 1;var feet: Dictionary = {}
		for key in keys:
			var big: bool = _big(key)
			# Round daises: square cards, boss rooms larger.
			var size := Vector2.ONE * rx * scale * (.42 if big or key == "stairs" else rng.randf_range(.31, .34))
			size = size.max(Vector2.ONE * (46.0 if attempt < TRIES - 4 else 42.0))
			var best := Rect2();var best_gap: float = -INF
			# The spacing wanted eases off as the set shrinks; only touching is never allowed.
			var want: float = rx * .07 * (1.0 - float(attempt) / (TRIES - 1))
			for k in range(160):
				var at := Vector2(rng.randf_range(-1, 1) * rx, rng.randf_range(-1, 1) * ry)
				var rect := Rect2(at - size * .5, size)
				if not _fits(rect):continue
				var gap: float = INF;var mine: Array = _footprint(rect, names[key])
				for other in layout_rects:
					gap = minf(gap, layout_rects[other].get_center().distance_to(at) - (layout_rects[other].size.x + size.x) * .5)
					var theirs: Array = feet[other]
					if mine[1].intersects(theirs[0]) or mine[1].intersects(theirs[1]) or mine[0].intersects(theirs[1]):gap = minf(gap, -1)
					if gap < want and not last:break
				if gap < want and not last:continue
				if gap > best_gap:best_gap = gap;best = rect
			# (No spot inside the wall at all on the last try: the centre, so every room still shows.)
			if best_gap == -INF and last:best = Rect2(-size * .5, size);best_gap = 0
			if best_gap == -INF or best_gap < want and not last:ok = false;break
			layout_rects[key] = best;feet[key] = _footprint(best, names[key])
		if ok:break
		scale *= .93
	# Paths: a spanning tree over the rooms plus one extra loop, each bowed a little. The stairs
	# hang off their nearest room, so the rooms stay connected while the stairs are closed.
	var rooms: Array = keys.filter(func(k):return k != "stairs")
	var inside: Array = [rooms[0]];var rest: Array = rooms.slice(1)
	while not rest.is_empty():
		var pair: Array = [];var gap: float = INF
		for a in inside:
			for b in rest:
				var d: float = layout_rects[a].get_center().distance_to(layout_rects[b].get_center())
				if d < gap:gap = d;pair = [a, b]
		edges.append([pair[0], pair[1], rng.randf_range(-.18, .18)]);inside.append(pair[1]);rest.erase(pair[1])
	var near: String = rooms[0]
	for id in rooms:
		if layout_rects[id].get_center().distance_to(layout_rects["stairs"].get_center()) < layout_rects[near].get_center().distance_to(layout_rects["stairs"].get_center()):near = id
	edges.append([near, "stairs", rng.randf_range(-.18, .18)])
	var a: String = ids[rng.randi_range(0, ids.size() - 1)];var b: String = ids[rng.randi_range(0, ids.size() - 1)]
	# The loop is left out when it would run under another room.
	var clear: bool = a != b and not edges.any(func(e):return a in e and b in e)
	for id in layout_rects:
		if clear and id != a and id != b:
			var p: Vector2 = layout_rects[a].get_center();var q: Vector2 = layout_rects[b].get_center();var c: Vector2 = layout_rects[id].get_center()
			clear = c.distance_to(Geometry2D.get_closest_point_to_segment(c, p, q)) > layout_rects[id].size.x * .5 + 14
	if clear:edges.append([a, b, rng.randf_range(-.18, .18)])
	for id in room_cards:room_cards[id].visible = layout_rects.has(id)
	# A new layout mid-build or mid-opening leaves no room half drawn.
	if build_t < 0 and not pending:_reset_cards()
	_place();world.queue_redraw()
## Every room of the floor and the stairs fully shown (after a build or a stair opening, whichever
## rooms the layout held when it began).
func _reset_cards() -> void:
	for id in floor_ids:
		var card: Control = room_cards.get(id)
		if card != null:card.modulate.a = 1;card.scale = Vector2.ONE
	if unlock_t < 0:stairs.modulate.a = 1;stairs.scale = Vector2.ONE
## What a room covers on the map (as ArenaCard draws it): its dais and, 3px wider all round, the
## name ribbon under it (name_w: the name's width; 0 for none).
func _footprint(rect: Rect2, name_w: float) -> Array:
	var at := Vector2(rect.get_center().x, rect.position.y + rect.size.y * .46);var r: float = minf(rect.size.x, rect.size.y * .92) * .46
	var w: float = minf(rect.size.x * 1.7, name_w + 16) if name_w > 0 else 0.0
	return [Rect2(at - Vector2(r, r), Vector2(r, r) * 2), Rect2(Vector2(at.x - w * .5, at.y + r * .86 - 8), Vector2(w, 16)).grow(3 if w > 0 else 0)]
## The width of a room's name ribbon text, with room for a longer name than "미탐험" (a room
## shows its kind once explored). Sized for the larger of the two ribbon fonts.
func _name_width(key: String) -> float:
	var card: ArenaCard = stairs if key == "stairs" else room_cards.get(key)
	if card == null:return 0.0
	var font: Font = card.get_theme_default_font()
	return maxf(font.get_string_size(ArenaUI.plain(card.title), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x, font.get_string_size("길드원 모집", HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x)
func _big(key: String) -> bool:return room_cards.has(key) and room_cards[key].kind in ["boss", "miniboss"]
## Inside the meadow ellipse, clear of the wall.
func _fits(rect: Rect2) -> bool:
	var c: Vector2 = rect.get_center();var half: float = rect.size.x * .5
	var rx: float = meadow_radius() * .93;var ry: float = rx * MEADOW_R.y / MEADOW_R.x
	return pow((absf(c.x) + half) / rx, 2) + pow((absf(c.y) + half) / ry, 2) <= 1

## The stairs open as a cutscene: the tower rumbles and the camera drifts to the stairs, the stair
## room bursts open under a gold pillar, its road draws in, and "N층 개방" (or "챕터 N 개방") is
## stamped over the map. A tap skips it.
func play_unlock(heading: String, kicker: String, detail: String = "") -> void:
	if not layout_rects.has("stairs"):set_stairs(true);return
	unlock_title = heading;unlock_kicker = kicker;unlock_detail = detail;unlock_t = 0;unlock_from = cam
	stairs_open = true;stairs_age = 0;stairs.visible = true;stairs.modulate.a = 0
	for card in _cards():card.mouse_filter = Control.MOUSE_FILTER_IGNORE
func unlocking() -> bool:return unlock_t >= 0
func _finish_unlock() -> void:
	unlock_t = -1;_reset_cards()
	for card in _cards():card.mouse_filter = Control.MOUSE_FILTER_PASS
func _animate_unlock() -> void:
	var t: float = unlock_t
	# Rumble builds until the stairs burst open at .9 s, then settles.
	shake = maxf(shake, Motion.phase(t, 0, .9) * .9 if t < .9 else 1.2 * (1 - Motion.phase(t, .9, .5)))
	var target: Vector2 = unlock_from.lerp(layout_rects["stairs"].get_center(), .4)
	cam = unlock_from.lerp(target, Motion.out_quint(Motion.phase(t, 0, 1.1)))
	var k: float = Motion.phase(t, .9, POP)
	stairs.pivot_offset = stairs.size * .5;stairs.scale = Vector2.ONE * lerpf(.3, 1, Motion.emphasis(k));stairs.modulate.a = Motion.out_quint(k * 1.6)

func set_stairs(open: bool) -> void:
	if open and not stairs_open:stairs_age = 0
	stairs_open = open;stairs.visible = open and layout_rects.has("stairs");world.queue_redraw()

## Called whenever the map is shown: a floor seen for the first time builds itself.
func play_unfold() -> void:
	var key: String = "%s:%d" % [run_id, floor_index]
	if built.has(key) or floor_index < 0:return
	built[key] = true
	# Hidden at once: the map may be drawn this frame before _process runs.
	if TowerCinematic.auto_play():pending = true;world.modulate.a = 0
func building() -> bool:return build_t >= 0 or pending
## Set by a skipping tap until its finger lifts.
var skip_held: bool = false
func _hold_after_skip() -> void:
	skip_held = true
	for card in _cards():card.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _start_build() -> void:
	pending = false;appear.clear();path_start.clear()
	var order: Array = layout_rects.keys().filter(func(k):return k != "stairs" and not _big(k))
	order.sort_custom(func(a, b):return room_cards[a].subtitle.to_int() < room_cards[b].subtitle.to_int())
	var t: float = TOWER_IN
	for id in order:appear[id] = t;t += ROOM_GAP
	for id in layout_rects:
		if _big(id):t += BOSS_GAP - ROOM_GAP;appear[id] = t;t += BOSS_GAP
	t += .15
	for i in range(edges.size()):
		if not "stairs" in edges[i]:path_start.append(t);t += PATH_GAP
		else:path_start.append(-1.0)
	t += PATH_DRAW
	if stairs_open:
		appear["stairs"] = t;t += .5
		for i in range(edges.size()):
			if "stairs" in edges[i]:path_start[i] = appear["stairs"] - .1
	build_end = t + ZOOM_IN;zoom_from = fit_zoom();build_t = 0;cam = rest_cam();zoom = zoom_from
	for card in _cards():card.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _finish_build() -> void:
	build_t = -1;zoom = 1;cam = rest_cam()
	for card in _cards():card.mouse_filter = Control.MOUSE_FILTER_PASS
	_reset_cards();_place()
## The floor's room cards and the stairs (laid out or not).
func _cards() -> Array:
	var out: Array = [stairs]
	for id in floor_ids:
		if room_cards.has(id):out.append(room_cards[id])
	return out

func _process(dt: float) -> void:
	if not is_visible_in_tree():return
	age += dt;stairs_age += dt;shake = maxf(0, shake - dt * 3)
	if pending and not layout_rects.is_empty() and not (hold.is_valid() and hold.call()) and not get_tree().root.get_children().any(func(n):return n is LoadingScreen):_start_build()
	if build_t >= 0:
		build_t += dt
		if build_t >= build_end:_finish_build()
		else:_animate_build()
	if unlock_t >= 0:
		unlock_t += dt
		if unlock_t >= UNLOCK:_finish_unlock()
		else:_animate_unlock()
	# A floor waiting for its build (behind a chapter cutscene or the loading cover) shows only sky,
	# so the finished map never flashes up before the build plays.
	world.modulate.a = 0.0 if pending else 1.0 if build_t < 0 else Motion.out_expo(Motion.phase(build_t, 0, TOWER_IN))
	_place();queue_redraw();world.queue_redraw();fx.queue_redraw();hud.queue_redraw()

func _animate_build() -> void:
	var t: float = build_t
	for id in layout_rects:
		var card: Control = stairs if id == "stairs" else room_cards.get(id)
		if card == null:continue
		var k: float = Motion.phase(t, appear.get(id, INF), POP)
		card.pivot_offset = card.size * .5;card.scale = Vector2.ONE * lerpf(.35, 1, Motion.emphasis(k));card.modulate.a = Motion.out_quint(k * 1.6)
	# Close in once everything stands.
	var z: float = Motion.phase(t, build_end - ZOOM_IN, ZOOM_IN);z = z * z * (3 - 2 * z)
	var tower_in: float = Motion.out_expo(Motion.phase(t, 0, TOWER_IN))
	zoom = lerpf(zoom_from * (.86 + .14 * tower_in), 1, z)

## The resting view in screen space: everything under the header.
func view() -> Rect2:
	return Rect2(Vector2(0, HEADER), size - Vector2(0, HEADER))
func meadow_radius() -> float:return MEADOW_R.x * isle_scale
## The island's image rect in world units (the meadow's centre is the world origin).
func island_rect() -> Rect2:return Rect2(-MEADOW_C * isle_scale, ISLAND.get_size() * isle_scale)
## Resting camera: the whole island, cliff included, centred in the view.
func rest_cam() -> Vector2:return island_rect().get_center()
## Zoom that shows the whole tower.
func fit_zoom() -> float:
	return .86

func _place() -> void:
	if size.x < 2 or size.y < 2:return
	# A very different view size (rotation, first real size) gets a fresh layout.
	if floor_index >= 0 and (absf(size.x - layout_size.x) > layout_size.x * .1 + 2 or absf(view().size.y - layout_size.y) > layout_size.y * .1 + 2):
		show_floor_ids(floor_ids)
		if layout_rects.is_empty():return
	if build_t < 0:_clamp_camera()
	var jolt := Vector2(sin(age * 61), cos(age * 47)) * 5 * shake
	var page: Rect2 = get_global_rect();var screen: Vector2 = get_viewport_rect().size
	clip.position = Vector2(-page.position.x, 0);clip.size = Vector2(screen.x, maxf(size.y, screen.y - page.position.y))
	world.position = view().get_center() - cam * zoom + jolt - clip.position;world.scale = Vector2.ONE * zoom
	for id in layout_rects:
		var card: Control = stairs if id == "stairs" else room_cards.get(id)
		if card == null:continue
		var rect: Rect2 = layout_rects[id]
		card.position = rect.position;card.size = rect.size;card.custom_minimum_size = Vector2.ZERO
	stairs.visible = stairs_open and layout_rects.has("stairs")
	var w: float = minf(150, size.x * .36)
	# Centred in the floor's panel, its lip and outline included.
	reward_button.position = Vector2(size.x - 20 - w, 6 + roundf((HEADER - 10 - 38 - ArenaUI.LIP) * .5));reward_button.size = Vector2(w, 38)
	reward_button.modulate.a = _hud_alpha()
func _clamp_camera() -> void:
	zoom = clampf(zoom, fit_zoom(), MAX_ZOOM)
	var half: Vector2 = view().size * .5 / zoom;var reach: Vector2 = island_rect().size * .5 + Vector2(20, 20);var home: Vector2 = rest_cam()
	var room: Vector2 = (reach - half).max(Vector2.ZERO)
	cam = Vector2(clampf(cam.x, home.x - room.x, home.x + room.x), clampf(cam.y, home.y - room.y, home.y + room.y))
func _hud_alpha() -> float:
	if build_t < 0:return 0.0 if pending else 1.0
	return Motion.phase(build_t, build_end - ZOOM_IN * .6, ZOOM_IN * .6)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:touches[event.index] = event.position
		else:touches.erase(event.index);touch_prev.erase(event.index)
	elif event is InputEventScreenDrag:
		touch_prev[event.index] = touches.get(event.index, event.position);touches[event.index] = event.position

# Camera input. Room cards pass their drags up here (ArenaUI.bind cancels the tap once a drag
# goes past 18 px), so the map pans from anywhere.
func _gui_input(event: InputEvent) -> void:
	# A tap skips the floor build or the stair opening to its end; the rooms take taps again once
	# that finger is lifted (so the skipping tap never opens a room).
	if unlock_t >= 0 or build_t >= 0 or pending or skip_held:
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
			if build_t >= 0:_finish_build();_hold_after_skip()
			elif unlock_t >= 0:_finish_unlock();shake = 0;_hold_after_skip()
		if (event is InputEventMouseButton or event is InputEventScreenTouch) and not event.pressed and skip_held:
			skip_held = false
			for card in _cards():card.mouse_filter = Control.MOUSE_FILTER_PASS
		if event is InputEventMouseButton or event is InputEventScreenTouch:accept_event()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom_at(event.position, 1.12 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / 1.12);accept_event()
	elif event is InputEventMouseMotion and event.device != -1 and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag(event.relative)
	elif event is InputEventScreenDrag:
		# Touch positions are screen-space (from _input); gestures work in map space.
		var offset: Vector2 = get_global_transform_with_canvas().origin
		if touches.size() >= 2:
			var other: Vector2 = touches[touches.keys().filter(func(i):return i != event.index)[0]] - offset
			var was: Vector2 = touch_prev.get(event.index, touches[event.index]) - offset;var now: Vector2 = touches[event.index] - offset
			var before: float = was.distance_to(other);var after: float = now.distance_to(other)
			if before > 1:_zoom_at((now + other) * .5, after / before)
			cam -= ((now + other) * .5 - (was + other) * .5) / zoom;_clamp_camera();_place()
		else:_drag(event.relative)
func _drag(relative: Vector2) -> void:
	# A new gesture starts after a pause; it pans once it has moved 10 px.
	if Time.get_ticks_msec() - drag_time > 250:drag_sum = 0
	drag_time = Time.get_ticks_msec();drag_sum += relative.length()
	if drag_sum > 10:cam -= relative / zoom;_clamp_camera();_place()
func _zoom_at(point: Vector2, factor: float) -> void:
	var anchor: Vector2 = cam + (point - view().get_center()) / zoom
	zoom = clampf(zoom * factor, fit_zoom(), MAX_ZOOM)
	cam = anchor - (point - view().get_center()) / zoom;_clamp_camera();_place()

# Sky (screen space): the painted sky with its mountains, the sun's light rays swaying from the upper
# right, far clouds, the small islets bobbing around the tower, and near clouds, all drifting and
# following the camera a little.
func _draw() -> void:
	if not is_instance_valid(backdrop):draw_sky(self)
## The sky drawn behind the whole screen (the header and wallet too); the map itself draws none then.
var backdrop: Control
class Backdrop extends Control:
	var map: DungeonMap
	func _ready() -> void:mouse_filter = Control.MOUSE_FILTER_IGNORE;texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	func _process(_dt: float) -> void:
		visible = is_instance_valid(map) and map.is_visible_in_tree()
		if visible:queue_redraw()
	func _draw() -> void:map.draw_sky(self)
func make_backdrop() -> Control:
	backdrop = Backdrop.new();backdrop.map = self;return backdrop
func draw_sky(c: Control) -> void:
	var area: Vector2 = c.size;var cover: float = maxf(area.x / SKY.get_width(), area.y / SKY.get_height()) * 1.04
	var sky_size: Vector2 = SKY.get_size() * cover;var drift: Vector2 = -cam * zoom * .04
	c.draw_texture_rect(SKY, Rect2((area - sky_size) * .5 + drift + Vector2(0, sin(age * .2) * 4), sky_size), false)
	# Sunlight: a breathing glow in the upper right and soft rays fanning down across the sky.
	var sun := Vector2(area.x * .96, -area.y * .02);var breath: float = .5 + .5 * sin(age * .7)
	VfxArt.glow(c, sun, area.x * (.6 + .05 * breath), Color("fff6d8"), .28 + .08 * breath)
	for i in range(5):
		var a: float = PI * (.62 + i * .085) + sin(age * .23 + i * 1.7) * .035;var spread: float = .03 + .012 * (i % 2)
		var reach: float = area.length() * 1.1;var glow: float = (.05 + .035 * sin(age * .5 + i * 2.1)) * (1.2 if i % 2 == 0 else .8)
		c.draw_polygon(PackedVector2Array([sun, sun + Vector2.from_angle(a - spread) * reach, sun + Vector2.from_angle(a + spread) * reach]), PackedColorArray([Color(1, .98, .88, glow * 2.2), Color(1, .98, .9, 0), Color(1, .98, .9, 0)]))
	for layer in [0, 1]:
		if layer == 1:_draw_islets(c)
		var shift: Vector2 = -cam * zoom * (.12 if layer == 0 else .3)
		for i in range(clouds.size()):
			if i % 2 != layer:continue
			var cloud: Array = clouds[i];var span := area + Vector2(320, 240)
			# Far clouds drift across the mountains; near ones gather low, under and around the island.
			var y: float = area.y * (.3 + cloud[0].y * .3 if layer == 0 else .55 + cloud[0].y * .5) + shift.y
			var at := Vector2(fposmod(cloud[0].x * span.x + age * cloud[2] * (.6 if layer == 0 else 1.0) + shift.x, span.x) - 160, y)
			TowerArt.cloud(c, at, minf(area.x, area.y) * .1 * cloud[1] * (.7 if layer == 0 else 1.15), i * 31 + 7, .5 if layer == 0 else .95)
	# Behind the title and wallet the sky deepens to night blue, so their text stays easy to read.
	if c != self:
		var top: float = get_global_rect().position.y - c.get_global_rect().position.y + HEADER * .6
		var deep := Color("1b2a52")
		c.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(area.x, 0), Vector2(area.x, top), Vector2(0, top)]), PackedColorArray([Color(deep, .96), Color(deep, .96), Color(deep, 0), Color(deep, 0)]))
## Small islets floating around the tower: each rises and sinks slowly on its own long breath, and
## they follow the camera on a far parallax.
func _draw_islets(c: Control) -> void:
	var area: Vector2 = c.size;var shift: Vector2 = -cam * zoom * .18;var base: float = clampf(minf(area.x, area.y) * .19, 56, 120)
	for i in range(4):
		var home := Vector2([.13, .1, .9, .92][i] * area.x, [.33, .86, .93, .55][i] * area.y)
		var tex: Texture2D = ISLETS[i % 2];var w: float = base * [1.0, 1.0, .78, .62][i];var h: float = w * tex.get_height() / tex.get_width()
		var period: float = [6.4, 7.6, 5.8, 8.2][i];var k: float = sin(age * TAU / period + i * 1.9)
		var at: Vector2 = home + shift + Vector2(sin(age * TAU / (period * 3.1) + i) * 3, k * w * .05)
		c.draw_texture_rect(tex, Rect2(at - Vector2(w, h) * .5, Vector2(w, h)), false, Color(1, 1, 1, .95 if i < 3 else .8))

# The floor's island, in world units around its meadow's centre: the painted island, light motes over
# the grass, and the paths between the rooms.
## World and Fx are zero-size Controls drawing around their origin; the engine would cull all of
## their drawing once that origin leaves the screen (zoomed in and panned), so after each Control
## draw notification their visibility rect is widened to the whole island and beyond.
const CULL_RECT := Rect2(-4000, -4000, 8000, 8000)
func _draw_world() -> void:
	RenderingServer.canvas_item_set_custom_rect(world.get_canvas_item(), true, CULL_RECT)
	var isle: Rect2 = island_rect();var rx: float = meadow_radius()
	VfxArt.glow(world, Vector2(isle.size.x * .04, isle.end.y - isle.size.y * .08), isle.size.x * .62, Color(.04, .16, .38), .35)
	world.draw_texture_rect(ISLAND, isle, false)
	TowerArt.spirits(world, Rect2(-rx * .8, -rx * .7, rx * 1.6, rx * 1.4), age, 12, clampf(rx / 200, .6, 1.2))
	# Paved roads between the rooms (under the cards), drawn in as the floor builds.
	for i in range(edges.size()):
		var e: Array = edges[i]
		if not layout_rects.has(e[0]) or not layout_rects.has(e[1]) or "stairs" in e and not stairs_open:continue
		var amount: float = 1.0 if build_t < 0 else Motion.out_quint(Motion.phase(build_t, path_start[i], PATH_DRAW)) if i < path_start.size() and path_start[i] >= 0 else 0.0
		if unlock_t >= 0 and "stairs" in e:amount = Motion.out_quint(Motion.phase(unlock_t, 1.0, PATH_DRAW))
		if amount > 0:_path(_curve(e), amount)
	if stairs_open and layout_rects.has("stairs") and (build_t < 0 or build_t >= appear.get("stairs", INF)) and (unlock_t < 0 or unlock_t >= .9):
		var at: Vector2 = layout_rects["stairs"].get_center()
		VfxArt.glow(world, at, rx * .5 + 8 * sin(age * 3), Color("ffd27a"), .3 + .1 * sin(age * 3))
func _curve(e: Array) -> PackedVector2Array:
	var p: Vector2 = layout_rects[e[0]].get_center();var q: Vector2 = layout_rects[e[1]].get_center()
	var bend: Vector2 = (p + q) * .5 + (q - p).orthogonal() * float(e[2]);var out := PackedVector2Array()
	for k in range(25):
		var s: float = k / 24.0;out.append(p.lerp(bend, s).lerp(bend.lerp(q, s), s))
	return out
func _path(curve: PackedVector2Array, amount: float) -> void:
	var count: int = maxi(2, int(ceil(amount * (curve.size() - 1))) + 1);var part: PackedVector2Array = curve.slice(0, count)
	part[part.size() - 1] = curve[count - 2].lerp(curve[count - 1], fmod(amount * (curve.size() - 1), 1.0) if amount < 1 else 1.0)
	# The cutscenes' sandy path: a soft shadow, a darker verge and a pale worn middle.
	var k_w: float = clampf(meadow_radius() / 220, .55, 1.2)
	world.draw_polyline(part, Color(0, .12, 0, .16), 20 * k_w, true)
	world.draw_polyline(part, Color("d9c79c"), 16 * k_w, true)
	world.draw_polyline(part, Color("f1e6c4"), 11 * k_w, true)
	for k in range(1, part.size() - 1, 2):world.draw_line(part[k], part[k].lerp(part[k + 1], .55), Color(1, .98, .9, .5), 2 * k_w, true)
	if amount < 1:
		VfxArt.glow(world, part[part.size() - 1], 26, Color("fff1c4"), .9);world.draw_circle(part[part.size() - 1], 4, Color("fffbe8"))

# Build bursts over the rooms: a ring and dust as each room lands; boss rooms add a light pillar,
# a turning rune circle and a jolt.
func _draw_fx() -> void:
	RenderingServer.canvas_item_set_custom_rect(fx.get_canvas_item(), true, CULL_RECT)
	if unlock_t >= 0 and layout_rects.has("stairs"):
		# The stair room: a gold pillar gathers, then a burst of rings and dust as it opens.
		var rect: Rect2 = layout_rects["stairs"];var at: Vector2 = rect.get_center();var t: float = unlock_t;var col := Color("ffd27a")
		var gather: float = Motion.phase(t, .3, .6);var fade: float = 1 - Motion.phase(t, 1.4, .7)
		if t < 2.1:
			fx.draw_rect(Rect2(at.x - rect.size.x * .32 * gather, at.y - 900, rect.size.x * .64 * gather, 900), Color(col, .3 * fade))
			fx.draw_rect(Rect2(at.x - rect.size.x * .09 * gather, at.y - 900, rect.size.x * .18 * gather, 900), Color(1, .98, .9, .6 * fade))
			VfxArt.glow(fx, at, rect.size.x * (.4 + gather), col, .5 * gather * fade)
		var k: float = Motion.phase(t, .9, .9)
		if k > 0 and k < 1:
			for ring in [.55, .9, 1.3]:fx.draw_arc(at, rect.size.x * (.3 + ring * Motion.out_expo(k)), 0, TAU, 48, Color(col, .8 * (1 - k)), 3 * (1 - k) + 1, true)
			for n in range(10):
				var d: Vector2 = Vector2.from_angle(n * TAU / 10 + .4);fx.draw_circle(at + d * rect.size.x * (.4 + .6 * Motion.out_expo(k)), 5 * (1 - k) + 1, Color(Color("e9dcc0"), .8 * (1 - k)))
		return
	if build_t < 0:return
	for id in appear:
		if not layout_rects.has(id):continue
		var rect: Rect2 = layout_rects[id];var at: Vector2 = rect.get_center();var k: float = build_t - appear[id]
		var boss: bool = _big(id);var col: Color = Color("ff6a4d") if boss and room_cards[id].kind == "boss" else Color("ffae4a") if boss else Color("ffd27a") if id == "stairs" else Color("bfeaff")
		if boss:
			if k > -.35 and k < 1.1:
				var p: float = clampf((k + .35) / .35, 0, 1);var fade: float = 1 - Motion.phase(k, .5, .6)
				fx.draw_rect(Rect2(at.x - rect.size.x * .3 * p, at.y - 900, rect.size.x * .6 * p, 900), Color(col, .28 * fade))
				fx.draw_rect(Rect2(at.x - rect.size.x * .08 * p, at.y - 900, rect.size.x * .16 * p, 900), Color(1, .97, .9, .55 * fade))
				var ring: float = rect.size.length() * .62;var spin: float = k * 2.4
				fx.draw_arc(at, ring, spin, spin + TAU, 48, Color(col, .7 * fade), 2.5, true)
				fx.draw_arc(at, ring * .82, -spin, -spin + TAU, 48, Color(col, .45 * fade), 1.5, true)
				for n in range(8):
					var d: Vector2 = Vector2.from_angle(spin + n * TAU / 8);fx.draw_line(at + d * ring * .82, at + d * ring, Color(col, .6 * fade), 2)
			if k >= 0 and k < .05:shake = 1
		if k < 0 or k > .9:continue
		var grow: float = Motion.out_expo(k / .9);var fade: float = 1 - k / .9
		fx.draw_arc(at, rect.size.length() * (.3 + .55 * grow), 0, TAU, 48, Color(col, .8 * fade), 3 * fade + 1, true)
		if boss:fx.draw_arc(at, rect.size.length() * (.25 + .9 * grow), 0, TAU, 48, Color(col, .5 * fade), 2, true)
		VfxArt.glow(fx, at, rect.size.length() * .55, col, .5 * fade)
		for n in range(8):
			var d: Vector2 = Vector2.from_angle(n * TAU / 8 + appear[id]);fx.draw_circle(at + d * rect.size.length() * (.35 + .4 * grow), 4 * fade + 1, Color(Color("e9dcc0"), .7 * fade))

# Header over the sky: a dark band with the floor, its chapter and the unlock progress.
func _draw_hud() -> void:
	var alpha: float = _hud_alpha()
	# Birds crossing high above the tower now and then, with their small shadows.
	for i in range(4):
		var k: float = fposmod(age * .035 + i * .37, 1.6) - .3
		if k < -.1 or k > 1.1:continue
		var at := Vector2(k * (size.x + 80) - 40, size.y * (.3 + i * .2) - k * size.y * .12);var flap: float = sin(age * 7 + i * 2)
		TowerArt.bird(hud, at + Vector2(14, 22), 7, flap, Color(.05, .12, .25, .15));TowerArt.bird(hud, at, 7, flap)
	# The floor's panel: its name and progress, with the reward button at its right end.
	if alpha > 0:
		var panel: StyleBoxFlat = ArenaUI.box(Color(.1, .14, .3, .82 * alpha), Color(.55, .65, .9, .35 * alpha));panel.set_corner_radius_all(14);panel.set_border_width_all(1)
		hud.draw_style_box(panel, Rect2(8, 6, size.x - 16, HEADER - 10))
	var font: Font = ArenaUI.heading_font();var text_w: float = size.x - 48 - minf(150, size.x * .36)
	hud.draw_string(font, Vector2(22, 36), title, HORIZONTAL_ALIGNMENT_LEFT, text_w, 21, Color(Color("ffd84d"), alpha))
	hud.draw_string(get_theme_default_font(), Vector2(22, 56), progress, HORIZONTAL_ALIGNMENT_LEFT, text_w, 12, Color(Color("eef2fb"), alpha))
	if unlock_t >= 1.0:_draw_unlock_banner(unlock_t - 1.0)
## "N층 개방" stamped across the map: a dark band slides in, the English kicker, the title rising
## letter by letter over a gold rule, then the band slides away.
func _draw_unlock_banner(t: float) -> void:
	var a: float = Motion.out_quint(Motion.phase(t, 0, .3)) * (1 - Motion.phase(t, UNLOCK - 1.0 - .45, .45))
	# The band sits on the half of the screen away from the stairs, so the opening stays in view.
	var stairs_y: float = world.position.y + clip.position.y + layout_rects.get("stairs", Rect2()).get_center().y * zoom
	var mid: Vector2 = view().get_center() + Vector2(0, view().size.y * (.24 if stairs_y < view().get_center().y else -.2));var band := Rect2(0, mid.y - 62, size.x, 124)
	TypeArt.panels(hud, band, Motion.phase(t, 0, UNLOCK - 1.0), false, [TypeArt.NAVY, TypeArt.INDIGO, Color(.03, .035, .08, .9)], .7)
	var gold := Color("f0d490");var font: Font = ArenaUI.heading_font();var title_size: int = 34 if size.x < 600 else 44
	hud.draw_string(ArenaUI.numbers_font(), Vector2(0, mid.y - 28), unlock_kicker, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(gold, .9 * a * Motion.out_expo(Motion.phase(t, .1, Motion.ENTER))))
	var width: float = font.get_string_size(unlock_title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	TypeArt.letters(hud, font, unlock_title, Vector2(mid.x - width * .5, mid.y + 16), title_size, Color("fff2cf", a), t - .15, 20, Color(.02, .03, .08, .6 * a))
	TypeArt.rule(hud, Vector2(mid.x, mid.y + 30), width * .5 + 30, Motion.phase(t, .35, Motion.ENTER), Color(gold, .7 * a), 2)
	if not unlock_detail.is_empty():hud.draw_string(get_theme_default_font(), Vector2(0, mid.y + 52), unlock_detail, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color("c4cdbb", a * Motion.phase(t, .5, .4)))
