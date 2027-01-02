class_name AttackVisuals
extends RefCounted
## Source-grounded geometry. All inputs are observed; never writes to combat objects.
const INKS=["ffd39c","e2f5ad","bca9ee","a9eee5","f3dd9e","c5f4e5","ffe6ba","f0ca83","efb1de","efa794","e5d3ae","c2faff","d3e7b5","ffbc75","dceff5","d0fff0","fff0bc","ffc1a0","ebe5ba","e9d7ff","8bdbff","b4e5e8","d5c2ff","eed18f","ffc4c3","f4c0dc","e8c48f","ffb08c","bdf0ff","ffe08a","ff9aa4","bfeaff","ffb36b","c8f7e6","e9d7a4","c4f2a8","c9f5a0","f2b8ff","b9d98a","bfe9ff","ffb070","dff4ff","ff6a6a","c8f7e6","ffcf6e","b6f08a","ffe0a8","ff8a4a","ffcf6e","c8f5a8","ff6a7a","bfe9ff","b9e07a","7fcf5a","ff7a7a","ffb36b","ffe94a","9f8cff","8fd8ff","b8bcc4","ffe9a0","c9a3ff","b48ae0","d0b8ff","b9a8d8","ffb46a","6f7cff","b46aff","ffe79a","9fd8ff","bfeaff","ff9a8a","d9b88a","c9a27a","b8f07a","ffb561","e8eef8","c4f2a8","b9a8d8","c9d8ff","bfe6ff","ffc34a","e0303c","ff6a6a","ff7a4a","c8e86a","ffe08a","c88cff","bfeaff","ffe6a0","fff0b0","b9a6ff","a9c8ff","ffd76a","f2e6ff","ff4a5a","ff8a3d","e8f0c8","f2e6ff","c9b6ff","ff6b7a","a6e05a","7dff9a","6fd08a","d8c8ff"]
static func ink(type: int) -> Color:return Color(INKS[type])
static func body_visible(u: BattleUnit) -> bool:
	if not u.alive or u.frog_flight!=0 or u.state_value("santaAway")>0 or u.state_value("parasiteOn")>0 or u.state_value("steelHidden")>0 or u.state_value("solAway")>0 or u.state_value("mooUnder")>0 or u.state_value("mooRise")>0:return false
	if u.frog_carrier.is_empty():return true
	var owner: BattleUnit=u.battle.find_actor(u.frog_carrier)
	return owner==null or owner.frog_action.get("phase","")!="hold"
static func tongue(canvas: CanvasItem,from: Vector2,to: Vector2,scale: float=1,rescue: bool=false) -> void:
	# Original frog.js: 14/15px dark tongue + 7px pink inner beam, source-to-tip.
	if from.distance_to(to)<1:return
	var color:=Color("e1ffad") if rescue else Color("ffc4c3")
	var middle: Vector2=(from+to)*.5;var length: float=from.distance_to(to);var angle: float=(to-from).angle()
	VisualShapes.streak(canvas,middle,angle,length,14*scale,Color("ad687d"),.9)
	VisualShapes.streak(canvas,middle,angle,length,7*scale,color,.95)
	canvas.draw_circle(to,8*scale,Color("ad687d"));canvas.draw_circle(to,5*scale,color)
	var dir: Vector2=(to-from).normalized()
	canvas.draw_arc(to,10*scale,dir.angle()-.9,dir.angle()+.9,12,Color("ffe2df"),2*scale,VfxArt.aa)
static func frog_action(canvas: CanvasItem,u: BattleUnit) -> void:
	if u.frog_action.is_empty():return
	var a: Dictionary=u.frog_action;var victim: BattleUnit=u.battle.find_actor(String(a.target))
	if victim==null:return
	if a.phase!="hold":tongue(canvas,u.position,victim.position,u.combat_scale(),bool(a.rescue))
	else:
		var pulse: float=1+sin(float(a.get("hold",0))*12)*.05
		VisualShapes.slash(canvas,u.position,35*u.combat_scale()*pulse,u.facing-.7,u.facing+.7,Color("dcffa5") if a.rescue else Color("ffc4c3"),12,.9)
