class_name ArenaCard
extends Button
## Semantic Button API, authored card drawing. Domain values are copied for display only.
var card_type: String="member"
var type_id: int=0
var title: String=""
var subtitle: String=""
var description: String=""
var kind: String=""
var status_text: String=""
var hp: float=1
var hp_max: float=1
var level: int=0
var stars: int=0
var gauge: float=0
var price: String=""
var stats_summary: String=""
var portrait_types: Array[int]=[]
## 전투 예측 team card: the team's colour (left strip and title), each unit's item kinds (grade
## marks under its portrait) and the team's 전투력 (top right; negative: not shown).
var team_tint: Color=Color(0,0,0,0)
var portrait_items: Array=[]
## Deploy card: the 카운터 시련 its basic attack runs into (a red 불리 mark; tap it for the reason).
var trial_warning: Array=[]
func warning_rect() -> Rect2:return Rect2(size.x-33,22,29,15)
var team_power: float=-1
var dead: bool=false
var sold: bool=false
var spent: bool=false
## A room that cannot be entered (tutorial): its button is dimmed under a padlock.
var locked: bool=false
var selected: bool=false
var source_id: String=""
var equipment_kinds: Array[String]=[]
var equipment_slots: int=2
var strip_style: bool=false
## Deploy roster: already placed on the board.
var deployed: bool=false
## Inventory slot kind: "equipment", "consumable", "equipped", "strategy" or "cooldown".
var slot_kind: String=""
## Owner unit type for an equipped item (-1 when none).
var owner_type: int=-1
## Slot: an equipped item shown at full strength (대장장이 lists worn and free items alike).
var equipped_plain: bool=false
## Slot: an item the action cannot take (대장장이 강화: red and faded).
var blocked: bool=false
## Recruit cards: the unit's 시너지 (SynergyCatalog keys), drawn as emblem + name.
var synergies: Array=[]
## Item grade colour (ItemCatalog.GRADE_COLORS); transparent for non-items.
var rarity: Color=Color(0,0,0,0)
## Item cards: the item's grade (ItemTuning.GRADES) draws the grade frame like a unit's rarity.
var item_grade: StringName=&""
## Shop shelf / reward cards: copies left ("×N" corner badge, 0 = none), the top tag text (grade or
## category) and a short line under the title (a strategy card's usage).
var copies: int=0
var tag_text: String=""
var rule_text: String=""
## Strategy card slots: won battle rooms still to go on its cooldown (the hourglass badge).
var card_wins: int=0
const SLOT_COLORS={"equipment":["1b2440","5a7ad0","장비"],"consumable":["1a2e2a","5fb592","소모품"],"equipped":["1c3438","4fc6c0","장착"],"strategy":["2a2142","a07ad8","전략"],"cooldown":["1a1826","5a4f72","대기"]}
var cached_style: StyleBoxFlat
## Entrance (UiMotion.enter): seconds since the card's mask started opening (negative while it
## waits its turn). The mask opens bottom to top as the content rises into place, then a light
## streak crosses the face once.
var reveal_age: float=99
# Visual tiers: units read as information, choices as warm actions, inventory as slots.
const UNIT_TYPES: Array=["member","deploy_member","mini_member","party","revival_member","promotion_member","ally","library"]
const ACTION_TYPES: Array=["event_option","product","choice","recruit","stake","prediction_team","item"]
const SHOP_TYPES: Array=["product","recruit"]
## Cards that show one unit carry its rarity (UnitRarity): coloured band and border, ◆ per token.
## Top tone of each grade's face gradient (unit tier 1-5, item grade): dark, and a step off the
## grade's own hue (일반 blue-grey, 고급 green-tinged blue, 전설 yellow-brown).
## Light motes drifting down from the top of the face from 희귀 up (GRADE_SPARKLE: 0-1, 전설 the most).
const GRADE_SPARKLE: Dictionary={UnitRarity.GRADE_BOSS:.8,UnitRarity.GRADE_SUMMON:.2,3:.35,4:.6,5:1.0,&"rare":.35,&"epic":.6,&"legendary":1.0,&"ancient":1.0,&"special":.6}
const GRADE_TONES: Dictionary={UnitRarity.GRADE_BOSS:Color("5c1c22"),UnitRarity.GRADE_SUMMON:Color("4a5060"),1:Color("34445e"),2:Color("1c4462"),3:Color("24346e"),4:Color("4a2a66"),5:Color("5c4318"),
	&"common":Color("34445e"),&"rare":Color("24346e"),&"epic":Color("4a2a66"),&"legendary":Color("5c4318"),&"ancient":Color("5a1e2c"),&"special":Color("521e5e"),&"legacy":Color("383b4a")}
const RARITY_TYPES: Array=["member","deploy_member","mini_member","revival_member","promotion_member","library","recruit"]
## Cards that answer a tap or a selection by easing a little larger (the lift): the unit cards
## (RARITY_TYPES), item slots and reward / product cards.
const LIFT_TYPES: Array=["member","deploy_member","mini_member","revival_member","promotion_member","library","recruit","slot","product"]
## `max_hp`: the unit's max HP when the caller already has its stats (assembling them again is
## the costly part of a long roster).
func show_member(guild: GuildManager,member: GuildMemberState,max_hp: float=-1) -> void:
	# Copy presentation values. Inventory ownership remains run data.
	source_id=member.member_id;type_id=member.unit_type_id;title=guild.definition(type_id).display_name
	hp=member.current_hp;hp_max=max_hp if max_hp>=0 else guild.member_max_hp(member);level=member.level;stars=member.stars;dead=not member.is_alive()
	equipment_slots=GuildMemberCombatStats.equipment_limit(member);equipment_kinds.clear()
	for item in guild.state.inventory:
		if not item.consumed and item.equipped_to_member_id==member.member_id:equipment_kinds.append(String(item.kind))
	tooltip_text="%s · %s\nHP %s\n장비: %s"%[title,ArenaUI.member_label(member.member_id),ArenaUI.hp(hp,hp_max),"없음" if equipment_kinds.is_empty() else " / ".join(equipment_kinds.map(func(k):return ItemCatalog.get_item(k).display_name))]
	queue_redraw()
func draw_equipment(y: float,slot_size: float=15) -> void:
	var spacing: float=slot_size+3;var start: float=(size.x-(equipment_slots*spacing-3))*.5
	for i in range(equipment_slots):
		var at:=Vector2(start+i*spacing,y)
		# A flat square: dark when empty, the equipped item's grade colour (toned down) when filled.
		var fill: Color=Color("1b2438")
		if i<equipment_kinds.size():
			var item: ItemData=ItemCatalog.get_item(equipment_kinds[i])
			if item!=null and ItemTuning.GRADE_COLORS.has(item.grade):
				var g: Color=ItemTuning.GRADE_COLORS[item.grade];fill=Color.from_hsv(g.h,g.s*.85,g.v*.5)
		var slot:=StyleBoxFlat.new();slot.bg_color=fill;slot.set_corner_radius_all(2);slot.anti_aliasing=true
		draw_style_box(slot,Rect2(at,Vector2.ONE*slot_size))
		if i<equipment_kinds.size():ArenaIcon.draw(self,at+Vector2.ONE*slot_size*.5,equipment_kinds[i],slot_size-2,Color.WHITE)
func draw_price_chip(rect: Rect2,sold_label: String) -> void:
	# Gold prices sit on a dark-gold chip, token prices on a dark-blue one: currency icon + amount.
	var m: RegExMatch=RegEx.create_from_string("([\\d,]+)\\s*G$").search(price)
	var currency: String="gold" if m!=null else ""
	if m==null:
		m=RegEx.create_from_string("토큰\\s*(\\d+)").search(price);currency="gem" if m!=null else ""
	# The same chip as every buy button (ArenaUI.price_chip), currency icon + amount on the face.
	rect.size.y=minf(rect.size.y,32);var face: Rect2=rect;face.size.y-=ArenaUI.LIP+1
	if sold or currency.is_empty():
		draw_style_box(ArenaUI.price_chip("disabled"),rect)
		write(Vector2(rect.position.x,face.get_center().y+5),sold_label if sold else price,12,Color("bf9a9c"),rect.size.x,true);return
	draw_style_box(ArenaUI.price_chip("disabled" if disabled else "normal",currency),rect)
	var font: Font=ArenaUI.numbers_font();var amount: String=m.get_string(1);var fs: int=14
	var width: float=16+6+font.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x;var x: float=rect.get_center().x-width*.5
	ArenaIcon.draw(self,Vector2(x+8,face.get_center().y),currency,16,Color(1,1,1,.55 if disabled else 1.0))
	draw_string(font,Vector2(x+22,face.get_center().y+5),amount,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Color("bf9a9c") if disabled else ArenaUI.price_ink(currency))
func draw_badge(at: Vector2,radius: float,ring: Color) -> void:
	draw_circle(at,radius,Color("141a29"));draw_arc(at,radius,0,TAU,40,Color(ring,.45),2,true)
