class_name ToonFx
extends RefCounted
## Toon battle effects: crisp brush strokes that taper to points, with a white-hot core and a soft
## halo, laid on the ground in perspective, plus sharp sparkles, speed lines and rising motes.
const SQUASH=.5

## Draws a toon effect; false when the kind is not one of these.
static func draw(c: CanvasItem,e: Dictionary,t: float) -> bool:
	match String(e.kind):
		"toon_doom":doom(c,e.point,e.radius,t,float(e.get("seed",0)))
		"toon_rise":rise(c,e.point,e.radius,t,e.color)
		"toon_circle":circle(c,e.point,e.radius,t,e.color,Color(e.get("glow",Color.WHITE)),bool(e.get("column",false)))
		"toon_storm":storm(c,e.point,e.radius,t)
		_:return false
	return true

## A brush stroke along pts: widest at head (0..1 of the length), pointed at both ends.
static func stroke(c: CanvasItem,pts: PackedVector2Array,width: float,color: Color,alpha: float=1,head: float=.5) -> void:
	if pts.size()<2 or alpha<=.01 or width<=.2:return
	_band(c,pts,width*2.6,Color(color,alpha*.3),head,true)
	_band(c,pts,width,Color(color,alpha),head,false)
	_band(c,pts,width*.4,Color(color.lerp(Color.WHITE,.85),alpha),head,false)
## A glowing line of even width (rings, sigil lines).
static func line(c: CanvasItem,pts: PackedVector2Array,width: float,color: Color,alpha: float=1) -> void:
	if pts.size()<2 or alpha<=.01:return
	_band(c,pts,width*4,Color(color,alpha*.35),-1,true)
	_band(c,pts,width,Color(color.lerp(Color.WHITE,.6),alpha),-1,false)
static func _band(c: CanvasItem,pts: PackedVector2Array,width: float,color: Color,head: float,soft: bool) -> void:
	var n: int=pts.size();var verts:=PackedVector2Array();var cols:=PackedColorArray();var idx:=PackedInt32Array()
	var edge:=Color(color,0.0 if soft else color.a)
	for i in n:
		var s: float=float(i)/(n-1)
		var d: Vector2=(pts[mini(i+1,n-1)]-pts[maxi(i-1,0)]).normalized().orthogonal()
		var w: float=width*.5
		if head>=0:w*=pow(clampf(s/head,0,1) if s<head else clampf((1-s)/maxf(.001,1-head),0,1),.6)
		verts.append_array(PackedVector2Array([pts[i]+d*w,pts[i],pts[i]-d*w]));cols.append_array(PackedColorArray([edge,color,edge]))
		if i>0:
			var b: int=i*3-3
			idx.append_array(PackedInt32Array([b,b+1,b+3,b+1,b+4,b+3,b+1,b+2,b+4,b+2,b+5,b+4]))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),idx,verts,cols)
## Points along a ground ellipse; lift raises the whole arc.
static func arc(p: Vector2,r: float,a0: float,a1: float,lift: float=0,steps: int=26,squash: float=SQUASH) -> PackedVector2Array:
	var pts:=PackedVector2Array()
	for i in range(steps+1):
		var a: float=lerpf(a0,a1,float(i)/steps);pts.append(p+Vector2(cos(a)*r,sin(a)*r*squash-lift))
	return pts
## A sharp four-point sparkle with a halo.
static func sparkle(c: CanvasItem,p: Vector2,size: float,color: Color,alpha: float=1,angle: float=0) -> void:
	if size<=.5 or alpha<=.01:return
	VfxArt.glow(c,p,size*1.6,color,.55*alpha)
	var pts:=PackedVector2Array()
	for k in range(8):pts.append(p+Vector2.from_angle(angle+k*PI/4)*(size if k%2==0 else size*.16))
	c.draw_colored_polygon(pts,Color(color.lerp(Color.WHITE,.8),alpha))
## Thin pointed lines bursting out of p, from r0 to r1.
static func speed_lines(c: CanvasItem,p: Vector2,r0: float,r1: float,count: int,seed: float,color: Color,alpha: float=1) -> void:
	if alpha<=.01 or r1<=r0:return
	for k in count:
		var a: float=(k+VisualParticles.noise(seed+k*2.3)*.8)*TAU/count;var d:=Vector2.from_angle(a);var o:=d.orthogonal()
		var len: float=(r1-r0)*(.45+.55*VisualParticles.noise(seed+k*4.1));var from: Vector2=p+Vector2(d.x,d.y*.7)*(r0+(r1-r0-len)*VisualParticles.noise(seed+k*6.7))
		var w: float=1.5+2.5*VisualParticles.noise(seed+k*8.9)
		c.draw_colored_polygon(PackedVector2Array([from+o*w,from-o*w,from+Vector2(d.x,d.y*.7)*len]),Color(color.lerp(Color.WHITE,.5 if k%3==0 else 0.0),alpha))

