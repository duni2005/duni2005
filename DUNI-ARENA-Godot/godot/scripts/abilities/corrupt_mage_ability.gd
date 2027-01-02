class_name CorruptMageAbility
extends CharacterAbility
## 부패한 마법사 (일반, 메아리 · 사선 장악; 물리 딜러).
## Basic 산화: a poison spit (physical · projectile · poison).
## Ultimate 부패: up to TARGETS nearest enemies each get a thick spit (spit: physical · projectile ·
## poison). An enemy hit is 부패 for ROT_BASE + ROT_MAGIC x magic damage s: every ROT_EVERY s it takes
## the rot damage (magic · dot), its defense is ROT_DEFENSE lower (CombatRules.defense_sum) and its
## shield takes ROT_SHIELD x the damage (DamageResolver).
## State on the rotting unit: rotTime, rotTick, rotSource (actor id of the 부패한 마법사).
const TARGETS: int = 3
const ROT_BASE: float = 3.5
const ROT_MAGIC: float = .08
const ROT_EVERY: float = 1.0
const ROT_DEFENSE: float = .6
const ROT_SHIELD: float = 2.0
const SPIT_SPEED: float = 620

static func rot_time(u) -> float:return ROT_BASE+ROT_MAGIC*UnitStatTable.damage_stat(u,&"magic")
static func rotting(u) -> bool:return u.state_value("rotTime")>0
static func shield_factor(u) -> float:return ROT_SHIELD if rotting(u) else 1.0
func release_basic(u) -> void:
	shoot(u,u.combat.aim_angle,UnitStatTable.raw(u,&"basic"),{"kind":"rotDrop","dmg":&"basic","speed":u.data.attack_profile.projectile_speed,"radius":12,"life":u.data.attack_profile.projectile_lifetime})
func can_ultimate(_u,t) -> bool:return t!=null
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	var foes: Array=u.enemies(false).filter(func(e):return e.alive and not e.unavailable())
	foes.sort_custom(func(a,b):return a.position.distance_to(u.position)<b.position.distance_to(u.position))
	for t in foes.slice(0,TARGETS):
		var d: float=u.position.distance_to(t.position)
		shoot(u,(t.position-u.position).angle(),UnitStatTable.raw(u,&"spit"),{"kind":"rotSpit","dmg":&"spit","speed":SPIT_SPEED,"radius":20,"life":clampf(d/SPIT_SPEED+.5,.3,2.2),"lock":t.actor_id(),"impulse":90,"ultimate":true})
	u.battle.emit_combat_event(&"rot_cast",u.position,{"actor_id":u.battle_id})
	return true
func dealt_damage(u,target,_actual: float,options: Dictionary) -> void:
	if options.get("dmg",&"")==&"spit" and target.alive:rot(u,target)
static func rot(u,target) -> void:
	target.set_state("rotTime",maxf(target.state_value("rotTime"),rot_time(u)))
	target.character_specific_state["rotSource"]=u.actor_id()
	u.battle.emit_combat_event(&"rot_hit",target.position,{"actor_id":u.battle_id,"target_id":target.battle_id})
## Every unit, every tick (ElementEffects.advance): 부패 counts down and deals its damage each second.
static func upkeep(u,dt: float) -> void:
	if u.state_value("rotTime")<=0:return
	u.set_state("rotTime",maxf(0,u.state_value("rotTime")-dt));u.set_state("rotTick",u.state_value("rotTick")+dt)
	if u.state_value("rotTick")>=ROT_EVERY:
		u.set_state("rotTick",u.state_value("rotTick")-ROT_EVERY)
		var src=u.battle.find_actor(str(u.character_specific_state.get("rotSource","")))
		if src!=null:ElementEffects._hit(src,u,&"rot",UnitStatTable.raw(src,&"rot"))
	if u.state_value("rotTime")<=0:u.character_specific_state.erase("rotSource");u.character_specific_state.erase("rotTick")
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