func draw_member_summary(compact: bool=false) -> void:
	var tint: Color=ArenaUI.DANGER if dead else ArenaUI.HP
	if compact and strip_style:
		UnitIcon.draw(self,Rect2(size.x*.5-15,4,30,30),type_id,.4 if dead else 1);_dead_mark(Rect2(size.x*.5-15,4,30,30))
		write(Vector2(0,46),subtitle,9,Color(ArenaUI.MUTED,.8),size.x,true)
		# Every item slot as a box (the items in it shown), between the level and the HP.
		draw_equipment(52,clampf(floorf((size.x-12)/maxf(1,equipment_slots))-3,7,16))
		# HP and its bar clear of the rounded bottom corners (the face ends ArenaUI.LIP above the card's end).
		write(Vector2(0,size.y-19),"사망" if dead else "%d / %d"%[ceili(hp),ceili(hp_max)],11,Color(tint,.9),size.x,true)
		bar(Rect2(12,size.y-14,size.x-24,4),clampf(hp/maxf(1,hp_max),0,1),tint)
		return
	if compact:
		var tiny: bool=size.y<84;var p: float=24 if tiny else 28
		UnitIcon.draw(self,Rect2(size.x*.5-p*.5,4,p,p),type_id,.4 if dead else 1);_dead_mark(Rect2(size.x*.5-p*.5,4,p,p))
		if not tiny:write(Vector2(0,42),subtitle if not subtitle.is_empty() else title,9,ArenaUI.MUTED,size.x,true)
		var hp_y: float=37 if tiny else 54
		write(Vector2(0,hp_y),"사망" if dead else "HP %d/%d"%[ceili(hp),ceili(hp_max)],9,tint,size.x,true)
		bar(Rect2(6,hp_y+3,size.x-12,2),clampf(hp/maxf(1,hp_max),0,1),tint)
		draw_equipment(hp_y+12,12)
		return
	var small: bool=card_type=="deploy_member"
	write(Vector2(0,17),title,fit_size(title,13 if small else 14,size.x-8),Color("eef1fa"),size.x,true)
	var portrait: float=32 if small else 42
	# Deploy cards: the portrait steps right, clear of the 배치 / 대기 chip on the left.
	UnitIcon.draw(self,Rect2(size.x*.5-portrait*.5+(7 if small else 0),21,portrait,portrait),type_id,.4 if dead else 1);_dead_mark(Rect2(size.x*.5-portrait*.5+(7 if small else 0),21,portrait,portrait))
	if not trial_warning.is_empty() and not dead:
		var mark: Rect2=warning_rect()
		draw_style_box(ArenaUI.box(Color("5a1418",.95),Color("ff5a5a")),mark)
		draw_string(ArenaUI.heading_font(),Vector2(mark.position.x,mark.position.y+11.5),"불리",HORIZONTAL_ALIGNMENT_CENTER,mark.size.x,10,Color("ffd0d0"))
	write(Vector2(0,66 if small else 78),subtitle,11,Color(ArenaUI.MUTED,.8),size.x,true)
	var hp_y: float=82 if small else 94
	write(Vector2(0,hp_y),"사망" if dead else "HP "+ArenaUI.hp(hp,hp_max),11,Color(tint,.9),size.x,true)
	bar(Rect2(10,hp_y+4,size.x-20,3),clampf(hp/maxf(1,hp_max),0,1),tint)
	draw_equipment(hp_y+16,13 if small else 15)
	if not small:write(Vector2(0,size.y-7),"사망 · 배치 불가" if dead else status_text,11,ArenaUI.DANGER if dead else ArenaUI.MUTED,size.x,true)
	for i in range(stars):ArenaIcon.draw(self,Vector2(size.x-11-i*12,33),"star",11,ArenaUI.GOLD)
	# The unit's 시너지: small emblems down the right edge (under the stars).
	if small:_synergy_marks(size.x-10,47,dead)
	else:_synergy_marks(size.x-14,50,dead)
	# Deploy cards are narrow: the diamonds run down the left edge under the state chip.
	if small:UnitRarity.draw_pips(self,Vector2(9,42),type_id,2.6,dead,Vector2.DOWN)
	else:UnitRarity.draw_pips(self,Vector2(9,33),type_id,3,dead)
	if small and not dead:
		# Deploy state chip in the corner: green "배치" once placed, muted "대기" otherwise.
		var label: String="배치" if deployed else "대기";var c: Color=Color("5fc9a0") if deployed else Color("6d7aa0")
		var w: float=get_theme_default_font().get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x+8
		draw_style_box(ArenaUI.box(Color(c,.3),Color(c,.85)),Rect2(4,23,w,15));write(Vector2(8,35),label,11,c.lightened(.35))
func _init() -> void:
	# Set variation before text/parenting: six late font overrides reshaped every card.
	clip_text=true;theme=ArenaUI.get_theme();theme_type_variation=&"ArenaCard"
func _ready() -> void:
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if card_type in ["dungeon_room","stairs"] else CanvasItem.TEXTURE_FILTER_LINEAR
	cached_style=ArenaUI.box(Color("1b2338"),Color("36446a"));cached_style.shadow_size=1
	if card_type=="nav":cached_style.set_corner_radius_all(22)
	mouse_entered.connect(queue_redraw);mouse_exited.connect(queue_redraw);toggled.connect(func(_v):queue_redraw())
const WAVE_SHADER=preload("res://assets/vfx/card_wave.gdshader")
var _wave: ColorRect
## The face of a grade card, behind everything the card draws: one ColorRect with the wave shader.
func _wave_face(face: Color,tone: Color,under: Color,lip: float,held: bool,rise: float,sparkle: float,spark: Color) -> void:
	if _wave==null:
		_wave=ColorRect.new();_wave.show_behind_parent=true;_wave.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var m:=ShaderMaterial.new();m.shader=WAVE_SHADER;m.set_shader_parameter("seed",float(get_instance_id()%997)*.37);_wave.material=m
		add_child.call_deferred(_wave,false,Node.INTERNAL_MODE_FRONT)
	_wave.visible=true;_wave.size=size+Vector2(0,lip)
	# Follow the card's entrance rise and held press-in (its own drawing moves the same way).
	_wave.scale=Vector2.ONE*(.97 if held else 1.0);_wave.position=(size*.015 if held else Vector2.ZERO)+Vector2(0,(1-rise)*12)
	_wave.self_modulate.a=self_modulate.a
	var m: ShaderMaterial=_wave.material
	m.set_shader_parameter("box_size",_wave.size);m.set_shader_parameter("face_size",size-Vector2(2,2))
	m.set_shader_parameter("face",face);m.set_shader_parameter("tone",tone);m.set_shader_parameter("lip_color",under)
	m.set_shader_parameter("radius",float(cached_style.corner_radius_top_left));m.set_shader_parameter("lip",lip)
	m.set_shader_parameter("speed",1.0 if UiMotion.enabled else 0.0)
	m.set_shader_parameter("sparkle",sparkle);m.set_shader_parameter("spark_color",spark)
func reveal(delay: float=0) -> void:
	if not UiMotion.enabled:return
	reveal_age=-delay;set_process(true);queue_redraw()
func _revealing() -> bool:return reveal_age<Motion.ENTER+.45
## Cards scrolled out of their list are not drawn (a long inventory or roster drew every card,
## and every shimmering one each frame); a skipped card is drawn once it scrolls into view.
var _skipped: bool=false
var _clip: Control=null
var _clip_found: bool=false
func _on_screen() -> bool:
	if not _clip_found:
		_clip_found=true;var up: Node=get_parent()
		while up!=null and not (up is ScrollContainer):up=up.get_parent()
		_clip=up as Control
	var rect: Rect2=get_global_rect()
	if is_instance_valid(_clip) and not rect.intersects(_clip.get_global_rect().grow(8)):return false
	return rect.intersects(get_viewport_rect().grow(8))
func _notification(what: int) -> void:
	# Hidden cards (a closed setup panel, another tab) stop their frame work until shown again.
	if what==NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():set_process(true);queue_redraw()
func _process(dt: float) -> void:
	if not is_visible_in_tree():set_process(false);return
	reveal_age+=dt
	_lift(dt)
	if _skipped:
		if _on_screen():_skipped=false;queue_redraw()
		return
	# The entrance and the selected card's light run every frame; a resting card's shimmer every
	# other frame (cards take turns), and only while it is in view.
	if _revealing() or ((selected or button_pressed) and UiMotion.enabled):queue_redraw()
	elif (Engine.get_process_frames()+get_instance_id())%2==0 and _on_screen():queue_redraw()
	# Keep running only for the entrance and for the selected card's or a 전설 unit's travelling light.
	if not _skipped and not _revealing() and not ((selected or button_pressed) and UiMotion.enabled) and not _shimmers() and _lift_now==_lift_goal:set_process(false)
## In a row of unit cards the selected one stands a little larger, easing to its size, and the
## cards beside it step aside by just what it grew, so every gap stays the same. In a grid (rows
## that fill the list's width) the cards beside it shrink a little instead, so the row keeps its
## width and nothing is pushed off the list, and the rows above / below move as whole rows.
## The size lives in `_lift_now` and is put back right after the row
## re-lays its cards (a container resets their scale and spot), and it waits while another motion
## (press, a growing entrance) is scaling the card.
var _lift_now: float=1.0
var _lift_goal: float=1.0
var _shift: Vector2=Vector2.ZERO
var _placed: Vector2=Vector2.INF
## A grid neighbour's shrink (1: none) and the point it shrinks towards.
var _squeeze: float=1.0
## A page rebuilt for a new pick (대장간, 판매): its new cards start at the size the old ones of
## the same name had, so the old pick eases back and the new one eases up instead of snapping.
static var _carried: Dictionary={}
static func carry_lifts(root: Node) -> void:
	for c in root.find_children("*","Button",true,false):
		if c is ArenaCard and c._lift_now!=1.0:_carried[String(c.name)]=c._lift_now
	if not _carried.is_empty() and root.is_inside_tree():root.get_tree().create_timer(.25).timeout.connect(func():_carried.clear())