## 파멸의 군주 explosion: a white flash, dark violet brush strokes swirling out with magenta edges,
## a ground shockwave, speed lines and sparkles.
static func doom(c: CanvasItem,p: Vector2,r: float,t: float,seed: float) -> void:
	var out: float=1-pow(1-t,3);var fade: float=1-smoothstep(.55,1,t)
	VfxArt.glow(c,p,r*(.5+.8*out),Color("8d3ad0"),.5*fade)
	for k in range(4):
		var a: float=seed+k*TAU/4+out*1.8;var rr: float=r*(.3+.65*out)*(.6+.5*VisualParticles.noise(seed+k));var lift: float=r*.35*out*VisualParticles.noise(seed+k*5)
		stroke(c,arc(p,rr,a,a+1.1+.4*VisualParticles.noise(seed+k*3),lift),20*fade+2,Color("3a0f5c"),.95*fade,.25)
		stroke(c,arc(p,rr*1.05,a+.15,a+1.0,lift),7*fade+1,Color("ff4fb0"),fade,.3)
	for side in [0,1]:stroke(c,arc(p,r*(.3+.85*out),side*PI,side*PI+PI),12*(1-t)+1,Color("c9a3ff"),.9*(1-t),.5)
	speed_lines(c,p,r*(.15+.4*out),r*(.6+.9*out),20,seed,Color("d08cff"),1-smoothstep(.2,.6,t))
	VfxArt.glow(c,p,r*.55,Color.WHITE,maxf(0,1-t*4))
	for k in range(5):
		var a: float=seed*2+k*TAU/5;var at: Vector2=p+Vector2(cos(a),sin(a)*SQUASH)*r*(.5+.5*out)+Vector2(0,-r*.3*out)
		sparkle(c,at,14*sin(clampf(t*1.6-k*.05,0,1)*PI),Color("e2c8ff"),1,t*2)

## A swirl rising off the ground (summons): helix strokes with motes lifting away.
static func rise(c: CanvasItem,p: Vector2,r: float,t: float,color: Color) -> void:
	var fade: float=1-smoothstep(.6,1,t);var h: float=r*1.6*(1-pow(1-t,2))
	stroke(c,arc(p,r,t*6,t*6+PI*1.4),8*fade+1,color,fade,.6)
	for k in range(2):
		var pts:=PackedVector2Array()
		for i in range(31):
			var s: float=i/30.0;var a: float=k*PI+t*8+s*TAU*1.3
			pts.append(p+Vector2(cos(a)*r*(1-.45*s),sin(a)*r*(1-.45*s)*SQUASH-h*s))
		stroke(c,pts,7*fade+1,color,fade,.25)
	for k in range(8):
		var a: float=k*2.4;var up: float=fposmod(t*1.4+k*.13,1.0)
		c.draw_circle(p+Vector2(cos(a)*r*.8,sin(a)*r*.4-h*up*1.2),2.5*(1-up)+1,Color(color.lerp(Color.WHITE,.7),fade*(1-up)))

