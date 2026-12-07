extends CharacterAbility
## 화염 정령 (일반, 타오르는 힘 · 특이점). No basic attack. Passive 화염 구체: ORBS orbs circle the
## spirit (one turn per TURN_TIME s, faster with attack speed); each orb hurts an enemy it touches
## at most once a turn (magic · vortex · fire). Ultimate 뜨거운 힘: for HOT_TIME s the orbs circle
## wider and grow, hit harder (the ult spec) and add one more burn stack.
const ORBS: int = 3
const TURN_TIME: float = 1.6
const RADIUS: float = 70
const ORB_SIZE: float = 16
const HOT_RADIUS: float = 110
const HOT_SIZE: float = 26
const HOT_TIME: float = 8.0
const EXTRA_BURN: int = 1

func can_attack(_u,_t) -> bool:return false
static func hot(u) -> bool:return u.state_value("hotTime")>0
## Orbit radius and orb size now (board units).
static func orbit(u) -> Vector2:return Vector2(HOT_RADIUS if hot(u) else RADIUS,HOT_SIZE if hot(u) else ORB_SIZE)*u.combat_scale()
## Orb `i`'s centre.
static func orb_point(u,i: int) -> Vector2:return u.position+Vector2.from_angle(u.state_value("orbAngle")+i*TAU/ORBS)*orbit(u).x
func tick(u,dt: float) -> void:
	if not u.alive or u.unavailable():return
	if hot(u):u.set_state("hotTime",maxf(0,u.state_value("hotTime")-dt))
	var turn: float=TAU/TURN_TIME*EquipmentCombatEffects.attack_speed(u)*dt
	var total: float=u.state_value("orbTurns")+turn/TAU;u.set_state("orbTurns",total);u.set_state("orbAngle",fposmod(u.state_value("orbAngle")+turn,TAU))
	var lap: int=int(total);var hits: Dictionary=u.character_specific_state.get("orbHits",{})
	var size: float=orbit(u).y;var key: StringName=&"ult" if hot(u) else &"orb"
	for i in range(ORBS):
		var at: Vector2=orb_point(u,i)
		for e in u.enemies(false):
			if e.unavailable() or e.position.distance_to(at)>size+20*e.combat_scale():continue
			var id: String="%d:%d"%[i,e.battle_id]
			if int(hits.get(id,-1))==lap:continue
			hits[id]=lap
			u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,key),{"dmg":key,"critical":true,"impulse":90,"angle":(e.position-u.position).angle(),"attack_origin":at,"attack_token":"%s:orb%d:%d:%d"%[u.actor_id(),i,lap,e.battle_id]})
			if key==&"ult" and e.alive:ElementEffects.add_burn(u,e,EXTRA_BURN)
			u.battle.emit_combat_event(&"orb_hit",at,{"actor_id":u.battle_id,"hot":key==&"ult"})
	u.character_specific_state["orbHits"]=hits
func can_ultimate(u,t) -> bool:return t!=null and not hot(u) and u.position.distance_to(t.position)<300*u.combat_scale()
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	u.set_state("hotTime",HOT_TIME);u.battle.emit_combat_event(&"hot_power",u.position,{"actor_id":u.battle_id})
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
