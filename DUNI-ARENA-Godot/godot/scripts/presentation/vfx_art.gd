class_name VfxArt
extends RefCounted
## Small shared masks, smooth gradient ribbons and hand-shaped magic geometry.
## All randomness is local deterministic decoration. No gameplay writes or RNG reads.
const GLOW=preload("res://assets/vfx/glow.png")
const FLARE=preload("res://assets/vfx/flare.png")
const GLINT=preload("res://assets/vfx/glint.png")
const SMOKE=preload("res://assets/vfx/smoke.png")
const PRESSURE=preload("res://assets/vfx/pressure_wave.png")
const DEATH_WAVE=preload("res://assets/vfx/death_wave.svg")
## Antialiased battle lines and arcs. CombatPresentation turns it off while the field is crowded
## (many units or effects): smooth edges cost far more geometry than the shapes themselves.
static var aa: bool = true
static func glow(c: CanvasItem,p: Vector2,r: float,color: Color,alpha: float=1,aspect: float=1) -> void:
	if r<=0 or alpha<=0:return
	c.draw_texture_rect(GLOW,Rect2(p-Vector2(r,r*aspect),Vector2(r*2,r*2*aspect)),false,Color(color,alpha*color.a))
## An arc as in draw_arc. Thin smoothed arcs go out as short segments: consecutive ones batch into
## one draw call, where each smoothed draw_arc cost three. Wide ones keep draw_arc's joins.
static func arc(c: CanvasItem,center: Vector2,radius: float,from: float,to: float,count: int,color: Color,width: float=-1.0,smooth: bool=false) -> void:
	if not smooth or width>3.0 or count<2:c.draw_arc(center,radius,from,to,count,color,width,smooth);return
	var delta: float=clampf(to-from,-TAU,TAU);var points:=PackedVector2Array();points.resize((count-1)*2)
	var prev: Vector2=center+Vector2.from_angle(from)*radius
	for i in range(1,count):
		var p: Vector2=center+Vector2.from_angle(from+delta*i/(count-1.0))*radius
		points[i*2-2]=prev;points[i*2-1]=p;prev=p
	c.draw_multiline(points,color,width,true)
static var QUAD_UV:=PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)])
static func quad(c: CanvasItem,texture: Texture2D,p: Vector2,extent: Vector2,angle: float,color: Color) -> void:
	# A collapsed quad (size or fade run to 0) fails triangulation; nothing to show anyway.
	if absf(extent.x)<.05 or absf(extent.y)<.05 or color.a<=.003:return
	var d:=Vector2.from_angle(angle);var n:=d.orthogonal();var x:=d*extent.x;var y:=n*extent.y
	# A primitive, not a polygon: neighbouring quads of one texture share a draw call.
	c.draw_primitive(PackedVector2Array([p-x-y,p+x-y,p+x+y,p-x+y]),PackedColorArray([color]),QUAD_UV,texture)
static func flare(c: CanvasItem,p: Vector2,angle: float,length: float,color: Color,alpha: float=1) -> void:
	quad(c,FLARE,p,Vector2(length,length*.17),angle,Color(color,alpha))
## A sharp cross flash: `points` thin needle spikes (4 = "+", 8 adds the diagonals at 60%), a
## coloured edge round a white core.
static func cross(c: CanvasItem,p: Vector2,length: float,width: float,color: Color,alpha: float=1,angle: float=0,points: int=4,diagonal: float=.6) -> void:
	if length<=0 or alpha<=0:return
	for k in range(points):
		var long: bool=points==4 or k%2==0
		var d:=Vector2.from_angle(angle+k*TAU/points);var n:=d.orthogonal();var l: float=length*(1.0 if long else diagonal);var w: float=width*(1.0 if long else .7)
		# Convex kites drawn as primitives: no triangulation (which fails on very thin ones).
		c.draw_primitive(PackedVector2Array([p+n*w,p+d*l,p-n*w,p-d*w*.5]),PackedColorArray([Color(color,alpha)]),PackedVector2Array())
		c.draw_primitive(PackedVector2Array([p+n*w*.45,p+d*l*.82,p-n*w*.45,p-d*w*.3]),PackedColorArray([Color(1,1,1,alpha)]),PackedVector2Array())
	c.draw_circle(p,width*1.1,Color(1,1,1,alpha))
static func star(c: CanvasItem,p: Vector2,r: float,color: Color,alpha: float=1,angle: float=0) -> void:
	quad(c,GLINT,p,Vector2.ONE*r,angle,Color(color,alpha))
