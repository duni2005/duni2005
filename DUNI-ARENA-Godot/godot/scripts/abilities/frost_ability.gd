extends CharacterAbility
## 빙결술사: fires three ice crystals in quick succession, each adding a frost stack. Ultimate
## summons an ice storm that drifts slowly forward, hurting and frosting enemies inside it.
## Its own crystals and storm grant frost instead of the shared 50% ice roll; freezing and
## frostbite follow ElementEffects.
const STORM_RADIUS: float = 115
const STORM_SPEED: float = 50
const STORM_LIFE: float = 10
## Every storm tick slows the enemies inside for STORM_SLOW seconds.
const STORM_SLOW: float = 1.0
## The crystals are bigger (CRYSTAL_RADIUS, drawn CRYSTAL_SIZE times larger).
const CRYSTAL_RADIUS: float = 24
const CRYSTAL_SIZE: float = 1.5
const STORM_TICK: float = .5
const STORM_STACKS: int = 2
func release_basic(u) -> void:
	# Three crystals leave together but at rising speeds, so they land one after another.
	for i in range(3):
		shoot(u,u.combat.aim_angle+(i-1)*.07,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","kind":"iceShard","speed":560+i*90,"radius":CRYSTAL_RADIUS,"impulse":70,"visual_scale":u.combat_scale()*CRYSTAL_SIZE})
func dealt_damage(u,target,_actual: float,options: Dictionary) -> void:
	# Storm hits carry frost_stacks; the only projectile this unit fires is an ice crystal.
	var stacks: int=int(options.get("frost_stacks",1 if options.get("melee",true)==false else 0))
	if stacks>0:ElementEffects.add_frost(u,target,stacks)
func own_element(rule: StringName,_options: Dictionary) -> bool:return rule==&"ice"
## Driven by BindingController so the storm keeps drifting while the caster is stunned.
func advance_storm(u,dt: float) -> void:
	var storm: Dictionary=u.character_specific_state.get("storm",{})
	if storm.is_empty():return
	var dir: Vector2=Vector2.from_angle(float(storm.angle))
	var at: Vector2=MovementController.clamp_position(CharacterPersistence.vector(storm)+dir*STORM_SPEED*dt)
	storm.x=at.x;storm.y=at.y;storm.life=float(storm.life)-dt;storm.tick=float(storm.tick)-dt
	if float(storm.tick)<=0:
		storm.tick=STORM_TICK
		area_damage(u,at,STORM_RADIUS*u.combat_scale(),UnitStatTable.raw(u,&"ult"),40,{"dmg":&"ult","critical":false,"frost_stacks":STORM_STACKS})
		for e in u.enemies(false):
			if e.alive and not e.unavailable() and e.position.distance_to(at)<=STORM_RADIUS*u.combat_scale()+22*e.combat_scale():e.set_state("slowTime",maxf(e.state_value("slowTime"),STORM_SLOW))
	if float(storm.life)<=0:u.character_specific_state.erase("storm")
func release_ultimate(u,a,_dt: float) -> bool:
	var angle: float=float(a.angle);var start: Vector2=u.position+Vector2.from_angle(angle)*70*u.combat_scale()
	u.character_specific_state["storm"]={"x":start.x,"y":start.y,"angle":angle,"life":STORM_LIFE,"tick":0.0}
	return true
func ultimate_danger(u,observer,a: Dictionary) -> bool:
	var dir: Vector2=Vector2.from_angle(float(a.get("angle",0)));var offset: Vector2=observer.position-u.position
	return offset.dot(dir)>0 and absf(offset.cross(dir))<STORM_RADIUS+30
func cast_area(u,a: Dictionary) -> Dictionary:
	var dir: Vector2=Vector2.from_angle(float(a.get("angle",0)))
	return {"shape":"path","from":CharacterPersistence.point(u.position),"to":CharacterPersistence.point(u.position+dir*STORM_SPEED*STORM_LIFE),"radius":STORM_RADIUS*u.combat_scale()}
