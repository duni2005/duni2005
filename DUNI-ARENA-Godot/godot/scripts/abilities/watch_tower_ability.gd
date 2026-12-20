extends CharacterAbility
## 감시탑 (감시자 synergy's 백색 눈). It never moves or gets pushed, and has no ultimate. Where it
## was placed decides what it does (SynergyCatalog.tower_front: the deployment zone's right half):
##  · 앞열: max HP +FRONT_HP. A beam on the nearest enemy, any distance: every BEAM_TICK seconds
##    magic · dot · light damage (&"beam"; dealt as a status hit: no parry, dodge or on-hit
##    item procs), and the target's defense is BEAM_DEFENSE lower while
##    the beam is on it (towerBeamUntil, CombatRules.defense_sum).
##  · 후열: attack +BACK_ATTACK. Every SHELL_EVERY seconds (faster with attack speed) a shell at the
##    farthest enemy, any distance (physical · dark · projectile); the enemy it hits attacks
##    ElementEffects.TOWER_SLOW slower for SLOW_TIME seconds (towerSlowTime, ElementEffects.attack_speed).
## State: towerFront (1 front / 0 back), towerClock, beamTarget (actor id).
const FRONT_HP: float = .5
const BACK_ATTACK: float = .2
const BEAM_TICK: float = .25
const BEAM_DEFENSE: float = .4
## The beam's defense cut lasts this long after the last tick.
const BEAM_HOLD: float = .4
const SHELL_EVERY: float = 3.0
const SHELL_SPEED: float = 900
const SLOW_TIME: float = 5.0

func on_spawn(u) -> void:
	var front: bool=SynergyCatalog.tower_front(u.position,u.team)
	u.set_state("towerFront",1.0 if front else 0.0)
	if u.combat_stats==null:return
	var stats: UnitCombatStats=ItemEffects._own(u)
	stats.immovable=true
	# The wounds it carries stay in proportion.
	if front:
		var share: float=u.current_hp/maxf(1,u.max_hp)
		stats.max_hp=floorf(stats.max_hp*(1+FRONT_HP)+.5);u.current_hp=u.max_hp*share
	else:stats.attack*=1+BACK_ATTACK
func front(u) -> bool:return u.state_value("towerFront")>0
func modify_movement(u,_t,_dt: float) -> bool:
	u.brain.heading=Vector2.ZERO;u.velocity=Vector2.ZERO;return true
func can_attack(_u,_t) -> bool:return false
func can_ultimate(_u,_t) -> bool:return false
func can_cast(_u) -> bool:return false
func choose_target(u,enemies: Array):
	var best=null;var best_d: float=-1.0 if not front(u) else INF
	for e in enemies:
		if not e.alive or e.unavailable():continue
		var d: float=u.position.distance_to(e.position)
		if (front(u) and d<best_d) or (not front(u) and d>best_d):best_d=d;best=e
	return best
func tick(u,dt: float) -> void:
	if not u.alive or u.unavailable() or u.stun_remaining>0:return
	var t=choose_target(u,u.enemies(false))
	u.set_state("beamTarget",t.actor_id() if t!=null and front(u) else "")
	if t==null:return
	u.facing=(t.position-u.position).angle();u.combat.aim_angle=u.facing
	u.set_state("towerClock",u.state_value("towerClock")+dt)
	if front(u):
		t.set_state("towerBeamUntil",u.battle.clock.elapsed+BEAM_HOLD)
		if u.state_value("towerClock")<BEAM_TICK:return
		u.set_state("towerClock",u.state_value("towerClock")-BEAM_TICK);u.set_state("beamTicks",u.state_value("beamTicks")+1)
		u.battle.damage_resolver.resolve(u,t,UnitStatTable.raw(u,&"beam"),{"dmg":&"beam","status":&"tower_beam","impulse":0,"angle":u.facing,"attack_origin":u.position,"attack_token":"%s:beam%d"%[u.actor_id(),int(u.state_value("beamTicks"))]})
	else:
		if u.state_value("towerClock")<SHELL_EVERY/maxf(.1,EquipmentCombatEffects.attack_speed(u)*ElementEffects.attack_speed(u)):return
		u.set_state("towerClock",0.0)
		var d: float=u.position.distance_to(t.position)
		shoot(u,u.facing,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","kind":"towerShell","speed":SHELL_SPEED,"radius":18,"life":d/SHELL_SPEED+.4,"impulse":80,"lock":t.actor_id()})
		u.battle.emit_combat_event(&"tower_shot",u.position,{"actor_id":u.battle_id,"angle":u.facing})
func dealt_damage(u,target,actual: float,options: Dictionary) -> void:
	if front(u) or actual<=0 or StringName(options.get("dmg",&"")) != &"basic" or not is_instance_valid(target) or not target.alive:return
	target.set_state("towerSlowTime",SLOW_TIME)
static func beamed(u) -> bool:
	return u.character_specific_state.has("towerBeamUntil") and u.state_value("towerBeamUntil")>u.battle.clock.elapsed
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
func debug_state(u) -> String:return "front:%d clock:%.2f"%[int(u.state_value("towerFront")),u.state_value("towerClock")]
