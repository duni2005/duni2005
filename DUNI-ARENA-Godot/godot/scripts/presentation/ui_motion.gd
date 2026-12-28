class_name UiMotion
extends RefCounted
## Game-feel motion for menus: pages fade in while their rows and cards open in order, buttons
## press in and bounce back, dialogs scale in over a dimmed backdrop, the main call to action
## catches a passing light. Timings and curves come from Motion. Visual only: modulate and scale
## around the pivot are animated, layout and hit areas never move. Off in headless runs.
static var enabled: bool = DisplayServer.get_name() != "headless"

static func _tween(c: Control) -> Tween:
	_stop(c)
	var t: Tween = c.create_tween();c.set_meta("motion_tween", t);return t
## Stops the item's running motion, landing it on that motion's end state.
static func _stop(c: Control) -> void:
	if c.has_meta("motion_tween"):
		var old = c.get_meta("motion_tween")
		if old is Tween and old.is_valid():
			old.kill()
			# A card flip cut short (scrolling or touching the row mid-deal) lands on its end state
			# instead of freezing half turned or dimmed.
			if c.has_meta("motion_flip"):
				c.scale = Vector2.ONE;c.modulate.a = float(c.get_meta("motion_alpha", 1.0))
				c.remove_meta("motion_flip");c.remove_meta("motion_alpha")
			# A grow-in cut short (scrolling the list as it opens) lands at full size, never stuck
			# small or overshot.
			if c.has_meta("motion_grow"):c.scale = Vector2.ONE;c.remove_meta("motion_grow")
			# So does an entrance cut short (a tap on a card still sliding in): back in its place
			# and fully shown, never left shifted or faded.
			if c.has_meta("motion_home"):_settle(c)
			if c.has_meta("motion_alpha"):
				c.modulate.a = float(c.get_meta("motion_alpha"));c.remove_meta("motion_alpha")

## Fade + scale-in with a soft overshoot for one control; keeps whatever alpha it was meant to have.
static func pop(c: Control, delay: float = 0, from_scale: float = .92, time: float = Motion.ENTER) -> void:
	if not enabled or not is_instance_valid(c) or not c.is_inside_tree():return
	var alpha: float = float(c.get_meta("motion_alpha", c.modulate.a));c.set_meta("motion_alpha", alpha)
	var t: Tween = _tween(c).set_parallel(true)
	c.pivot_offset = c.size * .5;c.modulate.a = 0;c.scale = Vector2.ONE * from_scale;c.set_meta("motion_grow", true)
	Motion.enter_curve(t.tween_property(c, "modulate:a", alpha, time * .7).set_delay(delay))
	Motion.emphasize(t, c, ^"scale", Vector2.ONE * from_scale, Vector2.ONE, time, delay)
	t.chain().tween_callback(func():c.remove_meta("motion_alpha");c.remove_meta("motion_grow"))

## Fade only (no scale), for rows whose position must stay pixel-stable.
static func fade(c: Control, delay: float = 0, time: float = Motion.ENTER * .75) -> void:
	if not enabled or not is_instance_valid(c) or not c.is_inside_tree():return
	var alpha: float = float(c.get_meta("motion_alpha", c.modulate.a));c.set_meta("motion_alpha", alpha);c.modulate.a = 0
	var t: Tween = _tween(c);Motion.enter_curve(t.tween_property(c, "modulate:a", alpha, time).set_delay(delay))
	t.tween_callback(func():c.remove_meta("motion_alpha"))

## Page entrance: rows of the main column fade in, then the on-screen cards open one by one.
## The wallet header stays put so pages share one steady header.
static func enter(root: Control) -> void:
	if not enabled or not is_instance_valid(root) or not root.is_inside_tree():return
	await root.get_tree().process_frame
	if not is_instance_valid(root):return
	var column: BoxContainer = _column(root)
	var rows: Array = [] if column == null else column.get_children().filter(func(c):return c is Control and c.visible and not c is WalletBar)
	for i in range(mini(rows.size(), 10)):fade(rows[i], i * Motion.STAGGER)
	var view: Rect2 = root.get_viewport_rect();var cards: Array = []
	_collect_cards(root, view, cards, true)
	# Reading order (rows down the page, left to right within a row), one card after another.
	cards.sort_custom(func(a, b):
		var ra: Rect2 = a.get_global_rect();var rb: Rect2 = b.get_global_rect()
		return ra.position.x < rb.position.x if absf(ra.position.y - rb.position.y) < 4 else ra.position.y < rb.position.y)
	for i in range(mini(cards.size(), 24)):cards[i].reveal(.1 + i * Motion.STAGGER)