static func ribbon(c: CanvasItem,p: Vector2,r: float,start: float,end: float,width: float,color: Color,alpha: float=1) -> void:
	if r<=.01 or alpha<=0 or absf(end-start)<.001:return
	var points:=PackedVector2Array();var colors:=PackedColorArray();var steps: int=24
	width=minf(width,r*.9)
	for side in [1,-1]:
		for j in (range(steps+1) if side==1 else range(steps-1,0,-1)):
			var t: float=float(j)/steps
			var w: float=width*pow(maxf(0,sin(t*PI)),.7);var a: float=lerpf(start,end,t)
			points.append(p+Vector2.from_angle(a)*(r+w*(.13 if side==1 else -.85)))
			colors.append(Color(color,alpha*sin(t*PI)*(.55+.45*t)))
	c.draw_polygon(points,colors)
static func ellipse(c: CanvasItem,p: Vector2,r: float,height: float,color: Color,width: float=2,start: float=0,end: float=TAU) -> void:
	var points:=PackedVector2Array()
	for i in range(49):
		var a: float=lerpf(start,end,float(i)/48);points.append(p+Vector2(cos(a)*r,sin(a)*r*height))
	c.draw_polyline(points,color,width,VfxArt.aa)
static func sigil(c: CanvasItem,p: Vector2,r: float,time: float,color: Color,alpha: float=.6) -> void:
	for i in range(8):
		var a: float=i*TAU/8+time*.14;var d:=Vector2.from_angle(a);var n:=d.orthogonal();var at: Vector2=p+d*r
		c.draw_polyline(PackedVector2Array([at-n*3-d*5,at+d*3,at+n*3-d*5]),Color(color,alpha),1.3,VfxArt.aa)
		c.draw_line(at+d*7,at+d*11,Color(color,alpha*.65),1)
	for i in range(3):c.draw_arc(p,r*.95,time*.2+i*TAU/3,time*.2+i*TAU/3+1.65,22,Color(color,alpha*.55),1.2,VfxArt.aa)
static func shield(c: CanvasItem,p: Vector2,r: float,color: Color,time: float) -> void:
	glow(c,p,r*1.4,color,.16)
	var points:=PackedVector2Array()
	for i in range(7):points.append(p+Vector2.from_angle(PI/6+i*TAU/6)*r)
	c.draw_colored_polygon(points,Color(color,.055));c.draw_polyline(points,Color(color,.6),1.5,VfxArt.aa)
	for i in range(6):
		var a: float=PI/6+i*TAU/6
		var at: Vector2=p+Vector2.from_angle(a)*r*.63;var cell:=PackedVector2Array()
		for j in range(7):cell.append(at+Vector2.from_angle(PI/6+j*TAU/6)*r*.25)
		c.draw_polyline(cell,Color(color,.12+.1*sin(time*2+i)),.8,VfxArt.aa)
	c.draw_arc(p,r+2,time*.5,time*.5+PI*.7,24,Color("e6fcff",.75),2,VfxArt.aa)
