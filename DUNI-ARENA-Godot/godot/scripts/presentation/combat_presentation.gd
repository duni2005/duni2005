class_name CombatPresentation
extends Control
## Read-only replacement renderer. Domain Nodes are hidden, never paused/rewritten.
const MAX_EFFECTS=96
const MAX_NUMBERS=40
const FLAMETHROWER=preload("res://scripts/abilities/flamethrower_ability.gd")
const FROST=preload("res://scripts/abilities/frost_ability.gd")
const GOLEM=preload("res://scripts/abilities/golem_ability.gd")
const ZONE_COLORS={"blackhole":Color("a878f5"),"tankFire":Color("ff934f"),"ring":Color("ffd68a"),"healing":Color("6de3ad"),"holy":Color("ffeeb3"),"cosmic":Color("80b1ff"),"galaxy":Color("a0a1ff"),"discharge":Color("b8e7ff"),"griffinStorm":Color("9ff0d8"),"nebula":Color("b79cff")}
## A 시련 acted (TrialFx.ping): its wallet icon flashes.
signal trial_pinged(id: StringName)
var board: DeploymentBoard
var battle: BattleManager
var camera:=ArenaCameraController.new()
## Map size in arena units (ArenaMap) of the attached battle.
var map_side: float=800
var effects: Array[Dictionary]=[]
var numbers: Array[Dictionary]=[]
var previous: Dictionary={}
var event_total: int=0
var real_age: float=0
var end_age: float=0
var debug_enabled: bool=false
var feed: Array[String]=[]
var connected: bool=false
var generated: Dictionary={}
var particles:=VisualParticles.new()
var parent_transform:=Transform2D.IDENTITY
var flashes: Dictionary={}
## Hit shake per unit: {"age", "life", "amp", "dir"} (drawn offset only).
var shakes: Dictionary={}
# A presentation freeze reproduces impact punctuation without changing simulation/TP time.
var impact_remaining: float=0
var impact_cooldown: float=0
var visual_positions: Dictionary={}
var freeze_positions: Dictionary={}
var last_dt: float=0
var explosive_seen: Dictionary={}
var tracked_projectiles: Dictionary={}
var projectile_trails: Dictionary={}
var projectile_origins: Dictionary={}
var trail_tick: float=-1
var release_counts: Dictionary={}
var weapon_releases: Dictionary={}
var afterimages: Array[Dictionary]=[]
const MAX_AFTERIMAGES=48
## Element visuals: orbs of light / dark flying between units, and per-unit emitter clocks for
## the rising flames, smoke and poison plumes.
var orbs: Array[Dictionary]=[]
## End of the hero's grab + charge (HeroAbility GRAB + CHARGE), when the fist is thrown.
const FIST_CHARGE_END: float=.64
var emit_clock: Dictionary={}
## Element status damage numbers and badges (ElementEffects).
const STATUS_COLORS={&"burn":Color("ff9a52"),&"burn_spread":Color("ffb27a"),&"poison":Color("8fe36b"),&"frostbite":Color("a8e4ff"),&"chain_shock":Color("9fdcff"),&"erosion":Color("b48cff"),
	# Item damage (ItemEffects): small numbers like element statuses.
	&"chain_ring":Color("ffd27a"),&"bleed":Color("ff5a6a"),&"item_thorns":Color("d8b98a"),&"item_echo":Color("c49dff"),&"item_burst":Color("ffb46a"),&"item_storm":Color("bfe9ff"),&"item_execute":Color("efe6ff"),&"item_doll":Color("b48cd8"),&"item_star":Color("ffd27a"),
	&"item_spear":Color("ffcf8a"),&"item_splash":Color("e8d2b0"),&"item_thunder":Color("fff27a"),&"item_wave":Color("ffb36b"),&"item_spirit":Color("a8fff0"),&"item_dragon":Color("ff8a3d"),&"item_volcano":Color("ff6a2a"),&"item_slam":Color("e0c090")}
## 0.95 item visuals (icons over heads, item effects, lasting looks).
var item_fx: ItemFx
var hunter_fx:=HunterFx.new()
var steel_fx:=SteelFx.new()
## real_age when 게임 종료 단계 began (its name pops in large, then settles).
var endgame_seen: float=-99.0
var card_fx:=CardFx.new()
var kill_notices: Array[Dictionary]=[]
## Multi-kill (original spectator): kills within KILL_CHAIN_WINDOW battle seconds chain per killer.
const MULTI_KILL_NAMES=["","","더블 킬","트리플 킬","쿼드라 킬","펜타 킬","헥사 킬"]
const MULTI_KILL_COLORS=[Color.WHITE,Color.WHITE,Color("ffe28a"),Color("ffb45e"),Color("ff7a5a"),Color("ff5fa8"),Color("c58bff")]
const KILL_CHAIN_WINDOW: float=6
const BANNER_LIFE: float=2.6
var kill_streaks: Dictionary={}
var multi_banner: Dictionary={}
var multi_queue: Array[Dictionary]=[]
## Set when a KillFeed control shows the log outside the arena.
var external_kill_feed: bool=false
var cinematic:=BattleCinematicState.new()
var trans_active: bool=false
var trans_point:=Vector2.ZERO
var glow_layer: CombatGlowLayer
var field_layer: MagicFieldLayer
var abyss_layer: AbyssLayer
## Shader-drawn shockwaves, lightning and fire (ShaderFxLayer); false falls back to shapes.
var shader_fx: ShaderFxLayer
var use_shader_fx: bool=true
var ult_released: Dictionary={}
var ult_timers: Dictionary={}
var stance_marks:=StanceMarks.new()
## The moments of the battle's 시련.
var trial_fx:=TrialFx.new(self)
## The wallet 금괴 운반대 coins fly to (the tower's room HUD); none, they rise off the field.
var wallet: WalletBar
## Buff windows opened by an ultimate; the unit wears a rising aura in its ink colour meanwhile.
const EMPOWERED_STATES=["guardianUltTime","paladinBlessingTime","mirrorReflectTime","sniperBurstReady","tankFlameReady"]
func impact_pause(milliseconds: int) -> void:
	if impact_cooldown>0:return
	impact_remaining=milliseconds/1000.0;impact_cooldown=.16;freeze_positions=visual_positions.duplicate()

var ground_layer: Control
class GroundLayer extends Control:
	var host
	var light: FieldLight
	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE;clip_contents=true;show_behind_parent=true;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		light=FieldLight.new();add_child(light)
	func _process(_dt: float) -> void:
		queue_redraw()
		var in_battle: bool=host!=null and is_instance_valid(host.battle) and host.board!=null
		# Placing: the light is not cut to the board's square (the field shows past it).
		clip_contents=in_battle
		# Placing: the sunlight follows the zoomable board view, lined up with the scenery's.
		light.reach=ArenaFloor.MARGIN if in_battle else 0.0
		if in_battle:light.set_view(host.ground_transform(),host.map_side)
		elif host!=null and host.board!=null and host.board.editing:
			var b=host.board;var rect: Rect2=b.board_rect();var side: float=b.floor_side()
			light.set_view(Transform2D(0,Vector2.ONE*rect.size.x/ArenaMap.BOARD,0,rect.position)*b.edit_transform()*Transform2D(0,Vector2.ONE*ArenaMap.BOARD/side,0,Vector2.ZERO),side)
	func _draw() -> void:
		if host==null or not is_instance_valid(host.battle) or host.board==null:return
		host.draw_ground(self)
## Floor, surroundings and the turning-point tint (drawn by the clipped GroundLayer).
func ground_transform() -> Transform2D:
	var rect: Rect2=board.board_rect()
	return Transform2D(0,Vector2.ONE*rect.size.x/camera.view,0,rect.position)*camera.transform()
func draw_ground(c: CanvasItem) -> void:
	map_side=ArenaMap.SIDES[battle.map];camera.side=map_side;camera.view=ArenaMap.VIEWS[battle.map]
	var rect: Rect2=board.board_rect();var factor: float=rect.size.x/camera.view
	c.draw_set_transform(rect.position,0,Vector2.ONE*factor)
	c.draw_rect(Rect2(0,0,camera.view,camera.view),Color("101a26"))
	c.draw_set_transform_matrix(ground_transform())
	VisualShapes.arena(c,ArenaFloor.MARGIN,map_side)
	if battle.clock.state in [BattleClock.State.TURNING_SLOWDOWN,BattleClock.State.TURNING_PAUSED]:
		# Turning point tint lies on the ground only; units stay at full brightness.
		var t: float=clampf(battle.clock.slowdown_elapsed/2,0,1)
		c.draw_rect(Rect2(0,0,map_side,map_side),Color(.09,.15,.12,.19*t))
		for edge in range(10):c.draw_rect(Rect2(edge*8,edge*8,map_side-edge*16,map_side-edge*16),Color(0,.03,.025,.025*t),false,8)
		for x in range(80,int(map_side),80):c.draw_line(Vector2(x,20),Vector2(x,map_side-20),Color(.7,.8,.6,.07*t),1)
func _ready() -> void:
	# Units and effects near the field's edge stay whole (no clipping at the board's rect).
	mouse_filter=Control.MOUSE_FILTER_IGNORE;clip_contents=false;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The ground (floor and its surroundings) stays inside the board, behind everything else, so the
	# screen's header and HUD above the field are never painted over.
	ground_layer=GroundLayer.new();ground_layer.host=self;add_child(ground_layer)
	abyss_layer=AbyssLayer.new();add_child(abyss_layer)
	field_layer=MagicFieldLayer.new();add_child(field_layer)
	shader_fx=ShaderFxLayer.new();shader_fx.flare=hole_flare;add_child(shader_fx)
	glow_layer=CombatGlowLayer.new();glow_layer.host=self;add_child(glow_layer)
	bar_overlay=BarOverlay.new();bar_overlay.host=self;add_child(bar_overlay)
	if GameSettings.shader_effects:ShaderFxLayer.warm.call_deferred(self)
	if item_fx==null:item_fx=ItemFx.new(self)
func attach(value: BattleManager) -> void:
	cleanup();battle=value
	if item_fx==null:item_fx=ItemFx.new(self)
	item_fx.clear()
	# 설정 · 셰이더 이펙트 off: shapes instead of shader effects.
	if not GameSettings.shader_effects:use_shader_fx=false
	if not is_instance_valid(battle):return
	battle.aftermath_enabled=true
	map_side=ArenaMap.SIDES[battle.map];camera.side=map_side;camera.view=ArenaMap.VIEWS[battle.map];camera.reset()
	show()
	battle.hide()
	battle.damage_resolver.damage_resolved.connect(_damage)
	battle.unit_died.connect(_death)
	battle.battle_finalizing.connect(_prepare_ending)
	connected=true
	for u in battle.units:release_counts[u.battle_id]=u.combat.attacks_released;previous[u.battle_id]={"hp":u.current_hp,"shield":u.shield_hp,"stun":u.stun_remaining,"inv":u.invincible_remaining}
func cleanup() -> void:
	if connected and is_instance_valid(battle):
		if battle.damage_resolver.damage_resolved.is_connected(_damage):battle.damage_resolver.damage_resolved.disconnect(_damage)
		if battle.unit_died.is_connected(_death):battle.unit_died.disconnect(_death)
		if battle.battle_finalizing.is_connected(_prepare_ending):battle.battle_finalizing.disconnect(_prepare_ending)
	cinematic=BattleCinematicState.new()
	kill_notices.clear();kill_streaks.clear();multi_banner.clear();multi_queue.clear()
	if is_instance_valid(bar_overlay):bar_overlay.queue_redraw()
	connected=false;battle=null;effects.clear();numbers.clear();previous.clear();feed.clear();event_total=0;end_age=0;camera.reset();particles.clear();flashes.clear();visual_positions.clear();freeze_positions.clear();impact_remaining=0;trans_active=false;explosive_seen.clear();tracked_projectiles.clear();projectile_trails.clear();projectile_origins.clear();release_counts.clear();weapon_releases.clear();ult_released.clear();ult_timers.clear();afterimages.clear();orbs.clear();emit_clock.clear();trail_tick=-1;queue_redraw()
	if is_instance_valid(glow_layer):glow_layer.queue_redraw()
	if is_instance_valid(field_layer):field_layer.clear()
	if is_instance_valid(abyss_layer):abyss_layer.clear()
	if is_instance_valid(shader_fx):shader_fx.clear()
	trial_fx.clear()
## Effects that bring their own particles (no default burst where they are added).
const QUIET_EFFECTS: Array = ["santa_sleigh","santa_snowfall","gift_fall","gift_text","gift_mark","frost_patch","snow_gather","sol_bloom","sol_wave","sol_pillar","sol_claw"]
const SANTA_AWAY: float = 3.2 # SantaAbility.AWAY_TIME
const GIFT_LABELS: Dictionary = {"mid":"얼음 피해","high":"큰 얼음 피해!","stun":"기절 6초","drain":"궁극기 초기화","root":"속박 10초","weak":"받는 피해 +50%","heal20":"HP +20%","heal30":"HP +30%","ult_full":"궁극기 충전","ult_half":"궁극기 +50%","power":"공격력 +50%"}
## Where the sleigh is at progress t (0..1) of Santa's absence: a long arc across the sky.
static func sleigh_point(t: float) -> Vector2:return Vector2(-200+1200*t,190+110*sin(t*PI*1.4))
func _star(at: Vector2,r: float,turn: float,color: Color) -> void:
	var pts:=PackedVector2Array()
	for k in range(10):pts.append(at+Vector2.from_angle(turn+k*PI/5-PI*.5)*(r if k%2==0 else r*.45))
	draw_colored_polygon(pts,color)
## 가위바위보 승부: each duelist pumps a fist over its head ("가위, 바위, 보!"), then both throw
## their hands; the winner's glows gold, the loser's dims under a red cross.
func _rps_hands(u: BattleUnit,p: Vector2,s: float) -> void:
	var d: Dictionary=u.duel;var mine: bool=String(d.get("master",""))==u.actor_id()
	var at: Vector2=p+Vector2(0,-64)*s;var time: float=float(d.get("time",0))
	if not bool(d.get("resolved",false)) or not d.has("ms"):
		var bob: float=absf(sin(time*PI*1.75))*10
		_rps_hand(at+Vector2(0,-bob),0,1.0,Color(1,1,1,1))
		if mine:
			var words: Array=["가위","바위","보!"];var w: String=words[mini(2,int(time/.58))]
			MirrorView.begin(self,at.x)
			draw_string_outline(ThemeDB.fallback_font,at+Vector2(-40,-26),w,HORIZONTAL_ALIGNMENT_CENTER,80,15,4,Color(0,0,0,.8))
			draw_string(ThemeDB.fallback_font,at+Vector2(-40,-26),w,HORIZONTAL_ALIGNMENT_CENTER,80,15,Color("ffe6a0"))
			MirrorView.end(self)
		return
	var hand: int=int(d.ms) if mine else int(d.ts);var other: int=int(d.ts) if mine else int(d.ms)
	var won: bool=(hand-other+3)%3==1;var lost: bool=(other-hand+3)%3==1
	var pop: float=1+.35*maxf(0,1-(time-1.7)*6)
	if won:VfxArt.glow(self,at,30,Color("ffd65c"),.6)
	_rps_hand(at,hand,pop,Color(1,1,1,1) if not lost else Color(.6,.6,.65,1))
	if lost:
		draw_line(at+Vector2(-12,-12),at+Vector2(12,12),Color("ff5a5a"),3.5,VfxArt.aa);draw_line(at+Vector2(12,-12),at+Vector2(-12,12),Color("ff5a5a"),3.5,VfxArt.aa)
## A hand: 0 rock ✊, 1 paper 🖐, 2 scissors 👆 (emoji art, assets/ui/rps).
const RPS_HANDS: Array = [preload("res://assets/ui/rps/rock.png"), preload("res://assets/ui/rps/paper.png"), preload("res://assets/ui/rps/scissors.png")]
func _rps_hand(at: Vector2,kind: int,k: float,tint: Color) -> void:
	var size: float=30*k
	draw_texture_rect(RPS_HANDS[clampi(kind,0,2)],Rect2(at-Vector2(size,size)*.5,Vector2(size,size)),false,tint)
## Seconds since Santa left, or -1 once Santa is back (the sleigh and gifts then stop drawing).
func _santa_clock(id: int) -> float:
	for v in battle.units:
		if v.battle_id==id:return v.state_value("santaClock") if v.state_value("santaAway")>0 else -1.0
	return -1.0
## The giant snowball rolling ahead of the snowman: a shaded white ball with turning streaks.
func _draw_snowball(u: BattleUnit) -> void:
	var ball: Dictionary=u.character_specific_state.snowball
	var at: Vector2=Vector2(float(ball.x),float(ball.y));var dir: Vector2=Vector2.from_angle(float(ball.angle))
	var r: float=(34+22*clampf(float(ball.get("rolled",0))/600.0,0,1))*u.combat_scale()
	# The packed-snow track it leaves behind, widening as the ball grows.
	var start: Vector2=Vector2(float(ball.get("sx",at.x)),float(ball.get("sy",at.y)))
	if start.distance_to(at)>4:
		draw_line(start,at,Color("eaf6ff",.28),r*1.5,VfxArt.aa);draw_line(start,at,Color("ffffff",.3),r*.7,VfxArt.aa)
		var side: Vector2=dir.orthogonal()*r*.78
		draw_line(start+side*.6,at+side,Color("cfe6f5",.5),2,VfxArt.aa);draw_line(start-side*.6,at-side,Color("cfe6f5",.5),2,VfxArt.aa)
	# Speed streaks and a snow spray at the back.
	for k in range(7):
		var off: Vector2=dir.orthogonal()*(k-3)*r*.28
		draw_line(at-dir*r*(1.1+fmod(k*.37,.4))+off,at-dir*r*(1.9+fmod(k*.53,.6))+off,Color("ffffff",.45),2,VfxArt.aa)
	for k in range(6):draw_circle(at-dir*(r*.6+k*14),r*(.5-k*.06),Color("eaf6ff",.22-k*.03))
	draw_set_transform_matrix(parent_transform*Transform2D(0,Vector2(1,.35),0,at+Vector2(0,r*.75)));draw_circle(Vector2.ZERO,r*1.05,Color(0,0,0,.22));draw_set_transform_matrix(parent_transform)
	draw_circle(at,r,Color("eef7fd"))
	draw_circle(at+Vector2(r*.18,r*.2),r*.82,Color("dcecf6"))
	draw_circle(at+Vector2(-r*.25,-r*.3),r*.55,Color("ffffff"))
	# Lumps of snow and bits of ice packed into the surface turn with the roll.
	var spin: float=float(ball.get("rolled",0))/maxf(8,r)
	for k in range(7):
		var a: float=spin+k*TAU/7;var q: Vector2=at+Vector2.from_angle(a)*r*(.5+.3*fmod(k*.618,1.0))
		if cos(a-dir.angle()-PI*.5)<-.2:continue
		draw_circle(q,r*(.1+.05*fmod(k*.37,1.0)),Color("c4dcec") if k%3 else Color("9fd8f0"))
	for k in range(4):
		var a: float=spin+k*TAU/4
		VfxArt.arc(self,at,r*.62,a,a+.8,10,Color("b8d6ea",.8),3,VfxArt.aa)
	VfxArt.arc(self,at,r,0,TAU,40,Color("9fc3dc"),3,VfxArt.aa)
	VfxArt.glow(self,at,r*1.5,Color("dff4ff"),.3)
	# Anyone caught is packed into the front of the ball.
	for id in ball.get("hit",[]):
		for v in battle.units:
			if v.battle_id==int(id) and v.alive:
				for k in range(5):draw_circle(v.position+Vector2.from_angle(k*TAU/5+.4)*16,7,Color("ffffff",.8))
## A striped sunflower seed (햄스터).
func _seed(at: Vector2,k: float,angle: float) -> void:
	var outer:=PackedVector2Array();var inner:=PackedVector2Array()
	for i in range(12):
		var q: float=i*TAU/12;outer.append(at+Vector2(cos(q)*9*k,sin(q)*5*k).rotated(angle));inner.append(at+Vector2(cos(q)*7*k,sin(q)*3.4*k).rotated(angle))
	draw_colored_polygon(outer,Color("17171c"));draw_colored_polygon(inner,Color("4a4a54"))
	for s in [-1.4,0.0,1.4]:draw_line(at+Vector2(-6*k,s*k).rotated(angle),at+Vector2(6*k,s*.8*k).rotated(angle),Color("e6e6ee"),1.2)
## A small spinning gold coin (고블린).
func _coin(at: Vector2,r: float,alpha: float) -> void:
	var squash: float=absf(cos(real_age*9+at.x*.05))*.7+.3
	var pts:=PackedVector2Array()
	for i in range(12):pts.append(at+Vector2(cos(i*TAU/12)*r*squash,sin(i*TAU/12)*r))
	draw_colored_polygon(pts,Color("b07a1a",alpha));draw_circle(at,r*.62,Color("ffd24a",alpha) if squash>.5 else Color("e0a830",alpha))
	draw_circle(at+Vector2(-r*.25*squash,-r*.3),r*.2,Color("fff6c8",alpha))
## One tapered claw scratch from a to b (thick in the middle, pointed at both ends).
func _claw_mark(a: Vector2,b: Vector2,nrm: Vector2,width: float,color: Color,alpha: float) -> void:
	if alpha<=0 or a.distance_to(b)<1:return
	var pts:=PackedVector2Array()
	for i in range(9):pts.append(a.lerp(b,i/8.0)+nrm*width*sin(i/8.0*PI))
	for i in range(8,-1,-1):pts.append(a.lerp(b,i/8.0)-nrm*width*.35*sin(i/8.0*PI))
	draw_colored_polygon(pts,Color(color,alpha))
func add_effect(kind: String,point: Vector2,color: Color=Color.WHITE,radius: float=28,life: float=.45,direction: float=0) -> void:
	if not point.is_finite():return
	if effects.size()>=MAX_EFFECTS:effects.pop_front()
	effects.append({"kind":kind,"point":point,"color":color,"radius":radius,"life":life,"age":0.0,"tilt":randf_range(-.35,.35),"spin_at":randf()*TAU,"spin":randf_range(-2.5,2.5)})
	effects[-1]["angle"]=direction
	generated[kind]=int(generated.get(kind,0))+1
	if kind in QUIET_EFFECTS:return
	var strong: bool=kind in ["explosion","ultimate","clash","death","shield_break"]
	var style: String="shard" if kind in ["reflect","shield_break"] else "heal" if kind in ["heal","vigor_totem"] else "spark"
	particles.burst(point,color,24 if strong else 5 if kind in ["hit","critical"] else 7,260 if strong else 220 if kind in ["hit","critical"] else 120,direction,style,strong)
	if kind=="explosion":
		particles.burst(point,Color("ffbf72"),14,210,direction,"ember",true)
		particles.burst(point,color,7,55,direction,"smoke",true)
	elif kind in ["ultimate","transcendence"]:particles.burst(point,color,16,100,direction,"mote",true)
	if kind in ["parry_success","warrior_parry"]:effects[-1].radius=44;effects[-1].life=.45;impact_pause(70);camera.impact(4,point)
	elif kind=="clash":effects[-1].radius=150;effects[-1].life=.36;impact_pause(80);camera.impact(8,point)
	elif kind=="critical":effects[-1].life=.2;impact_pause(60);camera.impact(5,point);particles.burst(point,Color("fff0b0"),6,300,direction,"spark",true)
	elif kind=="hit":effects[-1].life=.14;impact_pause(35)
	elif kind=="projectile_hit":effects[-1].life=.14
	elif kind=="explosion":impact_pause(80);camera.impact(9,point)
	elif kind=="ultimate":camera.impact(10,point)

## `extra`: "counter" (a 카운터 시련 cut it: smaller, with that trial's cracked shield when "mark"),
## "icon" (시련 피해: a small trial icon), "small".
func number(kind: String,point: Vector2,value: float,color: Color,actor: int,extra: Dictionary={}) -> void:
	if value<=0:return
	# 피해량 표시 off: damage numbers go, heals still show.
	if not GameSettings.damage_numbers and kind!="heal":return
	for n in numbers:
		if n.actor==actor and n.kind==kind and float(n.age)<.12 and n.get("counter",&"")==extra.get("counter",&"") and n.get("icon","")==extra.get("icon",""):
			n.value+=value;n.mark=n.get("mark",false) or extra.get("mark",false);return
	if numbers.size()>=MAX_NUMBERS:numbers.pop_front()
	var entry: Dictionary={"kind":kind,"point":point,"value":value,"color":color,"actor":actor,"age":0.0}
	entry.merge(extra)
	numbers.append(entry)
func _explosion_once(key: int,point: Vector2,radius: float) -> void:
	if explosive_seen.has(key):return
	if explosive_seen.size()>=256:explosive_seen.erase(explosive_seen.keys()[0])
	explosive_seen[key]=true;add_effect("explosion",point,Color("ffbc75"),radius,.48)
	# A real blast: a billowing fireball that rolls up into smoke, a pressure ring, debris and
	# embers thrown out, and a scorch mark left on the ground.
	add_effect("fireball",point,Color("ff8a3d"),radius,1.1,randf()*TAU)
	add_effect("scorch",point,Color("2a1a12"),radius*.62,3.2,randf()*TAU)
	if use_shader_fx:shader_fx.shock(point,radius*1.1,.55,Color("ffb057"))
	particles.burst(point,Color("4a3326"),int(10+radius/12),radius*3.4,0,"shard",true)
	particles.burst(point,Color("ffb347"),int(12+radius/10),radius*3.0,0,"ember",true)
	particles.burst(point,Color("5a4a42"),int(6+radius/20),radius*.9,-PI*.5,"smoke",true)
	camera.impact(minf(14,4+radius/16),point)
func _departed_projectile(reference: WeakRef) -> void:
	var p=reference.get_ref()
	if p==null or not is_instance_valid(battle) or not is_instance_valid(p.source) or p.source.battle!=battle:return
	tracked_projectiles.erase(p.projectile_id)
	if p.metadata.get("detonated",false):_explosion_once(p.projectile_id,p.position,float(p.metadata.get("blast_radius",120)))
func _damage(source,target,out: DamageOutcome) -> void:
	if is_instance_valid(source) and is_instance_valid(battle):
		for p in battle.projectiles:
			if p.source!=source:continue
			if p.metadata.get("detonated",false):_explosion_once(p.projectile_id,p.position,float(p.metadata.get("blast_radius",120)))
			elif source.data.type_id==2 and p.live and p.kind.is_empty() and p.attack_instance!=null and p.attack_instance.hit_ids.has(target.battle_id):_explosion_once(p.projectile_id,p.position,110*float(p.metadata.get("scale",1)))
	# 카운터 시련: a smaller number, the trial's reaction and (limited) its cracked shield.
	var cut: Dictionary={}
	if out.trial_counter!=&"" and out.hp_damage+out.shield_absorbed>0:
		cut={"counter":out.trial_counter,"mark":trial_fx.blocked(target,out.trial_counter,(target.position-source.position).angle() if is_instance_valid(source) else -PI*.5)}
	if out.status!=&"":
		if out.hp_damage>0:number("status",target.position,out.hp_damage,STATUS_COLORS.get(out.status,Color.WHITE),target.battle_id,cut)
		if out.status==&"chain_shock" and out.hp_damage>0:flashes[target.battle_id]=.1
		match out.status:
			&"burn":particles.burst(target.position,Color("ff9a52"),3,90,-PI/2,"flame",false)
			&"poison":particles.burst(target.position,Color("2f6b2a"),3,40,0,"plume",false);particles.burst(target.position,Color("8fe36b"),3,80,-PI/2,"mote",false)
			&"erosion":particles.burst(target.position,Color("a777ff"),7,200,0,"shard",true);particles.burst(target.position,Color("2a1840"),3,40,0,"plume",false)
			&"frostbite":particles.burst(target.position,Color("d9f4ff"),7,200,0,"shard",true)
		return
	if out.ignored:add_effect("gift_text",target.position+Vector2(0,-40),Color("bfe6ff"),0,.7);effects[-1]["text"]="무시"
	if out.hp_damage>0:
		flashes[target.battle_id]=.15
		var hit_dir: Vector2=(target.position-source.position).normalized() if is_instance_valid(source) and source.position.distance_to(target.position)>1 else Vector2.RIGHT
		shakes[target.battle_id]={"age":0.0,"life":.3 if out.critical else .22,"amp":(17.0 if out.critical else 10.0)*target.combat_scale(),"dir":hit_dir}
		# 홀리우드's vines strike up from the ground, not from where it stands.
		var from_ground: bool=is_instance_valid(source) and source.data.type_id==CharacterCatalog.HOLLYWOOD
		add_effect("critical" if out.critical else "hit",target.position,ArenaUI.GOLD if out.critical else AttackVisuals.ink(source.data.type_id) if is_instance_valid(source) else Color("fff3d1"),95 if out.critical else 28,.32 if out.critical else .24,(target.position-source.position).angle() if is_instance_valid(source) else 0)
		effects[-1]["angle"]=-PI*.5 if from_ground else (target.position-source.position).angle() if is_instance_valid(source) else 0
		number("critical" if out.critical else "damage",target.position,out.hp_damage,ArenaUI.GOLD if out.critical else Color.WHITE,target.battle_id,cut)
		camera.impact(5 if out.critical else 2,target.position)
	if out.ultimate and (out.hp_damage>0 or out.shield_absorbed>0) and is_instance_valid(source) and real_age-float(ult_timers.get("hit%d"%target.battle_id,-1.0))>.12:
		ult_timers["hit%d"%target.battle_id]=real_age
		var ink: Color=AttackVisuals.ink(source.data.type_id);var angle: float=-PI*.5 if source.data.type_id==CharacterCatalog.HOLLYWOOD else (target.position-source.position).angle()
		add_effect("ult_hit",target.position,ink,110*target.combat_scale(),.4,angle)
		particles.burst(target.position,ink,12,320,angle,"spark",true);particles.burst(target.position,Color("fff3d6"),5,220,angle,"shard",true)
		impact_pause(50);camera.impact(5,target.position)
	if out.shield_absorbed>0:
		add_effect("shield_hit",target.position,Color("7bd9ff"),32);number("shield",target.position,out.shield_absorbed,Color("7bd9ff"),target.battle_id)
		if target.shield_hp<=0:add_effect("shield_break",target.position,Color("7bd9ff"),48)
	if out.reflected_damage>0:add_effect("reflect",target.position,Color("ff90ce"),40)
	if is_instance_valid(source) and source.data.attack_profile.kind==AttackData.Kind.PROJECTILE:add_effect("projectile_hit",target.position,source.team_color(),18)
func _death(u,source) -> void:
	# A guard taken back by 왕실 전사 leaves no death show or notice (royal_absorb draws it).
	if u.state_value("royalAbsorbed")>0 or u.state_value("beastGone")>0 or u.has_meta("jet_offered"):return
	if not battle.trials.is_empty():trial_fx.death(u)
	if u.data.type_id==13 and u.state_value("bomberFuse",1)<=0:_explosion_once(-u.battle_id,u.position,165*u.combat_scale())
	add_effect("death",u.position,u.team_color(),115*u.combat_scale(),.72)
	effects[-1]["type"]=u.data.type_id;effects[-1]["scale"]=u.combat_scale()
	if SynergyCatalog.flare_step(u)>0:effects[-1]["leaps"]=true
	particles.burst(u.position,u.team_color(),52,380,0,"shard",true)
	# 거울 분신: it shatters without a kill notice.
	if u.character_specific_state.has("mirrorOf"):particles.burst(u.position,Color("a8fff0") if u.character_specific_state.has("spiritOf") else Color("e8eef8"),20,220,0,"mote" if u.character_specific_state.has("spiritOf") else "shard",true);return
	feed.push_front("%s %s 사망"%["아군" if u.original_team==battle.view_team else "적",u.data.display_name])
	if feed.size()>3:feed.pop_back()
	var killer: bool=is_instance_valid(source) and source!=u
	kill_notices.push_front({"age":0.0,"target":u.data.type_id,"target_name":u.data.display_name,"target_color":u.team_color(),"source":source.data.type_id if killer else -1,"source_name":source.data.display_name if killer else "","source_color":source.team_color() if killer else Color("a9c9f0"),"team":u.original_team})
	if kill_notices.size()>3:kill_notices.pop_back()
	_count_kill(u,source if killer else null)
	if u.original_team!=battle.view_team:camera.focus(u.position,.5)
	# The final-kill close-up only for the kill that decides the battle: with three or more
	# teams, wiping out one team (even team 1) leaves the others still fighting.
	var left: Dictionary={}
	for v in battle.units:
		if v.alive:left[v.original_team]=true
	# 신앙 부름: a side whose 사도 is gathering (or about to join) is still in the fight — no close-up.
	for team in battle.synergy_tiers:
		if SynergyCatalog.gathering(battle,int(team)):left[int(team)]=true
	for row in battle.spawn_queue:
		if row.state.has("apostle") and is_instance_valid(row.source):left[row.source.original_team]=true
	var multi: bool=battle.custom_mode or not battle.team_colors.is_empty()
	if left.size()<=1 and (u.original_team!=battle.view_team or multi) and not left.has(u.original_team):add_effect("final_kill",u.position,ArenaUI.GOLD,150,1);camera.impact(9,u.position);impact_pause(80);camera.finish(u.position)
func _count_kill(victim,source) -> void:
	kill_streaks.erase(victim.actor_id())
	if source==null or not source.alive:return
	# 0.116.151: 소환수 are not part of kill streaks, as killer or as victim.
	if source.data.type_id in CharacterCatalog.SUMMON_TYPES or victim.data.type_id in CharacterCatalog.SUMMON_TYPES:return
	# 슬라임 (and 분열 시련): only the last of a split family counts toward a kill streak.
	if TrialEffects.family_alive(victim):return
	var previous: Dictionary=kill_streaks.get(source.actor_id(),{})
	var count: int=int(previous.count)+1 if not previous.is_empty() and battle.clock.elapsed-float(previous.last)<=KILL_CHAIN_WINDOW else 1
	kill_streaks[source.actor_id()]={"count":count,"last":battle.clock.elapsed}
	if count<2:return
	var item: Dictionary={"actor":source.actor_id(),"type":source.data.type_id,"name":source.data.display_name,"color":source.team_color(),"count":mini(6,count),"age":0.0}
	# A killer's own banner upgrades in place; another killer waits its turn.
	if multi_banner.is_empty() or multi_banner.actor==item.actor:multi_banner=item;return
	for waiting in multi_queue:
		if waiting.actor==item.actor:waiting.count=item.count;return
	multi_queue.append(item)
## Multi-kill banner: a ribbon that snaps open across the upper field with the killer's portrait,
## the streak name, a shine sweep and one pip per kill.
func _draw_multi_kill(rect: Rect2) -> void:
	if multi_banner.is_empty():return
	var age: float=float(multi_banner.age);var level: int=int(multi_banner.count)
	var enter: float=clampf(age/.22,0,1);var alpha: float=minf(clampf(age/.1,0,1),clampf((BANNER_LIFE-age)/.45,0,1))
	var color: Color=MULTI_KILL_COLORS[level];var team: Color=multi_banner.color
	var font: Font=ArenaUI.heading_font();var text: String=MULTI_KILL_NAMES[level]
	var size: float=clampf(rect.size.x*.05,15,24);var text_w: float=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,int(size)).x
	var icon: float=size*1.4;var band_h: float=size*1.7;var band_w: float=text_w+icon+size*1.6
	var center:=Vector2(rect.get_center().x,rect.position.y+clampf(rect.size.y*.24,90,180))
	var half: float=band_w*.5*(1-pow(1-enter,3));var tip: float=band_h*.42;var top: float=center.y-band_h*.5;var bottom: float=center.y+band_h*.5
	VfxArt.glow(self,center,band_w*.65,color,.2*alpha,.5)
	var band:=PackedVector2Array([Vector2(center.x-half-tip,center.y),Vector2(center.x-half,top),Vector2(center.x+half,top),Vector2(center.x+half+tip,center.y),Vector2(center.x+half,bottom),Vector2(center.x-half,bottom)])
	var dark:=Color(.06,.04,.09,.94*alpha);var lit:=Color(color.darkened(.62),.94*alpha)
	draw_polygon(band,PackedColorArray([Color(lit,lit.a*.8),dark,dark,Color(lit,lit.a*.8),lit,lit]))
	var outline:=band.duplicate();outline.append(band[0]);draw_polyline(outline,Color(color,.9*alpha),2,VfxArt.aa)
	draw_line(Vector2(center.x-half,top+3),Vector2(center.x+half,top+3),Color(1,1,1,.14*alpha),1)
	if enter<1:return
	# A shine sweeps across once the ribbon is open.
	var k: float=clampf((age-.22)/.45,0,1)
	if k>0 and k<1:
		var x: float=lerpf(center.x-half,center.x+half-band_h*.4,k)
		draw_colored_polygon(PackedVector2Array([Vector2(x+band_h*.25,top+2),Vector2(x+band_h*.45,top+2),Vector2(x+band_h*.2,bottom-2),Vector2(x,bottom-2)]),Color(1,1,1,.22*(1-k)*alpha))
	var portrait:=Vector2(center.x-half+icon*.5+size*.25,center.y)
	draw_circle(portrait,icon*.56,Color("0b0f1a",alpha));UnitIcon.draw_team(self,Rect2(portrait-Vector2.ONE*icon*.5,Vector2.ONE*icon),int(multi_banner.type),team,alpha)
	var pop: float=1+(1-clampf((age-.22)/.25,0,1))*.15;var text_x: float=portrait.x+icon*.5+size*.35+text_w*.5
	draw_set_transform(Vector2(text_x,center.y),0,Vector2.ONE*pop)
	draw_string_outline(font,Vector2(-text_w*.5,size*.36),text,HORIZONTAL_ALIGNMENT_LEFT,-1,int(size),4,Color(.06,.03,.02,.9*alpha))
	draw_string(font,Vector2(-text_w*.5,size*.36),text,HORIZONTAL_ALIGNMENT_LEFT,-1,int(size),Color(color.lightened(.45),alpha))
	draw_set_transform(Vector2.ZERO)
	# Killer name above, one pip per kill below.
	var name: String=String(multi_banner.name)
	draw_string_outline(font,Vector2(center.x-120,top-6),name,HORIZONTAL_ALIGNMENT_CENTER,240,11,4,Color(0,0,0,.75*alpha))
	draw_string(font,Vector2(center.x-120,top-6),name,HORIZONTAL_ALIGNMENT_CENTER,240,11,Color(team.lightened(.45),alpha))
	var pip: float=3.5;var start: float=center.x-(level-1)*pip*1.6
	for i in range(level):
		var at:=Vector2(start+i*pip*3.2,bottom+pip+4)
		draw_colored_polygon(PackedVector2Array([at+Vector2(0,-pip),at+Vector2(pip,0),at+Vector2(0,pip),at+Vector2(-pip,0)]),Color(color.lightened(.3),alpha))
func _age_banner(dt: float) -> void:
	if multi_banner.is_empty():return
	multi_banner.age=float(multi_banner.age)+maxf(0,dt)
	if multi_banner.age>=BANNER_LIFE:multi_banner=multi_queue.pop_front() if not multi_queue.is_empty() else {}
func _prepare_ending(reason: BattleEndReason.Value) -> void:
	if cinematic.started or not is_instance_valid(battle):return
	var rows: Array[Dictionary]=[];var arrows: Array[Dictionary]=[]
	for echo in afterimages:
		var alpha: float=(1-float(echo.age)/float(echo.life))*.22
		draw_texture_rect(UnitIcon.texture(int(echo.type)),Rect2(echo.point-Vector2.ONE*25*float(echo.scale),Vector2.ONE*50*float(echo.scale)),false,Color(.6,.8,1,alpha))
	for u in battle.units:
		if AttackVisuals.body_visible(u):rows.append(CharacterPainter.capture_unit(u))
	for p in battle.projectiles:
		if p.live and not p.hidden_launch:
			arrows.append({"position":p.position,"velocity":p.velocity,"life":p.lifetime,"color":p.source.team_color() if is_instance_valid(p.source) else Color.WHITE})
	cinematic.begin("retreat" if reason==BattleEndReason.Value.RETREAT else "victory" if reason==BattleEndReason.Value.VICTORY else "defeat",rows,arrows)
	camera.overview_age=-1;camera.finale_remaining=0;camera.strength=0;impact_remaining=0
func ensure_cinematic(reason: BattleEndReason.Value) -> BattleCinematicState:
	_prepare_ending(reason);return cinematic
func _advance_ending(delta: float) -> void:
	var before: float=BattleCinematicState.motion_seconds(cinematic.age)
	cinematic.advance(delta);end_age=cinematic.age
	# The live bar overlay stands down for the ending (the frozen units carry their own bars).
	if is_instance_valid(bar_overlay):bar_overlay.queue_redraw()
	# The last kills often end the fight: their streak banner plays over the ending.
	_age_banner(delta)
	var slow_dt: float=BattleCinematicState.motion_seconds(cinematic.age)-before
	real_age+=slow_dt;particles.advance(slow_dt)
	for collection in [effects,numbers,afterimages]:
		for e in collection:e.age=float(e.age)+slow_dt
		for i in range(collection.size()-1,-1,-1):
			if collection[i].age>=collection[i].get("life",.9):collection.remove_at(i)
	camera.advance_overview(delta,BattleCinematicState.CAMERA_DURATION)
	if cinematic.complete:numbers.clear();afterimages.clear();camera.reset()
	queue_redraw()
	if is_instance_valid(glow_layer):glow_layer.queue_redraw()
	if is_instance_valid(shader_fx):shader_fx.clear()
func _process(delta: float) -> void:advance(delta)
## 보조사격 round: how fast it flies (px/s).
const SUPPORT_SPEED: float = 1500.0
## 보조사격 rounds in flight: golden sparks fall off behind them; on arrival, the hit burst.
func _advance_support() -> void:
	for e in effects:
		if e.kind!="support_round" or e.get("landed",false):continue
		var flight: float=float(e.flight);var to: Vector2=e.to;var a: float=float(e.angle)
		if float(e.age)<flight:
			var head: Vector2=e.point.lerp(to,float(e.age)/flight)
			particles.burst(head,Color("ffe6a0"),5,110,a+PI,"spark",true);particles.burst(head,Color("ff9a2a"),2,60,a+PI,"ember",true)
			if int(float(e.age)*60)%2==0:add_effect("support_glint",head,Color("ffd27a"),12,.45)
			continue
		e["landed"]=true
		# Impact: a white-gold flash, two rings, a shock, a spray of sparks, embers and shards.
		add_effect("hit",to,Color("fff6dc"),58,.2,a);effects[-1]["spin_at"]=a
		add_effect("hero_shock",to,Color("ffc34a"),90,.34);add_effect("slime_ring",to,Color("ffe6a0"),48,.3);add_effect("slime_ring",to,Color("ff9a2a"),26,.22)
		particles.burst(to,Color("ffe6a0"),18,480,a,"spark",true);particles.burst(to,Color("ffb02a"),8,260,a,"ember",true);particles.burst(to,Color("e8b04a"),5,300,a,"shard",true)
		camera.impact(3.5,to)
func advance(delta: float) -> void:
	if is_instance_valid(battle) and battle.finished:
		if not cinematic.started:_prepare_ending(battle.result.end_reason)
		_advance_ending(maxf(0,delta));return
	# Kill notices are UI and keep real time; combat effects follow the chosen battle speed (1×/2×/4×).
	var ui_delta: float=delta
	if is_instance_valid(battle) and not battle.finished:delta*=BattleManager.AFTERMATH_SPEED if battle.ending else battle.clock.speed
	real_age+=maxf(0,delta);last_dt=delta
	stance_marks.track(battle if is_instance_valid(battle) else null,real_age)
	for i in range(kill_notices.size()-1,-1,-1):
		kill_notices[i].age+=maxf(0,ui_delta)
		if kill_notices[i].age>3.2:kill_notices.remove_at(i)
	_age_banner(ui_delta)
	if is_instance_valid(battle) and not battle.trials.is_empty():trial_fx.advance(maxf(0,delta))
	impact_cooldown=maxf(0,impact_cooldown-delta);impact_remaining=maxf(0,impact_remaining-delta)
	if impact_remaining<=0:particles.advance(delta)
	for id in flashes:flashes[id]=maxf(0,float(flashes[id])-delta)
	for id in shakes.keys():
		shakes[id].age=float(shakes[id].age)+delta
		if float(shakes[id].age)>=float(shakes[id].life):shakes.erase(id)

	_advance_support()
	for collection in [effects,numbers,afterimages]:
		for e in collection:e.age=float(e.age)+delta
		for i in range(collection.size()-1,-1,-1):
			if collection[i].age>=collection[i].get("life",.9):collection.remove_at(i)
	if not is_instance_valid(battle):
		camera.reset();queue_redraw()
		if is_instance_valid(field_layer):field_layer.clear()
		if is_instance_valid(abyss_layer):abyss_layer.clear()
		if is_instance_valid(shader_fx):shader_fx.clear()
		return
	if battle.finished:
		end_age+=delta
		if end_age>1.55:effects.clear();numbers.clear();particles.clear();camera.reset()
	else:
		# Trails sample simulation progress only, so TP/render FPS cannot extend them.
		if battle.clock.elapsed!=trail_tick:
			trail_tick=battle.clock.elapsed
			for unit in battle.units:
				if not unit.alive or not AttackVisuals.body_visible(unit):continue
				if (unit.velocity+unit.knockback_velocity).length()>240 and (unit.evade_remaining>0 or unit.ultimate.cast.get("dashing",false) or unit.combat_state==CombatController.State.ACTIVE):
					if afterimages.size()>=MAX_AFTERIMAGES:afterimages.pop_front()
					afterimages.append({"point":unit.position,"type":unit.data.type_id,"scale":unit.combat_scale(),"age":0.0,"life":.16})
			var live_ids: Dictionary={}
			for projectile in battle.projectiles:
				if not projectile.live:continue
				live_ids[projectile.projectile_id]=true
				if not projectile_origins.has(projectile.projectile_id):projectile_origins[projectile.projectile_id]=projectile.previous_position
				var trail: Array=projectile_trails.get(projectile.projectile_id,[])
				if trail.is_empty() or Vector2(trail[-1]).distance_to(projectile.position)>1:trail.append(projectile.position)
				if trail.size()>10:trail.pop_front()
				if projectile.metadata.get("ultimate",false) and is_instance_valid(projectile.source):particles.burst(projectile.position,AttackVisuals.ink(projectile.source.data.type_id),1,90,projectile.velocity.angle()+PI,"spark")
				# 파우더: its feathers shed little stars as they fly (the golden ones most).
				if projectile.kind in ["powFeather","powReturn","powGold"]:
					var star_tint: Color=Color("fff2c0") if projectile.kind=="powGold" else Color("dfe8ff")
					if projectile.kind=="powFeather":
						if randf()<.35:particles.burst(projectile.position+Vector2(randf_range(-12,12),randf_range(-12,12)),star_tint,1,50,projectile.velocity.angle()+PI+randf_range(-.6,.6),"mote")
					else:
						# Stars left along the path: gold behind the storm feathers (they are fast, so more of them, spread along the last step).
						var gold: bool=projectile.kind=="powGold";var step: Vector2=projectile.position-projectile.previous_position
						for k in range(4 if gold else 2):particles.burst(projectile.position-step*randf()+Vector2(randf_range(-10,10),randf_range(-10,10)),Color("ffd55a") if gold and k%2==0 else star_tint,1,60,projectile.velocity.angle()+PI,"twinkle")
				projectile_trails[projectile.projectile_id]=trail
			for id in projectile_trails.keys():
				if not live_ids.has(id):projectile_trails.erase(id);projectile_origins.erase(id)
		for fighter in battle.units:
			var releases: int=fighter.combat.attacks_released
			if releases>int(release_counts.get(fighter.battle_id,releases)):
				var type: int=fighter.data.type_id;var angle: float=fighter.combat.aim_angle
				var muzzle: Vector2=fighter.position+Vector2.from_angle(angle)*(90 if type==6 else 72 if type==23 else 65 if type==18 else 45)*fighter.combat_scale()
				if type in [1,2,5,6,7,13,15,18,20,21,22,23,24,25]:
					add_effect("launch",muzzle,AttackVisuals.ink(type),45 if type in [6,7,18] else 20,.12)
					effects[-1].angle=angle;effects[-1]["type"]=type
					if type in [6,7,18,23]:particles.burst(muzzle,Color("fff0c7"),8,180,angle,"spark")
			release_counts[fighter.battle_id]=releases
			if fighter.alive:_ultimate_cues(fighter,delta)
		_ultimate_zone_motes(delta)
		var transcending: bool=battle.transcendence!=null and not battle.transcendence.cast.is_empty()
		if transcending:
			var caster: BattleUnit=battle.find_actor(battle.transcendence.cast.actor)
			if caster!=null:trans_point=caster.position
			if not trans_active:add_effect("transcendence",trans_point,Color("dcb1ff"),130,.8)
		elif trans_active:camera.impact(12,trans_point);camera.focus(trans_point,.4)
		trans_active=transcending
		for p in battle.projectiles:
			if not tracked_projectiles.has(p.projectile_id):
				tracked_projectiles[p.projectile_id]=true
				if p.kind=="swordWave" and is_instance_valid(p.source) and p.source.data.type_id==0:
					weapon_releases[p.source.battle_id]={"start":battle.clock.elapsed,"angle":p.velocity.angle(),"life":.24}
					add_effect("warrior_release",p.source.position,Color("ffca88"),140*p.source.combat_scale(),.24,p.velocity.angle())
				p.tree_exiting.connect(_departed_projectile.bind(weakref(p)),CONNECT_ONE_SHOT)
		for id in weapon_releases.keys():
			if battle.clock.elapsed-float(weapon_releases[id].start)>float(weapon_releases[id].life):weapon_releases.erase(id)
		var total: int=0
		for count in battle.combat_event_counts.values():total+=count
		var fresh: int=mini(total-event_total,battle.combat_events.size());event_total=total
		for i in range(battle.combat_events.size()-fresh,battle.combat_events.size()):
			var e: Dictionary=battle.combat_events[i];var kind: String=String(e.kind)
			if kind=="item_proc" or kind=="item_fx":item_fx.event(e);continue
			if card_fx.event(self,kind,e.point,e.metadata):continue
			if CardFieldView.event(self,StringName(kind),e.point,e.metadata):continue
			if trial_fx.event(StringName(kind),e.point,e.metadata):continue
			if hunter_fx.event(self,kind,e.point,e.metadata):continue
			if steel_fx.event(self,kind,e.point,e.metadata):continue
			if kind=="ult_impact":
				add_effect("ult_impact",e.point,AttackVisuals.ink(int(e.metadata.get("type",0))),float(e.metadata.get("radius",110)),1.1)
				particles.burst(e.point,Color("c8a77c"),20,340,0,"shard",true);particles.burst(e.point,Color("6b5a4a"),12,90,0,"smoke",true)
				impact_pause(90);camera.impact(14,e.point)
			if kind=="chain_shock":
				var to: Vector2=CharacterPersistence.vector(e.metadata.get("to",{}),e.point)
				add_effect("chain_shock",e.point,Color("bfe9ff"),20,.34);effects[-1]["to"]=to
				if use_shader_fx:shader_fx.bolt(e.point,to)
				particles.burst(to,Color("bfe9ff"),14,280,(to-e.point).angle(),"spark",true);particles.burst(to,Color.WHITE,5,150,0,"spark",true)
				for k in range(3):particles.burst(e.point.lerp(to,(k+1)/4.0),Color("9fdcff"),3,110,0,"spark",false)
			elif kind in ["light_pop","dark_pop","shock_stun","light_mark","dark_mark"]:
				var light: bool=kind.begins_with("light")
				add_effect(kind,e.point,Color("ffe9a0") if light else Color("9fdcff") if kind=="shock_stun" else Color("b48cff"),48 if kind.ends_with("pop") else 34,.55)
				match kind:
					"light_pop":particles.burst(e.point,Color("ffe59a"),18,220,0,"heal",true);particles.burst(e.point,Color.WHITE,8,260,0,"spark",true)
					"dark_pop":particles.burst(e.point,Color("a777ff"),16,260,0,"shard",true);particles.burst(e.point,Color("3a1f63"),8,60,0,"plume",true)
					"shock_stun":particles.burst(e.point,Color("bfe9ff"),20,300,0,"spark",true)
					"light_mark":particles.burst(e.point,Color("ffe59a"),8,90,0,"mote",false)
					"dark_mark":particles.burst(e.point,Color("6b3fb0"),6,50,0,"plume",false)
			if kind in ["light_orbs","light_pop","dark_pop"]:
				for id in e.metadata.get("to",[]):_orb(e.point,str(id),kind)
			match kind:
				"hero_call":
					add_effect("hero_call",e.point,Color("ffd27a"),70,.6)
					particles.burst(e.point,Color("ffe59a"),16,220,0,"spark",true)
				"hero_rescue":
					# Landing: triple shockwave, ground cracks, a ring of dust smoke, heavy shake.
					add_effect("hero_shock",e.point,Color("ffd27a"),240,1.0)
					if use_shader_fx:shader_fx.shock(e.point,220,.85,Color("ffcf6e"))
					particles.burst(e.point,Color("6b5a4a"),26,320,0,"smoke",true);particles.burst(e.point,Color("c8a77c"),22,420,0,"shard",true)
					particles.burst(e.point,Color("ffe59a"),20,380,0,"spark",true)
					impact_pause(120);camera.impact(16,e.point);camera.focus(e.point)
				"slime_slam":
					add_effect("slime_ring",e.point,Color("9be36f"),float(e.metadata.get("radius",58))*1.3,.4)
					particles.burst(e.point,Color("8fd86b"),12,240,0,"shard",true);camera.impact(4,e.point)
				"slime_land":
					add_effect("slime_ring",e.point,Color("b6f08a"),float(e.metadata.get("radius",92))*1.4,.55)
					particles.burst(e.point,Color("8fd86b"),18,320,0,"shard",true);particles.burst(e.point,Color("6b5a4a"),8,90,0,"smoke",true)
					camera.impact(7,e.point)
				"slime_split","unit_spawned":
					particles.burst(e.point,Color("a6ec7c"),16,260,0,"shard",true);add_effect("slime_ring",e.point,Color("c4f2a8"),46,.45)
				"griffin_gust":
					var angle: float=float(e.metadata.get("angle",0))
					add_effect("griffin_gust",e.point,Color("c8f7e6"),float(e.metadata.get("radius",270)),.6,angle);effects[-1]["cone"]=float(e.metadata.get("cone",.6))
					particles.burst(e.point+Vector2.from_angle(angle)*60,Color("e8fff6"),24,520,angle,"spark",true)
					camera.impact(9,e.point)
				"griffin_storm":
					particles.burst(e.point,Color("c8f7e6"),14,220,0,"spark",false);particles.burst(e.point,Color("9fb9ae"),6,60,0,"smoke",false)
				"targeted":
					add_effect("targeted",e.point,Color("ff6a5a"),40,.5)
				"echo_cast":
					add_effect("slime_ring",e.point,Color("8ad6c8"),70,.45);add_effect("echo_cast",e.point,Color("bff3e8"),0,.7)
					particles.burst(e.point,Color("bff3e8"),12,200,0,"spark",true)
				"charmed":
					add_effect("targeted",e.point,Color("ff6fb0"),36,.5)
					particles.burst(e.point,Color("ff8cc4"),12,180,0,"spark",true)
				"whisper_burst":
					add_effect("slime_ring",e.point,Color("b78cff"),56,.45)
					particles.burst(e.point,Color("8a5cd6"),14,220,0,"shard",true);particles.burst(e.point,Color("2b1f3d"),6,70,0,"smoke",true)
				"plague_fog":
					# The whole field sinks under green-violet plague fog.
					add_effect("plague_fog",e.point,Color("6a4a8f"),1150,float(e.metadata.get("time",5)))
					add_effect("plague_slam",e.point,Color("9b7bd6"),140,.7)
					if use_shader_fx:shader_fx.shock(e.point,160,.7,Color("8a6bc6"))
					particles.burst(e.point,Color("3a2a55"),30,420,0,"smoke",true);particles.burst(e.point,Color("7fa35a"),18,320,0,"smoke",true)
					particles.burst(e.point,Color("c9a6ff"),16,360,0,"spark",true)
					impact_pause(70);camera.impact(9,e.point)
				"plague_bonus":
					particles.burst(e.point,Color("9fd36a"),8,160,0,"spark",true)
				"golem_slam":
					var sr: float=float(e.metadata.get("radius",80))
					add_effect("slime_ring",e.point,Color("bfe9ff"),sr*1.3,.4)
					add_effect("ice_spikes",e.point,Color("cfeeff"),sr,.7,float(Time.get_ticks_msec()%628)/100.0);effects[-1]["count"]=9
					particles.burst(e.point,Color("e8f8ff"),18,280,0,"shard",true);particles.burst(e.point,Color("9fb7c4"),8,90,0,"smoke",true);camera.impact(6,e.point)
				"thunder_slam":
					var tr: float=float(e.metadata.get("radius",95))
					add_effect("slime_ring",e.point,Color("ffe94a"),tr*1.2,.4);add_effect("hero_shock",e.point,Color("ffe94a"),tr,.45)
					particles.burst(e.point,Color("fff6b0"),18,260,0,"spark",true);camera.impact(6,e.point)
				"thunder_burst":
					var tb: float=float(e.metadata.get("radius",180))
					add_effect("hero_shock",e.point,Color("ffe94a"),tb*1.2,.9);add_effect("slime_ring",e.point,Color("fff6b0"),tb*1.4,.7)
					if use_shader_fx:shader_fx.shock(e.point,tb,.8,Color("ffe94a"))
					particles.burst(e.point,Color("ffe94a"),36,460,0,"spark",true);particles.burst(e.point,Color("ffffff"),16,300,0,"spark",true)
					for id in e.metadata.get("allies",[]):
						for v in battle.units:
							if v.battle_id==int(id):add_effect("shield_hit",v.position,Color("ffe94a"),40)
					impact_pause(90);camera.impact(12,e.point)
				"golem_aura":
					add_effect("slime_ring",e.point,Color("cfeeff"),float(e.metadata.get("radius",120)),.6)
					particles.burst(e.point,Color("eaf8ff"),8,90,0,"spark",false)
				"golem_chill":
					# 증기 폭발 starts: a wave of cold grips everyone in range.
					var gr: float=float(e.metadata.get("radius",170))
					add_effect("slime_ring",e.point,Color("cfeeff"),gr,.5);add_effect("ice_spikes",e.point,Color("cfeeff"),gr*.8,.6,0.0);effects[-1]["count"]=12
					particles.burst(e.point,Color("e8f8ff"),24,gr*1.6,0,"smoke",true)
				"golem_blast":
					var br: float=float(e.metadata.get("radius",170))
					add_effect("hero_shock",e.point,Color("bfe9ff"),br*1.2,.9)
					add_effect("ice_spikes",e.point,Color("cfeeff"),br,1.1,0.0);effects[-1]["count"]=22
					add_effect("slime_ring",e.point,Color("e8f8ff"),br*1.5,.8)
					if use_shader_fx:shader_fx.shock(e.point,br,.8,Color("bfe9ff"))
					particles.burst(e.point,Color("e8f8ff"),40,480,0,"shard",true);particles.burst(e.point,Color("cfe6f2"),24,180,0,"smoke",true);particles.burst(e.point,Color("ffffff"),20,360,0,"spark",true)
					impact_pause(110);camera.impact(14,e.point)
				"flame_slash":
					add_effect("flame_arc",e.point,Color("ff8a3d"),70,.32,float(e.metadata.get("angle",0)))
					particles.burst(e.point,Color("ffb347"),10,220,float(e.metadata.get("angle",0)),"spark",true)
				"flame_charge":
					# Winding up: the blade drawn back, flames licking along it.
					add_effect("flame_windup",e.point,Color("ff9a4a"),70,float(e.metadata.get("time",.5)))
				"flame_whirl":
					# The sword spins twice, leaving a huge circular fire slash.
					var fr: float=float(e.metadata.get("radius",135))
					add_effect("blade_whirl",e.point,Color("ff6a2a"),fr,.75,float(e.metadata.get("angle",0)))
					for spark in range(12):
						var sa: float=spark*TAU/12
						particles.burst(e.point+Vector2.from_angle(sa)*fr*.9,Color("ffb347"),4,260,sa+PI/2,"spark",true)
					camera.impact(7,e.point)
				"ignite":
					add_effect("slime_ring",e.point,Color("ff8a3d"),26+2*float(e.metadata.get("stacks",1)),.35)
					particles.burst(e.point,Color("ffb347"),8+int(e.metadata.get("stacks",1)),260,0,"spark",true)
				"boost_drug":
					# 증폭 약물: a green splash, rising heal motes and a shield ring.
					add_effect("slime_ring",e.point,Color("8fe86a"),40,.45)
					add_effect("shield_hit",e.point,Color("9ff0ff"),34,.5)
					particles.burst(e.point,Color("8fe86a"),12,180,-PI*.5,"heal",true);particles.burst(e.point,Color("dfffd0"),6,140,-PI*.5,"spark",true)
				"suppress_drug":
					# 억제 약물: a violet splash that drips down.
					add_effect("slime_ring",e.point,Color("b07cff"),34,.4)
					particles.burst(e.point,Color("b07cff"),10,160,PI*.5,"plume",true);particles.burst(e.point,Color("e2d0ff"),6,200,0,"shard",true)
				"drug_bomb_burst":
					# A huge chemical blast: a fireball tinted green-violet and a lingering gas cloud.
					var gr: float=float(e.metadata.get("radius",150))
					add_effect("fireball",e.point,Color("9fd86a"),gr,1.1,randf()*TAU);effects[-1]["gas"]=true
					add_effect("drug_gas",e.point,Color("9f6bd6"),gr*1.15,1.8)
					add_effect("hero_shock",e.point,Color("c8ff5a"),gr*1.25,.8)
					if use_shader_fx:shader_fx.shock(e.point,gr*1.2,.7,Color("b07cff"))
					particles.burst(e.point,Color("c8ff5a"),40,gr*3,0,"shard",true);particles.burst(e.point,Color("9f6bd6"),26,gr*1.2,0,"smoke",true)
					particles.burst(e.point,Color("e2d0ff"),18,gr*2.5,0,"spark",true)
					impact_pause(100);camera.impact(14,e.point)
				"chain_ring":
					# 연쇄의 고리: a gold link snaps across to the next enemy.
					var to: Vector2=CharacterPersistence.vector(e.metadata.get("to",{}),e.point)
					add_effect("slime_ring",e.point,Color("ffd27a"),22,.3);add_effect("slime_ring",to,Color("ffd27a"),26,.35)
					particles.burst(to,Color("fff1c8"),8,220,(to-e.point).angle(),"spark",true)
				"sovereign_roar":
					# 군주의 검: a royal gold ring rolls out over the allies it empowers.
					add_effect("hero_shock",e.point,Color("ffcf6e"),float(e.metadata.get("radius",200)),.6)
					particles.burst(e.point,Color("ffe08a"),14,260,-PI*.5,"spark",true)
				"weapon_dropped":
					# 놓침: the weapon is knocked flying with a clang.
					add_effect("slime_ring",e.point,Color("ffe0a8"),36,.4)
					add_effect("targeted",e.point,Color("ffb347"),34,.6)
					particles.burst(e.point,Color("fff1c8"),12,260,-PI*.5,"spark",true)
				"weapon_recovered":
					add_effect("slime_ring",e.point,Color("bfe9ff"),26,.3)
					particles.burst(e.point,Color("e8f6ff"),6,160,-PI*.5,"spark",true)
				"synergy":
					# 시너지 on at the start: every unit it lifts pulses; its name and step float over the side.
					var key: StringName=StringName(e.metadata.get("key",SynergyCatalog.GLADIATOR));var tint: Color=SynergyCatalog.color_of(key);var mid:=Vector2.ZERO;var n: int=0
					var step_n: int=int(e.metadata.get("tier",1))
					for id in e.metadata.get("actors",[]):
						var who: BattleUnit=battle.find_actor(String(id))
						if who==null:continue
						add_effect("synergy_hex",who.position,tint,30+6*step_n,1.3+.2*step_n);effects[-1]["key"]=key;mid+=who.position;n+=1
						# A column of the synergy's light and sparks, more at the higher steps.
						add_effect("heal",who.position,tint,36+6*step_n,.9);particles.burst(who.position,tint,6+4*step_n,140+40*step_n,-PI*.5,"mote",true)
						if key==SynergyCatalog.RESOLVE:add_effect("shield_hit",who.position,Color("ffe6a0"),34,.7)
					if n>0 and step_n>=2:
						add_effect("hero_shock",mid/n,tint,140+40*step_n,.8)
						if use_shader_fx and step_n>=3:shader_fx.shock(mid/n,200,.7,tint)
					# The side's synergies stack as a list over the side (one line each).
					var side_mid: Vector2=Vector2.ZERO;var side_n: int=0
					for v in battle.units:
						if v.alive and v.team==int(e.metadata.get("team",0)) and not v.source_member_id.is_empty():side_mid+=v.position;side_n+=1
					if side_n>0:add_effect("gift_text",side_mid/side_n+Vector2(0,-150+22*int(e.metadata.get("index",0))),tint,0,2.2);effects[-1]["text"]="%s %d단계"%[SynergyCatalog.name_of(key),int(e.metadata.get("tier",1))]
				"sword_king":
					# 검의 왕 crowned: a golden column and a crown of blades.
					add_effect("hero_shock",e.point,Color("ffd36b"),160,.9);add_effect("heal",e.point,Color("ffe6a0"),60,1.2)
					particles.burst(e.point,Color("ffd36b"),24,240,-PI*.5,"spark",true);particles.burst(e.point,Color("fff3c0"),14,160,-PI*.5,"mote",true)
					add_effect("gift_text",e.point+Vector2(0,-80),Color("ffd36b"),0,2.2);effects[-1]["text"]="검의 왕"
				"sword_king_awake":
					# It wakes: a sweeping gold blast.
					add_effect("hero_shock",e.point,Color("ffd36b"),300,1.0);add_effect("blade_whirl",e.point,Color("ffcf6e"),150,.8,0.0)
					particles.burst(e.point,Color("ffe08a"),40,480,0,"shard",true);particles.burst(e.point,Color("ffffff"),18,300,0,"spark",true)
					if use_shader_fx:shader_fx.shock(e.point,260,.8,Color("ffd36b"))
					add_effect("gift_text",e.point+Vector2(0,-90),Color("ffd36b"),0,2.2);effects[-1]["text"]="검의 왕 각성!"
					impact_pause(110);camera.impact(12,e.point)
				"bomb_drop":
					# 폭탄 투하: a warning circle while the bomb falls.
					add_effect("bomb_warning",e.point,Color("ff6a3a"),float(e.metadata.get("radius",120)),float(e.metadata.get("fuse",1.1)))
				"soul_call":
					# 이끌린 영혼: dark blue and green energy gathers where the enemy fell.
					add_effect("soul_gather",e.point,Color("3fd6a0"),90,SynergyCatalog.SOUL_DELAY)
				"believer_rise":
					# …and it rises as a 신자 with a wave.
					add_effect("soul_wave",e.point,Color("3fd6a0"),170,.7)
					if use_shader_fx:shader_fx.shock(e.point,160,.55,Color("2f5fb0"))
					particles.burst(e.point,Color("3fd6a0"),18,260,0,"spark",true);particles.burst(e.point,Color("2f5fb0"),14,180,-PI*.5,"mote",true)
					camera.impact(5,e.point)
				"believer_fade":
					particles.burst(e.point,Color("9c7bff"),14,140,-PI*.5,"smoke",true);add_effect("slime_ring",e.point,Color("6a4ab0"),50,.5)
				"flare_charge":
					# 화려한 퇴장!: the fallen unit leaps, burning, to where the enemies crowd; energy gathers there until the blast.
					var flare_t: float=float(e.metadata.get("time",1.5));var from: Vector2=e.metadata.get("from",e.point)
					add_effect("bomb_warning",e.point,Color("ff7a4a"),float(e.metadata.get("radius",150)),flare_t)
					add_effect("hero_call",e.point,Color("ffd27a"),46,flare_t)
					add_effect("flare_leap",from,Color("ff7a4a"),40,flare_t)
					effects[-1]["to"]=e.point;effects[-1]["type"]=int(e.metadata.get("type",0));effects[-1]["scale"]=float(e.metadata.get("scale",1))
					particles.burst(from,Color("ffbf72"),14,180,(e.point-from).angle(),"ember",true)
				"bomb_blast":
					var bomb_r: float=float(e.metadata.get("radius",120))
					add_effect("fireball",e.point,Color("ff8a3a"),bomb_r,.9,randf()*TAU);add_effect("hero_shock",e.point,Color("ffd27a"),bomb_r*1.3,.6)
					particles.burst(e.point,Color("ffbf72"),22,bomb_r*3,0,"ember",true);particles.burst(e.point,Color("6a5a4a"),12,bomb_r,-PI*.5,"smoke",true)
					if use_shader_fx:shader_fx.shock(e.point,bomb_r,.6,Color("ff9a4a"))
					camera.impact(6,e.point)
				"jet_offering":
					# 칠흑 재물: the circle flares black-violet, a dark column takes the ally, its stack shows.
					add_effect("hero_shock",e.point,Color("6a4ab0"),220,1.0);add_effect("slime_ring",e.point,Color("b89cff"),120,.8);add_effect("slime_ring",e.point,Color("2a1a3d"),70,1.0)
					particles.burst(e.point,Color("8d7ad0"),30,260,-PI*.5,"plume",true);particles.burst(e.point,Color("1a1026"),16,120,-PI*.5,"smoke",true);particles.burst(e.point,Color("e2d0ff"),12,300,0,"spark",true)
					if use_shader_fx:shader_fx.shock(e.point,180,.8,Color("8d7ad0"))
					add_effect("gift_text",e.point+Vector2(0,-80),Color("cbb8ff"),0,2.0);effects[-1]["text"]="재물 +1 (스택 %d)"%int(e.metadata.get("stacks",1))
					impact_pause(90);camera.impact(8,e.point)
				"apostle_burst":
					# 부름: the gathered dark-red energy bursts as a cross of light; the 사도 stands in it.
					add_effect("apostle_cross",e.point,Color("ff3a4a"),260,1.1)
					add_effect("hero_shock",e.point,Color("ff2a3a"),420,.9);add_effect("slime_ring",e.point,Color("ffd0c8"),300,.7);add_effect("ult_impact",e.point,Color("ff3a4a"),220,1.0)
					particles.burst(e.point,Color("ff4a4a"),60,820,0,"ember",true);particles.burst(e.point,Color("fff0e8"),40,900,0,"spark",true);particles.burst(e.point,Color("1a0508"),24,320,-PI*.5,"smoke",true)
					if use_shader_fx:shader_fx.nova(e.point,360,1.0,{"dark":Color(.12,.0,.02),"shell_a":Color(.8,.1,.15),"shell_b":Color(1,.6,.5),"edge":Color(1,.95,.9)});shader_fx.shock(e.point,420,.8,Color("ff6a5a"))
					impact_pause(140);camera.impact(14,e.point)
				"apostle_swing":
					var sw: float=float(e.metadata.get("scale",1))
					add_effect("apostle_swing",e.point,Color("ff3a4a"),120*sw,.32,float(e.metadata.get("angle",0)))
					particles.burst(e.point,Color("ff5a5a"),10,260,0,"ember",true)
				"apostle_seraphim":
					# 세라핌: a red wave over the whole field.
					add_effect("apostle_wave",e.point,Color("ff2a3a"),900,1.1)
					add_effect("hero_shock",e.point,Color("ff3a4a"),300,.6);add_effect("hero_shock",e.point,Color("ffd0c8"),160,.4)
					particles.burst(e.point,Color("ff4a4a"),40,900,0,"ember",true);particles.burst(e.point,Color("ffe0d8"),24,700,0,"spark",true)
					if use_shader_fx:shader_fx.shock(e.point,700,.9,Color("ff5a5a"))
					impact_pause(80);camera.impact(10,e.point)
				"light_comet_fall":
					# 찬란한 혜성: a radiant cross-star falls onto a ring of light.
					add_effect("light_comet_fall",e.point,Color("fff0a8"),float(e.metadata.get("radius",150)),float(e.metadata.get("time",.9)));effects[-1]["fall"]=float(e.metadata.get("fall",.9))
				"light_comet_blast":
					var lr: float=float(e.metadata.get("radius",150))
					add_effect("light_comet_blast",e.point,Color("fff3c4"),lr,.9)
					add_effect("hero_shock",e.point,Color("ffe27a"),lr*1.35,.7);add_effect("slime_ring",e.point,Color("ffffff"),lr*1.1,.55)
					particles.burst(e.point,Color("fff3c0"),34,lr*3,0,"spark",true);particles.burst(e.point,Color("ffe27a"),20,lr*1.8,-PI*.5,"mote",true);particles.burst(e.point,Color("bfe1ff"),12,lr*2.2,0,"shard",true)
					if use_shader_fx:shader_fx.shock(e.point,lr*1.2,.6,Color("fff0b0"))
					if int(e.metadata.get("gained",0))>0:add_effect("gift_text",e.point+Vector2(0,-lr*.6),Color("fff3c0"),0,1.6);effects[-1]["text"]="신성 +%d"%int(e.metadata.get("gained",0))
					impact_pause(50);camera.impact(9,e.point)
				"beast_summon":
					# 야생의 신수 arrives: a ring of leaves spirals in, a green pillar, a howl ring.
					var step: int=int(e.metadata.get("step",1));var br: float=70+20*step
					add_effect("hero_shock",e.point,Color("7fd36b"),br*1.6,.9)
					add_effect("slime_ring",e.point,Color("c8f5a8"),br,.7)
					add_effect("heal",e.point,Color("b9f08f"),46,.9)
					particles.burst(e.point,Color("7fd36b"),18+8*step,260,-PI*.5,"heal",true);particles.burst(e.point,Color("e8ffd8"),10+6*step,200,0,"spark",true)
					if use_shader_fx:shader_fx.shock(e.point,br*1.3,.6,Color("9fe07a"))
					add_effect("gift_text",e.point+Vector2(0,-70),Color("b9f08f"),0,1.6);effects[-1]["text"]="야생의 신수 참전!" if step<2 else "야생의 신수 참전! (%s)"%("매우 강함" if step==2 else "엄청나게 강함")
					camera.impact(5+3*step,e.point)
				"beast_roar":
					# 야생의 포효: green rings roll out; the allies it reaches glow.
					var rr: float=float(e.metadata.get("radius",230))
					add_effect("slime_ring",e.point,Color("9fe07a"),rr,.7);add_effect("slime_ring",e.point,Color("e8ffd8"),rr*.6,.5)
					particles.burst(e.point,Color("b9f08f"),14,rr,-PI*.5,"heal",true)
				"beast_slam":
					# 신수의 돌진: a leap streak, then a green-gold ground slam.
					var leap_from: Vector2=CharacterPersistence.vector(e.metadata.get("from",{}),e.point)
					add_effect("bounty_tracer",leap_from,Color("c8f5a8"),0,.3);effects[-1]["to"]=e.point
					var sr2: float=float(e.metadata.get("radius",150))
					add_effect("hero_shock",e.point,Color("b9f08f"),sr2*1.3,.6);add_effect("slime_ring",e.point,Color("ffe08a"),sr2,.45)
					particles.burst(e.point,Color("9fd36b"),24,sr2*2.4,0,"shard",true);particles.burst(e.point,Color("6a5a3a"),12,120,0,"smoke",true)
					if use_shader_fx:shader_fx.shock(e.point,sr2,.5,Color("c8f5a8"))
					impact_pause(70);camera.impact(9,e.point)
				"curse_strike":
					var from: Vector2=CharacterPersistence.vector(e.metadata.get("from",{}),e.point)
					add_effect("curse_lash",from,Color("b46aff"),0,.6,(e.point-from).angle());effects[-1]["to"]=e.point
					particles.burst(e.point,Color("b46aff"),12,170,0,"shard",true);particles.burst(e.point,Color("2a0f3a"),6,70,-PI*.5,"plume",false)
				"curse_cast":
					add_effect("curse_burst",e.point,Color("b46aff"),70,.45)
					particles.burst(e.point,Color("d59aff"),10,160,-PI*.5,"mote",true);particles.burst(e.point,Color("3a1050"),6,80,-PI*.5,"smoke",false)
				"cursed_power":
					add_effect("curse_burst",e.point,Color("b46aff"),110,.6)
					particles.burst(e.point,Color("3a1050"),14,120,-PI*.5,"smoke",true);particles.burst(e.point,Color("d59aff"),18,220,-PI*.5,"mote",true)
				"comet_fall":
					add_effect("comet_fall",e.point,Color("ffe79a"),float(e.metadata.get("radius",100)),float(e.metadata.get("time",.8)))
				"hunt_call":
					add_effect("hero_shock",e.point,Color("e8a860"),150,.5)
					particles.burst(e.point,Color("ffcf8a"),18,220,0,"spark",true)
				"hound_heal":particles.burst(e.point,Color("7fe0a0"),10,90,-PI*.5,"heal",false)
				"hound_fade":particles.burst(e.point,Color("c9a27a"),10,80,-PI*.5,"smoke",false)
				"mana_condense":
					# 응축 마나: mana pulled into the sorcerer, then thrown out to where each familiar forms.
					add_effect("slime_ring",e.point,Color("9fc4ff"),150,.5);add_effect("hero_shock",e.point,Color("7fa8ff"),110,.45)
					particles.burst(e.point,Color("c9dcff"),22,240,0,"mote",true)
					for pt in e.metadata.get("points",[]):
						var fp: Vector2=CharacterPersistence.vector(pt,e.point) if pt is Dictionary else pt
						add_effect("bounty_tracer",e.point,Color("b8d4ff"),0,.35);effects[-1]["to"]=fp
					if use_shader_fx:shader_fx.shock(e.point,140,.45,Color("b8d4ff"))
				"familiar_spawn":
					add_effect("slime_ring",e.point,Color("8fd0ff"),60,.4)
					particles.burst(e.point,Color("bfe6ff"),12,150,-PI*.5,"mote",true)
				"familiar_dive":particles.burst(e.point,Color("8fd0ff"),10,180,0,"spark",true)
				"familiar_burst":
					var mr2: float=float(e.metadata.get("radius",150))
					add_effect("hero_shock",e.point,Color("6fb4ff"),mr2*1.3,.55);add_effect("slime_ring",e.point,Color("d8f0ff"),mr2,.45)
					# 파동: three mana rings roll out one after another, each wider and slower.
					for w in range(3):add_effect("slime_ring",e.point,Color("8fc8ff").lerp(Color("e8f6ff"),w*.4),mr2*(.8+w*.45),.45+w*.22)
					add_effect("bella_galaxy",e.point,Color("7fb8ff"),mr2*.9,.6)
					add_effect("explosion",e.point,Color("9fd0ff"),mr2*.6,.4)
					particles.burst(e.point,Color("bfe6ff"),26,mr2*2.6,0,"shard",true);particles.burst(e.point,Color("6fb4ff"),14,mr2*1.6,0,"mote",true)
					if use_shader_fx:shader_fx.shock(e.point,mr2,.5,Color("bfe6ff"))
					impact_pause(70);camera.impact(9,e.point)
				"familiar_fade":particles.burst(e.point,Color("8fd0ff"),10,80,-PI*.5,"mote",false)
				"endgame_start":endgame_seen=real_age;camera.impact(6,Vector2.ONE*map_side*.5)
				"endgame_burn":
					number("status",e.point,float(e.metadata.get("hp_damage",0)),Color("ff5a6e"),int(e.metadata.get("actor_id",-1)))
					particles.burst(e.point,Color("ff5a6e"),4,70,-PI*.5,"ember",false)
				"void_mark":particles.burst(e.point,Color("8fd14f"),10,100,-PI*.5,"spark",false)
				"void_transfer":
					var vf: Vector2=CharacterPersistence.vector(e.metadata.get("from",{}),e.point)
					add_effect("bounty_tracer",vf,Color("8fd14f"),0,.35);effects[-1]["to"]=e.point
					particles.burst(e.point,Color("b8f07a"),8,120,0,"mote",true)
				"void_spread":
					add_effect("hero_shock",e.point,Color("6fc23a"),140,.5)
					particles.burst(e.point,Color("b8f07a"),18,200,0,"spark",true)
				"void_wave":
					var vr: float=float(e.metadata.get("radius",120))
					add_effect("hero_shock",e.point,Color("7fd03a"),vr,.45);add_effect("slime_ring",e.point,Color("c8f59a"),vr*.8,.4)
					particles.burst(e.point,Color("8fd14f"),16,vr*1.8,0,"mote",true);particles.burst(e.point,Color("3d5a2a"),6,90,-PI*.5,"smoke",true)
					if use_shader_fx:shader_fx.shock(e.point,vr,.4,Color("b8f07a"))
				"prison_wave":
					var pr: float=float(e.metadata.get("radius",360))
					add_effect("hero_shock",e.point,Color("ff6a5a"),pr,.6);add_effect("slime_ring",e.point,Color("ffb0a0"),pr*.7,.5)
					particles.burst(e.point,Color("ff7a6a"),26,pr*1.6,0,"shard",true)
					if use_shader_fx:shader_fx.shock(e.point,pr,.55,Color("ff8a7a"))
					camera.impact(7,e.point)
				"prison_mark":particles.burst(e.point,Color("ff6a5a"),6,90,-PI*.5,"spark",false)
				"prison_mark_hit":particles.burst(e.point,Color("ffd0c0"),4,80,0,"spark",false)
				"blade_wound_burst":
					add_effect("slime_ring",e.point,Color("ff4a4a"),46,.35)
					particles.burst(e.point,Color("d4202a"),16,170,0,"shard",true);particles.burst(e.point,Color("ff8a8a"),8,120,0,"spark",true)
				"comet_impact":
					var cr: float=float(e.metadata.get("radius",100))
					add_effect("hero_shock",e.point,Color("ffd86a"),cr*1.2,.5);add_effect("slime_ring",e.point,Color("fff3c4"),cr,.4)
					particles.burst(e.point,Color("ffe79a"),22,cr*2.6,0,"shard",true);particles.burst(e.point,Color("bfe1ff"),14,cr*1.8,0,"mote",true);particles.burst(e.point,Color("3a3550"),8,110,-PI*.5,"smoke",true)
					if use_shader_fx:shader_fx.shock(e.point,cr,.45,Color("fff0b0"))
					impact_pause(40);camera.impact(5,e.point)
				"wire_link","wire_shock":
					var wf: Vector2=CharacterPersistence.vector(e.metadata.get("from",{}),e.point)
					if use_shader_fx:shader_fx.bolt(wf,e.point,.35)
					else:add_effect("bounty_tracer",wf,Color("9fd8ff"),0,.25);effects[-1]["to"]=e.point
					particles.burst(e.point,Color("cfeeff"),8 if kind=="wire_link" else 5,150,0,"spark",true)
				"wire_zap":
					particles.burst(e.point,Color("9fd8ff"),6,110,0,"spark",true)
				"overload_blast":
					add_effect("hero_shock",e.point,Color("7fc8ff"),110,.5);add_effect("slime_ring",e.point,Color("e6f6ff"),90,.4)
					particles.burst(e.point,Color("bfe6ff"),22,260,0,"shard",true);particles.burst(e.point,Color("ffe94a"),12,200,0,"spark",true)
					if use_shader_fx:shader_fx.shock(e.point,95,.4,Color("cfeeff"))
					impact_pause(50);camera.impact(6,e.point)
				"cruel_storm":
					var sr: float=float(e.metadata.get("radius",170))
					if use_shader_fx:
						shader_fx.vortex(e.point,sr*1.15,1.2,Color(.08,.18,.32),Color(.62,.86,1.0))
						shader_fx.shock(e.point,sr,.7,Color("bfeaff"))
					else:add_effect("cruel_storm",e.point,Color("bfeaff"),sr,1.1)
					particles.burst(e.point,Color("e8f8ff"),30,sr*2.2,0,"shard",true);particles.burst(e.point,Color("9fd8ff"),20,sr*1.6,0,"mote",true)
					impact_pause(80);camera.impact(9,e.point)
				"frost_crescent":
					var ca: float=float(e.metadata.get("angle",0))
					particles.burst(e.point,Color("cfefff"),16,240,ca,"shard",true);particles.burst(e.point,Color("ffffff"),10,320,ca,"mote",true)
					if use_shader_fx:shader_fx.shock(e.point,150,.45,Color("cfefff"),ca,.9)
					camera.impact(6,e.point)
				"cursed_regen":
					particles.burst(e.point,Color("c58bff"),9,90,-PI*.5,"mote",false);particles.burst(e.point,Color("7fe0a0"),5,70,-PI*.5,"heal",false)
				"abyss_eat":
					add_effect("abyss_eat",e.point,Color("9fb4ff"),26,.35)
					particles.burst(e.point,Color("8f7aff"),10,160,0,"shard",true)
				"abyss_pulse":
					if not use_shader_fx:add_effect("abyss_ripple",e.point,Color("7f9cff"),float(e.metadata.get("radius",90)),.5)
					else:particles.burst(e.point,Color("bfe6ff"),6,float(e.metadata.get("radius",90))*1.6,0,"mote",true)
				"primal_prime":
					add_effect("primal_gather",e.point,Color("8f9dff"),220,.7)
					particles.burst(e.point,Color("2a1d5a"),20,140,0,"smoke",true);particles.burst(e.point,Color("b8c6ff"),18,260,0,"mote",true)
				"primal_blast":
					var br: float=float(e.metadata.get("radius",150))
					if use_shader_fx:shader_fx.nova(e.point,br,.95)
					else:add_effect("primal_nova",e.point,Color("8f7aff"),br,.9);add_effect("hero_shock",e.point,Color("6f4bd8"),br,.6)
					particles.burst(e.point,Color("b89bfa"),40,br*2.4,0,"shard",true);particles.burst(e.point,Color("d8e2ff"),24,br*1.8,0,"mote",true);particles.burst(e.point,Color("1a1030"),20,180,0,"smoke",true)
					if use_shader_fx:shader_fx.shock(e.point,br,.6,Color("cbb8ff"))
					impact_pause(100);camera.impact(8+mini(10,int(e.metadata.get("stacks",0))/3),e.point)
				"orb_hit":
					particles.burst(e.point,Color("ffb46a"),8 if e.metadata.get("hot",false) else 5,180,0,"ember",true)
				"hot_power":
					add_effect("hero_shock",e.point,Color("ff7a2a"),120,.5);add_effect("slime_ring",e.point,Color("ffd27a"),110,.5)
					particles.burst(e.point,Color("ffbf72"),22,260,0,"ember",true)
				"knight_leap":
					add_effect("slime_ring",e.point,Color("6a5a8a"),50,.35);particles.burst(e.point,Color("1a1026"),8,120,-PI*.5,"smoke",true)
				"knight_stab":
					add_effect("hero_shock",e.point,Color("9a7ac8"),60,.35);particles.burst(e.point,Color("d8c2ff"),12,260,0,"spark",true);camera.impact(5,e.point)
				"dark_storm_cast":
					add_effect("slime_ring",e.point,Color("8d5ad0"),70,.4);particles.burst(e.point,Color("a879e0"),10,200,0,"mote",true)
				"dark_storm":
					# 어두운 폭풍: a dark swirl racing ahead.
					var dsr: float=float(e.metadata.get("radius",85))
					add_effect("slime_ring",e.point,Color("6a3aa8"),dsr,.3);add_effect("hero_shock",e.point,Color("2a1640"),dsr*.8,.3)
					particles.burst(e.point,Color("1a1026"),8,dsr*1.2,0,"smoke",true);particles.burst(e.point,Color("c9a3ff"),6,dsr*2,0,"spark",true)
				"lord_grasp":
					# 군주의 손아귀: a dark hand claws up under the enemy.
					add_effect("hero_shock",e.point,Color("a0101e"),52,.4);add_effect("dark_spikes",e.point,Color("c9a3ff"),38,.85);effects[-1]["seed"]=randf()*100
					particles.burst(e.point,Color("0c0306"),10,200,-PI*.5,"shard",true);particles.burst(e.point,Color("ff3a3a"),8,220,-PI*.5,"spark",true);particles.burst(e.point,Color("0c0306"),6,80,0,"smoke",true)
				"lord_blast":
					var lr: float=float(e.metadata.get("radius",150))
					add_effect("toon_doom",e.point,Color("c9a3ff"),lr,.8);effects[-1]["seed"]=randf()*100
					particles.burst(e.point,Color("ff4a3a"),26,lr*2.6,0,"spark",true);particles.burst(e.point,Color("0c0306"),14,lr,-PI*.5,"smoke",true);camera.impact(8,e.point)
					impact_pause(70)
				"lord_summon":
					add_effect("toon_rise",e.point,Color("ff2a3a"),90,.8);particles.burst(e.point,Color("ff9a80"),10+mini(30,int(e.metadata.get("count",1))*4),240,-PI*.5,"mote",true)
				"legion_spawn":
					add_effect("slime_ring",e.point,Color("c0141e"),56,.5);add_effect("dark_spikes",e.point,Color("c9a3ff"),52,1.0);effects[-1]["seed"]=randf()*100
					particles.burst(e.point,Color("0c0306"),10,120,-PI*.5,"smoke",true)
				"legion_fade":
					add_effect("slime_ring",e.point,Color("c0141e"),56,.7);particles.burst(e.point,Color("ff5a4a"),14,120,-PI*.5,"mote",true)
				"mana_spring":
					# 솟아나는 마나: a violet column bursts up under the enemy.
					add_effect("toon_circle",e.point,Color("8f7cff"),56,.7);effects[-1]["glow"]=Color("bff4ff");effects[-1]["column"]=true
					particles.burst(e.point,Color("b9adff"),12,220,-PI*.5,"spark",true);particles.burst(e.point,Color("e8f4ff"),8,320,-PI*.5,"mote",true)
				"mana_summon":
					add_effect("toon_circle",e.point,Color("8f7cff"),160,1.3);effects[-1]["glow"]=Color("bff4ff")
					particles.burst(e.point,Color("b9adff"),26,300,0,"spark",true);particles.burst(e.point,Color("dff6ff"),16,260,-PI*.5,"mote",true);camera.impact(7,e.point);impact_pause(60)
				"mana_roar_spawn":
					add_effect("toon_circle",e.point,Color("4fb8ff"),66,.8);effects[-1]["glow"]=Color("e8fbff");effects[-1]["column"]=true
					particles.burst(e.point,Color("cfeeff"),14,180,-PI*.5,"mote",true)
				"mana_fade":
					add_effect("slime_ring",e.point,Color("8fd8ff"),60,.8);particles.burst(e.point,Color("cfeeff"),16,120,-PI*.5,"mote",true)
				"smoke_bomb":
					# 연막: a grey cloud bursts and lingers.
					var sm: float=float(e.metadata.get("radius",120))
					add_effect("explosion",e.point,Color("c8c8c8"),sm*.6,.4);add_effect("slime_ring",e.point,Color("9aa0a8"),sm,.6)
					particles.burst(e.point,Color("b8bcc4"),30,sm*1.6,0,"smoke",true);particles.burst(e.point,Color("e0e0e0"),12,sm*2.2,0,"spark",true);camera.impact(5,e.point)
				"dawn_start":
					add_effect("heal",e.point,Color("ffe9a0"),50,.8);particles.burst(e.point,Color("fff3c0"),16+mini(30,int(e.metadata.get("spent",0))),220,-PI*.5,"mote",true)
				"dawn_spin":
					# 여명: a golden ring of light swept around the swordsman.
					var dr: float=float(e.metadata.get("radius",130))
					var start: float=fposmod(e.point.x*.013+e.point.y*.007,TAU)
					add_effect("dawn_whirl",e.point,Color("ffe27a"),dr,.42,start)
					if use_shader_fx:shader_fx.whirl(e.point,dr,start,.42);shader_fx.shock(e.point,dr*.95,.35,Color("ffe9a0"))
					else:add_effect("slime_ring",e.point,Color("ffe27a"),dr,.4);add_effect("hero_shock",e.point,Color("fff3c0"),dr*.9,.35)
					particles.burst(e.point,Color("ffe9a0"),22,dr*2.4,0,"spark",true);camera.impact(6,e.point)
				"hole_grow":
					# 사건의 지평선 grows: the hole flares with violet-white light, a ring rolls out, sparks spiral in.
					hole_flash[int(e.metadata.get("team",0))]=real_age
					add_effect("hero_shock",e.point,Color("e8dcff"),150,.55);add_effect("slime_ring",e.point,Color("c9a8ff"),120,.5)
					particles.burst(e.point,Color("f4ecff"),20,300,0,"spark",true);particles.burst(e.point,Color("ceb2ff"),14,140,0,"twinkle",true)
					if use_shader_fx:shader_fx.shock(e.point,170,.5,Color("d8c4ff"))
				"hole_execute":
					# Swallowed: the body crushes to a point with a violet flash and a dark ring.
					add_effect("hero_shock",e.point,Color("6f36cb"),110,.5);add_effect("slime_ring",e.point,Color("f1cfff"),70,.35);add_effect("curse_burst",e.point,Color("2a0a4a"),90,.5)
					particles.burst(e.point,Color("ceb2ff"),26,260,0,"mote",true);particles.burst(e.point,Color("ffb8ea"),12,180,0,"spark",true)
					if use_shader_fx:shader_fx.shock(e.point,120,.45,Color("b89bfa"))
					camera.impact(5,e.point)
				"ruin_hand":
					# 파멸의 손: violet dark spikes burst out of the ground under the enemy (like a 파멸자's own
					# claw, larger so it reads in a crowded fight).
					add_effect("hero_shock",e.point,Color("b05acf"),70,.45);add_effect("slime_ring",e.point,Color("e0a8ff"),60,.4)
					add_effect("dark_spikes",e.point,Color("c9a3ff"),54,.95);effects[-1]["seed"]=randf()*100;effects[-1]["tint"]=Color("c060ff")
					particles.burst(e.point,Color("0c0310"),12,220,-PI*.5,"shard",true);particles.burst(e.point,Color("d79aff"),12,260,-PI*.5,"spark",true);particles.burst(e.point,Color("2a0a3a"),8,90,0,"smoke",true)
					camera.impact(3,e.point)
				"beast_fade":
					add_effect("slime_ring",e.point,Color("c8f5a8"),60,.8);particles.burst(e.point,Color("b9f08f"),16,120,-PI*.5,"mote",true)
				"synergy_shot":
					# 일제사격 · 보조사격: a quick tracer to the target.
					var shot_to: Vector2=CharacterPersistence.vector(e.metadata.get("to",{}),e.point)
					add_effect("bounty_tracer",e.point,Color("ffe6a0"),0,.25);effects[-1]["to"]=shot_to
					# Muzzle flash at the shooter, a small burst where it lands.
					add_effect("slime_ring",e.point,Color("fff1c8"),16,.2);particles.burst(e.point,Color("ffe6a0"),4,180,(shot_to-e.point).angle(),"spark",false)
					add_effect("slime_ring",shot_to,Color("ffd27a"),20,.25);particles.burst(shot_to,Color("fff1c8"),6,160,(shot_to-e.point).angle(),"spark",false)
				"monster_leap":
					# 괴수 도약: dust and a roar ring as the beast springs.
					add_effect("slime_ring",e.point,Color("c98a4a"),60,.35)
					particles.burst(e.point,Color("b89a7a"),14,240,-PI*.5,"smoke",true);particles.burst(e.point,Color("e0b080"),8,300,0,"spark",false)
				"guard_shield":
					# 수호: a golden shield ring and rising motes on every ally it shields.
					for id in e.metadata.get("actors",[]):
						var gs: BattleUnit=battle.find_actor(String(id))
						if gs==null:continue
						add_effect("shield_hit",gs.position,Color("ffe08a"),42,.6);add_effect("heal",gs.position,Color("fff0b8"),34,.6)
						particles.burst(gs.position,Color("ffe6a0"),8,130,-PI*.5,"mote",true)
				"monster_land":
					# The beast crashes down: shock rings, cracked ground, flying rock and dust.
					var ml_r: float=float(e.metadata.get("radius",110))
					add_effect("monster_crater",e.point,Color("c98a4a"),ml_r,.9)
					add_effect("hero_shock",e.point,Color("e09a50"),ml_r*1.3,.55);add_effect("slime_ring",e.point,Color("fff0d8"),ml_r*.8,.35)
					particles.burst(e.point,Color("8a6a4a"),22,420,0,"smoke",true);particles.burst(e.point,Color("e0b080"),18,520,0,"spark",true);particles.burst(e.point,Color("5a4030"),12,360,-PI*.5,"ember",true)
					if use_shader_fx:shader_fx.shock(e.point,ml_r*1.5,.6,Color("e0a060"))
					impact_pause(60);camera.impact(9,e.point)
				"monster_grow":
					# 무시무시한 괴물: a red pulse as the kill feeds it.
					add_effect("slime_ring",e.point,Color("ff6a4a"),46,.4);particles.burst(e.point,Color("ff8a5a"),10,200,-PI*.5,"ember",true)
				"blade_curse":
					# 칼날의 저주: violet-red blades flare round the scout.
					add_effect("hero_shock",e.point,Color("b05acf"),100,.45);add_effect("slime_ring",e.point,Color("e0405a"),60,.4)
					particles.burst(e.point,Color("c88cff"),18,260,-PI*.5,"shard",true);camera.impact(3,e.point)
				"refract_warp":
					# 굴절: prism shards burst where it left and where it lands.
					var gone: Vector2=CharacterPersistence.vector(e.metadata.get("from",CharacterPersistence.point(e.point)))
					for at in [gone,e.point]:
						add_effect("hero_shock",at,Color("cdefff"),80,.4)
						for c in AttackVisuals.PRISM:particles.burst(at,c,4,240,-PI*.5,"shard",true)
					camera.impact(3,e.point)
				"prism_hit":
					add_effect("hit",e.point,Color("f0fbff"),40,.2)
					for c in AttackVisuals.PRISM:particles.burst(e.point,c,2,200,-PI*.5,"shard",true)
				"blade_curse_hit":
					add_effect("hit",e.point,Color("c88cff"),38,.2);particles.burst(e.point,Color("b05acf"),8+mini(16,int(e.metadata.get("stacks",5))/2),220,-PI*.5,"shard",true)
				"wave_cast":
					# 파동: a small blue starburst; 성운의 순환: a galaxy opens around her, spinning out its shots.
					var ult_cast: bool=e.metadata.get("ultimate",false)
					add_effect("bella_galaxy",e.point,Color("6fe4ff"),110 if ult_cast else 54,.9 if ult_cast else .5)
					particles.burst(e.point,Color("bfe8ff"),22 if ult_cast else 8,240 if ult_cast else 150,-PI*.5,"spark",true)
					particles.burst(e.point,Color("9b8cff"),14 if ult_cast else 4,120,-PI*.5,"mote",true)
					if ult_cast:camera.impact(3,e.point)
				"wave_ally":
					add_effect("bella_galaxy",e.point,Color("6fe4ff"),34,.4);particles.burst(e.point,Color("c8f6ff"),10,150,-PI*.5,"mote",false)
				"echo_start":
					add_effect("bella_galaxy",e.point,Color("6fe4ff"),BellatrixAbility.RADIUS,.9);add_effect("hero_shock",e.point,Color("4dffb4"),BellatrixAbility.RADIUS,.6)
					particles.burst(e.point,Color("c8fff0"),26,260,-PI*.5,"spark",true);particles.burst(e.point,Color("4dffb4"),16,140,-PI*.5,"mote",true)
				"surge_start":
					add_effect("bella_galaxy",e.point,Color("d0306e"),BellatrixAbility.RADIUS,.9);effects[-1]["vortex"]=true;effects[-1]["foe"]=true
					add_effect("hero_shock",e.point,Color("b050ff"),BellatrixAbility.RADIUS,.6);particles.burst(e.point,Color("ffc0e0"),26,320,0,"spark",true);camera.impact(3,e.point)
				"echo_pulse":
					add_effect("slime_ring",e.point,Color("4dffb4"),float(e.metadata.get("radius",150)),.5);particles.burst(e.point,Color("c8f6ff"),5,90,-PI*.5,"mote",false)
				"surge_pulse":
					add_effect("slime_ring",e.point,Color("d0306e"),float(e.metadata.get("radius",150))*.7,.3);particles.burst(e.point,Color("ffb0d8"),8,-220,0,"spark",false)
				"gate_guard":
					add_effect("slime_ring",e.point,Color("fff0b0"),46,.35);particles.burst(e.point,Color("ffe8a0"),5,120,-PI*.5,"mote",false)
				"gate_call":
					add_effect("ult_flash",e.point,Color("fff0b0"),130,.5);add_effect("hero_shock",e.point,Color("ffd86a"),160,.6)
					particles.burst(e.point,Color("fff6d0"),22,260,-PI*.5,"spark",true);camera.impact(4,e.point)
				"gate_ward":
					var gw_from: Vector2=CharacterPersistence.vector(e.metadata.get("from",{}),e.point)
					add_effect("grudge_wisp",gw_from,Color("fff0b0"),0,.35);effects[-1]["to"]=e.point;effects[-1]["tint"]=true
					add_effect("slime_ring",e.point,Color("fff0b0"),HeavenGateAbility.WARD_RADIUS,.5);particles.burst(e.point,Color("fff6d0"),12,180,-PI*.5,"mote",true)
				"gate_block":
					add_effect("slime_ring",e.point,Color("ffffff"),26,.25);particles.burst(e.point,Color("fff0b0"),10,240,0,"spark",true)
				"gaze_mark":
					# 억압하는 시선: a golden glare reaches the chosen enemy and an eye opens over it.
					var gm_from: Vector2=CharacterPersistence.vector(e.metadata.get("from",{}),e.point)
					add_effect("grudge_wisp",gm_from,Color("ffe6a0"),0,.4);effects[-1]["to"]=e.point;effects[-1]["tint"]=true
					add_effect("slime_ring",e.point,Color("ffe6a0"),60,.5);particles.burst(e.point,Color("ffe6a0"),12,200,-PI*.5,"spark",true)
				"gaze_tick":
					add_effect("slime_ring",e.point,Color("ffd27a"),34,.3);particles.burst(e.point,Color("fff2c0"),6,140,-PI*.5,"spark",false)
				"gaze_awe":
					# 경외감: the eye flares wide, golden chains lock the target, its ultimate power drains away.
					var ga_from: Vector2=CharacterPersistence.vector(e.metadata.get("from",{}),e.point)
					add_effect("grudge_wisp",ga_from,Color("ffe6a0"),0,.45);effects[-1]["to"]=e.point;effects[-1]["tint"]=true
					add_effect("ult_flash",e.point,Color("ffe6a0"),140,.45);add_effect("hero_shock",e.point,Color("ffc34a"),170,.6)
					add_effect("hunter_lock",e.point,Color("ffc34a"),80,1.0)
					particles.burst(e.point,Color("d7b6ff"),16,160,-PI*.5,"mote",true);particles.burst(e.point,Color("ffe6a0"),18,320,0,"spark",true)
					camera.impact(5,e.point)
				"frost_breath":
					# 혹한의 숨결: a cold gasp at the mouth — frost motes and a pale ring.
					var fb_a: float=float(e.metadata.get("angle",0))
					add_effect("slime_ring",e.point,Color("cfeeff"),26,.3)
					particles.burst(e.point,Color("e6f8ff"),10,240,fb_a,"mote",true);particles.burst(e.point,Color("9fe4ff"),6,300,fb_a,"spark",false)
				"frost_grudge":
					# 얼어붙은 원념: a dark-blue wisp flies to the nearest foe; ice bursts and locks it in.
					var fg_from: Vector2=CharacterPersistence.vector(e.metadata.get("from",{}),e.point);var fg_n: int=int(e.metadata.get("stacks",0))
					add_effect("grudge_wisp",fg_from,Color("6a8cff"),0,.4);effects[-1]["to"]=e.point
					add_effect("ult_flash",e.point,Color("9fe4ff"),90+fg_n*6,.4)
					add_effect("hero_shock",e.point,Color("9fe4ff"),130+fg_n*8,.55);add_effect("slime_ring",e.point,Color("e6f8ff"),70,.5);add_effect("slime_ring",e.point,Color("3a4aa0"),110,.6)
					particles.burst(e.point,Color("cfeeff"),18+fg_n*2,340,-PI*.5,"shard",true);particles.burst(e.point,Color("9fe4ff"),14,260,0,"spark",true)
					particles.burst(e.point,Color("2a2a5a"),8,120,-PI*.5,"smoke",false)
					camera.impact(4+mini(6,fg_n/2),e.point)
				"hamster_seeds":
					for hp in e.metadata.get("points",[]):
						var hq: Vector2=CharacterPersistence.vector(hp);add_effect("hamster_drop",hq,Color("ffe08a"),22,.45)
				"hamster_eat":
					# Munch: seed shell bits, a heal glow, and a light thread to the healed ally.
					particles.burst(e.point,Color("3a3a42"),8,160,-PI*.5,"shard",true);particles.burst(e.point,Color("8ff0b0"),10,120,-PI*.5,"heal",true)
					add_effect("slime_ring",e.point,Color("8ff0b0"),34,.35)
					var he_ally: BattleUnit=battle.find_unit(int(e.metadata.get("ally",-1)))
					if he_ally!=null:add_effect("hamster_share",e.point,Color("8ff0b0"),0,.45);effects[-1]["to"]=he_ally.position;particles.burst(he_ally.position,Color("8ff0b0"),8,110,-PI*.5,"heal",true)
				"hamster_inhale":
					# 흡입!: every seed is pulled into the hamster along a swirl.
					add_effect("hero_shock",e.point,Color("ffe08a"),110,.5);camera.impact(4,e.point)
					for hp in e.metadata.get("points",[]):
						add_effect("hamster_pull",CharacterPersistence.vector(hp),Color("ffe08a"),0,.45);effects[-1]["to"]=e.point
				"goblin_leap":
					particles.burst(e.point,Color("c8b48a"),8,140,-PI*.5,"smoke",true);add_effect("slime_ring",e.point,Color("c8e86a"),36,.3)
				"goblin_steal":
					# 강탈: a grab flash on the victim; the stolen item pops out of it, shown in its grade
					# colour with its name, and flies after the goblin (goblin_loot).
					add_effect("hit",e.point,Color("ffe08a"),46,.22);add_effect("hero_shock",e.point,Color("c8e86a"),80,.3)
					particles.burst(e.point,Color("c8e86a"),10,260,-PI*.5,"spark",true)
					if e.metadata.get("took",false):
						var gs_kind: String=String(e.metadata.get("kind",""))
						add_effect("goblin_loot",e.point,ItemCatalog.grade_color(StringName(gs_kind)),30,1.9)
						effects[-1]["item"]=gs_kind;effects[-1]["name"]=String(e.metadata.get("name",""));effects[-1]["actor"]=int(e.metadata.get("actor_id",-1))
						particles.burst(e.point,Color("ffd24a"),22,320,-PI*.5,"spark",true);particles.burst(e.point,Color("ffe9a0"),8,140,-PI*.5,"heal",true)
						add_effect("slime_ring",e.point,Color("ffd24a"),60,.5);camera.impact(5,e.point);impact_pause(60)
					else:add_effect("slime_ring",e.point,Color("9aa0aa"),40,.35)
				"goblin_return":
					particles.burst(e.point,Color("ffd24a"),8,120,-PI*.5,"heal",true)
				"goblin_gold":
					# Coins spill up out of the goblin with a "+N G" tag.
					var gg: int=int(e.metadata.get("gold",10))
					add_effect("goblin_coins",e.point,Color("ffd24a"),18+gg*.4,.9);effects[-1]["gold"]=gg;effects[-1]["seed"]=randf()*TAU
					particles.burst(e.point+Vector2(0,-30),Color("ffd24a"),6+gg/3,200,-PI*.5,"spark",true)
				"goblin_snatch":
					# 슬쩍하기 on one foe: a quick slash and coins knocked out of it.
					add_effect("hit",e.point,Color("fff0a0"),40,.18,float(e.metadata.get("angle",0)))
					add_effect("goblin_coins",e.point,Color("ffd24a"),30,1.0);effects[-1]["gold"]=0;effects[-1]["seed"]=randf()*TAU
					particles.burst(e.point,Color("ffd24a"),16,340,float(e.metadata.get("angle",0)),"spark",true);particles.burst(e.point,Color("ff5f6d"),6,220,float(e.metadata.get("angle",0)),"ember",true)
					camera.impact(3,e.point)
				"goblin_dash":
					var gd_to: Vector2=CharacterPersistence.vector(e.metadata.get("to",{}),e.point)
					add_effect("goblin_trail",e.point,Color("c8e86a"),30,.6);effects[-1]["to"]=gd_to
					add_effect("slime_ring",e.point,Color("c8e86a"),44,.3)
					particles.burst(e.point,Color("c8b48a"),12,220,(gd_to-e.point).angle()+PI,"smoke",true)
					for k in range(5):particles.burst(e.point.lerp(gd_to,(k+.5)/5.0),Color("ffd24a"),3,160,-PI*.5,"spark",true)
				"ash_charge":
					particles.burst(e.point,Color("ff6a3a"),10,160,-PI*.5,"ember",true)
				"ash_beam":
					# 붉은 여명: a thin, blinding red beam; it widens with attack speed.
					var ab_to: Vector2=CharacterPersistence.vector(e.metadata.get("to",{}),e.point);var ab_w: float=float(e.metadata.get("width",16))
					add_effect("ash_beam",e.point,Color("ff3a2a"),ab_w,.6);effects[-1]["to"]=ab_to
					var ab_a: float=(ab_to-e.point).angle()
					var ab_n: int=int(clampf(ab_w/16.0,1,4)*5)
					for k in range(6):particles.burst(e.point.lerp(ab_to,(k+.5)/6.0),Color("ff7a3a"),ab_n,200+ab_w*2,ab_a+PI*.5*(1 if k%2 else -1),"ember",true)
					camera.impact(6,e.point)
				"support_shot":
					# 보조사격: a golden round fired fast from the unit; its path keeps a golden trail.
					var hs_to: Vector2=CharacterPersistence.vector(e.metadata.get("to",{}),e.point);var hs_a: float=(hs_to-e.point).angle()
					var hs_off: Vector2=Vector2.from_angle(hs_a+PI*.5)*(float(int(e.metadata.get("n",0))%3)-1)*9
					var hs_from: Vector2=e.point+Vector2.from_angle(hs_a)*24+hs_off
					# The round itself flies (SUPPORT_SPEED); it sheds sparks on the way and bursts where it lands (see _advance_support).
					var hs_flight: float=clampf(hs_from.distance_to(hs_to+hs_off)/SUPPORT_SPEED,.08,.4)
					add_effect("support_round",hs_from,Color("ffc34a"),1,hs_flight+.05,hs_a);effects[-1]["to"]=hs_to+hs_off;effects[-1]["flight"]=hs_flight
					# Muzzle: a golden star flash, a ring, a cone of sparks, smoke and a kicked-out casing.
					add_effect("muzzle_flash",hs_from,Color("ffe08a"),64,.2,hs_a)
					add_effect("hit",hs_from,Color("fff2c0"),38,.14,hs_a);effects[-1]["spin_at"]=hs_a
					add_effect("slime_ring",hs_from,Color("ffd27a"),36,.24)
					particles.burst(hs_from+Vector2.from_angle(hs_a)*10,Color("ffe6a0"),14,420,hs_a,"spark",true)
					particles.burst(hs_from,Color("ffb02a"),6,220,hs_a,"ember",true)
					particles.burst(hs_from,Color("6a5a48"),5,90,hs_a,"smoke",false)
					particles.burst(hs_from-Vector2.from_angle(hs_a)*14,Color("e8b04a"),1,170,hs_a-PI*.6,"shard",true)
				"hunter_suppress":
					# 제압: a golden sight locks onto the strongest foe, a shot cracks in, and it is pinned.
					var su_from: Vector2=CharacterPersistence.vector(e.metadata.get("from",{}),e.point)
					add_effect("hunter_lock",e.point,Color("ffc34a"),70,1.1)
					add_effect("hunter_bullet",su_from,Color("ffc34a"),0,.3);effects[-1]["to"]=e.point
					add_effect("hero_shock",e.point,Color("ffc34a"),120,.5);add_effect("slime_ring",e.point,Color("fff1c8"),60,.4)
					particles.burst(e.point,Color("ffd27a"),20,380,0,"spark",true)
					camera.impact(7,e.point)
				"synergy_chain":
					# 연쇄발화: a fire streak from the fallen to the next enemy.
					var chain_to: Vector2=CharacterPersistence.vector(e.metadata.get("to",{}),e.point)
					add_effect("bounty_tracer",e.point,Color("ff7a3d"),0,.4);effects[-1]["to"]=chain_to
					add_effect("slime_ring",chain_to,Color("ffb347"),28,.35);particles.burst(chain_to,Color("ffb347"),10,220,(chain_to-e.point).angle(),"ember",true)
					add_effect("fireball",chain_to,Color("ff7a3d"),34,.5,randf()*TAU);particles.burst(e.point,Color("ff9a4a"),8,140,-PI*.5,"ember",true)
				"royal_phase":
					# 왕의 분노: a red burst; the guards arrive.
					add_effect("hero_shock",e.point,Color("ff3a2a"),300,.8)
					add_effect("slime_ring",e.point,Color("ff6a5a"),200,.6)
					particles.burst(e.point,Color("ff4a3a"),30,420,0,"ember",true);particles.burst(e.point,Color("5a0e0a"),12,120,-PI*.5,"smoke",true)
					if use_shader_fx:shader_fx.shock(e.point,260,.7,Color("ff3a2a"))
					camera.impact(10,e.point)
				"royal_absorb":
					# A guard is drawn into the king: a red streak, then the king glows.
					var king: BattleUnit=battle.find_actor(String(e.metadata.get("to","")))
					if king!=null:
						add_effect("bounty_tracer",e.point,Color("ff6a5a"),0,.5);effects[-1]["to"]=king.position
						add_effect("heal",king.position,Color("ff9a8a"),40);particles.burst(king.position,Color("ffb0a0"),10,160,-PI*.5,"heal",true)
					particles.burst(e.point,Color("ff6a5a"),14,200,0,"mote",true)
				"royal_leap":
					# 도약 후 내려치기: a trail from take-off to landing, then the slam.
					var from: Vector2=e.metadata.get("from",e.point)
					add_effect("bounty_tracer",from,Color("ffcf6e"),0,.35);effects[-1]["to"]=e.point
					add_effect("ult_impact",e.point,Color("ffb057"),float(e.metadata.get("radius",170)),.9)
					particles.burst(e.point,Color("8a7a62"),18,300,0,"smoke",true);particles.burst(e.point,Color("ffd27a"),14,360,0,"spark",true)
					if use_shader_fx:shader_fx.shock(e.point,float(e.metadata.get("radius",170))*1.3,.6,Color("ffcf6e"))
					camera.impact(12,e.point)
				"royal_blessing":
					add_effect("hero_shock",e.point,Color("ffd36b"),160,.6);particles.burst(e.point,Color("ffe9a0"),18,220,-PI*.5,"heal",true)
				"master_reload":
					# 빠른 장전: shells snap in (a spin of brass), a shield flares, dust behind the dash.
					var dir: float=float(e.metadata.get("angle",0))
					add_effect("shield_hit",e.point,Color("ffd27a"),46,.45)
					particles.burst(e.point,Color("e8b04a"),8,180,dir+PI,"shard",true);particles.burst(e.point,Color("b8a68a"),6,90,dir+PI,"smoke",true)
					add_effect("slime_ring",e.point,Color("ffcf6e"),70,.4)
				"slug_blast":
					# 폭발 슬러그 탄약: a fan of blasts rolling out, the near band hottest.
					var ang: float=float(e.metadata.get("angle",0));var reach: float=float(e.metadata.get("range",300))
					for lane in range(5):
						var k: float=(lane-2)/2.0*EnemyTurningPlan.SLUG_ARC*.85
						for d in [.35,.7,1.0]:
							var at: Vector2=e.point+Vector2.from_angle(ang+k)*reach*d
							add_effect("fireball",at,Color("ff6a2a") if d<.5 else Color("ff9a4a"),reach*(.28 if d<.5 else .2),.8,randf()*TAU)
							particles.burst(at,Color("ffb347"),6,200,ang+k,"ember",true)
					if use_shader_fx:shader_fx.shock(e.point+Vector2.from_angle(ang)*reach*.4,reach*.7,.6,Color("ff8a4a"),ang,.85)
					camera.impact(11,e.point)
				"fumble_wave":
					# The 놓침 ultimate: a wide ring sweeps out from the unit.
					add_effect("hero_shock",e.point,Color("ffd27a"),260,.7)
					add_effect("slime_ring",e.point,Color("fff1c8"),180,.55)
					particles.burst(e.point,Color("ffd27a"),26,420,0,"spark",true)
					camera.impact(6,e.point)
				"frenzied":
					add_effect("targeted",e.point,Color("ff4a4a"),40,.7)
					particles.burst(e.point,Color("ff4a4a"),14,220,-PI*.5,"spark",true)
				"puppet_cut":
					# The control thread cuts its puppet: pink thread snaps and sparks.
					add_effect("slime_ring",e.point,Color("ff8fad"),28,.3)
					particles.burst(e.point,Color("ffc2d4"),6,180,-PI*.5,"spark",true)
				"top_bounce":
					# The top ricochets: a puff of wind and sparks where it struck the wall or a unit.
					add_effect("slime_ring",e.point,Color("c8f7e6"),26,.3)
					particles.burst(e.point,Color("e8fff6"),6,220,0,"spark",true)
				"top_hit":
					var ta: float=float(e.metadata.get("angle",0));var boosted: bool=bool(e.metadata.get("boost",false))
					add_effect("griffin_gust",e.point-Vector2.from_angle(ta)*20,Color("c8f7e6"),70 if boosted else 52,.3,ta);effects[-1]["cone"]=.7
					particles.burst(e.point,Color("ffb070") if boosted else Color("e8fff6"),10 if boosted else 7,280,ta,"spark",true)
					if boosted:camera.impact(4,e.point)
				"tower_shot":
					# 감시탑 후열: a violet flash from the tower's eye.
					var ta2: float=float(e.metadata.get("angle",0));var eye: Vector2=e.point+Vector2.from_angle(ta2)*26
					add_effect("griffin_gust",eye,Color("c9b8ff"),46,.22,ta2);effects[-1]["cone"]=.5
					particles.burst(eye,Color("b9a8ff"),8,240,ta2,"spark",true)
				"artillery_fire":
					# 포격: a muzzle flash and smoke from the cannon's mouth.
					var fa: float=float(e.metadata.get("angle",0));var mouth: Vector2=e.point+Vector2.from_angle(fa)*44
					add_effect("griffin_gust",mouth,Color("ffd08a"),60,.22,fa);effects[-1]["cone"]=.5
					particles.burst(mouth,Color("ffb347"),10,320,fa,"spark",true);particles.burst(mouth,Color("8a7a6a"),8,140,fa,"smoke",true)
					camera.impact(3,e.point)
				"omen_draw":
					add_effect("heal",e.point,Color("ff5a64"),30,.4)
				"omen_seal":
					# 계시 done: a sharp cross of star light flares.
					add_effect("omen_cross",e.point,Color("ff4a55"),150,.75)
					particles.burst(e.point,Color("ffd0d4"),10,200,0,"spark",true);camera.impact(3,e.point)
				"omen_volley":
					add_effect("heal",e.point,Color("ff2a3a"),26+6*int(e.metadata.get("omen",1)),.4)
				"doom_circle":
					# 종말: a huge red 마법진 unfolds over the map.
					add_effect("doom_circle",e.point,Color("ff2a3a"),float(e.metadata.get("radius",400)),float(e.metadata.get("time",.9))+1.1)
					camera.impact(4,e.point)
				"doom_bolt":
					# A black cross like a bolt of black lightning, glowing red, slams down on the enemy.
					add_effect("doom_bolt",e.point,Color("ff3a46"),80,1.1)
					particles.burst(e.point,Color("ff3a46"),22,380,0,"spark",true);particles.burst(e.point,Color("1a0508"),14,220,-PI*.5,"smoke",true)
					camera.impact(9,e.point)
				"doom_strike":
					add_effect("doom_flash",e.point,Color("ff1a2a"),ArenaMap.side,.7)
				"hiyu_swing":
					# 햇빛지팡이: a golden twinkle at the staff.
					var ha: float=float(e.metadata.get("angle",0));var tip: Vector2=e.point+Vector2.from_angle(ha)*30
					add_effect("heal",tip,Color("ffe58a"),22,.35);particles.burst(tip,Color("ffe58a"),6,150,ha,"spark",true)
				"hiyu_star_pulse":
					# A golden ray from the star to each enemy it hurts.
					for q in e.metadata.get("targets",[]):
						var to: Vector2=CharacterPersistence.vector(q)
						add_effect("hiyu_ray",e.point,Color("ffd451"),5,.3);effects[-1]["to"]=to
						particles.burst(to,Color("fff0a8"),3,90,0,"spark",true)
				"hiyu_stack":
					particles.burst(e.point,Color("ffe58a"),4,80,-PI*.5,"mote",true)
				"hiyu_giant":
					# 찬란한 별: a burst of gold light as the huge star leaves.
					var ga: float=float(e.metadata.get("angle",0))
					add_effect("hero_shock",e.point,Color("ffd451"),110+8*mini(16,int(e.metadata.get("stacks",0))),.7)
					add_effect("heal",e.point,Color("fff0a8"),70,.8)
					particles.burst(e.point+Vector2.from_angle(ga)*40,Color("ffe58a"),26,360,ga,"spark",true);camera.impact(5,e.point)
				"sheep_call","sheep_spawn":
					add_effect("heal",e.point,Color("f2e6ff"),40,.7);particles.burst(e.point,Color("fff8ff"),12,160,-PI*.5,"mote",true)
				"sheep_heal":
					# 양정령's heal: a soft lilac swirl round the ally with gold motes rising.
					var from: Vector2=CharacterPersistence.vector(e.metadata.get("from",{}),e.point)
					add_effect("hiyu_ray",from,Color("e6d4ff"),4,.35);effects[-1]["to"]=e.point
					add_effect("heal",e.point,Color("efe2ff"),44,.9);particles.burst(e.point,Color("ffe9a0"),10,120,-PI*.5,"mote",true)
				"storm_mark":
					# 낙뢰: a pale ring fills where the bolt will fall.
					add_effect("storm_mark",e.point,Color("bfe6ff"),float(e.metadata.get("radius",70)),float(e.metadata.get("time",1.0)))
				"storm_bolt":
					var sr: float=float(e.metadata.get("radius",70))
					add_effect("storm_bolt",e.point,Color("bfe6ff"),sr,.45);add_effect("hero_shock",e.point,Color("8fc8ff"),sr,.35)
					particles.burst(e.point,Color("e6f4ff"),16,sr*3,0,"spark",true);camera.impact(5,e.point)
				"storm_rain_bolt":
					add_effect("storm_bolt",e.point,Color("cfe8ff"),24,.3);effects[-1]["small"]=true
					particles.burst(e.point,Color("e6f4ff"),6,140,0,"spark",true)
				"storm_call":
					add_effect("hero_shock",e.point,Color("8fc8ff"),120,.5);camera.impact(4,e.point)
				"artillery_blast":
					# 대구경 포탄: a critical shell leaves a bright ring and a harder shake on top of the blast.
					if bool(e.metadata.get("crit",false)):
						var br: float=float(e.metadata.get("radius",120))
						add_effect("hero_shock",e.point,Color("ffe08a"),br*1.1,.5);add_effect("slime_ring",e.point,Color("fff4d1"),br*.9,.4)
						particles.burst(e.point,Color("fff0a8"),18,br*3,0,"spark",true);camera.impact(9,e.point)
				"powder_drop":
					# A feather settles on the ground with a soft puff.
					particles.burst(e.point,Color("e8e0f4"),4,70,-PI*.5,"mote",true)
				"powder_lift":
					particles.burst(e.point,Color("cfe0ff"),10,120,-PI*.5,"mote",true);add_effect("heal",e.point,Color("cfe0ff"),50,.6)
				"powder_catch":
					# A feather comes home: a burst of moonlight.
					particles.burst(e.point,Color("cfe0ff"),6,140,0,"spark",true);add_effect("slime_ring",e.point,Color("dfe8ff"),40,.25)
				"powder_gather":
					add_effect("heal",e.point,Color("cfe0ff"),80,.9);particles.burst(e.point,Color("fff2c0"),12,90,-PI*.5,"mote",true)
					if use_shader_fx:shader_fx.shock(e.point,110,.35,Color("cfe0ff"))
				"powder_volley":
					# A bright golden flash at the muzzle as each burst leaves.
					var muzzle: Vector2=e.point+Vector2.from_angle(float(e.metadata.get("angle",0)))*30
					particles.burst(muzzle,Color("ffd55a"),8,320,float(e.metadata.get("angle",0)),"spark",true);particles.burst(muzzle,Color("fff2c0"),4,80,float(e.metadata.get("angle",0)),"twinkle",true)
					add_effect("slime_ring",muzzle,Color("ffe9a0"),34,.2)
				"moo_dig":
					# 파고들기: it burrows in, throwing up earth and dust.
					particles.burst(e.point,Color("6a4a32"),16,260,-PI*.5,"shard",true);particles.burst(e.point,Color("8a7260"),10,160,-PI*.5,"smoke",true)
					add_effect("slime_ring",e.point,Color("a08060"),60,.35);camera.impact(3,e.point)
				"moo_churn":
					# Under the spot: the ground shakes and cracks before it bursts out.
					add_effect("slime_ring",e.point,Color("8a6040"),70,.3);particles.burst(e.point,Color("9a8470"),8,120,0,"smoke",true);camera.impact(4,e.point)
				"moo_pop":
					# It bursts out of the ground: clods big and small thrown up unevenly, dust, a shock ring.
					var mp: float=float(e.metadata.get("radius",120))
					add_effect("monster_crater",e.point,Color("5a3a24"),mp*.8,.8)
					add_effect("slime_ring",e.point,Color("8a6a4a"),mp*1.1,.4);add_effect("slime_ring",e.point,Color("c8b090"),mp*.6,.3)
					particles.burst(e.point,Color("5a3a24"),int(14+mp/10),mp*3.4,-PI*.5,"shard",true);particles.burst(e.point,Color("8a6a4a"),10,mp*2.2,-PI*.5,"shard",true)
					particles.burst(e.point,Color("9a8470"),12,mp*1.4,0,"smoke",true);particles.burst(e.point,Color("b8e070"),8,220,-PI*.5,"mote",true)
					if use_shader_fx:shader_fx.shock(e.point,mp*1.1,.4,Color("7a5a3a"))
					camera.impact(7,e.point)
				"moo_sun":
					# 광합성: sunlight breaks over it, warm motes and a few leaves of light.
					add_effect("heal",e.point,Color("ffd873"),64,1.0);particles.burst(e.point,Color("fff2c0"),14,140,-PI*.5,"mote",true)
					particles.burst(e.point,Color("a6d65a"),8,120,-PI*.5,"spark",true)
				"moo_heal":
					particles.burst(e.point,Color("a6e870"),5,90,-PI*.5,"mote",true)
				"sol_rise":
					# 강림: it springs up in a burst of flame and dust.
					particles.burst(e.point,Color("6a5a4a"),12,200,-PI*.5,"smoke",true);particles.burst(e.point,Color("ffb347"),18,320,-PI*.5,"ember",true)
					add_effect("sol_bloom",e.point,Color("ff8a3d"),70,.5);camera.impact(5,e.point)
				"sol_land":
					# 강림's landing: a huge burst of fire that rolls up into smoke, a heat shock, a scorch.
					var sl: float=float(e.metadata.get("radius",190))
					add_effect("sol_bloom",e.point,Color("ff7a2a"),sl,.9);add_effect("fireball",e.point,Color("ff7a2a"),sl*.5,1.1,randf()*TAU);add_effect("scorch",e.point,Color("2a1a12"),sl*.6,3.4,randf()*TAU)
					# ...a big wave of fire light rolling out over the ground, and a pillar of fire shooting up.
					add_effect("sol_wave",e.point,Color("ff7a2a"),sl*2.3,.85);add_effect("sol_wave",e.point,Color("ffd27a"),sl*1.5,.6)
					add_effect("sol_pillar",e.point,Color("ff6a2a"),sl,1.4)
					particles.burst(e.point,Color("ffb347"),30,sl*4.2,-PI*.5,"ember",true);particles.burst(e.point,Color("fff0c8"),12,sl*3.6,-PI*.5,"spark",true)
					if use_shader_fx:shader_fx.shock(e.point,sl*2.4,.85,Color("ffb057"));shader_fx.shock(e.point,sl*1.25,.6,Color("ffb057"))
					particles.burst(e.point,Color("ffb347"),int(24+sl/8),sl*3.2,0,"ember",true);particles.burst(e.point,Color("fff0c8"),14,sl*2.4,0,"spark",true)
					particles.burst(e.point,Color("4a3326"),int(10+sl/14),sl*3.0,0,"shard",true);particles.burst(e.point,Color("5a4a42"),10,sl,-PI*.5,"smoke",true)
					impact_pause(90);camera.impact(14,e.point)
				"sol_fireball":
					# 화염구 leaves the hand in a flash of flame.
					add_effect("sol_bloom",e.point+Vector2.from_angle(float(e.metadata.get("angle",0)))*36,Color("ff8a3d"),80,.35);camera.impact(4,e.point)
					particles.burst(e.point+Vector2.from_angle(float(e.metadata.get("angle",0)))*36,Color("ffb347"),10,220,float(e.metadata.get("angle",0)),"ember",true)
				"sol_claw":
					# 할퀴기: three burning claw marks left on what it hit.
					add_effect("sol_claw",e.point,Color("ff7a2a"),float(e.metadata.get("size",44)),.7,float(e.metadata.get("angle",0)))
					particles.burst(e.point,Color("ffb347"),5,160,float(e.metadata.get("angle",0)),"ember",true)
				"sol_burst":
					var sb: float=float(e.metadata.get("radius",120))
					add_effect("sol_bloom",e.point,Color("ff8a3d"),sb,.7);add_effect("fireball",e.point,Color("ff8a3d"),sb*.55,.9,randf()*TAU);add_effect("scorch",e.point,Color("2a1a12"),sb*.55,2.8,randf()*TAU)
					if use_shader_fx:shader_fx.shock(e.point,sb*1.1,.5,Color("ffb057"))
					particles.burst(e.point,Color("ffb347"),int(14+sb/10),sb*3.0,0,"ember",true);particles.burst(e.point,Color("5a4a42"),8,sb,-PI*.5,"smoke",true)
					camera.impact(9,e.point)
				"artillery_bombard":
					# 폭격: the gunner digs in; red-gold flare round it.
					add_effect("hero_shock",e.point,Color("ff7a3d"),120,.6);add_effect("slime_ring",e.point,Color("ffd08a"),95,.5)
					particles.burst(e.point,Color("ffb347"),22,320,0,"spark",true);particles.burst(e.point,Color("6a5a4a"),12,200,0,"smoke",true)
					camera.impact(6,e.point)
				"top_boost":
					# 폭주 회전: a red-hot whirlwind flares round the top.
					add_effect("hero_shock",e.point,Color("ff8a4a"),110,.6)
					add_effect("slime_ring",e.point,Color("ffd0a0"),90,.5)
					particles.burst(e.point,Color("ff9a4a"),24,360,0,"spark",true);particles.burst(e.point,Color("e8fff6"),16,260,0,"smoke",true)
					camera.impact(7,e.point)
				"krampus_chain":
					# 크람푸스's chain flies out (drawn while it drags; see _draw_krampus).
					particles.burst(e.point,Color("d8dee8"),8,200,0,"spark",true)
				"hollywood_vines":
					for to in e.metadata.get("to",[]):
						var at:=CharacterPersistence.vector(to) if to is Dictionary else Vector2(to)
						add_effect("vines",at+Vector2(0,14),Color("6fbf5a"),32,.6);effects.back()["count"]=3;effects.back()["angle"]=at.x*.013+at.y*.007
					if e.metadata.get("to",[]).size()>0:particles.burst(e.point,Color("5a8a3a"),6,120,0,"spark",true)
				"hollywood_gift":
					add_effect("vines",e.point+Vector2(0,14),Color("6fbf5a"),38,.85);effects.back()["count"]=int(e.metadata.get("vines",5));effects.back()["angle"]=e.point.x*.011
					particles.burst(e.point,Color("e8443a"),16,240,-PI*.5,"shard",true);camera.impact(5,e.point)
				"hollywood_attach":
					particles.burst(e.point,Color("6fbf5a"),18,200,0,"spark",true);add_effect("slime_ring",e.point,Color("6fbf5a"),50,.5)
				"hollywood_release":
					particles.burst(e.point,Color("8a6a3a"),14,180,0,"shard",true)
				"dream_cast":
					for dc in [Color("ffc8e8"),Color("d8c8ff"),Color("bff0e0"),Color("c8e4ff")]:particles.burst(e.point,dc,10,260,0,"twinkle",false)
				"dream_share":
					particles.burst(e.point,Color("c8e4ff"),8,160,-PI*.5,"mote",false)
				"dream_heal":
					particles.burst(e.point,Color("ffd8f0"),5,90,-PI*.5,"twinkle",false)
				"nm_charge":
					particles.burst(e.point,Color("5aff9a"),18,160,-PI*.5,"mote",false);particles.burst(e.point,Color("1f4a2a"),8,110,-PI*.5,"smoke",false)
				"nm_hand":
					particles.burst(e.point,Color("7dffaa"),26,280,float(e.metadata.get("angle",0)),"mote",false);particles.burst(e.point,Color("e6fff0"),10,240,float(e.metadata.get("angle",0)),"twinkle",false);particles.burst(e.point,Color("1f5a3a"),12,140,float(e.metadata.get("angle",0)),"smoke",false)
				"nm_spore":
					particles.burst(e.point,Color("5aff9a"),14,160,-PI*.5,"mote",false);particles.burst(e.point,Color("1f4a2a"),6,90,-PI*.5,"smoke",false)
				"nm_hatch":
					# The spore bursts: a 악귀 wakes in a puff of green murk.
					particles.burst(e.point,Color("5aff9a"),22,200,-PI*.5,"mote",false);particles.burst(e.point,Color("1f4a2a"),12,120,-PI*.5,"smoke",false);particles.burst(e.point,Color("e6fff0"),8,160,-PI*.5,"twinkle",false)
				"fiend_spawn":
					particles.burst(e.point,Color("3fd07a"),10,120,-PI*.5,"smoke",false)
				"rot_cast":
					# 부패: poison light gathers and spits out.
					particles.burst(e.point,Color("a6e05a"),14,160,-PI*.5,"mote",false);particles.burst(e.point,Color("5a7a2a"),6,80,-PI*.5,"smoke",false)
				"rot_hit":
					# A rotting unit: a burst of green-violet murk.
					particles.burst(e.point,Color("8fd43a"),12,150,-PI*.5,"mote",false);particles.burst(e.point,Color("6a4a8a"),8,90,-PI*.5,"smoke",false)
				"count_bite":
					# 흡혈: the 4th bite draws blood back to the 백작.
					particles.burst(e.point,Color("ff3b52"),14,170,-PI*.5,"mote",false);particles.burst(e.point,Color("8a0f22"),6,90,-PI*.5,"smoke",false)
				"count_feast":
					particles.burst(e.point+Vector2(0,-84),Color("ff5a6a"),18,150,0,"twinkle",true);particles.burst(e.point+Vector2(0,-84),Color("c0182e"),10,90,0,"smoke",true)
				"count_drain":
					# Each drained enemy bleeds up toward the orb; the orb flares as it drinks.
					count_absorb[int(e.metadata.get("actor_id",-1))]=real_age
					for fp in e.metadata.get("from",[]):
						var fv: Vector2=CharacterPersistence.vector(fp)
						particles.burst(fv,Color("e0223c"),9,150,(e.point+Vector2(0,-84)-fv).angle(),"mote",false);particles.burst(fv,Color("6e0716"),3,60,-PI*.5,"smoke",false)
				"count_slam":
					# 진홍빛 선혈: the orb is slammed into the ground. A hit stop, a heavy shake, a blood-red
					# explosion and irregular blood spikes (long in the middle, short at the edge). Not the shared shock shader.
					var sr: float=float(e.metadata.get("radius",150));var sb: int=int(e.metadata.get("blood",0))
					add_effect("blood_slam",e.point,Color("e0223c"),sr,1.5)
					# Irregular blood spikes: long near the middle, shorter toward the edge, leaning outward.
					var spikes: Array=[];var srng:=RandomNumberGenerator.new();srng.seed=int(e.point.x*13+e.point.y*7+sb)
					for si in range(26):
						var sd: float=sr*.92*pow(srng.randf(),.8);var sa: float=srng.randf()*TAU;var base: Vector2=e.point+Vector2.from_angle(sa)*sd
						var near: float=1-sd/sr;var sl: float=(26+150*pow(near,1.4))*srng.randf_range(.75,1.15)
						var lean: float=clampf((base.x-e.point.x)/sr,-1,1)*.75+srng.randf_range(-.18,.18)
						spikes.append({"base":base,"len":sl,"width":clampf(sl*.2,9,30),"angle":-PI*.5+lean,"delay":sd/sr*.1+srng.randf()*.04})
						if srng.randf()<.5:particles.burst(base,Color("c0182e"),3,70,-PI*.5,"mote",false)
					spikes.sort_custom(func(a,b):return a.base.y<b.base.y)
					effects[-1]["spikes"]=spikes
					impact_pause(110);camera.impact(14+minf(10,sb*.6),e.point)
					particles.burst(e.point,Color("ff2a44"),40,sr*2.8,0,"mote",true);particles.burst(e.point,Color("e0223c"),22,sr*1.8,-PI*.5,"twinkle",true)
					particles.burst(e.point,Color("8a0f22"),16,sr*1.2,0,"plume",true);particles.burst(e.point,Color("5a0612"),10,sr*.7,-PI*.5,"smoke",true)
				"nebula_vortex":
					# 성운 소용돌이: the nebula swirls open where the third punch landed.
					var vr: float=float(e.metadata.get("radius",90))
					add_effect("glow_bloom",e.point,Color("9b7bff"),vr,.45)
					particles.burst(e.point,Color("c9b6ff"),14,vr*1.6,0,"twinkle",true);particles.burst(e.point,Color("7f5cff"),10,vr*1.2,0,"mote",true)
				"nebula_mark","nebula_shield":
					# 성운의 표식 moves to a new ally / 성운의 힘 shields the bearer.
					var nt=null
					for v in battle.units:
						if v.battle_id==int(e.metadata.get("target_id",-1)):nt=v
					if nt!=null:
						var shield: bool=kind=="nebula_shield"
						add_effect("glow_bloom",nt.position,Color("b79cff"),70 if shield else 56,.5)
						particles.burst(nt.position,Color("e6dcff"),14 if shield else 8,140,-PI*.5,"twinkle",false)
				"monk_blessing":
					# 업화의 가호: a ring of flame bursts out; every guarded ally flares gold.
					var mr: float=float(e.metadata.get("radius",170))
					add_effect("slime_ring",e.point,Color("ff8a3d"),mr,.55);add_effect("explosion",e.point,Color("ffb36b"),mr*.6,.4)
					particles.burst(e.point,Color("ff7a2a"),28,mr*2.2,0,"spark",true);particles.burst(e.point,Color("ffd27a"),12,mr*1.2,-PI*.5,"shard",true)
					for id in e.metadata.get("allies",[]):
						for v in battle.units:
							if v.battle_id==int(id):add_effect("shield_hit",v.position,Color("ffd36b"),40);particles.burst(v.position,Color("ffe6a0"),8,120,-PI*.5,"mote",false)
					camera.impact(5,e.point)
				"mirror_ward":
					# 반사: a pale ring spreads from the mirror; every covered ally glints.
					# The wider 반사: a mirror flash, rings of glass rolling out, and a beam of light to each ally.
					var wr: float=float(e.metadata.get("radius",320))
					add_effect("hero_shock",e.point,Color("e8fbff"),wr*.6,.45)
					for w in range(3):add_effect("slime_ring",e.point,Color("c4f4f7").lerp(Color("f6b5ec"),w*.5),wr*(.55+w*.25),.4+w*.18)
					particles.burst(e.point,Color("f6b5ec"),26,wr*1.8,0,"shard",true);particles.burst(e.point,Color("e8fbff"),20,wr*1.4,0,"shard",true)
					if use_shader_fx:shader_fx.shock(e.point,wr,.5,Color("e8fbff"))
					camera.impact(4,e.point)
					for id in e.metadata.get("allies",[]):
						for v in battle.units:
							if v.battle_id==int(id):
								add_effect("shield_hit",v.position,Color("c4f4f7"),48)
								if v.position.distance_to(e.point)>8:add_effect("bounty_tracer",e.point,Color("e8fbff"),0,.35);effects[-1]["to"]=v.position
				"mirror_beyond":
					# 저 너머의 모습: a sliver of the blow crosses as light and settles on the ally as a shield.
					var mfrom: Vector2=CharacterPersistence.vector(e.metadata.get("from",CharacterPersistence.point(e.point)))
					add_effect("bounty_tracer",mfrom,Color("c4f4f7"),0,.3);effects[-1]["to"]=e.point
					add_effect("shield_hit",e.point,Color("c4f4f7"),34);particles.burst(e.point,Color("f6b5ec"),4,120,-PI*.5,"shard",true)
				"bleed_pop":
					particles.burst(e.point+Vector2(0,-10),Color("d23a4a"),mini(10,3+int(e.metadata.get("stacks",1))),140,PI*.5,"spark",true)
				"spear_thrust":
					particles.burst(e.point,Color("9fe07a"),6,160,0,"spark",true)
				"spear_throw":
					particles.burst(e.point,Color("cfe8a8"),8,200,float(e.metadata.get("angle",0)),"spark",true)
				"spear_impale":
					add_effect("hero_shock",e.point,Color("8fd14f"),80,.5);particles.burst(e.point,Color("b8ff7a"),18,280,0,"shard",true)
					add_effect("slime_ring",e.point,Color("e84a5a"),60,.6);camera.impact(7,e.point)
				"ski_set":
					particles.burst(e.point,Color("f2f8ff"),10,140,0,"smoke",true)
				"ski_run":
					add_effect("slime_ring",e.point,Color("cfeaff"),50,.4);particles.burst(e.point,Color("ffffff"),16,260,float(e.metadata.get("angle",0))+PI,"smoke",true)
				"ski_hit":
					add_effect("hero_shock",e.point,Color("bfe9ff"),60 if bool(e.metadata.get("club",false)) else 40,.4)
					particles.burst(e.point,Color("e8f6ff"),14,280,0,"shard",true);camera.impact(4,e.point)
				"storm_burst":
					var sr: float=float(e.metadata.get("radius",280))
					add_effect("storm_burst",e.point,Color("9fdcff"),sr,.8)
					particles.burst(e.point,Color("dff6ff"),40,sr*2.4,0,"spark",true);particles.burst(e.point,Color("7bbfff"),16,sr*1.4,0,"shard",true)
					impact_pause(70);camera.impact(10,e.point)
				"great_slash":
					var ga: float=float(e.metadata.get("angle",0))
					add_effect("great_slash",e.point,Color("ffd27a"),float(e.metadata.get("reach",190)),.5,ga)
					particles.burst(e.point+Vector2.from_angle(ga)*120,Color("fff2cd"),30,420,ga,"spark",true)
					impact_pause(60);camera.impact(9,e.point)
				"ski_club":
					add_effect("hero_shock",e.point,Color("8fd0ff"),90,.6);particles.burst(e.point,Color("ffffff"),24,300,-PI*.5,"spark",true)
				"ski_stop":
					particles.burst(e.point,Color("f2f8ff"),12,180,0,"smoke",true)
				"krampus_coil":
					particles.burst(e.point,Color("f2f4f8"),10,180,0,"spark",true);particles.burst(e.point,Color("e84a5a"),8,160,0,"shard",true)
				"krampus_naughty":
					add_effect("hero_shock",e.point,Color("ff5a6a"),70,.5);particles.burst(e.point,Color("ffd0d6"),14,220,-PI*.5,"spark",true)
					camera.impact(5,e.point)
				"krampus_sack":
					add_effect("slime_ring",e.point,Color("d8404a"),70,.6);particles.burst(e.point,Color("e84a5a"),18,260,-PI*.5,"shard",true)
					camera.impact(6,e.point)
				"krampus_release":
					add_effect("slime_ring",e.point,Color("ffb0b8"),60,.4);particles.burst(e.point,Color("f2e6e0"),12,220,-PI*.5,"smoke",true)
				"bounty_marked":
					add_effect("targeted",e.point,Color("ffcf6e"),42,.8)
					particles.burst(e.point,Color("ffd65c"),10,160,-PI*.5,"spark",true)
				"bounty_paid":
					# Bounty collected: gold coins burst from the fallen target and a "+100 G" rises.
					particles.burst(e.point,Color("ffd65c"),26,320,-PI*.5,"shard",true);particles.burst(e.point,Color("fff3c4"),12,200,-PI*.5,"spark",true)
					add_effect("star_burst",e.point,Color("ffd65c"),90,.8)
					add_effect("gift_text",e.point,Color("ffd65c"),0,1.6);effects[-1]["text"]="현상금 +%d G"%int(e.metadata.get("gold",100))
				"deagle_shot":
					# Muzzle flash, smoke and a spent casing flicked aside.
					var ma: float=float(e.metadata.get("angle",0))
					add_effect("muzzle_flash",e.point,Color("ff6a5a") if e.metadata.get("red",false) else Color("ffcf6e"),34,.12,ma)
					particles.burst(e.point,Color("fff3c4"),8,260,ma,"spark",true);particles.burst(e.point,Color("8a8478"),5,70,ma,"smoke",true)
					particles.burst(e.point-Vector2.from_angle(ma)*26,Color("e8c46a"),1,180,ma-PI*.5,"shard",true)
					camera.impact(2.5,e.point)
				"deagle_reload":
					add_effect("gift_text",e.point,Color("d9a45a"),0,.8);effects[-1]["text"]="장전"
				"bounty_shot":
					# 현상금 집행: an instant shot straight to each marked target, which is chained in place.
					var to: Vector2=CharacterPersistence.vector(e.metadata.get("to",{}),e.point)
					add_effect("bounty_tracer",e.point,Color("ffcf6e"),0,.45);effects[-1]["to"]=to
					add_effect("star_burst",to,Color("ffd65c"),70,.6)
					add_effect("gift_mark",to,Color("b8c2d6"),40,1.6);effects[-1]["mark"]="root"
					particles.burst(to,Color("fff3c4"),18,340,(to-e.point).angle(),"spark",true);particles.burst(e.point,Color("ffcf6e"),10,260,(to-e.point).angle(),"spark",true)
					impact_pause(60);camera.impact(9,to)
				"snow_club":
					# The ice club lands: frost chips and a cold ring.
					var ca: float=float(e.metadata.get("angle",0))
					add_effect("slime_ring",e.point,Color("cfeeff"),34,.35)
					particles.burst(e.point,Color("e8f8ff"),10,260,ca,"shard",true);particles.burst(e.point,Color("9fd8f0"),6,180,ca,"spark",true)
				"santa_shove":
					# A red-and-white candy-cane swing with a puff of gold dust.
					add_effect("candy_arc",e.point,Color("e8525a"),54,.32,float(e.metadata.get("angle",0)))
					particles.burst(e.point,Color("ffd65c"),8,220,float(e.metadata.get("angle",0)),"spark",true);particles.burst(e.point,Color("ffffff"),4,120,0,"smoke",true)
				"snow_charge":
					# The snowman gathers itself: a blizzard spirals in and a snowball forms in front of it.
					add_effect("snow_gather",e.point,Color("e8f6ff"),110,float(e.metadata.get("time",.8)),float(e.metadata.get("angle",0)))
					add_effect("frost_patch",e.point,Color("cfeeff"),80,float(e.metadata.get("time",.8))+.6)
					particles.burst(e.point,Color("ffffff"),14,160,0,"smoke",true)
				"snowball_burst":
					# The giant snowball bursts against the wall: a dome of snow, flying chunks and a frozen crater.
					var sb: float=float(e.metadata.get("radius",115))
					add_effect("hero_shock",e.point,Color("dff4ff"),sb*1.3,.85)
					add_effect("snow_dome",e.point,Color("ffffff"),sb*1.5,1.1)
					add_effect("slime_ring",e.point,Color("ffffff"),sb*1.6,.8)
					add_effect("ice_spikes",e.point,Color("cfeeff"),sb,1.1,0.0);effects[-1]["count"]=22
					add_effect("frost_patch",e.point,Color("cfeeff"),sb*1.1,2.6)
					if use_shader_fx:shader_fx.shock(e.point,sb*1.2,.8,Color("dff4ff"))
					particles.burst(e.point,Color("ffffff"),48,560,0,"shard",true);particles.burst(e.point,Color("e6f2fa"),34,240,0,"smoke",true)
					particles.burst(e.point,Color("bfe6ff"),22,380,0,"spark",true);particles.burst(e.point,Color("f4fbff"),16,120,-PI*.5,"mote",true)
					impact_pause(110);camera.impact(15,e.point)
				"santa_away":
					# Santa vanishes in a burst of gold stars; snow starts to fall over the whole field, the
					# sleigh's shadow flies across with a trail of stardust and a gift drops on everyone.
					particles.burst(e.point,Color("ffffff"),26,300,0,"smoke",true);particles.burst(e.point,Color("e8525a"),16,280,0,"spark",true)
					particles.burst(e.point,Color("ffd65c"),24,360,0,"spark",true);particles.burst(e.point,Color("fff3c4"),12,160,-PI*.5,"mote",true)
					add_effect("star_burst",e.point,Color("ffd65c"),120,.9)
					add_effect("slime_ring",e.point,Color("ffd0d4"),70,.55)
					if use_shader_fx:shader_fx.shock(e.point,140,.6,Color("ffd65c"))
					camera.impact(8,e.point)
					# Both follow Santa's own clock so they stay in step with the gifts actually landing.
					var away: float=float(e.metadata.get("time",3.2));var santa_id: int=int(e.metadata.get("actor_id",0))
					add_effect("santa_snowfall",e.point,Color.WHITE,0,away+1);effects[-1]["santa"]=santa_id;effects[-1]["away"]=away
					add_effect("santa_sleigh",e.point,Color("1a1426"),0,away+1);effects[-1]["santa"]=santa_id;effects[-1]["away"]=away
					for gift in e.metadata.get("gifts",[]):
						add_effect("gift_fall",e.point,Color("4fbf6a") if bool(gift.get("ally",false)) else Color("d8404a"),20,away+1)
						effects[-1]["target"]=int(gift.get("to",0));effects[-1]["santa"]=santa_id;effects[-1]["at"]=float(gift.get("at",1))
				"santa_gift":
					# The gift lands and bursts open: a light pillar, confetti, the lid flying off and a
					# mark for what was inside.
					var ally_gift: bool=bool(e.metadata.get("ally",false));var gk: String=String(e.metadata.get("kind",""))
					var gc: Color=Color("6fe08a") if ally_gift else Color("ff6a6a")
					add_effect("gift_pillar",e.point,gc,46,.8)
					add_effect("gift_open",e.point,Color("4fbf6a") if ally_gift else Color("d8404a"),22,.7,randf_range(-.6,.6))
					add_effect("gift_mark",e.point,gc,40,1.2);effects[-1]["mark"]=gk
					add_effect("slime_ring",e.point,gc.lightened(.3),52,.5)
					for confetti in [Color("e8525a"),Color("4fbf6a"),Color("ffd65c"),Color("ffffff")]:particles.burst(e.point+Vector2(0,-10),confetti,6,300,-PI*.5,"shard",true)
					match gk:
						"heal20","heal30":particles.burst(e.point,Color("86e3a4"),16,160,-PI*.5,"heal",true)
						"ult_full","ult_half":particles.burst(e.point,Color("9fd8ff"),14,220,-PI*.5,"mote",true);particles.burst(e.point,Color("ffd65c"),10,200,-PI*.5,"spark",true)
						"power":particles.burst(e.point,Color("ff9a4a"),14,240,-PI*.5,"ember",true)
						"mid","high":
							add_effect("ice_spikes",e.point,Color("cfeeff"),40 if gk=="mid" else 58,.8,0.0);effects[-1]["count"]=8 if gk=="mid" else 12
							particles.burst(e.point,Color("e8f8ff"),14 if gk=="mid" else 24,320,0,"shard",true)
							if gk=="high":camera.impact(6,e.point)
						"weak":particles.burst(e.point,Color("b48cff"),12,140,PI*.5,"plume",true)
						"drain":particles.burst(e.point,Color("6b7ab0"),12,180,0,"smoke",true)
					add_effect("gift_text",e.point,gc,0,1.4);effects[-1]["text"]=GIFT_LABELS.get(gk,"선물")
				"santa_back":
					# Santa drops back in with a ring of gold stars and a puff of snow.
					particles.burst(e.point,Color("ffffff"),24,260,0,"smoke",true);particles.burst(e.point,Color("ffd65c"),20,300,0,"spark",true)
					add_effect("star_burst",e.point,Color("ffd65c"),100,.8)
					add_effect("slime_ring",e.point,Color("ffd0d4"),70,.5);camera.impact(6,e.point)
				"parrot_mimic":
					# Feathers burst off the parrot; a thin streak links it to the enemy it copies.
					particles.burst(e.point,Color("8fd47a"),16,260,0,"shard",true);particles.burst(e.point,Color("ffd65c"),10,200,0,"spark",true)
					add_effect("slime_ring",e.point,Color("c9f5a0"),60,.5)
				"hero_grab":
					add_effect("hero_grab",e.point,Color("ffd27a"),46,.4)
					particles.burst(e.point,Color("fff1c4"),10,200,0,"spark",true);camera.impact(5,e.point)
				"hero_punch":
					var angle: float=float(e.metadata.get("angle",0))
					add_effect("hero_punch",e.point,Color("ffb347"),280,.9,angle)
					if use_shader_fx:shader_fx.shock(e.point,240,.75,Color("ffab45"),angle,.85)
					particles.burst(e.point,Color("ffe1a0"),30,560,angle,"spark",true);particles.burst(e.point,Color("6b5a4a"),18,280,angle,"smoke",true)
					particles.burst(e.point,Color("c8a77c"),16,460,angle,"shard",true)
					impact_pause(150);camera.impact(18,e.point);camera.focus(e.point)
			if kind=="dragon_heart":
				add_effect("dragon_heart",e.point,Color("ff8a4a"),float(e.metadata.get("radius",130)),.6)
				particles.burst(e.point,Color("ffbf72"),12,170,0,"ember",false)
			elif kind=="phoenix":
				add_effect("hero_rescue",e.point,Color("ffb347"),48,.9)
				particles.burst(e.point,Color("ffbf72"),22,260,-PI*.5,"ember",true);camera.impact(6,e.point)
			if kind=="parry_fail":
				# 패링 실패: the guard cracks red and falls apart.
				var who: BattleUnit=battle.find_unit(int(e.metadata.get("actor_id",-1)))
				add_effect("parry_fail",e.point,Color("ff5a4a"),38*(who.combat_scale() if who!=null else 1.0),.6)
				particles.burst(e.point,Color("ff8a7a"),12,220,0,"shard",true);camera.impact(3,e.point)
			if kind in ["clash","parry_success","warrior_parry","ultimate","hero_rescue","wave_stun","vigor_totem","charge_totem"]:
				var tint: Color=Color("8edff7") if "parry" in kind else ArenaUI.GOLD if kind=="clash" else AttackVisuals.ink(int(e.metadata.get("type",0))) if kind=="ultimate" else Color("cb9aff")
				add_effect(kind,e.point,tint,42 if kind=="clash" else 55 if kind=="ultimate" else 32)
				if kind in ["parry_success","warrior_parry"]:
					var defender: BattleUnit=battle.units.filter(func(u):return u.position.distance_to(e.point)<2).front() if battle.units.any(func(u):return u.position.distance_to(e.point)<2) else null
					if defender!=null:effects[-1].angle=defender.facing;effects[-1].radius=44*defender.combat_scale()
					# 완벽 패링: a wider, longer flash and a harder shake.
					if e.metadata.get("perfect",false):
						effects[-1].radius*=1.2;effects[-1].life=.6;effects[-1]["perfect"]=true
						particles.burst(e.point,Color("fff2c0"),12,240,0,"spark",true);camera.impact(6,e.point)
				if kind in ["parry_success","warrior_parry"]:particles.burst(e.point,Color("c8faff"),8,200,effects[-1].angle,"spark",true)
				if kind=="ultimate":
					impact_pause(110);particles.burst(e.point,tint.lightened(.3),34,460,0,"spark",true);particles.burst(e.point,tint,18,180,-PI*.5,"mote",true)
					particles.burst(e.point,Color.WHITE,14,520,0,"shard",true)
					if use_shader_fx:shader_fx.shock(e.point,300,.6,tint)
					effects[-1]["actor"]=String(e.metadata.get("actor",""));effects[-1]["type"]=int(e.metadata.get("type",0));effects[-1].life=.9
					add_effect("ult_flash",e.point,tint,0,.75)
				if kind in ["clash","ultimate"]:camera.impact(5,e.point);camera.focus(e.point)
		for u in battle.units:
			var old: Dictionary=previous.get(u.battle_id,{"hp":u.current_hp,"shield":0,"stun":0,"inv":0})
			# 끈질긴 생명's ticks are summed by TrialFx instead.
			var gain: float=u.current_hp-float(old.hp)
			if gain>0 and not battle.trials.is_empty():gain=trial_fx.shown_heal(u,gain)
			if gain>.01:add_effect("heal",u.position,Color("77edb4"),25);number("heal",u.position,gain,Color("77edb4"),u.battle_id)
			if u.stun_remaining>0 and float(old.stun)<=0:add_effect("stun",u.position,ArenaUI.GOLD,32)
			if u.invincible_remaining>0 and float(old.inv)<=0:add_effect("invincible",u.position,ArenaUI.GOLD,38)
			previous[u.battle_id]={"hp":u.current_hp,"shield":u.shield_hp,"stun":u.stun_remaining,"inv":u.invincible_remaining}
		trial_fx.end_frame()
	_status_emitters(delta);hunter_fx.advance(self,battle,delta);steel_fx.advance(self,battle,delta);card_fx.advance(self,battle,delta);_advance_orbs(delta);item_fx.advance(delta)
	var rows: Array=[]
	for unit in battle.units:
		if unit.alive:rows.append({"position":unit.position,"velocity":unit.velocity,"scale":unit.combat_scale()})
	# 신앙 부름: the gathering 사도 counts as a unit for the camera.
	for team in battle.synergy_tiers:
		if SynergyCatalog.gathering(battle,int(team)):rows.append({"position":SynergyCatalog.apostle_point(),"scale":1.6})
	map_side=ArenaMap.SIDES[battle.map];camera.side=map_side;camera.view=ArenaMap.VIEWS[battle.map]
	camera.set_framing(rows)
	var ending: bool=battle.finished and end_age<1.55 and camera.finale_remaining>0
	if battle.clock.state==BattleClock.State.TURNING_SLOWDOWN and not battle.finished:camera.advance_overview(ui_delta,2.0,ArenaCameraController.TURNING_ZOOM)
	else:camera.advance(ui_delta,(battle.clock.state!=BattleClock.State.NORMAL or battle.finished) and not ending,ArenaCameraController.TURNING_ZOOM if battle.clock.state==BattleClock.State.TURNING_PAUSED else 1.0)
	queue_redraw()
	if is_instance_valid(glow_layer):glow_layer.queue_redraw()
	if is_instance_valid(bar_overlay):bar_overlay.queue_redraw()
	if is_instance_valid(field_layer) and board!=null:
		var rect: Rect2=board.board_rect()
		var at:=Transform2D(0,Vector2.ONE*rect.size.x/camera.view,0,rect.position)*camera.transform()
		field_layer.sync(battle.zones.entries,at,real_age)
		if is_instance_valid(shader_fx):
			if use_shader_fx:shader_fx.advance(delta);shader_fx.sync(battle,at,real_age)
			else:shader_fx.clear()
		if is_instance_valid(abyss_layer):
			if use_shader_fx:abyss_layer.sync(battle,at,real_age)
			else:abyss_layer.clear()
## Antialiasing off above these counts (VfxArt.aa); small fights keep smooth lines.
const AA_UNITS: int = 12
const AA_PARTICLES: int = 160
const AA_EFFECTS: int = 14
func _draw() -> void:
	if not is_instance_valid(battle) or board==null:return
	VfxArt.aa=_smooth_lines()
	_draw_battle()
	VfxArt.aa=true
## Smooth (antialiased) lines only while the field is light.
func _smooth_lines() -> bool:
	if particles.entries.size()>AA_PARTICLES or effects.size()>AA_EFFECTS:return false
	var alive: int=0
	for u in battle.units:
		if u.alive:alive+=1
	return alive<=AA_UNITS
var synergy_sparks: Dictionary = {}
func _synergy_aura(u) -> void:
	var r: float=25*u.combat_scale();var keys: Array=u.synergies.keys();var top: int=0;var lead: StringName=keys[0]
	for k in keys:
		if int(u.synergies[k])>top:top=int(u.synergies[k]);lead=k
	var feet: Vector2=u.position+Vector2(0,r*.55)
	if top>=2:VfxArt.glow(self,feet,r*(1.3+.25*top),SynergyCatalog.color_of(lead),.10+.05*top+.03*sin(real_age*3+u.battle_id))
	var idx: int=0
	for k in keys:
		var step: int=int(u.synergies[k]);var col: Color=SynergyCatalog.color_of(k)
		for i in range(step):
			var a: float=real_age*(1.3+.25*idx)+i*TAU/step+idx*1.7+u.battle_id
			var p: Vector2=feet+Vector2(cos(a)*(r+6+idx*4),sin(a)*(r+6+idx*4)*.42)
			VfxArt.glow(self,p,7+step*1.5,col,.45);draw_circle(p,2+step*.6,col.lightened(.45))
		idx+=1
	# Step 3: sparks rise now and then.
	if top>=3 and GameSettings.particles>0 and real_age-float(synergy_sparks.get(u.battle_id,-9))>.35:
		synergy_sparks[u.battle_id]=real_age;particles.burst(u.position+Vector2(randf_range(-r,r),r*.4),SynergyCatalog.color_of(lead),2,70,-PI*.5,"mote",false)
func _draw_battle() -> void:
	map_side=ArenaMap.SIDES[battle.map];camera.side=map_side;camera.view=ArenaMap.VIEWS[battle.map]
	var rect: Rect2=board.board_rect();var factor: float=rect.size.x/camera.view
	# All map geometry shares the actor camera, including shake; the ground itself is drawn by the
	# clipped GroundLayer behind this node.
	parent_transform=Transform2D(0,Vector2.ONE*factor,0,rect.position)*camera.transform()
	MirrorView.on=camera.mirror;MirrorView.view=parent_transform
	draw_set_transform_matrix(parent_transform)
	if is_instance_valid(field_layer):field_layer.align(parent_transform)
	if is_instance_valid(shader_fx):shader_fx.align(parent_transform)
	if is_instance_valid(abyss_layer):abyss_layer.align(parent_transform)
	if cinematic.started and battle.finished:
		_draw_ending();draw_set_transform(Vector2.ZERO);_draw_multi_kill(rect);return
	for z in ([] if battle.finished else battle.zones.entries):
		var point: Vector2=CharacterPersistence.vector(z.point);var c: Color=ZONE_COLORS.get(z.kind,Color("a3b7ff"));var radius: float=z.radius
		if z.kind=="ring":
			draw_rect(Rect2(point-Vector2.ONE*radius,Vector2.ONE*radius*2),Color(c,.055))
			for layer in range(3):draw_rect(Rect2(point-Vector2.ONE*(radius-layer*5),Vector2.ONE*(radius-layer*5)*2),[Color("f7d6aa"),Color("e07a5b"),Color("5c83bc")][layer],false,3)
			for x in [-1,1]:
				for y in [-1,1]:draw_rect(Rect2(point+Vector2(x,y)*radius-Vector2.ONE*6,Vector2.ONE*12),Color("f2d1a0"))
		elif z.kind=="oilFire":_oil_fire(z)
		else:
			VfxArt.field(self,z,real_age,c)
			if z.get("ultimate",false):_ult_zone(z,point,radius)
			if z.kind=="discharge":
				for i in range(8):VisualShapes.bolt(self,point,point+Vector2.from_angle(i*TAU/8+real_age)*radius,c,i,3)
	# 만찬의 시간: blood is drawn out of every enemy in range and streams into the orb above the 백작;
	# the orb grows with each 선혈 and burns a deeper, fiercer blood red (light, glints and smoke only).
	for u in ([] if battle.finished else battle.units):
		if not u.alive or u.data.type_id!=CharacterCatalog.COUNT or not CountAbility.feasting(u):continue
		var cb: int=CountAbility.blood(u);var cs: float=u.combat_scale();var fill: float=minf(1,cb/16.0)
		var absorb: float=maxf(0,1-(real_age-float(count_absorb.get(u.battle_id,-9)))/.45)
		var co: Vector2=u.position+Vector2(0,-84*cs);var crr: float=(16+minf(30,cb*1.9))*cs*(1+.22*absorb)
		var hot: Color=Color("a0142a").lerp(Color("ff1436"),fill);var pulse: float=.5+.5*sin(real_age*(5+cb*.35))
		# The feast's reach: a soft, light red ring on the real radius.
		var fr: float=CountAbility.FEAST_RADIUS*cs
		VfxArt.arc(self,u.position,fr,0,TAU,72,Color("ff6b7a",.45+.15*pulse),2.5,true)
		for k in range(40):VfxArt.glow(self,u.position+Vector2.from_angle(k*TAU/40+real_age*.2)*fr,16,Color("ff5a6a"),.16+.08*pulse)
		# Blood streams: from each enemy in range a bead of blood flows up along a curve into the orb.
		for e in battle.units:
			if not e.alive or e.team==u.team or e.unavailable() or e.position.distance_to(u.position)>CountAbility.FEAST_RADIUS*cs+24*e.combat_scale():continue
			var ef: Vector2=e.position+Vector2(0,-8);var mid: Vector2=(ef+co)*.5+Vector2((co.x-ef.x)*.15,-70*cs)
			VfxArt.glow(self,ef,26*e.combat_scale(),Color("c0182e"),.35+.4*absorb)
			# The vein: a continuous soft band of dark blood light along the whole path...
			for k in range(22):
				var vt: float=k/21.0;var vp: Vector2=ef.lerp(mid,vt).lerp(mid.lerp(co,vt),vt)
				VfxArt.glow(self,vp,(22+6*absorb)*cs*(1-.3*vt),Color("8a0f22"),.45+.3*absorb)
			# ...and the blood itself flowing up it, long overlapping streaks with bright heads.
			for k in range(14):
				var ft: float=fposmod(real_age*(1.1+.9*absorb)+k/14.0+e.battle_id*.37,1.0)
				var fp: Vector2=ef.lerp(mid,ft).lerp(mid.lerp(co,ft),ft)
				var fn: Vector2=ef.lerp(mid,ft+.05).lerp(mid.lerp(co,ft+.05),ft+.05)
				var fa: float=sin(ft*PI)*.5+.4
				var fd: float=(fn-fp).angle()
				VfxArt.glow(self,fp,(11+5*absorb)*cs,Color("d4203a"),fa);VfxArt.quad(self,VfxArt.FLARE,fp,Vector2((26+12*absorb)*cs,(9+4*absorb)*cs),fd,Color("ff2a44",fa))
				VfxArt.quad(self,VfxArt.FLARE,fp,Vector2((16+6*absorb)*cs,(4+2*absorb)*cs),fd,Color("ff9aa8",fa*.9))
				if k%2==0:VfxArt.glow(self,fp,6*cs,Color("ffd0d6"),fa)
		# The orb: a deep halo, turning blood smoke, a fierce red body and a white-hot heart.
		VfxArt.glow(self,co,crr*(4.2+1.5*fill),Color("8a0f22"),.45+.25*fill+.2*absorb)
		for k in range(3):VfxArt.quad(self,VfxArt.SMOKE,co,Vector2.ONE*crr*(1.5+.3*k),real_age*(1.3+.5*k)*(1 if k%2==0 else -1),Color(hot.darkened(.3),.6))
		VfxArt.glow(self,co,crr*1.8,hot,.85+.15*pulse);VfxArt.glow(self,co,crr*1.15,hot.lightened(.15),1.0)
		VfxArt.glow(self,co,crr*.6,Color("ff7a8c").lerp(Color("ffd0d6"),absorb),.95);VfxArt.glow(self,co,crr*.28,Color("fff4f5"),.8+.2*absorb)
		for k in range(10):
			var ct: float=fposmod(real_age*.9+k*.1,1.0);var ca: float=k*2.39+real_age*2.4+ct*3
			VfxArt.star(self,co+Vector2.from_angle(ca)*crr*(2.6-1.9*ct),(3+4*ct)*cs,Color("ffb3bb"),sin(ct*PI)*.85,ca)
	# 성운의 표식: a soft violet light under the marked ally and three small stars circling it.
	for u in ([] if battle.finished else battle.units):
		if not u.alive or u.data.type_id!=CharacterCatalog.NEBULA_KEEPER:continue
		var nb=NebulaKeeperAbility.bearer(u)
		if nb==null or not nb.alive:continue
		var nr: float=30*nb.combat_scale()
		VfxArt.glow(self,nb.position,nr*1.6,Color("8a6cff"),.2+.06*sin(real_age*3))
		VfxArt.glow(self,nb.position+Vector2(0,nr*.7),nr*1.2,Color("b79cff"),.3,.35)
		for i in range(3):
			var na: float=real_age*1.6+i*TAU/3
			VfxArt.star(self,nb.position+Vector2(cos(na)*nr,sin(na)*nr*.35+nr*.7),4,Color("e6dcff"),.75,na)
	# 칼날의 저주: blades circling the cursed scout.
	for u in ([] if battle.finished else battle.units):
		if not u.alive or u.data.type_id!=CharacterCatalog.FALLEN_SCOUT or not FallenScoutAbility.cursed(u):continue
		var cs_r: float=34*u.combat_scale()
		VfxArt.glow(self,u.position,cs_r*1.4,Color("b05acf"),.25+.1*sin(real_age*5))
		for i in range(3):
			var ca: float=real_age*3.2+i*TAU/3;var cp: Vector2=u.position+Vector2.from_angle(ca)*cs_r
			var cd: Vector2=Vector2.from_angle(ca+PI*.5)
			draw_primitive(PackedVector2Array([cp-cd.orthogonal()*3,cp+cd*12,cp+cd.orthogonal()*3]),PackedColorArray([Color("9a9ab0",.9)]),PackedVector2Array())
			draw_line(cp,cp+cd*11,Color("e0405a",.9),1.4,VfxArt.aa)
	# 별무리 공명: 울려퍼지는 메아리 is a slow, shining cyan galaxy with twinkling stars;
	# 요동치는 격류 a deep-blue whirlpool, its arms spinning fast and star dust falling into its eye.
	for u in ([] if battle.finished else battle.units):
		if not u.alive:continue
		var br: float=BellatrixAbility.RADIUS*u.combat_scale()
		if BellatrixAbility.echoing(u):_bella_galaxy(u.position,br,real_age*.9,BELLA_ALLY,1.0,false)
		if BellatrixAbility.surging(u):_bella_galaxy(u.position,br,-real_age*3.2,BELLA_FOE,1.0,true)
	# 대주교: the 법진 it is drawing, and black stars glowing red that circle it per 징조.
	for u in ([] if battle.finished else battle.units):
		if u.data.type_id!=CharacterCatalog.ARCHBISHOP or not u.alive:continue
		var ascl: float=u.combat_scale()
		if ArchbishopAbility.drawing(u):
			var pr: float=ArchbishopAbility.draw_progress(u);var cr: float=70*ascl;var sp: float=real_age*.8
			draw_circle(u.position,cr,Color(.25,0,.05,.18+.12*pr))
			VfxArt.glow(self,u.position,cr*1.3,Color("ff2a3a"),.15+.3*pr)
			VfxArt.arc(self,u.position,cr,-PI/2,-PI/2+TAU*pr,64,Color("ff4a55"),3,true)
			VfxArt.arc(self,u.position,cr*.78,sp,sp+TAU*minf(1,pr*1.3),48,Color("ff8a90",.8),2,true)
			var star:=PackedVector2Array()
			for k in range(6):star.append(u.position+Vector2.from_angle(-sp+k*TAU*2/5-PI/2)*cr*.72)
			var upto: int=int(ceil(5*pr))
			for k in range(mini(upto,5)):draw_line(star[k],star[k].lerp(star[k+1],clampf(5*pr-k,0,1)),Color("ff6a70",.85),2,VfxArt.aa)
			for k in range(8):
				if float(k)/8<pr:VfxArt.star(self,u.position+Vector2.from_angle(sp+k*TAU/8)*cr,5*ascl,Color("ffd0d4"),.8,real_age*3+k)
		var on: int=ArchbishopAbility.omens(u)
		if on>0:
			var full: bool=on>=ArchbishopAbility.OMEN_MAX;var pulse: float=.5+.5*sin(real_age*(8 if full else 4))
			if full:VfxArt.glow(self,u.position,95*ascl,Color("ff1a2a"),.25+.2*pulse)
			for k in range(on):
				var o: float=real_age*(1.2+.3*on)+k*TAU/on;var sp2: Vector2=u.position+Vector2(cos(o)*48,sin(o)*30)*ascl
				VfxArt.glow(self,sp2,(14+on*3)*ascl,Color("ff2a3a"),.45+.12*on+(.25*pulse if full else 0))
				var q:=PackedVector2Array()
				for j in range(10):q.append(sp2+Vector2.from_angle(real_age*2+k+j*TAU/10-PI/2)*(9 if j%2==0 else 4)*ascl*(1+.1*on))
				draw_colored_polygon(q,Color("0c0306"));q.append(q[0]);draw_polyline(q,Color("ff4a55",.9),1.5,VfxArt.aa)
	# 별의 잔향: golden stars circle 히유, more and brighter with more stacks.
	for u in ([] if battle.finished else battle.units):
		if u.data.type_id!=CharacterCatalog.HIYU or not u.alive or HiyuAbility.stacks(u)<=0:continue
		var hn: int=HiyuAbility.stacks(u);var hs: float=u.combat_scale();var shine: float=minf(1,.35+hn*.08)
		VfxArt.glow(self,u.position,(56+minf(44,hn*3))*hs,Color("ffc94a"),.4*shine)
		for k in range(mini(hn,14)):
			var o: float=real_age*(1.4+.1*(k%3))+k*TAU/mini(hn,14);var rr: float=(46+(k%2)*12)*hs
			var sp: Vector2=u.position+Vector2(cos(o)*rr,sin(o)*rr*.6)
			VfxArt.glow(self,sp,14*hs,Color("ffb52e"),.6*shine);VfxArt.star(self,sp,(8+minf(5,hn*.4))*hs,Color("fff4c2"),1.0,real_age*4+k)
	# 폭풍우: the map darkens and rain falls while any 폭풍의 정령's storm lasts.
	var storm: float=0
	for u in ([] if battle.finished else battle.units):
		if u.data.type_id==CharacterCatalog.STORM_SPIRIT and StormSpiritAbility.storming(u):
			var left: float=u.state_value("stormTime");storm=maxf(storm,minf(1,minf(left,(StormSpiritAbility.STORM_TIME-left)*2)))
	if storm>0:
		var side: float=ArenaMap.side
		draw_rect(Rect2(0,0,side,side),Color(.02,.03,.08,.3*storm))
		for i in range(90):
			var rx: float=fposmod(i*137.5+real_age*70,side);var ry: float=fposmod(i*91.7+real_age*(620+(i%5)*40),side)
			draw_line(Vector2(rx,ry),Vector2(rx-5,ry+16),Color(.75,.85,1,.32*storm),1.2)
	# 파수꾼의 보호: a golden ring of light round each guarded ally.
	for u in ([] if battle.finished else battle.units):
		if not u.alive or not HeavenGateAbility.warded(u):continue
		var wr: float=HeavenGateAbility.WARD_RADIUS*u.combat_scale();var left: float=u.state_value("wardUntil")-battle.clock.elapsed
		var wa: float=clampf(left/.6,0,1)*(.75+.15*sin(real_age*6))
		draw_circle(u.position,wr,Color("fff0b0",.08*wa));draw_arc(u.position,wr,0,TAU,48,Color("ffe08a",.8*wa),3,VfxArt.aa)
		draw_arc(u.position,wr-5,real_age*1.5,real_age*1.5+PI*.6,16,Color("ffffff",.6*wa),2,VfxArt.aa);draw_arc(u.position,wr-5,real_age*1.5+PI,real_age*1.5+PI*1.6,16,Color("ffffff",.6*wa),2,VfxArt.aa)
	# 응시: a faint golden glare from the 지켜보는자 to its target, and an eye watching over that target.
	for u in ([] if battle.finished else battle.units):
		if not u.alive or u.data.type_id!=CharacterCatalog.WATCHER_EYE:continue
		var gt=WatcherAbility.target_of(u)
		if gt==null:continue
		var gk: float=clampf(u.state_value("gazeClock")/WatcherAbility.TICK,0,1)
		draw_line(u.position,gt.position,Color("ffe6a0",.12+.1*gk),2+2*gk,VfxArt.aa)
		var ge: Vector2=gt.position+Vector2(0,-58*gt.combat_scale());var gw: float=15+sin(real_age*3)*1.5
		VfxArt.glow(self,ge,26+10*gk,Color("ffc34a"),.35+.35*gk)
		var lid:=PackedVector2Array()
		for i in range(17):
			var q: float=i/16.0*TAU;lid.append(ge+Vector2(cos(q)*gw,sin(q)*gw*.45))
		draw_colored_polygon(lid,Color("fff2c0",.9));draw_circle(ge,gw*.36,Color("ffc34a"));draw_circle(ge,gw*.17,Color("1a1020"))
		draw_polyline(lid,Color("9a6a1a",.9),1.5,VfxArt.aa)
	# 혹한의 숨결: the freezing mist puffs, drifting, slowing and fading out.
	for u in ([] if battle.finished else battle.units):
		if u.data.type_id!=CharacterCatalog.FROST_GHOST:continue
		var fm: Array=FrostGhostAbility.mist(u)
		for i in range(fm.size()):
			var mp: Dictionary=fm[i];var mq: float=clampf(float(mp.age)/maxf(.01,float(mp.life)),0,1)
			var mc: Vector2=Vector2(float(mp.x),float(mp.y));var mr: float=FrostGhostAbility.puff_radius(u,mp)
			var fade: float=minf(1,float(mp.age)*8)*(1-mq*mq)
			VfxArt.glow(self,mc,mr*1.5,Color("9fe4ff"),.32*fade)
			for k in range(3):
				var sw: float=real_age*1.6+i*2.1+k*TAU/3
				draw_circle(mc+Vector2.from_angle(sw)*mr*.35,mr*(.55+.1*k),Color("dff4ff",.2*fade))
			draw_circle(mc,mr*.4,Color("ffffff",.12*fade))
			for k in range(2):
				var gl: float=fposmod(real_age*.9+i*.37+k*.5,1.0)
				draw_circle(mc+Vector2.from_angle(i*1.7+k*3.1+real_age)*mr*.6,1.6+1.2*sin(gl*PI),Color("ffffff",.8*fade*sin(gl*PI)))
	# 해바라기 씨!: the seeds lying on the field, bobbing a little.
	for u in ([] if battle.finished else battle.units):
		if not u.alive or u.data.type_id!=CharacterCatalog.HAMSTER:continue
		var hs: Array=HamsterAbility.seeds(u)
		for i in range(hs.size()):
			var sp: Vector2=CharacterPersistence.vector(hs[i]);var bob: float=sin(real_age*3+i*1.3)*2
			draw_circle(sp+Vector2(0,9),13,Color(0,0,0,.2))
			VfxArt.glow(self,sp,28,Color("ffe08a"),.5+.2*sin(real_age*4+i))
			VfxArt.arc(self,sp,20+2*sin(real_age*4+i),0,TAU,24,Color("ffe08a",.55),2,VfxArt.aa)
			_seed(sp+Vector2(0,bob),1.8,.6+i*.7)
	# 몽환 (꿈결의 기사): a pastel dream zone; soft glows drift along its edge, motes float up inside and
	# allies within shimmer (light only).
	var dream_cols: Array=[Color("ffc8e8"),Color("d8c8ff"),Color("bff0e0"),Color("c8e4ff")]
	for u in ([] if battle.finished else battle.units):
		if u.state_value("dreamTime")<=0 or u.data.type_id!=CharacterCatalog.DREAM_KNIGHT:continue
		var dz: Vector2=u.character_specific_state.get("dreamAt",u.position);var dr: float=DreamKnightAbility.zone_radius(u)
		var dl: float=u.state_value("dreamTime");var dfade: float=clampf((DreamKnightAbility.ZONE_TIME-dl)*4,0,1)*clampf(dl*2,0,1)
		VfxArt.glow(self,dz,dr*1.1,Color("b89cff"),.42*dfade);VfxArt.glow(self,dz,dr*.7,Color("ff9ad6"),.22*dfade)
		for i in range(6):VfxArt.quad(self,VfxArt.SMOKE,dz+Vector2.from_angle(i*TAU/6+real_age*.15)*dr*.5,Vector2.ONE*dr*.55,real_age*.2+i,Color(dream_cols[i%4],.22*dfade))
		for i in range(54):
			var da: float=i*TAU/54+real_age*.25;var dc: Color=[Color("ff9ad6"),Color("b89cff"),Color("8fe8c8"),Color("8cc8ff")][i%4]
			VfxArt.glow(self,dz+Vector2.from_angle(da)*dr*(.97+.03*sin(real_age*2+i)),20+8*sin(real_age*3+i*1.7),dc,.9*dfade)
		for i in range(18):
			var dk: float=fposmod(real_age*.35+i*.173,1.0);var dp: Vector2=dz+Vector2.from_angle(i*2.399)*dr*.85*fposmod(i*.37,1.0)+Vector2(0,-50*dk)
			VfxArt.glow(self,dp,5+4*dk,dream_cols[i%4],sin(dk*PI)*.8*dfade)
			if i%3==0:VfxArt.quad(self,VfxArt.GLINT,dp,Vector2.ONE*(6+5*sin(real_age*4+i)),real_age+i,Color(dream_cols[(i+1)%4],sin(dk*PI)*.9*dfade))
		for v in battle.units:
			if v.alive and v.team==u.team and DreamKnightAbility.in_zone(v):VfxArt.glow(self,v.position,30*v.combat_scale(),dream_cols[v.battle_id%4],(.3+.12*sin(real_age*3+v.battle_id))*dfade)
	# 꿈의 구체화: green nightmare light gathering at the 악몽잡이's hand while it charges; an 악몽 포자
	# swelling on its host until it wakes (light and smoke only).
	for u in ([] if battle.finished else battle.units):
		var nc: Dictionary=u.character_specific_state.get("nmCharge",{}) if u.alive else {}
		if not nc.is_empty():
			var nk: float=clampf(float(nc.t)/maxf(.01,float(nc.time)),0,1);var nd:=Vector2.from_angle(float(nc.angle));var npp: Vector2=u.position+nd*34*u.combat_scale()
			var ns: float=u.combat_scale();var nb: float=.5+.5*sin(real_age*(6+14*nk))
			# A green murk wells up around the 악몽잡이 as the power gathers.
			VfxArt.glow(self,u.position,(60+50*nk)*ns,Color("2fa85a"),.35+.3*nk)
			for i in range(3):VfxArt.quad(self,VfxArt.SMOKE,u.position+Vector2.from_angle(real_age*.7+i*2.1)*26*ns,Vector2.ONE*(40+30*nk)*ns,real_age*.5+i,Color("12361f",.35+.2*nk))
			VfxArt.glow(self,npp,(26+60*nk)*ns,Color("3fd07a"),.55+.35*nk*nb);VfxArt.glow(self,npp,(10+24*nk)*ns,Color("e6fff0"),.6+.4*nk)
			for i in range(18):
				var fa: float=fposmod(real_age*(1.2+nk)+i*.055,1.0)
				VfxArt.glow(self,npp+Vector2.from_angle(i*2.399+real_age*2)*(120+40*nk)*(1-fa)*ns,(4+5*fa)*ns,Color("9affc0") if i%3 else Color("e6fff0"),fa)
			VfxArt.quad(self,VfxArt.FLARE,npp+nd*260,Vector2(280,10+16*nk),float(nc.angle),Color("3fd07a",.25+.45*nk))
			VfxArt.quad(self,VfxArt.FLARE,npp+nd*260,Vector2(280,3+5*nk),float(nc.angle),Color("e6fff0",.2+.5*nk))
		if u.state_value("sporeTime")>0:
			# The spore grows: its glow swells from a speck to a big pod and beats faster until it wakes.
			var sg: float=1-u.state_value("sporeTime")/NightmareCatcherAbility.SPORE_TIME;var ss: float=u.combat_scale();var spp: Vector2=u.position+Vector2(0,-6)*ss
			var sb: float=.5+.5*sin(real_age*(4+16*sg));var sz: float=(1+.12*sb*sg)*ss
			VfxArt.glow(self,spp,(16+56*sg)*sz,Color("2fa85a"),.4+.3*sb)
			VfxArt.quad(self,VfxArt.SMOKE,spp,Vector2.ONE*(10+40*sg)*sz,real_age*.8,Color("1f4a2a",.55+.2*sg))
			# (the pod over the unit itself: _spore_pod)
	# 부패: a rotting unit glows sickly green under a slow violet murk (light and smoke only).
	for u in ([] if battle.finished else battle.units):
		if not u.alive or not CorruptMageAbility.rotting(u):continue
		var rs: float=u.combat_scale();var rp: Vector2=u.position;var rb: float=.5+.5*sin(real_age*5+u.battle_id)
		VfxArt.glow(self,rp,46*rs,Color("7fbf2a"),.28+.12*rb)
		for k in range(3):
			var rf: float=fposmod(real_age*.6+k/3.0,1.0)
			VfxArt.quad(self,VfxArt.SMOKE,rp+Vector2(sin(k*2.1+real_age)*12,-10-40*rf)*rs,Vector2.ONE*(16+12*rf)*rs,real_age+k,Color("5a3a7a",.45*(1-rf)))
			VfxArt.glow(self,rp+Vector2(cos(k*2.6+real_age*1.3)*18,-20-30*rf)*rs,5*rs,Color("c8f07a"),.8*(1-rf))
	# 붉은 여명: red power gathering at the 재의 주술사's staff while it charges.
	for u in ([] if battle.finished else battle.units):
		var ac: Dictionary=u.character_specific_state.get("ashCharge",{}) if u.alive else {}
		if ac.is_empty():continue
		var ak: float=clampf(float(ac.t)/maxf(.01,float(ac.time)),0,1);var ap: Vector2=u.position+Vector2.from_angle(float(ac.angle))*34*u.combat_scale()
		# Faster attacks, a wider beam: the gathering light grows with it.
		var aw: float=AshShamanAbility.beam_width(u)/AshShamanAbility.BEAM_WIDTH
		var asq: float=sqrt(aw);var adir:=Vector2.from_angle(float(ac.angle))
		VfxArt.glow(self,ap,(26+40*ak)*asq,Color("ff3a2a"),.6+.4*ak)
		VfxArt.glow(self,ap,(8+14*ak)*asq,Color("fff0e0"),.6+.4*ak)
		VfxArt.star(self,ap,(14+22*ak)*asq,Color("ffc09a"),.3+.6*ak,real_age*1.5)
		# Sparks of light drawn in to the staff.
		for i in range(12):
			var fa: float=fposmod(real_age*1.4+i*.083,1.0);var d: Vector2=Vector2.from_angle(i*2.399+real_age)*(80*asq)*(1-fa)
			VfxArt.glow(self,ap+d,4+5*fa,Color("ffb06a"),fa)
		# The line it will fire along: a faint streak of light, brighter as the shot nears.
		VfxArt.quad(self,VfxArt.FLARE,ap+adir*450,Vector2(470,(10+14*ak)*asq),float(ac.angle),Color("ff3a2a",.25+.4*ak))
	# 신앙 부름: dark-red energy gathering at the field's middle.
	for team in battle.synergy_tiers:
		if SynergyCatalog.gathering(battle,int(team)):_apostle_gather(1-float(battle.synergy_counts["apostle_gather_%d"%int(team)])/SynergyCatalog.APOSTLE_GATHER)
	for hole in ([] if battle.finished else battle.black_holes):
		_singularity(hole.point,SynergyCatalog.hole_radius(int(hole.record.kills)),hole_flare(hole))
	# 거센 바람: while 폭풍의 기사 stands, wind streams across the whole field.
	if not battle.finished and battle.units.any(func(v):return v.alive and v.data.type_id==CharacterCatalog.STORM_KNIGHT):_gale()
	# 끝없는 심연: the vortex that follows 태초의 고래.
	for u in ([] if battle.finished else battle.units):
		if u.alive and u.data.type_id==CharacterCatalog.PRIMAL_WHALE:_abyss(u)
	if not battle.finished:EnemyStrategyView.draw_ground(self,battle,real_age);item_fx.draw_ground(self);hunter_fx.draw_ground(self,real_age);CardFieldView.draw_walls(self,battle,real_age)
	if not battle.finished and not battle.trials.is_empty():trial_fx.draw_ground(self)
	for u in battle.units:
		if u.alive:AttackVisuals.frog_action(self,u)
	for attack in battle.melee_strikes:
		var owner: BattleUnit=battle.find_unit(attack.source_battle_id)
		if owner!=null and PhysicalAttackSystem.live(battle,attack):
			if attack.metadata.get("ultimate",false) and not attack.metadata.has("grapple"):_ult_melee(owner,attack)
			AttackVisuals.melee(self,owner,attack)
	for p in ([] if battle.finished else battle.projectiles):
		if p.live and not p.hidden_launch and p.metadata.get("ultimate",false):_ult_projectile(p)
		if p.live and not p.hidden_launch:
			AttackVisuals.projectile(self,p,projectile_trails.get(p.projectile_id,[]),battle.clock.elapsed,parent_transform,projectile_origins.get(p.projectile_id,p.previous_position))
			if TrialEffects.on(battle,&"fog"):trial_fx.veil(self,p,projectile_origins.get(p.projectile_id,p.previous_position))
	for wave in ([] if battle.finished else battle.combat_waves):
		var t: float=clampf(wave.age/maxf(.001,wave.duration),0,1)
		VfxArt.pressure(self,wave.origin,0,wave.radius*(.2+t*.8),Color("a7eaff"),(1-t)*.3)
	var bodies: Array=[]
	for u in battle.units:
		if AttackVisuals.body_visible(u):
			visual_positions[u.battle_id]=u.position
			var difference: Vector2=Vector2(freeze_positions.get(u.battle_id,u.position))-u.position if impact_remaining>0 else Vector2.ZERO
			var body: Transform2D=parent_transform*Transform2D(0,difference)
			# 지진: a fallen unit tips over while it is down.
			var down: float=u.state_value("quakeTime") if u.alive else 0.0
			if down>0:body=body*Transform2D(0,u.position)*Transform2D(.45*sin(clampf(down/TrialCatalog.QUAKE_FALL,0,1)*PI)*(1 if u.battle_id%2==0 else -1),Vector2.ZERO)*Transform2D(0,-u.position)
			bodies.append([u,body])
	# Every unit's ground marks first (one batch), then the units.
	for row in bodies:CharacterPainter.draw_ground_marks(self,row[0],row[1])
	for row in bodies:
		draw_set_transform_matrix(row[1]);_unit(row[0],row[1]);draw_set_transform_matrix(parent_transform)
	# 강림 (찬 솔): drawn while it is in the air.
	if not battle.finished:ChansolFx.draw(self,battle,parent_transform)
	# 파고들기 · 광합성 (무): the running mound and the column of sunlight.
	if not battle.finished:RadishFx.draw(self,battle,parent_transform)
	# 수리 깃 · 월광 폭풍 (파우더): the feathers on the ground, the rise, the moonlight.
	if not battle.finished:PowderFx.draw(self,battle,parent_transform)
	for u in ([] if battle.finished else battle.units):
		if u.data.type_id==27 and u.state_value("trainFx")>0 and u.ultimate.cast.has("track"):_draw_train(u)
		if u.alive and u.character_specific_state.has("snowball"):_draw_snowball(u)
	if not battle.finished and not battle.trials.is_empty():trial_fx.draw_over(self)
	# 검의 왕: a golden aura and blades above it; while it waits, a ring counts down its wait.
	if not battle.finished:
		for u in battle.units:
			if u.alive and u.has_meta("sword_king"):
				var kr: float=28*u.combat_scale()
				VfxArt.glow(self,u.position,kr*2.2,Color("ffd36b"),.28+.06*sin(real_age*4))
				for i in range(5):
					var ka: float=-PI*.5+(i-2)*.32;var tip: Vector2=u.position+Vector2(0,-kr-14)+Vector2.from_angle(ka)*10
					draw_line(tip,tip+Vector2.from_angle(ka)*10,Color("ffe6a0"),2.5,true)
				if u.synergy_hold_until>0:
					var left: float=clampf((u.synergy_hold_until-battle.clock.elapsed)/float(SynergyCatalog.DEFS[SynergyCatalog.GLADIATOR].king_hold[int(u.get_meta("sword_king",1))-1]),0,1)
					VfxArt.arc(self,u.position,kr+10,-PI*.5,-PI*.5+TAU*left,48,Color("ffd36b",.9),4,true);VfxArt.arc(self,u.position,kr+10,0,TAU,48,Color("ffd36b",.2),4,true)
	if not battle.finished:_draw_krampus();_draw_ski();_draw_parasite_bleed();_draw_artillery();_draw_watch_towers()
	# 시너지 on a unit: motes in each active synergy's colour circle its feet (one per step), a ground
	# glow from step 2 and rising sparks at step 3.
	if not battle.finished:
		for u in battle.units:
			if u.alive and not u.synergies.is_empty():_synergy_aura(u)
	# 왕실 전사: red fury in phase 2, a gold ring while blessed; its guards wear a red band.
	for u in battle.units:
		if not u.alive:continue
		var r: float=25*u.combat_scale()
		if u.data.type_id==CharacterCatalog.ROYAL_WARRIOR:
			if u.state_value("royalPhase")>=2:VfxArt.glow(self,u.position,r*2.2,Color("ff2a1a"),.32+.1*sin(real_age*7))
			if u.state_value("royalBlessing")>0:VfxArt.arc(self,u.position,r+9+2*sin(real_age*5),0,TAU,40,Color("ffd36b",.8),3,true)
		elif u.character_specific_state.has("royalGuardOf"):
			VfxArt.arc(self,u.position,r+5,0,TAU,32,Color("ff5a4a",.75),2.5,true)
			var left: float=clampf((u.state_value("royalAbsorbAt")-battle.clock.elapsed)/20.0,0,1)
			VfxArt.arc(self,u.position,r+9,-PI/2,-PI/2+TAU*left,32,Color("ffb0a0",.8),2,true)
	particles.draw(self)
	_draw_orbs()
	if not battle.finished:item_fx.draw_over(self)
	for e in effects:
		if e.kind=="ultimate":
			var caster: BattleUnit=battle.find_actor(String(e.get("actor","")))
			if caster!=null:AbilityMotifs.draw(self,caster,e.point,real_age,float(e.age)/float(e.life))
		var t: float=float(e.age)/float(e.life);var c: Color=Color(e.color,1-t);var radius: float=float(e.radius)*(.25+t)
		if e.kind=="death":
			VfxArt.effect(self,e)
			if not e.get("leaps",false):UnitIcon.draw(self,Rect2(e.point-Vector2(26,26)*float(e.get("scale",1))+Vector2(0,t*12),Vector2(52,52)*float(e.get("scale",1))),int(e.get("type",0)),1-t)
			for i in range(5):draw_line(e.point+Vector2(-25,-20+i*10),e.point+Vector2(25+t*30,-20+i*10),Color(e.color,.5*(1-t)),2)
		elif e.kind=="hero_shock":
			for k in range(0 if use_shader_fx else 3):
				var tk: float=clampf((t-k*.13)/(1-k*.13),0,1);var r: float=e.radius*(1-pow(1-tk,3))*(1-k*.18)
				if tk>0 and tk<1:VfxArt.arc(self,e.point,r,0,TAU,64,Color(Color(e.color).lightened(.3*k),(1-tk)*.9),12*(1-tk)+1.5,true)
			VfxArt.glow(self,e.point,e.radius*.55,e.color,.65*pow(1-t,2))
			draw_circle(e.point,e.radius*.18*(1-t),Color(1,1,1,.8*(1-t)))
			for i in range(10):
				var v:=Vector2.from_angle(i*TAU/10+.3);var reach: float=e.radius*.42*minf(1,t*5)
				draw_line(e.point+v*18,e.point+v*reach+v.orthogonal()*sin(i*2.3)*10,Color("4a3b2e",.75*(1-t)),3*(1-t)+1,VfxArt.aa)
		elif e.kind=="plague_fog":
			# Dark, eerie fog rolls out from the staff and swallows the map within 0.6 s, then churns.
			var age: float=float(e.age);var spread: float=1-pow(1-clampf(age/.6,0,1),3)
			var fade: float=clampf((1-t)/.12,0,1);var reach: float=e.radius*spread
			draw_circle(e.point,reach,Color(.13,.08,.2,.42*fade))
			for i in range(28):
				# The rolling front: fog banks along the edge of the spreading circle.
				var a: float=i*TAU/28+age*.4;var q: Vector2=e.point+Vector2.from_angle(a)*reach*(.92+.06*sin(age*3+i))
				VfxArt.glow(self,q,70+20*sin(age*2+i),Color("4a3070") if i%2==0 else Color("5f7a45"),.5*fade*(1-spread*.5))
			for i in range(18):
				var seed_x: float=fmod(i*137.5,map_side);var seed_y: float=fmod(i*283.1+90,map_side)
				var q: Vector2=Vector2(seed_x+sin(age*.5+i)*70,seed_y+cos(age*.4+i*1.7)*60)
				if q.distance_to(e.point)>reach:continue
				VfxArt.glow(self,q,110+40*sin(age*1.3+i),Color("6a4a8f") if i%3!=0 else Color("6f9a52"),.38*fade)
			for i in range(40):
				# Floating spores drifting upward through the fog.
				var q: Vector2=Vector2(fmod(i*97.3+age*12,map_side),fposmod(i*211.7-age*(18+i%5*4),map_side))
				if q.distance_to(e.point)>reach:continue
				draw_circle(q,1.8+i%3,Color("c9a6ff",.55*fade) if i%2==0 else Color("b6e08a",.45*fade))
		elif e.kind=="plague_slam":
			# The staff strikes: a dark rune ring and cracks.
			var rr: float=e.radius*(1-pow(1-t,3))
			VfxArt.arc(self,e.point,rr,0,TAU,48,Color(e.color,.9*(1-t)),5*(1-t)+1.5,VfxArt.aa)
			VfxArt.arc(self,e.point,rr*.62,0,TAU,40,Color("5f7a45",.7*(1-t)),3,VfxArt.aa)
			for i in range(8):
				var d:=Vector2.from_angle(i*TAU/8+.2);draw_line(e.point+d*rr*.2,e.point+d*rr*(.75+.15*sin(i*2.3)),Color("2a1a3d",.8*(1-t)),3,VfxArt.aa)
		elif e.kind=="ice_spikes":
			# Ice spikes burst up in a ring and sink back.
			var grow: float=sin(clampf(t*1.6,0,1)*PI*.5)*(1-clampf((t-.6)/.4,0,1))
			for i in range(int(e.get("count",10))):
				var a: float=i*TAU/float(e.get("count",10))+float(e.angle)
				var base: Vector2=e.point+Vector2.from_angle(a)*e.radius*(.45+.5*fmod(i*.618,1.0))
				var h: float=(18+14*fmod(i*.37,1.0))*grow;var w:=Vector2(6,0)
				if h<.5:continue
				draw_primitive(PackedVector2Array([base-w,base+w,base+Vector2(0,-h)]),PackedColorArray([Color("cfeeff",.9)]),PackedVector2Array())
				draw_line(base,base+Vector2(0,-h),Color("ffffff",.8),1.2,VfxArt.aa)
		elif e.kind=="flame_arc":
			# A burning crescent swept in front of the swordsman.
			var a0: float=float(e.angle);var sweep: float=-1.1+2.2*clampf(t*1.6,0,1)
			VfxArt.arc(self,e.point,e.radius*.8,a0-1.1,a0+sweep,24,Color(e.color,(1-t)),14*(1-t)+2,VfxArt.aa)
			VfxArt.arc(self,e.point,e.radius*.8,a0-.6,a0+sweep,18,Color("fff1c4",(1-t)*.9),5*(1-t)+1,VfxArt.aa)
		elif e.kind=="flame_windup":
			# The blade held back and burning brighter.
			var a: float=float(e.angle)+PI*.75;var tip: Vector2=e.point+Vector2.from_angle(a)*e.radius
			VfxArt.glow(self,tip,20+26*t,Color("ff8a3d"),.4+.4*t)
			draw_line(e.point+Vector2.from_angle(a)*12,tip,Color("ffe9c8"),3+2*t,VfxArt.aa)
			for k in range(4):
				var q: Vector2=e.point+Vector2.from_angle(a)*e.radius*(.3+.2*k)+Vector2(0,-6-10*fmod(float(e.age)*3+k*.25,1.0))
				draw_circle(q,3+2*t,Color("ffb347",.7))
		elif e.kind=="blade_whirl":
			# Two fast turns of the sword: a burning crescent sweeps round with a fading trail, the
			# blade itself drawn along the leading edge, and the full circle lingers as it fades.
			var head: float=float(e.angle)+(1-pow(1-t,2))*TAU*2
			var r: float=e.radius*(.9+.12*t);var fade: float=1-pow(t,2.5)
			if t>.35:VfxArt.arc(self,e.point,r,0,TAU,72,Color(e.color,.35*fade),10*fade+2,VfxArt.aa)
			for k in range(14):
				var a1: float=head-k*.2;var w: float=(22-k*1.3)*fade+2
				VfxArt.arc(self,e.point,r,a1-.22,a1,6,Color(e.color,(1-k/14.0)*fade),w,VfxArt.aa)
			VfxArt.arc(self,e.point,r,head-1.1,head,16,Color("fff4d0",fade),6*fade+1,VfxArt.aa)
			VfxArt.arc(self,e.point,r*.64,head-1.6,head,18,Color("ffcf6e",.55*fade),4,VfxArt.aa)
			var dir:=Vector2.from_angle(head)
			draw_line(e.point+dir*14,e.point+dir*r*.95,Color("fff1e0",fade),5,VfxArt.aa)
			draw_line(e.point+dir*14,e.point+dir*r*.95,Color("ff9a4a",.8*fade),2,VfxArt.aa)
			VfxArt.glow(self,e.point+dir*r,26,Color("ffb347"),.7*fade)
		elif e.kind=="flame_gather":
			# Flames spiral in while the swordsman gathers power.
			for i in range(6):
				var a: float=float(e.age)*6+i*TAU/6;var rr: float=e.radius*(1-t)
				VfxArt.arc(self,e.point,rr,a,a+.9,10,Color(e.color,.5+.5*t),3+4*t,VfxArt.aa)
			VfxArt.glow(self,e.point,40+60*t,Color("ff8a3d"),.3+.4*t)
		elif e.kind=="flame_ring":
			# The circular cut: a full ring of fire racing outward with a bright edge.
			var rr: float=e.radius*(1-pow(1-clampf(t*1.5,0,1),3))
			VfxArt.arc(self,e.point,rr,0,TAU,64,Color(e.color,(1-t)),22*(1-t)+2,VfxArt.aa)
			VfxArt.arc(self,e.point,rr,0,TAU,64,Color("fff1c4",(1-t)*.9),6*(1-t)+1,VfxArt.aa)
			for i in range(16):
				var a: float=i*TAU/16+float(e.age)*2;var q: Vector2=e.point+Vector2.from_angle(a)*rr
				VfxArt.glow(self,q,18*(1-t)+4,Color("ff9a4a"),.6*(1-t))
		elif e.kind=="snow_gather":
			# A blizzard spirals in toward the snowman while a snowball packs itself in front of it.
			var spin: float=float(e.age)*7
			for i in range(26):
				var a: float=spin*(1+fmod(i*.37,.6))+i*TAU/26;var rr: float=e.radius*(1.25-t)*(.55+.45*fmod(i*.618,1.0))
				var q: Vector2=e.point+Vector2.from_angle(a)*rr
				draw_line(q,q+Vector2.from_angle(a+1.9)*(6+10*t),Color("ffffff",.35+.5*t),2,VfxArt.aa);draw_circle(q,2+1.5*t,Color("ffffff",.6+.4*t))
			VfxArt.arc(self,e.point,e.radius*(1-t*.55),spin*.3,spin*.3+TAU*.8,48,Color(e.color,.25+.5*t),2+4*t,VfxArt.aa)
			VfxArt.glow(self,e.point,40+60*t,Color("dff4ff"),.25+.45*t)
			var front: Vector2=e.point+Vector2.from_angle(float(e.angle))*54;var br: float=8+26*t
			draw_circle(front+Vector2(0,br*.5),br,Color(0,0,0,.15));draw_circle(front,br,Color("f4fbff"));VfxArt.arc(self,front,br,0,TAU,24,Color("9fc3dc"),2,VfxArt.aa)
			draw_circle(front+Vector2(-br*.3,-br*.3),br*.45,Color("ffffff"))
		elif e.kind=="sol_bloom":
			# 강림 · 화염구: a soft bloom of fire light that opens out and fades (glow only).
			var bo: float=1-pow(1-clampf(t*2.2,0,1),3);var bf: float=pow(1-t,1.6)
			VfxArt.glow(self,e.point,e.radius*(.7+.9*bo),Color("ff6a2a"),.6*bf,.7)
			VfxArt.glow(self,e.point,e.radius*(.45+.6*bo),Color("ffb347"),.75*bf,.7)
			VfxArt.glow(self,e.point,e.radius*(.2+.3*bo),Color("fff0c8"),.9*bf,.7)
		elif e.kind=="sol_wave":
			# 강림: a wave of fire light rolling out over the ground (soft glows along the front, no line).
			var wo: float=1-pow(1-t,2.4);var wr: float=e.radius*(.12+.88*wo);var wf: float=pow(1-t,1.5)
			VfxArt.glow(self,e.point,wr*1.1,Color(e.color),.3*wf,.55)
			var n: int=110
			for i in range(n):
				var a: float=i*TAU/n+float(e.spin_at);var q: Vector2=e.point+Vector2(cos(a),sin(a)*.55)*wr
				VfxArt.glow(self,q,(54-20*t)*(1+.15*sin(i*.37)),Color(e.color),.5*wf,.6)
				VfxArt.glow(self,q,(24-9*t),Color("fff0c8"),.5*wf*(1-t),.6)
		elif e.kind=="sol_pillar":
			# 강림: a pillar of fire shoots up from the landing spot, flickers, then burns out from the top.
			var rise: float=1-pow(1-clampf(t*5,0,1),3);var h: float=e.radius*2.6*rise;var pf: float=clampf((1-t)*2.2,0,1);var top: float=clampf(1-(t-.45)*1.8,0,1)
			var w: float=e.radius*.5;var now: float=float(e.age)
			VfxArt.glow(self,e.point,e.radius*.9,Color("ff5a1a"),.55*pf,.5)
			for i in range(30):
				var k: float=float(i)/29.0
				if k>top:break
				var fl: float=1+.18*sin(now*34+i*1.9);var sway: float=sin(now*11+i*.8)*w*.18*k
				var q: Vector2=e.point+Vector2(sway,-h*k)
				VfxArt.glow(self,q,w*(1.25-.6*k)*fl,Color("ff4a14"),.55*pf,1.2)
				VfxArt.glow(self,q,w*(.8-.4*k)*fl,Color("ffa23a"),.7*pf,1.2)
				VfxArt.glow(self,q,w*(.38-.18*k)*fl,Color("fff0c8"),.85*pf*(1-k*.5),1.2)
			# Tongues of flame licking up the sides.
			for i in range(10):
				var ph: float=fmod(now*1.8+i*.173,1.0);var side: float=(1 if i%2==0 else -1)*w*(.5+.3*sin(i*2.3))
				var q: Vector2=e.point+Vector2(side*(1-ph*.6),-h*top*ph)
				VfxArt.glow(self,q,w*.32*(1-ph),Color("ffb347"),.8*pf*(1-ph))
		elif e.kind=="sol_claw":
			# 할퀴기: three claw marks raked across the target; drawn in fast, white-hot, then they cool and fade.
			var d: Vector2=Vector2.from_angle(float(e.angle)+PI*.5+.5);var nrm: Vector2=Vector2(-d.y,d.x);var L: float=e.radius
			var draw_in: float=clampf(t/.18,0,1);var cool: float=clampf((t-.1)/.9,0,1);var cf: float=1-pow(cool,1.6)
			VfxArt.glow(self,e.point,L*.9,Color("ff6a2a"),.35*cf)
			for k in [-1,0,1]:
				var mid: Vector2=e.point+nrm*k*L*.3+d*k*L*.08;var len: float=L*(1-abs(k)*.15)
				var a0: Vector2=mid-d*len*.5;var a1: Vector2=a0+d*len*draw_in
				var hot: Color=Color("fff0c8").lerp(Color("ff7a2a"),cool);var rim: Color=Color("ff5a1a").lerp(Color("7a1a0a"),cool)
				_claw_mark(a0,a1,nrm,L*.13,rim,.85*cf);_claw_mark(a0,a1,nrm,L*.055,hot,cf)
		elif e.kind=="fireball":
			# Billowing lobes of fire that swell fast, then cool to dark smoke as they rise.
			var grow: float=1-pow(1-clampf(t*2.4,0,1),3);var r: float=e.radius*grow;var lift: float=-e.radius*.55*t*t
			var heat: float=clampf(1-t*1.4,0,1);var fade: float=clampf((1-t)*2.2,0,1)
			for i in range(14):
				var a: float=float(e.angle)+i*2.399;var d: float=r*(.3+.28*fmod(i*.618,1.0))
				var q: Vector2=e.point+Vector2.from_angle(a)*d+Vector2(0,lift*(.6+.4*fmod(i*.37,1.0)))
				var lobe: float=r*(.34+.1*sin(i*2.7))*(1-t*.35)
				var smoke: float=clampf(t*1.5-.25,0,1);var col: Color=(Color("8fd86a") if e.get("gas",false) else Color("ff6a1f")).lerp(Color("5a3a78") if e.get("gas",false) else Color("4a3e38"),smoke)
				draw_circle(q,lobe,Color(col,(.85-.4*smoke)*fade))
				if heat>0:draw_circle(q+Vector2(0,-lobe*.15),lobe*.55,Color(Color("ffd36b"),.8*heat))
			if heat>0:
				draw_circle(e.point+Vector2(0,lift*.4),r*.42*heat,Color("fff4d6",.95*heat))
				VfxArt.glow(self,e.point,e.radius*1.2,Color("ff8a3d"),.7*heat)
		elif e.kind=="scorch":
			# A blackened crater with glowing embers that cool and fade.
			var fade: float=clampf((1-t)*3,0,1);var cool: float=clampf(1-t*2.5,0,1)
			for i in range(9):
				var a: float=float(e.angle)+i*TAU/9;var q: Vector2=e.point+Vector2.from_angle(a)*e.radius*(.35+.25*fmod(i*.618,1.0))
				draw_circle(q,e.radius*(.3+.12*fmod(i*.37,1.0)),Color(e.color,.35*fade))
			draw_circle(e.point,e.radius*.55,Color(e.color,.45*fade))
			for i in range(7):
				var q: Vector2=e.point+Vector2.from_angle(float(e.angle)*2+i*2.1)*e.radius*(.2+.5*fmod(i*.53,1.0))
				draw_circle(q,2.2,Color(Color("ff9a4a"),.9*cool*(.5+.5*sin(real_age*9+i))))
		elif e.kind=="drug_gas":
			# A violet-green cloud that drifts and thins out.
			var fade: float=clampf((1-t)*2,0,1)
			for i in range(12):
				var a: float=i*2.399+float(e.age)*.3;var q: Vector2=e.point+Vector2.from_angle(a)*e.radius*(.25+.5*fmod(i*.618,1.0))+Vector2(0,-t*20)
				VfxArt.glow(self,q,e.radius*.4,Color("9f6bd6") if i%2 else Color("8fd86a"),.35*fade)
		elif e.kind=="monster_crater":
			# Cracks running out from the landing spot, fading.
			var f: float=1-t;var grow: float=minf(1,t*5)
			VfxArt.glow(self,e.point,e.radius*.9,Color("5a3a20"),.35*f)
			for i in range(9):
				var a: float=i*TAU/9+fposmod(e.point.x*.013,1.0);var len: float=e.radius*(.6+.4*fposmod(i*.37,1.0))*grow
				var mid: Vector2=e.point+Vector2.from_angle(a)*len*.5+Vector2.from_angle(a+PI*.5)*8*sin(i*1.7)
				draw_polyline(PackedVector2Array([e.point,mid,e.point+Vector2.from_angle(a)*len]),Color("2a1a10",.8*f),4*f+1,VfxArt.aa)
			VfxArt.arc(self,e.point,e.radius*grow,0,TAU,48,Color("e0a060",.6*f),4*f+1,VfxArt.aa)
		elif e.kind=="hamster_drop":
			# A seed lands with a little bounce and a ring.
			var hop: float=(1-t)*(1-t)*40;_seed(e.point+Vector2(0,-hop),1.8,t*8)
			VfxArt.arc(self,e.point,e.radius*(.4+t),0,TAU,24,Color("ffe08a",.7*(1-t)),2,VfxArt.aa)
		elif e.kind=="hamster_share":
			var to: Vector2=e.get("to",e.point);var f: float=1-t
			draw_line(e.point,to,Color("8ff0b0",.5*f),5*f+1,VfxArt.aa);draw_line(e.point,to,Color("e8fff0",.9*f),1.5,VfxArt.aa)
			VfxArt.glow(self,e.point.lerp(to,minf(1,t*2)),14,Color("8ff0b0"),.8*f)
		elif e.kind=="hamster_pull":
			var to: Vector2=e.get("to",e.point);var k: float=ease(t,2.2)
			var at: Vector2=e.point.lerp(to,k)+(to-e.point).orthogonal()*.25*sin(k*PI)
			draw_line(at,at-(to-e.point).normalized()*30*(1-t),Color("ffe08a",.6*(1-t)),4,VfxArt.aa)
			_seed(at,1.8*(1-.5*t),t*14)
		elif e.kind=="goblin_trail":
			# 슬쩍하기: a green-gold streak along the dash with gold glints, fading.
			var to: Vector2=e.get("to",e.point);var f: float=1-t;var head: Vector2=e.point.lerp(to,minf(1,t*3.5))
			draw_line(e.point,head,Color("6a8a2a",.3*f),e.radius*1.8*f+2,VfxArt.aa);draw_line(e.point,head,Color("c8e86a",.55*f),e.radius*f+2,VfxArt.aa)
			draw_line(e.point,head,Color("fff4c0",.95*f),3*f+1,VfxArt.aa);VfxArt.glow(self,head,26*f+6,Color("ffd24a"),.8*f)
			for k in range(6):
				var q: Vector2=e.point.lerp(head,(k+.5)/6.0)+Vector2(0,-14*sin(k*1.9+t*9))*f
				_coin(q,4+2*f,f)
		elif e.kind=="goblin_coins":
			# Gold coins bursting up and falling, spinning; "+N G" rises over them.
			var f: float=1-t;var seed: float=float(e.get("seed",0))
			for k in range(7):
				var a: float=-PI*.5+(fposmod(seed+k*.83,1.0)-.5)*2.0;var v: float=e.radius*(2.2+fposmod(k*.37+seed,1.0)*1.6)
				var q: Vector2=e.point+Vector2(cos(a)*v*t*1.2,sin(a)*v*t*1.6+260*t*t)
				_coin(q,6.5,minf(1,f*2))
			var gold: int=int(e.get("gold",0))
			if gold>0:
				var font: Font=ThemeDB.fallback_font;var at: Vector2=e.point+Vector2(-40,-44-40*t)
				draw_string_outline(font,at,"+%d G"%gold,HORIZONTAL_ALIGNMENT_CENTER,80,19,5,Color(.1,.06,0,.85*f))
				draw_string(font,at,"+%d G"%gold,HORIZONTAL_ALIGNMENT_CENTER,80,19,Color("ffd24a",f))
		elif e.kind=="goblin_loot":
			# 강탈: the stolen item in a badge of its grade colour pops out of the victim, then rides
			# over the goblin's head with its name, and fades.
			var owner: BattleUnit=battle.find_unit(int(e.get("actor",-1))) if is_instance_valid(battle) else null
			var goal: Vector2=(owner.position if owner!=null else e.point)+Vector2(0,-70)
			var fly: float=clampf((float(e.age)-.15)/.55,0,1);var pop: float=minf(1,float(e.age)/.15)
			var at: Vector2=(e.point+Vector2(0,-50)).lerp(goal,ease(fly,-1.8))+Vector2(0,-40*sin(fly*PI))
			var fade: float=clampf((1-t)*4,0,1);var r: float=e.radius*(.6+.4*pop)*(1+.25*sin(minf(1,float(e.age)/.3)*PI))
			VfxArt.glow(self,at,r*2.2,e.color,.7*fade)
			for i in range(8):
				var sa: float=i*TAU/8+real_age*1.5;draw_line(at+Vector2.from_angle(sa)*r*1.15,at+Vector2.from_angle(sa)*r*(1.5+.2*sin(real_age*6+i)),Color("ffe9a0",.6*fade),2,VfxArt.aa)
			draw_circle(at,r+3,Color("11161c",.9*fade));draw_circle(at,r,Color(Color("1c2230").lerp(e.color,.25),fade))
			VfxArt.arc(self,at,r,0,TAU,40,Color(e.color,fade),3,VfxArt.aa)
			ArenaIcon.draw(self,at,String(e.get("item","")),r*1.3,Color(1,1,1,fade))
			var name: String=String(e.get("name",""))
			if not name.is_empty() and fly>.5:
				var font: Font=ThemeDB.fallback_font;var nat: Vector2=at+Vector2(-80,r+20)
				draw_string_outline(font,nat,name,HORIZONTAL_ALIGNMENT_CENTER,160,16,5,Color(0,0,0,.85*fade))
				draw_string(font,nat,name,HORIZONTAL_ALIGNMENT_CENTER,160,16,Color(e.color.lightened(.35),fade))
		elif e.kind=="ash_beam":
			# 붉은 여명, light only: a soft red glow along the line, a flickering body of overlapping light
			# streaks with a white-hot core, motes of light racing down it and glints; it flares in, then thins.
			var to: Vector2=e.get("to",e.point);var bl: float=e.point.distance_to(to);var ba: float=(to-e.point).angle()
			var nv: Vector2=Vector2.from_angle(ba).orthogonal();var sd: float=float(e.spin_at)
			var f: float=pow(1-t,.9);var w: float=e.radius*(1.1+.5*minf(1,t*10))*(.35+.65*f)
			VfxArt.quad(self,VfxArt.GLOW,e.point.lerp(to,.5),Vector2(bl*.62,w*1.8+34),ba,Color("ff2a1a",.65*f))
			for k in range(10):
				var bp: Vector2=e.point.lerp(to,(k+.5)/10.0);var fl: float=.8+.2*sin(real_age*40+k*1.7+sd)
				VfxArt.quad(self,VfxArt.FLARE,bp,Vector2(bl*.14,w*2.6*fl+14),ba,Color("ff3a22",f))
				VfxArt.quad(self,VfxArt.FLARE,bp,Vector2(bl*.14,w*1.6*fl+8),ba,Color("ff7a4a",f))
				VfxArt.quad(self,VfxArt.FLARE,bp,Vector2(bl*.14,w*.8*fl+5),ba,Color("fff0d8",f))
			for k in range(24):
				var mp: Vector2=e.point.lerp(to,fposmod(k*.618+sd+t*2.2,1.0))+nv*sin(k*12.9+sd)*w*.45
				VfxArt.glow(self,mp,4+w*.18,Color("ffb07a"),.8*f)
				if k%3==0:VfxArt.quad(self,VfxArt.FLARE,mp,Vector2(18+w*.5,3+w*.06),ba,Color("fff4e0",.9*f))
			for k in range(6):
				var gp: Vector2=e.point.lerp(to,fposmod(k*.37+sd*.3,1.0))+nv*sin(k*7.1+sd)*w*.5
				VfxArt.star(self,gp,(10+w*.35)*(.6+.4*sin(real_age*20+k)),Color("ffe0c0"),.9*f,real_age*2+k)
			VfxArt.glow(self,e.point,w*1.6+26,Color("ff6a3a"),.9*f);VfxArt.glow(self,e.point,w*.6+10,Color("fff4e8"),f)
			VfxArt.flare(self,e.point,ba+PI*.5,w*1.4+30,Color("ffb080"),.7*f)
		elif e.kind=="omen_cross":
			# A four-pointed cross of light: long thin beams, a white core, red glow, fading fast.
			var f: float=pow(1-t,1.6);var grow: float=.6+.4*minf(1,t*6)
			VfxArt.glow(self,e.point,e.radius*.4*grow,Color("ff2a3a"),.6*f)
			_beam_cross(e.point,e.radius*1.6*grow,9*f+2,Color("ff5a64"),f,0,4,.35)
			_beam_cross(e.point,e.radius*1.1*grow,4*f+1,Color("fff2f3"),f,0,4,.35)
			_beam_cross(e.point,e.radius*.6*grow,3*f+1,Color("ffb0b6"),.7*f,PI/4,4,.35)
		elif e.kind=="doom_circle":
			# 종말's 마법진: the map darkens to red-black, then a huge circle unfolds ring by ring with a
			# hexagram, runes and spokes, spinning and pulsing red until the crosses fall.
			var grow: float=1-pow(1-minf(1,t*2.4),3);var f: float=minf(1,(1-t)*3);var r: float=e.radius*grow;var spin: float=t*1.8
			var side: float=ArenaMap.side;var beat: float=.5+.5*sin(t*30)
			draw_rect(Rect2(0,0,side,side),Color(.08,0,.02,.5*f*minf(1,t*5)))
			draw_circle(e.point,r,Color(.25,0,.04,.35*f))
			VfxArt.glow(self,e.point,r*1.25,Color("ff1a2a"),(.3+.15*beat)*f)
			for k in range(4):
				var kr: float=r*(1-.1*k)*clampf(grow*1.4-k*.12,0,1)
				if kr>0:VfxArt.arc(self,e.point,kr,spin*(1 if k%2==0 else -1.4),spin*(1 if k%2==0 else -1.4)+TAU,120,Color("ff3a46" if k%2==0 else "ff8a90",(.95-.15*k)*f),(5-k)*1.6,true)
			for tri in [0.0,PI/3]:
				var pts:=PackedVector2Array()
				for k in range(4):pts.append(e.point+Vector2.from_angle(spin*.6+tri+k*TAU/3-PI/2)*r*.8)
				draw_polyline(pts,Color("ff2a3a",.5*f),9,VfxArt.aa);draw_polyline(pts,Color("ffc0c4",.9*f),2.5,VfxArt.aa)
			for k in range(12):
				var o: float=spin*.6+k*TAU/12
				draw_line(e.point+Vector2.from_angle(o)*r*.3,e.point+Vector2.from_angle(o)*r*.6,Color("ff4a55",.45*f),2,VfxArt.aa)
			for k in range(36):
				var o2: float=-spin*.9+k*TAU/36;var rp: Vector2=e.point+Vector2.from_angle(o2)*r*.95
				var q:=PackedVector2Array([rp+Vector2.from_angle(o2)*9,rp+Vector2.from_angle(o2+PI/2)*4,rp-Vector2.from_angle(o2)*9,rp-Vector2.from_angle(o2+PI/2)*4])
				draw_colored_polygon(q,Color("ffb0b6",.75*f))
			VfxArt.sigil(self,e.point,r*.25,-spin*3,Color("ff4a55"),.8*f);VfxArt.sigil(self,e.point,r*.55,spin*2,Color("ff6a70"),.5*f)
			_doom_cross(e.point,r*.22,Color("ff2a3a"),.7*f*beat,0)
		elif e.kind=="doom_flash":
			# The moment the crosses land: a red flash over the whole map.
			draw_rect(Rect2(0,0,e.radius,e.radius),Color(1,.1,.15,.35*pow(1-t,2)))
		elif e.kind=="doom_bolt":
			# A black cross drops from the sky like black lightning, glowing red, and stays stuck in the
			# ground while a shockwave ring and red-black bolts burst out.
			var drop: float=minf(1,t/.18);var f: float=minf(1,(1-t)*2.5);var hit: float=clampf((t-.18)/.82,0,1)
			var at: Vector2=e.point+Vector2(0,-420*(1-drop*drop))
			if drop<1:
				for k in range(6):draw_line(at+Vector2(0,-40-k*28),at+Vector2(0,-60-k*28),Color("ff2a3a",.4*(1-k/6.0)),6-k*.7,VfxArt.aa)
			else:
				VfxArt.arc(self,e.point,e.radius*(.3+2.2*(1-pow(1-hit,2))),0,TAU,48,Color("ff3a46",.9*(1-hit)),8*(1-hit)+1,true)
				draw_circle(e.point,e.radius*.9,Color(.15,0,.02,.35*f))
				for k in range(5):
					var ang: float=e.spin_at+k*TAU/5;var pts:=PackedVector2Array([e.point])
					for j in range(1,5):pts.append(e.point+Vector2.from_angle(ang+sin(e.spin_at*3+j*1.7+k)*.4)*e.radius*.45*j*(.4+.6*minf(1,hit*3)))
					draw_polyline(pts,Color("ff3a46",.5*f),6,VfxArt.aa);draw_polyline(pts,Color("140306",f),2.5,VfxArt.aa)
			# the jagged black bolt above it
			var top: Vector2=e.point+Vector2(sin(e.spin_at)*30,-480);var bolt:=PackedVector2Array([top])
			for i in range(1,10):bolt.append(top.lerp(at,i/10.0)+Vector2(sin(e.spin_at*5+i*2.1)*18,0))
			bolt.append(at)
			var ba: float=f*(1 if t<.35 else maxf(0,1-(t-.35)*3))
			draw_polyline(bolt,Color("ff1a2a",.55*ba),14,VfxArt.aa);draw_polyline(bolt,Color("0c0204",ba),4,VfxArt.aa)
			_doom_cross(at,e.radius*(1.3-.3*drop),Color("ff2a3a"),f,0)
		elif e.kind=="hiyu_ray":
			var to: Vector2=e.get("to",e.point);var f: float=1-t
			draw_line(e.point,to,Color(e.color,.35*f),e.radius*3,VfxArt.aa);draw_line(e.point,to,Color("fffbe8",f),maxf(1,e.radius*.5),VfxArt.aa)
			VfxArt.glow(self,to,18,e.color,.7*f)
		elif e.kind=="storm_mark":
			# 낙뢰 warning: a ring and a disc filling up until the bolt falls.
			draw_circle(e.point,e.radius,Color(e.color,.08+.1*t))
			draw_circle(e.point,e.radius*t,Color(e.color,.16))
			VfxArt.arc(self,e.point,e.radius,0,TAU,40,Color(e.color,.45+.45*t),2.0,true)
		elif e.kind=="storm_bolt":
			# A jagged bolt from the sky to the point, then a flash where it lands.
			var small: bool=e.get("small",false);var f: float=pow(1-t,1.5)
			var top: Vector2=e.point+Vector2(sin(e.spin_at)*40,-(260 if small else 420))
			var pts:=PackedVector2Array([top]);var n: int=7 if small else 10
			for i in range(1,n):
				var k: float=float(i)/n;pts.append(top.lerp(e.point,k)+Vector2(sin(e.spin_at*7+i*2.3)*(10 if small else 18),0))
			pts.append(e.point)
			draw_polyline(pts,Color("8fc8ff",.35*f),(7 if small else 12),VfxArt.aa);draw_polyline(pts,Color("f4faff",f),(2 if small else 3.5),VfxArt.aa)
			VfxArt.glow(self,e.point,e.radius*(1.2 if small else 1.6),Color("bfe6ff"),.9*f)
		elif e.kind=="bella_galaxy":
			# 벨라트릭스: a galaxy unfolds, spins and fades (a whirlpool for 요동치는 격류).
			var vx: bool=e.get("vortex",false);var grow: float=1-pow(1-minf(1,t*2.5),3)
			_bella_galaxy(e.point,float(e.radius)*(.3+.7*grow),(-1 if vx else 1)*t*(7 if vx else 4),BELLA_FOE if e.get("foe",false) else BELLA_ALLY,pow(1-t,1.3),vx)
		elif e.kind=="grudge_wisp":
			# A wavering dark-blue wisp with a pale core, racing from the 서리귀 to its target.
			var to: Vector2=e.get("to",e.point);var reach: float=minf(1,t*2.2);var f: float=1-t
			var dir: Vector2=(to-e.point);var n: Vector2=dir.normalized().orthogonal();var pts:=PackedVector2Array()
			for i in range(13):
				var q: float=reach*i/12.0;pts.append(e.point+dir*q+n*sin(q*12+t*20)*10*(1-q))
			var gold: bool=e.get("tint",false)
			draw_polyline(pts,Color("9a6a1a" if gold else "2a3a9a",.6*f),12,VfxArt.aa);draw_polyline(pts,Color("ffc34a" if gold else "6a8cff",.9*f),5,VfxArt.aa);draw_polyline(pts,Color("fff6dc" if gold else "e6f8ff",f),2,VfxArt.aa)
			VfxArt.glow(self,pts[pts.size()-1],24,Color("ffe6a0" if gold else "9fe4ff"),.9*f)
		elif e.kind=="support_glint":
			# A golden spark left on the round's path, shrinking as it fades.
			var f: float=1-t;VfxArt.glow(self,e.point,e.radius*(1.4-t*.6),Color("ffc34a"),.7*f);draw_circle(e.point,3.2*f,Color("fff6dc",f))
		elif e.kind=="support_round":
			# 보조사격: a golden bullet (not a beam) — a bright slug with a short fading tail.
			var flight: float=float(e.flight)
			if float(e.age)<flight:
				var to: Vector2=e.to;var dir: Vector2=Vector2.from_angle(float(e.angle));var head: Vector2=e.point.lerp(to,float(e.age)/flight)
				var tail_len: float=minf(110,head.distance_to(e.point))
				for k in range(6):
					var a0: float=k/6.0;var a1: float=(k+1)/6.0
					draw_line(head-dir*tail_len*a0,head-dir*tail_len*a1,Color("ffb02a",.6*(1-a0)),12*(1-a0*.7),VfxArt.aa)
				VfxArt.glow(self,head,44,Color("ffc34a"),.95);VfxArt.glow(self,head,20,Color("fff6dc"),.9)
				draw_line(head-dir*24,head+dir*6,Color("e89a1a"),14,VfxArt.aa);draw_line(head-dir*22,head+dir*5,Color("ffd86e"),10,VfxArt.aa)
				draw_line(head-dir*18,head+dir*4,Color("fffbe8"),4,VfxArt.aa);draw_circle(head+dir*6,7,Color("ffe6a0"));draw_circle(head+dir*6,4,Color("ffffff"))
		elif e.kind=="hunter_bullet":
			# A thick golden slug with a hot trail.
			var to: Vector2=e.get("to",e.point);var head: Vector2=e.point.lerp(to,minf(1,t*1.6));var tail: Vector2=e.point.lerp(to,maxf(0,t*1.6-.45))
			draw_line(tail,head,Color("ffb02a",.5*(1-t*.5)),14,VfxArt.aa);draw_line(tail,head,Color("ffe6a0",.9),6,VfxArt.aa);draw_line(tail,head,Color("ffffff",.9),2,VfxArt.aa)
			VfxArt.glow(self,head,22,Color("ffc34a"),.9*(1-t*.4));draw_circle(head,5,Color("fff6dc"))
		elif e.kind=="hunter_lock":
			# 제압: crosshair closing in, then a golden shackle ring.
			var k: float=1-minf(1,t*3);var r: float=e.radius*(.6+k*.9);var a: float=t*2.0
			VfxArt.arc(self,e.point,r,0,TAU,48,Color("ffc34a",.9*(1-t)),3,VfxArt.aa)
			for i in range(4):
				var d:=Vector2.from_angle(a+i*PI*.5);draw_line(e.point+d*r*.55,e.point+d*r*1.15,Color("ffe6a0",1-t),3,VfxArt.aa)
			if t>.3:
				VfxArt.arc(self,e.point+Vector2(0,10),36,0,TAU,40,Color("ffc34a",.8*(1-t)),5,VfxArt.aa)
				VfxArt.glow(self,e.point,40,Color("ffc34a"),.3*(1-t))
		elif e.kind=="bounty_tracer":
			# A straight hot tracer from the hunter to its target.
			var to: Vector2=e.get("to",e.point);var w: float=10*(1-t)+1.5
			draw_line(e.point,to,Color("ffcf6e",.55*(1-t)),w*2,VfxArt.aa);draw_line(e.point,to,Color("fff6dc",1-t),w*.6,VfxArt.aa)
			VfxArt.glow(self,to,26,Color("ffcf6e"),.6*(1-t))
		elif e.kind=="muzzle_flash":
			# A short star-shaped flash at the muzzle.
			var md:=Vector2.from_angle(float(e.angle))
			VfxArt.glow(self,e.point,e.radius*(1-t),Color("ffcf6e"),.8*(1-t))
			draw_primitive(PackedVector2Array([e.point-md.orthogonal()*7,e.point+md*e.radius*(1.2-t),e.point+md.orthogonal()*7]),PackedColorArray([Color("fff3c4",1-t)]),PackedVector2Array())
		elif e.kind=="frost_patch":
			# A frozen patch of ground: pale ice with crystal cracks, fading at the end.
			var fade: float=clampf(minf(t*4,(1-t)*3),0,1)
			draw_circle(e.point,e.radius,Color("dff4ff",.18*fade))
			for i in range(10):
				var d: Vector2=Vector2.from_angle(i*TAU/10+.4);var len: float=e.radius*(.55+.35*fmod(i*.618,1.0))
				draw_line(e.point+d*e.radius*.15,e.point+d*len,Color("ffffff",.55*fade),2,VfxArt.aa)
				draw_line(e.point+d*len*.6,e.point+d*len*.6+d.rotated(.7)*len*.25,Color("cfeeff",.5*fade),1.5,VfxArt.aa)
			VfxArt.arc(self,e.point,e.radius,0,TAU,48,Color("cfeeff",.4*fade),2,VfxArt.aa)
		elif e.kind=="snow_dome":
			# A dome of snow thrown up by the burst: puffs that billow outward and settle.
			var grow: float=1-pow(1-clampf(t*1.8,0,1),3)
			for i in range(18):
				var a: float=i*TAU/18+fmod(i*.53,.3);var rr: float=e.radius*grow*(.55+.4*fmod(i*.618,1.0))
				var q: Vector2=e.point+Vector2.from_angle(a)*rr+Vector2(0,-14*sin(t*PI))
				draw_circle(q,(18+12*fmod(i*.37,1.0))*(1-t*.5),Color("ffffff",.55*(1-t)))
			draw_circle(e.point,e.radius*.45*grow,Color("f4fbff",.5*(1-t)))
		elif e.kind=="candy_arc":
			# Santa's shove: a red-and-white striped crescent.
			var a0: float=float(e.angle);var sweep: float=-1+2*clampf(t*2,0,1)
			for k in range(8):
				var a1: float=a0-1+k*.25
				if a1>a0+sweep:break
				VfxArt.arc(self,e.point-Vector2.from_angle(a0)*20,e.radius,a1,a1+.25,6,Color("e8525a") if k%2==0 else Color("ffffff"),10*(1-t)+2,VfxArt.aa)
		elif e.kind=="star_burst":
			# Gold five-point stars flung outward with a soft glow.
			VfxArt.glow(self,e.point,e.radius*.6,Color("ffd65c"),.5*(1-t))
			for i in range(10):
				var a: float=i*TAU/10+.3;var q: Vector2=e.point+Vector2.from_angle(a)*e.radius*(1-pow(1-t,2))
				_star(q,9*(1-t)+3,float(e.age)*4+i,Color("ffe68a",1-t))
		elif e.kind=="santa_snowfall":
			# Snow drifts down over the whole field while Santa is away, with a warm golden hush.
			var clock: float=_santa_clock(int(e.get("santa",0)))
			if clock<0:continue
			var fade: float=clampf(minf(clock/.4,(float(e.get("away",3.2))-clock)/.4),0,1)
			draw_rect(Rect2(0,0,map_side,map_side),Color(1,.86,.55,.06*fade))
			for i in range(90):
				var x: float=fmod(i*97.31+sin(clock*1.3+i)*18,map_side);var y: float=fmod(i*53.7+clock*(60+fmod(i*7.0,50.0)),map_side)
				draw_circle(Vector2(x,y),1.4+fmod(i*.37,1.0)*2.2,Color(1,1,1,(.45+.4*fmod(i*.61,1.0))*fade))
		elif e.kind=="santa_sleigh":
			# The sleigh's shadow flies across the sky trailing gold stardust; its shadow sweeps the
			# ground below. Santa and his sack ride in the sleigh, four reindeer pull it.
			var clock: float=_santa_clock(int(e.get("santa",0)))
			if clock<0:continue
			t=clampf(clock/float(e.get("away",3.2)),0,1)
			var p: Vector2=sleigh_point(t);var z: float=1.9;var vis: float=sin(t*PI)
			var shadow: Color=Color(.09,.06,.15,.72*vis)
			# Ground shadow, far below the sleigh.
			draw_set_transform_matrix(parent_transform*Transform2D(0,Vector2(1,.32),0,p+Vector2(0,150)));draw_circle(Vector2.ZERO,110,Color(0,0,0,.16*vis));draw_set_transform_matrix(parent_transform)
			# Stardust ribbon: a widening, fading trail behind the runners.
			for k in range(28):
				var tk: float=maxf(0,t-k*.009);var q: Vector2=sleigh_point(tk)+Vector2(-62,10)*z
				var wob: float=sin(k*1.3+float(e.age)*9)*6
				VfxArt.glow(self,q+Vector2(0,wob),12+k*.9,Color("ffd65c"),.42*(1-k/28.0)*vis)
				draw_circle(q+Vector2(0,wob),4.4-k*.13,Color("fff3c4",(1-k/28.0)*vis))
				if k%4==0:_star(q+Vector2(0,wob-10),5*(1-k/28.0)+1,float(e.age)*5+k,Color("ffe68a",(1-k/28.0)*vis))
			# Sleigh body with a curled runner, Santa and the sack.
			draw_colored_polygon(PackedVector2Array([p+Vector2(-58,-8)*z,p+Vector2(-18,-8)*z,p+Vector2(-12,10)*z,p+Vector2(-62,10)*z]),shadow)
			draw_line(p+Vector2(-70,15)*z,p+Vector2(-6,15)*z,shadow,5,VfxArt.aa);VfxArt.arc(self,p+Vector2(-4,9)*z,6*z,-PI*.5,PI*.5,10,shadow,5,VfxArt.aa)
			draw_circle(p+Vector2(-36,-14)*z,9*z,shadow);draw_circle(p+Vector2(-36,-27)*z,5*z,shadow)
			draw_primitive(PackedVector2Array([p+Vector2(-41,-30)*z,p+Vector2(-31,-30)*z,p+Vector2(-44,-42)*z]),PackedColorArray([shadow]),PackedVector2Array())
			draw_circle(p+Vector2(-54,-13)*z,8*z,shadow)
			draw_line(p+Vector2(-18,0)*z,p+Vector2(84,-6)*z,Color(shadow,shadow.a*.8),2,VfxArt.aa)
			for k in range(4):
				var d: Vector2=p+Vector2(22+(k/2)*34,-6+(k%2)*8)*z
				draw_colored_polygon(PackedVector2Array([d+Vector2(-12,-4)*z,d+Vector2(12,-6)*z,d+Vector2(12,2)*z,d+Vector2(-12,3)*z]),shadow)
				draw_line(d+Vector2(12,-5)*z,d+Vector2(18,-14)*z,shadow,3,VfxArt.aa)
				draw_line(d+Vector2(18,-14)*z,d+Vector2(14,-21)*z,shadow,2.5,VfxArt.aa);draw_line(d+Vector2(18,-14)*z,d+Vector2(24,-20)*z,shadow,2.5,VfxArt.aa)
				var leg: float=sin(float(e.age)*16+k*1.7)*5
				draw_line(d+Vector2(-8,2)*z,d+Vector2(-11+leg,11)*z,shadow,2.5,VfxArt.aa);draw_line(d+Vector2(8,1)*z,d+Vector2(11-leg,10)*z,shadow,2.5,VfxArt.aa)
			# The lead reindeer's glowing red nose.
			var nose: Vector2=p+Vector2(74,-12)*z
			VfxArt.glow(self,nose,16,Color("ff5a5a"),.7*vis);draw_circle(nose,3.5,Color("ff8a8a",vis))
		elif e.kind=="gift_fall":
			# A wrapped gift falls onto its target, glowing, with a streak above and a growing shadow.
			var target: BattleUnit=null
			for v in battle.units:
				if v.battle_id==int(e.get("target",0)):target=v
			var clock: float=_santa_clock(int(e.get("santa",0)))
			if target==null or not target.alive or clock<0 or clock>=float(e.get("at",1)):continue
			var drop: float=clampf((clock/float(e.get("at",1))-.35)/.65,0,1)
			if drop<=0:continue
			var land: Vector2=target.position;var at: Vector2=land+Vector2(sin(clock*5+int(e.get("target",0)))*6*(1-drop),-300*(1-drop*drop))
			draw_set_transform_matrix(parent_transform*Transform2D(0,Vector2(1,.4),0,land+Vector2(0,12)));draw_circle(Vector2.ZERO,8+14*drop,Color(0,0,0,.28*drop));draw_set_transform_matrix(parent_transform)
			VfxArt.arc(self,land,22*(1.2-drop*.4),0,TAU,32,Color(e.color.lightened(.3),.5*drop),2,VfxArt.aa)
			draw_line(at+Vector2(0,-14),at+Vector2(0,-60),Color("fff3c4",.35),5,VfxArt.aa)
			VfxArt.glow(self,at,24,e.color.lightened(.3),.45)
			var tilt: float=sin(clock*7+int(e.get("target",0)))*.25*(1-drop)
			draw_set_transform_matrix(parent_transform*Transform2D(tilt,Vector2.ONE,0,at))
			draw_rect(Rect2(Vector2(-12,-10),Vector2(24,21)),e.color);draw_rect(Rect2(Vector2(-12,-10),Vector2(24,21)),Color(0,0,0,.25),false,2)
			draw_rect(Rect2(Vector2(-14,-14),Vector2(28,6)),e.color.lightened(.15))
			draw_rect(Rect2(Vector2(-3,-14),Vector2(6,25)),Color("ffd65c"));draw_rect(Rect2(Vector2(-12,-2),Vector2(24,4)),Color("ffd65c"))
			draw_circle(Vector2(-5,-17),4.5,Color("ffd65c"));draw_circle(Vector2(5,-17),4.5,Color("ffd65c"))
			draw_set_transform_matrix(parent_transform)
		elif e.kind=="gift_pillar":
			# A column of light where the gift opened.
			var w: float=e.radius*(1-t*.6);var h: float=220*(1-pow(1-clampf(t*3,0,1),2))
			draw_rect(Rect2(e.point+Vector2(-w*.5,-h),Vector2(w,h)),Color(e.color,.22*(1-t)))
			draw_rect(Rect2(e.point+Vector2(-w*.18,-h),Vector2(w*.36,h)),Color(1,1,1,.35*(1-t)))
			VfxArt.glow(self,e.point,e.radius*1.4,e.color,.5*(1-t))
		elif e.kind=="gift_open":
			# The lid flips off and the box walls fall open.
			var lid: Vector2=e.point+Vector2(30*float(e.angle)*t,-14-80*t+90*t*t)
			draw_set_transform_matrix(parent_transform*Transform2D(float(e.angle)*6*t,Vector2.ONE,0,lid))
			draw_rect(Rect2(Vector2(-14,-4),Vector2(28,7)),Color(e.color,1-t));draw_rect(Rect2(Vector2(-3,-4),Vector2(6,7)),Color("ffd65c",1-t))
			draw_set_transform_matrix(parent_transform)
			for side in [-1,1]:
				draw_set_transform_matrix(parent_transform*Transform2D(side*t*1.3,Vector2.ONE,0,e.point+Vector2(side*12,0)))
				draw_rect(Rect2(Vector2(-2 if side>0 else -2,-18),Vector2(4,20)),Color(e.color.darkened(.1),1-t))
				draw_set_transform_matrix(parent_transform)
		elif e.kind=="gift_mark":
			# What was inside: rising arrows (attack up), sinking arrows (damage taken up), spinning stars
			# (stun), a ring of chains (root), a cross (heal) or a gauge ring (ultimate).
			var mark: String=String(e.get("mark",""));var fade: float=clampf((1-t)*3,0,1)
			match mark:
				"power","weak":
					var up: bool=mark=="power";var col: Color=Color("ff9a4a") if up else Color("b48cff")
					for i in range(3):
						var x: float=(i-1)*16;var y: float=fmod(float(e.age)*60+i*14,48.0)*(-1 if up else 1)
						var base: Vector2=e.point+Vector2(x,(-10 if up else -40)+y);var tip: Vector2=base+Vector2(0,-10 if up else 10)
						draw_primitive(PackedVector2Array([tip,base+Vector2(-6,0),base+Vector2(6,0)]),PackedColorArray([Color(col,.85*fade)]),PackedVector2Array())
				"stun":
					for i in range(4):
						var a: float=float(e.age)*6+i*TAU/4;_star(e.point+Vector2(cos(a)*20,-34+sin(a)*6),5,float(e.age)*8,Color("ffe68a",fade))
				"root":
					for i in range(10):
						var a: float=i*TAU/10+float(e.age);var q: Vector2=e.point+Vector2(cos(a)*24,sin(a)*10+6)
						draw_set_transform_matrix(parent_transform*Transform2D(a,Vector2(1,.6),0,q));VfxArt.arc(self,Vector2.ZERO,5,0,TAU,12,Color("b8c2d6",fade),2.5,VfxArt.aa);draw_set_transform_matrix(parent_transform)
				"heal20","heal30":
					var cross: Vector2=e.point+Vector2(0,-30-20*t)
					draw_rect(Rect2(cross-Vector2(4,12),Vector2(8,24)),Color("86e3a4",fade));draw_rect(Rect2(cross-Vector2(12,4),Vector2(24,8)),Color("86e3a4",fade))
				"ult_full","ult_half":
					VfxArt.arc(self,e.point,26,-PI*.5,-PI*.5+TAU*(1.0 if mark=="ult_full" else .5)*clampf(t*2.5,0,1),40,Color("9fd8ff",fade),4,VfxArt.aa)
					VfxArt.glow(self,e.point,30,Color("9fd8ff"),.4*fade)
				"drain":
					VfxArt.arc(self,e.point,26,-PI*.5,-PI*.5+TAU*(1-clampf(t*2.5,0,1)),40,Color("6b7ab0",fade),4,VfxArt.aa)
		elif e.kind=="gift_text":
			var label: String=String(e.get("text",""))
			var pop: float=1+.35*maxf(0,1-t*6);var ty: Vector2=e.point+Vector2(-70,-58-t*24)
			MirrorView.begin(self,e.point.x)
			draw_string_outline(ThemeDB.fallback_font,ty,label,HORIZONTAL_ALIGNMENT_CENTER,140,int(16*pop),5,Color(0,0,0,.85*(1-t*t)))
			draw_string(ThemeDB.fallback_font,ty,label,HORIZONTAL_ALIGNMENT_CENTER,140,int(16*pop),Color(Color(e.color).lightened(.4),1-t*t))
			MirrorView.end(self)
		elif e.kind=="dawn_whirl":_dawn_whirl(e,t)
		elif e.kind=="curse_lash":_curse_lash(e,t)
		elif e.kind=="dark_spikes":_dark_spikes(e,t)
		elif e.kind=="cruel_storm":
			# 잔혹한 바람: wind bands spiralling in on the centre with snow caught in them.
			var fade2: float=1-t*t
			VfxArt.glow(self,e.point,e.radius*1.1,Color("5fa8d8"),.35*fade2)
			for k in range(5):
				var a0: float=k*TAU/5+t*9;var rr: float=e.radius*(1-.55*t)*(.55+.12*k)
				VfxArt.ribbon(self,e.point,rr,a0,a0+1.6,(16-2*k)*fade2+2,Color("cfefff") if k%2==0 else Color("8fd8ff"),.8*fade2)
			for k in range(12):
				var a1: float=k*1.7+t*14;var d1: float=e.radius*fposmod(.95-t*1.3+k*.08,1.0)
				VfxArt.flare(self,e.point+Vector2.from_angle(a1)*d1,a1+PI*.5,14,Color("ffffff"),.8*fade2)
		elif e.kind=="apostle_cross":
			# A blinding cross of crimson light shrinking back into the 사도.
			var k: float=1-t
			VfxArt.glow(self,e.point,e.radius*1.6*k+20,Color("ff3a4a"),.8*k)
			VfxArt.cross(self,e.point,e.radius*2.4*(.4+.6*k),e.radius*.16*k+3,Color("ff3a4a"),k,0,4)
			VfxArt.cross(self,e.point,e.radius*1.4*(.4+.6*k),e.radius*.07*k+2,Color("fff0e8"),k,0,4)
			VfxArt.glow(self,e.point,e.radius*.6*k,Color("ffffff"),k)
		elif e.kind=="apostle_swing":
			# 붉은 낫: a full crimson circle cut round the 사도.
			var sweep: float=TAU*(1-pow(1-t,2));var a0: float=float(e.get("direction",0))-PI*.5
			VfxArt.ribbon(self,e.point,e.radius*(.85+.15*t),a0,a0+sweep,16*(1-t)+3,Color("c8242e"),.9*(1-t*.6))
			VfxArt.ribbon(self,e.point,e.radius*(.8+.15*t),a0+sweep*.2,a0+sweep,5*(1-t)+1.5,Color("ffd0c8"),.9*(1-t))
		elif e.kind=="apostle_wave":
			var rr: float=e.radius*(1-pow(1-t,2))
			VfxArt.arc(self,e.point,rr,0,TAU,96,Color("ff3a4a",.8*(1-t)),18*(1-t)+2)
			VfxArt.arc(self,e.point,rr*.94,0,TAU,96,Color("ffd0c8",.7*(1-t)),5*(1-t)+1,VfxArt.aa)
			VfxArt.glow(self,e.point,rr,Color("ff2a3a"),.18*(1-t))
		elif e.kind=="light_comet_fall":
			# The cross-star comet streaks down in the last `fall` s; the ring of light closes all along.
			var left: float=e.life-e.age;var fall: float=float(e.get("fall",.9));var land: float=clampf(1-left/fall,0,1)
			VfxArt.arc(self,e.point,e.radius*(1.25-.25*t),0,TAU,64,Color("fff0a8",.2+.5*t),2+3*t,VfxArt.aa)
			VfxArt.glow(self,e.point,e.radius*.8*t,Color("ffe27a"),.35*t)
			if land>0:
				var dir:=Vector2(.35,1).normalized();var head: Vector2=e.point-dir*640*(1-land*land);var sz: float=e.radius*.32
				VisualShapes.streak(self,head-dir*sz*3,dir.angle(),sz*7,sz*.9,Color("ffe79a"),.5)
				VisualShapes.streak(self,head-dir*sz*1.4,dir.angle(),sz*3.2,sz*.35,Color("fffbe6"),.9)
				VfxArt.glow(self,head,sz*2.4,Color("fff3c4"),.85)
				VfxArt.cross(self,head,sz*2.2,sz*.32,Color("ffe27a"),1,t*3,8)
				VfxArt.glow(self,head,sz*.9,Color("ffffff"),1)
		elif e.kind=="light_comet_blast":
			# The landing: a white-gold flash, a cross of light and waves running out.
			var rr: float=e.radius*(1-pow(1-t,3))
			VfxArt.glow(self,e.point,e.radius*(1.5-.6*t),Color("fff3c4"),.9*(1-t))
			VfxArt.cross(self,e.point,e.radius*(1.6-.8*t),e.radius*.12*(1-t)+2,Color("ffe27a"),1-t,.3,8)
			for k in range(3):VfxArt.arc(self,e.point,rr*(.6+.3*k),0,TAU,64,Color("fff0a8",.7*(1-t)),(8-2*k)*(1-t)+1.5,VfxArt.aa)
		elif e.kind=="comet_fall":
			# 혜성: a ring closes on the landing spot while the comet streaks down onto it.
			var land: float=t*t;var dir:=Vector2(-.55,1).normalized();var head: Vector2=e.point-dir*520*(1-land)
			VfxArt.arc(self,e.point,e.radius*(1.4-.4*t),0,TAU,56,Color("ffe79a",.25+.45*t),2+2*t,VfxArt.aa)
			VfxArt.glow(self,e.point,e.radius*.6*t,Color("ffd86a"),.3*t)
			VisualShapes.streak(self,head-dir*70,dir.angle(),180,18,Color("ffe79a"),.55)
			VisualShapes.streak(self,head-dir*30,dir.angle(),80,7,Color("fffbe6"),.9)
			VfxArt.glow(self,head,34,Color("fff3c4"),.8);VfxArt.star(self,head,14,Color("fffbe6"),1,t*9)
		elif e.kind=="curse_burst":
			var rr: float=e.radius*(1-pow(1-t,3))
			VfxArt.glow(self,e.point,rr*1.1,Color("6a1f9a"),.7*(1-t))
			for k in range(6):
				var a: float=k*TAU/6+t*2.5;VfxArt.ribbon(self,e.point,rr*.8,a,a+.7,14*(1-t)+2,Color("d59aff"),.75*(1-t))
		elif e.kind=="primal_nova":_primal_nova(e,t)
		elif e.kind=="primal_gather":
			# 태초의 폭발 begins: light streams into the whale.
			for i in range(14):
				var a: float=i*TAU/14+t*1.5;var d:=Vector2.from_angle(a)
				VfxArt.flare(self,e.point+d*e.radius*(1-t)*.9,a,34*(1-t)+6,Color("b8c6ff"),.8*(1-t))
			VfxArt.arc(self,e.point,e.radius*(1-t),0,TAU,64,Color("8f9dff",.6*(1-t)),5*(1-t)+1,VfxArt.aa)
		elif e.kind=="abyss_ripple":
			VfxArt.arc(self,e.point,e.radius*(.3+.7*t),0,TAU,56,Color(e.color,.35*(1-t)),4*(1-t)+1,VfxArt.aa)
		elif e.kind=="abyss_eat":
			VfxArt.glow(self,e.point,e.radius*(1.4-t),Color("9fb4ff"),.8*(1-t))
			for k in range(3):VfxArt.ribbon(self,e.point,e.radius*(1-t)*.8,k*TAU/3+t*6,k*TAU/3+t*6+1.6,6,Color("e0e6ff"),.8*(1-t))
		elif e.kind=="blood_slam":
			# 진홍빛 선혈: the orb drops (first 7%), then a red explosion (flash, a swelling fireball of blood
			# light and smoke) and blood spikes burst up out of the ground, hold, and sink away.
			var br: float=e.radius;var bp: Vector2=e.point;var drop: float=.07
			if t<drop:
				var fall: float=t/drop;var at: Vector2=bp+Vector2(0,-84*(1-fall*fall))
				VfxArt.flare(self,at+Vector2(0,-26),-PI*.5,70,Color("ff3350"),.9);VfxArt.glow(self,at,70,Color("c0182e"),1.0);VfxArt.glow(self,at,26,Color("fff0f2"),1.0)
			else:
				var k: float=(t-drop)/(1-drop);var boom: float=1-pow(1-minf(1,k*2.2),3)
				var flash: float=maxf(0,1-k*4)
				VfxArt.glow(self,bp,br*1.5,Color("ff2a44"),.75*flash);VfxArt.glow(self,bp,br*.45,Color("fff4f5"),flash)
				VfxArt.glow(self,bp,br*(.35+.8*boom),Color("6e0716"),.75*(1-k))
				VfxArt.glow(self,bp,br*(.25+.6*boom),Color("ff2a44"),pow(1-k,1.5));VfxArt.glow(self,bp,br*(.1+.25*boom),Color("ffb3bb"),.9*pow(1-k,2))
				for si in range(7):
					var sm: float=si*TAU/7+float(e.spin_at)
					VfxArt.quad(self,VfxArt.SMOKE,bp+Vector2.from_angle(sm)*br*.4*boom,Vector2.ONE*br*(.22+.3*boom),sm+k*1.5,Color("a0122a",.6*(1-k)))
				for sp in e.get("spikes",[]):
					var sk: float=clampf((k-float(sp.delay))/.13,0,1)
					if sk<=0:continue
					var grow: float=1-pow(1-sk,3);var fade: float=clampf((1-k)/.3,0,1)
					var sl: float=float(sp.len)*grow*(.55+.45*fade);var dir:=Vector2.from_angle(float(sp.angle))
					VfxArt.glow(self,sp.base,float(sp.width)*1.4,Color("5a0612"),.7*fade,.5)
					VfxArt.quad(self,COUNT_SPIKE,sp.base+dir*sl*.5,Vector2(sl*.5,float(sp.width)*.5),float(sp.angle),Color(1,1,1,fade))
					if sk<1:VfxArt.glow(self,sp.base+dir*sl,float(sp.width)*.8,Color("c0182e"),.7*(1-sk))
		elif e.kind=="glow_bloom":
			# A bloom of light opening out and fading, with short rays: no flat shapes.
			var gr: float=e.radius*(.45+.55*(1-pow(1-t,3)))
			VfxArt.glow(self,e.point,gr*1.3,e.color,.6*(1-t));VfxArt.glow(self,e.point,gr*.5,Color(e.color).lightened(.6),.85*(1-t)*(1-t))
			for i in range(8):
				var ga: float=i*TAU/8+float(e.spin_at)+t*.6
				VfxArt.flare(self,e.point+Vector2.from_angle(ga)*gr*.6,ga,gr*.45,Color(e.color).lightened(.4),.55*(1-t))
		elif e.kind=="slime_ring":
			# A squashy ring of slime splashing outward.
			var rr: float=e.radius*(.35+.65*(1-pow(1-t,2)))
			VfxArt.arc(self,e.point,rr,0,TAU,40,Color(e.color,.8*(1-t)),7*(1-t)+1.5,VfxArt.aa)
			for i in range(8):
				var d:=Vector2.from_angle(i*TAU/8+.2);draw_circle(e.point+d*rr,(6-4*t),Color(e.color,.9*(1-t)))
		elif e.kind=="griffin_gust":
			# Curved wind blades sweeping out through the cone.
			var cone: float=float(e.get("cone",.6))
			for k in range(4):
				var tk: float=clampf((t-k*.08)/(1-k*.08),0,1);var r: float=e.radius*(.25+.75*(1-pow(1-tk,2)))
				if tk>0 and tk<1:VfxArt.arc(self,e.point,r,float(e.angle)-cone,float(e.angle)+cone,28,Color(Color("e8fff6"),(1-tk)*.85),6*(1-tk)+1.5,true)
			for i in range(7):
				var a: float=float(e.angle)+(i-3)*cone/3.5;var len: float=e.radius*(.3+.7*t)
				draw_line(e.point+Vector2.from_angle(a)*len*.45,e.point+Vector2.from_angle(a)*len,Color(Color("c8f7e6"),.7*(1-t)),2.5,true)
		elif e.kind=="targeted":
			VfxArt.arc(self,e.point,e.radius*(1.4-t*.6),0,TAU,32,Color(e.color,1-t),3,VfxArt.aa)
			for i in range(4):
				var d:=Vector2.from_angle(i*PI/2);draw_line(e.point+d*e.radius*(1.6-t),e.point+d*e.radius*(.9-t*.3),Color(e.color,1-t),3,VfxArt.aa)
		elif e.kind=="hero_punch":
			var dir:=Vector2.from_angle(float(e.angle))
			VfxArt.flare(self,e.point,float(e.angle),e.radius*(.5+t),Color("fff4dd"),1-t)
			for k in range(0 if use_shader_fx else 3):
				var tk: float=clampf((t-k*.1)/(1-k*.1),0,1);var r: float=e.radius*(1-pow(1-tk,3))*(1-k*.2)
				if tk>0 and tk<1:VfxArt.arc(self,e.point,r,float(e.angle)-.95,float(e.angle)+.95,40,Color(e.color,(1-tk)),14*(1-tk)+1.5,VfxArt.aa)
			var ring: float=e.radius*.45*(1-pow(1-t,3))
			VfxArt.arc(self,e.point,ring,0,TAU,48,Color(1,1,1,.7*(1-t)),5*(1-t)+1,VfxArt.aa)
			for i in range(7):
				var a: float=float(e.angle)+(i-3)*.22;var v:=Vector2.from_angle(a);var len: float=e.radius*(.35+.5*t)
				draw_line(e.point+v*len*.4,e.point+v*len,Color("ffe1a0",.8*(1-t)),3,VfxArt.aa)
			VfxArt.glow(self,e.point+dir*30,e.radius*.4,e.color,.7*pow(1-t,2))
		elif e.kind=="hero_call":
			VfxArt.glow(self,e.point,e.radius*(.6+t*.6),e.color,.7*(1-t))
			VfxArt.arc(self,e.point,e.radius*(.3+t),0,TAU,40,Color(Color.WHITE,1-t),4*(1-t)+1,VfxArt.aa)
		elif e.kind=="hero_grab":
			for i in range(4):
				var v:=Vector2.from_angle(i*TAU/4+PI/4);draw_line(e.point+v*(14+t*20),e.point+v*(28+t*30),Color(e.color,1-t),4*(1-t)+1,VfxArt.aa)
		elif e.kind=="chain_shock":
			var to: Vector2=e.get("to",e.point)
			if not use_shader_fx:
				VisualShapes.bolt(self,e.point,to,Color("6fc6ff",.45*(1-t)),real_age*30+float(e.radius),8*(1-t)+2)
				VisualShapes.bolt(self,e.point,to,c,real_age*30+float(e.radius),3*(1-t)+1)
				VisualShapes.bolt(self,e.point,to,Color(1,1,1,1-t),real_age*30+float(e.radius)+.5,1.2)
			VfxArt.glow(self,to,26*(1-t)+8,Color("9fdcff"),.6*(1-t))
		elif e.kind in ["light_pop","dark_pop","shock_stun","light_mark","dark_mark"]:
			VfxArt.glow(self,e.point,e.radius*(.6+t),e.color,.5*(1-t))
			for i in range(4):
				var v:=Vector2.from_angle(i*TAU/4+PI/4+t*1.2)
				draw_line(e.point+v*(10+t*30),e.point+v*(22+t*38),c,3*(1-t)+1,VfxArt.aa)
		elif e.kind=="ult_flash":
			# 궁극기: the field dims to the caster's colour, light rays burst out, two rings race away.
			draw_rect(Rect2(0,0,map_side,map_side),Color(Color(e.color).darkened(.6),.22*pow(1-t,2)))
			draw_rect(Rect2(0,0,map_side,map_side),Color(e.color,.1*pow(1-t,2)))
			# A white-hot burst in the first instant.
			if t<.12:draw_circle(e.point,90*(1-t/.12)+30,Color(1,1,1,.85*(1-t/.12)))
			VfxArt.glow(self,e.point,220*(1-t*.5),e.color,.8*(1-t))
			for i in range(20):
				var a: float=i*TAU/20+float(e.get("tilt",0))+t*.4;var d:=Vector2.from_angle(a);var l: float=(140+110*float(i%3))*(1-pow(1-minf(1,t*3),2))
				var n:=d.orthogonal()*(11 if i%2==0 else 6)*(1-t)
				draw_primitive(PackedVector2Array([e.point+d*30+n,e.point+d*(30+l),e.point+d*30-n]),PackedColorArray([Color(Color(e.color).lightened(.5),.9*(1-t))]),PackedVector2Array())
			VfxArt.cross(self,e.point,210*minf(1,t*8)*(1-t),15*(1-t),Color(e.color).lightened(.3),1-t,float(e.get("tilt",0)),8)
			VfxArt.cross(self,e.point,150*minf(1,t*8)*(1-t),5*(1-t),Color.WHITE,1-t,float(e.get("tilt",0)))
			VfxArt.arc(self,e.point,40+t*520,0,TAU,72,Color(Color(e.color).lightened(.4),.55*(1-t)),5*(1-t)+1.5,true)
			VfxArt.arc(self,e.point,20+t*300,0,TAU,72,Color(1,1,1,.5*(1-t)),3*(1-t)+1,true)
		elif e.kind=="soul_gather":
			# Motes spiral in from all around, dark blue and green, a glow growing at the middle.
			for i in range(16):
				var a: float=i*TAU/16+t*2.4+(i%2)*.4;var r: float=float(e.radius)*(1-t)*(.75+.25*((i*7)%5)/4.0)+6
				draw_circle(e.point+Vector2.from_angle(a)*r,2.5+2*t,Color("3fd6a0") if i%2==0 else Color("2f5fb0"))
			VfxArt.glow(self,e.point,20+30*t,Color("3fd6a0"),.25+.45*t)
		elif e.kind=="flare_leap":
			# The unit's icon arcs over (FLARE_LEAP_TIME), then glows and shakes on the spot until it blows.
			var lt: float=minf(1,float(e.age)/SynergyCatalog.FLARE_LEAP_TIME);var to: Vector2=e.get("to",e.point);var sc: float=float(e.get("scale",1))
			var at: Vector2=e.point.lerp(to,lt)+Vector2(0,-sin(lt*PI)*90);var heat: float=clampf((float(e.age)-SynergyCatalog.FLARE_LEAP_TIME)/maxf(.01,float(e.life)-SynergyCatalog.FLARE_LEAP_TIME),0,1)
			if lt<1:
				for k in range(4):VfxArt.glow(self,e.point.lerp(to,maxf(0,lt-k*.08))+Vector2(0,-sin(maxf(0,lt-k*.08)*PI)*90),18-k*3,Color("ff9a4a"),.35-k*.07)
			else:at+=Vector2(randf_range(-1,1),randf_range(-1,1))*4*heat
			VfxArt.glow(self,at,30*sc+20*heat,Color("ff7a4a"),.4+.4*heat)
			UnitIcon.draw(self,Rect2(at-Vector2(26,26)*sc,Vector2(52,52)*sc),int(e.get("type",0)),1)
			draw_circle(at,24*sc,Color(1,.55,.25,.25+.45*heat))
		elif e.kind=="soul_wave":
			for k in range(2):
				var tk: float=clampf(t*1.3-k*.25,0,1)
				if tk>0 and tk<1:VfxArt.arc(self,e.point,float(e.radius)*(.15+.85*(1-pow(1-tk,2.4))),0,TAU,64,Color(Color("3fd6a0") if k==0 else Color("2f5fb0"),.9*(1-tk)),6*(1-tk)+1.5,true)
			VfxArt.glow(self,e.point,60*(1-t)+10,Color("8ff0d0"),.5*(1-t))
		elif ToonFx.draw(self,e,t):pass
		elif VfxArt.effect(self,e):pass
		else:draw_arc(e.point,radius,0,TAU,32,c,2)
		if e.kind not in ["parry_fail","hit","critical","projectile_hit","explosion","heal","parry_success","warrior_parry","clash","ultimate","transcendence","launch","reflect","shield_break","shield_hit","ult_flash","ult_release","ult_impact","ult_hit","chain_shock","light_pop","dark_pop","shock_stun","light_mark","dark_mark","hero_shock","hero_punch","hero_call","hero_grab","griffin_gust","targeted","slime_ring","soul_gather","soul_wave","flare_leap"] and not String(e.kind).begins_with("toon"):
			for i in range(4):
				var v:=Vector2.from_angle(i*TAU/4+float(e.age)*.7);VfxArt.star(self,e.point+v*radius,5,e.color,1-t)
		if e.kind=="echo_cast":
			MirrorView.begin(self,e.point.x);draw_string(ThemeDB.fallback_font,e.point+Vector2(-24,-56-t*18),"메아리",HORIZONTAL_ALIGNMENT_LEFT,-1,17,c);MirrorView.end(self)
		if e.kind in ["parry_success","warrior_parry","clash"]:
			MirrorView.begin(self,e.point.x);draw_string(ThemeDB.fallback_font,e.point+Vector2(-26,-50-t*18),("완벽 패링" if e.get("perfect",false) else {"parry_success":"패링","warrior_parry":"반격","clash":"상쇄"}[e.kind]),HORIZONTAL_ALIGNMENT_LEFT,-1,18,c);MirrorView.end(self)
	for n in numbers:
		MirrorView.begin(self,n.point.x)
		var prefix: String="+" if n.kind=="heal" else "흡수 " if n.kind=="shield" else ""
		var size: int=23 if n.kind=="critical" else 14 if n.kind=="status" else 18
		# 무한의 칼날: bigger gold criticals; 영겁의 갑주: a cracked number.
		if n.get("big",false):size=31
		# 카운터: a number a counter cut is smaller; small: summed 끈질긴 생명 heals.
		if n.get("counter",&"")!=&"" or n.get("small",false):size=maxi(12,size-4)
		var at: Vector2=n.point+Vector2(-14+(16 if n.kind=="status" else 0),-38-float(n.age)*42);var nc: Color=Color(n.color,1-clampf(float(n.age)/.9,0,1))
		var text: String=prefix+str(ceili(n.value))
		draw_string(ThemeDB.fallback_font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,nc)
		if not str(n.get("icon","")).is_empty():
			draw_circle(at+Vector2(-9,-size*.35),7.5,Color("2a2f3a",nc.a));ArenaIcon.draw(self,at+Vector2(-9,-size*.35),str(n.icon),12,Color(1,1,1,nc.a))
		if n.get("mark",false):
			var w: float=ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
			TrialArt.broken_shield(self,at+Vector2(w+9,-size*.35),13,Color(TrialArt.COUNTER_TINT.get(n.counter,Color.WHITE),nc.a))
		if n.get("cracked",false):draw_polyline(PackedVector2Array([at+Vector2(-2,-16),at+Vector2(8,-8),at+Vector2(4,-4),at+Vector2(16,2)]),Color(ArenaUI.GOLD,nc.a),2,true)
		MirrorView.end(self)
	if battle.transcendence!=null:
		var action: Dictionary=battle.transcendence.aim if not battle.transcendence.aim.is_empty() else battle.transcendence.cast
		if not action.is_empty():
			var caster=battle.find_actor(action.actor)
			if caster!=null:
				var direction:=Vector2.from_angle(action.angle)
				draw_rect(Rect2(0,0,map_side,map_side),Color(.08,.025,.14,.38))
				for i in range(24):
					var phase: float=fposmod(real_age*1.8+i*.117,1);var d:=Vector2.from_angle(i*2.399+real_age)
					draw_line(caster.position+d*(45+phase*150),caster.position+d*(40+phase*130),Color("dbacff",1-phase),2)
				VfxArt.glow(self,caster.position,150,Color("9a69ed"),.35)
				VfxArt.sigil(self,caster.position,85,real_age*3,Color("d4b5ff"),.8)
				VfxArt.ribbon(self,caster.position,140,action.angle-1.2,action.angle+.7,34,Color("d9a0ff"),.85)
				VisualShapes.streak(self,caster.position+direction*170,action.angle,340,18,Color("e5b9ff"),.6)
				draw_line(caster.position,caster.position+direction*310*caster.combat_scale(),Color("d6a6ff"),5)
				draw_arc(caster.position,40,0,TAU,32,Color("d6a6ff"),3)
	steel_fx.draw_world(self,battle,real_age)
	card_fx.draw(self,battle,real_age)
	CardFieldView.draw_focus(self,battle,board,real_age)
	draw_set_transform(Vector2.ZERO)
	if not battle.finished and not battle.trials.is_empty():trial_fx.draw_screen(self,rect)
	EnemyStrategyView.draw_badges(self,battle,parent_transform,board.strategy_actor_id,real_age)
	EnemyStrategyView.draw_detail(self,battle,rect,board.strategy_actor_id)
	if not external_kill_feed:_draw_kill_notices(rect)
	_draw_multi_kill(rect)
	if not battle.finished and EndgamePhase.active(battle):_draw_endgame(rect)
## 게임 종료 단계: red edges beating once a second, and its name with this second's damage.
func _draw_endgame(rect: Rect2) -> void:
	var beat: float=1-fposmod(battle.clock.elapsed-battle.endgame_at,1.0)
	var a: float=.3+.35*beat
	var edge: float=minf(rect.size.x,rect.size.y)*.08
	for i in range(4):
		var k: float=float(i+1)/4
		draw_rect(rect.grow(-edge*(1-k)),Color(1,.18,.25,a*(1-k)*.5),false,edge/4)
	var since: float=real_age-endgame_seen
	var size: int=18 if since>1.2 else int(18+10*(1-since/1.2))
	var text: String="게임 종료 단계 · 매초 최대 HP %d%%" % maxi(1,roundi(EndgamePhase.share(maxi(1,battle.endgame_ticks))*100))
	var at:=Vector2(rect.position.x,rect.position.y+rect.size.y*.16)
	draw_string_outline(ArenaUI.heading_font(),at,text,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,size,6,Color(0,0,0,.8))
	draw_string(ArenaUI.heading_font(),at,text,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,size,Color("ff8a96").lerp(Color.WHITE,beat*.4))
func _draw_kill_notices(rect: Rect2) -> void:
	if battle.clock.state!=BattleClock.State.NORMAL:return
	var width: float=minf(252,rect.size.x-16)
	for i in range(kill_notices.size()):
		var row: Dictionary=kill_notices[i];var alpha: float=clampf((3.2-float(row.age))/.45,0,1);var at:=rect.position+Vector2(rect.size.x-width-8,10+i*34)
		draw_style_box(ArenaUI.box(Color(.065,.105,.09,.93*alpha),Color(.6,.65,.49,.65*alpha)),Rect2(at,Vector2(width,29)))
		if row.source>=0:UnitIcon.draw(self,Rect2(at+Vector2(5,4),Vector2.ONE*21),row.source,alpha)
		draw_string(get_theme_default_font(),at+Vector2(31,19),row.source_name,HORIZONTAL_ALIGNMENT_LEFT,width*.4-25,11,Color("a9c9f0",alpha))
		ArenaIcon.draw(self,at+Vector2(width*.49,14),"battle",17,Color(1,1,1,alpha))
		draw_string(get_theme_default_font(),at+Vector2(width*.56,19),row.target_name,HORIZONTAL_ALIGNMENT_LEFT,width*.44-30,11,Color(ArenaUI.DANGER if row.team==battle.view_team else Color("f5c89a"),alpha))
		UnitIcon.draw(self,Rect2(at+Vector2(width-26,4),Vector2.ONE*21),row.target,alpha)
## HP bar (dark outlined well, bright team-colour fill, never smaller than ~28x4 screen px however
## far the board is scaled down) and the ultimate gauge under it. Drawn with the unit and again on
## the top overlay (BarOverlay) so effects never hide them. With `paint` off only the HP bar's rect
## comes back (the overlay paints the bars while the battle runs).
## The bars are nine-patches of one small atlas drawn in screen pixels, so every unit's bars go
## out in a single draw call. Each corner size has its own cell (radius r, 2r+2 wide with a 2px flat
## middle), so the corner slice holds the whole curve and the stretched middle is even.
static var _bar_box: StyleBoxTexture
const _BAR_CELLS = {3: Rect2(0, 0, 8, 8), 2: Rect2(9, 0, 6, 6), 1: Rect2(16, 0, 4, 4), 0: Rect2(3, 3, 2, 2)}
static func _round_box() -> StyleBoxTexture:
	if _bar_box==null:
		var img:=Image.create(20,8,false,Image.FORMAT_RGBA8)
		for r in [1,2,3]:
			var cell: Rect2=_BAR_CELLS[r]
			for y in range(int(cell.size.y)):
				for x in range(int(cell.size.x)):
					var d: float=Vector2(x+.5-clampf(x+.5,r,r+2),y+.5-clampf(y+.5,r,r+2)).length()
					img.set_pixel(int(cell.position.x)+x,y,Color(1,1,1,clampf(r+.5-d,0,1)))
		_bar_box=StyleBoxTexture.new();_bar_box.texture=ImageTexture.create_from_image(img)
	return _bar_box
func draw_bars(canvas: CanvasItem,u: BattleUnit,parent: Transform2D,paint: bool=true) -> Rect2:
	var at: Vector2=u.position;var radius: float=25*u.combat_scale();var color: Color=u.team_color()
	var px: float=1/maxf(.05,parent.get_scale().x);var has_ult: bool=u.data.ultimate_windup>=0
	# Laid out in whole screen pixels (never smaller than the board's 48 x 6) with the plate's corner
	# on the screen grid, so every edge stays crisp at any zoom: plate, HP, 1px gap, ultimate.
	var w: float=roundf(maxf(48/px,30));var hp_h: float=roundf(maxf(6/px,5));var ult_h: float=3.0
	var plate_h: float=2+hp_h+(1+ult_h if has_ult else 0)
	var corner: Vector2=(parent*(at+Vector2(0,-radius-6))-Vector2(w*.5+1,plate_h)).round()
	var hp_rect:=Rect2(parent.affine_inverse()*(corner+Vector2.ONE),Vector2(w,hp_h)*px)
	if not paint:return hp_rect
	var box: StyleBoxTexture=_round_box()
	# r in screen pixels from the plate's corner; m is the corner size.
	var round_rect:=func(r: Rect2,m: float,col: Color) -> void:
		if r.size.x<=0 or r.size.y<=0:return
		var k: int=mini(int(m),int(minf(r.size.x,r.size.y)*.5));box.region_rect=_BAR_CELLS[k];box.set_texture_margin_all(k);box.modulate_color=col;canvas.draw_style_box(box,Rect2(corner+r.position,r.size))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	# One plate in a dark tint of the team colour holds both bars.
	round_rect.call(Rect2(0,0,w+2,plate_h),3,Color.from_hsv(color.h,minf(1,color.s*.6+.15),.1,.92))
	var hp_frac: float=clampf(u.current_hp/u.max_hp,0,1)
	round_rect.call(Rect2(1,1,w,hp_h),2,Color("1a2232"))
	round_rect.call(Rect2(1,1,roundf(w*hp_frac),hp_h),2,color.lightened(.15))
	if has_ult:
		var gauge: float=clampf(u.ultimate_gauge/100,0,1)
		round_rect.call(Rect2(1,2+hp_h,w,ult_h),1,Color("1c2433"))
		round_rect.call(Rect2(1,2+hp_h,roundf(w*gauge),ult_h),1,Color("ffe28a") if gauge>=1 else Color("c49dff"))
	if u.shield_hp>0:
		round_rect.call(Rect2(1,-4,w,3).grow(1),2,Color(0,0,0,.6))
		round_rect.call(Rect2(1,-4,roundf(w*minf(1,u.shield_hp/100)),3),1,Color("7ddfff"))
	# Parry: a round mark right of the bars, filling as the cooldown runs, bright when ready.
	var pr: float=maxf(4,roundf(plate_h*.5));var pc: Vector2=corner+Vector2(w+3+pr,plate_h*.5)
	canvas.draw_circle(pc,pr+1,Color(0,0,0,.75))
	var left: float=clampf(u.parry_cooldown/maxf(.01,u.parry.cooldown_total),0,1)
	if left<=0:
		canvas.draw_circle(pc,pr,Color("8fe9ff"));canvas.draw_arc(pc,pr*.5,0,TAU,12,Color("ffffff"),maxf(1,pr*.3),true)
	else:
		canvas.draw_circle(pc,pr,Color("1c2433"))
		var pie:=PackedVector2Array([pc])
		for i in range(17):pie.append(pc+Vector2.from_angle(-PI/2+TAU*(1-left)*i/16.0)*pr)
		if left<1:canvas.draw_colored_polygon(pie,Color("4f8aa0"))
	canvas.draw_set_transform_matrix(parent)
	return hp_rect
## Above the HP bar: 출혈 stacks (left) and 치유불가 (right). On a 홀리우드 host the bar wears a
## Christmas garland with baubles and a small tree mark.
func draw_marks(c: CanvasItem,u: BattleUnit,bar: Rect2,parent: Transform2D) -> void:
	var px: float=1/maxf(.05,parent.get_scale().x);var s: float=maxf(7,8*px);var y: float=bar.position.y-s*1.25
	if u.state_value("parasitized")>0:
		var pts:=PackedVector2Array()
		for i in range(13):var x: float=bar.position.x+bar.size.x*i/12.0;pts.append(Vector2(x,bar.position.y-px+sin(i*PI/2)*s*.22))
		c.draw_polyline(pts,Color("2f7a32"),maxf(2,2.4*px),true)
		for i in range(4):c.draw_circle(pts[1+i*3],s*.24,[Color("e8443a"),Color("ffd36b"),Color("e8443a"),Color("7fd0ff")][i])
		var tr: Vector2=Vector2(bar.position.x+bar.size.x*.5,y-s*.1)
		c.draw_primitive(PackedVector2Array([tr+Vector2(0,-s),tr+Vector2(s*.7,s*.55),tr+Vector2(-s*.7,s*.55)]),PackedColorArray([Color("2f9a3e")]),PackedVector2Array())
		c.draw_rect(Rect2(tr+Vector2(-s*.15,s*.55),Vector2(s*.3,s*.3)),Color("6a4020"));c.draw_circle(tr+Vector2(0,-s),s*.2,Color("ffd36b"))
	var stacks: int=int(u.state_value("bleedStacks"))
	if stacks>0:
		var at: Vector2=Vector2(bar.position.x+s*.5,y)
		c.draw_circle(at+Vector2(0,s*.15),s*.42,Color("d23a4a"));c.draw_primitive(PackedVector2Array([at+Vector2(-s*.37,s*.08),at+Vector2(s*.37,s*.08),at+Vector2(0,-s*.6)]),PackedColorArray([Color("d23a4a")]),PackedVector2Array())
		var fs: int=roundi(maxf(11,11*px))
		c.draw_string_outline(ThemeDB.fallback_font,at+Vector2(s*.6,s*.45),str(stacks),HORIZONTAL_ALIGNMENT_LEFT,-1,fs,maxi(2,roundi(2*px)),Color(0,0,0,.85))
		c.draw_string(ThemeDB.fallback_font,at+Vector2(s*.6,s*.45),str(stacks),HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Color("ffd0d6"))
	if u.state_value("noHealUntil")>battle.clock.elapsed:
		var at: Vector2=Vector2(bar.end.x-s*.5,y);var r: float=s*.55
		c.draw_circle(at+Vector2(-r*.5,-r*.2),r*.6,Color("e84a5a"));c.draw_circle(at+Vector2(r*.5,-r*.2),r*.6,Color("e84a5a"))
		c.draw_primitive(PackedVector2Array([at+Vector2(-r*1.05,0),at+Vector2(r*1.05,0),at+Vector2(0,r*1.1)]),PackedColorArray([Color("e84a5a")]),PackedVector2Array())
		c.draw_line(at+Vector2(-r*1.2,-r*1.1),at+Vector2(r*1.2,r*1.2),Color("1a1020"),maxf(2.5,3*px),true);c.draw_line(at+Vector2(-r*1.2,-r*1.1),at+Vector2(r*1.2,r*1.2),Color("ffffff"),maxf(1.2,1.5*px),true)
class BarOverlay extends Control:
	var host
	func _ready() -> void:mouse_filter=Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	func _draw() -> void:
		if host==null or not is_instance_valid(host.battle) or host.board==null or host.battle.finished:return
		draw_set_transform_matrix(host.parent_transform)
		for u in host.battle.units:
			if u.alive and AttackVisuals.body_visible(u):
				var upright: Transform2D=MirrorView.upright(host.parent_transform,u.position.x);draw_set_transform_matrix(upright)
				host.draw_marks(self,u,host.draw_bars(self,u,upright),upright)
var bar_overlay: BarOverlay
## A struck unit jolts back along the hit, then rattles side to side and settles.
func _shake(id: int) -> Vector2:
	if not shakes.has(id):return Vector2.ZERO
	var s: Dictionary=shakes[id];var t: float=float(s.age)/float(s.life);var d: Vector2=s.dir
	var k: float=float(s.amp)*pow(1-t,2)
	return d*k*(1.0 if t<.15 else cos(t*40))+d.orthogonal()*k*.6*sin(t*55)
func _unit(u: BattleUnit,parent: Transform2D) -> void:
	var at: Vector2=u.position;var radius: float=25*u.combat_scale();var color: Color=u.team_color()
	var pose_override: Dictionary={}
	if weapon_releases.has(u.battle_id):
		var row: Dictionary=weapon_releases[u.battle_id]
		var t: float=clampf((battle.clock.elapsed-float(row.start))/float(row.life),0,1)
		var swing: float=1-pow(1-t,3)
		pose_override={"key":"0:basic","index":13+roundi(swing*11),"angle":row.angle,"weapon_scale":1.4,"swing":swing}
	CharacterPainter.draw_unit(self,u,parent,float(flashes.get(u.battle_id,0))/.15,pose_override,_shake(u.battle_id))
	_ability_state(u,parent)
	# HP bar: dark outlined well and bright team-colour fill, never smaller than ~28x4 screen px
	# however far the board is scaled down on a phone.
	var px: float=1/maxf(.05,parent.get_scale().x)
	var ult_h: float=maxf(3,2.5*px)
	# The bars and marks over the unit read the right way round on a mirrored picture.
	var upright: Transform2D=MirrorView.upright(parent,at.x);draw_set_transform_matrix(upright)
	var hp_rect: Rect2=draw_bars(self,u,upright,battle.finished)
	stance_marks.draw(self,u,hp_rect,px,real_age)
	draw_set_transform_matrix(parent)
	if u.data.ultimate_windup>=0 and u.ultimate_gauge>=100:VfxArt.glow(self,at+Vector2(0,-radius-6),30,Color("ffe28a"),.25+.15*sin(real_age*6),.2)
	if u.shield_hp>0:
		VfxArt.shield(self,at,radius+9,Color("7ddfff"),real_age)
	if u.invincible_remaining>0:
		VfxArt.glow(self,at,radius*1.8,Color("ffe4ab"),.2);VfxArt.sigil(self,at,radius+10,real_age,Color("ffe4ab"),.65)
	if u.parry_remaining>.8:VfxArt.glow(self,at+Vector2.from_angle(u.facing)*20,radius+12,Color("c2f5ff"),.28)
	var badges: Array[String]=[]
	if u.stun_remaining>0:badges.append("빙결" if u.state_value("frozenTime")>0 else "기절")
	if u.iron_defense_remaining>0:badges.append("철벽")
	if u.state_value("believerTime")>0:badges.append("신자 %d"%ceili(u.state_value("believerTime")))
	if u.hidden_from_enemies:badges.append("은신")
	if not u.duel.is_empty():badges.append("승부")
	if u.state_value("reloadRemaining")>0:badges.append("장전")
	if not u.frog_carrier.is_empty():badges.append("포획")
	if not u.puppet_control.is_empty():badges.append("조종")
	var unique: String=CharacterVisuals.active_badge(u)
	if not unique.is_empty() and unique not in badges:badges.append(unique)
	if not badges.is_empty():draw_set_transform_matrix(upright);draw_string(ThemeDB.fallback_font,Vector2(at.x-22,hp_rect.position.y-ult_h-3*px)," · ".join(badges),HORIZONTAL_ALIGNMENT_LEFT,-1,13,ArenaUI.GOLD);draw_set_transform_matrix(parent)
	if u.knockback_velocity.length()>80:
		var angle: float=u.knockback_velocity.angle()
		VfxArt.flare(self,at-Vector2.from_angle(angle)*25,angle,minf(50,u.knockback_velocity.length()*.12),color,.35)
	if not battle.finished and not u.ultimate.cast.is_empty():
		_ultimate_charge(u,at,parent)
		AbilityMotifs.draw(self,u,at,real_age,0)
		var area: Dictionary=u.ability.cast_area(u,u.ultimate.cast)
		if not area.is_empty():
			if area.get("shape","")=="path":draw_line(CharacterPersistence.vector(area.from),CharacterPersistence.vector(area.to),Color("ddaeff"),2)
			else:draw_arc(CharacterPersistence.vector(area.point),float(area.radius),0,TAU,48,Color("ddaeff"),2)
	if not u.lost_sword.is_empty() and not u.lost_sword.get("seized",false):draw_line(CharacterPersistence.vector(u.lost_sword.get("point",CharacterPersistence.point(at))),at,Color("ddd1ac"),1)
	if not u.saint_actor.is_empty():
		var saint=battle.find_actor(u.saint_actor)
		if saint!=null:draw_line(at,saint.position,Color(1,.8,.4,.2),1)
	if not u.cover_actor_id.is_empty():
		var covered=battle.find_actor(u.cover_actor_id)
		if covered!=null:draw_line(at,covered.position,Color(.4,.9,.8,.25),1)
	if camera.focus_remaining>0 and camera.focus_point.distance_to(at)<45:draw_arc(at,radius+17,0,TAU,40,Color("d4afff"),2)
	if board.selected_actor_id==u.actor_id():draw_arc(at,radius+13,0,TAU,40,ArenaUI.GOLD,2)

func _ability_state(u: BattleUnit,parent: Transform2D) -> void:
	var p: Vector2=u.position;var s: float=u.combat_scale();var c:=Color("f1d48f")
	if u.state_value("mirrorReflectTime")>0:
		VisualShapes.barrier(self,p,39*s,Color("c4f4f7"),real_age)
		# 반사: mirror shards orbit the warded unit, catching the light.
		for i in range(5):
			var at: Vector2=p+Vector2.from_angle(real_age*1.4+i*TAU/5)*48*s
			var sh:=PackedVector2Array([at+Vector2(0,-7)*s,at+Vector2(4,0)*s,at+Vector2(0,7)*s,at+Vector2(-4,0)*s])
			draw_colored_polygon(sh,Color("e8fbff",.55+.35*sin(real_age*6+i)));sh.append(sh[0]);draw_polyline(sh,Color("f6b5ec",.9),1.2,true)
	if u.state_value("paladinBlessingTime")>0:
		for i in range(4):ArenaIcon.draw(self,p+Vector2.from_angle(real_age+i*PI/2)*42*s,"heal",12,c)
	if u.state_value("bomberFuse",-1)>=0:
		var flame: Vector2=p+Vector2(5,-39)*s
		VisualShapes.streak(self,flame,-PI/2,20+sin(real_age*35)*7,9,Color("ffae68"))
	if u.data.type_id==6 and u.combat_state==CombatController.State.WINDUP:
		var progress: float=WeaponMotion.phase_progress(u)
		if u.combat.phase_time>=2:
			var dir:=Vector2.from_angle(u.combat.aim_angle)
			var tint:=Color("ffe6b3",.18+progress*.35) if progress>.9 else Color("b9835d",.18+progress*.35)
			if progress>.9:draw_line(p+dir*48,p+dir*1200,tint,3,VfxArt.aa)
			else:draw_dashed_line(p+dir*48,p+dir*1200,tint,1,8)
		for i in range(10):draw_rect(Rect2(p+Vector2(-25+i*5,-55),Vector2.ONE*4),Color("ffd69a") if i<progress*10 else Color("3d4038"))
	if u.data.type_id==32:
		# Oil gauge: a thin orange bar under the unit, dimmed while it is too low to spray.
		var oil: float=u.state_value("oil",FLAMETHROWER.OIL_MAX)/FLAMETHROWER.OIL_MAX
		draw_rect(Rect2(p+Vector2(-15,38)*s,Vector2(30,4)*s),Color("2a2320"))
		draw_rect(Rect2(p+Vector2(-15,38)*s,Vector2(30*oil,4)*s),Color("ff8a3d") if u.state_value("oil",FLAMETHROWER.OIL_MAX)>=FLAMETHROWER.OIL_START else Color("8a5a3b"))
	if u.data.type_id in [7,23,CharacterCatalog.SHOTGUN_MASTER]:
		var maximum: int=20 if u.data.type_id==23 else 2
		var ammo: int=int(u.state_value("ammo",maximum))
		for i in range(maximum):draw_rect(Rect2(p+Vector2(-maximum*1.5+i*3,38)*s,Vector2(2,4)*s),c if i<ammo else Color("39463b"))
		if u.state_value("reloadRemaining")>0:
			var progress: float=clampf(1-u.state_value("reloadRemaining")/(3.5 if u.data.type_id==CharacterCatalog.SHOTGUN_MASTER else 4.0),0,1)
			draw_arc(p,37*s,-PI/2,-PI/2+maxf(.001,progress*TAU),32,Color("e4bc73"),3)
	var shock: int=int(u.state_value("shockStacks"))
	for i in range(mini(ElementEffects.SHOCK_STACKS,shock)):
		var point: Vector2=p+Vector2.from_angle(-PI/2+(i-2)*.45)*35*s
		VisualShapes.streak(self,point,PI/2,10*s,4*s,Color("93dcff"),.85)
	if u.data.type_id==5 and u.combat_state==CombatController.State.ACTIVE and is_instance_valid(u.combat.healing_target):
		var patient: BattleUnit=u.combat.healing_target
		draw_line(p,patient.position,Color("c5f4e5",.35*(1-WeaponMotion.phase_progress(u))),3,true)
	if not u.puppet_control.is_empty():
		var cross: Vector2=p+Vector2(0,-48)*s
		draw_line(cross-Vector2(12,0)*s,cross+Vector2(12,0)*s,Color("ffe6ee"),4*s)
		draw_line(cross-Vector2(0,8)*s,cross+Vector2(0,8)*s,Color("ffe6ee"),4*s)
	if not u.duel.is_empty() and u.alive:_rps_hands(u,p,maxf(s,1.0))
	if u.state_value("frenzyTime")>0 and u.alive:
		# 광란: a pulsing red aura, an anger mark and wild red eyes over the head.
		var pulse: float=.5+.5*sin(real_age*12)
		VfxArt.glow(self,p,44*s,Color("ff3a3a"),.3+.15*pulse)
		VfxArt.arc(self,p,(32+3*pulse)*s,0,TAU,40,Color(Color("ff4a4a"),.8),2.5,VfxArt.aa)
		var mark: Vector2=p+Vector2(18,-44)*s
		for k in range(4):
			var d: Vector2=Vector2.from_angle(k*PI*.5+PI*.25);draw_line(mark+d*3,mark+d*(9+2*pulse),Color("ff3a3a"),3,VfxArt.aa)
	if u.state_value("suppressTime")>0 and u.alive:
		var drip: float=fmod(real_age*1.5,1.0)
		draw_circle(p+Vector2(-14,-30+drip*30)*s,3*(1-drip)+1.5,Color(Color("b07cff"),.8*(1-drip)))
	if u.data.type_id==43 and u.alive:
		# 팽이: spinning wind arcs round the body; red-hot while 폭주 회전 lasts.
		var hot: bool=u.state_value("topBoost")>0;var spin: float=real_age*(26 if hot else 16)
		if hot:VfxArt.glow(self,p,46*s,Color("ff8a4a"),.35+.1*sin(real_age*20))
		for k in range(3):
			var turn: float=spin+k*TAU/3;VfxArt.arc(self,p,(30+k*5)*s,turn,turn+1.6,14,Color("ffb070" if hot else "e8fff6",.75-.2*k),3-k*.6,VfxArt.aa)
	if u.character_specific_state.has("bountyBy") and u.alive:
		# 현상금: a gold crosshair with a coin over the bountied unit.
		var mark: Vector2=p+Vector2(0,-58)*s;var pulse: float=1+.08*sin(real_age*5)
		VfxArt.arc(self,mark,11*pulse,0,TAU,24,Color("ffcf6e"),2,VfxArt.aa)
		for k in range(4):
			var arm: Vector2=Vector2.from_angle(k*PI*.5);draw_line(mark+arm*7,mark+arm*15*pulse,Color("ffcf6e"),2,VfxArt.aa)
		draw_circle(mark,4.5,Color("ffd65c"));MirrorView.begin(self,mark.x);draw_string(ThemeDB.fallback_font,mark+Vector2(-3,4),"$",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("6b4a10"));draw_set_transform_matrix(parent)
	if not u.lost_sword.is_empty() and not u.lost_sword.get("seized",false):
		var at: Vector2=CharacterPersistence.vector(u.lost_sword.get("point",CharacterPersistence.point(p)))
		# The same greatsword it swings, lying where it landed (spinning while still in flight).
		var spin: float=float(u.lost_sword.get("rotation",0))
		draw_set_transform_matrix(parent*Transform2D(0,Vector2(1,.35),0,at+Vector2(0,10*s)));draw_circle(Vector2.ZERO,40*s,Color(0,0,0,.18));draw_set_transform_matrix(parent)
		if not WeaponMotion.draw_loose(self,u.data.type_id,parent*Transform2D(spin,Vector2.ONE*s*float(u.lost_sword.get("sizeBoost",1)),0,at)):
			VisualShapes.streak(self,at,-.65,90*s,18*s,Color("e5d3b3"));draw_line(at+Vector2(-17,17),at+Vector2(2,36),Color("9c7149"),5)
		draw_set_transform_matrix(parent)
	if not u.puppet_control.is_empty():
		for i in range(3):draw_line(p+Vector2((i-1)*12,-30)*s,p+Vector2((i-1)*23,-77)*s,Color("dca2e1"),1.5)
	
	_new_character_state(u,p,s)
	hunter_fx.draw_unit(self,battle,u,p,s,real_age)
	steel_fx.draw_unit(self,battle,u,p,s,real_age)
	_ult_empowered(u,p,s)
	item_fx.draw_unit(self,u,p,s)
	if u.state_value("sporeTime")>0:_spore_pod(u,p,s)

## 악몽 포자 over its host: a green pod of light on the unit that swells from a speck to cover it,
## more spore lights circling it and a faster beat as it nears waking (light only).
func _spore_pod(u: BattleUnit,p: Vector2,s: float) -> void:
	var sg: float=clampf(1-u.state_value("sporeTime")/NightmareCatcherAbility.SPORE_TIME,0,1)
	var sb: float=.5+.5*sin(real_age*(4+16*sg));var at: Vector2=p+Vector2(18,-18)*s*(1-.6*sg)
	var grow: float=(1+.12*sb*sg)*s
	VfxArt.glow(self,at,(18+46*sg)*grow,Color("3fd07a"),.6+.3*sb)
	VfxArt.glow(self,at,(10+26*sg)*grow,Color("7dffaa"),.8+.2*sb)
	var pods: int=3+int(9*sg)
	for i in range(pods):
		var pa: float=i*TAU/pods+real_age*(.6+sg)
		VfxArt.glow(self,at+Vector2(cos(pa),sin(pa)*.7)*(12+22*sg)*s,(5+5*sg)*s,Color("c8ffd8"),.7+.3*sb)
	VfxArt.glow(self,at,(6+12*sg)*grow,Color("f4fff8"),1)
	if sg>.8:VfxArt.glow(self,p,(40+30*sg)*s,Color("9affc0"),(sg-.8)*5*(.35+.4*sb))

const MAGNET_N:=Color("ff5a6a")
const MAGNET_S:=Color("5aa8ff")
func _new_character_state(u: BattleUnit,p: Vector2,s: float) -> void:
	# 말뚝 tether: rope to the stake and the allowed circle.
	if u.state_value("tetherTime")>0:
		var stake: Vector2=CharacterPersistence.vector(u.character_specific_state.get("tetherPoint",CharacterPersistence.point(p)))
		VfxArt.arc(self,stake,u.state_value("tetherRadius",BindingController.TETHER_RADIUS),0,TAU,40,Color("c9a06b",.35),2,VfxArt.aa)
		draw_line(stake,p,Color("d8b98a",.8),2,VfxArt.aa)
		draw_rect(Rect2(stake-Vector2(4,14),Vector2(8,18)),Color("8a6440"));draw_rect(Rect2(stake-Vector2(6,16),Vector2(12,4)),Color("e8c48f"))
	# 자석 cast: a spinning red/blue ring on the magnet and current to both targets.
	if u.state_value("magnetCastFx")>0:
		var k: float=1-u.state_value("magnetCastFx")/.7;var r: float=(26+70*k)*s;var spin: float=real_age*7
		VfxArt.arc(self,p,r,spin,spin+PI,24,Color(MAGNET_N,1-k),5*(1-k)+1,VfxArt.aa)
		VfxArt.arc(self,p,r,spin+PI,spin+TAU,24,Color(MAGNET_S,1-k),5*(1-k)+1,VfxArt.aa)
		draw_circle(p,(30+30*k)*s,Color(1,.9,1,.25*(1-k)))
		for id in u.character_specific_state.get("magnetTargets",[]):
			var t=battle.find_actor(str(id))
			if t!=null and k<.6:VisualShapes.bolt(self,p,t.position,Color("ffe6ff",1-k/.6),real_age*25,3)
	# 자석 link: bowed field lines from N to S with sparks running along them, a bright current,
	# glowing N/S marks over each head and a pole ring at the feet.
	if u.state_value("magnetTime")>0:
		var pole: String=str(u.character_specific_state.get("magnetPole",""))
		var tint:=MAGNET_N if pole=="N" else MAGNET_S
		var partner=battle.find_actor(str(u.character_specific_state.get("magnetPartner","")))
		var pulse: float=.5+.5*sin(real_age*8)
		if pole=="N" and partner!=null:
			var q: Vector2=partner.position;var axis: Vector2=q-p
			var side: Vector2=axis.orthogonal().normalized() if axis.length()>1 else Vector2.UP
			var pulling: bool=u.state_value("magnetPull")>0
			for k in [-1.0,-.45,.45,1.0]:
				var bow: float=k*clampf(axis.length()*.22,16,80)*(1.0 if pulling else .5)
				var pts:=PackedVector2Array();var cols:=PackedColorArray()
				for i in range(17):
					var f: float=i/16.0
					pts.append(p.lerp(q,f)+side*bow*sin(f*PI));cols.append(Color(MAGNET_N.lerp(MAGNET_S,f),.5))
				draw_polyline_colors(pts,cols,2.0,true)
				for j in range(2):
					var f: float=fposmod(real_age*(1.6 if pulling else .7)+k*.37+j*.5,1.0)
					draw_circle(p.lerp(q,f)+side*bow*sin(f*PI),2.5+pulse,Color(1,1,1,.85))
			VisualShapes.bolt(self,p,q,Color("fff0f4"),real_age*20,3.5 if pulling else 2)
		VfxArt.arc(self,p,(30+3*pulse)*s,real_age*3,real_age*3+TAU,32,Color(tint,.7),2.5,VfxArt.aa)
		draw_circle(p+Vector2(0,-50)*s,15+4*pulse,Color(tint,.25))
		draw_circle(p+Vector2(0,-50)*s,10,Color(tint,.95));VfxArt.arc(self,p+Vector2(0,-50)*s,10,0,TAU,20,Color(1,1,1,.8),1.5,VfxArt.aa)
		MirrorView.begin(self,p.x);draw_string(ThemeDB.fallback_font,p+Vector2(-5,-45)*s,pole,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color.WHITE);MirrorView.end(self)
	if u.state_value("magnetShockFx")>0:
		for i in range(4):VisualShapes.bolt(self,p+Vector2.from_angle(i*TAU/4+real_age*9)*38*s,p,MAGNET_N.lerp(MAGNET_S,i%2),real_age*30+i,2.5)
		draw_circle(p,26*s,Color(1,.95,1,.3*u.state_value("magnetShockFx")/.6))
	# 자석 slam: a white flash, a red/blue shock ring and sparks bursting out.
	if u.state_value("magnetSlamFx")>0:
		var k: float=1-u.state_value("magnetSlamFx")/.45
		draw_circle(p,(22+40*k)*s,Color(1,1,1,.45*(1-k)))
		VfxArt.arc(self,p,(26+90*k)*s,0,PI,24,Color(MAGNET_N,1-k),5*(1-k)+1,VfxArt.aa)
		VfxArt.arc(self,p,(26+90*k)*s,PI,TAU,24,Color(MAGNET_S,1-k),5*(1-k)+1,VfxArt.aa)
		for i in range(8):
			var dir:=Vector2.from_angle(i*TAU/8+.3)
			draw_line(p+dir*(20+60*k)*s,p+dir*(34+90*k)*s,Color(1,.95,.8,1-k),3*(1-k)+1,VfxArt.aa)
	# 마나 소환수 파동: mana ripples keep rolling out of it; faster and brighter while it dives.
	if u.data.type_id==CharacterCatalog.MANA_FAMILIAR and u.alive:
		var dive: bool=u.state_value("manaDive")>0;var rate: float=2.6 if dive else 1.1
		var charge: float=clampf(u.state_value("manaShots")/5.0,0,1)
		for w in range(3):
			var k: float=fmod(real_age*rate+w/3.0,1.0)
			VfxArt.arc(self,p,(18+(46 if dive else 34)*k)*s,0,TAU,28,Color(Color("8fc8ff").lerp(Color("e8f6ff"),charge),(1-k)*(.75 if dive else .4)),(3 if dive else 2)*(1-k)+1,VfxArt.aa)
		VfxArt.glow(self,p,(30+14*charge)*s,Color("6fb4ff"),.18+.25*charge+(.25 if dive else 0))
	# 굴절 거울 너머 / 전이: a rainbow beam split like light through a prism between the old and
	# new spot, a gem flash at each end.
	if u.state_value("refractFx")>0:
		var from: Vector2=CharacterPersistence.vector(u.character_specific_state.get("refractFrom",CharacterPersistence.point(p)))
		var a: float=u.state_value("refractFx")/.8;var line: Vector2=p-from;var nn: Vector2=line.normalized().orthogonal() if line.length()>1 else Vector2.UP
		draw_line(from,p,Color("f4fdff",.85*a),8*a+1,VfxArt.aa)
		for c in range(AttackVisuals.PRISM.size()):
			var off: Vector2=nn*(c-2.5)*7*a
			draw_line(from+off*.2,p+off,Color(AttackVisuals.PRISM[c],.6*a),3*a+1,VfxArt.aa)
		for i in range(7):VfxArt.star(self,from.lerp(p,(i+.5)/7.0)+nn*sin(real_age*10+i)*10,7*a+2,AttackVisuals.PRISM[i%AttackVisuals.PRISM.size()],a,real_age*4+i)
		for end in [from,p]:
			VfxArt.glow(self,end,48*a*s,Color("cdefff"),.5*a)
			var gem:=PackedVector2Array();var r: float=(18+22*(1-a))*s
			for k in range(6):gem.append(end+Vector2.from_angle(real_age*3+k*TAU/6)*r*(1.0 if k%2==0 else .6))
			gem.append(gem[0]);draw_polyline(gem,Color(1,1,1,a),2.5*a+1,true)
	# 굴절 은신: faint rainbow glints drift round the hidden gem-mage.
	if u.data.type_id==28 and u.alive and u.hidden_from_enemies:
		for i in range(4):
			var g: float=real_age*1.6+i*1.57
			VfxArt.star(self,p+Vector2(cos(g)*30,sin(g*1.3)*22-20)*s,4*s,AttackVisuals.PRISM[(i*2)%AttackVisuals.PRISM.size()],.35+.3*sin(real_age*5+i),real_age*2+i)
	# 배달부 parcel: on the ground, or carried overhead.
	if u.data.type_id==29 and u.alive:
		var parcel: Dictionary=u.character_specific_state.get("parcel",{})
		if not parcel.is_empty():
			var at: Vector2=p+Vector2(0,-46)*s if parcel.get("held",false) else Vector2(float(parcel.x),float(parcel.y))
			if not parcel.get("held",false):draw_circle(at,18+sin(real_age*5)*3,Color("ffe08a",.18))
			draw_rect(Rect2(at-Vector2(10,8),Vector2(20,16)),Color("c08a4a"));draw_rect(Rect2(at-Vector2(2,8),Vector2(4,16)),Color("ffe08a"))
			draw_rect(Rect2(at-Vector2(10,8),Vector2(20,16)),Color("5a3a1e"),false,1.5)
	# 빙결: frost pips over the head; a block of ice while frozen.
	var frost: int=int(u.state_value("frostStacks"))
	if frost>0:
		for i in range(10):
			var a: float=-PI*.8+i*PI*.6/9
			VfxArt.arc(self,p,34*s,a,a+.05,2,Color("bfeaff") if i<frost else Color("2a3a48"),4,VfxArt.aa)
	if u.state_value("frozenTime")>0:
		var k: float=clampf(u.state_value("frozenTime")/4.0,0,1)
		var block:=Rect2(p-Vector2(27,30)*s,Vector2(54,56)*s)
		draw_rect(block,Color("9fdcff",.38));draw_rect(block,Color("e6f8ff",.85),false,2)
		draw_line(block.position+Vector2(6,6)*s,block.position+Vector2(20,22)*s,Color(1,1,1,.7),2)
		draw_line(block.position+Vector2(36,10)*s,block.position+Vector2(46,4)*s,Color(1,1,1,.5),2)
		VfxArt.glow(self,p,40*s,Color("9fdcff"),.15+.1*k)
	_element_status(u,p,s)
	_hero_state(u,p,s)
	# 빙결술사 storm drifting across the field.
	if u.data.type_id==31 and u.alive and u.character_specific_state.has("storm"):_frost_storm(u)
	# 화염방사기 spraying: a flickering stream of flame from the nozzle.
	if u.data.type_id==32 and u.alive and u.combat_state==CombatController.State.ACTIVE and u.state_value("oil")>=1:_flame_stream(u)
	# Delivered buff: the gift icon rising over the recipient.
	if u.state_value("deliveryFx")>0:
		var kind: String=str(u.character_specific_state.get("deliveryKind","heal"))
		var t: float=1-u.state_value("deliveryFx")/1.2
		var icon: String={"heal":"heal","power":"fang","charge":"status/shock","shield":"status/shield"}.get(kind,"heal")
		ArenaIcon.draw(self,p+Vector2(0,-58-t*22)*s,icon,18,Color({"heal":"8ff0a4","power":"ff9a7a","charge":"9fd8ff","shield":"7ddfff"}.get(kind,"ffffff"),1-t))
## 히어로: a golden barrier on the ally being rescued, speed lines and afterimages while it flies,
## and during the ultimate the grip on the held enemy and the fist drawn back gathering power.
func _hero_state(u: BattleUnit,p: Vector2,s: float) -> void:
	if not u.hero_rescue_owner.is_empty():
		VfxArt.glow(self,p,52*s,Color("ffd27a"),.35+.1*sin(real_age*10))
		VisualShapes.barrier(self,p,40*s,Color("ffd284"),real_age)
	if u.data.type_id!=17 or not u.alive:return
	if u.is_dashing() and u.velocity.length()>120:
		var dir: Vector2=u.velocity.normalized();var side: Vector2=dir.orthogonal()
		for i in range(4):draw_circle(p-dir*(22+i*22)*s,(22-i*4)*s,Color("ffd27a",.22-i*.05))
		for i in range(7):
			var off: float=(i-3)*9*s;var len: float=(50+VisualParticles.noise(i*7.1+floorf(real_age*30))*60)*s
			draw_line(p-dir*28*s+side*off,p-dir*(28*s+len)+side*off,Color("fff4dd",.75),2,VfxArt.aa)
		VfxArt.glow(self,p+dir*14*s,34*s,Color("ffd27a"),.28)
	var cast: Dictionary=u.ultimate.cast
	if cast.get("phase","")=="punch" and float(cast.get("punch_time",0))<FIST_CHARGE_END:
		var k: float=clampf((float(cast.get("punch_time",0))-.14)/.5,0,1);var dir:=Vector2.from_angle(float(cast.get("angle",u.facing)))
		var fist: Vector2=p-dir*(24+24*k)*s+dir.orthogonal()*10*s
		var shake:=Vector2(sin(real_age*90),cos(real_age*77))*2.5*k
		VfxArt.glow(self,fist+shake,(22+46*k)*s,Color("ffb347"),.45+.5*k)
		for i in range(8):
			var a: float=i*TAU/8+real_age*3;var phase: float=fposmod(real_age*2.4+i*.125,1.0)
			var from: Vector2=fist+Vector2.from_angle(a)*(72*(1-phase)+14)*s
			draw_line(from,from.lerp(fist,.35),Color("ffe1a0",.85*k*(1-phase)),2,VfxArt.aa)
		VfxArt.arc(self,fist+shake,(14+10*k)*s,0,TAU,24,Color("fff4dd",.4+.5*k),2+2*k,VfxArt.aa)
		draw_circle(fist+shake,13*s,Color("f2c27a"));draw_circle(fist+shake,13*s*.55,Color("ffe9c0"))
		for i in range(3):draw_line(fist+shake+dir*6*s+dir.orthogonal()*(i-1)*4*s,fist+shake+dir*10*s+dir.orthogonal()*(i-1)*4*s,Color("8a5a2a"),2,VfxArt.aa)
		var held=battle.find_actor(str(cast.get("target","")))
		if held!=null and held.alive and k>0:
			for i in range(2):
				var g: Vector2=held.position+(u.position-held.position).normalized()*18*s+dir.orthogonal()*(i*2-1)*14*s
				VfxArt.arc(self,g,6*s,0,TAU,12,Color("ffd27a",.9),3,VfxArt.aa)
## Rising flames and smoke while burning, dark-green and violet plumes while poisoned, violet smoke
## while eroded, frost glints while frostbitten. Emitters run on battle time.
func _status_emitters(dt: float) -> void:
	if dt<=0 or not is_instance_valid(battle):return
	for u in battle.units:
		if not u.alive or (u.character_specific_state.is_empty() and u.data.type_id!=17):continue
		var clock: Dictionary=emit_clock.get(u.battle_id,{})
		var s: float=u.combat_scale();var p: Vector2=u.position
		if u.data.type_id==17 and u.is_dashing() and u.velocity.length()>120:
			var dust: float=float(clock.get("dash",0.0))+dt
			while dust>=.035:
				dust-=.035;particles.burst(p-u.velocity.normalized()*20*s,Color("6b5a4a"),1,50,u.velocity.angle()+PI,"smoke",false)
			clock["dash"]=dust
		if u.character_specific_state.has("snowball"):
			var ball: Dictionary=u.character_specific_state.snowball;var bdir: Vector2=Vector2.from_angle(float(ball.angle))
			var spray: float=float(clock.get("snow",0.0))+dt
			while spray>=.03:
				spray-=.03;var bp: Vector2=Vector2(float(ball.x),float(ball.y))-bdir*30*s
				particles.burst(bp+bdir.orthogonal()*(VisualParticles.noise(real_age*53+spray)-.5)*50*s,Color("ffffff"),1,120,bdir.angle()+PI,"smoke",false)
				particles.burst(bp,Color("eaf6ff"),1,180,bdir.angle()+PI+(VisualParticles.noise(real_age*31)-.5),"shard",false)
			clock["snow"]=spray
		if u.data.type_id==CharacterCatalog.RADISH and RadishAbility.under(u):
			# 파고들기: earth thrown up as it digs in, clods flung aside as it runs along like a mole,
			# a fast fountain as it churns under the spot before it bursts out.
			var mc: float=u.state_value("mooClock");var churn: bool=u.state_value("mooArrive")>0
			var run: float=(Vector2(u.state_value("mooX"),u.state_value("mooY"))-Vector2(u.state_value("mooFromX"),u.state_value("mooFromY"))).angle()
			var every: float=.02 if churn else (.03 if mc<RadishAbility.SINK else .04)
			var clod: float=float(clock.get("moo",0.0))+dt
			while clod>=every:
				clod-=every;var nz: float=VisualParticles.noise(real_age*37+clod*11);var side: float=1.0 if VisualParticles.noise(real_age*53+clod*7)>.5 else -1.0
				var col: Color=Color("5a3a24") if nz>.5 else Color("8a6a4a")
				if churn:particles.burst(p,col,2,260+120*nz,-PI*.5+(nz-.5)*2.2,"shard",false)
				elif mc<RadishAbility.SINK:particles.burst(p,col,1,200,-PI*.5+(nz-.5)*2.6,"shard",false)
				else:particles.burst(p-Vector2.from_angle(run)*12*s,col,1,150+80*nz,run+PI+side*(.9+nz*.6),"shard",false)
			clock["moo"]=clod
		if u.data.type_id==42:
			var dust: float=float(clock.get("santa",0.0))+dt
			var away: float=u.state_value("santaAway")
			while dust>=(.04 if away>0 else .45):
				dust-=.04 if away>0 else .45
				if away>0:
					# Stardust and snow shaken loose from the sleigh as it passes.
					var q: Vector2=sleigh_point(clampf(u.state_value("santaClock")/SANTA_AWAY,0,1))+Vector2(-110,20)
					particles.burst(q,Color("ffd65c"),1,90,PI*.5,"spark",false);particles.burst(q+Vector2(30,0),Color("ffffff"),1,60,PI*.5,"mote",false)
				else:
					# 전설: a faint drift of gold and snow around Santa.
					var n: float=VisualParticles.noise(real_age*41+u.battle_id)
					particles.burst(p+Vector2((n-.5)*44*s,-20*s),Color("ffd65c") if n>.5 else Color("ffffff"),1,30,-PI/2,"mote",false)
			clock["santa"]=dust
		var burn: float=u.state_value("burnStacks")
		for row in [["flame",burn>0 and not use_shader_fx,.07/(1+burn*.08)],["smoke",burn>0,.18],["poison",u.state_value("poisonStacks")>0,.11],["erosion",u.state_value("erosionTime")>0,.1],["frost",u.state_value("frostbiteTime")>0,.22]]:
			if not row[1]:clock.erase(row[0]);continue
			var t: float=float(clock.get(row[0],row[2]))+dt
			while t>=row[2]:
				t-=row[2]
				var n: float=VisualParticles.noise(real_age*97+u.battle_id*13+t);var x: float=(n-.5)*36*s
				match row[0]:
					"flame":particles.burst(p+Vector2(x,10*s),Color("ff7a2e"),1,70*s,-PI/2,"flame",false)
					"smoke":particles.burst(p+Vector2(x*.6,-24*s),Color("3a3432"),1,40*s,-PI/2,"plume",false)
					"poison":
						particles.burst(p+Vector2(x,8*s),Color("2e7a22") if n<.55 else Color("7a3aa8"),1,42*s,-PI/2,"plume",false)
						if n>.75:particles.burst(p+Vector2(x,0),Color("a6f07a"),1,40*s,-PI/2,"mote",false)
					"erosion":
						particles.burst(p+Vector2(x,6*s),Color("2a1840") if n<.6 else Color("6b3fb0"),1,46*s,-PI/2,"plume",false)
						if n>.7:particles.burst(p+Vector2(x,-6*s),Color("c9a6ff"),1,50*s,-PI/2,"mote",false)
					"frost":particles.burst(p+Vector2(x,-10*s),Color("e6f8ff"),1,40*s,-PI/2,"mote",false)
			clock[row[0]]=t
		emit_clock[u.battle_id]=clock
## An orb of light (heal) or darkness (empower) flies on a bent path from a struck enemy to an ally.
func _orb(from: Vector2,actor: String,kind: String) -> void:
	if orbs.size()>=48:orbs.pop_front()
	orbs.append({"from":from,"to":from,"actor":actor,"age":0.0,"life":.6 if kind=="light_orbs" else .7,"dark":kind=="dark_pop","big":kind!="light_orbs","bend":(1 if orbs.size()%2==0 else -1)*(.5+VisualParticles.noise(real_age*31+orbs.size())*.5),"trail":[]})
func _orb_point(o: Dictionary,t: float) -> Vector2:
	var from: Vector2=o.from;var to: Vector2=o.to;var k: float=t*t*(3-2*t)
	var mid: Vector2=(from+to)*.5+(to-from).orthogonal()*float(o.bend)*.45+Vector2(0,-50)
	return from.lerp(mid,k).lerp(mid.lerp(to,k),k)
func _advance_orbs(dt: float) -> void:
	for o in orbs.duplicate():
		o.age=float(o.age)+dt
		var u=battle.find_actor(String(o.actor)) if is_instance_valid(battle) else null
		if u!=null:o.to=u.position
		var t: float=clampf(float(o.age)/float(o.life),0,1);var at: Vector2=_orb_point(o,t)
		o.trail.append(at)
		if o.trail.size()>9:o.trail.pop_front()
		var tint: Color=Color("a777ff") if o.dark else Color("ffe59a")
		if VisualParticles.noise(real_age*53+float(o.age)*7)>.6:particles.burst(at,tint,1,40,0,"mote",false)
		if t>=1:
			orbs.erase(o)
			add_effect("orb_land",o.to,tint,30 if o.big else 20,.45)
			particles.burst(o.to,tint,14 if o.big else 8,160,0,"shard" if o.dark else "heal",true)
func _draw_orbs() -> void:
	for o in orbs:
		var t: float=clampf(float(o.age)/float(o.life),0,1);var at: Vector2=_orb_point(o,t)
		var tint: Color=Color("a777ff") if o.dark else Color("ffe59a");var core: Color=Color("2a1048") if o.dark else Color.WHITE
		var r: float=9.0 if o.big else 6.5
		var trail: Array=o.trail
		for i in range(1,trail.size()):draw_line(trail[i-1],trail[i],Color(tint,float(i)/trail.size()*.7),r*float(i)/trail.size()*1.3,true)
		VfxArt.glow(self,at,r*4.5,tint,.85)
		draw_circle(at,r,tint);draw_circle(at,r*.55,core)
		if not o.dark:VfxArt.star(self,at,r*1.6,Color.WHITE,.9,real_age*4)
		else:VfxArt.arc(self,at,r*1.4,real_age*6,real_age*6+2.2,8,Color("e0ccff",.9),1.5,VfxArt.aa)
## Element statuses (ElementEffects): an aura for burning / poison / erosion / frostbite / headwind,
## marks over the head, and a row of small counted badges under the unit.
func _element_status(u: BattleUnit,p: Vector2,s: float) -> void:
	if u.character_specific_state.is_empty() or not u.alive:return
	var flicker: float=.5+.5*sin(real_age*9+u.battle_id)
	if u.state_value("burnStacks")>0:
		VfxArt.glow(self,p,44*s,Color("ff6a1e"),.32+.14*flicker)
		VfxArt.glow(self,p+Vector2(0,-14)*s,26*s,Color("ffc061"),.22+.1*flicker)
	if u.state_value("poisonStacks")>0:
		VfxArt.glow(self,p,40*s,Color("3f7a2c"),.28+.08*flicker)
		VfxArt.glow(self,p+Vector2(8,-8)*s,24*s,Color("6b3a8f"),.2)
	if u.state_value("frostbiteTime")>0:
		for i in range(6):
			var a: float=i*TAU/6+real_age*.6
			draw_line(p+Vector2.from_angle(a)*27*s,p+Vector2.from_angle(a)*33*s,Color("d9f4ff",.8),2,VfxArt.aa)
	if u.state_value("headwindTime")>0:
		for i in range(2):
			var a: float=-real_age*5+i*PI
			VfxArt.arc(self,p,(31+i*4)*s,a,a+1.4,10,Color("e8f3f0",.55),2,VfxArt.aa)
	if u.state_value("windStacks")>0:
		var n: int=mini(int(u.state_value("windStacks")),5)
		for i in range(n):
			var a: float=real_age*4+i*TAU/n
			VfxArt.arc(self,p+Vector2.from_angle(a)*30*s,5*s,a,a+2.4,6,Color("9ff0d8",.85),2,VfxArt.aa)
	if u.state_value("erosionTime")>0:
		VfxArt.glow(self,p,44*s,Color("4a2290"),.38+.12*flicker)
		for i in range(3):
			var a: float=-real_age*2.4+i*TAU/3
			VfxArt.arc(self,p,34*s,a,a+.9,10,Color("c9a6ff",.75),2.5,VfxArt.aa)
	# 둔화: a sluggish lavender ring at the feet.
	if u.state_value("slowTime")>0:
		VfxArt.ellipse(self,p+Vector2(0,22*s),26*s,.35,Color("c9b8ff",.8),2.5)
	# 촉진: yellow sparks circling the unit.
	if u.state_value("quickenTime")>0:
		for i in range(3):
			var a: float=real_age*6+i*TAU/3
			VfxArt.arc(self,p,32*s,a,a+.7,8,Color("ffe94a",.85),2.5,VfxArt.aa)
	# 천둥 방패: while charging 짜릿한 힘!, sparks gather inward and the glow grows.
	var thunder: float=u.state_value("thunderCharge")
	if thunder>0:
		VfxArt.glow(self,p,(40+60*thunder)*s,Color("ffe94a"),.25+.35*thunder)
		for i in range(6):
			var a: float=real_age*4+i*TAU/6;var rr: float=(90-60*fmod(real_age*.9+i/6.0,1.0))*s
			VfxArt.arc(self,p,rr,a,a+.6,8,Color("fff6b0",.75),2.5,VfxArt.aa)
	# 빙하 골렘: a frosty ring at its feet; while charging, vapour spirals inward and the glow grows.
	if u.data.type_id==39:
		# Cold mist at the feet with snowflakes drifting around.
		VfxArt.glow(self,p+Vector2(0,10*s),70*s,Color("cfeeff"),.18)
		VfxArt.ellipse(self,p+Vector2(0,22*s),40*s,.35,Color("cfeeff",.55),2)
		for i in range(7):
			var a: float=real_age*.7+i*TAU/7;var rr: float=(48+10*sin(real_age*1.3+i))*s
			var q: Vector2=p+Vector2(cos(a)*rr,sin(a)*rr*.5+(fmod(real_age*.6+i*.3,1.0)-.5)*30*s)
			VfxArt.star(self,q,3.5*s,Color("eaf8ff"),.8,real_age+i)
		var charge: float=u.state_value("golemCharge")
		if charge>0:
			VfxArt.glow(self,p,(40+60*charge)*s,Color("bfe9ff"),.25+.35*charge)
			# The pull: cold streaks run in from the edge of the blast toward the golem.
			var br2: float=GOLEM.BLAST_RADIUS*s
			VfxArt.arc(self,p,br2,0,TAU,48,Color("cfeeff",.35+.2*sin(real_age*4)),2,VfxArt.aa)
			for i in range(14):
				var a2: float=i*TAU/14+real_age*.6;var k2: float=fmod(real_age*1.2+i*.37,1.0)
				var from2: Vector2=p+Vector2.from_angle(a2)*br2*(1-.75*k2);var to2: Vector2=p+Vector2.from_angle(a2+.12)*br2*(1-.75*k2-.12)
				draw_line(from2,to2,Color("e8f8ff",.7*(1-k2)),2.5,VfxArt.aa)
			for i in range(6):
				var a: float=real_age*3+i*TAU/6;var rr: float=(90-60*fmod(real_age*.8+i/6.0,1.0))*s
				VfxArt.arc(self,p,rr,a,a+.8,8,Color("e8f8ff",.7),2.5,VfxArt.aa)
	# 실명: a grey band of smoke over the eyes.
	if u.state_value("blindTime")>0:
		VfxArt.glow(self,p+Vector2(0,-24*s),22*s,Color("6a7078"),.5)
		draw_line(p+Vector2(-16,-26)*s,p+Vector2(16,-26)*s,Color("4a5058",.9),6*s,VfxArt.aa)
	# 매혹 (속삭이는 자): a pink heart bobbing over the head.
	if u.state_value("charmTime")>0:
		var hp_at: Vector2=p+Vector2(0,-60*s+sin(real_age*5)*3);var hs: float=9*s*(1+.12*sin(real_age*8))
		VfxArt.glow(self,hp_at,22*s,Color("ff5fa8"),.4)
		var pts:=PackedVector2Array()
		for i in range(24):
			var t: float=TAU*i/24.0
			pts.append(hp_at+Vector2(16*pow(sin(t),3),-(13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t)))/16.0*hs)
		draw_colored_polygon(pts,Color("ff4f9a"))
		# Little hearts keep floating up from the charmed unit.
		for k in range(5):
			var cyc: float=fmod(real_age*.9+k*.2,1.0);var hx: float=sin(real_age*2+k*1.7)*14*s+(k-2)*7*s
			var at: Vector2=p+Vector2(hx,(10-70*cyc)*s);var sz: float=(4+3*sin(k*1.3))*s*(1-cyc*.4)
			var hp2:=PackedVector2Array()
			for i in range(16):
				var t2: float=TAU*i/16.0
				hp2.append(at+Vector2(16*pow(sin(t2),3),-(13*cos(t2)-5*cos(2*t2)-2*cos(3*t2)-cos(4*t2)))/16.0*sz)
			draw_colored_polygon(hp2,Color("ff7ab8",(1-cyc)*.85))
	# 저주받은 힘: a dark violet aura pulsing round the cursed one.
	if u.data.type_id==CharacterCatalog.CURSED_ONE and u.state_value("cursedPowerTime")>0:
		var pulse: float=.5+.5*sin(real_age*7);var sz: float=s
		VfxArt.glow(self,p,52*sz*(1+.12*pulse),Color("7a2ab8"),.55+.2*pulse)
		for i in range(5):
			var ph: float=fposmod(real_age*.9+i*.2,1.0);var a: float=i*1.3+real_age*.4
			VfxArt.flare(self,p+Vector2(cos(a)*22*sz,24*sz-ph*58*sz),-PI*.5,(18+10*(1-ph))*sz,Color("c58bff"),.7*sin(ph*PI))
	# 전선: crackling wires from the lightning rod golem to every enemy it holds.
	if u.data.type_id==CharacterCatalog.LIGHTNING_ROD:
		var tick_seed: float=floorf(real_age*14)
		for id in u.character_specific_state.get("wires",[]):
			var e: BattleUnit=u.battle.find_unit(int(id))
			if e==null or not e.alive:continue
			var from: Vector2=p+Vector2(0,-18)*s
			draw_line(from,e.position,Color("3a6f9a",.45),3*s,VfxArt.aa)
			VisualShapes.bolt(self,from,e.position,Color("9fd8ff",.55+.3*flicker),tick_seed+id*13,1.4*s)
			VfxArt.glow(self,e.position,18*s,Color("9fd8ff"),.25+.2*flicker)
	# 화염 구체: the fire spirit's orbs circling it.
	if u.data.type_id==CharacterCatalog.FIRE_SPIRIT:
		var orb: Vector2=u.ability.orbit(u);var hot: bool=u.state_value("hotTime")>0
		for i in range(3):
			var q: Vector2=p+Vector2.from_angle(u.state_value("orbAngle")+i*TAU/3)*orb.x
			VfxArt.glow(self,q,orb.y*2.2,Color("ff6a1e"),.55 if hot else .4)
			draw_circle(q,orb.y*.75,Color("ff7a2a"));draw_circle(q,orb.y*.45,Color("ffd27a"));draw_circle(q,orb.y*.2,Color("fff6dc"))
	# 속삭임 stacks: small violet needles orbiting the unit.
	var whispers: int=int(u.state_value("whisperStacks"))
	for i in range(whispers):
		var a: float=-real_age*2+i*TAU/3
		var q: Vector2=p+Vector2.from_angle(a)*26*s;draw_line(q,q+Vector2.from_angle(a+1.2)*8*s,Color("c9a6ff"),2,VfxArt.aa)
	# 사냥시간 (사냥개): red speed streaks trailing behind it.
	if u.state_value("huntUntil")>u.battle.clock.elapsed:
		var back: Vector2=-Vector2.from_angle(u.facing)
		for i in range(3):
			var q: Vector2=p+back*(20+i*7)*s+back.orthogonal()*(i-1)*9*s
			draw_line(q,q+back*(14+4*sin(real_age*20+i))*s,Color("ff5a4a",.8),2.5,VfxArt.aa)
		VfxArt.arc(self,p,29*s,0,TAU,28,Color("ff7a5a",.55),2,VfxArt.aa)
	# 소실점 (보이드 노바): a dark green vanishing point turning over the head, one dot per stack.
	var voids: int=int(u.state_value("voidStacks"))
	if voids>0:
		var vp: Vector2=p+Vector2(0,-58)*s
		VfxArt.glow(self,vp,18*s,Color("6fc23a"),.5)
		draw_circle(vp,6*s,Color("0e1a0a"));VfxArt.arc(self,vp,8*s,real_age*3,real_age*3+PI*1.4,14,Color("b8f07a"),2,VfxArt.aa)
		for i in range(mini(voids,6)):
			draw_circle(vp+Vector2.from_angle(-real_age*2+i*TAU/mini(voids,6))*13*s,2.2*s,Color("d8ff9a"))
	# 칼날상처 (죄수 사냥꾼): small red slashes over the head, one per stack.
	for i in range(int(u.state_value("bladeWounds"))):
		var q: Vector2=p+Vector2((i-1.5)*9,-48)*s;draw_line(q+Vector2(-3,4)*s,q+Vector2(3,-4)*s,Color("ff4a4a"),2.5,VfxArt.aa)
	# 죄수 표식: a red shackle ring under the unit while it lasts.
	if u.state_value("prisonMarkUntil")>u.battle.clock.elapsed:
		var mr: float=30*s
		VfxArt.arc(self,p+Vector2(0,10*s),mr,0,TAU,32,Color("ff5a4a",.8),3,VfxArt.aa)
		for i in range(6):
			var d:=Vector2.from_angle(real_age*.8+i*TAU/6);draw_circle(p+Vector2(0,10*s)+d*mr,3*s,Color("ffb0a0"))
	# 목표 (석궁): a red reticle turning over the unit.
	if u.state_value("targetedTime")>0:
		var rr: float=31*s;var spin: float=real_age*1.5
		VfxArt.arc(self,p,rr,0,TAU,32,Color("ff6a5a",.75),2,VfxArt.aa)
		for i in range(4):
			var d:=Vector2.from_angle(spin+i*PI/2);draw_line(p+d*(rr-6*s),p+d*(rr+7*s),Color("ff8a7a"),2.5,VfxArt.aa)
	# Marks: a turning golden sigil (광휘) / a violet sigil of inward fangs (암흑) over the head.
	var light_mark: bool=not str(u.character_specific_state.get("lightMark","")).is_empty()
	var dark_mark: bool=not str(u.character_specific_state.get("darkMark","")).is_empty()
	if light_mark:
		var at: Vector2=p+Vector2(-15 if dark_mark else 0,-66)*s+Vector2(0,sin(real_age*3)*2)
		VfxArt.glow(self,at,26*s,Color("ffd86a"),.45+.15*flicker)
		VfxArt.star(self,at,8*s,Color("fff4c8"),1,real_age*1.5)
		for i in range(4):
			var v: Vector2=Vector2.from_angle(real_age*2+i*TAU/4)*12*s;var d: float=3.5*s
			draw_colored_polygon(PackedVector2Array([at+v+Vector2(0,-d),at+v+Vector2(d*.7,0),at+v+Vector2(0,d),at+v+Vector2(-d*.7,0)]),Color("ffe59a",.95))
		VfxArt.arc(self,at,12*s,0,TAU,24,Color("ffe59a",.5),1.5,VfxArt.aa)
	if dark_mark:
		var at: Vector2=p+Vector2(15 if light_mark else 0,-66)*s+Vector2(0,cos(real_age*3)*2)
		VfxArt.glow(self,at,26*s,Color("6b3fb0"),.55+.15*flicker)
		draw_circle(at,6*s,Color("1c0f30"));VfxArt.arc(self,at,6*s,0,TAU,16,Color("c9a6ff"),1.5,VfxArt.aa)
		for i in range(3):
			var v: Vector2=Vector2.from_angle(-real_age*2.2+i*TAU/3)
			draw_primitive(PackedVector2Array([at+v*8*s,at+v*15*s+v.orthogonal()*4*s,at+v*15*s-v.orthogonal()*4*s]),PackedColorArray([Color("b48cff",.95)]),PackedVector2Array())
		VfxArt.arc(self,at,15*s,0,TAU,24,Color("b48cff",.45),1.5,VfxArt.aa)
	var badges: Array=[]
	for row in [["burnStacks","phoenixFeather",Color("ff9a52")],["poisonStacks","verdantStone",Color("8fe36b")],["windStacks","hawkFeather",Color("9ff0d8")]]:
		var n: int=int(u.state_value(row[0]))
		if n>0:badges.append([row[1],row[2],n])
	if badges.is_empty():return
	var w: float=30*s;var start: Vector2=p+Vector2(-(badges.size()-1)*w*.5,54*s)
	for i in range(badges.size()):
		var at: Vector2=start+Vector2(i*w,0)
		draw_circle(at,12*s,Color("10141f",.88));VfxArt.arc(self,at,12*s,0,TAU,20,Color(badges[i][1],.95),2,VfxArt.aa)
		ArenaIcon.draw(self,at,badges[i][0],15*s,badges[i][1])
		MirrorView.begin(self,at.x+10*s);draw_string(ThemeDB.fallback_font,at+Vector2(7,12)*s,str(badges[i][2]),HORIZONTAL_ALIGNMENT_LEFT,-1,int(13*s)+1,Color.WHITE);MirrorView.end(self)
## Shared ultimate cues: gathering motes during the windup, one burst when the ultimate fires.
func _ultimate_cues(u: BattleUnit,delta: float) -> void:
	var cast: Dictionary=u.ultimate.cast;var serial: int=u.ultimate.serial;var ink: Color=AttackVisuals.ink(u.data.type_id)
	if not ult_released.has(u.battle_id):ult_released[u.battle_id]=serial
	var winding: bool=not cast.is_empty() and float(cast.t)<float(cast.duration)
	if winding:
		ult_timers[u.battle_id]=float(ult_timers.get(u.battle_id,0))+delta
		if float(ult_timers[u.battle_id])>=.12:ult_timers[u.battle_id]=0;particles.burst(u.position+Vector2(0,12),ink,2,70,-PI/2,"mote")
	elif int(ult_released[u.battle_id])<serial:
		ult_released[u.battle_id]=serial
		add_effect("ult_release",u.position,ink,95*u.combat_scale(),.45,u.facing)
		particles.burst(u.position,Color("fff3d6"),10,260,u.facing,"spark",true)
		camera.impact(4,u.position)
	if u.data.type_id==27 and u.state_value("trainFx")>0 and cast.has("track"):_train_exhaust(u,cast,delta)
func _ultimate_charge(u: BattleUnit,at: Vector2,parent: Transform2D) -> void:
	var cast: Dictionary=u.ultimate.cast;var k: float=clampf(float(cast.t)/maxf(.05,float(cast.duration)),0,1)
	var ink: Color=AttackVisuals.ink(u.data.type_id);var r: float=58*u.combat_scale();var ground: Vector2=at+Vector2(0,14)*u.combat_scale()
	if u.data.type_id==27 and not cast.has("track"):_train_warning(u,cast,parent)
	# Subdued rune circle on the ground and a few gathering motes.
	VfxArt.glow(self,ground,r*1.3,ink,.1+.12*k,.45)
	VfxArt.ellipse(self,ground,r*(.7+.25*k),.42,Color(ink,.55),2)
	VfxArt.ellipse(self,ground,r*(.95+.25*k),.42,Color(ink,.3),1.2,real_age*2,real_age*2+PI*1.2)
	for i in range(5):
		var f: float=fmod(real_age*1.5+i*.2,1.0);var a: float=i*2.399
		VfxArt.star(self,at+Vector2.from_angle(a)*r*1.5*(1-f),2+3*f,ink.lightened(.35),f*.6,a)
	VfxArt.arc(self,at,r*.72,-PI/2,-PI/2+TAU*k,48,Color(1,1,1,.55),2,VfxArt.aa)

## 기관사: warning lane while the whistle blows, then the locomotive in track space (x along the rails).
func _train_warning(u: BattleUnit,cast: Dictionary,parent: Transform2D) -> void:
	var angle: float=float(cast.angle);var span: Vector2=u.ability.track_span(u.position,Vector2.from_angle(angle))
	draw_set_transform_matrix(parent*Transform2D(angle,u.position))
	draw_rect(Rect2(span.x,-58,span.y-span.x,116),Color("ff4a3a",.1+.07*sin(real_age*18)))
	for k in [-1,1]:draw_line(Vector2(span.x,k*58),Vector2(span.y,k*58),Color("ff6a4a",.65),2)
	var x: float=span.x+fmod(real_age*260,64)
	while x<span.y-12:
		draw_polyline(PackedVector2Array([Vector2(x-12,-16),Vector2(x+4,0),Vector2(x-12,16)]),Color("ffb08c",.75),4)
		x+=64
	draw_set_transform_matrix(parent)
func _train_exhaust(u: BattleUnit,cast: Dictionary,delta: float) -> void:
	var key: String="train%d"%u.battle_id;ult_timers[key]=float(ult_timers.get(key,0))+delta
	if float(ult_timers[key])<.03:return
	ult_timers[key]=0
	var track: Dictionary=cast.track;var dir: Vector2=Vector2.from_angle(float(track.angle));var side: Vector2=dir.orthogonal()
	var head: Vector2=Vector2(float(track.x),float(track.y))+dir*float(cast.s);var arena:=Rect2(0,0,map_side,map_side)
	var stack: Vector2=head-dir*62
	if arena.has_point(stack):particles.burst(stack,Color("8a8a96"),3,50,dir.angle()+PI,"smoke",true)
	for k in [-1,1]:
		var wheel: Vector2=head-dir*(40+VisualParticles.noise(real_age*13+k)*100)+side*k*32
		if arena.has_point(wheel):particles.burst(wheel,Color("ffb35c"),1,220,dir.angle()+PI+k*.5,"ember")
	if arena.has_point(head):camera.impact(2.5,head)
func _clip_rect(x0: float,x1: float,y0: float,y1: float,color: Color,lo: float,hi: float) -> void:
	var a: float=maxf(x0,lo);var b: float=minf(x1,hi)
	if b>a:draw_rect(Rect2(a,y0,b-a,y1-y0),color)
func _draw_train(u: BattleUnit) -> void:
	var cast: Dictionary=u.ultimate.cast;var track: Dictionary=cast.track;var angle: float=float(track.angle)
	var lo: float=float(track.from);var hi: float=float(track.to);var h: float=float(cast.s);var center:=Vector2(float(track.x),float(track.y))
	# Wider across than along so the body fills the track's hit width.
	draw_set_transform_matrix(parent_transform*Transform2D(angle,Vector2(1,1.4),0,center))
	# Sleepers and rails over the whole crossing; rails glow hot behind the train.
	var sleeper: float=ceilf(lo/28)*28
	while sleeper<hi:draw_rect(Rect2(sleeper-4,-26,8,52),Color("4e3c2e",.85));sleeper+=28
	for k in [-1,1]:
		draw_line(Vector2(lo,k*17),Vector2(hi,k*17),Color("aab4c4"),3)
		var hot0: float=maxf(lo,h-560);var hot1: float=minf(hi,h-270)
		if hot1>hot0:draw_line(Vector2(hot0,k*17),Vector2(hot1,k*17),Color("ff9a4a",.6),4)
	for i in range(12):
		var y: float=(VisualParticles.noise(i)*2-1)*44;var x: float=h-280-fmod(real_age*700+i*83,360)
		if x>lo and x-60<hi:draw_line(Vector2(maxf(lo,x-60),y),Vector2(minf(hi,x),y),Color(1,.95,.85,.35),2)
	# Rear wagon, coal tender, cab, boiler and the red cowcatcher in front.
	_clip_rect(h-270,h-214,-25,25,Color("8c3b2c"),lo,hi)
	for i in range(4):_clip_rect(h-264+i*13,h-256+i*13,-21,21,Color("a94c37"),lo,hi)
	for k in [-1,1]:_clip_rect(h-270,h-214,k*25-2,k*25+2,Color("4a1d14"),lo,hi)
	_clip_rect(h-214,h-204,-4,4,Color("2a2a30"),lo,hi)
	_clip_rect(h-204,h-160,-26,26,Color("3a3330"),lo,hi)
	_clip_rect(h-198,h-166,-19,19,Color("17130f"),lo,hi)
	for i in range(3):
		var coal:=Vector2(h-192+i*11,(i-1)*7.0)
		if coal.x>lo and coal.x<hi:draw_circle(coal,5,Color("2c2620"))
	_clip_rect(h-160,h-152,-4,4,Color("2a2a30"),lo,hi)
	_clip_rect(h-152,h-110,-29,29,Color("e07a5f"),lo,hi)
	for k in [-1,1]:_clip_rect(h-152,h-110,k*29-(6 if k>0 else 0),k*29+(0 if k>0 else 6),Color("a8462f"),lo,hi)
	for k in [-1,1]:_clip_rect(h-146,h-132,k*16-4,k*16+4,Color("ffe3a6"),lo,hi)
	for k in [-1,1]:_clip_rect(h-142,h-18,k*31-3,k*31+3,Color("1d1f25"),lo,hi)
	_clip_rect(h-110,h-14,-22,22,Color("353c4a"),lo,hi)
	_clip_rect(h-110,h-14,-22,-13,Color("5b6880"),lo,hi)
	for x in [h-98,h-72,h-44]:_clip_rect(x,x+5,-22,22,Color("d6a84a"),lo,hi)
	var roll: float=sin(real_age*34)*5
	for k in [-1,1]:
		for x in [h-128,h-96,h-64,h-32]:
			if x>lo and x<hi:draw_circle(Vector2(x,k*31),7,Color("3d414c"));draw_line(Vector2(x,k*31),Vector2(x+roll,k*31+cos(real_age*34)*5),Color("9aa2b0"),2)
		if h-130>lo and h-30<hi:draw_line(Vector2(h-130+roll,k*31),Vector2(h-30+roll,k*31),Color("d0453a"),3)
	if h-88>lo and h-88<hi:draw_circle(Vector2(h-88,0),7,Color("d6a84a"))
	if h-62>lo and h-62<hi:draw_circle(Vector2(h-62,0),11,Color("15161b"));draw_arc(Vector2(h-62,0),11,0,TAU,20,Color("6c7080"),3)
	_clip_rect(h-14,h+2,-23,23,Color("23262e"),lo,hi)
	if h+28<hi and h+2>lo:
		draw_primitive(PackedVector2Array([Vector2(h+2,-26),Vector2(h+28,0),Vector2(h+2,26)]),PackedColorArray([Color("c43d2e")]),PackedVector2Array())
		for k in [-1,1]:draw_line(Vector2(h+4,k*16),Vector2(h+20,k*5),Color("ff8a6e"),2)
		draw_circle(Vector2(h+2,0),6,Color("fff1b0"))
	draw_set_transform_matrix(parent_transform)
	var dir: Vector2=Vector2.from_angle(angle);var lamp: Vector2=center+dir*(h+4)
	if h+4>lo and h+4<hi:VfxArt.flare(self,lamp+dir*70,angle,150,Color("fff1b0"),.6);VfxArt.glow(self,lamp,40,Color("ffe6a0"),.5)

## Ultimate-tagged attacks: heavier trails, slashes, hits and fields in the caster's ink colour.
func _ult_projectile(p: BattleProjectile) -> void:
	if not is_instance_valid(p.source):return
	var ink: Color=AttackVisuals.ink(p.source.data.type_id);var r: float=maxf(14,p.hit_radius)
	var trail: Array=projectile_trails.get(p.projectile_id,[])
	for i in range(1,trail.size()):
		var k: float=float(i)/trail.size()
		draw_line(trail[i-1],trail[i],Color(ink,.4*k),r*1.3*k,VfxArt.aa)
	VfxArt.glow(self,p.position,r*2.3,ink,.45);VfxArt.glow(self,p.position,r*.9,Color("fff6e6"),.35)
	for i in range(3):
		var a: float=real_age*6+i*TAU/3;VfxArt.star(self,p.position+Vector2.from_angle(a)*r*.9,5,ink.lightened(.4),.8,a)
func _ult_melee(owner: BattleUnit,attack: AttackInstance) -> void:
	var ink: Color=AttackVisuals.ink(owner.data.type_id);var t: float=clampf(attack.age/maxf(.001,attack.duration),0,1)
	var reach: float=maxf(70,attack.reach);var half: float=clampf(attack.cone*.5,.35,1.6);var sweep: float=1-pow(1-t,3)
	var start: float=attack.angle-half;var end: float=start+2*half*sweep
	VfxArt.ribbon(self,owner.position,reach,start,end,reach*.5,ink,(1-t)*.8)
	VfxArt.ribbon(self,owner.position,reach*.8,start,end,reach*.22,Color("fff3dc"),(1-t)*.75)
	VfxArt.flare(self,owner.position+Vector2.from_angle(attack.angle)*reach*.6,attack.angle,reach*.55*(1-t),ink,(1-t)*.6)
func _ult_zone(z: Dictionary,point: Vector2,radius: float) -> void:
	var source=battle.find_actor(z.source)
	if source==null or z.kind=="ring":return
	var ink: Color=AttackVisuals.ink(source.data.type_id);var pulse: float=.5+.5*sin(real_age*4)
	VfxArt.glow(self,point,radius*1.05,ink,.06+.05*pulse)
	VfxArt.arc(self,point,radius,0,TAU,72,Color(ink,.35+.25*pulse),3,VfxArt.aa)
	VfxArt.arc(self,point,radius*(.9-.04*pulse),real_age,real_age+PI*1.3,48,Color(ink.lightened(.4),.4),2,VfxArt.aa)
	VfxArt.arc(self,point,radius*(.9-.04*pulse),real_age+PI,real_age+PI*2.3,48,Color(ink.lightened(.4),.4),2,VfxArt.aa)
func _ultimate_zone_motes(delta: float) -> void:
	ult_timers["zones"]=float(ult_timers.get("zones",0))+delta
	if float(ult_timers["zones"])<.1:return
	ult_timers["zones"]=0
	for z in battle.zones.entries:
		var source=battle.find_actor(z.source)
		if source==null or not z.get("ultimate",false) or z.kind=="ring":continue
		var seed: float=real_age*31+float(z.area_id)
		var at: Vector2=CharacterPersistence.vector(z.point)+Vector2.from_angle(VisualParticles.noise(seed)*TAU)*float(z.radius)*sqrt(VisualParticles.noise(seed+1))
		particles.burst(at,AttackVisuals.ink(source.data.type_id),2,60,-PI/2,"mote")
	for u in battle.units:
		if u.data.type_id!=31 or not u.alive or not u.character_specific_state.has("storm"):continue
		var storm: Dictionary=u.character_specific_state.storm;var seed: float=real_age*29+u.battle_id
		var spot: Vector2=CharacterPersistence.vector(storm)+Vector2.from_angle(VisualParticles.noise(seed)*TAU)*FROST.STORM_RADIUS*u.combat_scale()*sqrt(VisualParticles.noise(seed+1))
		particles.burst(spot,Color("eaf8ff"),3,140,float(storm.angle)+PI*.5,"spark")
func _ult_empowered(u: BattleUnit,p: Vector2,s: float) -> void:
	var dashing: bool=u.ultimate.cast.get("dashing",false)
	var active: bool=dashing
	for key in EMPOWERED_STATES:
		var v=u.character_specific_state.get(key,0)
		if (v is bool and v) or (not v is bool and float(v)>0):active=true;break
	if not active:return
	var ink: Color=AttackVisuals.ink(u.data.type_id)
	VfxArt.glow(self,p,36*s,ink,.16+.06*sin(real_age*5))
	for i in range(6):
		var phase: float=fmod(real_age*1.1+i/6.0,1.0)
		VfxArt.star(self,p+Vector2(cos(i*1.7+real_age)*20,16-phase*46)*s,4+3*(1-phase),ink.lightened(.3),(1-phase)*.7)
	if dashing:
		var motion: Vector2=u.velocity+u.knockback_velocity
		if motion.length()>60:VfxArt.flare(self,p-motion.normalized()*34*s,motion.angle(),80*s,ink,.6)

func _frost_storm(u: BattleUnit) -> void:
	# The storm lives FROST.STORM_LIFE s: it fades in over its first .4 s and out over its last .6 s
	# (it used to read a 7 s life and stayed unseen for its first 3 s).
	var storm: Dictionary=u.character_specific_state.storm;var at: Vector2=CharacterPersistence.vector(storm)
	var r: float=FROST.STORM_RADIUS*u.combat_scale();var life: float=float(storm.life)
	var fade: float=clampf(life/.6,0,1)*clampf((FROST.STORM_LIFE-life)/.4,0,1)
	# A pulse each time the storm bites (every STORM_TICK).
	var bite: float=clampf(1-(FROST.STORM_TICK-float(storm.tick))/.25,0,1)
	# Frosted ground and a cold glow.
	VfxArt.glow(self,at,r*1.35,Color("8fd4ff"),(.34+.18*bite)*fade)
	draw_circle(at,r,Color("cfeeff",(.1+.08*bite)*fade))
	var rim:=PackedVector2Array()
	for k in range(36):rim.append(at+Vector2.from_angle(k*TAU/36)*r*(.96+.06*sin(k*2.3+real_age*3)))
	rim.append(rim[0]);draw_polyline(rim,Color("e6f8ff",.55*fade),2.5,true)
	# Ice spikes standing round the rim.
	for k in range(12):
		var d: Vector2=Vector2.from_angle(k*TAU/12+real_age*.25);var tall: float=(14+8*VisualParticles.noise(k+11))*u.combat_scale()*(1+.35*bite)
		var base: Vector2=at+d*r*.94;var side: Vector2=d.orthogonal()*5*u.combat_scale()
		draw_colored_polygon(PackedVector2Array([base-side,base+d*tall,base+side]),Color("dff4ff",.7*fade))
	# Spiral arms of wind and snow turning inward.
	for arm in range(4):
		var pts:=PackedVector2Array()
		for k in range(14):
			var t: float=k/13.0;pts.append(at+Vector2.from_angle(-real_age*2.4+arm*TAU/4+t*2.6)*r*(.12+.85*t))
		draw_polyline(pts,Color("f2fbff",(.5-.1*(arm%2))*fade),2.4,true)
	for i in range(3):
		var spin: float=real_age*(2.2+i*.8)*(1 if i%2==0 else -1)
		VfxArt.arc(self,at,r*(.4+i*.22),spin,spin+PI*1.2,40,Color("e6f8ff",(.55-i*.12)*fade),3-i*.6,VfxArt.aa)
	if bite>0:VfxArt.arc(self,at,r*(1.05+.25*(1-bite)),0,TAU,40,Color("bfe8ff",.6*bite*fade),3*bite+1,VfxArt.aa)
	# Snowflakes and ice crystals whirling round the eye.
	for i in range(40):
		var a: float=real_age*(1.6+VisualParticles.noise(i)*1.5)+i*2.399;var d: float=r*(.15+VisualParticles.noise(i+7)*.85)
		var p: Vector2=at+Vector2.from_angle(a)*d
		if i%4==0:
			var c:=PackedVector2Array([p+Vector2.from_angle(a)*6,p+Vector2.from_angle(a+1.57)*3,p-Vector2.from_angle(a)*6,p-Vector2.from_angle(a+1.57)*3])
			draw_colored_polygon(c,Color("bfe8ff",.85*fade))
		else:VfxArt.star(self,p,3+VisualParticles.noise(i+3)*4,Color("f2fbff"),.85*fade,a)
	VfxArt.glow(self,at,r*.3,Color("ffffff"),.35*fade)

## 화염방사기 ultimate, read from its zone's clock: bottles arc out and shatter into oil puddles,
## a jet of fire lights the nearest puddle, and the fire runs across the rest of the oil.
func _oil_fire(z: Dictionary) -> void:
	var age: float=float(z.total)-float(z.life);var fade: float=clampf(float(z.life)/.6,0,1)
	var origin: Vector2=CharacterPersistence.vector(z.origin);var first: Vector2=CharacterPersistence.vector(z.first)
	for i in range(z.puddles.size()):
		var pd: Dictionary=z.puddles[i];var at: Vector2=CharacterPersistence.vector(pd);var r: float=float(pd.r);var land: float=float(pd.land)
		if age<land:
			var k: float=(age-(land-FLAMETHROWER.FLIGHT))/FLAMETHROWER.FLIGHT
			if k>=0:_oil_bottle(origin.lerp(at,k)+Vector2(0,-sin(k*PI)*80),age*13+i,k)
			continue
		var since: float=age-land;var grow: float=Motion.out_quint(clampf(since/.25,0,1))
		# A flat, irregular pool of glossy oil, squashed a little for the top-down ground.
		var pool:=PackedVector2Array();var inner:=PackedVector2Array();var lit: float=age-float(pd.ignite)
		for j in range(20):
			var d: Vector2=Vector2.from_angle(j*TAU/20)*Vector2(1,.72);var wob: float=.82+.3*VisualParticles.noise(i*29+j)
			pool.append(at+d*r*wob*grow);inner.append(at+d*r*wob*grow*.62+Vector2(-r*.08,-r*.06))
		draw_colored_polygon(pool,Color("241a10",.6*fade));draw_colored_polygon(inner,Color("3d2e1a",.45*fade))
		if lit>=0:draw_colored_polygon(pool,Color("ff5a1f",(.28+.08*sin(real_age*9+i))*clampf(lit/.3,0,1)*fade))
		else:VfxArt.arc(self,at+Vector2(-r*.25,-r*.2)*grow,r*.3*grow,PI*1.1,PI*1.7,10,Color("c8b48a",.55*fade),2,VfxArt.aa)
		if since<.35:
			# Shattering glass and splashing oil.
			var q: float=since/.35
			for j in range(8):
				var d: Vector2=Vector2.from_angle(j*TAU/8+i);var p: Vector2=at+d*r*(.3+.9*Motion.out_quint(q))
				draw_line(p,p+d*6,Color("cfe7d0",1-q),2,VfxArt.aa);draw_circle(p-d*8,3*(1-q),Color("2a2016",1-q))
			VfxArt.arc(self,at,r*(.4+.8*q),0,TAU,24,Color("d8c7a0",.6*(1-q)),2,VfxArt.aa)
		if lit<0:continue
		# The fire front races across the pool, then the oil keeps burning.
		var spread: float=clampf(lit/.3,0,1)
		VfxArt.glow(self,at,r*1.5,Color("ff6b25"),.45*fade*spread)
		if spread<1:VfxArt.arc(self,at,r*spread,0,TAU,28,Color("ffe08a",.9),4,VfxArt.aa)
		for j in range(13):
			var t: float=fposmod(real_age*1.2+j*.131+i*.31,1.0);var base: Vector2=at+Vector2.from_angle(j*2.399+i)*Vector2(1,.72)*r*.85*sqrt(VisualParticles.noise(i*11+j+1))*spread
			var flame: Vector2=base+Vector2(sin(real_age*3+j)*5,-t*42);var alpha: float=sin(t*PI)*fade
			VfxArt.quad(self,VfxArt.SMOKE,flame,Vector2(15*(1-t)+6,30*(1-t)+8),sin(j)*.3,Color("ff5a1f",alpha*.7))
			VfxArt.flare(self,flame,-PI/2,20*(1-t)+8,Color("ffdc82"),alpha*.9)
			if j%3==0:VfxArt.star(self,flame+Vector2(sin(j*3.1)*8,-14-t*20),3,Color("ffd593"),alpha*.8)
	# The jet of fire that lights the oil.
	var jet: float=Motion.phase(age,FLAMETHROWER.IGNITE-.3,.3)*(1-Motion.phase(age,FLAMETHROWER.IGNITE+.05,.2))
	if jet>0:
		var dir: Vector2=(first-origin).normalized();var length: float=origin.distance_to(first)*minf(1,Motion.phase(age,FLAMETHROWER.IGNITE-.3,.25)*1.2)
		for i in range(12):
			var t: float=(i+fposmod(real_age*9,1.0))/12.0;var at: Vector2=origin+dir*(34+length*t)+dir.orthogonal()*sin(real_age*31+i)*8*t
			draw_circle(at,6+20*t,Color(Color("ff4d1f").lerp(Color("ffb340"),1-t),.45*jet*(1-t*.6)))
func _oil_bottle(at: Vector2,spin: float,k: float) -> void:
	var turn:=Transform2D(spin,Vector2.ONE*1.5,0,at);var shadow: float=1-sin(k*PI)
	draw_circle(at+Vector2(0,sin(k*PI)*80),5,Color(0,0,0,.18*(1-shadow*.5)))
	draw_colored_polygon(PackedVector2Array([turn*Vector2(-6,-7),turn*Vector2(6,-7),turn*Vector2(6,9),turn*Vector2(-6,9)]),Color("4b6b3c"))
	draw_colored_polygon(PackedVector2Array([turn*Vector2(-5,-2),turn*Vector2(5,-2),turn*Vector2(5,8),turn*Vector2(-5,8)]),Color("2a2016"))
	draw_colored_polygon(PackedVector2Array([turn*Vector2(-2.5,-13),turn*Vector2(2.5,-13),turn*Vector2(2.5,-7),turn*Vector2(-2.5,-7)]),Color("6c8f5c"))
	draw_colored_polygon(PackedVector2Array([turn*Vector2(-3,-16),turn*Vector2(3,-16),turn*Vector2(3,-12),turn*Vector2(-3,-12)]),Color("b98a54"))
	draw_line(turn*Vector2(-4,-5),turn*Vector2(-4,6),Color(1,1,1,.45),1.5,VfxArt.aa)
func _flame_stream(u: BattleUnit) -> void:
	var scale: float=u.combat_scale();var dir: Vector2=Vector2.from_angle(u.combat.aim_angle);var side: Vector2=dir.orthogonal()
	var origin: Vector2=u.position+dir*34*scale;var length: float=240*scale;var k: float=clampf(u.combat.phase_time/.12,0,1)
	VfxArt.glow(self,origin+dir*length*.45,length*.55,Color("ff7a2f"),.22*k)
	for i in range(14):
		var t: float=(i+fposmod(real_age*9,1.0))/14.0;var wobble: float=sin(real_age*31+i*1.7)*10*t*scale
		var at: Vector2=origin+dir*length*t*k+side*wobble;var r: float=(6+28*t)*scale
		draw_circle(at,r,Color(Color("ff4d1f").lerp(Color("ffb340"),1-t),.42*(1-t*.75)*k))
		if t<.55:draw_circle(at,r*.5,Color("fff1c4",.55*(1-t/.55)*k))
	for i in range(6):
		var t: float=fposmod(real_age*2.3+i*.17,1.0)
		VfxArt.star(self,origin+dir*length*t+side*sin(i*5.1+real_age*7)*18*t*scale,3+2*(1-t),Color("ffd27a"),.8*(1-t)*k,real_age*4+i)

func _draw_ending() -> void:
	var time: float=BattleCinematicState.motion_seconds(cinematic.age)
	# The field stays as the fight left it: lingering zones, structures and card walls.
	for z in battle.zones.entries:
		if z.kind!="ring":VfxArt.field(self,z,real_age,ZONE_COLORS.get(z.kind,Color("a3b7ff")))
	if not battle.trials.is_empty() or not battle.field_objects.is_empty():trial_fx.draw_ground(self)
	CardFieldView.draw_walls(self,battle,real_age)
	for row in cinematic.projectiles:
		if time<row.life:
			var point: Vector2=row.position+row.velocity*time
			if Rect2(0,0,map_side,map_side).has_point(point):VisualShapes.streak(self,point,row.velocity.angle(),34,3,row.color,.7)
	for row in cinematic.units:CharacterPainter.draw_snapshot(self,row,cinematic.position_for(row),parent_transform,time)
	for e in effects:
		if e.kind=="death":
			VfxArt.effect(self,e)
			var t: float=clampf(float(e.age)/float(e.life),0,1)
			if not e.get("leaps",false):UnitIcon.draw(self,Rect2(e.point-Vector2(26,26)*float(e.get("scale",1))+Vector2(0,t*12),Vector2.ONE*52*float(e.get("scale",1))),int(e.get("type",0)),1-t)
		# The last blasts and rings play out instead of vanishing.
		elif not e.kind in ["gift_text","ultimate"]:VfxArt.effect(self,e)
	particles.draw(self)

## 크람푸스: its chains while they drag someone in, and the red sack over everyone inside it
## (a ring shows the time left).
func _draw_krampus() -> void:
	for u in battle.units:
		if not u.alive:continue
		if u.data.type_id==CharacterCatalog.KRAMPUS:
			for p in u.character_specific_state.get("krampusPulls",[]):
				var t=null
				for v in battle.units:
					if v.battle_id==int(p.id):t=v;break
				if t==null:continue
				var from: Vector2=u.position+Vector2.from_angle((t.position-u.position).angle())*14*u.combat_scale()
				var held: bool=String(p.phase)!="fly"
				var to: Vector2=t.position if held else from.lerp(t.position,float(p.get("head",0)))
				_chain(from,to,real_age)
				if held:_coil(t,float(p.t) if String(p.phase)=="coil" else 1.0,real_age)
				else:draw_circle(to,4.5,Color("e8eef6"));VfxArt.arc(self,to,6,0,TAU,12,Color("e84a5a"),1.5,true)
		if u.state_value("krampusSack")>0:
			var r: float=26*u.combat_scale();var c: Vector2=u.position+Vector2(0,-r*.1)
			draw_colored_polygon(PackedVector2Array([c+Vector2(-r*.9,r*.9),c+Vector2(r*.9,r*.9),c+Vector2(r*.75,-r*.5),c+Vector2(r*.25,-r*.95),c+Vector2(-r*.25,-r*.95),c+Vector2(-r*.75,-r*.5)]),Color("b8283a"))
			draw_line(c+Vector2(-r*.35,-r*.7),c+Vector2(r*.35,-r*.7),Color("f2e6c8"),3,true)
			VfxArt.arc(self,u.position,r+8,-PI*.5,-PI*.5+TAU*clampf(u.state_value("krampusSack")/8.0,0,1),40,Color("ff8a96",.9),3,true)

## A Christmas chain from `a` to `b`: oval links, every other one seen edge-on, red and white.
func _chain(a: Vector2,b: Vector2,age: float) -> void:
	var d: float=a.distance_to(b)
	if d<2:return
	var dir: Vector2=(b-a)/d;var side:=Vector2(-dir.y,dir.x);var n: int=maxi(1,int(d/11))
	draw_line(a,b,Color(0,0,0,.25),5,true)
	for i in range(n):
		var c: Vector2=a+dir*(i+.5)*d/n+side*sin(i*.9+age*10)*.8
		var col: Color=Color("e84a5a") if i%4<2 else Color("f2f4f8")
		if i%2==0:
			var pts:=PackedVector2Array()
			for k in range(13):var ang: float=k*TAU/12;pts.append(c+dir*cos(ang)*6.5+side*sin(ang)*3.6)
			draw_polyline(pts,col,2.0,true)
		else:draw_line(c-dir*5,c+dir*5,col.darkened(.15),2.4,true)
## The chain coiled round a caught unit: loops wind on over `k` (0..1).
func _coil(t,k: float,age: float) -> void:
	var r: float=24*t.combat_scale();var loops: int=3
	for i in range(loops):
		var w: float=clampf(k*loops-i,0,1)
		if w<=0:continue
		var y: float=(i-1)*r*.42
		var pts:=PackedVector2Array()
		for s in range(25):
			var ang: float=s*TAU*w/24+age*1.5
			pts.append(t.position+Vector2(cos(ang)*r*1.05,y+sin(ang)*r*.32))
		draw_polyline(pts,Color("e84a5a") if i%2==0 else Color("f2f4f8"),2.6,true)

## 스키 마스터: the set-up and the run (snow streaks behind); with 스키 클럽 its four members ski on
## its left and right, the wide path showing as a pale band.
func _draw_ski() -> void:
	for u in battle.units:
		if not u.alive or u.data.type_id!=CharacterCatalog.SKI_MASTER:continue
		var ski: Dictionary=u.character_specific_state.get("ski",{})
		var club: bool=bool(ski.get("club",false)) if not ski.is_empty() else u.state_value("skiClub")>0
		var phase: String=String(ski.get("phase","")) if not ski.is_empty() else ""
		var dir: Vector2=Vector2(float(ski.get("dx",1)),float(ski.get("dy",0))) if not ski.is_empty() else Vector2.from_angle(u.facing)
		var side: Vector2=dir.orthogonal()
		if phase=="set":
			var k: float=clampf(float(ski.t)/0.45,0,1)
			VfxArt.arc(self,u.position,30*u.combat_scale(),-PI*.5,-PI*.5+TAU*k,32,Color("bfe9ff",.9),3,true)
		if phase=="run":
			for o in [-10.0,10.0]:draw_line(u.position-dir*110+side*o,u.position+side*o,Color(1,1,1,.55),3,true)
			if club:draw_line(u.position-dir*90,u.position,Color("bfe9ff",.18),240*u.combat_scale(),true)
		if club and phase in ["set","run",""]:
			for i in range(4):
				var off: float=(-1 if i<2 else 1)*(46+(i%2)*46)*u.combat_scale()
				var at: Vector2=u.position+side*off-dir*12*(i%2)
				draw_circle(at,10,Color("2a6fc4"));draw_circle(at+Vector2(0,-9),6.5,Color("f2f2f8"));draw_rect(Rect2(at+Vector2(-6,-11),Vector2(12,4)),Color("ffaa28"))
				draw_line(at-dir*14+side*4,at+dir*14+side*4,Color("e63c46"),2.5,true);draw_line(at-dir*14-side*4,at+dir*14-side*4,Color("e63c46"),2.5,true)

## 썩은 덩쿨 windup telegraph (the host and stack marks sit on the HP bar: draw_marks).
func _draw_parasite_bleed() -> void:
	for u in battle.units:
		if not u.alive:continue
		# 썩은 덩쿨 windup: roots spread through the ground ring and mark every enemy they will reach.
		if u.data.type_id==CharacterCatalog.HOLLYWOOD and u.combat_state==CombatController.State.WINDUP and u.state_value("parasiteOn")<=0:
			var k: float=clampf(u.combat.phase_time/maxf(.001,u.combat.profile(u).windup),0,1);var rr: float=150*u.combat_scale()
			draw_set_transform_matrix(parent_transform*Transform2D(0,Vector2(1,.5),0,u.position+Vector2(0,14)*u.combat_scale()))
			draw_circle(Vector2.ZERO,rr,Color("3a2a14",.10+.12*k));VfxArt.arc(self,Vector2.ZERO,rr,0,TAU,64,Color("7fcf5a",.25+.35*k),2.5,true)
			for i in range(7):
				var a: float=i*TAU/7+u.battle_id;var reach: float=rr*k
				draw_line(Vector2.from_angle(a)*14,Vector2.from_angle(a+.25*sin(i*1.7))*reach,Color("4a3018",.75),3,true)
			draw_set_transform_matrix(parent_transform)
			for e in u.enemies():
				if e.alive and not e.unavailable() and e.position.distance_to(u.position)<=rr+20*e.combat_scale():
					draw_set_transform_matrix(parent_transform*Transform2D(0,Vector2(1,.45),0,e.position+Vector2(0,16)*e.combat_scale()))
					VfxArt.arc(self,Vector2.ZERO,18+6*k,0,TAU,24,Color("e8443a",.4+.4*k),2.5,true);draw_circle(Vector2.ZERO,6*k,Color("4a3018",.6))
					draw_set_transform_matrix(parent_transform)

## 끝없는 심연: the shader whirlpool (AbyssLayer) under 태초의 고래; without shaders, drawn arms
## and motes. While 태초의 폭발 gathers, light streams in from the rim.
func _abyss(u: BattleUnit) -> void:
	var p: Vector2=u.position;var r: float=u.ability.abyss_radius(u);var time: float=real_age
	var prime: float=clampf(1-u.state_value("primeTime")/5.0,0,1) if u.state_value("primeTime")>0 else 0.0
	if not use_shader_fx:
		VfxArt.glow(self,p,r*1.2,Color("1b2a6e"),.5+.35*prime)
		VfxArt.glow(self,p,r*.6,Color("05060f"),.65+.2*prime)
		var spin: float=time*(1.1+prime*2.4)
		for arm in range(5):
			var pts:=PackedVector2Array();var cols:=PackedColorArray()
			for i in range(25):
				var s: float=i/24.0;var a: float=spin+arm*TAU/5+s*3.4
				pts.append(p+Vector2.from_angle(a)*r*(1-s*.88))
				cols.append(Color(Color("5fd0ff").lerp(Color("9a6bff"),s),(.55+.3*prime)*(1-s*.5)*minf(1,s*6)))
			draw_polyline_colors(pts,cols,5.0-arm%2*2.0,VfxArt.aa)
		VfxArt.arc(self,p,r,0,TAU,64,Color("8fd8ff",.45+.4*prime),2.5+2*prime,VfxArt.aa)
	if prime<=0:return
	for i in range(12):
		var ph: float=fposmod(time*1.4+i*.083,1.0);var a: float=i*TAU/12+time*.7+ph*1.2
		VfxArt.flare(self,p+Vector2.from_angle(a)*r*(1-ph*.85),a+.5,30*(1-ph)+6,Color("b8d8ff"),.75*(1-ph)*prime)
		VfxArt.star(self,p+Vector2.from_angle(a)*r*(1-ph*.85),6*(1-ph)+2,Color("ffffff"),.8*(1-ph)*prime,a)
## 태초의 폭발: a dark tide flashing out with light at its edge.
func _primal_nova(e: Dictionary,t: float) -> void:
	var p: Vector2=e.point;var reach: float=float(e.radius)*(1-pow(1-minf(1,t*1.4),3))
	VfxArt.glow(self,p,float(e.radius)*.7*(1-t),Color("ffffff"),.9*(1-t)*(1-t))
	VfxArt.arc(self,p,reach,0,TAU,96,Color("1a1030",.75*(1-t)),36*(1-t)+2,VfxArt.aa)
	VfxArt.arc(self,p,reach,0,TAU,96,Color("cbb8ff",1-t),7*(1-t)+1,VfxArt.aa)
	VfxArt.arc(self,p,reach*.8,0,TAU,72,Color("6fd8ff",.6*(1-t)),4*(1-t)+1,VfxArt.aa)
	for i in range(18):
		var a: float=i*TAU/18+.17;VfxArt.flare(self,p+Vector2.from_angle(a)*reach*.55,a,reach*.5,Color("d8e2ff"),.8*(1-t))
	for k in range(4):
		var a: float=k*TAU/4+t*5;VfxArt.ribbon(self,p,reach*.55,a,a+1.5,18*(1-t)+2,Color("9a6bff"),.7*(1-t))
## 여명: the light sword whirls around 엑시온 칼리버 (its light trail is the whirl shader; without
## shaders, drawn ribbons and crescents).
func _dawn_whirl(e: Dictionary,t: float) -> void:
	var p: Vector2=e.point;var r: float=float(e.radius);var fade: float=1-t*t
	var a: float=ShaderFxLayer.whirl_head(float(e.angle),t)
	if not use_shader_fx:
		var turn: float=1-pow(1-t,2)
		VfxArt.ribbon(self,p,r*.78,a-2.8,a,30,Color("ffd65c"),.45*fade)
		VfxArt.ribbon(self,p,r*.8,a-1.9,a,14,Color("fff3c0"),.8*fade)
		for k in range(3):
			var at: float=float(e.angle)+k*2.2;var appear: float=clampf((turn*TAU*1.25-k*2.2)/1.2,0,1)
			if appear>0:VisualShapes.slash(self,p,r*(.92+.06*k),at-.9,at+.9,Color("ffe9a0"),18,.85*appear*fade)
	# Afterimages trailing the blade, then the sword itself.
	for k in range(3,0,-1):_light_sword(p,r,a-k*.32,fade*(.22-k*.05))
	_light_sword(p,r,a,fade)
func _light_sword(p: Vector2,r: float,a: float,alpha: float) -> void:
	if alpha<=.01:return
	var d:=Vector2.from_angle(a);var n:=d.orthogonal()
	var base: Vector2=p+d*r*.24;var tip: Vector2=p+d*r*1.0
	VfxArt.glow(self,(base+tip)*.5,r*.5,Color("ffd65c"),.55*alpha,.4)
	var edge:=Color("fffdf2",alpha);var core:=Color("dfe9ff",alpha);var shade:=Color("9fb4e8",alpha)
	draw_polygon(PackedVector2Array([base+n*8,tip-d*18+n*6,tip,tip-d*18-n*6,base-n*8]),PackedColorArray([shade,edge,Color("ffffff",alpha),core,shade]))
	draw_line(base+d*4,tip-d*22,Color("ffe9a0",alpha*.9),2.5,VfxArt.aa)
	draw_polygon(PackedVector2Array([base+n*17,base+n*13+d*5,base-n*13+d*5,base-n*17,base-n*13-d*4,base+n*13-d*4]),PackedColorArray([Color("f2c14e",alpha)]))
	draw_circle(base,4.5,Color("7fe0ff",alpha));draw_line(base-d*4,base-d*20,Color("6a4424",alpha),6,VfxArt.aa)
	VfxArt.star(self,tip,22,Color("ffffff"),alpha,a);VfxArt.flare(self,tip,a+PI*.5,26,Color("fff3c0"),alpha*.8)

## 저주: a violet tendril lashes from the cursed one to the enemy it hurts.
func _curse_lash(e: Dictionary,t: float) -> void:
	var a: Vector2=e.point;var b: Vector2=e.get("to",a);var span: Vector2=b-a
	if span.length()<1:return
	var n: Vector2=span.orthogonal().normalized();var bend: float=span.length()*.18*sin(float(e.angle)*3.0)
	var reach: float=minf(1,t*4);var fade: float=1-t
	var left:=PackedVector2Array();var right:=PackedVector2Array()
	for i in range(17):
		var s: float=i/16.0*reach;var at: Vector2=a+span*s+n*bend*sin(s*PI)+n*sin(s*18+real_age*20)*3
		var w: float=(7*(1-s)+1.5)*fade
		left.append(at+n*w);right.append(at-n*w)
	right.reverse()
	var tip: Vector2=a+span*reach+n*bend*sin(reach*PI)
	VfxArt.glow(self,a,30,Color("b46aff"),.5*fade);VfxArt.glow(self,tip,34*fade+10,Color("c98aff"),.7*fade)
	draw_colored_polygon(left+right,Color("6a1f9a",.85*fade))
	var core:=PackedVector2Array()
	for i in range(17):var s: float=i/16.0*reach;core.append(a+span*s+n*bend*sin(s*PI)+n*sin(s*18+real_age*20)*3)
	draw_polyline(core,Color("b46aff",.35*fade),9*fade+2,VfxArt.aa)
	draw_polyline(core,Color("e8c8ff",.9*fade),2.5,VfxArt.aa)
	if reach>=1:
		for i in range(6):draw_line(tip,tip+Vector2.from_angle(i*TAU/6+float(e.angle))*(12+26*t),Color("e8c8ff",.8*fade),2,VfxArt.aa)
	if reach>=1:VfxArt.glow(self,b,34,Color("b46aff"),.8*fade);VfxArt.star(self,b,16*fade+4,Color("ffffff"),fade,float(e.angle))
## 거센 바람: pale wind streaks sweeping over the arena.
func _gale() -> void:
	var span: Vector2=ArenaMap.hi(0)
	for i in range(18):
		var speed: float=260+60*VisualParticles.noise(i*3.1)
		var x: float=fposmod(real_age*speed+i*173.0,span.x+300)-150;var y: float=fposmod(i*97.0+sin(real_age*.7+i)*30,span.y)
		var len: float=60+50*VisualParticles.noise(i*1.7)
		VisualShapes.streak(self,Vector2(x,y),.12,len,3,Color("e8f6ff"),.18+.12*VisualParticles.noise(i*5.3))
## 군주의 손아귀: one big black thorn with a glowing red edge bursts up out of the ground, with
## smaller thorns shooting up around it at random, in a swirl of red strokes; they sink back down.
func _dark_spikes(e: Dictionary,t: float) -> void:
	var p: Vector2=e.point;var r: float=e.radius;var seed: float=float(e.get("seed",0))
	# 군주 red by default; 파멸의 손 passes its violet.
	var tint: Color=e.get("tint",Color("ff2a3a"))
	var fade: float=1-smoothstep(.8,1.0,t)
	var out: float=1-pow(1-minf(1,t*2.5),3)
	for k in range(3):
		var a: float=seed+k*TAU/3+out*1.4
		ToonFx.stroke(self,ToonFx.arc(p,r*(.7+.6*out),a,a+1.6),10*fade+1,tint,fade,.3)
	ToonFx.speed_lines(self,p,r*.4,r*(.7+1.1*out),10,seed,tint.lightened(.1),1-smoothstep(.15,.45,t))
	var spikes: Array=[[Vector2.ZERO,r*2.6,r*.62,0.0]]
	for k in range(6):
		var a: float=VisualParticles.noise(seed+k*7.1)*TAU;var d: float=.45+.55*VisualParticles.noise(seed+k*3.7)
		spikes.append([Vector2(cos(a)*r*1.1*d,sin(a)*r*.45*d),r*(.7+.8*VisualParticles.noise(seed+k*5.3)),r*(.22+.14*VisualParticles.noise(seed+k*2.9)),.04+.12*VisualParticles.noise(seed+k*9.1)])
	spikes.sort_custom(func(x,y):return x[0].y<y[0].y)
	for sp in spikes:
		var g: float=clampf((t-float(sp[3]))/.16,0,1)
		if g<=0:continue
		var grow: float=1+2.7*pow(g-1,3)+1.7*pow(g-1,2)
		grow*=1-smoothstep(.62,.95,t)
		if grow<=.01:continue
		var foot: Vector2=p+sp[0];var h: float=float(sp[1])*grow;var w: float=float(sp[2])
		var lean: float=(VisualParticles.noise(seed+foot.x)-.5)*w*.8
		var tip: Vector2=foot+Vector2(lean,-h)
		var l: Vector2=foot+Vector2(-w*.5,0);var rr: Vector2=foot+Vector2(w*.5,0)
		for k in range(4):VfxArt.glow(self,foot.lerp(tip,k/3.0),w*(1.3-k*.2),tint,.4*fade)
		draw_primitive(PackedVector2Array([l,rr,tip]),PackedColorArray([Color("080204",fade)]),PackedVector2Array())
		draw_polyline(PackedVector2Array([l,tip,rr]),Color(tint.lightened(.15),fade),2,VfxArt.aa)

## 포병: the cannon is set down in front of it for each shot — it settles during the windup while a
## shell slides into the barrel, kicks back on the shot and is lifted away in the recovery. 폭격
## glows round its feet.
func _draw_artillery() -> void:
	for u in battle.units:
		if not u.alive or u.data.type_id!=CharacterCatalog.ARTILLERY:continue
		var s: float=u.combat_scale()
		if u.state_value("bombardTime")>0:
			draw_set_transform_matrix(parent_transform*Transform2D(0,Vector2(1,.42),0,u.position+Vector2(0,20)*s))
			VfxArt.arc(self,Vector2.ZERO,34*s,real_age*2,real_age*2+TAU*.8,32,Color("ff8a3d",.7),3,true)
			draw_set_transform_matrix(parent_transform)
		if u.combat_state==CombatController.State.IDLE:continue
		var prof: AttackData=u.combat.profile(u)
		var windup: bool=u.combat_state==CombatController.State.WINDUP
		var k: float=clampf(u.combat.phase_time/maxf(.001,prof.windup if windup else prof.active if u.combat_state==CombatController.State.ACTIVE else prof.recovery),0,1)
		var set: float=minf(1,k*3) if windup else 1.0-k if u.combat_state==CombatController.State.RECOVERY else 1.0
		var kick: float=-8*sin(k*PI) if u.combat_state==CombatController.State.ACTIVE else 0.0
		var a: float=u.combat.aim_angle;var dir: Vector2=Vector2.from_angle(a)
		var base: Vector2=u.position+dir*(20+kick)*s+Vector2(0,10)*s
		var c: float=set
		draw_set_transform_matrix(parent_transform*Transform2D(a,Vector2.ONE*s,0,base))
		# Wheels, carriage and barrel.
		draw_circle(Vector2(-4,9),7,Color("2a1e14",c));draw_circle(Vector2(-4,9),4.5,Color("8a5a32",c))
		draw_colored_polygon(PackedVector2Array([Vector2(-14,4),Vector2(10,2),Vector2(10,8),Vector2(-14,10)]),Color("5a3a22",c))
		draw_rect(Rect2(-8,-6,34,11),Color("1c2228",c));draw_rect(Rect2(-7,-5,32,9),Color("5c6670",c))
		draw_rect(Rect2(24,-7,6,13),Color("1c2228",c));draw_line(Vector2(-6,-3),Vector2(22,-3),Color("9aa6b0",c*.8),1.5)
		if windup:
			# The shell slides in; the fuse glows brighter as it loads.
			var load: float=clampf((k-.3)/.7,0,1)
			if load>0:draw_circle(Vector2(-14+load*10,-1),4.5,Color("e8c070",c));draw_circle(Vector2(-14+load*10,-1),2.2,Color("fff4d1",c))
			VfxArt.glow(self,Vector2(-9,-7),6+6*k,Color("ffb347"),.3+.5*k)
		draw_set_transform_matrix(parent_transform)



## 감시탑: a stone base under it; the front row's beam runs to its target (white-gold, flickering),
## the back row's eye glows violet.
func _draw_watch_towers() -> void:
	for u in battle.units:
		if not u.alive or u.data.type_id!=CharacterCatalog.WATCH_TOWER:continue
		var s: float=u.combat_scale();var front: bool=u.state_value("towerFront")>0
		var col: Color=Color("fff0b0") if front else Color("b9a8ff")
		draw_set_transform_matrix(parent_transform*Transform2D(0,Vector2(1,.42),0,u.position+Vector2(0,22)*s))
		draw_circle(Vector2.ZERO,30*s,Color("3a3f4a",.55));VfxArt.arc(self,Vector2.ZERO,30*s,0,TAU,40,Color(col,.6),2.5,true)
		draw_set_transform_matrix(parent_transform)
		VfxArt.glow(self,u.position+Vector2(0,-34)*s,12*s,col,.35+.15*sin(real_age*4+u.battle_id))
		if not front:continue
		var t=battle.find_actor(str(u.character_specific_state.get("beamTarget","")))
		if t==null or not t.alive:continue
		var from: Vector2=u.position+Vector2(0,-30)*s;var to: Vector2=t.position
		var w: float=(5+1.5*sin(real_age*30))*s
		draw_line(from,to,Color("ffd36b",.35),w*2.4,true);draw_line(from,to,Color("fff4d1",.9),w,true);draw_line(from,to,Color(1,1,1),w*.35,true)
		VfxArt.glow(self,to,16*s,Color("ffe08a"),.6)

## 특이점: when each side's black hole last grew (real_age), for its flare.
## 진홍빛 선혈: when each 백작 last drank (battle_id -> real_age), for the orb's flare.
var count_absorb: Dictionary = {}
var hole_flash: Dictionary = {}
const COUNT_SPIKE=preload("res://assets/vfx/count_spike.png")
const HOLE_FLASH: float = .9
func hole_flare(hole: Dictionary) -> float:return clampf(1-(real_age-float(hole_flash.get(int(hole.team),-99)))/HOLE_FLASH,0,1)
## 특이점's black hole: a wide dark pull on the field, a tilted disk of hot light orbiting it, a
## bright photon ring, debris and light streaking in along the spiral, twin jets of light above and
## below, and (without shaders) the drawn hole itself. The shader layer adds the bent light, the
## burning disk and the black core. `flash` (1 → 0) is the flare after it grows.
func _singularity(p: Vector2,r: float,flash: float=0.0) -> void:
	var tm: float=real_age;var grow: float=r/SynergyCatalog.HOLE_RADIUS
	VfxArt.glow(self,p,r*2.1,Color("12051f"),.55)
	VfxArt.glow(self,p,r*1.4,Color("6f36cb"),.35+.08*sin(tm*3)+.35*flash)
	# The accretion disk (the shader draws its own): hot light streaming round the core on a tilted ring.
	for i in range(0 if use_shader_fx else 56):
		var a: float=i*TAU/56+tm*1.7;var q: Vector2=p+Vector2(cos(a)*r*.8,sin(a)*r*.27)
		var col: Color=Color("ffd9f4").lerp(Color("8f5cff"),.5+.5*cos(a*2+tm*1.3))
		VfxArt.glow(self,q,(6+3*sin(a*3+tm*5))*grow*(1+.5*flash),col,(.32 if sin(a)>0 else .16)+.35*flash)
	VfxArt.arc(self,p,r*.36,0,TAU,48,Color("f4ecff",.5+.45*flash),2+3*flash,VfxArt.aa)
	VfxArt.arc(self,p,r,0,TAU,72,Color("b89bfa",.55+.4*flash),2+2*flash,VfxArt.aa)
	# Its flare after growing: a white-violet bloom and a ring rolling out.
	if flash>0:
		VfxArt.glow(self,p,r*(1.1+.5*(1-flash)),Color("e8dcff"),.55*flash)
		VfxArt.arc(self,p,r*(1+.9*(1-flash)),0,TAU,72,Color("f1e6ff",.8*flash),4*flash+1,VfxArt.aa)
		for i in range(8):VfxArt.star(self,p+Vector2.from_angle(i*TAU/8+tm)*r*(.6+.5*(1-flash)),(6+8*flash)*grow,Color("f4ecff"),flash,tm*2+i)
	for k in range(3):
		var rr: float=r*(1.05+fposmod(-tm*.45+k/3.0,1.0)*.9)
		VfxArt.arc(self,p,rr,0,TAU,72,Color("a878f5",.32*(rr-r)/(r*.9)*(1-(rr-r)/(r*.9))*4),2.5,VfxArt.aa)
	# Debris and light pulled in on the spiral, faster as they near the core.
	for i in range(40):
		var t: float=fposmod(tm*.5+i*.0731,1.0);var a: float=i*2.399+tm*.6+t*t*5.5
		var d: float=r*1.9*(1-t)+r*.22*t;var at: Vector2=p+Vector2.from_angle(a)*d;var tang: float=a+PI*.5+.6
		var al: float=sin(t*PI)*.9
		if i%3==0:VisualShapes.streak(self,at,tang,10+26*t,2+2*t,Color("e6d4ff"),al*.7)
		else:VfxArt.star(self,at,2+4*t,Color("ceb2ff") if i%2==0 else Color("ffb8ea"),al,a)
	# Relativistic jets, up and down, pulsing.
	var jet: float=.6+.4*sin(tm*5)
	for sgn in [-1,1]:
		var dirj:=Vector2(0,sgn);var root: Vector2=p+dirj*r*.25
		VisualShapes.streak(self,root+dirj*r*.9,dirj.angle(),r*2.0*jet,r*.16,Color("b89bfa"),.4*jet)
		VisualShapes.streak(self,root+dirj*r*.6,dirj.angle(),r*1.2*jet,r*.06,Color("f4ecff"),.75*jet)
	if not use_shader_fx:
		VfxArt.field(self,{"kind":"blackhole","point":CharacterPersistence.point(p),"radius":r,"life":1.0},tm,ZONE_COLORS["blackhole"])

## 신앙 부름: black and red energy streams into the field's middle, the core swelling and the
## glow tightening, with a cross flickering in it near the end.
func _apostle_gather(k: float) -> void:
	var p: Vector2=SynergyCatalog.apostle_point();var tm: float=real_age;k=clampf(k,0,1)
	VfxArt.glow(self,p,260+120*k,Color("12030a"),.5+.3*k)
	VfxArt.glow(self,p,60+140*k,Color("c8242e"),.35+.45*k+.08*sin(tm*12))
	VfxArt.arc(self,p,300*(1-k)+60,0,TAU,72,Color("ff3a4a",.35+.4*k),3,VfxArt.aa)
	for i in range(36):
		var f: float=fposmod(tm*.9+i*.0613,1.0);var a: float=i*2.399+tm*.8+f*2.5;var d: float=420*(1-f)+30
		var at: Vector2=p+Vector2.from_angle(a)*d
		VisualShapes.streak(self,at,a+PI,18+40*f,2+3*f,Color("ff3a4a") if i%3 else Color("2a0610"),sin(f*PI)*.8)
	draw_circle(p,14+46*k,Color("08000a",.9))
	VfxArt.arc(self,p,16+48*k,0,TAU,48,Color("ff8a7a",.8),2.5,VfxArt.aa)
	if k>.6:VfxArt.cross(self,p,(80+160*k)*(k-.6)/.4,4+6*k,Color("ff3a4a"),(k-.6)/.4*(.6+.4*sin(tm*30)),0,4)

## 벨라트릭스 palettes: [deep, mid, bright, star]. Blue-green cosmos round allies, red-violet round enemies.
const BELLA_ALLY: Array = [Color("06233f"), Color("23a8e0"), Color("4dffb4"), Color("e4fff6")]
const BELLA_FOE: Array = [Color("2e0628"), Color("d0306e"), Color("9a50ff"), Color("ffe2f2")]
## 벨라트릭스: a nebula whirl. Soft clouds of light make up its spiral arms, star dust orbits in it
## (inner stars faster), a bright core shines in its eye; with `vortex` the arms wind tighter and the
## dust falls inward.
func _bella_galaxy(at: Vector2,r: float,spin: float,pal: Array,alpha: float,vortex: bool) -> void:
	var deep: Color=pal[0];var mid: Color=pal[1];var hi: Color=pal[2];var dust: Color=pal[3]
	VfxArt.glow(self,at,r*1.2,deep,.45*alpha);VfxArt.glow(self,at,r*.85,mid,.22*alpha);VfxArt.glow(self,at,r*.62,deep,.6*alpha)
	var arms: int=3
	var turns: float=4.6 if vortex else 3.4
	for arm in range(arms):
		for k in range(18):
			var q: float=(k+.5)/18.0;var ang: float=spin+arm*TAU/arms+q*turns
			var pos: Vector2=at+Vector2.from_angle(ang)*r*(.1+.88*q)
			var size: float=r*(.06+.15*q)*(1.0+.25*sin(real_age*2.3+k*1.3+arm))
			var col: Color=hi.lerp(mid,q*.8) if (k+arm)%3!=0 else mid.lightened(.15)
			VfxArt.glow(self,pos,size*2.0,col,(.45-.2*q)*alpha);VfxArt.glow(self,pos,size,col.lightened(.3),(.95-.35*q)*alpha)
			# a wisp trailing each cloud, drawn out along the arm
			var wisp: Vector2=at+Vector2.from_angle(ang-.22)*r*(.1+.88*q)*1.04
			VfxArt.glow(self,wisp,size*.55,hi if k%2==0 else mid,(.35-.2*q)*alpha,.6)
			if k%3==1:VfxArt.star(self,pos,(2.5+3*q)*(1.4 if k%6==1 else 1.0),dust,(.7+.3*sin(real_age*6+k))*alpha*(1-q*.4),real_age*2+k)
	# a fine glowing thread along each arm so the spiral reads at a glance
	for arm in range(arms):
		var thread:=PackedVector2Array();var tc:=PackedColorArray()
		for k in range(30):
			var q: float=k/29.0;thread.append(at+Vector2.from_angle(spin+arm*TAU/arms+q*turns)*r*(.1+.88*q));tc.append(Color(dust,(.85*(1-q)+.1)*alpha))
		draw_polyline_colors(thread,tc,1.6,VfxArt.aa)
	for i in range(34):
		var h: float=fmod(i*0.618,1.0)
		var life: float=fmod(real_age*(.45 if vortex else .2)+h,1.0)
		var rad: float=r*((1.05-life) if vortex else (.12+.85*h))
		var ang2: float=spin*(2.4-1.4*rad/r)+i*2.39+(life*4.0 if vortex else 0)
		var tw: float=(.45+.55*sin(real_age*5+i*1.7))*alpha*(sin(life*PI) if vortex else 1.0)
		VfxArt.star(self,at+Vector2.from_angle(ang2)*rad,(1.8+2.6*h)*(1.6 if i%7==0 else 1.0),dust if i%3==0 else (hi if i%3==1 else mid.lightened(.4)),.9*tw,real_age*2+i)
	draw_arc(at,r,0,TAU,64,Color(mid.lightened(.3),.22*alpha),1.5,VfxArt.aa)
	VfxArt.glow(self,at,r*.32,hi,.55*alpha);VfxArt.glow(self,at,r*.16,dust,.85*alpha)

## A cross of light made of tapered lines (no polygons, so thin beams never fail to draw).
func _beam_cross(p: Vector2,length: float,width: float,color: Color,alpha: float=1,angle: float=0,_points: int=4,_diagonal: float=.6) -> void:
	if length<=0 or alpha<=0:return
	for k in range(4):
		var d:=Vector2.from_angle(angle+k*TAU/4)
		for seg in range(4):
			var a0: float=seg/4.0;var a1: float=(seg+1)/4.0
			draw_line(p+d*length*a0,p+d*length*a1,Color(color,alpha*(1-a0*.6)),maxf(1,width*(1-a0)),VfxArt.aa)
	draw_circle(p,width*1.1,Color(1,1,1,alpha))

## 종말's cross: a plain black cross; only its outline glows red (soft strokes that follow its shape).
func _doom_cross(p: Vector2,size: float,glow: Color,alpha: float,_angle: float) -> void:
	if alpha<=0 or size<=1:return
	var w: float=size*.13;var up: float=size*.9;var down: float=size*1.6;var arm: float=size*.62;var bar: float=-size*.42
	var o:=PackedVector2Array([p+Vector2(-w,-up),p+Vector2(w,-up),p+Vector2(w,bar-w),p+Vector2(arm,bar-w),p+Vector2(arm,bar+w),p+Vector2(w,bar+w),
		p+Vector2(w,down),p+Vector2(-w,down),p+Vector2(-w,bar+w),p+Vector2(-arm,bar+w),p+Vector2(-arm,bar-w),p+Vector2(-w,bar-w)])
	var ring:=o.duplicate();ring.append(o[0])
	for k in [[w*2.6,.12],[w*1.6,.22],[w*.9,.45]]:draw_polyline(ring,Color(glow,float(k[1])*alpha),float(k[0]),VfxArt.aa)
	draw_rect(Rect2(p+Vector2(-w,-up),Vector2(w*2,up+down)),Color(.02,0,.005,alpha))
	draw_rect(Rect2(p+Vector2(-arm,bar-w),Vector2(arm-w,w*2)),Color(.02,0,.005,alpha));draw_rect(Rect2(p+Vector2(w,bar-w),Vector2(arm-w,w*2)),Color(.02,0,.005,alpha))
	draw_polyline(ring,Color("ff5a64",alpha),1.8,VfxArt.aa)
