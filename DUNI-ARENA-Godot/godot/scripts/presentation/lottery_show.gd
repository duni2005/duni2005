class_name LotteryShow
extends Control
## 온천 즉석 복권. The screen dims and the ticket rises; its six number cells and the 1st-prize slot
## are covered with foil that the player rubs off with a finger, flakes flying. Past REVEAL_AT of
## the foil the rest peels away by itself, then the result plays: a win lights the matching cell and
## the prize slot under rays and confetti. A tap after that closes it; `finished` fires once.
## The ticket is decided before it opens (`outcome` from TowerContentService.lottery()).
signal finished
const TICKET := preload("res://assets/ui/events/lottery_ticket.png")
## Ticket art size the rects below are measured in.
const ART := Vector2(1774,887)
const CELLS: Array[Rect2] = [Rect2(430,456,314,151),Rect2(768,456,318,151),Rect2(1109,456,318,151),Rect2(430,626,314,154),Rect2(768,626,318,154),Rect2(1109,626,318,154)]
const SLOT := Rect2(1487,430,168,360)
const TITLE_AT := Vector2(890,345)
## Share of the foil that, once rubbed off, peels the rest.
const REVEAL_AT: float = .75
const INTRO: float = .8
const PEEL: float = .5
const NAMES = {&"gold4000":"4,000 골드",&"tokens17":"토큰 17",&"legendary3":"전설 아이템 3개",&"ancient":"고대 아이템",&"gold300":"300 골드",&"miss":"꽝",&"gold150":"150 골드",&"tokens2":"토큰 2",&"common":"일반 아이템"}
const SLOT_LINES = {&"gold4000":["4,000","골드"],&"tokens17":["토큰","17"],&"legendary3":["전설","아이템","3개"],&"ancient":["고대","아이템"]}
const INK := Color("3b2c6e")
const GOLD := Color("ffd54a")

var outcome: Dictionary = {}
## Reward line under the ticket (item names when the screen knows them).
var detail: String = ""
var age: float = 0
var peeled_at: float = -1
var closing_at: float = -1
## Foil per covered area: {"rect","w","h","data","img","tex","solid","cleared"}.
var foils: Array[Dictionary] = []
var flakes: Array[Dictionary] = []
var confetti: Array[Dictionary] = []
var last_point = null
var scratched: bool = false
var _done: bool = false

static func open(tree: SceneTree,result: Dictionary,line: String="") -> LotteryShow:
	var layer:=CanvasLayer.new();layer.layer=90;tree.root.add_child(layer)
	var show:=LotteryShow.new();show.outcome=result;show.detail=line;show.set_anchors_preset(Control.PRESET_FULL_RECT);layer.add_child(show)
	show.finished.connect(layer.queue_free)
	return show

static func reward_name(reward) -> String:return NAMES.get(StringName(reward),"")

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	for r in CELLS+[SLOT]:foils.append(_foil(r,r==SLOT))

## Share of all the foil rubbed off so far.
func progress() -> float:
	var solid: int=0;var cleared: int=0
	for f in foils:solid+=f.solid;cleared+=f.cleared
	return float(cleared)/maxf(1,solid)

func won() -> bool:return bool(outcome.get("won",false))

## The ticket on screen: wide on a phone, capped on a big screen.
func ticket_rect() -> Rect2:
	var w: float=minf(minf(size.x*.97,size.y*.62*2),1100);var h: float=w*ART.y/ART.x
	return Rect2(Vector2((size.x-w)*.5,size.y*.44-h*.5),Vector2(w,h))

