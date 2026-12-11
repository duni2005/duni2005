class_name WeaponMotion
extends RefCounted
## Read-only source animation adapter. No target tracking, simulation timers or combat RNG.
const DATA=preload("res://scripts/presentation/weapon_motion_data.gd").DATA
static var sheets: Array[Texture2D]=[]
static func phase_progress(u: BattleUnit) -> float:
	var p: AttackData=u.combat.profile(u)
	var duration: float=p.windup if u.combat_state==CombatController.State.WINDUP else p.active if u.combat_state==CombatController.State.ACTIVE else p.recovery
	return clampf(u.combat.phase_time/maxf(.00001,duration),0,1)
static func sword_attack(u: BattleUnit) -> bool:
	if u.data.type_id not in [0,3,10,14,16,19,CharacterCatalog.ROYAL_WARRIOR]:return false
	if not u.lost_sword.is_empty():return false
	if u.data.type_id==16:
		var swing: int=int(u.state_value("paladinSwings"))-(0 if u.combat_state==CombatController.State.WINDUP else 1)
		return posmod(swing,2)==1
	return true
static func pose_progress(u: BattleUnit) -> float:
	var t: float=phase_progress(u)
	if not sword_attack(u):return t
	# Visual anticipation and snap only; actual windup/active/recovery are untouched.
	if u.combat_state==CombatController.State.WINDUP:return 1-pow(1-t,2.5)
	if u.combat_state==CombatController.State.ACTIVE:return 1-pow(1-t,3)
	return t
static func pose(u: BattleUnit) -> Dictionary:
	var variant: String="basic";var type: int=u.data.type_id;var index: int=0;var angle: float=u.facing;var weapon_scale: float=1
	# 강화된 샷건 마스터 carries the shotgun's gun (a little bigger); its ultimate is a reload.
	# 왕실 전사 swings the warrior's sword, bigger.
	if type==CharacterCatalog.ROYAL_WARRIOR:type=0;weapon_scale=1.3
	if type==CharacterCatalog.SHOTGUN_MASTER:
		type=7;weapon_scale=1.15
		if not u.ultimate.cast.is_empty():return {"key":"7:reload","index":1+int(fposmod(u.battle.clock.elapsed*14,DATA.samples)),"angle":u.facing,"weapon_scale":weapon_scale}
	if not u.ultimate.cast.is_empty():
		variant="ultimate";index=roundi(clampf(float(u.ultimate.cast.t)/maxf(.001,float(u.ultimate.cast.duration)),0,1)*(DATA.samples-1));angle=float(u.ultimate.cast.angle)
		if type==0:
			var charge: float=clampf(float(u.ultimate.cast.t)/maxf(.001,float(u.ultimate.cast.duration)),0,1)
			variant="basic";index=1+roundi((1-pow(1-charge,2.5))*(DATA.samples-1));weapon_scale=1.12+.28*charge
	elif type==10 and u.state_value("guardRemaining")>0:variant="guard"
	elif type in [6,7,23] and u.state_value("reloadRemaining")>0:
		variant="reload";index=1+int(fposmod(u.battle.clock.elapsed*8,DATA.samples))
	elif u.combat_state!=CombatController.State.IDLE:
		angle=u.combat.aim_angle
		var combo: int=int(u.combat.attack_metadata.get("combo",0))
		if type in [9,14] and combo>0:variant="combo%d"%mini(2,combo)
		if type==16:
			# Swings increments at release: active/recovery refer to the previous swing.
			var swing: int=int(u.state_value("paladinSwings"))-(0 if u.combat_state==CombatController.State.WINDUP else 1)
			if posmod(swing,2)==1:variant="sword"
		index=1+(u.combat_state-1)*int(DATA.samples)+roundi(pose_progress(u)*(DATA.samples-1))
	elif type==19 and bool(u.character_specific_state.get("saintFallen",false)):variant="fallen"
	elif type==18 and bool(u.character_specific_state.get("tankFlameReady",false)):variant="flame"
	return {"key":"%d:%s"%[type,variant],"index":index,"angle":angle,"weapon_scale":weapon_scale}
