class_name UpgradeSummary
extends Control
## Read-only view of the selected unit's level, EXP and per-level growth; never applies growth.
var member_name: String=""
## Its 역할 sets the growth chips (UnitRole).
var type_id: int=0
var level: int=0
var hp: float=0
var max_hp: float=1
var exp_progress: int=0
var exp_needed: int=1
var total_exp: int=0
## Item slots the next level adds (shown as its own chip on the right).
var slot_gain: int=0
## The level that gives the next item slot (0: no more from levels).
var next_slot_level: int=0
## Compact (inside a room's tab): name, HP and EXP only, without the per-level growth chips.
var compact: bool=false
func _ready() -> void:
	custom_minimum_size.y=64 if compact else 120;mouse_filter=Control.MOUSE_FILTER_IGNORE
func _draw() -> void:
	var font: Font=get_theme_default_font();var bold: Font=ArenaUI.heading_font()
	# Compact rows sit closer: name, HP and EXP in 64 px.
	var y0: float=-4 if compact else 0.0;var step: float=19 if compact else 0.0
	# 라인배경 behind the name and level.
	ArenaUI.line_band(self,Rect2(-6,y0+4,size.x*.8,25))
	draw_string(bold,Vector2(0,23+y0),member_name,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("eef1fa"))
	var name_width: float=bold.get_string_size(member_name,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	draw_string(font,Vector2(name_width+10,23+y0),"Lv.%d"%level,HORIZONTAL_ALIGNMENT_LEFT,-1,12,ArenaUI.MUTED)
	var hp_y: float=47-(9 if compact else 0)
	ArenaIcon.draw(self,Vector2(10,hp_y),"heart",17,Color.WHITE)
	var bar_width: float=minf(180,size.x*.44);var at:=Vector2(30,hp_y-3)
	ArenaUI.bar(self,Rect2(at,Vector2(bar_width,6)),clampf(hp/maxf(1,max_hp),0,1),ArenaUI.HP)
	draw_string(font,Vector2(bar_width+45,hp_y+4),ArenaUI.hp(hp,max_hp),HORIZONTAL_ALIGNMENT_LEFT,-1,12,ArenaUI.MUTED)
	# Experience toward the next level, and the total since Lv.0.
	var exp_y: float=hp_y+step if compact else 73.0
	draw_string(bold,Vector2(0,exp_y),"EXP",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("c49dff"))
	at=Vector2(30,exp_y-7)
	ArenaUI.bar(self,Rect2(at,Vector2(bar_width,6)),clampf(float(exp_progress)/maxf(1,exp_needed),0,1),Color("c49dff"))
	draw_string(font,Vector2(bar_width+45,exp_y),"%d / %d · 누적 %d"%[exp_progress,exp_needed,total_exp],HORIZONTAL_ALIGNMENT_LEFT,-1,12,ArenaUI.MUTED)
	if compact:return
	# The role's own stats first, then defense and move speed to fill the four chips.
	var labels: Array=[];var values: Array=[]
	var stats: Array=UnitRole.ROLES[UnitRole.of(type_id)][3].keys()
	for extra in [&"defense",&"hp"]:
		if stats.size()<3 and not extra in stats:stats.append(extra)
	for stat in stats:
		var g: float=UnitRole.growth(type_id,stat)
		labels.append(UnitRole.STAT_NAMES[stat].replace(" 피해","").replace("주는 ","").replace("방어력 관통","관통"))
		values.append("+%s%%"%String.num(g*100,1) if stat in [&"attack",&"heal_out",&"pierce",&"atk_speed"] else "+%s"%String.num(g,1))
	labels.append("이동");values.append("+%d"%UnitCombatStats.LEVEL_SPEED)
	# Four stat chips, then the item-slot chip on the right.
	var gap: float=6;var slot_cell: float=minf(76,(size.x-gap*4)/5);var cell: float=(size.x-gap*4-slot_cell)/4
	var slot_rect:=Rect2(size.x-slot_cell,86,slot_cell,32);var gained: bool=slot_gain>0
	draw_style_box(_chip(Color("1a2440") if gained else Color("161b28")),slot_rect)
	draw_string(font,slot_rect.position+Vector2(7,13),"장비칸",HORIZONTAL_ALIGNMENT_LEFT,slot_cell-12,10,ArenaUI.MUTED)
	# The next level's slot, else the level that gives the next one ("Lv.10 +1").
	var slot_text: String="+%d"%slot_gain if gained else ("Lv.%d"%next_slot_level if next_slot_level>0 else "최대")
	draw_string(bold,slot_rect.position+Vector2(7,28),slot_text,HORIZONTAL_ALIGNMENT_LEFT,slot_cell-12,11,Color("8fc4ff") if gained else ArenaUI.MUTED)
	for i in range(4):
		# One slim chip per stat: name on the left, growth per level on the right.
		var rect:=Rect2(i*(cell+gap),86,cell,32)
		draw_style_box(_chip(Color("15251b")),rect)
		draw_string(font,rect.position+Vector2(7,13),labels[i],HORIZONTAL_ALIGNMENT_LEFT,cell-12,10,ArenaUI.MUTED)
		draw_string(bold,rect.position+Vector2(7,28),values[i],HORIZONTAL_ALIGNMENT_LEFT,cell-12,11,Color("9fdaa2"))
## A growth chip: the common card surface (dark outline) in a tint, as the unit sheet's stat chips.
var chips: Dictionary={}
func _chip(fill: Color) -> StyleBox:
	if not chips.has(fill):
		var flat: StyleBoxFlat=ArenaUI.card_style(ArenaUI.CARD_LINE,fill);flat.set_corner_radius_all(8);chips[fill]=ArenaUI.frame(flat,.7)
	return chips[fill]
