extends CharacterAbility
## 검은 사냥꾼 (chapter 2 boss).
## 끈질긴 사냥: the foe with the lowest max HP carries the 사냥 표식 and is attacked first; damage
## from any other foe × OTHER_TAKEN (OVERWHELM_TAKEN while 압도).
## 검은 리볼버/단검: SHOTS big, fast revolver shots that pierce every foe in line (physical · projectile), then RELOAD s of reloading, in which
## it closes in and stabs with the dagger (physical · melee).
## Ultimate 사냥감 압도: OVERWHELM_TIME s of 압도 — damage to the marked foe × OVERWHELM_DAMAGE.
## Phase 2 검은달 (once, at MOON_HP of its HP or less; a hit that would kill it first leaves it at 1 HP):
## a black wave knocks every foe back and stuns them MOON_STUN s, and it heals MOON_HEAL of its HP.
## Then its rounds are bigger and hit MOON_SHOT times harder; a marked foe at MOON_EXECUTE HP or less
## is run down (MOON_DASH) and cut down by a 처형 참격; and every MOON_SPIKE_EVERY s black spikes rise
## under the MOON_SPIKES nearest foes, striking after MOON_SPIKE_DELAY s.
const SHOTS: int = 6
const RELOAD: float = 8.0
const OTHER_TAKEN: float = .7
const OVERWHELM_TAKEN: float = .4
const OVERWHELM_DAMAGE: float = 1.2
const OVERWHELM_TIME: float = 10.0
## How often the mark is checked, and how long the 사냥 표식 shows on its foe after that.
const MARK_EVERY: float = .5
const BULLET_SPEED: float = 1500
const BULLET_RADIUS: float = 24
const DAGGER_REACH: float = 78
const RELOAD_MOVE: float = 1.3
const MOON_HP: float = .2
const MOON_HEAL: float = .3
const MOON_STUN: float = 1.0
const MOON_PUSH: float = 820
const MOON_SHOT: float = 1.5
const MOON_RADIUS: float = 38
const MOON_EXECUTE: float = .17
const MOON_DASH: float = 1100
const MOON_DASH_TIME: float = 1.5
const MOON_SPIKES: int = 3
const MOON_SPIKE_EVERY: float = 1.0
const MOON_SPIKE_DELAY: float = .35
const MOON_SPIKE_RADIUS: float = 58

func on_spawn(u) -> void:
	if not u.character_specific_state.has("ammo"):u.set_state("ammo",SHOTS)
func reloading(u) -> bool:return u.state_value("reloadRemaining")>0
func overwhelming(u) -> bool:return u.state_value("overwhelmTime")>0
static func black_moon(u) -> bool:return u.state_value("blackMoon")>0
static func moon_dashing(u) -> bool:return u.state_value("moonDashTime")>0
## The 처형 run takes it over: no other movement or attack meanwhile.
func locked(u) -> bool:return super.locked(u) or moon_dashing(u)
## The first time a hit would kill it before 검은달, it is left at 1 HP instead (검은달 follows).
func unique_defense(u,_source,amount: float,_can_evade: bool,_options: Dictionary) -> Dictionary:
	if black_moon(u) or amount-u.shield_hp<u.current_hp:return {}
	return {"amount":maxf(0,u.current_hp+u.shield_hp-1)}
func after_damage(u,_source,_actual: float,_options: Dictionary) -> void:
	if u.alive and not black_moon(u) and u.current_hp<=u.max_hp*MOON_HP:_rise(u)
## 검은달: the black wave (push and stun on every foe) and the heal.
func _rise(u) -> void:
	u.set_state("blackMoon",1.0);u.set_state("moonSpikeClock",MOON_SPIKE_EVERY)
	u.battle.emit_combat_event(&"black_moon",u.position,{"actor_id":u.battle_id})
	for e in u.enemies(false):
		if not e.alive:continue
		var away: Vector2=(e.position-u.position).normalized() if e.position!=u.position else Vector2.RIGHT
		KnockbackController.apply(e,away*MOON_PUSH,u);StatusController.stun(e,MOON_STUN)
	u.current_hp=minf(u.max_hp,u.current_hp+u.max_hp*MOON_HEAL)