var _squeeze_pivot: Vector2=Vector2.ZERO
## Unit cards answer a tap by easing larger at once (the lift), not by the press sink and bounce.
func lifts() -> bool:return card_type in LIFT_TYPES and UiMotion.enabled
func _lift_target() -> float:
	if not UiMotion.enabled:return 1.0
	if selected or button_pressed:return 1.0 if dead else 1.05
	return 1.0
func _lift(dt: float) -> void:
	if not (card_type in LIFT_TYPES):return
	if _carried.has(String(name)):_lift_now=float(_carried[String(name)]);_carried.erase(String(name))
	var row: Node=get_parent()
	if row is Container and not row.sort_children.is_connected(_relaid):row.sort_children.connect(_relaid)
	var goal: float=_lift_target()
	if goal!=_lift_goal:
		# The selection moved: every card of the row eases to its new size.
		_lift_goal=goal
		if row!=null:
			for c in row.get_children():
				if c is ArenaCard and not c.is_processing():c.set_process(true)
	if _lift_busy():_lift_now=scale.x/_squeeze;return
	if _lift_now==goal and scale.x==goal*_squeeze:return
	var s: float=lerpf(_lift_now,goal,1-exp(-dt*20))
	_lift_now=goal if absf(s-goal)<.002 else s
	_apply_lift();_layout_row()
## Another motion is scaling the card (press, release, a growing or flipping entrance). A sliding
## entrance (motion_home) only moves it, so the size keeps going.
func _lift_busy() -> bool:
	if not has_meta("motion_tween") or has_meta("motion_home") or has_meta("motion_fade"):return false
	var t=get_meta("motion_tween")
	return t is Tween and t.is_valid() and t.is_running()
func _relaid() -> void:
	_apply_lift();_layout_row()
## The spot the row's container gave the card (its step-aside taken off, unless the container has
## placed it again since).
func _base() -> Vector2:return position-_shift if position==_placed else position
func _layout_row() -> void:
	var row: Node=get_parent()
	if not (row is Container):return
	var cards: Array=row.get_children().filter(func(c):return c is ArenaCard and c.card_type in LIFT_TYPES and c.visible)
	var bases: Dictionary={}
	var lines: Dictionary={}
	for c in cards:bases[c]=c._base();lines[roundi(bases[c].y)]=true
	var grid: bool=lines.size()>1
	var grown: Array=cards.filter(func(c):return c._lift_now>1.0005)
	var shifts: Dictionary={};var squeezes: Dictionary={}
	for c in cards:shifts[c]=Vector2.ZERO;squeezes[c]=1.0
	for g in grown:
		var from: Vector2=bases[g];var e: float=g._lift_now-1;var p: Vector2=g.pivot_offset
		if not grid:
			# A single row: the cards beside it step aside.
			for c in cards:
				if c!=g and absf(bases[c].y-from.y)<1:shifts[c].x+=-p.x*e if bases[c].x<from.x else (g.size.x-p.x)*e
			continue
		# A grid: its row keeps its width (the others in it shrink to make room), the other rows
		# move as a whole.
		var line: Array=cards.filter(func(c):return absf(bases[c].y-from.y)<1)
		line.sort_custom(func(a,b):return bases[a].x<bases[b].x)
		var others: float=0;var widths: float=0
		for c in line:widths+=c.size.x;others+=0.0 if c==g else c.size.x
		if others>0:
			var left: float=bases[line[0]].x;var span: float=bases[line[-1]].x+line[-1].size.x-left
			var gap: float=(span-widths)/maxf(1,line.size()-1)
			var shrink: float=clampf((span-gap*(line.size()-1)-g.size.x*g._lift_now)/others,.8,1)
			var x: float=left
			for c in line:
				var k: float=g._lift_now if c==g else shrink
				var pivot: Vector2=p if c==g else Vector2(c.size.x*.5,p.y)
				if c!=g:squeezes[c]=shrink;c._squeeze_pivot=pivot
				shifts[c].x+=x-pivot.x*(1-k)-bases[c].x
				# The smaller ones sit in the middle of the grown card's height.
				if c!=g:shifts[c].y+=from.y+p.y*(1-g._lift_now)+(g.size.y*g._lift_now-c.size.y*k)*.5-(bases[c].y+pivot.y*(1-k))
				x+=c.size.x*k+gap
		for c in cards:
			if absf(bases[c].y-from.y)>=1:shifts[c].y+=-p.y*e if bases[c].y<from.y else (g.size.y-p.y)*e
	for c in cards:
		# A sliding entrance owns the spot while it plays.
		if c.has_meta("motion_home"):continue
		if squeezes[c]!=c._squeeze:c._squeeze=squeezes[c];c._apply_lift()
		var by: Vector2=shifts[c]
		if by==c._shift and c.position==c._placed:continue
		c._shift=by;c.position=bases[c]+by;c._placed=c.position
func _apply_lift() -> void:
	if not (card_type in LIFT_TYPES) or not is_inside_tree() or _lift_busy():return
	pivot_offset=_squeeze_pivot if _squeeze<1 else _lift_pivot(1.05) if _lift_now>1 else size*.5
	scale=Vector2.ONE*_lift_now*_squeeze
## Grows from the centre, or towards the side with room when the list's edge is close (the first
## and last cards of a scrolling row), so the larger card is not cut off.
func _lift_pivot(goal: float) -> Vector2:
	_on_screen()
	if not is_instance_valid(_clip) or not (get_parent() is Control):return size*.5
	var at: Vector2=(get_parent() as Control).global_position+position;var box: Rect2=_clip.get_global_rect()
	var pivot: Vector2=size*.5
	for k in range(2):
		var extra: float=size[k]*(goal-1);var before: float=at[k]-box.position[k];var after: float=box.end[k]-(at[k]+size[k])
		if extra<=0:continue
		var grow: float=clampf(extra*.5,extra-after,before) if before+after>=extra else extra*clampf(before/maxf(before+after,.001),0,1)
		pivot[k]=size[k]*clampf(grow/extra,0,1)
	# A grid list grows downwards: the rows above stay put, the ones below move down.
	var grid: GridContainer=get_parent() as GridContainer
	if grid!=null and grid.columns<grid.get_children().filter(func(c):return c is Control and c.visible).size():pivot.y=0
	return pivot
## 전설 units keep a light running round the border.
func _shimmers() -> bool:
	if not UiMotion.enabled or dead or sold or disabled or selected or button_pressed:return false
	if item_grade!=&"":return ItemTuning.FRAME.get(item_grade,{}).get("glint",Color(0,0,0,0)).a>0
	return card_type in RARITY_TYPES and UnitRarity.tier(type_id)==5
## 전투 예측 team card: portraits shrink to fit the team.
func _portrait_size() -> float:return clampf(minf(size.y-40,(size.x-30)/maxi(1,portrait_types.size())-4),14,36)
## The portrait under `point` (card coordinates), or -1.
func portrait_at(point: Vector2) -> int:
	var icon: float=_portrait_size()
	for i in range(portrait_types.size()):
		if Rect2(14+i*(icon+4),28,icon,icon).grow(3).has_point(point):return i
	return -1
