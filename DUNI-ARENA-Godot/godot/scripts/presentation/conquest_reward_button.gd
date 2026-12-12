class_name ConquestRewardButton
extends Button
var fraction: float=0
func _ready() -> void:
	ArenaUI.secondary(self);add_theme_font_size_override("font_size",11)
func _draw() -> void:
	if fraction<=0:return
	# Clockwise progress from the top centre, along the button's own rounded outline.
	var rect:=Rect2(Vector2(1,1),size-Vector2(2,2+ArenaUI.LIP+1));var r: float=minf(ArenaUI.RADIUS_BUTTON-1,minf(rect.size.x,rect.size.y)*.5)
	var w: float=rect.size.x-2*r;var start: float=w*.5/(2*w+2*(rect.size.y-2*r)+2*PI*r)
	var points:=PackedVector2Array();var steps: int=maxi(2,ceili(96*clampf(fraction,0,1)))
	for i in range(steps+1):points.append(Motion.perimeter_point(rect,r,start+clampf(fraction,0,1)*i/steps))
	draw_polyline(points,Color("86e3a4"),2,true)