func _process(dt: float) -> void:
	age+=dt
	if peeled_at<0 and progress()>=REVEAL_AT:_peel()
	for list in [flakes,confetti]:
		for p in list:
			p.life-=dt;p.v+=Vector2(0,p.get("g",900))*dt;p.v*=1-p.get("drag",1.5)*dt;p.p+=p.v*dt;p.rot+=p.spin*dt
		list.assign(list.filter(func(p):return p.life>0))
	for f in foils:
		if f.get("dirty",false):f.dirty=false;f.img.set_data(f.w,f.h,false,Image.FORMAT_RGBA8,f.data);f.tex.update(f.img)
	if closing_at>=0 and age-closing_at>=.3 and not _done:_done=true;finished.emit()
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	accept_event()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if not event.pressed:last_point=null;return
		if age<INTRO:age=INTRO;return
		if peeled_at>=0:
			if age-peeled_at>=1.2 and closing_at<0:closing_at=age
			return
		last_point=event.position;scratch(event.position,event.position)
	elif event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT and age>=INTRO and peeled_at<0:
		var from: Vector2=last_point if last_point!=null else event.position
		scratch(from,event.position);last_point=event.position

## Rubs the foil along a stroke in screen points.
func scratch(from: Vector2,to: Vector2) -> void:
	var tr: Rect2=ticket_rect();var k: float=tr.size.x/ART.x;var radius: float=clampf(tr.size.y*.05,13,28)
	var steps: int=maxi(1,ceili(from.distance_to(to)/(radius*.35)))
	for i in range(steps+1):
		var at: Vector2=from.lerp(to,float(i)/steps);var local: Vector2=(at-tr.position)/k
		for f in foils:
			var r: Rect2=f.rect
			if not r.grow(radius/k).has_point(local):continue
			var per: float=f.w/r.size.x
			if _rub(f,(local-r.position)*per,radius/k*per)>0:
				scratched=true
				if flakes.size()<220 and randf()<.6:_flake(at,(to-from).normalized())

## Takes foil off around a point (foil pixels); returns how many pixels it thinned.
func _rub(f: Dictionary,at: Vector2,radius: float) -> int:
	var data: PackedByteArray=f.data;var w: int=f.w;var touched: int=0
	var x0: int=maxi(0,floori(at.x-radius));var x1: int=mini(w-1,ceili(at.x+radius));var y0: int=maxi(0,floori(at.y-radius));var y1: int=mini(f.h-1,ceili(at.y+radius))
	for y in range(y0,y1+1):
		for x in range(x0,x1+1):
			var i: int=(y*w+x)*4+3;var a: int=data[i]
			if a==0:continue
			var d: float=Vector2(x+.5,y+.5).distance_to(at)
			if d>=radius:continue
			# A grainy edge: each pass wears the foil down, unevenly, like an eraser.
			var grain: float=float(absi(hash(Vector2i(x,y)))%1000)/1000.0
			var keep: float=clampf((d-radius*(.35+.4*grain))/(radius*.3),0,1)*.6+.4*clampf(d/radius,0,1)
			var b: int=int(a*keep)
			if b<a:
				if a>=90 and b<90:f.cleared+=1
				data[i]=b;touched+=1
	if touched>0:f.data=data;f.dirty=true
	return touched

## Rubs every foil fully (tests and quick play).
func scratch_all() -> void:
	var tr: Rect2=ticket_rect();var k: float=tr.size.x/ART.x
	for r in CELLS+[SLOT]:
		var y: float=r.position.y+10
		while y<r.end.y:
			scratch(tr.position+Vector2(r.position.x,y)*k,tr.position+Vector2(r.end.x,y)*k);y+=14

func _peel() -> void:
	peeled_at=age;last_point=null
	var tr: Rect2=ticket_rect();var k: float=tr.size.x/ART.x
	for f in foils:
		for i in range(8):_flake(tr.position+(f.rect.position+Vector2(randf(),randf())*f.rect.size)*k,Vector2.from_angle(randf()*TAU),2.2)
	if won():
		for i in range(110):
			confetti.append({"p":Vector2(randf()*size.x,-20-randf()*size.y*.4),"v":Vector2(randf_range(-60,60),randf_range(60,220)),"rot":randf()*TAU,"spin":randf_range(-9,9),"life":randf_range(2.4,4),"g":160,"drag":.4,"size":randf_range(5,9),"col":[GOLD,Color("ff6b8a"),Color("6fd5ff"),Color("b884ff"),Color("fff3c4")][i%5]})

