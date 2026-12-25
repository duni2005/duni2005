extends CharacterAbility
## 강철기사단장 (강철 기사단 merged, SteelOrder).
## Passive 균열갑주: projectile damage taken × (1 - ARMOR_CUT); STEAL of every heal its foes get
## heals it too.
## Basic 균열대검: a slow, heavy swing with a long windup (physical · melee).
## Ultimate 강철기사단: it bursts and is gone (state steelHidden) while PHANTOMS knights charge the
## nearest foes (one hit each); they meet, and it comes back there in a blast (&"burst").
## Phase 3 (once, at PHASE3_HP of its HP or less): a blast, two 강철기사 that die as usual, and
## 치유불가 on every foe for the rest of the fight.
const ARMOR_CUT: float = .3
const STEAL: float = .1
const PHANTOMS: int = 5
const PHANTOM_SPEED: float = 900
const FLY_MIN: float = .55
const FLY_MAX: float = 1.1
const PHANTOM_HIT: float = 46
const BURST_RADIUS: float = 160
const PHASE3_HP: float = .2
const PHASE3_KNIGHTS: int = 2
const KNIGHT_HP_SHARE: float = .25
## Placed by itself (custom battles), it starts the fight as its five knights (phase 1).
const SPLIT: int = 5

static func hidden(u) -> bool:return u.state_value("steelHidden")>0
static func phase3(u) -> bool:return u.state_value("steelPhase3")>0
func on_spawn(u) -> void:
	if u.state_value("orderFormed")<=0 and u.state_value("steelMortal")<=0:
		_split(u);return
	u.battle.emit_combat_event(&"commander_rise",u.position,{"actor_id":u.battle_id})
## Five knights in its place, around where it stood; it leaves once they are in.
func _split(u) -> void:
	u.set_state("steelSplit",1.0);u.set_state("steelHidden",99.0)
	var data: UnitData=CharacterCatalog.all()[CharacterCatalog.STEEL_KNIGHT]
	var base: UnitCombatStats=u.combat_stats if u.combat_stats!=null else UnitCombatStats.from_table(u.data)
	for i in range(SPLIT):
		var stats: UnitCombatStats=load("res://scripts/abilities/slime_ability.gd").halved(base,1.0)
		stats.max_hp=roundf(base.max_hp*data.max_hp/float(u.data.max_hp))
		stats.physical_damage/=SteelOrder.DAMAGE_X;stats.magic_damage/=SteelOrder.DAMAGE_X;stats.scale/=SteelOrder.SCALE_X
		var at: Vector2=u.position+Vector2.from_angle(-PI*.5+i*TAU/SPLIT)*70
		u.battle.queue_spawn(u,at,stats,{"splitFrom":u.battle_id},Vector2.ZERO,data)
func locked(u) -> bool:return super.locked(u) or hidden(u)
func can_attack(u,_t) -> bool:return not hidden(u)
func incoming_factor(_u,source,options) -> float:
	return 1.0-ARMOR_CUT if SteelOrder.projectile_hit(source,options) else 1.0
func tick(u,dt: float) -> void:
	if u.state_value("steelSplit")>0:
		var mine: Array=u.battle.units.filter(func(v):return v.alive and int(v.state_value("splitFrom",-1))==u.battle_id)
		if not mine.is_empty():
			for k in mine:k.transcendence_gauge=u.transcendence_gauge;k.invincible_remaining=0
			u.alive=false;u.death_emitted=true
		return
	_steal(u)
	if not phase3(u) and u.current_hp<=u.max_hp*PHASE3_HP:_phase3(u)
	if phase3(u):
		for e in u.enemies(false):
			if e.alive:e.set_state("noHealUntil",maxf(e.state_value("noHealUntil"),u.battle.clock.elapsed+.3))
	if hidden(u):_phantoms(u,dt)
## 균열갑주: what each foe gained since the last frame, a share of it healed here.
func _steal(u) -> void:
	var seen: Dictionary=u.character_specific_state.get("seenHp",{})
	var gain: float=0
	for e in u.enemies(false):
		var key: String=str(e.battle_id)
		if seen.has(key) and e.alive and e.current_hp>float(seen[key]):gain+=e.current_hp-float(seen[key])
		seen[key]=e.current_hp
	u.set_state("seenHp",seen)
	if gain>0 and u.current_hp<u.max_hp and not ElementEffects.heal_blocked(u):
		u.current_hp=minf(u.max_hp,u.current_hp+gain*STEAL)
		u.battle.emit_combat_event(&"commander_steal",u.position,{"actor_id":u.battle_id})
func _phase3(u) -> void:
	u.set_state("steelPhase3",1.0)
	u.battle.emit_combat_event(&"commander_phase3",u.position,{"actor_id":u.battle_id})
	var data: UnitData=CharacterCatalog.all()[CharacterCatalog.STEEL_KNIGHT]
	for i in range(PHASE3_KNIGHTS):
		var at: Vector2=MovementController.clamp_position(u.position+Vector2.from_angle(u.facing+(PI*.5 if i==0 else -PI*.5))*80*u.combat_scale())
		var stats: UnitCombatStats=load("res://scripts/abilities/slime_ability.gd").halved(u.combat_stats if u.combat_stats!=null else UnitCombatStats.from_table(u.data),1.0)
		stats.max_hp=roundf(u.max_hp*KNIGHT_HP_SHARE);stats.physical_damage/=SteelOrder.DAMAGE_X;stats.magic_damage/=SteelOrder.DAMAGE_X;stats.scale/=SteelOrder.SCALE_X
		u.battle.queue_spawn(u,at,stats,{"steelMortal":1.0},Vector2.ZERO,data)
	for e in u.enemies(false):
		if not e.alive or e.unavailable():continue
		var away: Vector2=(e.position-u.position).normalized() if e.position!=u.position else Vector2.RIGHT
		KnockbackController.apply(e,away*520,u)
