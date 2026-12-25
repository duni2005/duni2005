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
const HIDDEN_TIME: float = 1.6
const PHANTOM_HIT: float = 46
const BURST_RADIUS: float = 160
const PHASE3_HP: float = .2
const PHASE3_KNIGHTS: int = 2
const KNIGHT_HP_SHARE: float = .25

static func hidden(u) -> bool:return u.state_value("steelHidden")>0
static func phase3(u) -> bool:return u.state_value("steelPhase3")>0
func on_spawn(u) -> void:
	u.battle.emit_combat_event(&"commander_rise",u.position,{"actor_id":u.battle_id})
func locked(u) -> bool:return super.locked(u) or hidden(u)
func can_attack(u,_t) -> bool:return not hidden(u)
func incoming_factor(_u,source,options) -> float:
	return 1.0-ARMOR_CUT if SteelOrder.projectile_hit(source,options) else 1.0
func tick(u,dt: float) -> void:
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
	u.battle.emit_combat_event(&"commander_swing",u.position,{"actor_id":u.battle_id,"angle":u.combat.aim_angle})
func can_ultimate(u,t) -> bool:return t!=null and not hidden(u)
## 강철기사단: gone in a blast; five knights run at the nearest foes.
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	var foes: Array=u.enemies(false).filter(func(e):return e.alive and not e.unavailable())
	foes.sort_custom(func(a,b):return u.position.distance_squared_to(a.position)<u.position.distance_squared_to(b.position))
	var rows: Array=[]
	for i in range(PHANTOMS):
		var start: Vector2=u.position+Vector2.from_angle(i*TAU/PHANTOMS)*50*u.combat_scale()
		rows.append({"p":CharacterPersistence.point(start),"t":foes[i%foes.size()].battle_id if not foes.is_empty() else -1,"hit":false})
	u.set_state("phantoms",rows);u.set_state("steelHidden",HIDDEN_TIME)
	u.velocity=Vector2.ZERO;u.target=null;u.combat.cancel(u)
	u.battle.emit_combat_event(&"commander_vanish",u.position,{"actor_id":u.battle_id})
	return true
func _phantoms(u,dt: float) -> void:
	var rows: Array=u.character_specific_state.get("phantoms",[])
	u.set_state("steelHidden",u.state_value("steelHidden")-dt)
	# The knights that have struck run on to where they all meet.
	var gather:=Vector2.ZERO
	for r in rows:gather+=CharacterPersistence.vector(r.p)
	gather/=maxf(1,rows.size())
	var meet:=Vector2.ZERO
	for r in rows:
		var p: Vector2=CharacterPersistence.vector(r.p)
		var t=u.battle.find_unit(int(r.t))
		var goal: Vector2=gather if r.hit or t==null or not t.alive else t.position
		p=p.move_toward(goal,PHANTOM_SPEED*dt)
		if not r.hit and t!=null and t.alive and p.distance_to(t.position)<=PHANTOM_HIT*u.combat_scale():
			r.hit=true
			u.battle.damage_resolver.resolve(u,t,UnitStatTable.raw(u,&"ult"),{"dmg":&"ult","attack_origin":p,"angle":(t.position-p).angle(),"impulse":300})
			u.battle.emit_combat_event(&"phantom_hit",t.position,{"actor_id":u.battle_id,"angle":(t.position-p).angle()})
		r.p=CharacterPersistence.point(p);meet+=p
	u.set_state("phantoms",rows)
	if not hidden(u):
		u.set_state("steelHidden",0.0)
		var at: Vector2=MovementController.clamp_position(meet/maxf(1,rows.size()))
		u.position=at;u.set_state("phantoms",[])
		area_damage(u,at,BURST_RADIUS*u.combat_scale(),UnitStatTable.raw(u,&"burst"),340,{"dmg":&"burst"})
		u.battle.emit_combat_event(&"commander_return",at,{"actor_id":u.battle_id,"radius":BURST_RADIUS*u.combat_scale()})
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
func debug_state(u) -> String:return " / ".join(["steelHidden","steelPhase3"].map(func(k):return k+":"+str(u.character_specific_state.get(k,0))))