static func melee(canvas: CanvasItem,u: BattleUnit,a: AttackInstance) -> void:
	if a.metadata.has("grapple"):return # Grab is a hand/duel, never a sword sweep.
	var blade: Array[Vector2]=a.blade(u.position);var angle: float=(blade[1]-u.position).angle()
	var t: float=clampf(a.age/maxf(.001,a.duration),0,1);var scale: float=float(a.metadata.get("scale",u.combat_scale()));var c: Color=ink(u.data.type_id)
	if a.shape==&"path":
		var dir: Vector2=(a.end_position-a.start_position).normalized();var n:=dir.orthogonal()
		for i in [-1,0,1]:canvas.draw_line(a.start_position+n*i*10*scale,a.end_position+n*i*10*scale,Color(c,.4 if i else .9),2 if i else 5,VfxArt.aa)
		return
	if a.metadata.get("shield_bash",false):
		var p: Vector2=(blade[0]+blade[1])*.5-Vector2.from_angle(a.angle)*35
		VisualShapes.slash(canvas,p,70*scale,a.angle-.9,a.angle+.9,c,32,.85)
		VisualShapes.slash(canvas,p,72*scale,a.angle-.75,a.angle+.75,Color("fff6d7"),10,.95);return
	if a.metadata.get("headbutt",false):VisualShapes.streak(canvas,blade[1],a.angle,80*scale,26*scale,c,.75);return
	if u.data.type_id in [9,17]:
		var finisher: bool=int(u.combat.attack_metadata.get("combo",0))==2 or a.metadata.get("finisher",false)
		VisualShapes.streak(canvas,(blade[0]+blade[1])*.5,a.angle,(100 if finisher else 65)*scale,(24 if finisher else 15)*scale,c,.85)
		VisualShapes.streak(canvas,blade[1],a.angle,35*scale,8*scale,Color("fff4de"));return
	if u.data.type_id==CharacterCatalog.CHANSOL:
		# 할퀴기: three burning claw marks raked across the front.
		var cp: Vector2=u.position+Vector2.from_angle(a.angle)*a.reach*.62;var cn: Vector2=Vector2.from_angle(a.angle)
		for k in [-1,0,1]:
			var q: Vector2=cp+cn*k*14*scale
			VisualShapes.streak(canvas,q,a.angle+PI/2+.35,a.reach*.8,13*scale,Color("ff7a2a"),(1-t)*.75)
			VisualShapes.streak(canvas,q,a.angle+PI/2+.35,a.reach*.7,4*scale,Color("fff0c8"),1-t)
		VfxArt.glow(canvas,cp,46*scale,Color("ff8a3d"),.4*(1-t))
		return
	if u.data.type_id==12:
		var p: Vector2=u.position+Vector2.from_angle(a.angle)*a.reach*.6
		VisualShapes.streak(canvas,p,a.angle+PI/2,a.reach*.85,20*scale,Color("fff2ca"),1-t)
		for side in [-1,1]:VisualShapes.streak(canvas,p+Vector2.from_angle(a.angle+side*.9)*a.reach*.2,a.angle+side*.9,55*scale,10*scale,c,(1-t)*.8)
		return
	var width: float=(66 if u.data.type_id==10 else 58 if u.data.type_id==14 and int(u.combat.attack_metadata.get("combo",0))==2 else 24 if u.data.type_id==3 else 36)*scale
	var reach: float=a.reach*.88
	# A broad bright cutting edge with faint trailing sheets reads as one fast swing.
	VfxArt.ribbon(canvas,u.position,reach,angle-1.75,angle,width*1.3,c,.35)
	VfxArt.glow(canvas,blade[1],28*scale,c,.28)
	VfxArt.ribbon(canvas,u.position,reach,angle-1.35,angle,width*1.2,c,.55)
	VfxArt.star(canvas,blade[1],8*scale,Color("fff4db"),.7,angle)
	VisualShapes.slash(canvas,u.position,reach,angle-1.18,angle,c,width,.92)
	VisualShapes.slash(canvas,u.position,reach-1,angle-.72,angle,Color("fff8ec"),width*.38)
	if u.data.type_id==3:VisualShapes.slash(canvas,u.position,reach*.65,angle-1.4,angle-.28,Color("b2ffdf"),10,.8)
