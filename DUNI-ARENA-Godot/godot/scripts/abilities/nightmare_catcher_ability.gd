class_name NightmareCatcherAbility
extends CharacterAbility
## 악몽잡이 (일반, 꿈의 파편 · 지휘자; 마법 전사).
## Basic 배어내기: a claw of magic raking the front (magic · melee).
## Ultimate 꿈의 구체화: the direction is set at the cast; it stands still gathering power for
## CHARGE_TIME s, then throws a green 악몽의 손길 (hand: magic · projectile · area · poison) that pierces
## every enemy in its way. Each enemy hit carries an 악몽 포자 that grows for SPORE_TIME s and then wakes
## as a 악귀 (소환수, NightmareFiendAbility) of the 악몽잡이's side, even if its host has fallen.
## State: nmCharge {t, time, angle} while gathering. On a host: sporeTime, sporeBy (actor id).
const CHARGE_TIME: float = 2.0
const HAND_SPEED: float = 520
const HAND_RADIUS: float = 46
const HAND_LIFE: float = 1.6
const SPORE_TIME: float = 5.0
## 악귀: low HP (share of the 악몽잡이's max HP), a little more damage.
const FIEND_HP: float = .3
const FIEND_DAMAGE: float = 1.2

static func charging(u) -> bool:return u.character_specific_state.has("nmCharge")
static func spore(u) -> float:return u.state_value("sporeTime")
func can_ultimate(_u,t) -> bool:return t!=null
func release_ultimate(u,a: Dictionary,_dt: float) -> bool:
	u.character_specific_state["nmCharge"]={"t":0.0,"time":CHARGE_TIME,"angle":float(a.get("angle",u.facing))}
	u.battle.emit_combat_event(&"nm_charge",u.position,{"actor_id":u.battle_id,"time":CHARGE_TIME})
	return true
func locked(u) -> bool:return super(u) or charging(u)
func modify_movement(u,_t,_dt: float) -> bool:return charging(u)
func tick(u,dt: float) -> void:
	var c: Dictionary=u.character_specific_state.get("nmCharge",{})
	if c.is_empty():return
	if not u.alive or u.stun_remaining>0:u.character_specific_state.erase("nmCharge");return
	u.velocity=Vector2.ZERO;u.facing=float(c.angle);c.t=float(c.t)+dt
	if float(c.t)<float(c.time):return
	u.character_specific_state.erase("nmCharge")
	shoot(u,float(c.angle),UnitStatTable.raw(u,&"hand"),{"kind":"nightmareHand","dmg":&"hand","speed":HAND_SPEED,"radius":HAND_RADIUS,"offset":36,"life":HAND_LIFE,"piercing":true,"impulse":140,"ultimate":true})
	u.battle.emit_combat_event(&"nm_hand",u.position,{"actor_id":u.battle_id,"angle":float(c.angle)})
func dealt_damage(u,target,_actual: float,options: Dictionary) -> void:
	if options.get("dmg",&"")!=&"hand" or target.state_value("sporeTime")>0 or target.team==u.team:return
	target.set_state("sporeTime",SPORE_TIME);target.character_specific_state["sporeBy"]=u.actor_id()
	u.battle.emit_combat_event(&"nm_spore",target.position,{"actor_id":u.battle_id,"target_id":target.battle_id})
## Every unit, every tick (ElementEffects.advance, fallen hosts too): the spore grows, then hatches.
static func upkeep(host,dt: float) -> void:
	if host.state_value("sporeTime")<=0:return
	host.set_state("sporeTime",maxf(0,host.state_value("sporeTime")-dt))
	if host.state_value("sporeTime")>0:return
	var by=host.battle.find_actor(str(host.character_specific_state.get("sporeBy","")))
	host.character_specific_state.erase("sporeBy")
	if by==null or not by.alive:return
	hatch(by,host.position)
static func hatch(u,at: Vector2) -> void:
	var data: UnitData=CharacterCatalog.all()[CharacterCatalog.NIGHTMARE_FIEND]
	var stats: UnitCombatStats=CharacterCombat.summon_stats(u,data,FIEND_HP)
	stats.physical_damage*=FIEND_DAMAGE;stats.magic_damage*=FIEND_DAMAGE
	# It shares the 악몽잡이's critical damage (and, live, its critical chance: NightmareFiendAbility).
	if u.combat_stats!=null:stats.crit_damage=u.combat_stats.crit_damage
	u.battle.queue_spawn(u,at,stats,{"summoner":u.actor_id(),"fiendCrit":crit_chance(u)},Vector2.ZERO,data)
	u.battle.emit_combat_event(&"nm_hatch",at,{"actor_id":u.battle_id})
## A unit's critical chance as DamageResolver adds it up.
static func crit_chance(u) -> float:
	return EquipmentCombatEffects.crit(u)+u.ability.critical_bonus(u,null)+SynergyCatalog.crit_chance(u)+TagItems.crit(u)
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
func debug_state(u) -> String:return "charge" if charging(u) else ""