## 마나 가디언 magic circle on the ground: twin rings drawing themselves round, a projected
## hexagram, rune marks, sweeping arcs outside, light rising off it and a sparkle over the centre.
## column adds a beam of light streaks shooting up through it.
static func circle(c: CanvasItem,p: Vector2,r: float,t: float,tint: Color,glow: Color,column: bool) -> void:
	var draw_in: float=1-pow(1-clampf(t*3.5,0,1),2);var fade: float=1-smoothstep(.65,1,t)
	var flare: float=1+.6*exp(-pow((t-.3)/.1,2));var spin: float=t*2.2
	VfxArt.glow(c,p,r*1.3,tint,.35*fade*flare,SQUASH)
	line(c,arc(p,r,-PI*.5,-PI*.5+TAU*draw_in,48),2.6,tint,fade)
	line(c,arc(p,r*.84,PI*.5,PI*.5-TAU*draw_in,44),1.6,glow,fade)
	line(c,arc(p,r*.5,0,TAU*draw_in,32),1.4,tint,fade)
	var hex: float=clampf((t-.15)*5,0,1)*fade
	if hex>0:
		for tri in range(2):
			var pts:=PackedVector2Array()
			for k in range(4):
				var a: float=-spin*.6+tri*PI/3+k*TAU/3;pts.append(p+Vector2(cos(a),sin(a)*SQUASH)*r*.84)
			line(c,pts,1.3,glow,hex*.9)
	for k in range(12):
		var a: float=spin*.5+k*TAU/12;var at: Vector2=p+Vector2(cos(a),sin(a)*SQUASH)*r*.67
		var m: float=r*.055*hex
		if m<.5:continue
		var mark:=PackedVector2Array([at+Vector2(0,-m*1.4),at+Vector2(m,0),at+Vector2(0,m*1.4),at+Vector2(-m,0)])
		c.draw_colored_polygon(mark,Color(glow.lerp(Color.WHITE,.5),hex*(.6 if k%2 else 1.0)))
	for k in range(3):
		var a: float=spin*1.6+k*TAU/3
		stroke(c,arc(p,r*1.12,a,a+1.3,0,20),r*.07*fade*flare+1,glow,fade*draw_in,.7)
	for k in range(10):
		var a: float=k*TAU/10+k*.7;var up: float=fposmod(t*1.6+k*.11,1.0)
		var at: Vector2=p+Vector2(cos(a),sin(a)*SQUASH)*r*(.6+.35*VisualParticles.noise(k*3.3))-Vector2(0,r*.9*up)
		c.draw_circle(at,(2+r*.012)*(1-up)+.8,Color(glow.lerp(Color.WHITE,.6),fade*(1-up)*draw_in))
	if column:
		var beam: float=sin(clampf((t-.1)/.6,0,1)*PI)
		VfxArt.glow(c,p-Vector2(0,r*1.3),r*.7,glow,.45*beam,2.4)
		for k in range(7):
			var x: float=(VisualParticles.noise(k*5.1)-.5)*r*1.1;var len: float=r*(1.6+1.6*VisualParticles.noise(k*2.7))
			var y: float=-r*.2-fposmod(t*3+k*.3,1.0)*r*1.5
			stroke(c,PackedVector2Array([p+Vector2(x,y),p+Vector2(x,y-len*.5),p+Vector2(x,y-len)]),(3+r*.08*VisualParticles.noise(k*9.1))*beam,glow,beam,.25)
	sparkle(c,p-Vector2(0,r*(.5+.3*t)),r*.35*sin(clampf(t*1.4,0,1)*PI),glow,1,spin*.5)

## 잔혹한 바람: a tornado - ground rings spinning in, helix strokes funnelling up and out, wind
## streaks whipping round and snow caught in it.
static func storm(c: CanvasItem,p: Vector2,r: float,t: float) -> void:
	var fade: float=1-smoothstep(.7,1,t);var grow: float=1-pow(1-clampf(t*3,0,1),2);var spin: float=t*16
	var cyan:=Color("6fd0ff");var ice:=Color("cfefff")
	VfxArt.glow(c,p,r*1.2,Color("5fa8d8"),.35*fade,SQUASH)
	for k in range(3):
		var a: float=-spin*.7+k*TAU/3;var rr: float=r*(1.05-.35*t)*(1-.12*k)
		stroke(c,arc(p,rr,a,a+2.2),(14-3*k)*fade+1,cyan if k%2==0 else ice,fade,.25)
	var h: float=r*1.7*grow
	for k in range(4):
		var pts:=PackedVector2Array()
		for i in range(33):
			var s: float=i/32.0;var a: float=-spin+k*TAU/4+s*TAU*1.6;var rr: float=r*(.18+.62*s)*grow
			pts.append(p+Vector2(cos(a)*rr,sin(a)*rr*SQUASH-h*s))
		stroke(c,pts,(9+5*(k%2))*fade+1,ice if k%2 else cyan,.9*fade,.6)
	for k in range(8):
		var s: float=fposmod(k*.13+t*.8,1.0);var a: float=-spin*1.3+k*2.1;var rr: float=r*(.25+.7*s)*grow
		stroke(c,arc(p,rr,a,a+.9,h*s,8),4*fade+.5,Color.WHITE,.9*fade,.2)
	for k in range(16):
		var s: float=fposmod(k*.07+t*.6,1.0);var a: float=-spin*1.1+k*1.9;var rr: float=r*(.2+.75*s)*grow
		c.draw_circle(p+Vector2(cos(a)*rr,sin(a)*rr*SQUASH-h*s),2.2,Color(1,1,1,fade*(1-s*.5)))
