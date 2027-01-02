class_name AshShamanAbility
extends CharacterAbility
## 재의 주술사 (전설, 학회 · 타오르는 힘 · 신속). Basic 잿빛 화살: an ash arrow (magic · fire ·
## projectile) that sets BASIC_BURN 화상. Ultimate 붉은 여명: gathers power for CHARGE_TIME s, then
## fires a thin red beam (magic · fire · area) through every enemy on its line, with ULT_BURN 화상.
## Attack speed shortens the charge and strengthens the beam (× attack speed); the beam widens faster than
## that (beam_width: × attack speed², never under × attack speed).
## State: ashCharge {t, time, angle} while gathering.
const BASIC_BURN: int = 2
const ULT_BURN: int = 5
const CHARGE_TIME: float = 2.0
const BEAM_LENGTH: float = 900
const BEAM_WIDTH: float = 16

static func speed(u) -> float:return clampf(u.combat_stats.attack_speed if u.combat_stats != null else 1.0, .5, 3.0)
static func beam_width(u) -> float:var k: float=speed(u);return BEAM_WIDTH*k*maxf(1.0,k)
func dealt_damage(u,target,_actual: float,options: Dictionary) -> void:
	if not target.alive:return
	if options.get("dmg",&"")==&"basic":ElementEffects.add_burn(u,target,BASIC_BURN)
	elif options.get("dmg",&"")==&"ult":ElementEffects.add_burn(u,target,ULT_BURN)
## Its own hits set 화상 themselves, so the shared fire roll is skipped.
func own_element(rule: StringName,_options: Dictionary) -> bool:return rule==&"fire"
func release_basic(u) -> void:
	shoot(u,u.combat.aim_angle,UnitStatTable.raw(u,&"basic"),{"kind":"ashArrow","dmg":&"basic","speed":u.data.attack_profile.projectile_speed,"radius":14,"life":u.data.attack_profile.projectile_lifetime})
func can_ultimate(_u,t) -> bool:return t!=null
func release_ultimate(u,a: Dictionary,_dt: float) -> bool:
	var time: float=CHARGE_TIME/speed(u)
	u.character_specific_state["ashCharge"]={"t":0.0,"time":time,"angle":float(a.get("angle",u.facing))}
	u.battle.emit_combat_event(&"ash_charge",u.position,{"actor_id":u.battle_id,"time":time,"width":beam_width(u)})
	return true
func locked(u) -> bool:return super(u) or u.character_specific_state.has("ashCharge")
func modify_movement(u,_t,_dt: float) -> bool:return u.character_specific_state.has("ashCharge")
func tick(u,dt: float) -> void:
	var c: Dictionary=u.character_specific_state.get("ashCharge",{})
	if c.is_empty():return
	if not u.alive or u.stun_remaining>0:u.character_specific_state.erase("ashCharge");return
	u.velocity=Vector2.ZERO
	var t=ultimate_target(u)
	if t!=null:c.angle=lerp_angle(float(c.angle),(t.position-u.position).angle(),minf(1,dt*4))
	u.facing=float(c.angle);c.t=float(c.t)+dt
	if float(c.t)<float(c.time):return
	u.character_specific_state.erase("ashCharge");_beam(u,float(c.angle))
func _beam(u,angle: float) -> void:
	var k: float=speed(u);var from: Vector2=u.position+Vector2.from_angle(angle)*30*u.combat_scale()
	var to: Vector2=from+Vector2.from_angle(angle)*BEAM_LENGTH;var width: float=beam_width(u)
	var damage: float=UnitStatTable.raw(u,&"ult")*k
	for e in u.enemies(false):
		if not e.alive or e.unavailable():continue
		var near: Vector2=Geometry2D.get_closest_point_to_segment(e.position,from,to)
		if near.distance_to(e.position)<=width*.5+22*e.combat_scale():u.battle.damage_resolver.resolve(u,e,damage,{"dmg":&"ult","critical":false,"impulse":0})
	u.battle.emit_combat_event(&"ash_beam",from,{"actor_id":u.battle_id,"to":CharacterPersistence.point(to),"width":width})
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
func debug_state(u) -> String:return "charge" if u.character_specific_state.has("ashCharge") else ""