static func draw(canvas: CanvasItem,pose_data: Dictionary,alpha: float=1) -> void:
	if sheets.is_empty():
		for i in range(DATA.sheets):sheets.append(load("res://assets/motion/weapons_%d.png"%i))
	if not DATA.banks.has(pose_data.key):
		# Characters added after the web capture have no baked pose sheet; draw a simple prop.
		_draw_prop(canvas,int(String(pose_data.key).get_slice(":",0)),float(pose_data.get("index",0)),alpha);return
	var bank: Array=DATA.banks[pose_data.key]
	var frame: Dictionary=DATA.frames[int(bank[clampi(int(pose_data.index),0,bank.size()-1)])]
	var r: Array=frame.rect;var offset: Array=frame.offset
	canvas.draw_texture_rect_region(sheets[int(frame.sheet)],Rect2(offset[0],offset[1],r[2],r[3]),Rect2(r[0],r[1],r[2],r[3]),Color(1,1,1,alpha))
## A weapon lying loose (두비두밤's dropped sword): the unit's idle weapon frame, centred on the
## origin of `xf` and turned with it, so it matches the sword it carries.
static func draw_loose(canvas: CanvasItem,type: int,xf: Transform2D,alpha: float=1) -> bool:
	if sheets.is_empty():
		for i in range(DATA.sheets):sheets.append(load("res://assets/motion/weapons_%d.png"%i))
	var key: String="%d:basic"%type
	if not DATA.banks.has(key):
		# Hand-drawn props (말뚝's mallet, staves, guns, the flask...) lie loose the same way.
		if not type in [26,30,31,32,34,44,45,54]+LATER_WEAPONS:return false
		canvas.draw_set_transform_matrix(xf*Transform2D(0,Vector2(-28,-6)));_draw_prop(canvas,type,0,alpha);return true
	var frame: Dictionary=DATA.frames[int(DATA.banks[key][0])];var r: Array=frame.rect
	canvas.draw_set_transform_matrix(xf)
	canvas.draw_texture_rect_region(sheets[int(frame.sheet)],Rect2(-r[2]*.5,-r[3]*.5,r[2],r[3]),Rect2(r[0],r[1],r[2],r[3]),Color(1,1,1,alpha))
	return true