func tick(u,dt: float) -> void:
	if u.alive and not black_moon(u) and u.current_hp<=u.max_hp*MOON_HP:_rise(u)
	if black_moon(u):_moon(u,dt)
	if reloading(u):
		u.set_state("reloadRemaining",maxf(0,u.state_value("reloadRemaining")-dt))
		if not reloading(u):u.set_state("ammo",SHOTS);u.brain.attack_decision.clear()
	if overwhelming(u):u.set_state("overwhelmTime",maxf(0,u.state_value("overwhelmTime")-dt))
	u.set_state("markClock",u.state_value("markClock")-dt)
	if u.state_value("markClock")<=0 or marked(u)==null:
		u.set_state("markClock",MARK_EVERY)
		var prey=null
		for e in u.enemies(false):
			if e.alive and not parasiting(e) and (prey==null or e.max_hp<prey.max_hp or e.max_hp==prey.max_hp and u.position.distance_to(e.position)<u.position.distance_to(prey.position)):prey=e
		var id: int=prey.battle_id if prey!=null else -1
		if id!=int(u.character_specific_state.get("huntMark",-1)) and prey!=null:u.battle.emit_combat_event(&"hunter_mark",prey.position,{"actor_id":u.battle_id})
		u.set_state("huntMark",id)
	var m=marked(u)
	if m!=null:m.set_state("huntedTime",MARK_EVERY+.1)
## 검은달 each frame: the 처형 run, the start of one, and the black spikes.
func _moon(u,dt: float) -> void:
	var m=marked(u)
	if moon_dashing(u):
		u.set_state("moonDashTime",u.state_value("moonDashTime")-dt)
		if m==null:u.set_state("moonDashTime",0.0);return
		if dash_to(u,m.position,MOON_DASH,dt,30*u.combat_scale()) or not moon_dashing(u):_execute(u,m)
		return
	u.set_state("moonExecuteCd",maxf(0,u.state_value("moonExecuteCd")-dt))
	if m!=null and m.current_hp<=m.max_hp*MOON_EXECUTE and u.state_value("moonExecuteCd")<=0 and u.combat_state==CombatController.State.IDLE:
		u.set_state("moonDashTime",MOON_DASH_TIME);u.combat.cancel(u)
		u.battle.emit_combat_event(&"moon_dash",u.position,{"actor_id":u.battle_id,"to":CharacterPersistence.point(m.position)})
	# The spikes: marked under the foes now, striking a moment later.
	var pending: Array=u.character_specific_state.get("moonSpikes",[])
	for s in pending:s.t=float(s.t)-dt
	for s in pending.filter(func(s):return float(s.t)<=0):
		var at: Vector2=CharacterPersistence.vector(s.p)
		area_damage(u,at,MOON_SPIKE_RADIUS*u.combat_scale(),UnitStatTable.raw(u,&"moon_spike"),60,{"dmg":&"moon_spike","critical":false})
		u.battle.emit_combat_event(&"moon_spike",at,{"actor_id":u.battle_id,"radius":MOON_SPIKE_RADIUS*u.combat_scale()})
	pending=pending.filter(func(s):return float(s.t)>0)
	u.set_state("moonSpikeClock",u.state_value("moonSpikeClock")-dt)
	if u.state_value("moonSpikeClock")<=0:
		u.set_state("moonSpikeClock",MOON_SPIKE_EVERY)
		var foes: Array=u.enemies(false).filter(func(e):return e.alive and not e.unavailable())
		foes.sort_custom(func(a,b):return u.position.distance_squared_to(a.position)<u.position.distance_squared_to(b.position))
		for e in foes.slice(0,MOON_SPIKES):
			pending.append({"p":CharacterPersistence.point(e.position),"t":MOON_SPIKE_DELAY})
			u.battle.emit_combat_event(&"moon_spike_warn",e.position,{"actor_id":u.battle_id,"radius":MOON_SPIKE_RADIUS*u.combat_scale()})
	u.set_state("moonSpikes",pending)
## 처형 참격: a heavy cut that finishes a foe at MOON_EXECUTE of its HP or less.
func _execute(u,m) -> void:
	u.set_state("moonDashTime",0.0);u.set_state("moonExecuteCd",2.0)
	var a: float=(m.position-u.position).angle()
	u.battle.damage_resolver.resolve(u,m,UnitStatTable.raw(u,&"moon_slash"),{"dmg":&"moon_slash","execute_threshold":MOON_EXECUTE,"angle":a,"impulse":200,"attack_origin":u.position})
	u.battle.emit_combat_event(&"moon_slash",m.position,{"actor_id":u.battle_id,"angle":a})
## The foe with the 사냥 표식 (null when none is alive).
func marked(u):
	var id: int=int(u.character_specific_state.get("huntMark",-1))
	if id<0:return null
	var m=u.battle.find_unit(id)
	return m if m!=null and m.alive and m.team!=u.team and not parasiting(m) else null
## 홀리우드 attached to a unit (기생) never carries the mark until it lets go.
static func parasiting(e) -> bool:return e.state_value("parasiteOn")>0
func choose_target(u,enemies: Array):
	var m=marked(u)
	# Always the mark, at any distance; another foe only while the mark cannot be targeted.
	if m!=null and m in enemies:return m
	return nearest(u,enemies)
