class_name BattleResultBanner
extends Control
## The result window's top: the outcome emblem (a ring with its icon, a short burst when it
## appears) over a ribbon in the outcome colour carrying the title (`heading`'s text).
var kind: String="victory"
var age: float=0
## The label whose text the ribbon shows (the label itself stays hidden).
var heading: Label
func _ready() -> void:
	custom_minimum_size.y=122;mouse_filter=Control.MOUSE_FILTER_IGNORE;resized.connect(queue_redraw)
func reveal(value: String) -> void:kind=value;age=0;queue_redraw()
func _process(dt: float) -> void:age+=dt;queue_redraw()
func _draw() -> void:
	var c:=Color("f3d48e") if kind=="victory" else Color("e3ba8a") if kind=="retreat" else Color("dc8d7c")
	var at:=Vector2(size.x*.5,36);var radius: float=26+4*exp(-age*5)
	draw_circle(at,radius+2,Color("0f1626"));draw_arc(at,radius+2,-PI,PI,48,c,2.5,true)
	ArenaIcon.draw(self,at,"crown" if kind=="victory" else "give_up" if kind=="retreat" else "skull",40,Color.WHITE)
	if age<1.3:
		for i in range(12):
			var direction: Vector2=Vector2.from_angle(i*TAU/12);var p: Vector2=at+direction*(30+age*(25+i%3*10))
			draw_line(p,p-direction*4,Color(c,(1-age/1.3)*.8),2,true)
	if heading==null or heading.text.is_empty():return
	# The ribbon: a band with folded tails tucked behind both ends.
	var w: float=minf(size.x-48,250);var y: float=76;var h: float=38;var x: float=(size.x-w)*.5
	var band: Color=c.darkened(.45);var fold: Color=c.darkened(.68)
	for side in [-1,1]:
		var edge: float=x if side<0 else x+w
		draw_colored_polygon(PackedVector2Array([Vector2(edge-side*10,y+8),Vector2(edge+side*20,y+8),Vector2(edge+side*12,y+8+h*.5),Vector2(edge+side*20,y+8+h),Vector2(edge-side*10,y+8+h)]),fold)
	draw_rect(Rect2(x,y,w,h),band);draw_rect(Rect2(x,y,w,2),Color(c,.8));draw_rect(Rect2(x,y+h-2,w,2),Color(c,.5))
	var font: Font=ArenaUI.heading_font();var text: String=heading.text
	draw_string(font,Vector2(x,y+h*.5+9+1),text,HORIZONTAL_ALIGNMENT_CENTER,w,24,Color(0,0,0,.5))
	draw_string(font,Vector2(x,y+h*.5+9),text,HORIZONTAL_ALIGNMENT_CENTER,w,24,Color("fff8ea"))