static func _draw_prop(canvas: CanvasItem,type: int,index: float,alpha: float) -> void:
	if type in LATER_WEAPONS:_draw_later(canvas,type,clampf(index/maxf(1,DATA.samples*3),0,1),alpha);return
	# Local space: +x is the facing / aim direction, origin at the unit centre.
	var swing: float=sin(clampf(index/maxf(1,DATA.samples*3),0,1)*PI)*.9
	match type:
		26:
			# Points are rotated by hand: draw_set_transform would replace the caller's unit transform.
			var turn:=Transform2D(-.9+swing*1.8,Vector2.ZERO)
			canvas.draw_line(turn*Vector2(12,6),turn*Vector2(44,6),Color(Color("8a5a3b"),alpha),4)
			canvas.draw_colored_polygon(PackedVector2Array([turn*Vector2(38,-6),turn*Vector2(52,-6),turn*Vector2(52,16),turn*Vector2(38,16)]),Color(Color("172326"),alpha))
			canvas.draw_colored_polygon(PackedVector2Array([turn*Vector2(39,-5),turn*Vector2(51,-5),turn*Vector2(51,15),turn*Vector2(39,15)]),Color(Color("c9a06b"),alpha))
		27:
			canvas.draw_rect(Rect2(18,6,9,11),Color(Color("172326"),alpha));canvas.draw_rect(Rect2(19,7,7,9),Color(Color("ffd166"),alpha*.9))
		28:
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(26,-9),Vector2(36,8),Vector2(16,8)]),Color(Color("bdf0ff"),alpha*.9))
			canvas.draw_polyline(PackedVector2Array([Vector2(26,-9),Vector2(36,8),Vector2(16,8),Vector2(26,-9)]),Color(Color("ffffff"),alpha),1.5)
		32:
			# Flame nozzle on a hose, with a pilot flame at the tip.
			canvas.draw_line(Vector2(10,10),Vector2(20,6),Color(Color("5c6066"),alpha),4)
			canvas.draw_rect(Rect2(18,1,18,8),Color(Color("172326"),alpha));canvas.draw_rect(Rect2(19,2,16,6),Color(Color("8d949e"),alpha))
			canvas.draw_rect(Rect2(34,0,5,10),Color(Color("3a3f45"),alpha))
			canvas.draw_circle(Vector2(42,5),3.5,Color(Color("ff8a3d"),alpha*.9));canvas.draw_circle(Vector2(42,5),1.8,Color(Color("ffe08a"),alpha))
		45:
			# A small glass flask of glowing green held out.
			canvas.draw_circle(Vector2(26,8),7,Color(Color("172326"),alpha));canvas.draw_circle(Vector2(26,8),6,Color(Color("8fe86a"),alpha*.9))
			canvas.draw_rect(Rect2(24,-3,4,6),Color(Color("dfe6ee"),alpha));canvas.draw_circle(Vector2(24,6),1.6,Color(1,1,1,alpha*.8))
		44:
			# A heavy Desert Eagle: short chunky gunmetal slide, brass-trimmed grip, kicked up a
			# little at the end of each shot.
			var kick:=Transform2D(-swing*.6,Vector2.ZERO)
			canvas.draw_colored_polygon(PackedVector2Array([kick*Vector2(13,-1),kick*Vector2(35,-1),kick*Vector2(35,9),kick*Vector2(13,9)]),Color(Color("11161c"),alpha))
			canvas.draw_colored_polygon(PackedVector2Array([kick*Vector2(14,0),kick*Vector2(34,0),kick*Vector2(34,8),kick*Vector2(14,8)]),Color(Color("4a525e"),alpha))
			canvas.draw_line(kick*Vector2(15,2),kick*Vector2(33,2),Color(Color("9aa4b2"),alpha),1.5)
			canvas.draw_rect(Rect2(kick*Vector2(33,3),Vector2(3,3)),Color(Color("11161c"),alpha))
			canvas.draw_colored_polygon(PackedVector2Array([kick*Vector2(14,7),kick*Vector2(23,7),kick*Vector2(21,21),kick*Vector2(12,21)]),Color(Color("11161c"),alpha))
			canvas.draw_colored_polygon(PackedVector2Array([kick*Vector2(15,8),kick*Vector2(22,8),kick*Vector2(20,20),kick*Vector2(13,20)]),Color(Color("8a5a36"),alpha))
			canvas.draw_line(kick*Vector2(16,10),kick*Vector2(14,19),Color(Color("d9a45a"),alpha),1.2)
		54:
			# 붉은 매그넘: a long dark-red revolver with a drum, kicked up at each shot.
			var kick:=Transform2D(-swing*.6,Vector2.ZERO)
			canvas.draw_colored_polygon(PackedVector2Array([kick*Vector2(13,0),kick*Vector2(40,0),kick*Vector2(40,6),kick*Vector2(13,6)]),Color(Color("11161c"),alpha))
			canvas.draw_colored_polygon(PackedVector2Array([kick*Vector2(14,1),kick*Vector2(39,1),kick*Vector2(39,5),kick*Vector2(14,5)]),Color(Color("8a1e2a"),alpha))
			canvas.draw_circle(kick*Vector2(19,5),5,Color(Color("11161c"),alpha));canvas.draw_circle(kick*Vector2(19,5),3.8,Color(Color("5a5f68"),alpha))
			canvas.draw_colored_polygon(PackedVector2Array([kick*Vector2(13,6),kick*Vector2(20,6),kick*Vector2(17,20),kick*Vector2(10,20)]),Color(Color("11161c"),alpha))
			canvas.draw_colored_polygon(PackedVector2Array([kick*Vector2(14,7),kick*Vector2(19,7),kick*Vector2(16,19),kick*Vector2(11,19)]),Color(Color("4a2418"),alpha))
			canvas.draw_line(kick*Vector2(16,2),kick*Vector2(38,2),Color(Color("ff8a7a"),alpha),1.2)
		33:
			# A pair of feathered wings half spread.
			for side in [-1,1]:
				var tip:=Vector2(10,side*20)
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(4,side*4),tip,Vector2(22,side*12)]),Color(Color("e8f5ee"),alpha*.95))
				canvas.draw_polyline(PackedVector2Array([Vector2(4,side*4),tip,Vector2(22,side*12)]),Color(Color("6fbfa4"),alpha),1.5)
		34:
			# Crossbow: stock, bow limbs and a loaded bolt.
			canvas.draw_line(Vector2(12,6),Vector2(38,6),Color(Color("7a5536"),alpha),4)
			canvas.draw_arc(Vector2(34,6),11,-PI*.5,PI*.5,12,Color(Color("cfd6dd"),alpha),2.5)
			canvas.draw_line(Vector2(34,-5),Vector2(34,17),Color(Color("f1e6c8"),alpha*.8),1)
			canvas.draw_line(Vector2(22,6),Vector2(46,6),Color(Color("f6e7b0"),alpha),1.5)
		31:
			# Staff topped with an ice crystal.
			canvas.draw_line(Vector2(14,10),Vector2(34,-6),Color(Color("9fb7c9"),alpha),3)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(36,-16),Vector2(42,-7),Vector2(36,2),Vector2(30,-7)]),Color(Color("bfeaff"),alpha*.95))
			canvas.draw_polyline(PackedVector2Array([Vector2(36,-16),Vector2(42,-7),Vector2(36,2),Vector2(30,-7),Vector2(36,-16)]),Color(Color("ffffff"),alpha),1.2)
		30:
			canvas.draw_arc(Vector2(28,0),8,PI*.5,PI*1.5,12,Color(Color("e8434f"),alpha),5)
			canvas.draw_line(Vector2(28,-8),Vector2(36,-8),Color(Color("e8434f"),alpha),5);canvas.draw_line(Vector2(28,8),Vector2(36,8),Color(Color("e8434f"),alpha),5)
			canvas.draw_line(Vector2(34,-8),Vector2(37,-8),Color(Color("d9dde2"),alpha),5);canvas.draw_line(Vector2(34,8),Vector2(37,8),Color(Color("d9dde2"),alpha),5)
