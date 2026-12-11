extends CharacterAbility
## 사냥개 (하운드 로드's summon, 저돌적): goes for the enemy with the least HP left. Basic 물기:
## bites ahead (physical · melee · bleed · 소환수) with BLEED bleed stacks. While 사냥시간 lasts
## (state huntUntil) it runs HUNT_SPEED faster, bites harder (&"hunt", HUNT_BLEED bleed) and uses
## its lord's critical chance and critical damage. Called back (state callTime) it runs to the
## lord and is fully healed there. With no other unit of its side left standing it fades away.
const BLEED: int = 1
const HUNT_BLEED: int = 2
const HUNT_SPEED: float = 1.4
const CALL_SPEED: float = 560

func on_spawn(u) -> void:
	u.stance=CombatStance.RUSH
	u.set_state("baseCritDamage",u.combat_stats.crit_damage if u.combat_stats!=null else UnitStatTable.CRIT_DAMAGE)
	u.battle.emit_combat_event(&"hound_spawn",u.position,{"actor_id":u.battle_id})
static func hunting(u) -> bool:return u.state_value("huntUntil")>u.battle.clock.elapsed
static func lord(u):return u.battle.find_actor(String(u.character_specific_state.get("summoner","")))
func tick(u,_dt: float) -> void:
	if not u.alive:return
	if not u.battle.units.any(func(v):return v.alive and v.team==u.team and not v.data.type_id in CharacterCatalog.SUMMON_TYPES):
		u.battle.emit_combat_event(&"hound_fade",u.position,{"actor_id":u.battle_id})
		u.invincible_remaining=0;u.receive_damage(u.current_hp+u.shield_hp+1,null);return
	var l=lord(u)
	if u.combat_stats!=null:u.combat_stats.crit_damage=l.combat_stats.crit_damage if hunting(u) and l!=null and l.combat_stats!=null else u.state_value("baseCritDamage",UnitStatTable.CRIT_DAMAGE)
func choose_target(u,enemies: Array):
	var best=null;var score: float=INF
	for e in enemies:
		if not e.alive or e.unavailable():continue
		var s: float=e.current_hp/maxf(1,e.max_hp)+u.position.distance_to(e.position)/1500
		if s<score:score=s;best=e
	return best
func movement_rate(u) -> float:return HUNT_SPEED if hunting(u) else 1.0
## 사냥시간: the lord's whole critical chance (items, synergies, its own) replaces its own.
func critical_bonus(u,t) -> float:
	var l=lord(u)
	if not hunting(u) or l==null:return 0
	return EquipmentCombatEffects.crit(l)+l.ability.critical_bonus(l,t)+SynergyCatalog.crit_chance(l)-EquipmentCombatEffects.crit(u)-SynergyCatalog.crit_chance(u)
func release_basic(u) -> void:
	var key: StringName=&"hunt" if hunting(u) else &"basic"
	melee(u,UnitStatTable.raw(u,key),{"dmg":key})
func melee_hit(u,_attack,t,out) -> void:
	if out==null or out.avoided or out.parried or not t.alive:return
	ElementEffects.add_bleed(t,HUNT_BLEED if hunting(u) else BLEED)
## Called back: runs to the lord and is healed in full on reaching it.
func modify_movement(u,_target,dt: float) -> bool:
	if u.state_value("callTime")<=0:return false
	u.set_state("callTime",u.state_value("callTime")-dt)
	var l=lord(u)
	var home: bool=l==null or not l.alive or dash_to(u,l.position,CALL_SPEED,dt,40*u.combat_scale())
	if home or u.state_value("callTime")<=0:
		u.set_state("callTime",0.0);u.current_hp=u.max_hp
		u.battle.emit_combat_event(&"hound_heal",u.position,{"actor_id":u.battle_id})
	return true
func can_ultimate(_u,_t) -> bool:return false
