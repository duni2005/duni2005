extends CharacterAbility
## 피뢰침 골렘 (희귀, 폭발! · 짜릿한 힘). Basic 전선: wires the WIRE_TARGETS nearest enemies within
## reach (physical · targeting · lightning); the wires hold until the next basic or the enemy dies,
## and a wired enemy takes damage every second (magic · dot · lightning). Passive 충격전파: SHOCK_SHARE
## of the damage it takes is split among the wired enemies (magic · lightning). Ultimate 과부하
## (with a wired enemy): every wired enemy blows up (magic · lightning · explosion) and is stunned
## STUN_TIME s. The every-second wire damage and 충격전파 add no 번개 shock stacks (0.114.43).
const WIRE_TARGETS: int = 3
const SHOCK_SHARE: float = .15
const STUN_TIME: float = 2.0

## The enemies its wires hold.
static func wired(u) -> Array:
	var out: Array=[]
	for id in u.character_specific_state.get("wires",[]):
		var e: BattleUnit=u.battle.find_unit(int(id))
		if e!=null and e.alive and e.team!=u.team:out.append(e)
	return out
func release_basic(u) -> void:
	var reach: float=(u.data.attack_range+40)*u.combat_scale()
	var near: Array=u.enemies().filter(func(e):return not e.unavailable() and e.position.distance_to(u.position)<=reach+20*e.combat_scale())
	near.sort_custom(func(a,b):return a.position.distance_to(u.position)<b.position.distance_to(u.position))
	near=near.slice(0,WIRE_TARGETS)
	u.set_state("wires",near.map(func(e):return e.battle_id));u.set_state("wireClock",0.0)
	for e in near:
		u.battle.emit_combat_event(&"wire_link",e.position,{"actor_id":u.battle_id,"from":CharacterPersistence.point(u.position)})
		u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","critical":true,"impulse":60,"angle":(e.position-u.position).angle(),"attack_origin":e.position,"attack_token":"%s:wire%d:%d"%[u.actor_id(),u.combat.attack_serial,e.battle_id]})
func tick(u,dt: float) -> void:
	if not u.alive or u.character_specific_state.get("wires",[]).is_empty():return
	u.set_state("wireClock",u.state_value("wireClock")+dt)
	if u.state_value("wireClock")<1.0:return
	u.set_state("wireClock",u.state_value("wireClock")-1.0)
	var held: Array=wired(u);u.set_state("wires",held.map(func(e):return e.battle_id))
	for e in held:
		u.battle.emit_combat_event(&"wire_zap",e.position,{"actor_id":u.battle_id})
		u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"wire"),{"dmg":&"wire","critical":false,"impulse":0,"attack_origin":e.position,"shock_stacks":0})
## 충격전파: the hit it took runs down the wires.
func after_damage(u,_source,actual: float,_options: Dictionary) -> void:
	if actual<=0 or not u.alive or u.has_meta("shocking"):return
	var held: Array=wired(u)
	if held.is_empty():return
	u.set_meta("shocking",true)
	for e in held:
		u.battle.emit_combat_event(&"wire_shock",e.position,{"actor_id":u.battle_id,"from":CharacterPersistence.point(u.position)})
		u.battle.damage_resolver.resolve(u,e,actual*SHOCK_SHARE/held.size(),{"dmg":&"shock","critical":false,"impulse":0,"attack_origin":e.position,"shock_stacks":0})
	u.remove_meta("shocking")
func can_ultimate(u,_t) -> bool:return not wired(u).is_empty()
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	for e in wired(u):
		u.battle.emit_combat_event(&"overload_blast",e.position,{"actor_id":u.battle_id,"from":CharacterPersistence.point(u.position)})
		u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"ult"),{"dmg":&"ult","critical":true,"impulse":220,"angle":(e.position-u.position).angle(),"attack_origin":e.position,"attack_token":"%s:overload%d:%d"%[u.actor_id(),u.ultimate.serial,e.battle_id]})
		if e.alive:StatusController.stun(e,STUN_TIME)
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