static func _column(node: Node) -> BoxContainer:
	var queue: Array = [node]
	while not queue.is_empty():
		var n: Node = queue.pop_front()
		if n is BoxContainer and n.get_children().filter(func(c):return c is Control and c.visible).size() >= 3:return n
		for child in n.get_children():
			if child is Control and child.visible:queue.append(child)
	return null

static func _collect_cards(node: Node, view: Rect2, out: Array, skip_owned: bool = false) -> void:
	for child in node.get_children():
		# The dungeon map unrolls its own rooms; a window with its own entrance plays that instead.
		if not (child is Control) or not child.visible or child is DungeonMap:continue
		if skip_owned and child.has_meta("own_entrance"):continue
		if child is ArenaCard:
			# Header nav buttons stay fixed with the rest of the shared header.
			if child.card_type!="nav" and view.intersects(child.get_global_rect()):out.append(child)
		else:_collect_cards(child, view, out, skip_owned)

## Window entrances, one style per kind of window; the items appear one after another (the
## whole run stays under about .6 s however many there are):
## grow  - scale up from small with a soft overshoot (inventory cells, the codex grid, offers);
## slide - in from the right (dismiss lists);  rise - up from below (panels, rows);
## fade  - fades in, settling a few pixels up (guild unit lists: cards stay clear of each other);
## drop  - down from above (shop shelves);  flip - turned over like dealt cards (recruits).
static func entrance(items: Array, style: String) -> void:
	items = items.filter(func(c):return is_instance_valid(c) and c is Control and c.is_inside_tree() and c.visible)
	if not enabled or items.is_empty():return
	if style == "flip":deal(items);return
	var tree: SceneTree = items[0].get_tree();var view: Rect2 = items[0].get_viewport_rect().grow(40)
	# An earlier motion still running (a tab switched back mid-entrance) stops now, so it cannot
	# show the item again; the alpha to land on is then what the item rests at.
	for c in items:
		_stop(c)
		# (An entrance still waiting to start keeps the alpha it noted.)
		c.set_meta("motion_alpha", float(c.get_meta("motion_alpha", c.modulate.a)));c.modulate.a = 0
	# Containers place (and reset the scale of) their children first.
	await tree.process_frame
	await tree.process_frame
	# Only what is on screen moves (at most 40); the rest of a long list simply shows.
	var shown: Array = []
	for c in items:
		if not is_instance_valid(c):continue
		if shown.size() < 40 and c.is_inside_tree() and view.intersects(c.get_global_rect()):shown.append(c)
		else:c.modulate.a = float(c.get_meta("motion_alpha", 1.0));c.remove_meta("motion_alpha")
	items = shown
	if items.is_empty():return
	var step: float = minf(Motion.STAGGER, .6 / items.size())
	for i in range(items.size()):
		if not is_instance_valid(items[i]) or not items[i].is_inside_tree():continue
		var c: Control = items[i]
		var alpha: float = float(c.get_meta("motion_alpha", 1.0));var delay: float = i * step
		# (Cutting short an earlier entrance shows the item again: it stays hidden until its turn.)
		var t: Tween = _tween(c).set_parallel(true);c.set_meta("motion_alpha", alpha);c.modulate.a = 0
		Motion.enter_curve(t.tween_property(c, "modulate:a", alpha, Motion.ENTER * .6).from(0.0).set_delay(delay))
		if style == "grow":
			c.pivot_offset = c.size * .5;c.scale = Vector2.ONE * .3;c.set_meta("motion_grow", true)
			Motion.emphasize(t, c, ^"scale", Vector2.ONE * .3, Vector2.ONE, Motion.ENTER, delay)
		elif c is ArenaCard and c.lifts():
			# Cards that ease larger when picked only fade in: they keep their spots, so the
			# picked one's neighbours step aside smoothly from the first frame.
			c.set_meta("motion_fade", true)
		else:
			# The resting spot is kept while it moves, so an entrance played again mid-way (a tab and
			# its window opening together) still ends where the layout put it.
			# The row may lay its cards out again while they move (the window settling its size):
			# each time, the new spot becomes the resting spot and the slide carries on from there.
			if not c.has_meta("motion_home"):c.set_meta("motion_home", c.position)
			var off: Vector2 = {"slide": Vector2(32, 0), "rise": Vector2(0, 20), "drop": Vector2(0, -24), "fade": Vector2(0, 6)}.get(style, Vector2.ZERO)
			var row: Node = c.get_parent()
			if row is Container and not c.has_meta("motion_relayout"):
				var relayout: Callable = func():if is_instance_valid(c):_relayout(c)
				row.sort_children.connect(relayout);c.set_meta("motion_relayout", relayout)
				# A card removed mid-entrance (the list rebuilt) takes its hook off the row.
				c.tree_exiting.connect(func():if is_instance_valid(row) and row.sort_children.is_connected(relayout):row.sort_children.disconnect(relayout), CONNECT_ONE_SHOT)
			_shift(c, off)
			t.tween_method(func(k: float):if is_instance_valid(c):_shift(c, off * (1 - Motion.emphasis(k))), 0.0, 1.0, Motion.ENTER).set_delay(delay)
		t.chain().tween_callback(func():
			c.remove_meta("motion_alpha");c.remove_meta("motion_fade");c.remove_meta("motion_grow")
			if c.has_meta("motion_home"):_settle(c))