static func effect(c: CanvasItem,e: Dictionary) -> bool:
	var t: float=clampf(float(e.age)/maxf(.001,float(e.life)),0,1);var fade: float=pow(1-t,1.6)
	var p: Vector2=e.point;var r: float=e.radius;var color: Color=e.color;var angle: float=e.get("angle",0)
	match String(e.kind):
		"vines":
			# Thorny vines burst out of the ground, then sink back (홀리우드). angle seeds the layout.
			var count: int=int(e.get("count",3));var grow: float=minf(1,t/.25)*(1-maxf(0,(t-.7)/.3))
			var pit:=PackedVector2Array()
			for i in range(20):pit.append(p+Vector2(cos(i*TAU/20),sin(i*TAU/20)*.45)*r*.9)
			c.draw_colored_polygon(pit,Color("2a1a10",.45*fade))
			for i in range(count):
				var a: float=angle*7.3+i*TAU/count;var base: Vector2=p+Vector2(cos(a),sin(a)*.45)*r*(.25 if count>1 else 0.0)
				var h: float=r*(.85+.25*sin(a*3.1))*grow;var lean: float=sin(a*2.3)*r*.35*grow;var w: float=r*.16
				var tip: Vector2=base+Vector2(lean,-h)
				c.draw_primitive(PackedVector2Array([base+Vector2(-w,0),base+Vector2(w,0),tip]),PackedColorArray([Color("3f7a2a")]),PackedVector2Array())
				c.draw_primitive(PackedVector2Array([base+Vector2(w*.2,0),base+Vector2(w,0),tip]),PackedColorArray([Color("2a5420")]),PackedVector2Array())
				for k in range(1,4):
					var q: Vector2=base.lerp(tip,k/4.0);var side: float=1 if k%2==0 else -1
					c.draw_primitive(PackedVector2Array([q,q+Vector2(side*w*1.4,-w*.4),q+Vector2(0,-w*.9)]),PackedColorArray([Color("9a2a2a")]),PackedVector2Array())
				c.draw_circle(base.lerp(tip,.55)+Vector2(w*.7,0),w*.45,Color("e8443a"))
			return true
		"hit","critical","projectile_hit":
			# Hit spark (as in action games): a small 4-point star at the contact point that pops
			# open in 1-2 frames and shrinks away; short sparks fly on along the hit. No rings or waves.
			# Each hit turns its star to a random angle and spins it a little while it flashes.
			var critical: bool=e.kind=="critical";var tilt: float=float(e.get("spin_at",0))+float(e.get("spin",0))*t
			var contact: Vector2=p-Vector2.from_angle(angle)*14
			var pop: float=t/.2 if t<.2 else pow(1-(t-.2)/.8,1.6)
			var length: float=(160.0 if critical else 112.0 if e.kind=="hit" else 90.0)*pop;var width: float=(12.0 if critical else 8.5)*pop
			# Bright and white: a hot white glow, a near-white star (a hint of the hit's colour on its
			# edge), and a pure white needle cross on top.
			var pale: Color=color.lerp(Color.WHITE,.75)
			glow(c,contact,length*1.1,pale,.95*pop)
			glow(c,contact,length*.6,Color.WHITE,pop)
			if critical:cross(c,contact,length*1.2,width*1.3,color.lerp(Color.WHITE,.4),.8,tilt)
			cross(c,contact,length,width,pale,1,tilt,8,.38)
			cross(c,contact,length*.75,width*.45,Color.WHITE,1,tilt)
			for i in range(5 if critical else 3):
				var a: float=angle+(i-(2 if critical else 1))*.5;var d:=Vector2.from_angle(a);var at: Vector2=contact+d*(10+t*(46 if critical else 32))
				c.draw_line(at-d*10*(1-t),at,Color(color.lightened(.4),fade),2.5 if critical else 1.8,VfxArt.aa)
			return true
		"parry_success","warrior_parry":
			# 패링: a round, glowing blue shield bubble pops up round the defender (about its size),
			# the rim flares where the blow landed, then it fades. A perfect parry adds a gold rim.
			var perfect: bool=e.get("perfect",false);var pop: float=minf(1,t*7);var snap: float=minf(1,t*8)*(1-pow(t,.6))
			var R: float=r*(.8+.2*pop)*(1+.06*sin(t*30)*(1-t))
			var d:=Vector2.from_angle(angle);var contact: Vector2=p+d*R
			glow(c,p,R*1.6,Color("5fd0ff"),.6*fade)
			c.draw_circle(p,R,Color(Color("4fb8ff"),.26*fade))
			c.draw_arc(p,R*.82,0,TAU,40,Color(Color("bff4ff"),.35*fade),1.5,VfxArt.aa)
			c.draw_arc(p,R,0,TAU,48,Color(Color("dffbff"),fade),3.5*(1-t)+2,VfxArt.aa)
			if perfect:c.draw_arc(p,R+5,0,TAU,48,Color(Color("ffe08a"),fade),2.5*(1-t)+1.5,VfxArt.aa)
			# Gloss on the upper left, and the struck side of the rim burning white.
			c.draw_arc(p,R*.72,-2.5,-1.5,10,Color(1,1,1,.6*fade),3,VfxArt.aa)
			c.draw_arc(p,R,angle-.7,angle+.7,14,Color(1,1,1,fade),6*(1-t)+2,VfxArt.aa)
			glow(c,contact,R*.7,Color("e8ffff"),.8*fade)
			cross(c,contact,(46 if perfect else 34)*snap,(5 if perfect else 4)*snap,Color("ffe08a") if perfect else Color("bff4ff"),fade,angle+PI/4,8,.4)
			for i in range(4):
				var a: float=float(e.age)*3+i*TAU/4;star(c,p+Vector2.from_angle(a)*R,9,Color("e8ffff"),fade,a)
			return true
		"parry_fail":
			# 패링 실패: a red guard ring cracking apart, its pieces falling, and a red X.
			var drop: float=t*t*40
			for i in range(6):
				var a0: float=i*TAU/6+.2;var off:=Vector2.from_angle(a0+.25)*t*26+Vector2(0,drop*(.6+.15*i))
				c.draw_arc(p+off,r*.9,a0,a0+.75,8,Color(Color("ff6a5a"),fade),5*(1-t)+1.5,VfxArt.aa)
			var x: Vector2=p+Vector2(0,-r*1.1);var w: float=14*(1-t*.4)
			glow(c,x,30,Color("ff3a3a"),fade*.6)
			c.draw_line(x+Vector2(-w,-w),x+Vector2(w,w),Color(Color("ff5a4a"),fade),6,VfxArt.aa);c.draw_line(x+Vector2(w,-w),x+Vector2(-w,w),Color(Color("ff5a4a"),fade),6,VfxArt.aa)
			return true
		"clash":
			var expand: float=1-pow(1-t,3);var radius: float=r*(.15+.68*expand)
			glow(c,p,r*.8,Color("ff9f66"),fade*.7)
			flare(c,p,angle+.65,r*(1-t),Color("fff0c8"),fade);flare(c,p,angle-.85,r*.8*(1-t),Color("b5dfff"),fade)
			for i in range(6):
				var a: float=i*TAU/6+angle;var at: Vector2=p+Vector2.from_angle(a)*radius
				c.draw_arc(p,radius,a+.06,a+.7,9,Color("ffd18c" if i%2==0 else "a9e9ff",fade),2,VfxArt.aa)
				star(c,at,7,Color("fff1c9"),fade,a)
			return true
		"explosion":
			var expand: float=1-pow(1-t,3);var radius: float=r*expand
			glow(c,p,r*.8,Color("ff762f"),fade*.8)
			if t<.25:glow(c,p,r*.55*(1-t*2),Color("fff0c7"),(1-t*4)*.95)
			for i in range(7):
				var a: float=i*2.399;var at: Vector2=p+Vector2.from_angle(a)*r*(.1+expand*.38)+Vector2(0,-t*r*.2)
				quad(c,SMOKE,at,Vector2.ONE*r*(.28+t*.2),a,Color("593d37",sin(t*PI)*.5))
				ribbon(c,p,radius*(.65+i*.04),a,a+.9,16*(1-t),Color("ffb057"),fade*.65)
			c.draw_arc(p,radius,0,TAU,64,Color("ffc783",fade*.8),maxf(1,6*(1-t)),VfxArt.aa)
			ellipse(c,p+Vector2(0,12),radius,.38,Color("ffe4af",fade*.6),2)
			if t<.4:flare(c,p,-.2,r*(1-t),Color("fff0cb"),fade)
			return true
		"shield_hit","shield_break","invincible","hero_rescue":
			var shatter: bool=e.kind=="shield_break";var radius: float=r*(.65+.5*t)
			glow(c,p,r*1.6,color,fade*.5)
			for i in range(6):
				var a: float=i*TAU/6+PI/6;var d:=Vector2.from_angle(a);var at: Vector2=p+d*(radius+(t*r*.8 if shatter else 0))
				var n:=d.orthogonal()
				c.draw_primitive(PackedVector2Array([at+d*9,at-d*5+n*8,at-d*8-n*5]),PackedColorArray([Color(color,fade*.6)]),PackedVector2Array())
				if not shatter:c.draw_line(at, p+Vector2.from_angle(a+TAU/6)*radius,Color("e8ffff",fade*.65),1.5,VfxArt.aa)
			star(c,p,r*.4,Color("e4ffff"),fade*.7)
			return true
		"bomb_warning":
			# 폭탄 투하: a red circle filling up as the bomb's shadow grows; the bomb drops into it.
			var pulse: float=.5+.5*sin(t*TAU*3)
			c.draw_circle(p,r*t,Color(color,.16+.1*pulse));c.draw_arc(p,r,0,TAU,40,Color(color,.75),2.5,aa)
			c.draw_circle(p+Vector2(0,4),6+10*t,Color(0,0,0,.35))
			var drop: Vector2=p+Vector2(0,-260*(1-t))
			c.draw_circle(drop,10,Color("2a2a32"));c.draw_line(drop+Vector2(4,-8),drop+Vector2(9,-15),Color("c9a46a"),2);glow(c,drop+Vector2(9,-15),7,Color("ffd27a"),.8)
			return true
		"synergy_hex":
			# 시너지 on: a hexagon rolls out from the unit and its emblem rises over it.
			var hex:=PackedVector2Array()
			for i in range(7):hex.append(p+Vector2.from_angle(PI/6+i*TAU/6)*r*(.7+.9*t))
			c.draw_polyline(hex,Color(color,fade*.9),2.5,aa)
			glow(c,p,r*1.4,color,fade*.3)
			if t<.85:SynergyCatalog.draw_badge(c,p+Vector2(0,-34-22*t),10,StringName(e.get("key",SynergyCatalog.GLADIATOR)),true)
			return true
		"dragon_heart":
			# 용의 심장: a ring of fire rolling out to the burst radius.
			glow(c,p,r*1.1,Color("ff8a4a"),fade*.35)
			c.draw_arc(p,r*(.35+.65*t),0,TAU,48,Color("ffbf72",fade*.85),4,VfxArt.aa);c.draw_arc(p,r*(.25+.6*t),0,TAU,48,Color("ff6a3a",fade*.5),2,VfxArt.aa)
			for i in range(10 if fade>.02 else 0):
				var a: float=i*TAU/10+t;var at: Vector2=p+Vector2.from_angle(a)*r*(.35+.65*t)
				c.draw_primitive(PackedVector2Array([at+Vector2(0,-12*fade),at+Vector2(5,0),at+Vector2(-5,0)]),PackedColorArray([Color("ffd27a",fade*.8)]),PackedVector2Array())
			return true
		"heal","vigor_totem","charge_totem":
			var color_heal:=Color("83efc4") if e.kind!="charge_totem" else Color("a4baff")
			glow(c,p,r*2,color_heal,fade*.35);ellipse(c,p+Vector2(0,20),r*(.5+t*.6),.28,Color(color_heal,fade*.75),2)
			for i in range(7):
				var phase: float=fposmod(i*.137+t*.8,1);var at: Vector2=p+Vector2(sin(i*6.3)*r*.65,25-phase*r*1.7)
				star(c,at,7*sin(phase*PI)+2,Color("caffeb"),sin(phase*PI)*fade,.3)
			return true
		"reflect":
			glow(c,p,r*1.8,Color("b3a5ff"),fade*.55)
			for i in range(5):
				var a: float=i*TAU/5+t*.8;var at: Vector2=p+Vector2.from_angle(a)*r*(.4+t*.8);var d:=Vector2.from_angle(a)
				c.draw_colored_polygon(PackedVector2Array([at+d*15,at+d.orthogonal()*7,at-d*9,at-d.orthogonal()*7]),Color("c4f6ff",fade*.65))
				c.draw_line(at-d*8,at+d*9,Color("ffffff",fade),1,VfxArt.aa)
			flare(c,p,angle,r,Color("e9cfff"),fade)
			return true
		"ultimate","transcendence","final_kill":
			var violet:=Color("bfa2ff") if e.kind=="transcendence" else color
			glow(c,p,r*1.35,violet,fade*.55);sigil(c,p,r*(.45+.3*t),t*4,violet,fade*.8)
			for i in range(8):
				var a: float=i*2.399;var at: Vector2=p+Vector2.from_angle(a)*r*(.5+sin(t*PI)*.3)
				star(c,at,5+sin(t*PI)*5,Color("f2e3ff"),fade,a)
			flare(c,p,angle,r*(1-t),Color("fff0e7"),fade*.9)
			return true
		"ult_hit":
			glow(c,p,r*(.9-t*.4),color,fade*.7)
			flare(c,p,angle,r*1.3*(1-t*.5),Color("fff6e6"),fade);flare(c,p,angle+PI/2,r*.7*(1-t),color,fade*.8)
			pressure(c,p,angle,r*(.3+t*1.1),color,fade*.8)
			for i in range(8):
				var a: float=angle+(i-3.5)*.35;var d:=Vector2.from_angle(a)
				c.draw_line(p+d*r*(.2+t*.9),p+d*r*(.45+t*1.2),Color(color,fade),3,VfxArt.aa)
			star(c,p,r*.4*(1-t),Color.WHITE,fade)
			return true
		"ult_release":
			var spread: float=1-pow(1-t,3)
			glow(c,p,r*(1.1-t*.5),color,fade*.8);glow(c,p,r*.4,Color("fff6e6"),fade)
			for i in range(2):
				var phase: float=clampf((t-i*.15)/.85,0,1)
				if phase>0:pressure(c,p,angle,r*(.25+phase*1.3),Color("fff3dc") if i==0 else color,pow(1-phase,1.5)*.9)
			for i in range(12):
				var a: float=angle+i*TAU/12;flare(c,p+Vector2.from_angle(a)*r*spread*.6,a,r*.5*(1-t),color,fade*.85)
			star(c,p,r*.5*(1-t),Color.WHITE,fade)
			return true
		"storm_burst":
			# 번개 마법사 대방전: a white flash, a sky-blue shock ring rolling out and forked bolts that
			# flicker to new spots, then a crackling rim that fades.
			var grow: float=1-pow(1-minf(1,t*3),3)
			glow(c,p,r*(.5+grow*.8),Color("7bbfff"),fade*.6);glow(c,p,r*.35*(1-t),Color("ffffff"),fade)
			c.draw_arc(p,r*grow,0,TAU,64,Color("cfeeff",fade*.9),10*(1-t)+2,VfxArt.aa)
			c.draw_arc(p,r*grow*.82,0,TAU,64,Color("7bbfff",fade*.5),4,VfxArt.aa)
			var flick: int=int(e.age*24)
			for i in range(12):
				var a: float=i*TAU/12+VisualParticles.noise(i+flick)*.4
				var end: Vector2=p+Vector2.from_angle(a)*r*grow*(.85+VisualParticles.noise(i*5+flick)*.25)
				VisualShapes.bolt(c,p+Vector2.from_angle(a)*12,end,Color("9fdcff",fade),i+flick*13,4*(1-t)+1.5)
				if i%3==0:VisualShapes.bolt(c,end,end+Vector2.from_angle(a+.9)*r*.22,Color("dff6ff",fade),i*7+flick,2)
				star(c,end,10*(1-t)+3,Color("f3fbff"),fade,a)
		"great_slash":
			# 두비두밤 강타: one huge bright crescent swept across the front, with a dark cut line.
			var sweep: float=minf(1,t*4)
			VfxArt.ribbon(c,p,r,angle-1.25,angle-1.25+2.5*sweep,r*.42,Color(color,.4),fade*.6)
			VfxArt.ribbon(c,p,r*.96,angle-1.2,angle-1.2+2.4*sweep,r*.3,color,fade)
			VfxArt.ribbon(c,p,r*.93,angle-1.1,angle-1.1+2.2*sweep,r*.12,Color("ffffff"),fade)
			glow(c,p+Vector2.from_angle(angle)*r*.7,r*.6,color,fade*.45)
		"ult_impact":
			# Ground cracks radiate from the landing point and linger while the shockwaves roll out.
			for i in range(9):
				var a: float=i*TAU/9+VisualParticles.noise(i+p.x)*.5;var length: float=r*(.55+VisualParticles.noise(i*3+p.y)*.6)*minf(1,t*6)
				var points:=PackedVector2Array([p])
				for j in range(1,5):points.append(p+Vector2.from_angle(a+(VisualParticles.noise(i*7+j+p.x)-.5)*.5)*length*j/4)
				c.draw_polyline(points,Color("2a1e14",fade*.85),3,VfxArt.aa);c.draw_polyline(points,Color(color,fade*.6),1,VfxArt.aa)
			glow(c,p,r*(1.2-t*.6),color,fade*.7);glow(c,p,r*.4,Color("fff1d8"),fade)
			for i in range(3):
				var phase: float=clampf((t-i*.1)/.6,0,1)
				if phase>0 and phase<1:pressure(c,p,0,r*(.2+phase*1.6),Color("ffe9c4") if i==0 else color,pow(1-phase,1.4))
			ellipse(c,p,r*(1-pow(1-t,4))*1.3,.5,Color("d8b98a",fade*.7),4)
			return true
		"launch":
			glow(c,p,r*1.5,color,fade*.6);flare(c,p,angle,r*(1-t),Color("fff1d5"),fade)
			for side in [-1,1]:flare(c,p,angle+side*.55,r*.45*(1-t),color,fade*.65)
			return true
		"stun","wave_stun":
			glow(c,p,r,color,fade*.2)
			for i in range(3):
				var a: float=i*TAU/3+t*3;var at: Vector2=p+Vector2(cos(a)*r*.5,-25+sin(a)*5)
				star(c,at,8,Color("ffe49c"),fade,a)
			return true
		"death":
			death_burst(c,p,r,t,color)
			return false # The body dissolve is drawn separately.
		"warrior_release":
			var swing: float=1-pow(1-t,3)
			for i in range(3):ribbon(c,p,r-i*9,angle-1.65,angle-1.65+swing*3.0,48-i*12,Color("fff0c3") if i==2 else Color("ffb36b"),fade*(.9-i*.15))
			glow(c,p+Vector2.from_angle(angle)*55,70,Color("ffc174"),fade*.4)
			return true
	return false
