extends CharacterAbility
## 하운드 로드 (전설, 사냥꾼 · 지휘자 · 집행자). Basic 도끼: a wide axe swing (physical · melee).
## Passive 사냥개: HOUNDS 사냥개 (소환수) join each battle beside it (HOUND_HP_SHARE of its HP).
## Ultimate 사냥시간: every 사냥개 runs back to it and is fully healed, the fallen ones come back,
## and for HUNT_TIME s they hunt (HoundAbility: faster, stronger bites, its critical stats).
const HOUNDS: int = 2
const HOUND_HP_SHARE: float = .4
const HUNT_TIME: float = 10

func on_spawn(u) -> void:
	if u.state_value("houndsCalled")>0:return
	u.set_state("houndsCalled",1.0)
	for i in range(HOUNDS):_summon(u,i,{})
func release_basic(u) -> void:
	melee(u,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic"})
## The 사냥개 that answer to `u` (living or not).
static func hounds(u) -> Array:
	return u.battle.units.filter(func(v):return v.data.type_id==CharacterCatalog.HOUND and String(v.character_specific_state.get("summoner",""))==u.actor_id())
func _summon(u,i: int,extra: Dictionary) -> void:
	var data: UnitData=CharacterCatalog.all()[CharacterCatalog.HOUND]
	var at: Vector2=u.position+Vector2.from_angle(u.facing+(PI*.5 if i%2==0 else -PI*.5))*55*u.combat_scale()
	u.battle.queue_spawn(u,at,CharacterCombat.summon_stats(u,data,HOUND_HP_SHARE),{"summoner":u.actor_id()}.merged(extra),Vector2.ZERO,data)
func can_ultimate(_u,t) -> bool:return t!=null
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	var until: float=u.battle.clock.elapsed+HUNT_TIME
	var living: Array=hounds(u).filter(func(h):return h.alive)
	for h in living:h.set_state("huntUntil",until);h.set_state("callTime",1.5)
	for i in range(HOUNDS-living.size()):_summon(u,i,{"huntUntil":until})
	u.battle.emit_combat_event(&"hunt_call",u.position,{"actor_id":u.battle_id})
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
