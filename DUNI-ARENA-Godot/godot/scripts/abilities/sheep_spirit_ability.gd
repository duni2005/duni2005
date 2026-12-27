class_name SheepSpiritAbility
extends CharacterAbility
## 양정령 (히유's summon): never attacks. It picks a random ally, goes to it and casts a heal on it
## (HEAL_BASE + its magic damage × HEAL_MAGIC; its magic damage follows 히유's 소환수 피해), then
## picks the next one. With no other unit of its side left standing it fades away.
const HEAL_EVERY: float = 2.0
const HEAL_BASE: float = 8.0
const HEAL_MAGIC: float = .4
const REACH: float = 80.0

static func heal_amount(u) -> float:return HEAL_BASE+UnitStatTable.damage_stat(u,&"magic")*HEAL_MAGIC
func on_spawn(u) -> void:
	u.set_state("healClock",HEAL_EVERY*.5)
	u.battle.emit_combat_event(&"sheep_spawn",u.position,{"actor_id":u.battle_id})
func can_attack(_u,_t) -> bool:return false
func can_ultimate(_u,_t) -> bool:return false
func _ward(u):
	var to=u.battle.find_actor(String(u.character_specific_state.get("healTo","")))
	if to!=null and to.alive and to.team==u.team:return to
	var pool: Array=u.friends().filter(func(v):return v.data.type_id!=CharacterCatalog.SHEEP_SPIRIT)
	if pool.is_empty():return null
	to=pool[u.battle.rng.randi_range(0,pool.size()-1)];u.character_specific_state["healTo"]=to.actor_id()
	return to
func modify_movement(u,_t,dt: float) -> bool:
	var to=_ward(u)
	if to==null:return false
	var gap: Vector2=to.position-u.position
	u.brain.steer(u,gap.normalized() if gap.length()>REACH*.7*u.combat_scale() else Vector2.ZERO,dt);return true
func tick(u,dt: float) -> void:
	if not u.alive:return
	if not u.battle.units.any(func(v):return v.alive and v.team==u.team and not v.data.type_id in CharacterCatalog.SUMMON_TYPES):
		u.battle.emit_combat_event(&"hound_fade",u.position,{"actor_id":u.battle_id})
		u.invincible_remaining=0;u.receive_damage(u.current_hp+u.shield_hp+1,null);return
	if not u.battle.started or u.unavailable() or u.stun_remaining>0:return
	var clock: float=u.state_value("healClock")-dt
	var to=_ward(u)
	if clock<=0 and to!=null and u.position.distance_to(to.position)<=REACH*u.combat_scale()+30*to.combat_scale():
		clock=HEAL_EVERY
		restore_hp(to,heal_amount(u),u)
		u.battle.emit_combat_event(&"sheep_heal",to.position,{"actor_id":to.battle_id,"from":CharacterPersistence.point(u.position)})
		u.character_specific_state.erase("healTo")
	u.set_state("healClock",maxf(clock,0.0))