static func projectile(canvas: CanvasItem,p: BattleProjectile,trail: Array,time: float,parent: Transform2D,origin: Vector2=Vector2.ZERO) -> void:
	var u: BattleUnit=p.source;var kind: String=p.kind if not p.kind.is_empty() else "magic" if u.data.type_id==2 else "light" if u.data.type_id==5 else "arrow"
	var scale: float=float(p.metadata.get("scale",u.combat_scale()));var dir: Vector2=p.velocity.normalized();var a: float=dir.angle();var at: Vector2=p.position
	var c: Color=ink(u.data.type_id)
	if kind=="prism":
		prism_shot(canvas,at,dir,trail,time,scale,p.projectile_id);return
	if kind in ["powFeather","powReturn","powGold"]:
		PowderFx.projectile(canvas,p,trail,time,scale,parent);return
	if kind=="solFireball":
		# 화염구: a big ball of fire, a white-hot core, a long glowing wake of flame and embers.
		for i in range(trail.size()):
			var k: float=float(i+1)/maxi(1,trail.size())
			VfxArt.glow(canvas,trail[i],30*scale*k,Color("ff6a2a"),.45*k)
		VfxArt.glow(canvas,at,74*scale,Color("ff5a1a"),.55)
		# Tongues of flame streaming back off the ball, flickering.
		var side: Vector2=Vector2(-dir.y,dir.x)
		for k in range(9):
			var f: float=float(k+1)/9.0;var wob: float=sin(time*30+k*1.7+p.projectile_id)*12*scale*f
			VfxArt.glow(canvas,at-dir*(14+62*f)*scale+side*wob,(34-22*f)*scale,Color("ff7a2a").lerp(Color("c42a10"),f),.8*(1-f*.7))
		for k in range(6):
			var q: Vector2=at+Vector2.from_angle(time*9+k*TAU/6+p.projectile_id)*12*scale
			VfxArt.glow(canvas,q,22*scale,Color("ff9a3d"),.7)
		VfxArt.glow(canvas,at,30*scale,Color("ffd27a"),.95);VfxArt.glow(canvas,at,15*scale,Color("fff4d6"),1)
		return
	if kind=="omenShard":
		# 징조: a small black star shard with a red glow and a red trail.
		for i in range(trail.size()):
			var k: float=float(i+1)/maxi(1,trail.size())
			VfxArt.glow(canvas,trail[i],10*scale*k,Color("ff2a3a"),.35*k)
		VfxArt.glow(canvas,at,22*scale,Color("ff2a3a"),.75);VfxArt.glow(canvas,at,10*scale,Color("ff6a6a"),.6)
		var sp: float=time*7+p.projectile_id
		var q:=PackedVector2Array()
		for k in range(8):q.append(at+Vector2.from_angle(sp+k*TAU/8)*(9 if k%2==0 else 3.5)*scale)
		canvas.draw_colored_polygon(q,Color("120509"));q.append(q[0]);canvas.draw_polyline(q,Color("ff4a55"),1.4,true)
		return
	if kind in ["hiyuStar","hiyuGiant"]:
		golden_star(canvas,at,trail,time,scale,kind=="hiyuGiant",p.velocity.length(),p.lifetime,int(p.metadata.get("stacks",0)),p.projectile_id);return
	if kind=="bladeBoomerang":
		# 칼날 부메랑: a two-armed steel blade spinning fast, red-edged, with a faint swirl.
		for i in range(trail.size()):VfxArt.glow(canvas,trail[i],24*scale,Color("ff8a8a"),float(i+1)/maxi(1,trail.size())*.18)
		var spin: float=time*24
		for arm in [0.0,PI]:
			var q:=PackedVector2Array();var edge:=PackedVector2Array()
			for k in range(7):
				var t: float=k/6.0;var r: float=(6+28*t)*scale;var ang: float=spin+arm+t*1.1
				q.append(at+Vector2.from_angle(ang)*r+Vector2.from_angle(ang+PI*.5)*(9*(1-t)+2)*scale);edge.append(at+Vector2.from_angle(ang)*r)
			for k in range(6,-1,-1):
				var t: float=k/6.0;q.append(at+Vector2.from_angle(spin+arm+t*1.1)*(6+28*t)*scale-Vector2.from_angle(spin+arm+t*1.1+PI*.5)*(4*(1-t))*scale)
			canvas.draw_colored_polygon(q,Color("d9dee6"));canvas.draw_polyline(edge,Color("ff5a5a"),2.4*scale,true)
		canvas.draw_circle(at,6*scale,Color("5a2a2a"));canvas.draw_circle(at,3.5*scale,Color("ffb0a0"))
		return
	if kind=="frogTongue":
		tongue(canvas,u.position,at,scale);VfxArt.glow(canvas,at,18*scale,Color("ffb9d3"),.3);return
	if kind=="frogBody":
		var cargo: BattleUnit=u.battle.find_actor(String(p.metadata.get("cargo","")))
		if cargo==null:return
		for i in range(trail.size()):VisualShapes.streak(canvas,trail[i],a,30,9,Color("f6bdad"),float(i+1)/maxi(1,trail.size())*.35)
		canvas.draw_set_transform_matrix(parent*Transform2D(time*9,Vector2.ONE*scale,0,at))
		UnitIcon.draw(canvas,Rect2(-27,-27,54,54),cargo.data.type_id)
		canvas.draw_set_transform_matrix(parent)
		VisualShapes.streak(canvas,at-dir*32,a,68*scale,11*scale,Color("c2f58e") if p.metadata.get("rescue",false) else Color("f6bdad"),.8);return
	if kind=="bomb":
		var flight: float=float(p.metadata.get("flight",0));var max_flight: float=.7 if p.metadata.get("large",false) else .55
		var height: float=sin(clampf(1-flight/max_flight,0,1)*PI)*(95 if p.metadata.get("large",false) else 65)
		canvas.draw_circle(at+Vector2(0,5),13*scale,Color(0,0,0,.35))
		if flight<=0:
			var radius: float=p.metadata.get("blast_radius",120);var fuse: float=p.metadata.get("fuse",2)
			canvas.draw_circle(at,radius,Color("dd7645",.1));canvas.draw_arc(at,radius,0,TAU,64,Color("db9556",.65),2)
			canvas.draw_arc(at,radius,-PI/2,-PI/2+TAU*clampf(1-fuse/(2.5 if p.metadata.get("large",false) else 2),0,1),48,Color("ffcc8e"),4)
		at.y-=height;UnitIcon.draw(canvas,Rect2(at-Vector2.ONE*16.5*scale,Vector2.ONE*33*scale),13)
		VisualShapes.hit_glyph(canvas,at+Vector2(7,-16)*scale,time*4,10*scale,Color("ffd38b"),.2);return
	if kind=="lightning":
		var start: Vector2=origin
		VisualShapes.bolt(canvas,start,at,Color("8bdbff"),floor(time*30)+p.projectile_id,3*scale)
		VfxArt.glow(canvas,at,26*scale,Color("79cfff"),.6);VfxArt.star(canvas,at,12*scale,Color("e5fcff"),.9);return
	if kind in ["controlThread","sharpThread"]:
		var start: Vector2=trail[0] if not trail.is_empty() else at-dir*30
		var big: bool=kind=="controlThread"
		canvas.draw_line(start,at,Color("db7698",.65),(4.5 if big else 2)*scale,VfxArt.aa)
		if big:
			# The control thread: a thick glowing cord ending in a spinning cross-shaped spool.
			VfxArt.glow(canvas,at,38*scale,Color("ff8fad"),.45)
			VisualShapes.streak(canvas,at,a,56*scale,9*scale,Color("ff8fad"))
			for k in range(2):canvas.draw_arc(at,(20+k*8)*scale,time*(6-k*2)+k,time*(6-k*2)+k+PI*1.5,22,Color("ffc2d4" if k==0 else "ff8fad"),3,VfxArt.aa)
			var turn:=Vector2.from_angle(time*4)*12*scale
			canvas.draw_line(at-turn,at+turn,Color("ffe6ee"),3,VfxArt.aa);canvas.draw_line(at-turn.orthogonal(),at+turn.orthogonal(),Color("ffe6ee"),3,VfxArt.aa)
		else:VisualShapes.streak(canvas,at,a,28*scale,4*scale,c)
		return
	if kind in ["magic","light","star","starlight","mirrorLight","mirrorReflection"]:
		VfxArt.glow(canvas,at,25*scale,c,.4)
		for i in range(0,trail.size(),2):VfxArt.star(canvas,trail[i],3.5*scale,c,float(i+1)/maxi(1,trail.size())*.65,time+i)
	for i in range(1,trail.size()):
		var fade: float=float(i)/trail.size()
		canvas.draw_line(trail[i-1],trail[i],Color(c,fade*.38),maxf(1,(4 if kind in ["magic","light","mirrorLight","star","starlight"] else 2)*scale*fade),VfxArt.aa)
	if kind in ["arrow","giantArrow"]:
		if p.bounces>0 or p.bounce_count>0:c=Color("e5ff9c")
		var length: float=80 if kind=="giantArrow" else 24
		var n:=dir.orthogonal();canvas.draw_line(at-dir*length,at+dir*7,c,3 if kind=="giantArrow" else 1.8,VfxArt.aa)
		canvas.draw_primitive(PackedVector2Array([at+dir*14,at-dir*2+n*6,at-dir*2-n*6]),PackedColorArray([Color("fff4d1")]),PackedVector2Array())
		for side in [-1,1]:canvas.draw_line(at-dir*length,at-dir*(length-10)+n*side*5,c,2)
		if kind=="giantArrow":
			VisualShapes.streak(canvas,at-dir*20,a,288*scale,29*scale,Color("c7e78c"),.45)
			VisualShapes.streak(canvas,at,a,216*scale,13*scale,Color("fff3c6"))
			var n2:=dir.orthogonal();canvas.draw_colored_polygon(PackedVector2Array([at+dir*83*scale,at+dir*26*scale-n2*30*scale,at+dir*38*scale,at+dir*26*scale+n2*30*scale]),Color("e4efac"))
	elif kind=="revolver":
		# 검은 리볼버: a heavy piercing round, a long red-hot trail with a white-hot core.
		VfxArt.glow(canvas,at,40*scale,Color("ff3d4f"),.55)
		VisualShapes.streak(canvas,at-dir*40*scale,a,220*scale,20*scale,Color("ff3d4f"),.4)
		VisualShapes.streak(canvas,at,a,150*scale,12*scale,Color("ff6a5a"),.85)
		VisualShapes.streak(canvas,at,a,60*scale,6*scale,Color("fff1c8"))
		canvas.draw_circle(at,7*scale,Color("fff6e0"))
		VfxArt.cross(canvas,at,30*scale,3*scale,Color("ffd6c4"),.8,a,4,.5)
	elif kind=="scoutBlade":
		# 칼날: a spinning dark blade with a violet trail.
		VisualShapes.streak(canvas,at,a,56*scale,6*scale,Color("8a5aff"),.5)
		var spin: float=time*22
		for k in range(2):
			var d: Vector2=Vector2.from_angle(spin+k*PI)
			canvas.draw_primitive(PackedVector2Array([at-d.orthogonal()*3*scale,at+d*14*scale,at+d.orthogonal()*3*scale]),PackedColorArray([Color("9a9ab0")]),PackedVector2Array())
			canvas.draw_line(at,at+d*13*scale,Color("e0405a"),1.4*scale)
		canvas.draw_circle(at,3*scale,Color("2a1a2a"))
	elif kind=="sunSeed":
		# 해바라기 씨: a spinning striped seed with a faint light trail.
		VisualShapes.streak(canvas,at,a,40*scale,5*scale,Color("fff0b0"),.5)
		var spin: float=time*16;var seed:=PackedVector2Array();var mid:=PackedVector2Array()
		for i in range(12):
			var q: float=i*TAU/12;seed.append(at+Vector2(cos(q)*9*scale,sin(q)*5*scale).rotated(spin))
			mid.append(at+Vector2(cos(q)*7*scale,sin(q)*3.4*scale).rotated(spin))
		canvas.draw_colored_polygon(seed,Color("1a1a20"));canvas.draw_colored_polygon(mid,Color("4a4a52"))
		canvas.draw_line(at+Vector2(-6*scale,0).rotated(spin),at+Vector2(6*scale,0).rotated(spin),Color("ececf2"),1.5*scale)
	elif kind=="nightmareHand":
		# 악몽의 손길: a green palm of light reaching forward, five finger streaks fanned ahead and a
		# murky trail (light and smoke only).
		var hd:=Vector2.from_angle(a);scale*=1.35
		VfxArt.glow(canvas,at,92*scale,Color("1f7a44"),.35);VfxArt.glow(canvas,at,64*scale,Color("3fd07a"),.55)
		for k in range(5):VfxArt.quad(canvas,VfxArt.SMOKE,at-hd*(30+24*k)*scale,Vector2.ONE*(36-6*k)*scale,time*2+k,Color("1f5a3a",.6-.11*k))
		for k in range(8):
			var tf: float=fposmod(time*3+k*.125,1.0)
			VfxArt.glow(canvas,at-hd*(20+120*tf)*scale+hd.orthogonal()*sin(k*2.3+time*5)*18*scale,(6-4*tf)*scale,Color("9affc0"),1-tf)
		VfxArt.quad(canvas,VfxArt.FLARE,at-hd*50*scale,Vector2(110*scale,24*scale),a,Color("5aff9a",.65))
		for k in range(5):
			var fa: float=a+(k-2)*.32+sin(time*9+k)*.05;var fd:=Vector2.from_angle(fa)
			VfxArt.quad(canvas,VfxArt.FLARE,at+fd*26*scale,Vector2(30*scale,6*scale),fa,Color("9affc0",.9))
			VfxArt.glow(canvas,at+fd*46*scale,6*scale,Color("e6fff0"),.9)
		VfxArt.glow(canvas,at,26*scale,Color("c8ffd8"),.9)
	elif kind=="rotDrop" or kind=="rotSpit":
		# 산화 / 부패: a glob of poison light, a streak of green glow behind it (light only).
		var big: float=1.8 if kind=="rotSpit" else 1.0
		VfxArt.glow(canvas,at,26*scale*big,Color("8fd43a"),.55)
		VfxArt.quad(canvas,VfxArt.FLARE,at-Vector2.from_angle(a)*22*scale*big,Vector2(34*scale*big,9*scale*big),a,Color("a6e05a",.8))
		VfxArt.quad(canvas,VfxArt.SMOKE,at-Vector2.from_angle(a)*12*scale*big,Vector2.ONE*14*scale*big,time*3,Color("6a8a2a",.5))
		VfxArt.glow(canvas,at,10*scale*big,Color("e6ffb0"),.95)
		if kind=="rotSpit":VfxArt.glow(canvas,at,18*scale*big,Color("9a5ad0"),.35)
	elif kind=="ashArrow":
		# 잿빛 화살: a grey ash shaft with a glowing ember head and a trail of sparks.
		VfxArt.glow(canvas,at,22*scale,Color("ff6a3a"),.4)
		VisualShapes.streak(canvas,at,a,70*scale,6*scale,Color("8a8078"),.55)
		VisualShapes.streak(canvas,at,a,34*scale,4*scale,Color("ff8a4a"),.8)
		var tip: Vector2=at+Vector2.from_angle(a)*10*scale
		canvas.draw_line(at-Vector2.from_angle(a)*16*scale,tip,Color("c8c0b8"),3*scale,true)
		canvas.draw_circle(tip,4*scale,Color("ffd08a"))
	elif kind=="redSlash":
		# 회전 참격: a spinning crimson crescent with a red wake.
		VfxArt.glow(canvas,at,46*scale,Color("ff3a4a"),.45)
		VisualShapes.streak(canvas,at,a,110*scale,16*scale,Color("ff5a5a"),.5)
		var spin: float=time*20
		for k in range(2):
			VfxArt.ribbon(canvas,at,30*scale,spin+k*PI,spin+k*PI+2.2,9*scale,Color("ff2a3a"),.95)
			VfxArt.ribbon(canvas,at,26*scale,spin+k*PI+.2,spin+k*PI+2.0,3*scale,Color("ffd0c8"),.9)
	elif kind=="steelSword":
		# 검던지기: a spinning steel greatsword with a red-gold wake.
		VfxArt.glow(canvas,at,44*scale,Color("ffc34a"),.5)
		VisualShapes.streak(canvas,at,a,130*scale,15*scale,Color("e0303c"),.6)
		var turn:=Vector2.from_angle(time*22)
		var tip: Vector2=at+turn*34*scale;var tail: Vector2=at-turn*22*scale;var n:=turn.orthogonal()*6*scale
		canvas.draw_primitive(PackedVector2Array([tail+n,tip,tail-n]),PackedColorArray([Color("b9c4d0")]),PackedVector2Array())
		canvas.draw_line(tail,tip,Color("eef4fa"),1.5,VfxArt.aa)
		canvas.draw_line(tail-n*1.6,tail+n*1.6,Color("c9a24a"),3,VfxArt.aa)
	elif kind=="moonRevolver":
		# 검은달 round: a huge black core in a violet blaze, with a pale rim and a long dark trail.
		VfxArt.glow(canvas,at,64*scale,Color("7a3cff"),.6)
		VisualShapes.streak(canvas,at-dir*60*scale,a,320*scale,34*scale,Color("1a0c1c"),.55)
		VisualShapes.streak(canvas,at,a,210*scale,20*scale,Color("9a6aff"),.85)
		VisualShapes.streak(canvas,at,a,80*scale,9*scale,Color("e8d8ff"))
		canvas.draw_circle(at,13*scale,Color("e8d8ff"));canvas.draw_circle(at,10*scale,Color("0d0612"))
		VfxArt.cross(canvas,at,54*scale,4*scale,Color("e8d8ff"),.85,a+time*6,4,.5)
	elif kind=="huntDagger":
		# 단검 세례: a spinning steel blade.
		var turn: float=time*18+p.projectile_id
		var d:=Vector2.from_angle(turn)*11*scale;var n:=d.orthogonal()*.28
		VisualShapes.streak(canvas,at,a,40*scale,4*scale,Color("c8c8e0"),.45)
		canvas.draw_colored_polygon(PackedVector2Array([at+d,at+n,at-d*.45,at-n]),Color("eef0ff"))
		canvas.draw_line(at-d*.45,at-d*.8,Color("5a3a2a"),3*scale,VfxArt.aa)
	elif kind in ["sniper","machineBullet","pellet"]:
		VisualShapes.streak(canvas,at,a,170 if kind=="sniper" else 125 if kind=="machineBullet" else 24,9 if kind=="sniper" else 5,c,.8)
		VisualShapes.streak(canvas,at,a,35 if kind=="sniper" else 12,2,Color("fff4d1"))
	elif kind in ["tankShell","missile","artilleryShell","towerShell"]:
		canvas.draw_set_transform_matrix(parent*Transform2D(a,Vector2.ONE*scale,0,at))
		VfxArt.flare(canvas,Vector2(-20,0),0,32,Color("ffb561"),.65)
		VisualShapes.streak(canvas,Vector2(-22,0),0,55,9,Color("f5c991"),.7)
		canvas.draw_rect(Rect2(-12,-4,25,8),Color("bdd8dc") if kind=="missile" else Color("ebe5ba"))
		canvas.draw_rect(Rect2(6,-3,10,6),Color("f4fffc"))
		for side in [-1,1]:canvas.draw_rect(Rect2(-12,side*6-1,7,3),Color("567b81"))
		canvas.draw_set_transform_matrix(parent)
	elif kind=="swordWave":
		VfxArt.crescent(canvas,at,a,scale)
	elif kind=="frostCrescent":
		VfxArt.frost_crescent(canvas,at,a,scale,time)
	elif kind=="greatImpact":
		# 두비두밤's giant sword wave: a tall white-gold crescent with a long glowing wake.
		for i in range(4,0,-1):VfxArt.ribbon(canvas,at-dir*i*26*scale,(118-i*6)*scale,a-1.45,a+1.45,(40-i*6)*scale,Color("ffb347"),.42-i*.07)
		VfxArt.glow(canvas,at,160*scale,Color("ffc861"),.55)
		VfxArt.ribbon(canvas,at,120*scale,a-1.5,a+1.5,58*scale,Color("ffbf4a"),1)
		VfxArt.ribbon(canvas,at+dir*4*scale,116*scale,a-1.4,a+1.4,30*scale,Color("fff2cd"),1)
		VfxArt.ribbon(canvas,at+dir*7*scale,113*scale,a-1.3,a+1.3,10*scale,Color("ffffff"),1)
	elif kind in ["mirrorLight","mirrorReflection"]:
		VisualShapes.streak(canvas,at,a,45*scale,10*scale,Color("caffff"),.8)
		var n:=dir.orthogonal()*7*scale;canvas.draw_colored_polygon(PackedVector2Array([at+dir*15*scale,at+n,at-dir*9*scale,at-n]),Color("e9ffff"))
	elif kind=="flame":
		# A burst of flame that swells and fades as it travels.
		var k: float=clampf(1-p.lifetime/maxf(.01,float(p.metadata.get("life",.45))),0,1);var size: float=(10+22*k)*scale
		VfxArt.glow(canvas,at,size*1.5,Color("ff7a2f"),.35*(1-k*.6))
		canvas.draw_circle(at,size,Color("ff6b25",.5*(1-k)))
		canvas.draw_circle(at+dir*size*.2,size*.62,Color("ffc35a",.7*(1-k)))
		canvas.draw_circle(at+dir*size*.3,size*.28,Color("fff4cf",.85*(1-k)))
	elif kind in ["waveAlly","waveFoe"]:
		# 파동 / 성운의 순환: a little cosmos in flight. A deep-blue nebula core, two moons in orbit,
		# a ring of light (bigger on the ultimate) and a long tail of star dust (cyan to allies, violet to enemies).
		var tint: Color=Color("3fd8ff") if kind=="waveAlly" else Color("ff4f8a")
		var tint2: Color=Color("4dffb4") if kind=="waveAlly" else Color("a05aff")
		var deep: Color=Color("06304f") if kind=="waveAlly" else Color("3a0838")
		var big: bool=p.metadata.get("ultimate",false);var size: float=(15 if big else 11)*scale
		var seed: float=float(p.projectile_id%97)
		for i in range(trail.size()):
			var tq: float=float(i+1)/maxi(1,trail.size())
			VfxArt.glow(canvas,trail[i],size*(1.2+tq*1.4),tint,.22*tq)
			var dust: Vector2=trail[i]+Vector2.from_angle(seed+i*2.39+time*3)*size*(1.4-tq)
			VfxArt.glow(canvas,dust,size*.9*tq,tint2,.3*tq);VfxArt.star(canvas,dust,(1.5+2.5*tq)*scale,Color("ffffff") if i%2==0 else tint2,.85*tq,time*4+i)
		VfxArt.glow(canvas,at,size*(4.2 if big else 3.2),deep,.55)
		VfxArt.glow(canvas,at,size*(2.6 if big else 2.0),tint,.75)
		canvas.draw_circle(at,size,Color(deep,.95))
		for k in range(3):
			var sw: float=time*(5+k)+k*2.1
			VfxArt.arc(canvas,at,size*(.45+.18*k),sw,sw+PI*1.1,14,Color(tint if k!=1 else tint2,.9-.2*k),(1.8-.4*k)*scale,true)
		canvas.draw_circle(at,size*.32,Color("ffffff"))
		for m in range(2):
			var orbit: Vector2=Vector2.from_angle(time*(7 if m==0 else -5)+m*PI)*Vector2(size*1.9,size*.8)
			canvas.draw_circle(at+orbit,(2.4 if m==0 else 1.8)*scale,Color("ffffff",.95));VfxArt.glow(canvas,at+orbit,6*scale,tint2 if m==0 else tint,.7)
		if big:
			VfxArt.arc(canvas,at,size*2.1,time*3,time*3+TAU,40,Color(tint,.55),1.6*scale,true)
			VfxArt.star(canvas,at,size*1.6,Color("ffffff"),.75,time*2)
	elif kind in ["boostVial","suppressVial","drugBomb"]:
		# Spinning glass vials: green 증폭, violet 억제, and the large bubbling drug bomb.
		var tint: Color=Color("8fe86a") if kind=="boostVial" else Color("b07cff") if kind=="suppressVial" else Color("c8ff5a")
		var size: float=(15 if kind=="drugBomb" else 8)*scale;var spin: float=time*14
		var lift: float=-sin(clampf(1-p.lifetime/maxf(.05,float(p.metadata.get("life",.6))),0,1)*PI)*(34 if kind=="drugBomb" else 10)*scale
		var c2: Vector2=at+Vector2(0,lift)
		canvas.draw_circle(at+Vector2(0,6*scale),size*.8,Color(0,0,0,.18))
		VfxArt.glow(canvas,c2,size*2.2,tint,.45)
		canvas.draw_circle(c2,size,Color(tint,.9));canvas.draw_circle(c2+Vector2(-size*.3,-size*.3),size*.35,Color(1,1,1,.7))
		var neck:=Vector2.from_angle(spin)*size;canvas.draw_line(c2+neck*.8,c2+neck*1.5,Color("dfe6ee"),3*scale,VfxArt.aa)
		if kind=="drugBomb":
			for k in range(3):canvas.draw_circle(c2+Vector2.from_angle(spin*.5+k*2.1)*size*.55,2.5*scale,Color(1,1,1,.8))
	elif kind=="deagle":
		# A heavy .50 round: a hot white-gold tracer with a short smoky tail.
		VisualShapes.streak(canvas,at-dir*14*scale,dir.angle(),46*scale,4*scale,Color("ffe6a8"),.75)
		VfxArt.glow(canvas,at,12*scale,Color("ffcf6e"),.5)
		canvas.draw_line(at-dir*7*scale,at+dir*5*scale,Color("fff6dc"),4,VfxArt.aa)
	elif kind=="fireOrb":
		# 불의 구: a rolling ball of flame with a short fiery tail.
		VisualShapes.streak(canvas,at-dir*10*scale,dir.angle(),30*scale,9*scale,Color("ff8a3d"),.55)
		VfxArt.glow(canvas,at,22*scale,Color("ff7a2a"),.6)
		canvas.draw_circle(at,10*scale,Color("ff6a2a"));canvas.draw_circle(at-dir*2*scale,6*scale,Color("ffd27a"));canvas.draw_circle(at-dir*3*scale,3*scale,Color("fff6dc"))
	elif kind=="voidStar":
		# 솟구침: a green four-point star with a hazy tail.
		VisualShapes.streak(canvas,at-dir*10*scale,dir.angle(),30*scale,8*scale,Color("8fd14f"),.5)
		VfxArt.glow(canvas,at,26*scale,Color("6fc23a"),.6)
		VfxArt.star(canvas,at,14*scale,Color("d8ff9a"),1,dir.angle())
		canvas.draw_circle(at,3.5*scale,Color("ffffff"))
	elif kind=="soulOrb":
		# 영혼 구체: a pale soul flame with a wispy violet tail.
		VisualShapes.streak(canvas,at-dir*10*scale,dir.angle(),32*scale,8*scale,Color("a879e0"),.5)
		VfxArt.glow(canvas,at,20*scale,Color("8d5ad0"),.55)
		canvas.draw_circle(at,9*scale,Color("6a3aa8"));canvas.draw_circle(at-dir*2*scale,5.5*scale,Color("d8c2ff"));canvas.draw_circle(at-dir*3*scale,2.5*scale,Color("ffffff"))
	elif kind=="redMagnum":
		# 붉은 매그넘: a blood-red tracer with a dark core.
		VisualShapes.streak(canvas,at-dir*14*scale,dir.angle(),46*scale,4*scale,Color("ff6a5a"),.8)
		VfxArt.glow(canvas,at,12*scale,Color("d23a4a"),.55)
		canvas.draw_line(at-dir*7*scale,at+dir*5*scale,Color("ffd6d0"),4,VfxArt.aa)
	elif kind=="crossBolt":
		# A short steel-tipped bolt with a pale wind streak behind it.
		VisualShapes.streak(canvas,at-dir*10*scale,dir.angle(),26*scale,3*scale,Color("dff7ec"),.55)
		canvas.draw_line(at-dir*11*scale,at+dir*9*scale,Color("8a5a36"),2.5,VfxArt.aa)
		canvas.draw_primitive(PackedVector2Array([at+dir*14*scale,at+dir*8*scale+dir.orthogonal()*3*scale,at+dir*8*scale-dir.orthogonal()*3*scale]),PackedColorArray([Color("e6ebf0")]),PackedVector2Array())
	elif kind=="feather":
		# A green-and-gold feather spinning gently, with a pale wind wisp.
		VisualShapes.streak(canvas,at-dir*8*scale,dir.angle(),20*scale,3*scale,Color("e8fff0"),.45)
		var n:=dir.orthogonal()*4*scale;var spin: float=sin(p.lifetime*30)*.25
		var d2: Vector2=dir.rotated(spin)
		canvas.draw_colored_polygon(PackedVector2Array([at+d2*11*scale,at+n,at-d2*9*scale,at-n]),Color("6fcf6a"))
		canvas.draw_line(at-d2*10*scale,at+d2*11*scale,Color("ffd65c"),1.5,VfxArt.aa)
	elif kind=="needle":
		# A thin dark needle with a violet glint.
		VisualShapes.streak(canvas,at-dir*12*scale,dir.angle(),24*scale,2*scale,Color("b78cff"),.45)
		canvas.draw_line(at-dir*10*scale,at+dir*10*scale,Color("2b1f3d"),2.2,VfxArt.aa)
		canvas.draw_circle(at+dir*10*scale,1.6*scale,Color("e8d8ff"))
	elif kind=="heart":
		# The charm heart: a pink heart pulsing inside a soft glow.
		var beat: float=1+.12*sin(p.lifetime*24);var hs: float=26*scale*beat
		VfxArt.glow(canvas,at,56*scale,Color("ff5fa8"),.5)
		VisualShapes.streak(canvas,at-dir*30*scale,dir.angle(),70*scale,18*scale,Color("ffb3d6"),.35)
		for k in range(3):
			var q: Vector2=at-dir*(26+k*16)*scale+dir.orthogonal()*sin(p.lifetime*18+k*2)*10*scale
			canvas.draw_circle(q,(4-k)*scale,Color("ffd0e6",.7-k*.2))
		var pts:=PackedVector2Array()
		for i in range(28):
			var t: float=TAU*i/28.0
			var hx: float=16*pow(sin(t),3);var hy: float=-(13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t))
			pts.append(at+Vector2(hx,hy)/16.0*hs)
		canvas.draw_colored_polygon(pts,Color("ff4f9a"));canvas.draw_polyline(pts+PackedVector2Array([pts[0]]),Color("ffd0e6"),1.5,VfxArt.aa)
		canvas.draw_circle(at+Vector2(-hs*.35,-hs*.25),hs*.18,Color(1,1,1,.6))
	elif kind=="markShell":
		# The marking shell: a red-ringed round trailing sparks.
		VfxArt.glow(canvas,at,22*scale,Color("ff6a5a"),.5)
		canvas.draw_circle(at,8*scale,Color("2a2f38"));canvas.draw_arc(at,8*scale,0,TAU,16,Color("ff7a6a"),2.5,VfxArt.aa)
		canvas.draw_circle(at,3*scale,Color("ffe0a8"))
		VisualShapes.streak(canvas,at-dir*16*scale,dir.angle(),30*scale,4*scale,Color("ffd6c4"),.5)
	elif kind=="iceShard":
		# Faceted ice crystal with a frosty glow.
		VfxArt.glow(canvas,at,18*scale,Color("9fdcff"),.45)
		var n:=dir.orthogonal()*5*scale
		canvas.draw_colored_polygon(PackedVector2Array([at+dir*14*scale,at+n,at-dir*10*scale,at-n]),Color("d8f4ff"))
		canvas.draw_line(at-dir*8*scale,at+dir*12*scale,Color("ffffff"),1.2,VfxArt.aa)
	elif kind=="star":
		for i in range(4):VisualShapes.streak(canvas,at,time*2+i*PI/2,20*scale,4*scale,Color("f0e5ff"),.9)
	elif kind=="sorcererBolt":
		# 마나탄: a bright mana orb with a pale trail and a turning star at its core.
		VfxArt.glow(canvas,at,28*scale,Color("9fb8ff"),.55)
		VisualShapes.streak(canvas,at,a,52*scale,10*scale,Color("b8c8ff"),.7)
		canvas.draw_circle(at,7*scale,Color("e8eeff"))
		VfxArt.cross(canvas,at,26*scale,3*scale,Color.WHITE,.9,time*5)
	elif kind=="manaBolt":
		# 마나 투사체: a slow, heavy blue sphere pulsing as it floats.
		var pulse: float=1+.15*sin(time*9)
		VfxArt.glow(canvas,at,34*scale*pulse,Color("6fb4ff"),.5)
		for i in range(3):canvas.draw_circle(at,(13-i*4)*scale*pulse,Color(Color("8fd0ff").lerp(Color.WHITE,i*.35),.35+i*.25))
		for i in range(3):canvas.draw_arc(at,17*scale,time*4+i*TAU/3,time*4+i*TAU/3+.8,8,Color("d8f0ff",.8),2*scale,VfxArt.aa)
	else:
		for i in range(3):canvas.draw_circle(at,(10-i*3)*scale,Color(c,.08+i*.12))
		VisualShapes.streak(canvas,at,a,30*scale,9*scale,c,.85)
		if kind=="light":ArenaIcon.draw(canvas,at,"heal",11*scale,Color("e8fff4"))

