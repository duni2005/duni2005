extends CharacterAbility
## 망령 (고급, 파멸자 · 특이점). Basic 영혼 구체: a soul orb locked onto the nearest enemy (magic ·
## targeting · dark: it homes in and cannot be dodged). Ultimate 어두운 폭풍: a round storm flies
## ahead at STORM_SPEED for STORM_LIFE s; every STORM_TICK s it hurts the enemies inside (magic ·
## dot · vortex · dark) and blinds them for BLIND_TIME s.
const STORM_SPEED: float = 320
const STORM_LIFE: float = 1.6
const STORM_RADIUS: float = 85
const STORM_TICK: float = .25
const BLIND_TIME: float = 2.5

func choose_target(u,enemies: Array):return nearest(u,enemies)
func release_basic(u) -> void:
	var t=u.target if is_instance_valid(u.target) and u.target.alive and not u.target.unavailable() else nearest(u,u.enemies().filter(func(e):return e.alive and not e.unavailable()))
	var angle: float=(t.position-u.position).angle() if t!=null else u.combat.aim_angle
	shoot(u,angle,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","kind":"soulOrb","speed":480,"radius":15,"life":2.0,"impulse":50,"lock":t.actor_id() if t!=null else ""})
func ultimate_target(u):return nearest(u,u.enemies().filter(func(e):return e.alive and not e.unavailable()))
func can_ultimate(u,t) -> bool:return t!=null and u.position.distance_to(t.position)<STORM_SPEED*STORM_LIFE*u.combat_scale()
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	var t=ultimate_target(u)
	var dir: Vector2=(t.position-u.position).normalized() if t!=null else Vector2.from_angle(u.facing)
	var storms: Array=u.get_meta("darkStorms",[])
	storms.append({"point":u.position,"dir":dir,"life":STORM_LIFE,"clock":STORM_TICK,"serial":u.ultimate.serial})
	u.set_meta("darkStorms",storms)
	u.battle.emit_combat_event(&"dark_storm_cast",u.position,{"actor_id":u.battle_id})
	return true
func tick(u,dt: float) -> void:
	if not u.has_meta("darkStorms"):return
	var storms: Array=u.get_meta("darkStorms")
	var r: float=STORM_RADIUS*u.combat_scale()
	for i in range(storms.size()-1,-1,-1):
		var s: Dictionary=storms[i]
		s.point=MovementController.clamp_position(s.point+s.dir*STORM_SPEED*dt);s.life=float(s.life)-dt;s.clock=float(s.clock)+dt
		if s.clock>=STORM_TICK and u.alive:
			s.clock=0.0
			u.battle.emit_combat_event(&"dark_storm",s.point,{"actor_id":u.battle_id,"radius":r})
			for e in u.enemies(false):
				if e.unavailable() or e.position.distance_to(s.point)>r+20*e.combat_scale():continue
				u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"ult"),{"dmg":&"ult","critical":true,"impulse":60,"angle":(e.position-s.point).angle(),"attack_origin":s.point,"attack_token":"%s:storm%d:%d"%[u.actor_id(),int(s.serial),e.battle_id]})
				if e.alive:e.set_state("blindTime",maxf(e.state_value("blindTime"),BLIND_TIME))
		if s.life<=0:storms.remove_at(i)
	if storms.is_empty():u.remove_meta("darkStorms")
func ultimate_danger(u,observer,_a: Dictionary) -> bool:return observer.position.distance_to(u.position)<STORM_SPEED*STORM_LIFE*u.combat_scale()
