class_name NebulaKeeperAbility
extends CharacterAbility
## 성운지기 (일반, 특이점 · 수호; 마법 탱커). It holds no weapon.
## Basic 성운 주먹 (slow): a punch (physical · melee). Every HITS-th punch that lands leaves a nebula
## vortex at the struck spot for VORTEX_TIME s, hurting the enemies in it every .5 s (the nebula
## spec: magic · dot · area · vortex).
## Passive 성운의 표식: at the start of the fight the nearest ally carries the mark; when it falls, the
## 성운지기 takes it. The bearer's 받는 보호막 및 회복량 rises by MARK_BASE + MARK_MAGIC x its magic damage (%).
## Ultimate 성운의 힘: a shield of SHIELD_BASE + SHIELD_MAGIC x magic damage on the bearer for SHIELD_TIME s.
## State: nebMark (battle_id of the bearer, -1 before the fight), nebHits, nebLast (the last punch counted).
const HITS: int = 3
const VORTEX_TIME: float = 2.5
const VORTEX_RADIUS: float = 90
const MARK_BASE: float = 5
const MARK_MAGIC: float = .15
const SHIELD_BASE: float = 40
const SHIELD_MAGIC: float = 1.2
const SHIELD_TIME: float = 5

static func bearer(u):
	var id: int=int(u.character_specific_state.get("nebMark",-1))
	if id<0:return null
	for v in u.battle.units:
		if v.battle_id==id:return v
	return null
## 받는 보호막 및 회복량 the mark gives (as a share: .086 = +8.6%).
static func mark_bonus(u) -> float:return (MARK_BASE+MARK_MAGIC*UnitStatTable.damage_stat(u,&"magic"))/100.0
static func shield_amount(u) -> float:return SHIELD_BASE+SHIELD_MAGIC*UnitStatTable.damage_stat(u,&"magic")

func tick(u,_dt: float) -> void:
	if not u.alive or not u.battle.started:return
	var now=bearer(u)
	if now!=null and now.alive:return
	# The first mark goes to the nearest ally; a fallen bearer's mark comes to the 성운지기.
	var to=u if now!=null else nearest(u,u.friends())
	if to==null:to=u
	_mark(u,to)
func _mark(u,to) -> void:
	u.character_specific_state["nebMark"]=to.battle_id
	to.healing_received+=mark_bonus(u)
	u.battle.emit_combat_event(&"nebula_mark",to.position,{"actor_id":u.battle_id,"target_id":to.battle_id})

func melee_hit(u,attack,target,_outcome) -> void:
	if attack.metadata.get("dmg",&"")!=&"basic" or int(u.character_specific_state.get("nebLast",-1))==attack.attack_id:return
	u.character_specific_state["nebLast"]=attack.attack_id
	var hits: int=int(u.state_value("nebHits"))+1
	if hits<HITS:u.set_state("nebHits",float(hits));return
	u.set_state("nebHits",0.0)
	var at: Vector2=MovementController.clamp_position(target.position)
	u.battle.zones.add(u,"nebula",at,VORTEX_RADIUS*u.combat_scale(),VORTEX_TIME,{"damage":UnitStatTable.raw(u,&"nebula")})
	u.battle.emit_combat_event(&"nebula_vortex",at,{"actor_id":u.battle_id,"radius":VORTEX_RADIUS*u.combat_scale()})

func ultimate_target(u):return bearer(u)
func can_ultimate(u,_t) -> bool:
	var b=bearer(u)
	return b!=null and b.alive
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	var b=bearer(u)
	if b==null or not b.alive:return true
	b.shield_hp+=shield_gain(b,shield_amount(u),u);b.shield_remaining=maxf(b.shield_remaining,SHIELD_TIME)
	u.battle.emit_combat_event(&"nebula_shield",b.position,{"actor_id":u.battle_id,"target_id":b.battle_id})
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
func debug_state(u) -> String:return "mark:%d hits:%d"%[int(u.character_specific_state.get("nebMark",-1)),int(u.state_value("nebHits"))]
