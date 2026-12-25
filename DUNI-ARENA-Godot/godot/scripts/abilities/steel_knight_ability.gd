extends CharacterAbility
## 강철기사 (강철 기사단, chapter 3 boss: five of them).
## Passive 갑주: projectile damage taken × (1 - ARMOR_CUT). At 0 HP it does not die: it is 행동불능
## (state steelDown; no action, no healing, no more damage). Once every knight of the order is
## 행동불능, SteelOrder merges them into the 강철기사단장. A knight the 단장 summons in phase 3
## (state steelMortal) dies as usual.
## Basic 강철대검: a wide greatsword swing (physical · melee).
## Ultimate 검던지기: throws its sword at one foe (big damage, 놓침); then runs to it and pulls the
## sword out, leaving 치유불가 for NO_HEAL s. A throw that hits no one comes back by itself.
const ARMOR_CUT: float = .2
const NO_HEAL: float = 5.0
const SWORD_SPEED: float = 1300
const PULL_SPEED: float = 760
const PULL_TIME: float = 2.0
const SWORD_BACK: float = 1.0

static func downed(u) -> bool:return u.state_value("steelDown")>0
static func sword_out(u) -> bool:return u.state_value("swordOut")>0 or u.state_value("pullTime")>0
## Called by BattleUnit.receive_damage when a hit would kill it: 행동불능 instead (true).
static func down(u) -> bool:
	if u.state_value("steelMortal")>0 or downed(u) or not u.battle.full_characters_enabled:return false
	u.set_state("steelDown",1.0);u.set_state("noHealUntil",1e9);u.set_state("swordOut",0.0);u.set_state("pullTime",0.0)
	u.current_hp=0;u.shield_hp=0;u.velocity=Vector2.ZERO;u.knockback_velocity=Vector2.ZERO;u.target=null
	u.combat.cancel(u);u.ultimate.cast.clear()
	u.battle.emit_combat_event(&"knight_down",u.position,{"actor_id":u.battle_id})
	SteelOrder.check(u.battle,u.team)
	return true
func locked(u) -> bool:return super.locked(u) or downed(u) or u.state_value("pullTime")>0
func can_attack(u,_t) -> bool:return not downed(u) and not sword_out(u)
func incoming_factor(u,source,options) -> float:
	if downed(u):return 0.0
	return 1.0-ARMOR_CUT if SteelOrder.projectile_hit(source,options) else 1.0
func tick(u,dt: float) -> void:
	if downed(u):
		u.current_hp=0;u.velocity=Vector2.ZERO;u.ultimate_gauge=0;return
	if u.state_value("swordOut")>0:
		u.set_state("swordOut",u.state_value("swordOut")-dt)
		if u.state_value("swordOut")<=0 and u.state_value("pullTime")<=0:
			u.battle.emit_combat_event(&"knight_sword_back",u.position,{"actor_id":u.battle_id})
	if u.state_value("pullTime")>0:
		u.set_state("pullTime",u.state_value("pullTime")-dt)
		var t=u.battle.find_unit(int(u.state_value("pullTarget",-1)))
		if t==null or not t.alive:u.set_state("pullTime",0.0);return
		if dash_to(u,t.position,PULL_SPEED,dt,40*u.combat_scale()) or u.state_value("pullTime")<=0:
			u.set_state("pullTime",0.0)
			t.set_state("noHealUntil",maxf(t.state_value("noHealUntil"),u.battle.clock.elapsed+NO_HEAL))
			u.battle.emit_combat_event(&"knight_pull",t.position,{"actor_id":u.battle_id,"target":t.battle_id,"angle":(t.position-u.position).angle()})
func release_basic(u) -> void:
	melee(u,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic"})
	u.battle.emit_combat_event(&"knight_swing",u.position,{"actor_id":u.battle_id,"angle":u.combat.aim_angle})
func can_ultimate(u,t) -> bool:return t!=null and not downed(u) and not sword_out(u)
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	var t=ultimate_target(u)
	var a: float=(t.position-u.position).angle() if t!=null else u.facing
	shoot(u,a,UnitStatTable.raw(u,&"ult"),{"dmg":&"ult","kind":"steelSword","speed":SWORD_SPEED,"radius":24,"offset":30,"life":.8,"impulse":260})
	u.set_state("swordOut",SWORD_BACK)
	u.battle.emit_combat_event(&"knight_throw",u.position,{"actor_id":u.battle_id,"angle":a})
	return true
## The thrown sword: damage and 놓침 on the first foe, then the run to pull it out.
func projectile_hit(u,p,t) -> bool:
	if p.kind!="steelSword":return false
	p.live=false
	var o=u.battle.damage_resolver.resolve(u,t,p.damage,p.attack_instance.options(t.position-p.velocity*.01))
	if t.alive and o!=null and o.accepted and not o.avoided:
		WeaponDrop.drop(t,u)
		u.set_state("pullTarget",t.battle_id);u.set_state("pullTime",PULL_TIME);u.set_state("swordOut",0.0)
		u.battle.emit_combat_event(&"knight_impale",t.position,{"actor_id":u.battle_id,"angle":p.velocity.angle()})
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
func debug_state(u) -> String:return " / ".join(["steelDown","swordOut","pullTime","steelMortal"].map(func(k):return k+":"+str(u.character_specific_state.get(k,0))))