func _flake(at: Vector2,dir: Vector2,boost: float=1) -> void:
	var silver: float=randf_range(.7,.95)
	flakes.append({"p":at,"v":(dir*randf_range(40,140)+Vector2(randf_range(-80,80),randf_range(-140,-30)))*boost,"rot":randf()*TAU,"spin":randf_range(-14,14),"life":randf_range(.45,.8),"g":900,"drag":1.5,"size":randf_range(2,4.5),"col":Color(silver,silver,silver*1.05)})

## Foil for one area: brushed silver (gold on the prize slot), a diamond lattice, speckles,
## rounded corners and a bevel. One foil pixel is about two screen points on a phone.
func _foil(r: Rect2,gold: bool) -> Dictionary:
	var per: float=.22;var w: int=maxi(8,int(r.size.x*per));var h: int=maxi(8,int(r.size.y*per));var corner: float=24*per
	var data:=PackedByteArray();data.resize(w*h*4);var solid: int=0
	for y in range(h):
		for x in range(w):
			var u: float=float(x)/w;var v: float=float(y)/h
			var c: float=.74+.16*sin((u*1.3+v*.8)*PI*1.4)+.035*sin((x+y*.4)*1.7)
			var a1: float=fposmod((x+y)/7.0,1.0);var b1: float=fposmod((x-y)/7.0,1.0)
			if a1<.12 or b1<.12:c+=.07
			c+=(float(absi(hash(Vector2i(x*3,y*7)))%100)/100.0-.5)*.06
			# Rounded corners and a darker rim.
			var q: Vector2=Vector2(maxf(absf(x+.5-w*.5)-(w*.5-corner),0),maxf(absf(y+.5-h*.5)-(h*.5-corner),0))
			var edge: float=corner-q.length();var alpha: float=clampf(edge,0,1)
			if minf(minf(x,w-1-x),minf(y,h-1-y))<1.5 or edge<1.5:c-=.16
			var col: Color=Color(c+.08,c*.8,c*.36) if gold else Color(c*.97,c*.98,c*1.04)
			var i: int=(y*w+x)*4
			data[i]=int(clampf(col.r,0,1)*255);data[i+1]=int(clampf(col.g,0,1)*255);data[i+2]=int(clampf(col.b,0,1)*255);data[i+3]=int(alpha*255)
			if alpha*255>=90:solid+=1
	var img:=Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,data)
	return {"rect":r,"w":w,"h":h,"data":data,"img":img,"tex":ImageTexture.create_from_image(img),"solid":solid,"cleared":0}

