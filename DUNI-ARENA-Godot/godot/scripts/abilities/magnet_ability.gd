extends CharacterAbility
## 자석: fires small current orbs. Ultimate shocks the two enemies farthest apart from each other, marks them N and S,
## and they snap together at speed (hurting enemies in the way), then stay stuck for 10 seconds,
## each also taking 10% of the damage its partner takes.
const LINK_TIME: float = 10
func release_basic(u) -> void:
	shoot(u,u.combat.aim_angle,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","kind":"magic","speed":420,"radius":18,"impulse":150})
func free_enemies(u) -> Array:
	return u.enemies(false).filter(func(e):return not e.unavailable() and e.state_value("magnetTime")<=0)
func can_ultimate(u,_t) -> bool:return free_enemies(u).size()>=2
func release_ultimate(u,_a,_dt: float) -> bool:
	var pool: Array=free_enemies(u)
	if pool.size()<2:return true
	# The two enemies farthest apart from each other are dragged across the field toward each other.
	var first=pool[0];var second=pool[1];var widest: float=-1
	for i in range(pool.size()):
		for j in range(i+1,pool.size()):
			var d: float=pool[i].position.distance_squared_to(pool[j].position)
			if d>widest:widest=d;first=pool[i];second=pool[j]
	for e in [first,second]:
		u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"ult"),{"dmg":&"ult","critical":false,"impulse":0,"visible_hazard":true})
		e.set_state("magnetShockFx",.6)
	if first.alive and second.alive:BindingController.link(u,first,second,LINK_TIME)
	u.set_state("magnetCastFx",.7)
	u.character_specific_state["magnetTargets"]=[first.actor_id(),second.actor_id()]
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