## A gauge: a dark rounded track and a rounded fill (`ratio` 0..1), kept inside `rect`.
func bar(rect: Rect2,ratio: float,color: Color) -> void:ArenaUI.bar(self,rect,ratio,color)
## A long name steps its font down (to 10 at most) instead of being cut.
func fit_size(value: String,font_size: int,width: float) -> int:
	var font: Font=get_theme_default_font()
	while font_size>10 and font.get_string_size(ArenaUI.plain(value),HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>width:font_size-=1
	return font_size
static var _fits: Dictionary={}
func write(at: Vector2,value: String,font_size: int=14,color: Color=Color("eef1fa"),width: float=-1,center: bool=false) -> void:
	var font: Font=get_theme_default_font();var text: String=ArenaUI.plain(value)
	# Too long for its width: cut with "…" (UI rule 0-5) instead of clipping mid-letter. The cut
	# is worked out once per text, size and width (cards redraw often).
	if width>0:
		var key: String="%s|%d|%d" % [text,font_size,int(width)]
		if _fits.has(key):text=_fits[key]
		else:
			if font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>width-4:
				while text.length()>1 and font.get_string_size(text+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>width-4:text=text.left(-1)
				text=text.strip_edges()+"…"
			if _fits.size()>2000:_fits.clear()
			_fits[key]=text
	draw_string(font,at,text,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,width,font_size,color)
func _draw() -> void:
	if cached_style==null:return
	if not _on_screen():_skipped=true;set_process(true);return
	var opened: float=Motion.out_expo(Motion.phase(reveal_age,0,Motion.ENTER))
	if opened<1:
		# Mask: only the opened part (growing from the bottom edge, lip included) is drawn.
		RenderingServer.canvas_item_set_custom_rect(get_canvas_item(),true,Rect2(-4,size.y*(1-opened),size.x+8,size.y*opened+ArenaUI.LIP+4))
		RenderingServer.canvas_item_set_clip(get_canvas_item(),true)
		draw_set_transform(Vector2(0,(1-opened)*12))
	if card_type=="hand_card":
		# Strategy card in the turning-point hand: drawn as a real card.
		var state: String="selected" if button_pressed else ("waiting" if status_text!="사용함" else "used") if disabled else "ready"
		StrategyCardArt.draw(self,Rect2(Vector2(3,3),size-Vector2(6,8)),kind,state,status_text,card_wins)
		return
	if card_type=="tp_member":
		_draw_tp_member();return
	if card_type=="dungeon_room":
		_draw_dungeon_room();return
	if card_type=="stairs":
		_draw_stairs();return
	var active: bool=selected or button_pressed
	# Touch screens have no hover, and a tap leaves focus behind; neither may stay lit.
	var hovered: bool=is_hovered() and not ArenaUI.touch_ui();var focused: bool=has_focus() and not ArenaUI.touch_ui()
	var held: bool=ArenaUI.is_held(self)
	if held:draw_set_transform(size*.015+Vector2(0,(1-opened)*12),0,Vector2.ONE*.97)
	cached_style.bg_color=Color("2b3452") if active else Color("26314e") if hovered and not disabled else Color("171b28") if disabled else ArenaUI.SURFACE
	cached_style.border_color=ArenaUI.GOLD if active or focused else Color("d7bd7a") if hovered else Color("36446a")
	if active or focused:cached_style.border_color=ArenaUI.ACCENT
	if dead or (disabled and card_type not in ["room","nav","promotion_slot"]):cached_style.border_color=ArenaUI.DANGER if active else Color("6e5a7e");cached_style.bg_color=Color("3a2f4f") if active else Color("221e33")
	# One outline width for every card (2px), as every other surface.
	cached_style.set_border_width_all(2)
	if card_type=="room" and kind in ["boss","miniboss"]:cached_style.border_color=Color("d4ad6e") if kind=="boss" else Color("a2a275")
	if card_type=="room":
		cached_style.bg_color=Color("51432d") if active else Color("1a2440");cached_style.border_color=ArenaUI.GOLD if active else Color("4b5a86")
		if kind in ["boss","miniboss"]:cached_style.bg_color=Color("453a2b");cached_style.border_color=Color("e0b36b")
		if sold:cached_style.bg_color=Color("1d3a3a");cached_style.border_color=Color("5fb592")
		if spent:cached_style.bg_color=Color("111726");cached_style.border_color=Color("283250")
	var plain: bool=not active and not dead and not disabled
	cached_style.set_corner_radius_all(int(minf(size.x,size.y)*.5) if card_type=="nav" else ArenaUI.RADIUS_CARD)
	if card_type in UNIT_TYPES:
		if plain:cached_style.bg_color=Color("26314f") if hovered else Color("1e2846");cached_style.border_color=Color("4a5b90")
	elif card_type in ACTION_TYPES:
		cached_style.set_corner_radius_all(12)
		# The same cool blue-grey as the shop's cards: no brown family of its own.
		if plain:cached_style.bg_color=Color("2f3542") if hovered else Color("262b36");cached_style.border_color=Color("6a7790") if hovered else Color("4f5a6e")
		elif disabled and not active:cached_style.bg_color=Color("1a1d25");cached_style.border_color=Color("2f3644")
		if card_type in SHOP_TYPES:
			# Item and recruit cards: cool blue-grey; an unaffordable one fades instead of going dark.
			if plain:cached_style.bg_color=Color("2f3542") if hovered else Color("262b36");cached_style.border_color=Color("6a7790") if hovered else Color("4f5a6e")
			elif disabled and not active:cached_style.bg_color=Color(Color("262b36"),.4 if not sold else .7);cached_style.border_color=Color(Color("4f5a6e"),.4 if not sold else .7)
	elif card_type=="slot":
		cached_style.set_corner_radius_all(10)
		if plain:cached_style.bg_color=Color("1b2440");cached_style.border_color=Color("5a6aa0")
		if plain and SLOT_COLORS.has(slot_kind):cached_style.bg_color=Color(SLOT_COLORS[slot_kind][0]);cached_style.border_color=Color(SLOT_COLORS[slot_kind][1])
	# Unit and item cards wear their grade colour: a dark shade of it as the face. Selected cards
	# keep that colour, brighter, with a light rim of it (no gold of their own); fallen units turn red.
	var grade_col: Color=ItemTuning.GRADE_COLORS.get(item_grade,Color.WHITE) if item_grade!=&"" else UnitRarity.color(type_id) if card_type in RARITY_TYPES else Color(0,0,0,0)
	if grade_col.a>0:
		var face: Color=Color.from_hsv(grade_col.h,minf(.6,grade_col.s*(.8 if active else .6)),.3 if active else .22 if hovered else .18)
		if dead:face=face.lerp(Color("5a1e28"),.7)
		cached_style.bg_color=Color(face,cached_style.bg_color.a)
		if active:cached_style.border_color=grade_col.lightened(.3)
		elif dead:cached_style.border_color=Color(ArenaUI.DANGER,.6)
	if held:cached_style.bg_color=cached_style.bg_color.lightened(.12);cached_style.border_color=grade_col.lightened(.3) if grade_col.a>0 else ArenaUI.ACCENT
	# Placed deploy cards and fallen units fade; the rest stay at full strength.
	var fade: float=.5 if card_type=="deploy_member" and deployed and not active else .55 if dead else 1.0
	if not is_equal_approx(self_modulate.a,fade):self_modulate.a=fade
	# Every card is a button: a darker lip underneath that it sinks onto when held; disabled ones lie flat.
	var lip: float=0 if disabled and not active else 1 if held else 3
	cached_style.shadow_offset=Vector2(0,lip);cached_style.shadow_color=Color(cached_style.bg_color.darkened(.6),cached_style.bg_color.a if lip>0 else 0)
	# An inventory strategy card sits on a plain dark cell (as an empty one), no coloured frame.
	if card_type=="slot" and slot_kind in ["strategy","cooldown"]:
		var well: StyleBoxFlat=ArenaUI.box(Color(0,0,0,.3),Color.TRANSPARENT);well.set_border_width_all(0);well.set_corner_radius_all(8)
		draw_style_box(well,Rect2(Vector2.ZERO,size))
		var cw: float=minf(size.x-8,(size.y-8)*.78)
		StrategyCardArt.draw(self,Rect2(Vector2((size.x-cw)*.5,4),Vector2(cw,size.y-8)),kind,"waiting" if slot_kind=="cooldown" else "ready","",card_wins,0)
		return
	# Grade cards: the face is drawn behind the card by the wave shader (the grade's companion tone
	# rising in soft waves); the style box then only adds its border.
	var tone: Color=GRADE_TONES.get(item_grade if item_grade!=&"" else UnitRarity.grade(type_id),Color(0,0,0,0)) if grade_col.a>0 and not dead else Color(0,0,0,0)
	if tone.a>0:
		var grade_key=item_grade if item_grade!=&"" else UnitRarity.grade(type_id)
		_wave_face(cached_style.bg_color,tone.lightened(.12) if active or hovered else tone,cached_style.shadow_color,lip,held,opened,float(GRADE_SPARKLE.get(grade_key,0.0)),grade_col.lightened(.35))
		var border_only: StyleBoxFlat=cached_style.duplicate();border_only.bg_color.a=0;border_only.shadow_color.a=0
		draw_style_box(border_only,Rect2(Vector2.ONE,size-Vector2.ONE*2))
	else:
		if _wave!=null:_wave.visible=false
		draw_style_box(cached_style,Rect2(Vector2.ONE,size-Vector2.ONE*2))
	# A coloured rim fades down into a darker partner of its hue.
	var bw: int=cached_style.border_width_top
	if bw>0 and cached_style.border_color.a>.3 and cached_style.border_color.s>.08:
		var rim: Array=ArenaUI.rim_line(Rect2(Vector2.ONE,size-Vector2.ONE*2),cached_style.corner_radius_top_left,bw,cached_style.border_color)
		draw_polyline_colors(rim[0],rim[1],bw,true)
	# The grade frame (wash, rim, top-grade light); a selected card has its brighter rim instead.
	if item_grade!=&"" and not active and not dead:
		UnitRarity.draw_item_frame(self,Rect2(Vector2.ONE,size-Vector2.ONE*2),item_grade,cached_style.corner_radius_top_left,sold or disabled)
		if _shimmers() and not is_processing():set_process(true)
	elif card_type in RARITY_TYPES and not active and not dead:
		UnitRarity.draw_frame(self,Rect2(Vector2.ONE,size-Vector2.ONE*2),type_id,cached_style.corner_radius_top_left,sold or (disabled and card_type!="deploy_member"))
		if _shimmers() and not is_processing():set_process(true)
	if UiMotion.enabled:
		TypeArt.sweep(self,Rect2(Vector2(3,3),size-Vector2(6,6)),Motion.phase(reveal_age,Motion.ENTER*.5,.4),.2,minf(30,size.x*.25))
		if active and card_type!="nav":_rim_light(cached_style.corner_radius_top_left,grade_col)
		if (active or _revealing()) and not is_processing():set_process(true)
	var muted: Color=Color("9aa5c2");var gold: Color=ArenaUI.GOLD
	if dead or (disabled and card_type not in ["room","nav","promotion_slot"]):muted=ArenaUI.DANGER;gold=ArenaUI.DANGER
	if sold and card_type in SHOP_TYPES:muted=Color("8d8a85");gold=Color("8d8a85")
	if card_type=="party":
		# Source compact party: portrait, purple readiness meter, percentage.
		# HP/equipment remain in tooltip + selected details, not a text stack.
		UnitIcon.draw(self,Rect2(size.x*.5-16,3,32,32),type_id,.28 if dead else 1);_dead_mark(Rect2(size.x*.5-16,3,32,32))
		bar(Rect2(6,34,size.x-12,3),clampf(hp/maxf(1,hp_max),0,1),ArenaUI.HP)
		for i in range(mini(2,equipment_kinds.size())):ArenaIcon.draw(self,Vector2(size.x-8-i*9,30),equipment_kinds[i],8,Color.WHITE)
		bar(Rect2(6,39,size.x-12,3),clampf(gauge/100,0,1),Color("b28bdf"))
		write(Vector2(0,51),"사망" if dead else "%d%%"%int(gauge),9,ArenaUI.DANGER if dead else Color("bdcad2"),size.x,true)
		if not status_text.is_empty():draw_circle(Vector2(size.x-6,6),2,Color("d7a8ff"))
		return
	if card_type in ["member","deploy_member","mini_member","party"]:
		draw_member_summary(card_type in ["mini_member","party"])
		if card_type=="party":
			write(Vector2(size.x-29,14),"%d%%"%int(gauge),8,ArenaUI.GOLD)
			if not status_text.is_empty():draw_circle(Vector2(size.x-6,23),3,Color("c6b7db"))
		return
	if card_type=="nav":
		var center: Vector2=size*.5
		if kind=="close":
			draw_line(center+Vector2(-6,-6),center+Vector2(6,6),ArenaUI.MUTED,1.5,true);draw_line(center+Vector2(-6,6),center+Vector2(6,-6),ArenaUI.MUTED,1.5,true)
		elif kind=="menu":ArenaIcon.draw(self,center+Vector2(0,-2),"nav_menu",28,Color.WHITE)
		elif kind=="guild":ArenaIcon.draw(self,center,"nav_guild",31,Color.WHITE)
		elif kind=="artifact":ArenaIcon.draw(self,center,"artifact",32,Color.WHITE)
		else:ArenaIcon.draw(self,center,kind,minf(size.x,size.y)*.46,Color(1,1,1,.35 if disabled else 1))
		return
	if card_type=="prediction_team":
		# Icons shrink to fit up to five units; the names sit beside them when there is room.
		# The team's colour washes in from the left (as the unit sheet's bands), no side bar.
		if team_tint.a>0:
			var wash:=StyleBoxFlat.new();wash.draw_center=false;wash.border_blend=true;wash.bg_color=Color(team_tint,0);wash.border_color=Color(team_tint,.2)
			wash.set_corner_radius_all(ArenaUI.RADIUS_CARD-2);wash.border_width_left=int(size.x*.5);draw_style_box(wash,Rect2(Vector2(3,3),size-Vector2(6,6)))
		write(Vector2(15,21),title,14,gold if active else (team_tint.lightened(.35) if team_tint.a>0 else Color("eef1fa")))
		if active:write(Vector2(size.x-58,21),"선택됨",11,gold)
		elif team_power>=0:draw_string(get_theme_default_font(),Vector2(0,21),"전투력 %s"%String.num(team_power,1).trim_suffix(".0"),HORIZONTAL_ALIGNMENT_RIGHT,size.x-10,11,Color("ffd27a"))
		var icon: float=_portrait_size()
		for i in range(portrait_types.size()):
			UnitIcon.draw(self,Rect2(14+i*(icon+4),28,icon,icon),portrait_types[i],1)
			# Its items: one small square per item in the item's grade colour.
			var kinds: Array=portrait_items[i] if i<portrait_items.size() else []
			for k in range(kinds.size()):draw_rect(Rect2(14+i*(icon+4)+k*(minf(5,icon/4.0)),28+icon+2,minf(5,icon/4.0)-1,4),ItemCatalog.grade_color(StringName(kinds[k])))
		var x: float=22+portrait_types.size()*(icon+4)
		if size.x-x>70:draw_multiline_string(get_theme_default_font(),Vector2(x,40),description,HORIZONTAL_ALIGNMENT_LEFT,size.x-x-10,11,2,muted)
		return
	if card_type=="stake":
		ArenaIcon.draw(self,Vector2(18,size.y*.5),"gold",18,Color.WHITE)
		write(Vector2(30,size.y*.5+5),title,13,gold if active else Color("eef1fa"),size.x-35,true)
		return
	if card_type=="event_option" and size.y<90:
		# Small option under an event illustration, three rows beside the badge: the name, a short
		# grey line (the description's first line), then the price chip with any extra line beside it.
		var lines: PackedStringArray=description.split("\n");var sub: String=lines[0] if not lines.is_empty() else ""
		var tail: String=" · ".join(lines.slice(1)) if lines.size()>1 else ""
		var has_chip: bool=not price.is_empty()
		draw_badge(Vector2(28,size.y*.5),18,gold)
		ArenaIcon.draw(self,Vector2(28,size.y*.5),kind,27 if kind=="revive" else 20,Color.WHITE if not disabled else Color(1,1,1,.4))
		var room: float=size.x-58;var line: String=ArenaUI.plain(title);var fs2: int=14
		while fs2>10 and ArenaUI.heading_font().get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs2).x>room:fs2-=1
		var top: float=4.0 if has_chip or tail!="" else size.y*.5-22
		draw_string(ArenaUI.heading_font(),Vector2(52,top+16),line,HORIZONTAL_ALIGNMENT_LEFT,room,fs2,muted if disabled else Color("fff3dc"))
		var fs3: int=10;var font: Font=get_theme_default_font()
		while fs3>8 and font.get_string_size(sub,HORIZONTAL_ALIGNMENT_LEFT,-1,fs3).x>room:fs3-=1
		if sub!="":draw_string(font,Vector2(52,top+32),sub,HORIZONTAL_ALIGNMENT_LEFT,room,fs3,muted)
		var x: float=52
		# The chip grows with a longer price ("1,000 G").
		var chip_w: float=maxf(56,32+ArenaUI.numbers_font().get_string_size(price,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x-10)
		if has_chip:draw_price_chip(Rect2(52,top+40,chip_w,22),"완료");x=57+chip_w
		var fs4: int=11
		while fs4>8 and font.get_string_size(tail,HORIZONTAL_ALIGNMENT_LEFT,-1,fs4).x>size.x-x-8:fs4-=1
		if tail!="":draw_string(font,Vector2(x,top+56),tail,HORIZONTAL_ALIGNMENT_LEFT,size.x-x-6,fs4,muted)
		return
	if card_type=="event_option":
		# Badge, title and description each keep their own band so nothing overlaps.
		draw_badge(Vector2(size.x*.5,31),21,gold)
		ArenaIcon.draw(self,Vector2(size.x*.5,31),kind,34 if kind=="revive" else 26,Color.WHITE if not disabled else Color(1,1,1,.4))
		# Long titles shrink to fit a narrow card instead of being cut off.
		var heading: String=ArenaUI.plain(title);var fs: int=15
		while fs>11 and ArenaUI.heading_font().get_string_size(heading,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>size.x-10:fs-=1
		draw_string(ArenaUI.heading_font(),Vector2(5,73),heading,HORIZONTAL_ALIGNMENT_CENTER,size.x-10,fs,muted if disabled else Color("fff3dc"))
		draw_multiline_string(get_theme_default_font(),Vector2(8,93),description,HORIZONTAL_ALIGNMENT_CENTER,size.x-16,12,2,muted)
		if not price.is_empty():draw_price_chip(Rect2(size.x*.5-40,size.y-40,80,32),"완료")
		return
	if card_type=="revival_member":
		UnitIcon.draw(self,Rect2(size.x*.5-20,12,40,40),type_id,1)
		write(Vector2(0,67),title,12,Color("eef1fa"),size.x,true)
		write(Vector2(0,82),stats_summary+" · 사망",10,ArenaUI.DANGER,size.x,true)
		write(Vector2(0,97),"HP 0 / %d"%ceili(hp_max),10,ArenaUI.DANGER,size.x,true)
		draw_equipment(108,12)
		write(Vector2(0,145),"부활 "+description,9,ArenaUI.HP,size.x,true)
		return
	if card_type=="promotion_member":
		UnitIcon.draw(self,Rect2(size.x*.5-18,9,36,36),type_id,.4 if dead else 1);_dead_mark(Rect2(size.x*.5-18,9,36,36))
		write(Vector2(0,64),title,12,Color("eef1fa"),size.x,true)
		write(Vector2(0,81),subtitle,10,muted,size.x,true)
		bar(Rect2(10,88,size.x-20,3),clampf(hp/maxf(1,hp_max),0,1),ArenaUI.HP)
		write(Vector2(0,107),"HP %d/%d"%[ceili(hp),ceili(hp_max)],9,ArenaUI.DANGER if dead else ArenaUI.HP,size.x,true)
		draw_equipment(116,12)
		write(Vector2(0,153),status_text,9,gold if active else muted,size.x,true)
		return
	if card_type=="promotion_slot":
		if type_id>=0:UnitIcon.draw(self,Rect2(size.x*.5-16,5,32,32),type_id,1)
		else:write(Vector2(0,35),"+",26,muted,size.x,true)
		write(Vector2(0,size.y-6),subtitle,9,muted,size.x,true)
		return
	if card_type=="party":
		UnitIcon.draw(self,Rect2(size.x*.5-18,5,36,36),type_id,.35 if dead else 1)
		write(Vector2(0,46),"사망" if dead else "%d%%"%int(gauge),12,muted if dead else gold,size.x,true)
		bar(Rect2(6,50,size.x-12,3),clampf(gauge/100,0,1),gold)
		if not status_text.is_empty():draw_circle(Vector2(size.x-8,9),4,Color("d7a8ff"))
		return
	if card_type=="room":
		var compact_room: bool=size.y<110
		write(Vector2(0,17 if compact_room else 22),subtitle,10 if compact_room else 11,muted,size.x,true)
		ArenaIcon.draw(self,Vector2(size.x*.5,41 if compact_room else 55),kind,22 if compact_room else 30,gold if not disabled else Color("4a5578"))
		write(Vector2(0,70 if compact_room else 92),title,11 if compact_room else 14,Color("eef1fa") if not disabled else muted,size.x,true)
		write(Vector2(0,89 if compact_room else 114),status_text,10 if compact_room else 11,muted,size.x,true)
		return
	if card_type=="product":
		_draw_product();return
	if card_type=="library":
		# Custom battle character card: name, portrait, temporary cost.
		write(Vector2(0,17),title,11,Color("eef1fa"),size.x,true)
		UnitIcon.draw(self,Rect2(size.x*.5-20,22,40,40),type_id)
		UnitRarity.draw_pips(self,Vector2((size.x-UnitRarity.pips_width(type_id,2.6))*.5+2.1,69),type_id,2.6)
		if price!="":_synergy_marks(size.x-10,27,false)
		# The codex leaves the price out and marks boss / elite candidates in the corner.
		if not price.is_empty():
			ArenaIcon.draw(self,Vector2(size.x*.5-16,size.y-12),"gold",11,Color.WHITE)
			draw_string(ArenaUI.numbers_font(),Vector2(size.x*.5-8,size.y-6),price,HORIZONTAL_ALIGNMENT_LEFT,-1,14,ArenaUI.GOLD)
		else:write(Vector2(0,size.y-7),UnitRarity.label(type_id),9,UnitRarity.color(type_id).lightened(.2),size.x,true)
		if kind in ["boss","miniboss"]:ArenaIcon.draw(self,Vector2(size.x-11,12),kind,15,Color.WHITE)
		return
	if card_type=="synergy":
		# 도감 · 시너지: its emblem, name and unit count.
		var key: StringName=StringName(kind);var col: Color=SynergyCatalog.color_of(key)
		VfxArt.glow(self,Vector2(size.x*.5,26),26,col,.18)
		SynergyCatalog.draw_badge(self,Vector2(size.x*.5,26),17,key,true,15)
		write(Vector2(0,58),title,11,col.lightened(.3),size.x,true)
		write(Vector2(0,size.y-6),price,9,muted,size.x,true)
		return
	if card_type=="slot" and slot_kind in ["strategy","cooldown"]:
		# Inventory strategy card: the card itself (small), dimmed with its hourglass while waiting.
		var cw: float=minf(size.x-4,(size.y-4)*.78)
		StrategyCardArt.draw(self,Rect2(Vector2((size.x-cw)*.5,2),Vector2(cw,size.y-4)),kind,"waiting" if slot_kind=="cooldown" else "ready","",card_wins,0)
		return
	if card_type=="slot":
		var waiting: bool=slot_kind=="cooldown";var rim: Color=Color(SLOT_COLORS[slot_kind][1]) if SLOT_COLORS.has(slot_kind) else muted
		if rarity.a>0:
			# Grade: soft glow behind the icon (the rim already carries the colour).
			VfxArt.glow(self,Vector2(size.x*.5,22),22,rarity,.22)
		ArenaIcon.draw(self,Vector2(size.x*.5,22),kind,20,Color(gold,.45) if waiting else gold)
		var tag: String=SLOT_COLORS[slot_kind][2] if SLOT_COLORS.has(slot_kind) else status_text
		write(Vector2(0,size.y-21),title,fit_size(title,12,size.x-6),Color(muted,.8) if waiting else rarity.lightened(.25) if rarity.a>0 else gold,size.x,true)
		# Without a price the bottom line names the kind (장비 · 소모품 · 장착 …).
		write(Vector2(0,size.y-6),price if not price.is_empty() else tag if not tag.is_empty() else "설명",12 if not price.is_empty() else 10,Color(rim.lightened(.3),.9) if waiting else Color(muted,.75),size.x,true)
		# The kind chip only where it clears the icon (wide cards with a price on the bottom line).
		if not tag.is_empty() and not price.is_empty() and size.x>=96:
			# Kind tag: a small coloured chip in the top-left corner, clear of the centred icon.
			var tag_w: float=get_theme_default_font().get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+8
			draw_style_box(ArenaUI.box(Color(rim,.28),Color(rim,.8)),Rect2(4,4,tag_w,17))
			write(Vector2(8,17),tag,12,rim.lightened(.45))
		if waiting:
			var clock:=Vector2(size.x-12,12);draw_arc(clock,6,0,TAU,20,rim.lightened(.3),1.5,true);draw_line(clock,clock+Vector2(0,-4),rim.lightened(.3),1.5);draw_line(clock,clock+Vector2(3,0),rim.lightened(.3),1.5)
		# Worn by a unit: shaded so it reads apart from the free items (the wearer's face stays clear).
		if slot_kind=="equipped" and not equipped_plain and not blocked:
			var shade: StyleBoxFlat=ArenaUI.box(Color(0,0,0,.5),Color(0,0,0,0));shade.set_corner_radius_all(ArenaUI.RADIUS_CARD);draw_style_box(shade,Rect2(Vector2.ZERO,size))
		if blocked:
			var veil: StyleBoxFlat=ArenaUI.box(Color(Color("4a0f16"),.62),Color(ArenaUI.DANGER,.75));veil.set_corner_radius_all(ArenaUI.RADIUS_CARD);draw_style_box(veil,Rect2(Vector2.ZERO,size))
		if owner_type>=0:UnitIcon.draw(self,Rect2(size.x-21,3,18,18),owner_type)
		return
	if card_type=="mini_member":
		UnitIcon.draw(self,Rect2(size.x*.5-16,4,32,32),type_id,.4 if dead else 1);_dead_mark(Rect2(size.x*.5-16,4,32,32))
		write(Vector2(0,49),subtitle,10,muted,size.x,true)
		bar(Rect2(6,56,size.x-12,3),clampf(hp/maxf(1,hp_max),0,1),Color("86e3a4"))
		return
	if card_type=="recruit":
		# Tapping shows the unit's info (the 영입 button sits under the card). Narrow cards (four in a
		# phone row) stack the rarity and stats instead of using the pill and one stat line.
		var narrow: bool=size.x<120
		write(Vector2(2,20),title,fit_size(title,13,size.x-28),Color("eef1fa"),size.x-4,true)
		var icon: float=clampf(minf(size.x-14,size.y-(104 if narrow else 96)),30,64);var mid: Vector2=Vector2(size.x*.5,27+icon*.5)
		# Wide cards with 시너지: the icon on the left, the 시너지 column beside it. Tall cards (꾸러미
		# picks) stack them instead: icon, 등급, stats, then the 시너지 below, so nothing overlaps.
		var tall: bool=not narrow and size.y>=190
		var side: bool=not narrow and not tall and not synergies.is_empty()
		if side:icon=clampf(minf(size.x*.38,size.y-84),30,64);mid=Vector2(8+icon*.5,27+icon*.5)
		if UnitRarity.tier(type_id)>=4 and not sold:VfxArt.glow(self,mid,icon*.7,UnitRarity.color(type_id),.22)
		UnitIcon.draw(self,Rect2(mid-Vector2.ONE*icon*.5,Vector2.ONE*icon),type_id,.4 if sold else 1)
		var col: Color=Color(UnitRarity.color(type_id).lightened(.25),.5 if sold else 1.0)
		if narrow:
			UnitRarity.draw_pips(self,Vector2((size.x-UnitRarity.pips_width(type_id,2.8))*.5+2.24,38+icon),type_id,2.8,sold)
			var stats_y: float=70+icon
			if synergies.is_empty():write(Vector2(0,55+icon),UnitRarity.label(type_id),9,col,size.x,true)
			else:stats_y=_synergy_column(44+icon,9,9)+10
			var lines: PackedStringArray=stats_summary.split(" · ")
			for i in range(lines.size()):write(Vector2(0,stats_y+i*11),lines[i],8,Color(muted,.7),size.x,true)
		else:
			_rarity_line(38+icon,sold)
			write(Vector2(0,62+icon),stats_summary,9,Color(muted,.75),size.x,true)
			if synergies.is_empty():draw_string(get_theme_default_font(),Vector2(6,77+icon),description,HORIZONTAL_ALIGNMENT_CENTER,size.x-12,10,muted)
			elif tall:
				var font: Font=ArenaUI.heading_font();var w: float=0
				for key in synergies:w=maxf(w,23+font.get_string_size(SynergyCatalog.name_of(key),HORIZONTAL_ALIGNMENT_LEFT,-1,10).x)
				_synergy_column(76+icon,10,10,maxf(5,(size.x-w)*.5))
			else:_synergy_column(mid.y-synergies.size()*11.5+1.5,10,10,14+icon)
		var info:=Vector2(size.x-9,9);draw_arc(info,4.5,0,TAU,20,Color(muted,.6),1,true);write(info+Vector2(-1.2,3),"i",7,Color(muted,.7))
		return
	if card_type=="strategy" and size.y<=64:
		ArenaIcon.draw(self,Vector2(17,size.y*.5),kind,22,gold)
		write(Vector2(34,23),title,11,gold,size.x-37)
		write(Vector2(34,40),description,9,muted,size.x-37)
		return
	if card_type=="ally":
		UnitIcon.draw(self,Rect2(6,8,40,40),type_id,.4 if dead else 1);_dead_mark(Rect2(6,8,40,40))
		write(Vector2(52,23),title,13,ArenaUI.GOLD if active else Color("eef1fa"))
		write(Vector2(52,43),description,11,muted)
		return
	if card_type in ["item","strategy","choice"]:
		var icon_size: float=34 if card_type!="strategy" else 27
		ArenaIcon.draw(self,Vector2(32,size.y*.5),kind,icon_size,gold)
		write(Vector2(62,27),title,15,gold if active else Color("eef1fa"))
		var width: float=maxf(20,size.x-76)
		draw_multiline_string(get_theme_default_font(),Vector2(62,49),description,HORIZONTAL_ALIGNMENT_LEFT,width,12,2,muted)
		if not price.is_empty():write(Vector2(62,size.y-13),price,14,gold)
		if sold:write(Vector2(size.x-72,25),"완료",12,muted)
		return
	var compact: bool=size.y<170 and card_type=="member"
	write(Vector2(0,20 if compact else 24),title,14 if compact else 15,Color("eef1fa"),size.x,true)
	var portrait_size: float=50 if compact else 68
	UnitIcon.draw(self,Rect2(Vector2(size.x*.5-portrait_size*.5,23 if compact else 29),Vector2.ONE*portrait_size),type_id,.4 if dead else 1);_dead_mark(Rect2(Vector2(size.x*.5-portrait_size*.5,23 if compact else 29),Vector2.ONE*portrait_size))
	write(Vector2(0,86 if compact else 111),subtitle,10 if compact else 11,muted,size.x,true)
	if card_type=="recruit":
		draw_multiline_string(get_theme_default_font(),Vector2(12,133),description,HORIZONTAL_ALIGNMENT_CENTER,size.x-24,12,2,muted)
		write(Vector2(0,size.y-17),"영입 완료" if sold else price,16,gold,size.x,true)
		return
	write(Vector2(0,104 if compact else 131),"HP "+ArenaUI.hp(hp,hp_max),10 if compact else 11,muted,size.x,true)
	var bar_y: float=109 if compact else 137
	bar(Rect2(12,bar_y,size.x-24,4),clampf(hp/maxf(1,hp_max),0,1),Color("86e3a4"))
	write(Vector2(0,138 if compact else 174),"사망 · 배치 불가" if dead else status_text,10 if compact else 11,Color("e3a0a5") if dead else gold,size.x,true)
	if stars>0:
		for i in range(stars):
			var points:=PackedVector2Array();var at:=Vector2(size.x-15-i*13,38)
			for j in range(10):points.append(at+Vector2.from_angle(-PI/2+j*PI/5)*(6 if j%2==0 else 2.5))
			draw_colored_polygon(points,gold)

## The card's 시너지 centred on one line at `y` (its middle): each an emblem and its name.
## Too wide for the card: a size smaller, then the emblems alone (the names are on the info sheet).
func _synergy_line(y: float,font_size: int) -> void:
	var font: Font=ArenaUI.heading_font();var gap: float=5;var names: bool=true;var widths: Array=[];var r: float=0
	for fs in [font_size,font_size-1,-1]:
		names=fs>0;font_size=fs if names else font_size;r=font_size*.62 if names else 8.0;widths.clear()
		for key in synergies:widths.append(r*2+(3+font.get_string_size(SynergyCatalog.name_of(key),HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x if names else 0.0))
		if widths.reduce(func(a,b):return a+b,0.0)+gap*(widths.size()-1)<=size.x-6:break
	var x: float=(size.x-(widths.reduce(func(a,b):return a+b,0.0)+gap*(widths.size()-1)))*.5
	for i in range(synergies.size()):
		var key: StringName=synergies[i]
		SynergyCatalog.draw_badge(self,Vector2(x+r,y),r,key,not sold,font_size-2 if names else 9)
		if names:draw_string(font,Vector2(x+r*2+3,y+font_size*.36),SynergyCatalog.name_of(key),HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color(SynergyCatalog.color_of(key).lightened(.3),.5 if sold else 1.0))
		x+=widths[i]+gap
## 0.116.152 (recruit cards): the 시너지 stacked from `top`, each emblem (radius `r`) against the
## left edge and its name beside it. Returns the y below the last row.
func _synergy_column(top: float,r: float,font_size: int,x: float=5) -> float:
	var font: Font=ArenaUI.heading_font();var row: float=r*2+3
	for i in range(synergies.size()):
		var key: StringName=synergies[i];var y: float=top+r+i*row;var n: String=SynergyCatalog.name_of(key)
		SynergyCatalog.draw_badge(self,Vector2(x+r,y),r,key,not sold)
		# Measured in the font it is drawn in; a name still too long after shrinking is narrowed,
		# never drawn past the card's edge.
		var room: float=size.x-x-r*2-6;var fs: int=font_size
		while fs>8 and font.get_string_size(n,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>room:fs-=1
		var squeeze: float=minf(1,room/maxf(1,font.get_string_size(n,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x))
		draw_set_transform(Vector2(x+r*2+3,y+fs*.36),0,Vector2(squeeze,1))
		draw_string(font,Vector2.ZERO,n,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Color(SynergyCatalog.color_of(key).lightened(.3),.5 if sold else 1.0))
		draw_set_transform(Vector2.ZERO)
	return top+synergies.size()*row
## The unit's synergies as small emblems stacked downward from (x, y).
func _synergy_marks(x: float,y: float,faded: bool) -> void:
	var keys: Array=SynergyCatalog.of(type_id)
	for i in range(keys.size()):
		var at:=Vector2(x,y+i*14)
		draw_circle(at,7.5,Color(0,0,0,.45))
		SynergyCatalog.draw_badge(self,at,6.5,keys[i],not faded,8)
## Shop shelf tag in the top-left corner: 아이템 or 전략카드.
## Shop and reward cards. A strategy card is drawn as the card itself (StrategyCardArt, large) with
## the copies chip and price under it. An item: a tag row on top, the icon in its badge, the name
## (two lines), a short rule line, the effect text filling the rest, and the price / grade chip.
func _draw_product() -> void:
	var is_card: bool=slot_kind=="card"
	if is_card:
		# Strategy card product (shop, rewards, codex): the card itself, large, price chip under it.
		var bottom: float=44.0 if not price.is_empty() else 4.0
		# A chosen reward card is drawn lit (its selected state).
		StrategyCardArt.draw(self,Rect2(Vector2(3,3),Vector2(size.x-6,size.y-3-bottom)),kind,"selected" if has_meta("reward") and (selected or button_pressed) else "ready","",0,1)
		if copies>1:
			var cfont: Font=get_theme_default_font();var cw: float=cfont.get_string_size("×%d"%copies,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x+12
			var chip: StyleBoxFlat=ArenaUI.box(Color("3a2f18"),Color("c9a24a"));chip.set_corner_radius_all(6)
			draw_style_box(chip,Rect2(5,size.y-bottom-22,cw,17));write(Vector2(11,size.y-bottom-9),"×%d"%copies,11,ArenaUI.GOLD)
		if not price.is_empty():draw_price_chip(Rect2(size.x*.11,size.y-38,size.x*.78,32),"구매 완료")
		if sold:
			draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,.45))
			var band:=Rect2(Vector2(0,size.y*.4-12),Vector2(size.x,24));draw_rect(band,Color(0,0,0,.6))
			write(Vector2(0,band.get_center().y+5),"구매 완료",13,Color("c9d0e6"),size.x,true)
		return
	var accent: Color=rarity if rarity.a>0 else Color("8f9ab6")
	var dim: bool=sold
	var w: float=size.x;var font: Font=get_theme_default_font()
	# Tag row.
	var tag: String=tag_text if not tag_text.is_empty() else "아이템"
	var tw: float=font.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x+12
	var pill: StyleBoxFlat=ArenaUI.box(Color(accent,.22),Color(accent,.8));pill.set_corner_radius_all(6)
	draw_style_box(pill,Rect2(7,7,tw,15));write(Vector2(13,18.5),tag,9,accent.lightened(.45))
	if copies>1:
		var cw: float=font.get_string_size("×%d"%copies,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x+12
		var chip: StyleBoxFlat=ArenaUI.box(Color("3a2f18"),Color("c9a24a"));chip.set_corner_radius_all(6)
		draw_style_box(chip,Rect2(w-cw-7,7,cw,17));write(Vector2(w-cw-1,20),"×%d"%copies,11,ArenaUI.GOLD)
	# Art.
	var art_h: float=clampf(size.y*.27,46,72)
	var heading: Font=ArenaUI.heading_font();var name_size: int=14 if w>=110 else 13
	var lines: int=clampi(int(ceil(heading.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,name_size).x/maxf(1,w-14))),1,2)
	# A short card with only a name (rewards): the name keeps inside the card, the art gives way.
	var bare: bool=description.is_empty() and price.is_empty() and rule_text.is_empty()
	if bare:art_h=clampf(size.y-30-10-lines*(name_size+4),30,art_h)
	var art_c: Vector2=Vector2(w*.5,30+art_h*.5)
	if rarity.a>0:VfxArt.glow(self,art_c,art_h*.75,rarity,.25)
	draw_badge(art_c,art_h*.42,Color(accent,.9) if rarity.a>0 else ArenaUI.GOLD)
	ArenaIcon.draw(self,art_c,kind,art_h*.52,Color(1,1,1,.5 if dim else 1))
	# Name (up to two lines) and the rule line.
	var y: float=30+art_h+20
	if bare:y=minf(y,size.y-10-(lines-1)*(name_size+4))
	var name_color: Color=rarity.lightened(.3) if rarity.a>0 else Color("eef1fa")
	draw_multiline_string(heading,Vector2(7,y),title,HORIZONTAL_ALIGNMENT_CENTER,w-14,name_size,2,Color(name_color,.55 if dim else 1))
	y+=lines*(name_size+4)+2
	if not rule_text.is_empty():
		write(Vector2(6,y+2),rule_text,9,Color(accent.lightened(.35),.85),w-12,true);y+=14
	# Effect text in the space left above the chip.
	var bottom: float=size.y-(44 if not price.is_empty() else 10)
	var max_lines: int=mini(3,int((bottom-y)/13))
	if max_lines>0:draw_multiline_string(font,Vector2(10,y+8),description,HORIZONTAL_ALIGNMENT_CENTER,w-20,9,max_lines,Color(muted_text(),.45 if dim else .8))
	if not price.is_empty():draw_price_chip(Rect2(w*.11,size.y-38,w*.78,32),"구매 완료")
	if dim:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,.35))
		var band:=Rect2(Vector2(0,art_c.y-12),Vector2(w,24));draw_rect(band,Color(0,0,0,.6))
		write(Vector2(0,band.get_center().y+5),"구매 완료",13,Color("c9d0e6"),w,true)
func muted_text() -> Color:return Color("8e98b2")
func _shelf_tag(label: String,col: Color) -> void:
	var w: float=get_theme_default_font().get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x+8
	draw_style_box(ArenaUI.box(Color(col,.3),Color(col,.85)),Rect2(5,5,w,13));write(Vector2(9,15),label,8,col.lightened(.45))
## "◆◆◆ 희귀" pill centred on `y`.
func _rarity_line(y: float,dim: bool) -> void:
	var label: String=UnitRarity.label(type_id);var font: Font=get_theme_default_font();var col: Color=UnitRarity.color(type_id)
	var pips: float=UnitRarity.pips_width(type_id,3.4);var w: float=pips+5+font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
	var x: float=(size.x-w)*.5;var a: float=.5 if dim else 1.0
	draw_style_box(ArenaUI.box(Color(col,.14*a),Color(col,.55*a)),Rect2(x-7,y-8,w+14,16))
	UnitRarity.draw_pips(self,Vector2(x+2.7,y),type_id,3.4,dim)
	write(Vector2(x+pips+5,y+4),label,11,Color(col.lightened(.25),a))
## A short bright segment of light running around the selected card's border.
func _rim_light(radius: float,tint: Color=Color(0,0,0,0)) -> void:
	var light: Color=tint.lightened(.55) if tint.a>0 else Color(1,.95,.78)
	var rect:=Rect2(Vector2.ONE,size-Vector2.ONE*2);var head: float=Time.get_ticks_msec()/1000.0*.42
	var points:=PackedVector2Array();var colors:=PackedColorArray()
	for i in range(13):
		var k: float=i/12.0
		points.append(Motion.perimeter_point(rect,radius,head-.16*(1-k)));colors.append(Color(light,k*k*.95))
	draw_polyline_colors(points,colors,2.5,true)
## Turning-point ally chip: unit icon in a ring (gold and glowing when selected), HP bar, stance.
func _draw_tp_member() -> void:
	# Compact chip: icon ring, HP bar, and a small stance badge on the ring.
	var on: bool=button_pressed;var c:=Vector2(size.x*.5,22)
	if on:VfxArt.glow(self,c,30,ArenaUI.GOLD,.35)
	draw_circle(c,19,Color("0c1220"))
	UnitIcon.draw(self,Rect2(c-Vector2(17,17),Vector2(34,34)),type_id)
	draw_arc(c,19,0,TAU,40,ArenaUI.GOLD if on else Color("4a5680"),2.5 if on else 1.2,true)
	var w: float=size.x-12
	bar(Rect2(6,46,w,4),clampf(hp/maxf(1,hp_max),0,1),ArenaUI.HP)
	var badge:=c+Vector2(14,12)
	draw_circle(badge,7,Color("10182b"));draw_arc(badge,7,0,TAU,20,ArenaUI.GOLD if on else Color("5a6890"),1,true)
	ArenaIcon.draw(self,badge,kind,9,ArenaUI.GOLD if on else Color("c9d0e6"))
## Floor colour of each room kind on the tower map.
const ROOM_COLORS={"battle":"d9634f","miniboss":"ee9a3a","boss":"e8443c","recruit":"9f7ae6","shop":"4f9be0","blacksmith":"e3803f","rest":"4fb87a","hidden":"55607e"}
## A room on the tower map: a see-through dark grey round button, its icon with a soft glow in the
## icon's colour, and a name ribbon across the bottom. Unexplored rooms show "?"; cleared rooms keep their icon and get a check.
func _draw_dungeon_room() -> void:
	var active: bool=button_pressed or ArenaUI.is_held(self);var hidden: bool=kind=="hidden";var boss: bool=kind in ["boss","miniboss"]
	var base: Color=Color(ROOM_COLORS.get(kind,"3fb3ad"))
	if spent:base=base.lerp(Color("6b7280"),.6)
	var at:=Vector2(size.x*.5,size.y*.46);var r: float=minf(size.x,size.y*.92)*.46
	var ring: Color=ArenaUI.GOLD if active else TowerArt.STONE_LIT if not boss else base.lightened(.25)
	_dais(at,r,base,ring,boss,active,hidden)
	if locked:
		draw_circle(at,r*.62,Color(0,0,.04,.62))
		ArenaIcon.draw(self,at+Vector2(r*.03,r*.05),"locked",r*.7,Color("1f2342",.85));ArenaIcon.draw(self,at,"locked",r*.7,Color("f4ecd8"))
	var icon_at: Vector2=at+Vector2(0,-r*.16)
	# Painted room icons (.png) carry their own dark outline: drawn once and larger.
	var icon_kind: String={"battle":"room_battle","hidden":"room_hidden"}.get(kind,kind)
	var painted: bool=ArenaIcon.painted(icon_kind)
	VfxArt.glow(self,icon_at,r*1.2,icon_glow(icon_kind) if painted else base.lightened(.2),.95)
	if painted:ArenaIcon.draw(self,icon_at,icon_kind,r*1.55,Color.WHITE)
	else:
		ArenaIcon.draw(self,icon_at+Vector2(r*.03,r*.05),icon_kind,r*.68,Color("1f2342",.85))
		ArenaIcon.draw(self,icon_at,icon_kind,r*.68,Color.WHITE)
	# The name sits just under the icon, over the circle's lower edge.
	_ribbon(Vector2(at.x,at.y+r*.62+9),title,base,false)
	if sold:
		# Cleared: a green check while the room can still be entered, a grey one once it is spent.
		var tick: Color=Color("9aa3b5") if spent else ArenaUI.HP
		var stamp: Vector2=at+Vector2.from_angle(-PI*.25)*r*.86;draw_circle(stamp,9,Color("1d2333") if spent else Color("12301f"));draw_arc(stamp,9,0,TAU,20,tick,2,true)
		draw_polyline(PackedVector2Array([stamp+Vector2(-4.5,0),stamp+Vector2(-1,3.5),stamp+Vector2(5,-4)]),tick,2.2,true)
## Plain round button: one see-through dark grey-green circle, no rim, a soft glow when selected.
func _dais(at: Vector2,r: float,floor: Color,ring: Color,boss: bool,active: bool,unexplored: bool=false) -> void:
	if active:VfxArt.glow(self,at,r*1.6,Color.WHITE,.3)
	draw_circle(at,r,Color("3b5a22",.75 if active else .62))
## Glow colour of each painted room icon: the average of its bright, colourful pixels, made vivid.
static var icon_glows: Dictionary={}
static func icon_glow(kind: String) -> Color:
	if icon_glows.has(kind):return icon_glows[kind]
	var image: Image=ArenaIcon.texture(kind).get_image()
	if image.is_compressed():image.decompress()
	var sum:=Color(0,0,0,0);var weight: float=0
	for y in range(0,image.get_height(),4):
		for x in range(0,image.get_width(),4):
			var c: Color=image.get_pixel(x,y)
			if c.a<.8 or c.v<.35:continue
			var w: float=c.s*c.v;sum+=Color(c.r*w,c.g*w,c.b*w,0);weight+=w
	var glow: Color=Color.WHITE if weight<=0 else Color(sum.r/weight,sum.g/weight,sum.b/weight)
	glow=Color.from_hsv(glow.h,minf(glow.s*1.3,.85),1.0) if weight>0 else glow
	icon_glows[kind]=glow;return glow
## Name ribbon across the bottom of a dais.
func _ribbon(center: Vector2,text: String,color: Color,dim: bool) -> void:
	var font_size: int=10 if size.x<80 else 11
	var w: float=minf(size.x*1.7,get_theme_default_font().get_string_size(ArenaUI.plain(text),HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x+16)
	var plate:=Rect2(Vector2(center.x-w*.5,center.y-8),Vector2(w,16))
	var style: StyleBoxFlat=ArenaUI.box(Color("1d2333",.94),Color("1d2333",.94));style.set_corner_radius_all(8);style.set_border_width_all(0);draw_style_box(style,plate)
	write(Vector2(plate.position.x,plate.end.y-4),text,font_size,ArenaUI.MUTED if dim else Color.WHITE,plate.size.x,true)
## The stairway to the next floor: a gold dais with a spiral stair winding down into light.
func _draw_stairs() -> void:
	var pulse: float=.5+.5*sin(Time.get_ticks_msec()*.004);var at:=Vector2(size.x*.5,size.y*.46);var r: float=minf(size.x,size.y*.92)*.46
	VfxArt.glow(self,at,r*1.7,Color("ffd27a"),.25+.2*pulse)
	_dais(at,r,Color("3a3550"),Color("e3c27a"),false,false)
	var icon_at: Vector2=at+Vector2(0,-r*.16)
	VfxArt.glow(self,icon_at,r*1.2,Color("ffe3a0"),.95)
	ArenaIcon.draw(self,icon_at,"room_stairs",r*1.55,Color.WHITE)
	_ribbon(Vector2(at.x,at.y+r*.62+9),"다음 층  ▲",Color("e3c27a"),false)
	queue_redraw()
## A dead member's portrait carries the skull (사망 유닛).
func _dead_mark(portrait: Rect2) -> void:
	if not dead:return
	var side: float=portrait.size.x*.62
	ArenaIcon.draw(self,portrait.get_center(),"dead_unit",side,Color.WHITE)
