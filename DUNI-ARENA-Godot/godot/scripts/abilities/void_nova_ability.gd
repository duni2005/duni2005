extends CharacterAbility
## 보이드 노바 (전설, 특이점 · 녹빛 안개 · 비전).
## Passive 소실점: at the start of battle the nearest enemy gets a 소실점 stack; when a holder dies
## its stacks pass to the enemy nearest it. A holder takes 5% more damage (CombatRules.taken) and
## every PULSE_EVERY s sends out 치명적인 파동 once per stack: an area hit (magic · poison · area)
## on its own side around it, plus 1 poison stack; the holder itself takes SELF_SHARE of it.
## Basic 솟구침: a green star locked onto the nearest enemy (magic · targeting · projectile).
## Ultimate 확산: the ULT_TARGETS nearest enemies (those without 소실점 first) get a stack and are
## stunned for STUN_TIME s.
const PULSE_EVERY: float = 6
const PULSE_GAP: float = .3
const WAVE_RADIUS: float = 120
const SELF_SHARE: float = .5
const ULT_TARGETS: int = 2
const STUN_TIME: float = 3

func choose_target(u,enemies: Array):return nearest(u,enemies)
func release_basic(u) -> void:
	var t=u.target if is_instance_valid(u.target) and u.target.alive and not u.target.unavailable() else nearest(u,u.enemies().filter(func(e):return e.alive and not e.unavailable()))
	var angle: float=(t.position-u.position).angle() if t!=null else u.combat.aim_angle
	shoot(u,angle,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","kind":"voidStar","speed":460,"radius":16,"life":2.0,"impulse":50,"lock":t.actor_id() if t!=null else ""})
## Adds `n` 소실점 stacks to `t`.
static func mark(u,t,n: int) -> void:
	if t.state_value("voidStacks")<=0:t.set_state("voidPulse",PULSE_EVERY);t.set_state("voidPending",0.0)
	t.set_state("voidStacks",t.state_value("voidStacks")+n);t.set_state("voidSource",u.actor_id())
	u.battle.emit_combat_event(&"void_mark",t.position,{"actor_id":t.battle_id})
func passive_tick(u,dt: float) -> void:
	if u.state_value("voidStarted")<=0:
		var first=nearest(u,u.enemies(false))
		if first==null:return
		u.set_state("voidStarted",1.0);mark(u,first,1)
	for e in u.battle.units:
		if e.team==u.team or e.state_value("voidStacks")<=0 or String(e.character_specific_state.get("voidSource",""))!=u.actor_id():continue
		if not e.alive:_pass_on(u,e);continue
		e.set_state("voidPulse",e.state_value("voidPulse")-dt)
		if e.state_value("voidPulse")<=0:
			e.set_state("voidPulse",PULSE_EVERY);e.set_state("voidPending",e.state_value("voidPending")+e.state_value("voidStacks"));e.set_state("voidGap",0.0)
		if e.state_value("voidPending")<=0:continue
		e.set_state("voidGap",e.state_value("voidGap")-dt)
		if e.state_value("voidGap")>0:continue
		e.set_state("voidGap",PULSE_GAP);e.set_state("voidPending",e.state_value("voidPending")-1)
		_wave(u,e)
func _pass_on(u,dead) -> void:
	var stacks: float=dead.state_value("voidStacks");dead.set_state("voidStacks",0.0)
	var rest: Array=u.enemies(false).filter(func(v):return v!=dead and not v.unavailable())
	rest.sort_custom(func(a,b):return a.position.distance_to(dead.position)<b.position.distance_to(dead.position))
	if rest.is_empty():return
	u.battle.emit_combat_event(&"void_transfer",rest[0].position,{"actor_id":rest[0].battle_id,"from":CharacterPersistence.point(dead.position)})
	mark(u,rest[0],int(stacks))
## 치명적인 파동 around `holder`, hurting its own side (itself at SELF_SHARE).
func _wave(u,holder) -> void:
	var r: float=WAVE_RADIUS*holder.combat_scale()
	u.battle.emit_combat_event(&"void_wave",holder.position,{"actor_id":holder.battle_id,"radius":r})
	var raw: float=UnitStatTable.raw(u,&"wave")
	for v in u.battle.units:
		if not v.alive or v.team!=holder.team or v.unavailable() or v.position.distance_to(holder.position)>r+22*v.combat_scale():continue
		u.battle.damage_resolver.resolve(u,v,raw*(SELF_SHARE if v==holder else 1.0),{"dmg":&"wave","critical":false,"status":&"void_wave","impulse":80,"angle":(v.position-holder.position).angle(),"attack_origin":holder.position,"visible_hazard":true})
		if v.alive:v.set_state("poisonStacks",v.state_value("poisonStacks")+1);v.set_state("poisonSource",u.actor_id())
## Nearest enemies, those without 소실점 first.
func picks(u) -> Array:
	var list: Array=u.enemies(false).filter(func(e):return not e.unavailable())
	list.sort_custom(func(a,b):
		var ma: bool=a.state_value("voidStacks")>0;var mb: bool=b.state_value("voidStacks")>0
		if ma!=mb:return mb
		return u.position.distance_to(a.position)<u.position.distance_to(b.position))
	return list.slice(0,ULT_TARGETS)
func can_ultimate(u,_t) -> bool:return not picks(u).is_empty()
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	u.battle.emit_combat_event(&"void_spread",u.position,{"actor_id":u.battle_id})
	for t in picks(u):
		mark(u,t,1);StatusController.stun(t,STUN_TIME)
		u.battle.emit_combat_event(&"void_transfer",t.position,{"actor_id":t.battle_id,"from":CharacterPersistence.point(u.position)})
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
