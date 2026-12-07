extends CharacterAbility
## 파멸의 군주: 군주의 손아귀 — hands burst up under the GRASP_TARGETS nearest enemies within reach
## (magic · targeting · dark). Passive: an enemy hit by a dark attack gains a 군주의 침식 stack
## (CharacterCombat.dark_hit). Ultimate 군단강림: dashes at the nearest enemy and blows up
## (magic · dark · area · explosion), absorbs every 군주의 침식 stack of the enemies in the blast and
## summons 1 파멸의 군단, plus one per LEGION_STACKS absorbed.
const GRASP_TARGETS: int = 3
const BLAST_RADIUS: float = 150
const DASH_SPEED: float = 1300
const DASH_TIME: float = .4
const LEGION_STACKS: int = 25
## 파멸의 군단's HP as a share of the lord's max HP (before 소환수 HP).
const LEGION_HP_SHARE: float = .3

func release_basic(u) -> void:
	var reach: float=(u.data.attack_range+40)*u.combat_scale()
	var near: Array=u.enemies().filter(func(e):return not e.unavailable() and e.position.distance_to(u.position)<=reach+20*e.combat_scale())
	near.sort_custom(func(a,b):return a.position.distance_to(u.position)<b.position.distance_to(u.position))
	for e in near.slice(0,GRASP_TARGETS):
		u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","critical":true,"impulse":120,"angle":-PI/2,"attack_origin":e.position,"attack_token":"%s:grasp%d:%d"%[u.actor_id(),u.combat.attack_serial,e.battle_id]})
		u.battle.emit_combat_event(&"lord_grasp",e.position,{"actor_id":u.battle_id})
## How many 파멸의 군단 `absorbed` stacks call.
static func legion_count(absorbed: int) -> int:return 1+absorbed/LEGION_STACKS
func can_ultimate(u,t) -> bool:return t!=null and u.position.distance_to(t.position)<380*u.combat_scale()
func release_ultimate(u,a: Dictionary,dt: float) -> bool:
	u.velocity=Vector2.ZERO
	a["clock"]=float(a.get("clock",0.0))+dt
	var t=nearest(u,u.enemies(false).filter(func(e):return not e.unavailable()))
	if t!=null:
		var arrived: bool=dash_to(u,t.position,DASH_SPEED,dt,(28+18*t.combat_scale())*u.combat_scale())
		u.facing=(t.position-u.position).angle()
		if not arrived and float(a.clock)<DASH_TIME:return false
	var r: float=BLAST_RADIUS*u.combat_scale();var absorbed: int=0
	for e in u.enemies(false):
		if e.unavailable() or e.position.distance_to(u.position)>r+22*e.combat_scale():continue
		u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"ult"),{"dmg":&"ult","critical":true,"impulse":300,"angle":(e.position-u.position).angle(),"attack_origin":u.position,"attack_token":"%s:legion%d"%[u.actor_id(),u.ultimate.serial]})
		absorbed+=int(e.state_value("lordErosion"));e.set_state("lordErosion",0)
	u.battle.emit_combat_event(&"lord_blast",u.position,{"actor_id":u.battle_id,"radius":r})
	var data: UnitData=CharacterCatalog.all()[CharacterCatalog.DOOM_LEGION];var n: int=legion_count(absorbed)
	for i in range(n):
		var at: Vector2=u.position+Vector2.from_angle(u.facing+PI+(i-(n-1)*.5)*.7)*60*u.combat_scale()
		u.battle.queue_spawn(u,at,CharacterCombat.summon_stats(u,data,LEGION_HP_SHARE),{"summoner":u.actor_id()},Vector2.ZERO,data)
	u.battle.emit_combat_event(&"lord_summon",u.position,{"actor_id":u.battle_id,"count":n,"absorbed":absorbed})
	return true
func ultimate_danger(u,observer,_a: Dictionary) -> bool:return observer.position.distance_to(u.position)<(BLAST_RADIUS+200)*u.combat_scale()