func release_basic(u) -> void:
	melee(u,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic"})
	var profile: AttackData=u.combat.profile(u)
	u.battle.emit_combat_event(&"commander_swing",u.position,{"actor_id":u.battle_id,"angle":u.combat.aim_angle,"reach":profile.reach*u.combat_scale()+27,"cone":profile.cone})
func can_ultimate(u,t) -> bool:return t!=null and not hidden(u)
## 강철기사단: gone in a blast; five knights fly from it on curving paths to one point by the
## foes (striking each foe they pass once) and meet there, where it comes back in a blast.
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	var foes: Array=u.enemies(false).filter(func(e):return e.alive and not e.unavailable())
	foes.sort_custom(func(a,b):return u.position.distance_squared_to(a.position)<u.position.distance_squared_to(b.position))
	var goal: Vector2=u.position
	if not foes.is_empty():
		# The middle of the nearest few foes.
		var near: Array=foes.slice(0,3);goal=Vector2.ZERO
		for e in near:goal+=e.position
		goal/=near.size()
	goal=MovementController.clamp_position(goal)
	var dir: Vector2=(goal-u.position).normalized() if goal!=u.position else Vector2.from_angle(u.facing)
	var span: float=maxf(goal.distance_to(u.position),120)
	var rows: Array=[]
	for i in range(PHANTOMS):
		var side: float=(i-(PHANTOMS-1)*.5)/((PHANTOMS-1)*.5)
		var start: Vector2=u.position+dir.orthogonal()*side*60*u.combat_scale()
		var ctrl: Vector2=u.position.lerp(goal,.5)+dir.orthogonal()*side*span*.6
		rows.append({"a":CharacterPersistence.point(start),"c":CharacterPersistence.point(ctrl),"p":CharacterPersistence.point(start),"hits":[]})
	var travel: float=clampf(span*1.25/PHANTOM_SPEED,FLY_MIN,FLY_MAX)
	u.set_state("phantoms",rows);u.set_state("phantomGoal",CharacterPersistence.point(goal))
	u.set_state("phantomTime",0.0);u.set_state("phantomTravel",travel);u.set_state("steelHidden",travel+1.0)
	u.velocity=Vector2.ZERO;u.target=null;u.combat.cancel(u)
	u.battle.emit_combat_event(&"commander_vanish",u.position,{"actor_id":u.battle_id,"goal":CharacterPersistence.point(goal),"travel":travel})
	return true
## Where a knight is at share `k` (0..1) of its flight: a curve that speeds up into the goal.
static func phantom_point(r: Dictionary,goal: Vector2,k: float) -> Vector2:
	var e: float=k*k*(3-2*k)*.35+k*k*.65
	var a: Vector2=CharacterPersistence.vector(r.a);var c: Vector2=CharacterPersistence.vector(r.c)
	return a.lerp(c,e).lerp(c.lerp(goal,e),e)
func _phantoms(u,dt: float) -> void:
	var rows: Array=u.character_specific_state.get("phantoms",[])
	var goal: Vector2=CharacterPersistence.vector(u.character_specific_state.get("phantomGoal",CharacterPersistence.point(u.position)))
	var travel: float=maxf(.1,u.state_value("phantomTravel",1.0))
	var time: float=u.state_value("phantomTime")+dt;u.set_state("phantomTime",time)
	var k: float=clampf(time/travel,0,1)
	for r in rows:
		var p: Vector2=phantom_point(r,goal,k)
		for e in u.enemies(false):
			if not e.alive or e.unavailable() or r.hits.has(e.battle_id):continue
			if p.distance_to(e.position)<=PHANTOM_HIT*u.combat_scale()+20*e.combat_scale():
				r.hits.append(e.battle_id)
				var a: float=(p-CharacterPersistence.vector(r.p)).angle()
				u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"ult"),{"dmg":&"ult","attack_origin":p,"angle":a,"impulse":300})
				u.battle.emit_combat_event(&"phantom_hit",e.position,{"actor_id":u.battle_id,"angle":a})
		r.p=CharacterPersistence.point(p)
	u.set_state("phantoms",rows)
	# They meet: no pause, the 단장 is back at once.
	if k>=1:
		u.set_state("steelHidden",0.0)
		u.position=goal;u.set_state("phantoms",[])
		area_damage(u,goal,BURST_RADIUS*u.combat_scale(),UnitStatTable.raw(u,&"burst"),340,{"dmg":&"burst"})
		u.battle.emit_combat_event(&"commander_return",goal,{"actor_id":u.battle_id,"radius":BURST_RADIUS*u.combat_scale()})
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
func debug_state(u) -> String:return " / ".join(["steelHidden","steelPhase3"].map(func(k):return k+":"+str(u.character_specific_state.get(k,0))))
