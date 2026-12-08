extends CharacterAbility
## 태초의 고래 (전설, 특이점 · 야생 · 칠흑). Passive 태초의 신수: a very large body that takes two
## sortie places (DeploymentRules.places; body_scale in its .tres). 끝없는 심연: a vortex follows the whale; every ABYSS_TICK s
## it hurts the enemies inside (magic · area · vortex · dot · dark). No basic attack.
## Ultimate 태초의 폭발: for PRIME_TIME s the vortex grows to PRIME_GROWTH x, destroys the enemy
## projectiles it touches (+1 stack each) and gains one stack a second per enemy inside; then all
## stacks are spent on one blast (explosion · dark) whose radius and damage grow with them.
const ABYSS_RADIUS: float = 90
const ABYSS_TICK: float = .5
const PRIME_TIME: float = 5.0
const PRIME_GROWTH: float = 1.6
const BLAST_RADIUS: float = 150
const BLAST_PER_STACK: float = 10
const BLAST_MAX: float = 400
const BLAST_DAMAGE_PER_STACK: float = .10

func can_attack(_u,_t) -> bool:return false
static func priming(u) -> bool:return u.state_value("primeTime")>0
## The vortex radius now (board units).
static func abyss_radius(u) -> float:
	var grow: float=1.0
	if priming(u):grow=lerpf(PRIME_GROWTH,1.0,u.state_value("primeTime")/PRIME_TIME)
	return ABYSS_RADIUS*u.combat_scale()*grow
static func blast_radius(stacks: int) -> float:return minf(BLAST_MAX,BLAST_RADIUS+BLAST_PER_STACK*stacks)
func _inside(u,r: float) -> Array:
	return u.enemies(false).filter(func(e):return not e.unavailable() and e.position.distance_to(u.position)<=r+20*e.combat_scale())
func tick(u,dt: float) -> void:
	if not u.alive or u.unavailable():return
	var r: float=abyss_radius(u)
	u.set_state("abyssClock",u.state_value("abyssClock")+dt)
	if u.state_value("abyssClock")>=ABYSS_TICK:
		u.set_state("abyssClock",0.0)
		var inside: Array=_inside(u,r)
		if not inside.is_empty():u.battle.emit_combat_event(&"abyss_pulse",u.position,{"actor_id":u.battle_id,"radius":r})
		for e in inside:
			u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"abyss"),{"dmg":&"abyss","critical":true,"impulse":40,"angle":(u.position-e.position).angle(),"attack_origin":u.position})
	if not priming(u):return
	for p in u.battle.projectiles:
		if not p.live or not is_instance_valid(p.source) or p.source.team==u.team or p.position.distance_to(u.position)>r:continue
		p.live=false;u.set_state("primeStacks",u.state_value("primeStacks")+1)
		u.battle.emit_combat_event(&"abyss_eat",p.position,{"actor_id":u.battle_id})
	u.set_state("primeClock",u.state_value("primeClock")+dt)
	if u.state_value("primeClock")>=1.0:
		u.set_state("primeClock",u.state_value("primeClock")-1.0)
		u.set_state("primeStacks",u.state_value("primeStacks")+_inside(u,r).size())
	u.set_state("primeTime",maxf(0,u.state_value("primeTime")-dt))
	if not priming(u):_blast(u)
func _blast(u) -> void:
	var stacks: int=int(u.state_value("primeStacks"));var radius: float=blast_radius(stacks)
	u.set_state("primeStacks",0.0);u.set_state("primeClock",0.0)
	u.battle.emit_combat_event(&"primal_blast",u.position,{"actor_id":u.battle_id,"radius":radius,"stacks":stacks})
	area_damage(u,u.position,radius,UnitStatTable.raw(u,&"ult")*(1+BLAST_DAMAGE_PER_STACK*stacks),260,{"dmg":&"ult","ultimate":true})
func can_ultimate(u,t) -> bool:return t!=null and not priming(u) and u.position.distance_to(t.position)<ABYSS_RADIUS*PRIME_GROWTH*u.combat_scale()
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	u.set_state("primeTime",PRIME_TIME);u.set_state("primeStacks",0.0);u.set_state("primeClock",0.0)
	u.battle.emit_combat_event(&"primal_prime",u.position,{"actor_id":u.battle_id})
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