## 굴절 프리즘 섬광: a spinning cut gem throwing a rainbow split behind it, with glints on the way.
const PRISM = [Color("ff6b8a"), Color("ffb35a"), Color("ffe96a"), Color("7dffb0"), Color("6fd8ff"), Color("a98bff")]
static func prism_shot(canvas: CanvasItem,at: Vector2,dir: Vector2,trail: Array,time: float,scale: float,seed: int) -> void:
	var n: Vector2=dir.orthogonal()
	# The split: six colour bands fanning out from the gem's tail.
	for i in range(1,trail.size()):
		var k: float=float(i)/trail.size()
		for c in range(PRISM.size()):
			var off: float=(c-2.5)*2.2*scale*(1-k)
			canvas.draw_line(trail[i-1]+n*off,trail[i]+n*off,Color(PRISM[c],k*.5),maxf(1,2.2*scale*k),VfxArt.aa)
	for i in range(0,trail.size(),3):VfxArt.star(canvas,trail[i]+n*sin(time*9+i)*6*scale,3*scale,PRISM[(i/3+seed)%PRISM.size()],float(i+1)/maxi(1,trail.size())*.8,time*3+i)
	VfxArt.glow(canvas,at,30*scale,Color("dff6ff"),.55);VfxArt.glow(canvas,at,16*scale,PRISM[int(time*6+seed)%PRISM.size()],.45)
	# The gem: an eight-faceted diamond turning in flight.
	var spin: float=time*7+seed;var outer:=PackedVector2Array()
	for k in range(8):outer.append(at+Vector2.from_angle(spin+k*TAU/8)*(13 if k%2==0 else 8)*scale)
	canvas.draw_colored_polygon(outer,Color("e9fbff",.92))
	for k in range(0,8,2):canvas.draw_colored_polygon(PackedVector2Array([at,outer[k],outer[(k+1)%8]]),Color(PRISM[(k/2+seed)%PRISM.size()],.55))
	outer.append(outer[0]);canvas.draw_polyline(outer,Color.WHITE,1.4*scale,true)
	VfxArt.cross(canvas,at,24*scale,2*scale,Color.WHITE,.85,spin*.5)

