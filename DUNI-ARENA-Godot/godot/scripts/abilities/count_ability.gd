class_name CountAbility
extends CharacterAbility
## 백작 (영웅, 감시자 · 궁극의 힘 · 붉은 힘; 마법 전사). It holds no weapon.
## Basic 흡혈: it lunges at the nearest enemy and bites (physical · melee · bleed). Every BITES-th bite
## that lands also leaves 상처 for WOUND_TIME s and heals it by DRAIN of the damage dealt.
## Ultimate 진홍빛 선혈: FEAST_TIME s of 만찬의 시간 while it keeps fighting. A crimson orb gathers above
## it; every FEAST_EVERY s (÷ attack speed) every enemy within FEAST_RADIUS takes magic damage and each
## one hurt gives 선혈 1. When the feast ends the orb is slammed down: magic · bleed · area damage of
## slam + per 선혈 x blood, over SLAM_RADIUS + SLAM_GROW per 선혈 (at most SLAM_MAX).
## State: feastTime, feastClock, countBlood (선혈), countBites, countLast (the last bite counted).
const LUNGE: float = 260
const BITES: int = 4
const WOUND_TIME: float = 5
const DRAIN: float = .4
const FEAST_TIME: float = 6
const FEAST_EVERY: float = 1
const FEAST_RADIUS: float = 190
const SLAM_RADIUS: float = 150
const SLAM_GROW: float = 6
const SLAM_MAX: float = 300

func choose_target(u,enemies: Array):return nearest(u,enemies)
func release_basic(u) -> void:
	super.release_basic(u)
	# 흡혈: it throws itself at the bite instead of the usual small step.
	u.knockback_velocity+=Vector2.from_angle(u.combat.aim_angle)*(LUNGE-90)
func melee_hit(u,attack,target,outcome) -> void:
	if attack.metadata.get("dmg",&"")!=&"basic" or int(u.character_specific_state.get("countLast",-1))==attack.attack_id or outcome==null or outcome.avoided:return
	u.character_specific_state["countLast"]=attack.attack_id
	var bites: int=int(u.state_value("countBites"))+1
	if bites<BITES:u.set_state("countBites",float(bites));return
	u.set_state("countBites",0.0)
	var dealt: float=outcome.hp_damage+outcome.shield_absorbed
	if target.alive:wound(u,target,dealt)
	var healed: float=restore_hp(u,dealt*DRAIN,u)
	u.battle.emit_combat_event(&"count_bite",target.position,{"actor_id":u.battle_id,"heal":healed})
## 상처 for WOUND_TIME s (the item bleed's share of the hit, every .5 s).
static func wound(u,target,dealt: float) -> void:
	var per: float=dealt*ItemTuning.BLEED_SHARE/(ItemTuning.BLEED_TIME/ItemTuning.BLEED_EVERY)
	if per<=0:return
	var old: float=target.state_value("bleedPer") if target.state_value("bleedTime")>0 else 0.0
	if target.state_value("bleedTime")<=0:target.set_state("bleedTick",ItemTuning.BLEED_EVERY)
	target.set_state("bleedTime",maxf(target.state_value("bleedTime"),WOUND_TIME));target.set_state("bleedPer",maxf(per,old));target.set_state("bleedSource",u.actor_id())

static func blood(u) -> int:return int(u.state_value("countBlood"))
static func feasting(u) -> bool:return u.state_value("feastTime")>0
static func slam_radius(u) -> float:return minf(SLAM_MAX,SLAM_RADIUS+SLAM_GROW*blood(u))*u.combat_scale()
static func slam_damage(u) -> float:return UnitStatTable.raw(u,&"slam")+UnitStatTable.raw(u,&"blood")*blood(u)
func can_ultimate(u,t) -> bool:return t!=null and not feasting(u) and t.position.distance_to(u.position)<=FEAST_RADIUS*u.combat_scale()
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	u.set_state("feastTime",FEAST_TIME);u.set_state("feastClock",0.0);u.set_state("countBlood",0.0)
	u.battle.emit_combat_event(&"count_feast",u.position,{"actor_id":u.battle_id})
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
func tick(u,dt: float) -> void:
	if not feasting(u):return
	if not u.alive:u.set_state("feastTime",0.0);return
	var clock: float=u.state_value("feastClock")+dt*EquipmentCombatEffects.attack_speed(u)
	if clock>=FEAST_EVERY:
		clock-=FEAST_EVERY;_drain(u)
	u.set_state("feastClock",clock)
	var left: float=u.state_value("feastTime")-dt;u.set_state("feastTime",maxf(0,left))
	if left<=0:_slam(u)
func _drain(u) -> void:
	var r: float=FEAST_RADIUS*u.combat_scale();var from: Array=[]
	for e in u.enemies(false):
		if not e.alive or e.unavailable() or e.position.distance_to(u.position)>r+24*e.combat_scale():continue
		var out: DamageOutcome=u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"feast"),{"dmg":&"feast","critical":false,"impulse":0,"attack_origin":u.position,"visible_hazard":true})
		if out!=null and not out.avoided and out.hp_damage+out.shield_absorbed>0:from.append(CharacterPersistence.point(e.position))
	u.set_state("countBlood",float(blood(u)+from.size()))
	u.battle.emit_combat_event(&"count_drain",u.position,{"actor_id":u.battle_id,"from":from,"radius":r,"blood":blood(u)})
func _slam(u) -> void:
	var r: float=slam_radius(u)
	area_damage(u,u.position,r,slam_damage(u),420,{"dmg":&"slam","critical":true})
	u.battle.emit_combat_event(&"count_slam",u.position,{"actor_id":u.battle_id,"radius":r,"blood":blood(u)})
	u.set_state("countBlood",0.0)
func debug_state(u) -> String:return "feast:%.1f blood:%d bites:%d"%[u.state_value("feastTime"),blood(u),int(u.state_value("countBites"))]
