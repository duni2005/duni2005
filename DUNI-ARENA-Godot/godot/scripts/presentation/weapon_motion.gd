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
			canvas.draw_primitive(PackedVector2Array([Vector2(26,-9),Vector2(36,8),Vector2(16,8)]),PackedColorArray([Color(Color("bdf0ff"),alpha*.9)]),PackedVector2Array())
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
				canvas.draw_primitive(PackedVector2Array([Vector2(4,side*4),tip,Vector2(22,side*12)]),PackedColorArray([Color(Color("e8f5ee"),alpha*.95)]),PackedVector2Array())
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
const LATER_WEAPONS: Array[int] = [38,40,50,51,52,55,56,59,60,64,68,70,71,72,79,81,82,83,84,85,86,87,96]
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
static func _staff(canvas: CanvasItem,xf: Transform2D,shaft: Color,alpha: float) -> void:
	canvas.draw_line(xf*Vector2(12,14),xf*Vector2(32,-12),Color(Color("11161c"),alpha),4.5)
	canvas.draw_line(xf*Vector2(12,14),xf*Vector2(32,-12),Color(shaft,alpha),3)
## The art of these weapons (assets/weapons/art): [file, pommel x, y, tip x, y] in its pixels.
const ART = {
	40:["weapon_40",2.0,13.0,123.2,56.9],60:["weapon_60",2.0,14.1,125.7,57.8],64:["weapon_64",1.6,14.3,125.0,58.1],70:["weapon_70",1.5,13.6,125.8,57.7],
	56:["weapon_56",.7,15.8,125.8,55.5],-56:["shield_56",55.9,124.5,70.4,2.4],59:["weapon_59",.8,38.8,126.1,15.7],52:["weapon_52",.4,124.4,122.9,.9],
	68:["weapon_68",5.4,124.3,99.4,3.1],55:["weapon_55",4.8,124.6,91.2,4.9],50:["weapon_50",125.4,59.2,6.7,6.4],51:["weapon_51",9.3,114.4,120.1,8.2]}
static var art_textures: Dictionary = {}
## Draws a weapon's art along +x of `xf`: `grip` (0 pommel → 1 tip) sits on the origin and the
## weapon is `length` long. Points are mapped by hand (the caller's transform is in use).
static func _art(canvas: CanvasItem,key: int,xf: Transform2D,grip: float,length: float,alpha: float) -> void:
	var row: Array=ART[key]
	if not art_textures.has(key):art_textures[key]=load("res://assets/weapons/art/%s.png"%row[0])
	var tex: Texture2D=art_textures[key];var size: Vector2=tex.get_size()
	var pommel:=Vector2(row[1],row[2]);var tip:=Vector2(row[3],row[4])
	var at: Vector2=pommel.lerp(tip,grip);var turn: float=-(tip-pommel).angle();var k: float=length/maxf(1,pommel.distance_to(tip))
	var points:=PackedVector2Array();var uvs:=PackedVector2Array()
	for c in [Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)]:points.append(xf*((c-at).rotated(turn)*k));uvs.append(c/size)
	canvas.draw_colored_polygon(points,Color(1,1,1,alpha),uvs,tex)