static func pressure(c: CanvasItem,p: Vector2,angle: float,radius: float,color: Color,alpha: float=1) -> void:
	if radius<=0 or alpha<=0:return
	quad(c,PRESSURE,p,Vector2(radius,radius*.82),angle,Color(color,alpha))
static func death_burst(c: CanvasItem,p: Vector2,r: float,t: float,color: Color) -> void:
	var expand: float=1-pow(1-t,3);var fade: float=pow(1-t,1.5)
	glow(c,p,r*(.75-t*.4),Color("fff0d5"),fade*.85)
	quad(c,DEATH_WAVE,p,Vector2.ONE*r*(.18+expand*1.7),0,Color(color,fade*.95))
	if t>.08:
		var second: float=(t-.08)/.92
		quad(c,DEATH_WAVE,p,Vector2.ONE*r*(.1+(1-pow(1-second,3))*1.3),0,Color("fff3d9",pow(1-second,2)*.5))
	for i in range(12):
		var a: float=i*2.399;var d:=Vector2.from_angle(a);var at: Vector2=p+d*r*(.2+expand*.95)
		flare(c,at,a,22*(1-t)+3,color,fade*.7)
		star(c,at,8*(1-t)+2,Color("fff3da"),fade,a)
static func crescent(c: CanvasItem,p: Vector2,angle: float,scale: float=1,alpha: float=1) -> void:
	var dir:=Vector2.from_angle(angle)
	for i in range(3,0,-1):
		var tail: Vector2=p-dir*i*19*scale
		ribbon(c,tail,(60-i*3)*scale,angle-1.6,angle+1.6,(28-i*4)*scale,Color("ee965b"),alpha*(.22-i*.045))
	glow(c,p+dir*32*scale,75*scale,Color("ffab57"),alpha*.3)
	ribbon(c,p,64*scale,angle-1.62,angle+1.62,43*scale,Color("ffb56d"),alpha*.95)
	ribbon(c,p+dir*3*scale,62*scale,angle-1.52,angle+1.52,24*scale,Color("fff0c7"),alpha)
	ribbon(c,p+dir*5*scale,60*scale,angle-1.4,angle+1.4,8*scale,Color("ffffff"),alpha)
	for side in [-1,1]:flare(c,p+Vector2.from_angle(angle+side*1.3)*54*scale,angle+side*.65,27*scale,Color("ffe4b0"),alpha*.65)