## Weapons of the units added later (all can be knocked away: WeaponDrop.HOLDERS).
const LATER_WEAPONS: Array[int] = [38,40,50,51,52,55,56,59,60,64,68,70]
## The attack swing over the whole attack (t: 0 idle → windup → active → recovery → 1): raised
## back during the windup, swept through during the active part, then back to rest.
static func _sweep(t: float) -> float:
	if t<=0:return .35
	if t<1.0/3:return lerpf(.35,-1.4,ease(t*3,.5))
	if t<2.0/3:return lerpf(-1.4,1.3,ease((t-1.0/3)*3,.4))
	return lerpf(1.3,.35,(t-2.0/3)*3)
## A thrust: pulled back during the windup, pushed out during the active part.
static func _thrust(t: float) -> float:
	if t<=0:return 0
	if t<1.0/3:return -8*t*3
	if t<2.0/3:return lerpf(-8,18,ease((t-1.0/3)*3,.4))
	return lerpf(18,0,(t-2.0/3)*3)
static func _blade(canvas: CanvasItem,xf: Transform2D,length: float,blade: Color,edge: Color,guard: Color,alpha: float,glow: Color=Color.TRANSPARENT) -> void:
	if glow.a>0:canvas.draw_colored_polygon(PackedVector2Array([xf*Vector2(8,-5),xf*Vector2(8+length,-2),xf*Vector2(12+length,0),xf*Vector2(8+length,2),xf*Vector2(8,5)]),Color(glow,glow.a*alpha))
	canvas.draw_line(xf*Vector2(-2,0),xf*Vector2(8,0),Color(Color("3a2a1e"),alpha),3.5)
	canvas.draw_line(xf*Vector2(8,-6),xf*Vector2(8,6),Color(guard,alpha),3)
	canvas.draw_colored_polygon(PackedVector2Array([xf*Vector2(9,-3),xf*Vector2(8+length,-2),xf*Vector2(12+length,0),xf*Vector2(8+length,2),xf*Vector2(9,3)]),Color(Color("11161c"),alpha))
	canvas.draw_colored_polygon(PackedVector2Array([xf*Vector2(10,-2),xf*Vector2(8+length,-1.2),xf*Vector2(10.5+length,0),xf*Vector2(8+length,1.2),xf*Vector2(10,2)]),Color(blade,alpha))
	canvas.draw_line(xf*Vector2(11,-.6),xf*Vector2(7+length,-.6),Color(edge,alpha),1)
static func _staff(canvas: CanvasItem,xf: Transform2D,shaft: Color,alpha: float) -> void:
	canvas.draw_line(xf*Vector2(12,14),xf*Vector2(32,-12),Color(Color("11161c"),alpha),4.5)
	canvas.draw_line(xf*Vector2(12,14),xf*Vector2(32,-12),Color(shaft,alpha),3)
