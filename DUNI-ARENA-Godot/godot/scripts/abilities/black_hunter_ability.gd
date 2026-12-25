extends CharacterAbility
## 검은 사냥꾼 (chapter 2 boss).
## 끈질긴 사냥: the foe with the lowest max HP carries the 사냥 표식 and is attacked first; damage
## from any other foe × OTHER_TAKEN (OVERWHELM_TAKEN while 압도).
## 검은 리볼버/단검: SHOTS big, fast revolver shots that pierce every foe in line (physical · projectile), then RELOAD s of reloading, in which
## it closes in and stabs with the dagger (physical · melee).
## Ultimate 사냥감 압도: OVERWHELM_TIME s of 압도 — damage to the marked foe × OVERWHELM_DAMAGE.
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

func on_spawn(u) -> void:
	if not u.character_specific_state.has("ammo"):u.set_state("ammo",SHOTS)
func reloading(u) -> bool:return u.state_value("reloadRemaining")>0
func overwhelming(u) -> bool:return u.state_value("overwhelmTime")>0
func tick(u,dt: float) -> void:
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
	shoot(u,u.combat.aim_angle,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","kind":"revolver","speed":BULLET_SPEED,"radius":BULLET_RADIUS,"offset":36,"life":.42,"impulse":160,"piercing":true})
	u.set_state("ammo",u.state_value("ammo")-1)
	u.battle.emit_combat_event(&"hunter_shot",u.position+Vector2.from_angle(u.combat.aim_angle)*36*u.combat_scale(),{"actor_id":u.battle_id,"angle":u.combat.aim_angle})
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
func debug_state(u) -> String:return " / ".join(["ammo","reloadRemaining","overwhelmTime","huntMark"].map(func(k):return k+":"+str(u.character_specific_state.get(k,0))))