## 잔혹한 바람: a frozen crescent of wind with frost trailing behind and ice shards on its rim.
static func frost_crescent(c: CanvasItem,p: Vector2,angle: float,scale: float=1,time: float=0) -> void:
	var dir:=Vector2.from_angle(angle)
	for i in range(4,0,-1):
		var tail: Vector2=p-dir*i*24*scale
		ribbon(c,tail,(84-i*4)*scale,angle-1.55,angle+1.55,(30-i*5)*scale,Color("7fc8ff"),.26-i*.05)
	glow(c,p+dir*40*scale,100*scale,Color("8fd8ff"),.35)
	ribbon(c,p,86*scale,angle-1.6,angle+1.6,50*scale,Color("5fb0ff"),.9)
	ribbon(c,p+dir*4*scale,84*scale,angle-1.5,angle+1.5,28*scale,Color("cfefff"),1)
	ribbon(c,p+dir*7*scale,82*scale,angle-1.35,angle+1.35,9*scale,Color("ffffff"),1)
	for k in range(7):
		var a: float=angle-1.3+k*2.6/6;var at: Vector2=p+Vector2.from_angle(a)*90*scale
		flare(c,at,a,(16+8*sin(time*12+k))*scale,Color("e8f8ff"),.8)
static func field(c: CanvasItem,z: Dictionary,time: float,color: Color) -> void:
	var p: Vector2=CharacterPersistence.vector(z.point);var r: float=z.radius;var kind: String=z.kind
	var fade: float=clampf(float(z.life)*3,0,1)
	# Boundary always denotes the actual gameplay radius; decoration stays inside it.
	c.draw_circle(p,r,Color(color,.035*fade));c.draw_arc(p,r,0,TAU,64,Color(color,.45*fade),1.4,VfxArt.aa)
	if kind=="blackhole":
		glow(c,p,r,Color("6f36cb"),.4*fade)
		for arm in range(5):
			var points:=PackedVector2Array();var colors:=PackedColorArray()
			for j in range(32):
				var t: float=float(j)/31;var a: float=arm*TAU/5+time*.8+t*4.5
				points.append(p+Vector2.from_angle(a)*r*(.92-t*.68));colors.append(Color("d0a9ff",sin(t*PI)*.5*fade))
			c.draw_polyline_colors(points,colors,1.2,true)
		for i in range(24):
			var t: float=fposmod(time*.35+i*.117,1);var a: float=i*2.399+time+t*2;var at: Vector2=p+Vector2.from_angle(a)*r*(.9-t*.64)
			star(c,at,2+3*t,Color("ceb2ff"),sin(t*PI)*.8*fade,a)
		c.draw_circle(p,r*.22,Color("080913",fade))
		ellipse(c,p,r*.29,.44,Color("f1cfff",fade*.85),2);ellipse(c,p,r*.34,.42,Color("a57cff",fade*.6),3)
		sigil(c,p,r*.9,time,Color("b89bfa"),.35*fade)
	elif kind=="nebula":
		# 성운 소용돌이: violet dust spiralling in, a few stars drawn toward a soft bright core.
		glow(c,p,r,color,.22*fade);glow(c,p,r*.35,Color("efe6ff"),.3*fade)
		for i in range(5):
			var a: float=time*2.4+i*TAU/5
			c.draw_arc(p,r*(.3+.13*(i%3)),a,a+1.6,18,Color(Color("cbb8ff"),.5*fade),2,VfxArt.aa)
		for i in range(10):
			var t: float=fposmod(time*.7+i*.1,1.0);var a: float=i*2.39+time*2+t*2.2
			star(c,p+Vector2.from_angle(a)*r*(.92-t*.7),1.5+2.5*t,Color("e6dcff"),sin(t*PI)*.8*fade,a)
	elif kind=="griffinStorm":
		# Wind spiralling inside the storm, quick pale streaks and a soft cyan haze.
		glow(c,p,r,color,.2*fade)
		for i in range(6):
			var a: float=-time*3.2+i*TAU/6
			c.draw_arc(p,r*(.35+.1*(i%3)),a,a+1.9,18,Color(Color("e8fff6"),.55*fade),2.5,VfxArt.aa)
		for i in range(10):
			var t: float=fposmod(time*1.4+i*.1,1.0);var a: float=i*2.39-time*4
			var at: Vector2=p+Vector2.from_angle(a)*r*(.95-t*.6)
			c.draw_line(at,at+Vector2.from_angle(a+PI*.5)*14,Color(Color("c8f7e6"),sin(t*PI)*.8*fade),2,true)
	elif kind in ["healing","holy"]:
		glow(c,p,r,color,.18*fade);sigil(c,p,r*.85,time,color,.55*fade)
		for i in range(6):ribbon(c,p,r*.59,time*.12+i*TAU/6,time*.12+i*TAU/6+.72,10,color,.2*fade)
		for i in range(16):
			var t: float=fposmod(time*.27+i*.137,1);var at: Vector2=p+Vector2(sin(i*12.8)*r*.75,(1-t)*r*1.4-r*.7)
			star(c,at,5+2*sin(t*PI),Color("c8ffe5") if kind=="healing" else Color("fff0be"),sin(t*PI)*.75*fade)
	elif kind=="tankFire":
		glow(c,p,r,Color("ef6b27"),.25*fade)
		for i in range(22):
			var t: float=fposmod(time*.9+i*.163,1);var base: Vector2=p+Vector2.from_angle(i*2.399)*r*sqrt(VisualParticles.noise(i+1))*.8
			var at: Vector2=base+Vector2(sin(time*3+i)*8,-t*42);var alpha: float=sin(t*PI)*fade
			quad(c,SMOKE,at,Vector2(15*(1-t)+5,30*(1-t)+7),sin(i)*.3,Color("ff6b25",alpha*.6))
			flare(c,at,-PI/2,15*(1-t)+7,Color("ffdc82"),alpha*.85)
			star(c,at+Vector2(sin(i)*9,-12-t*25),3,Color("ffd593"),alpha*.8)
	elif kind in ["galaxy","cosmic"]:
		glow(c,p,r,Color("5f61c8"),.25*fade)
		for arm in range(4):
			var points:=PackedVector2Array()
			for j in range(24):
				var t: float=float(j)/23;var a: float=arm*TAU/4+time*.12+t*3
				points.append(p+Vector2.from_angle(a)*r*(.15+t*.75))
			c.draw_polyline(points,Color("a598ed",.12*fade),1.2,VfxArt.aa)
		for i in range(28):
			var a: float=i*2.399+time*.15;var at: Vector2=p+Vector2.from_angle(a)*r*sqrt(float(i)/29)*.94
			star(c,at,4+VisualParticles.noise(i)*5,Color("d5d8ff"),(.3+.4*sin(time+i))*fade,i)
	elif kind=="discharge":
		glow(c,p,r,Color("7bbfff"),.35*fade)
		for i in range(8):
			var at: Vector2=p+Vector2.from_angle(i*TAU/8+time)*r
			star(c,at,15,Color("deffff"),fade)