static func _shift(c: Control, by: Vector2) -> void:
	c.set_meta("motion_shift", by);c.position = c.get_meta("motion_home", c.position) + by
static func _relayout(c: Control) -> void:
	if is_instance_valid(c) and c.has_meta("motion_home"):
		c.set_meta("motion_home", c.position);c.position += c.get_meta("motion_shift", Vector2.ZERO)
## A sliding entrance ends (or is cut short): the item rests where its row puts it.
static func _settle(c: Control) -> void:
	c.position = c.get_meta("motion_home");c.remove_meta("motion_home");c.remove_meta("motion_shift")
	var row: Node = c.get_parent()
	if c.has_meta("motion_relayout"):
		var relayout: Callable = c.get_meta("motion_relayout");c.remove_meta("motion_relayout")
		if row != null and row.sort_children.is_connected(relayout):row.sort_children.disconnect(relayout)
	if row is Container:row.queue_sort()

## What a window's entrance animates: the cells of its grids (in order), else its visible rows.
static func cells(root: Node) -> Array:
	var out: Array = []
	for grid in root.find_children("*", "GridContainer", true, false):
		if grid is Control and grid.is_visible_in_tree():out.append_array(grid.get_children().filter(func(c):return c is Control and c.visible))
	if out.is_empty():out = root.get_children().filter(func(c):return c is Control and c.visible)
	return out

## Press: a quick sink; release: back with a light bounce.
static func press(b: BaseButton) -> void:
	if not enabled or b.disabled or not b.is_inside_tree() or (b is ArenaCard and b.lifts()):return
	b.pivot_offset = b.size * .5
	Motion.enter_curve(_tween(b).tween_property(b, "scale", Vector2.ONE * .95, Motion.TAP))

static func release(b: BaseButton) -> void:
	if not enabled or not b.is_inside_tree() or (b is ArenaCard and b.lifts()):return
	Motion.emphasize(_tween(b), b, ^"scale", b.scale, Vector2.ONE, Motion.REACT * 1.6)

static func hover(b: BaseButton, inside: bool) -> void:
	if not enabled or ArenaUI.touch_ui() or not b.is_inside_tree():return
	var t: Tween = b.create_tween()
	t.tween_property(b, "self_modulate", Color(1.12, 1.12, 1.12) if inside and not b.disabled else Color.WHITE, Motion.TAP)

