class_name AbyssLayer
extends Control
## 끝없는 심연 under each 태초의 고래: a shader whirlpool drawn on the ground, behind the units.
const SHADER=preload("res://assets/vfx/fx_abyss.gdshader")
const NOISE=preload("res://assets/vfx/fx_noise.png")
var pool: Array[Node2D]=[]
var logical: Array[Transform2D]=[]
var active: int=0
class Surface extends Node2D:
	func _draw() -> void:draw_texture_rect(VfxArt.GLOW,Rect2(-1,-1,2,2),false)
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE;clip_contents=true;show_behind_parent=true;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func sync(battle,parent: Transform2D,time: float) -> void:
	active=0
	if battle!=null and not battle.finished:
		for u in battle.units:
			if not u.alive or u.data.type_id!=CharacterCatalog.PRIMAL_WHALE:continue
			if pool.size()<=active:
				var s:=Surface.new();var m:=ShaderMaterial.new();m.shader=SHADER;m.set_shader_parameter("noise_tex",NOISE);s.material=m;add_child(s);pool.append(s);logical.append(Transform2D.IDENTITY)
			var r: float=u.ability.abyss_radius(u);var node: Node2D=pool[active];node.show()
			logical[active]=Transform2D(0,Vector2.ONE*r,0,u.position)
			var m: ShaderMaterial=node.material
			m.set_shader_parameter("clock",time);m.set_shader_parameter("seed",u.battle_id*.31)
			m.set_shader_parameter("power",clampf(1-u.state_value("primeTime")/5.0,0,1) if u.state_value("primeTime")>0 else 0.0)
			m.set_shader_parameter("radius_px",r*parent.get_scale().x)
			active+=1
	for i in range(active,pool.size()):pool[i].hide()
	align(parent)
func align(parent: Transform2D) -> void:
	for i in range(active):pool[i].transform=parent*logical[i]
func clear() -> void:
	active=0
	for node in pool:node.hide()