func _draw() -> void:
	var tr: Rect2=ticket_rect();var k: float=tr.size.x/ART.x
	var close: float=clampf((age-closing_at)/.3,0,1) if closing_at>=0 else 0.0
	var dim: float=clampf(age/.35,0,1)*(1-close)
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,.76*dim))
	var e: float=clampf(age/INTRO,0,1);var rise: float=1+2.7*pow(e-1,3)+1.7*pow(e-1,2)
	var pv: float=-1.0
	if peeled_at>=0:pv=age-peeled_at
	# Rays and a warm glow behind the ticket on a win.
	if pv>.5 and won():
		var c: Vector2=tr.get_center();var g: float=clampf((pv-.5)/.4,0,1)*(1-close)
		for i in range(14):
			var a: float=age*.35+i*TAU/14
			draw_primitive(PackedVector2Array([c,c+Vector2.from_angle(a-.07)*size.length(),c+Vector2.from_angle(a+.07)*size.length()]),PackedColorArray([Color(GOLD,.22*g),Color(GOLD,0),Color(GOLD,0)]),PackedVector2Array())
		for i in range(4):draw_circle(c,tr.size.y*(.5+i*.25),Color(1,.85,.4,.06*g))
	var center: Vector2=tr.get_center()+Vector2(0,(1-rise)*size.y*.7)
	var scale_now: float=(.7+.3*rise)*(1-.06*close)
	draw_set_transform(center,(1-rise)*-.16,Vector2.ONE*scale_now)
	var local: Rect2=Rect2(-tr.size*.5,tr.size)
	var m: float=(1-close)*clampf(age/.25,0,1)
	draw_rect(Rect2(local.position+Vector2(6,10),local.size).grow(-local.size.y*.06),Color(0,0,0,.35*m))
	draw_texture_rect(TICKET,local,false,Color(1,1,1,m))
	var font: Font=ArenaUI.heading_font();var at: Vector2=local.position
	_text(font,at+TITLE_AT*k,"온천 즉석 복권",maxi(10,int(64*k)),Color("ffe9a8",m),Color("2a1a52",m))
	# What lies under the foil.
	var cells: Array=outcome.get("cells",[]);var number: int=int(outcome.get("number",0))
	for i in range(CELLS.size()):
		var r: Rect2=Rect2(at+CELLS[i].position*k,CELLS[i].size*k);var hit: bool=i<cells.size() and int(cells[i])==number
		var lit: float=clampf((pv-.5)/.3,0,1) if hit and won() else 0.0
		# A plain backing keeps the art's star mark from showing through the number.
		var back:=StyleBoxFlat.new();back.bg_color=Color("d2cdeb",m);back.set_corner_radius_all(int(26*k));draw_style_box(back,r.grow(-4*k))
		if lit>0:
			var pulse: float=.5+.5*sin(age*7)
			draw_rect(r.grow(3*k+pulse*6*k),Color(GOLD,.35*lit*m),false,maxf(2,8*k))
			draw_rect(r,Color(1,.9,.45,.55*lit*m))
		var dim_cell: float=.45 if pv>.5 and won() and not hit else 1.0
		_text(font,r.get_center()+Vector2(0,r.size.y*.04),str(int(cells[i])) if i<cells.size() else "",maxi(10,int(r.size.y*.6)),Color(INK,m*dim_cell),Color(1,1,1,.0))
	var s: Rect2=Rect2(at+SLOT.position*k,SLOT.size*k)
	if pv>.5 and won():draw_rect(s.grow(2*k+(.5+.5*sin(age*7))*6*k),Color(GOLD,.45*m),false,maxf(2,8*k))
	var small: int=maxi(10,int(s.size.x*.22));var line_y: float=s.position.y+s.size.y*.12
	_text(font,Vector2(s.get_center().x,line_y),"1등",small,Color("c0392b",m),Color(1,1,1,0))
	var ball: Vector2=Vector2(s.get_center().x,s.position.y+s.size.y*.33);var rad: float=s.size.x*.36
	draw_circle(ball,rad,Color("f2b53a",m));draw_circle(ball,rad*.84,Color("ffd86a",m))
	_text(font,ball+Vector2(0,rad*.08),str(number),maxi(9,int(rad*1.05)),Color(INK,m),Color(1,1,1,0))
	var lines: Array=SLOT_LINES.get(StringName(outcome.get("first",&"")),[]);var ly: float=s.position.y+s.size.y*.62
	for line in lines:
		_text(font,Vector2(s.get_center().x,ly),line,small,Color(INK,m),Color(1,1,1,0));ly+=small*1.15
	# The foil, fading away once it peels.
	var foil_alpha: float=m*(1-clampf(pv/PEEL,0,1) if pv>=0 else 1.0)
	if foil_alpha>0:
		for f in foils:draw_texture_rect(f.tex,Rect2(at+f.rect.position*k,f.rect.size*k),false,Color(1,1,1,foil_alpha))
	# A shine runs over the ticket as it lands, and over the foil as it peels.
	for sweep in [[age-INTRO,.7,.28],[pv,PEEL,.45]]:
		var t: float=float(sweep[0])/float(sweep[1])
		if t<0 or t>1:continue
		var x: float=local.position.x-local.size.y+t*(local.size.x+local.size.y*2);var band: float=local.size.y*.35
		var poly:=PackedVector2Array([Vector2(x,local.position.y),Vector2(x+band,local.position.y),Vector2(x+band-local.size.y*.6,local.end.y),Vector2(x-local.size.y*.6,local.end.y)])
		for piece in Geometry2D.intersect_polygons(poly,PackedVector2Array([local.position+Vector2(local.size.x*.03,local.size.y*.05),Vector2(local.end.x-local.size.x*.03,local.position.y+local.size.y*.05),local.end-local.size*Vector2(.03,.05),Vector2(local.position.x+local.size.x*.03,local.end.y-local.size.y*.05)])):
			draw_colored_polygon(piece,Color(1,1,1,float(sweep[2])*sin(t*PI)*m))
	draw_set_transform(Vector2.ZERO)
	# A finger shows how to scratch until the player starts.
	if age>INTRO+.4 and not scratched and peeled_at<0:
		var c0: Rect2=Rect2(tr.position+CELLS[0].position*k,CELLS[0].size*k);var swing: float=.5+.5*sin(age*4)
		var p: Vector2=c0.position+Vector2(c0.size.x*(.2+.6*swing),c0.size.y*(.35+.3*swing))
		draw_circle(p,12,Color(1,1,1,.25));draw_circle(p,7,Color(1,1,1,.8))
	for p in flakes:_quad(p.p,p.size,p.rot,Color(p.col,clampf(p.life/.3,0,1)))
	# The verdict under the ticket.
	var below: Vector2=Vector2(size.x*.5,tr.end.y+maxf(26,tr.size.y*.13))
	if peeled_at<0:
		if age>INTRO:_text(ArenaUI.heading_font(),below,"손가락으로 문질러 긁어보세요",15,Color(1,1,1,.85*(1-close)),Color(0,0,0,.6))
	elif pv>.6:
		var pop: float=clampf((pv-.6)/.25,0,1);var bounce: float=1+.35*sin(pop*PI)*(1-pop)
		if won():
			_text(font,Vector2(size.x*.5,tr.position.y-maxf(20,tr.size.y*.1)),"1등 당첨!",int(maxf(30,tr.size.y*.2)*bounce),Color(GOLD,pop*(1-close)),Color("5a2a00",pop*(1-close)))
		var line: String=detail if detail!="" else reward_name(outcome.get("reward",""))
		var miss: bool=StringName(outcome.get("reward",&""))==&"miss"
		var text: String="꽝! 다음 기회에" if miss else ("1등 · " if won() else "")+line+" 획득"
		var fs: int=int((22 if won() else 19)*bounce);var w: float=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x+40
		var pill: Rect2=Rect2(below-Vector2(w*.5,fs*.95),Vector2(w,fs*1.7))
		draw_style_box(ArenaUI.box(Color("1b1433",.92*pop*(1-close)),Color(GOLD if not miss else Color("8a8fa8"),pop*(1-close))),pill)
		_text(font,below+Vector2(0,fs*.05),text,fs,Color(GOLD if won() else Color("f4f6fa") if not miss else Color("aab4c8"),pop*(1-close)),Color(0,0,0,0))
		if pv>1.2 and closing_at<0:_text(ArenaUI.heading_font(),below+Vector2(0,fs*1.9),"화면을 탭하면 닫힙니다",13,Color(1,1,1,.45+.3*sin(age*4)),Color(0,0,0,.5))
	for p in confetti:_quad(p.p,p.size,p.rot,Color(p.col,clampf(p.life/.5,0,1)*(1-close)),.55)
	if pv>.5 and pv<1.0 and won():draw_rect(Rect2(Vector2.ZERO,size),Color(1,.95,.8,.45*(1-(pv-.5)/.5)))

func _quad(at: Vector2,s: float,rot: float,col: Color,ratio: float=1.0) -> void:
	var x: Vector2=Vector2.from_angle(rot)*s;var y: Vector2=x.orthogonal()*ratio
	draw_primitive(PackedVector2Array([at-x-y,at+x-y,at+x+y,at-x+y]),PackedColorArray([col]),PackedVector2Array())

## Centered text (around `at`, which is its middle), with a soft outline when `edge` shows.
func _text(font: Font,at: Vector2,text: String,font_size: int,color: Color,edge: Color) -> void:
	var w: float=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var base: Vector2=at+Vector2(-w*.5,font_size*.36)
	if edge.a>0:draw_string_outline(font,base,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,maxi(2,font_size/6),edge)
	draw_string(font,base,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)