## Dialogs scale in from slightly small and fade in over Motion.ENTER once their size has settled.
## Borderless dialogs (all framed windows) scale their panel with the content; others only fade.
static func dialog_opened(w: Window) -> void:
	if not enabled or not w.is_inside_tree():return
	var items: Array = w.get_children(true).filter(func(c):return c is Control and c.visible)
	for c in items:c.modulate.a = 0
	await w.get_tree().process_frame
	await w.get_tree().process_frame
	var center: Vector2 = Vector2(w.size) * .5
	for c in items:
		if not is_instance_valid(c):continue
		c.set_meta("motion_alpha", 1.0);fade(c, 0, Motion.ENTER * .6)
		if w.borderless and w.transparent_bg:
			c.pivot_offset = center - c.position;c.scale = Vector2.ONE * .94
			var t: Tween = c.create_tween();Motion.enter_curve(t.tween_property(c, "scale", Vector2.ONE, Motion.ENTER))

## The main call to action catches a light streak every few seconds.
static func breathe(c: Control) -> void:
	if not enabled or not is_instance_valid(c) or not c.is_inside_tree() or c.has_meta("breathing"):return
	var shine := ButtonShine.new();c.add_child(shine);c.set_meta("breathing", shine)

## Recruit reroll: cards flip over one after another (scale.x 0 -> 1 with a springy settle).
static func deal(cards: Array) -> void:
	if not enabled or cards.is_empty():return
	var tree: SceneTree = cards[0].get_tree()
	if tree == null:return
	for c in cards:
		if c is Control:c.modulate.a = 0;c.set_meta("motion_alpha", 1.0)
	# Containers reset child scale when they lay out, so start the flip after that frame.
	await tree.process_frame
	for i in range(cards.size()):
		var c = cards[i]
		if not is_instance_valid(c):continue
		var t: Tween = _tween(c).set_parallel(true)
		c.pivot_offset = c.size * .5;c.scale = Vector2(0, 1);c.modulate.a = 1
		c.set_meta("motion_alpha", 1.0);c.set_meta("motion_flip", true)
		Motion.emphasize(t, c, ^"scale", Vector2(0, 1), Vector2.ONE, Motion.ENTER, i * Motion.STAGGER * 1.25)
		Motion.enter_curve(t.tween_property(c, "modulate:a", 1.0, Motion.ENTER * .6).from(0.3).set_delay(i * Motion.STAGGER * 1.25))
		t.chain().tween_callback(func():c.remove_meta("motion_flip");c.remove_meta("motion_alpha"))

## Selected cards and tabs give a small bounce.
static func bump(c: Control) -> void:
	if not enabled or not c.is_inside_tree() or (c is ArenaCard and c.lifts()):return
	c.pivot_offset = c.size * .5;c.scale = Vector2.ONE * 1.06
	Motion.emphasize(_tween(c), c, ^"scale", Vector2.ONE * 1.06, Vector2.ONE, Motion.REACT * 1.5)

## Cards scrolled into view fade up from dim, once per pass; positions never change.
static func scrolled(sc: ScrollContainer, vertical: bool) -> void:
	if not enabled or not is_instance_valid(sc) or not sc.is_inside_tree():return
	var key: String = "motion_v" if vertical else "motion_h"
	var value: float = sc.scroll_vertical if vertical else sc.scroll_horizontal
	var last: float = float(sc.get_meta(key, value));sc.set_meta(key, value)
	var delta: float = value - last
	if absf(delta) < 1:return
	var view: Rect2 = sc.get_global_rect();var cards: Array = []
	_collect_cards(sc, Rect2(-1e6, -1e6, 2e6, 2e6), cards)
	for card in cards:
		var now: Rect2 = card.get_global_rect()
		var before: Rect2 = now;before.position += Vector2(0, delta) if vertical else Vector2(delta, 0)
		if now.intersects(view) and not before.intersects(view):
			var alpha: float = float(card.get_meta("motion_alpha", card.modulate.a));card.set_meta("motion_alpha", alpha);card.modulate.a = alpha * .25
			var t: Tween = _tween(card);Motion.enter_curve(t.tween_property(card, "modulate:a", alpha, Motion.ENTER * .75))
			t.tween_callback(func():card.remove_meta("motion_alpha"))

static func calm(c: Control) -> void:
	if not is_instance_valid(c) or not c.has_meta("breathing"):return
	var shine = c.get_meta("breathing")
	if is_instance_valid(shine):shine.queue_free()
	c.remove_meta("breathing")