## Reloading, it runs in for the dagger.
func movement_rate(u) -> float:return RELOAD_MOVE if reloading(u) else 1.0
func incoming_factor(u,source,_options) -> float:
	if source==null or not is_instance_valid(source) or source.team==u.team or source==marked(u):return 1
	return OVERWHELM_TAKEN if overwhelming(u) else OTHER_TAKEN
func outgoing_factor(u,target,_options: Dictionary) -> float:
	return OVERWHELM_DAMAGE if overwhelming(u) and target!=null and target==marked(u) else 1.0
## The dagger needs no opening: it is how the hunter fights while reloading.
func requires_initiative(u=null) -> bool:return u==null or not reloading(u)
func profile(u) -> AttackData:
	var p: AttackData=u.data.attack_profile.duplicate()
	if reloading(u):
		p.kind=AttackData.Kind.MELEE;p.windup=.22;p.active=.12;p.recovery=.2;p.reach=DAGGER_REACH;p.cone=1.2;p.impulse=120
	return p
func modify_movement(u,t,dt: float) -> bool:
	if t==null:return false
	var d: float=u.position.distance_to(t.position);var dir: Vector2=(t.position-u.position).normalized()
	# Reloading: close in for the dagger. Loaded: hold a middle distance and circle.
	var radial: float=(1.0 if d>DAGGER_REACH*.7 else 0.0) if reloading(u) else 1.0 if d>u.data.attack_range*.9 else -.8 if d<u.data.attack_range*.55 else .1
	u.brain.steer(u,dir*radial-dir.orthogonal()*(u.brain.side*.35 if not reloading(u) else 0.0),dt,.45 if u.combat_state!=CombatController.State.IDLE else 1);return true
func release_basic(u) -> void:
	if u.combat.active_profile!=null and u.combat.active_profile.kind==AttackData.Kind.MELEE:
		melee(u,UnitStatTable.raw(u,&"dagger"),{"dmg":&"dagger","reach":DAGGER_REACH*u.combat_scale(),"cone":1.2,"impulse":120})
		u.battle.emit_combat_event(&"hunter_stab",u.position,{"actor_id":u.battle_id,"angle":u.combat.aim_angle});return
	var moon: bool=black_moon(u)
	shoot(u,u.combat.aim_angle,UnitStatTable.raw(u,&"basic")*(MOON_SHOT if moon else 1.0),{"dmg":&"basic","kind":"moonRevolver" if moon else "revolver","speed":BULLET_SPEED,"radius":MOON_RADIUS if moon else BULLET_RADIUS,"offset":36,"life":.42,"impulse":220 if moon else 160,"piercing":true})
	u.set_state("ammo",u.state_value("ammo")-1)
	u.battle.emit_combat_event(&"hunter_shot",u.position+Vector2.from_angle(u.combat.aim_angle)*36*u.combat_scale(),{"actor_id":u.battle_id,"angle":u.combat.aim_angle,"moon":moon})
	if u.state_value("ammo")<=0:
		u.set_state("ammo",0);u.set_state("reloadRemaining",RELOAD)
		u.battle.emit_combat_event(&"hunter_reload",u.position,{"actor_id":u.battle_id})
## 단검 세례 daggers: damage and 출혈 once per foe per volley.
func projectile_hit(u,p,t) -> bool:
	if p.kind!="huntDagger":return false
	p.live=false
	var hits: Array=u.character_specific_state.get("daggerHits",[])
	if int(p.metadata.get("volley",0))!=int(u.state_value("daggerVolley")) or t.battle_id in hits:return true
	hits.append(t.battle_id);u.set_state("daggerHits",hits)
	var o=u.battle.damage_resolver.resolve(u,t,p.damage,p.attack_instance.options(t.position-p.velocity*.008))
	if t.alive and o!=null and o.accepted:ElementEffects.add_bleed(t,EnemyTurningPlan.DAGGERS_BLEED)
	return true
func can_ultimate(u,t) -> bool:return t!=null and not overwhelming(u)
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	u.set_state("overwhelmTime",OVERWHELM_TIME)
	var m=marked(u)
	u.battle.emit_combat_event(&"hunter_overwhelm",u.position,{"actor_id":u.battle_id,"prey":CharacterPersistence.point(m.position) if m!=null else {}})
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
func debug_state(u) -> String:return " / ".join(["ammo","reloadRemaining","overwhelmTime","huntMark","blackMoon","moonDashTime"].map(func(k):return k+":"+str(u.character_specific_state.get(k,0))))