static func _draw_later(canvas: CanvasItem,type: int,t: float,alpha: float) -> void:
	var hand:=Vector2(14,8)
	# A held staff: grip at the hand, leaning forward-up; lifted at each cast.
	var staff:=Transform2D(-.3*sin(t*PI),Vector2.ZERO)*Transform2D(-.92,Vector2(22,10))
	match type:
		40,60,64,70:_art(canvas,type,Transform2D(_sweep(t),hand),.12,44,alpha)
		56:
			# 방패검: the sword swung, the lightning shield held in front.
			_art(canvas,56,Transform2D(_sweep(t),hand),.12,34,alpha)
			_art(canvas,-56,Transform2D(-PI/2,Vector2(20,-10)),.5,24,alpha)
		59:_art(canvas,59,Transform2D(-.15,hand+Vector2(_thrust(t),0)),.2,26,alpha)
		52:_art(canvas,52,Transform2D(0,Vector2(22+_thrust(t)*1.2,6)),.45,64,alpha)
		68,55:_art(canvas,type,staff,.3,50,alpha)
		50:_art(canvas,50,Transform2D(_sweep(t),hand),.1,46,alpha)
		51:_art(canvas,51,Transform2D(-.2*sin(t*PI),Vector2(2,18)),.5,46,alpha)
		72:
			# 도끼: a long-hafted axe swung wide.
			var xf:=Transform2D(_sweep(t),hand)
			canvas.draw_line(xf*Vector2(-4,0),xf*Vector2(38,0),Color(Color("11161c"),alpha),5);canvas.draw_line(xf*Vector2(-4,0),xf*Vector2(38,0),Color(Color("7a5236"),alpha),3.2)
			var head:=PackedVector2Array([xf*Vector2(28,-2),xf*Vector2(36,-16),xf*Vector2(46,-12),xf*Vector2(44,6),xf*Vector2(36,4)])
			canvas.draw_colored_polygon(head,Color(Color("11161c"),alpha))
			canvas.draw_colored_polygon(PackedVector2Array([xf*Vector2(30,-2),xf*Vector2(37,-14),xf*Vector2(44,-11),xf*Vector2(42,4),xf*Vector2(36,2)]),Color(Color("b9c2cc"),alpha))
			canvas.draw_line(xf*Vector2(44,-11),xf*Vector2(42,4),Color(Color("f2f6fa"),alpha),1.5)
		83:
			# 붉은 낫: a long black shaft and a curved crimson blade with a bright edge.
			var xf:=Transform2D(_sweep(t),hand)
			canvas.draw_line(xf*Vector2(-14,0),xf*Vector2(54,0),Color(Color("11161c"),alpha),6);canvas.draw_line(xf*Vector2(-14,0),xf*Vector2(54,0),Color(Color("3a1a22"),alpha),3.6)
			var outer:=PackedVector2Array();var inner:=PackedVector2Array()
			for k in range(9):
				var f: float=float(k)/8
				outer.append(xf*(Vector2(54,0)+Vector2.from_angle(-PI*.5-f*1.9)*Vector2(30,26)*(1-.15*f)+Vector2(-f*6,0)))
				inner.append(xf*(Vector2(54,0)+Vector2.from_angle(-PI*.5-f*1.9)*Vector2(20,16)*(1-.3*f)))
			inner.reverse()
			canvas.draw_colored_polygon(outer+inner,Color(Color("11161c"),alpha))
			var o2:=PackedVector2Array();var i2:=PackedVector2Array()
			for k in range(9):
				var f: float=float(k)/8
				o2.append(xf*(Vector2(54,0)+Vector2.from_angle(-PI*.5-f*1.9)*Vector2(28,24)*(1-.15*f)+Vector2(-f*6,0)))
				i2.append(xf*(Vector2(54,0)+Vector2.from_angle(-PI*.5-f*1.9)*Vector2(22,18)*(1-.3*f)))
			i2.reverse()
			canvas.draw_colored_polygon(o2+i2,Color(Color("c8242e"),alpha))
			canvas.draw_polyline(PackedVector2Array(Array(o2).slice(0,8)),Color(Color("ffb0a8"),alpha),1.4)
		81,82:
			# 강철대검 / 균열대검: a broad steel greatsword (the 단장's longer, with glowing cracks).
			var big: bool=type==82
			var xf:=Transform2D(_sweep(t),hand)
			var L: float=58 if big else 46;var W: float=7 if big else 5.5
			canvas.draw_line(xf*Vector2(-8,0),xf*Vector2(4,0),Color(Color("11161c"),alpha),6);canvas.draw_line(xf*Vector2(-8,0),xf*Vector2(4,0),Color(Color("5a4636"),alpha),4)
			canvas.draw_line(xf*Vector2(4,-10),xf*Vector2(4,10),Color(Color("11161c"),alpha),5);canvas.draw_line(xf*Vector2(4,-9),xf*Vector2(4,9),Color(Color("c9a24a"),alpha),3)
			var blade:=PackedVector2Array([xf*Vector2(5,-W),xf*Vector2(L,-W*.8),xf*Vector2(L+10,0),xf*Vector2(L,W*.8),xf*Vector2(5,W)])
			canvas.draw_colored_polygon(blade,Color(Color("11161c"),alpha))
			canvas.draw_colored_polygon(PackedVector2Array([xf*Vector2(6,-W+1.5),xf*Vector2(L-1,-W*.8+1.2),xf*Vector2(L+7,0),xf*Vector2(L-1,W*.8-1.2),xf*Vector2(6,W-1.5)]),Color(Color("b9c4d0"),alpha))
			canvas.draw_line(xf*Vector2(8,0),xf*Vector2(L+4,0),Color(Color("eef4fa"),alpha),1.4)
			if big:
				for k in range(3):
					var x0: float=14+k*14
					canvas.draw_polyline(PackedVector2Array([xf*Vector2(x0,-W*.6),xf*Vector2(x0+4,-1),xf*Vector2(x0+1,2),xf*Vector2(x0+6,W*.6)]),Color(Color("ff9a4a"),alpha),1.6)
		96:
			# 찬 솔의 발톱: three hooked claws on a gauntlet, red-hot at the tips, raked at each attack.
			var xf:=Transform2D(_sweep(t)*.8,hand)
			canvas.draw_circle(xf*Vector2(3,0),5,Color(Color("11161c"),alpha));canvas.draw_circle(xf*Vector2(3,0),3.6,Color(Color("6a3a2a"),alpha))
			for k in [-1,0,1]:
				var claw:=PackedVector2Array([xf*Vector2(6,k*4-1.6),xf*Vector2(18,k*5.5-1),xf*Vector2(24,k*7+1.5),xf*Vector2(17,k*5.5+1.4),xf*Vector2(6,k*4+1.6)])
				canvas.draw_colored_polygon(claw,Color(Color("11161c"),alpha))
				canvas.draw_line(xf*Vector2(7,k*4),xf*Vector2(18,k*5.5),Color(Color("d8dce2"),alpha),1.6)
				canvas.draw_line(xf*Vector2(18,k*5.5),xf*Vector2(23,k*7+1.2),Color(Color("ff8a3d"),alpha),1.6)
		87:
			# 몰락한 척후병의 칼날: a dark throwing blade with a red-violet edge, drawn back to throw.
			var xf:=Transform2D(_sweep(t)*.9,hand)
			canvas.draw_line(xf*Vector2(-2,0),xf*Vector2(7,0),Color(Color("11161c"),alpha),5);canvas.draw_line(xf*Vector2(-2,0),xf*Vector2(7,0),Color(Color("3a2a3a"),alpha),3)
			var bl:=PackedVector2Array([xf*Vector2(7,-3.5),xf*Vector2(24,-1.5),xf*Vector2(31,0),xf*Vector2(24,2),xf*Vector2(7,3.5)])
			canvas.draw_colored_polygon(bl,Color(Color("11161c"),alpha))
			canvas.draw_colored_polygon(PackedVector2Array([xf*Vector2(8,-2.4),xf*Vector2(23,-.8),xf*Vector2(29,0),xf*Vector2(23,1.2),xf*Vector2(8,2.4)]),Color(Color("8a8aa0"),alpha))
			canvas.draw_line(xf*Vector2(9,1.4),xf*Vector2(28,.2),Color(Color("e0405a"),alpha),1.2)
		86:
			# 햄스터의 해바라기 씨: a big striped seed hugged in its paws.
			var xf:=Transform2D(-.4+.3*sin(t*PI),hand+Vector2(4,-2))
			var seed:=PackedVector2Array();var stripe:=PackedVector2Array()
			for i in range(14):
				var a: float=i*TAU/14;seed.append(xf*Vector2(6+cos(a)*8,sin(a)*4.6))
			canvas.draw_colored_polygon(seed,Color(Color("11161c"),alpha))
			for i in range(14):
				var a: float=i*TAU/14;stripe.append(xf*Vector2(6+cos(a)*6.6,sin(a)*3.4))
			canvas.draw_colored_polygon(stripe,Color(Color("3a3a42"),alpha))
			for k in [-1.6,0.0,1.6]:canvas.draw_line(xf*Vector2(0.5,k),xf*Vector2(12,k*.8),Color(Color("e8e8ee"),alpha),1)
		85:
			# 고블린의 단검: a short, notched dagger slashed quickly.
			var xf:=Transform2D(_sweep(t),hand)
			canvas.draw_line(xf*Vector2(-2,0),xf*Vector2(8,0),Color(Color("11161c"),alpha),5);canvas.draw_line(xf*Vector2(-2,0),xf*Vector2(8,0),Color(Color("6a4a2a"),alpha),3)
			canvas.draw_line(xf*Vector2(8,-5),xf*Vector2(8,5),Color(Color("11161c"),alpha),3)
			var blade:=PackedVector2Array([xf*Vector2(8,-3),xf*Vector2(26,-2),xf*Vector2(32,0),xf*Vector2(26,2.5),xf*Vector2(8,3)])
			canvas.draw_colored_polygon(blade,Color(Color("11161c"),alpha))
			canvas.draw_colored_polygon(PackedVector2Array([xf*Vector2(9,-2),xf*Vector2(25,-1.2),xf*Vector2(30,0),xf*Vector2(25,1.6),xf*Vector2(9,2)]),Color(Color("c8ced6"),alpha))
			canvas.draw_line(xf*Vector2(10,-.8),xf*Vector2(28,0),Color(Color("f2f6fa"),alpha),1)
		84:
			# 재의 주술사의 지팡이: a charred staff with a burning ember at its head.
			canvas.draw_line(staff*Vector2(-14,0),staff*Vector2(34,0),Color(Color("11161c"),alpha),5)
			canvas.draw_line(staff*Vector2(-14,0),staff*Vector2(34,0),Color(Color("6a4a3a"),alpha),3)
			var ember: Vector2=staff*Vector2(40,0)
			canvas.draw_circle(ember,7,Color(Color("ff6a2a"),alpha*.5))
			canvas.draw_circle(ember,4.5,Color(Color("ffb04a"),alpha))
			canvas.draw_circle(ember,2,Color(Color("fff0c8"),alpha))
		79:
			# 소서러의 지팡이: a dark staff crowned with a glowing mana orb, raised at each cast.
			canvas.draw_line(staff*Vector2(-14,0),staff*Vector2(34,0),Color(Color("11161c"),alpha),5)
			canvas.draw_line(staff*Vector2(-14,0),staff*Vector2(34,0),Color(Color("4a3f6b"),alpha),3)
			var orb: Vector2=staff*Vector2(40,0)
			canvas.draw_arc(orb,7,0,TAU,16,Color(Color("11161c"),alpha),2.5)
			canvas.draw_circle(orb,8+3*sin(t*PI),Color(Color("8fb4ff"),alpha*.35))
			canvas.draw_circle(orb,5.5,Color(Color("c9dcff"),alpha))
			canvas.draw_circle(orb,2.5,Color(1,1,1,alpha))
		71:
			# 칼날 부메랑 held ready, drawn back for the throw.
			var xf:=Transform2D(_sweep(t)*.8,hand+Vector2(6,0))
			for arm in [-1,1]:
				var q:=PackedVector2Array([xf*Vector2(0,0),xf*Vector2(14,arm*14),xf*Vector2(18,arm*12),xf*Vector2(6,arm*2)])
				canvas.draw_colored_polygon(q,Color(Color("d9dee6"),alpha));canvas.draw_polyline(PackedVector2Array([xf*Vector2(0,0),xf*Vector2(14,arm*14),xf*Vector2(18,arm*12)]),Color(Color("ff5a5a"),alpha),1.4)
			canvas.draw_circle(xf*Vector2(2,0),3,Color(Color("5a2a2a"),alpha))
		38:
			# 역병의 지팡이: poked forward, a crooked knob at the top.
			var xf:=Transform2D(0,Vector2(_thrust(t),0));_staff(canvas,xf,Color("4a3a2a"),alpha)
			canvas.draw_circle(xf*Vector2(33,-13),4,Color(Color("11161c"),alpha));canvas.draw_circle(xf*Vector2(33,-13),3,Color(Color("8fd14f"),alpha))
