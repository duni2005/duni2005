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
	custom_minimum_size.y=64 if compact else 128;mouse_filter=Control.MOUSE_FILTER_IGNORE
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
	ArenaIcon.draw(self,Vector2(10,hp_y),"stat/hp",18,Color.WHITE)
	var bar_width: float=minf(180,size.x*.44);var at:=Vector2(30,hp_y-3)
	ArenaUI.bar(self,Rect2(at,Vector2(bar_width,6)),clampf(hp/maxf(1,max_hp),0,1),ArenaUI.HP)
	draw_string(font,Vector2(bar_width+45,hp_y+4),ArenaUI.hp(hp,max_hp),HORIZONTAL_ALIGNMENT_LEFT,-1,12,ArenaUI.MUTED)
	# Experience toward the next level, and the total since Lv.0.
	var exp_y: float=hp_y+step if compact else 73.0
	ArenaIcon.draw(self,Vector2(10,exp_y-4),"exp",20,Color.WHITE)
	at=Vector2(30,exp_y-7)
	ArenaUI.bar(self,Rect2(at,Vector2(bar_width,6)),clampf(float(exp_progress)/maxf(1,exp_needed),0,1),Color("c49dff"))
	draw_string(font,Vector2(bar_width+45,exp_y),"%d / %d · 누적 %d"%[exp_progress,exp_needed,total_exp],HORIZONTAL_ALIGNMENT_LEFT,-1,12,ArenaUI.MUTED)
	if compact:return
	# The role's own stats first, then defense and HP to fill three, then move speed.
	var labels: Array=[];var values: Array=[];var icons: Array=[]
	var stats: Array=UnitRole.ROLES[UnitRole.of(type_id)][3].keys()
	for extra in [&"defense",&"hp"]:
		if stats.size()<3 and not extra in stats:stats.append(extra)
	for stat in stats:
		var g: float=UnitRole.growth(type_id,stat)
		labels.append(UnitRole.STAT_NAMES[stat].replace(" 피해","").replace("주는 ","").replace("방어력 관통","관통"));icons.append("stat/"+String(stat))
		values.append("+%s%%"%String.num(g*100,1) if stat in [&"attack",&"heal_out",&"pierce",&"atk_speed"] else "+%s"%String.num(g,1))
	labels.append("이동");values.append("+%d"%UnitCombatStats.LEVEL_SPEED);icons.append("stat/move")
	# The item slot last: the next level's slot, else the level that gives the next one.
	var gained: bool=slot_gain>0
	labels.append("장비칸");icons.append("equip_slot")
	values.append("+%d"%slot_gain if gained else ("Lv.%d"%next_slot_level if next_slot_level>0 else "최대"))
	# One bar: each stat its icon, the name at the icon's upper right and the growth per level below.
	# Flat (no outline, no light): a plain dark rounded strip.
	var bar:=Rect2(0,84,size.x,42);draw_style_box(_flat_bar(),bar)
	var cell: float=bar.size.x/labels.size()
	for k in range(labels.size()):
		var x: float=bar.position.x+k*cell;var mid: float=bar.position.y+bar.size.y*.5
		if k>0:draw_line(Vector2(x,bar.position.y+10),Vector2(x,bar.end.y-10),Color(1,1,1,.06),1)
		var icon_s: float=minf(22,cell*.32);ArenaIcon.draw(self,Vector2(x+7+icon_s*.5,mid),icons[k],icon_s,Color.WHITE)
		var tx: float=x+10+icon_s;var room: float=cell-icon_s-13
		var slot: bool=k==labels.size()-1
		draw_string(font,Vector2(tx,mid-4),labels[k],HORIZONTAL_ALIGNMENT_LEFT,room,_fit(font,labels[k],10,room),ArenaUI.MUTED)
		draw_string(bold,Vector2(tx,mid+11),values[k],HORIZONTAL_ALIGNMENT_LEFT,room,_fit(bold,values[k],11,room),(Color("8fc4ff") if gained else ArenaUI.MUTED) if slot else Color("9fdaa2"))
var _bar_style: StyleBoxFlat
func _flat_bar() -> StyleBoxFlat:
	if _bar_style==null:
		_bar_style=StyleBoxFlat.new();_bar_style.bg_color=Color(0,0,0,.3);_bar_style.set_corner_radius_all(12)
	return _bar_style
func _fit(f: Font,text: String,fs: int,room: float) -> int:
	while fs>7 and f.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>room:fs-=1
	return fs
