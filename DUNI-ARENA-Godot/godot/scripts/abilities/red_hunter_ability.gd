extends CharacterAbility
## 붉은 사냥꾼 (희귀, 신속 · 붉은 힘). Basic 붉은 매그넘: a magnum round (physical · projectile ·
## bleed); a critical hit adds CRIT_BLEED more bleed stacks. After SHOTS rounds it reloads for
## RELOAD seconds (faster with attack speed), moving at RELOAD_MOVE speed.
## Ultimate 사냥: sprays HUNT_BASE rounds plus one per 10% critical chance at the nearest enemies,
## then the magnum is reloaded at once.
const SHOTS: int = 6
const RELOAD: float = 3.0
const RELOAD_MOVE: float = .5
const CRIT_BLEED: int = 2
const SHOT_GAP: float = .06
const SPREAD: float = .12
const HUNT_BASE: int = 4
const HUNT_GAP: float = .07
const HUNT_SPREAD: float = .22

func on_spawn(u) -> void:
	if not u.character_specific_state.has("rounds"):u.set_state("rounds",SHOTS)
func tick(u,dt: float) -> void:
	if u.state_value("reloadRemaining")<=0:return
	u.set_state("reloadRemaining",maxf(0,u.state_value("reloadRemaining")-dt*EquipmentCombatEffects.attack_speed(u)))
	if u.state_value("reloadRemaining")==0:u.set_state("rounds",SHOTS)
func can_attack(u,_t) -> bool:return u.state_value("rounds")>0 and u.state_value("reloadRemaining")<=0
func requires_initiative(u=null) -> bool:return u==null or int(u.state_value("rounds"))>=SHOTS
func attack_cooldown(u,_rng: RandomNumberGenerator) -> float:
	var p: AttackData=u.combat.profile(u)
	return p.windup+p.active+p.recovery+SHOT_GAP
func movement_rate(u) -> float:return RELOAD_MOVE if u.state_value("reloadRemaining")>0 else 1.0
func release_basic(u) -> void:
	var angle: float=u.combat.aim_angle+u.battle.rng.randf_range(-SPREAD,SPREAD)
	shoot(u,angle,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","kind":"redMagnum","speed":1150,"radius":12,"life":.5,"impulse":110})
	u.battle.emit_combat_event(&"deagle_shot",u.position+Vector2.from_angle(angle)*40*u.combat_scale(),{"actor_id":u.battle_id,"angle":angle,"red":true})
	u.set_state("rounds",u.state_value("rounds")-1)
	if u.state_value("rounds")<=0:u.set_state("reloadRemaining",RELOAD);u.battle.emit_combat_event(&"deagle_reload",u.position,{"actor_id":u.battle_id})
func dealt_damage(u,target,_actual: float,options: Dictionary) -> void:
	if options.get("dmg",&"")==&"basic" and options.get("critical_hit",false) and target.alive:ElementEffects.add_bleed(target,CRIT_BLEED)

## 사냥: rounds = HUNT_BASE + one per 10% critical chance.
static func hunt_rounds(u) -> int:
	var chance: float=EquipmentCombatEffects.crit(u)+SynergyCatalog.crit_chance(u) if u.battle.full_characters_enabled else u.data.critical_chance+EquipmentCombatEffects.crit(u)
	return HUNT_BASE+floori(maxf(0,chance)*10+.0001)
func ultimate_target(u):return nearest(u,u.enemies().filter(func(e):return e.alive and not e.unavailable()))
func can_ultimate(_u,t) -> bool:return t!=null
func release_ultimate(u,a: Dictionary,dt: float) -> bool:
	if not a.has("rounds"):a["rounds"]=hunt_rounds(u);a["fired"]=0;a["clock"]=0.0
	a["clock"]=float(a.clock)-dt
	while int(a.fired)<int(a.rounds) and float(a.clock)<=0:
		var pool: Array=u.enemies().filter(func(e):return e.alive and not e.unavailable())
		if pool.is_empty():return true
		pool.sort_custom(func(x,y):return x.position.distance_squared_to(u.position)<y.position.distance_squared_to(u.position))
		var t=pool[int(a.fired)%mini(3,pool.size())]
		var angle: float=(t.position-u.position).angle()+u.battle.rng.randf_range(-HUNT_SPREAD,HUNT_SPREAD)
		shoot(u,angle,UnitStatTable.raw(u,&"ult"),{"dmg":&"ult","kind":"redMagnum","speed":1250,"radius":14,"life":.55,"impulse":80})
		u.battle.emit_combat_event(&"deagle_shot",u.position+Vector2.from_angle(angle)*40*u.combat_scale(),{"actor_id":u.battle_id,"angle":angle,"red":true})
		a["fired"]=int(a.fired)+1;a["clock"]=float(a.clock)+HUNT_GAP
	if int(a.fired)<int(a.rounds):return false
	u.set_state("rounds",SHOTS);u.set_state("reloadRemaining",0.0)
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
func debug_state(u) -> String:return "rounds:%d reload:%.2f"%[int(u.state_value("rounds")),u.state_value("reloadRemaining")]
