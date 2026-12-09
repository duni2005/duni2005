extends CharacterAbility
## 폭풍의 기사 (전설, 태풍 · 집중). Passive 거센 바람: while it stands the enemies move GALE_SLOW slower
## (ElementEffects.move_speed); it moves faster by its wind damage % (WIND_SPEED per 1.0); its hits
## deal more the faster it is than the enemy hit (+ the speed ratio over 1, at most SPEED_BONUS_CAP).
## Basic 북풍의 검: a sword swing (physical · melee · wind). Ultimate 잔혹한 바람: a storm on the
## thickest enemy cluster (magic · vortex · wind · ice · area) pulls them to its centre and stuns
## them STUN_TIME s; SLASH_DELAY s later a frozen crescent flies that way (physical · ice · wind · area).
const GALE_SLOW: float = .85
const WIND_SPEED: float = 1.0
const SPEED_BONUS_CAP: float = 1.0
const STORM_RADIUS: float = 170
const PULL: float = .3
const STUN_TIME: float = 1.0
const SLASH_DELAY: float = .6

func movement_rate(u) -> float:return 1+WIND_SPEED*float(u.combat_stats.element_bonus.get(&"wind",0)) if u.combat_stats!=null else 1.0
static func speed_of(v) -> float:return v.move_speed*v.ability.movement_rate(v)
## 거센 바람: the bonus for being faster than `target`.
func outgoing_factor(u,target,_options: Dictionary) -> float:
	var theirs: float=speed_of(target)
	if theirs<=0:return 1+SPEED_BONUS_CAP
	return 1+clampf(speed_of(u)/theirs-1,0,SPEED_BONUS_CAP)
func can_ultimate(u,t) -> bool:return t!=null and u.position.distance_to(t.position)<520*u.combat_scale()
## The enemy with the most enemies around it.
static func cluster(u) -> Vector2:
	var best: Vector2=u.position;var most: int=-1
	for e in u.enemies():
		if e.unavailable():continue
		var n: int=u.enemies().filter(func(o):return o.position.distance_to(e.position)<=STORM_RADIUS).size()
		if n>most:most=n;best=e.position
	return best
func release_ultimate(u,a: Dictionary,dt: float) -> bool:
	u.velocity=Vector2.ZERO
	if not a.has("storm"):
		var c: Vector2=cluster(u);var r: float=STORM_RADIUS*u.combat_scale()
		a["storm"]=CharacterPersistence.point(c);a["clock"]=0.0
		u.battle.emit_combat_event(&"cruel_storm",c,{"actor_id":u.battle_id,"radius":r})
		for e in u.enemies(false):
			if e.unavailable() or e.position.distance_to(c)>r+22*e.combat_scale():continue
			u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"ult"),{"dmg":&"ult","critical":true,"impulse":0,"attack_origin":c,"attack_token":"%s:storm%d:%d"%[u.actor_id(),u.ultimate.serial,e.battle_id]})
			if not e.alive:continue
			e.position=MovementController.clamp_position(c+(e.position-c)*PULL);e.knockback_velocity=Vector2.ZERO
			StatusController.stun(e,STUN_TIME)
		u.facing=(c-u.position).angle()
		return false
	a["clock"]=float(a.clock)+dt
	if float(a.clock)<SLASH_DELAY:return false
	var at: Vector2=CharacterPersistence.vector(a.storm);var angle: float=(at-u.position).angle()
	u.facing=angle
	shoot(u,angle,UnitStatTable.raw(u,&"slash"),{"dmg":&"slash","kind":"frostCrescent","speed":520,"radius":64,"offset":46,"life":1.6,"piercing":true,"ultimate":true,"impulse":420})
	u.battle.emit_combat_event(&"frost_crescent",u.position,{"actor_id":u.battle_id,"angle":angle})
	return true
func ultimate_danger(_u,observer,a: Dictionary) -> bool:return a.has("storm") and observer.position.distance_to(CharacterPersistence.vector(a.storm))<STORM_RADIUS+80