## 히유: a shining golden star. 햇빛지팡이 stars spin, leave sparkles and dim as they slow and die;
## 찬란한 별 is huge, with rays, a halo of small stars and a long gold trail.
static func golden_star(canvas: CanvasItem,at: Vector2,trail: Array,time: float,scale: float,giant: bool,speed: float,life: float,stacks: int,seed: int) -> void:
	var fade: float=clampf(life/.5,0,1) if not giant else clampf(life/.3,0,1)
	var r: float=(30 if giant else 14)*scale
	for i in range(trail.size()):
		var k: float=float(i+1)/maxi(1,trail.size())
		VfxArt.glow(canvas,trail[i],r*(1.3 if giant else 1.1)*k,Color("ffc94a"),(.32 if giant else .2)*k*fade)
		if i%2==0:VfxArt.star(canvas,trail[i]+Vector2.from_angle(i*2.4+seed)*r*.5,(6 if giant else 3)*scale*k,Color("fff1b0"),.8*k*fade,time*3+i)
	VfxArt.glow(canvas,at,r*(3.2 if giant else 2.6),Color("ffb52e"),.45*fade)
	VfxArt.glow(canvas,at,r*1.6,Color("ffe58a"),.8*fade)
	if giant:
		for k in range(8):VfxArt.flare(canvas,at,time*.8+k*TAU/8,r*(2.4+.5*sin(time*6+k)),Color("ffe9a0"),.5*fade)
		for k in range(mini(12,4+stacks)):
			var o: float=time*1.6+k*TAU/mini(12,4+stacks)
			VfxArt.star(canvas,at+Vector2.from_angle(o)*r*1.7,7*scale,Color("fff4c2"),.9*fade,time*4+k)
	var spin: float=time*(2.5 if giant else 5)+seed
	var pts:=PackedVector2Array()
	for k in range(10):pts.append(at+Vector2.from_angle(spin+k*TAU/10-PI*.5)*(r if k%2==0 else r*.45))
	var rim:=PackedVector2Array()
	for k in range(10):rim.append(at+Vector2.from_angle(spin+k*TAU/10-PI*.5)*(r*1.18 if k%2==0 else r*.58))
	canvas.draw_colored_polygon(rim,Color("c77a12",.85*fade))
	canvas.draw_colored_polygon(pts,Color("ffd451",fade))
	var core:=PackedVector2Array()
	for k in range(10):core.append(at+Vector2.from_angle(spin+k*TAU/10-PI*.5)*(r*.6 if k%2==0 else r*.27))
	canvas.draw_colored_polygon(core,Color("fff8dc",fade))
	pts.append(pts[0]);canvas.draw_polyline(pts,Color("fff0a8",fade),maxf(1,(2.4 if giant else 1.3)*scale),true)
	VfxArt.star(canvas,at,r*1.2,Color("ffffff"),.85*fade,spin)