static func _draw_later(canvas: CanvasItem,type: int,t: float,alpha: float) -> void:
	var hand:=Vector2(14,8)
	match type:
		40:_blade(canvas,Transform2D(_sweep(t),hand),30,Color("ff7a3d"),Color("ffe08a"),Color("8a3a1a"),alpha,Color(1,.45,.15,.35))
		60:_blade(canvas,Transform2D(_sweep(t),hand),34,Color("fff3b0"),Color("ffffff"),Color("ffd166"),alpha,Color(1,.95,.6,.35))
		64:_blade(canvas,Transform2D(_sweep(t),hand),32,Color("2a1838"),Color("b48cff"),Color("5a3a7a"),alpha,Color(.6,.35,1,.3))
		70:_blade(canvas,Transform2D(_sweep(t),hand),34,Color("cfeaff"),Color("ffffff"),Color("4a6a8a"),alpha,Color(.6,.9,1,.3))
		56:
			# 방패검: a short sword swung, the round lightning shield held in front.
			_blade(canvas,Transform2D(_sweep(t),hand),22,Color("d9dde2"),Color("ffffff"),Color("8a6a3a"),alpha)
			var c:=Vector2(20,-10)
			canvas.draw_circle(c,10,Color(Color("11161c"),alpha));canvas.draw_circle(c,8.8,Color(Color("3a5a9a"),alpha));canvas.draw_arc(c,8.8,0,TAU,20,Color(Color("ffe94a"),alpha),1.2)
			canvas.draw_polyline(PackedVector2Array([c+Vector2(1,-6),c+Vector2(-2,0),c+Vector2(2,0),c+Vector2(-1,6)]),Color(Color("ffe94a"),alpha),1.8)
		59:
			# 단검: a quick dagger stab.
			_blade(canvas,Transform2D(-.15,hand+Vector2(_thrust(t),0)),14,Color("c9d1da"),Color("ffffff"),Color("3a4a3a"),alpha)
		52:
			# 독창: a long spear thrust, the tip wet with poison.
			var xf:=Transform2D(0,Vector2(_thrust(t)*1.2,6))
			canvas.draw_line(xf*Vector2(-6,0),xf*Vector2(44,0),Color(Color("11161c"),alpha),4.5);canvas.draw_line(xf*Vector2(-6,0),xf*Vector2(44,0),Color(Color("8a6a48"),alpha),3)
			canvas.draw_colored_polygon(PackedVector2Array([xf*Vector2(43,-4.5),xf*Vector2(56,0),xf*Vector2(43,4.5)]),Color(Color("11161c"),alpha))
			canvas.draw_colored_polygon(PackedVector2Array([xf*Vector2(44,-3),xf*Vector2(54,0),xf*Vector2(44,3)]),Color(Color("b8e07a"),alpha))
		38:
			# 역병의 지팡이: poked forward, a crooked knob at the top.
			var xf:=Transform2D(0,Vector2(_thrust(t),0));_staff(canvas,xf,Color("4a3a2a"),alpha)
			canvas.draw_circle(xf*Vector2(33,-13),4,Color(Color("11161c"),alpha));canvas.draw_circle(xf*Vector2(33,-13),3,Color(Color("8fd14f"),alpha))
		68:
			# 별 지팡이: raised at each bolt, a star at the top.
			var xf:=Transform2D(-.3*sin(t*PI),Vector2(0,0));_staff(canvas,xf,Color("6a5a9a"),alpha)
			var star:=PackedVector2Array()
			for i in range(10):star.append(xf*(Vector2(34,-15)+Vector2.from_angle(-PI/2+i*PI/5)*(6.5 if i%2==0 else 2.8)))
			canvas.draw_colored_polygon(star,Color(Color("ffe27a"),alpha));star.append(star[0]);canvas.draw_polyline(star,Color(Color("fff8d0"),alpha),1)
		55:
			# 석장: a ringed monk staff, lifted as the fire orb leaves.
			var xf:=Transform2D(-.3*sin(t*PI),Vector2(0,0));_staff(canvas,xf,Color("a07a3a"),alpha)
			canvas.draw_arc(xf*Vector2(33,-15),5,0,TAU,14,Color(Color("ffc34a"),alpha),1.6)
			canvas.draw_circle(xf*Vector2(33,-22),2.6,Color(Color("ff7a3d"),alpha*.9))
		50:
			# 죄인의 사슬: a chain lashed through like a sword swing, a hook at the end.
			var xf:=Transform2D(_sweep(t),hand);var prev:=xf*Vector2.ZERO
			for i in range(1,10):
				var p:=xf*Vector2(i*4,sin(i*.7+t*9)*2.5)
				canvas.draw_line(prev,p,Color(Color("11161c"),alpha),3.5);canvas.draw_line(prev,p,Color(Color("9aa4b2"),alpha),2);prev=p
			canvas.draw_arc(prev,4,-PI*.2,PI*1.2,10,Color(Color("cfd6dd"),alpha),2)
		51:
			# Ski poles, planted harder at each push.
			for side in [-1,1]:
				var a:=Vector2(14,side*12);var b:=Vector2(-6-8*sin(t*PI),side*32)
				canvas.draw_line(a,b,Color(Color("11161c"),alpha),3.5);canvas.draw_line(a,b,Color(Color("d23a4a"),alpha),2)
				canvas.draw_circle(b,2.5,Color(Color("dfe6ee"),alpha))
