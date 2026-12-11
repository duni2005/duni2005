extends CharacterAbility
## 죄수 사냥꾼 (영웅, 환상 · 집행자 · 사수).
## Basic 칼날 부메랑: a blade boomerang that runs through enemies (physical · vortex · area ·
## projectile · bleed); after RANGE, or on reaching a wall or a structure, it flies back to the
## thrower and can hit each enemy once going out and once coming back. Every hit adds a 칼날상처
## stack (two on a critical hit); at WOUND_MAX stacks they are spent for an extra hit (physical ·
## bleed) and WOUND_BLEED bleed stacks (ProjectileRules.boomerang_turn turns it at walls).
## Ultimate 죄수 표식: a wave over MARK_RADIUS marks every enemy in it for MARK_TIME s; a marked
## enemy takes an extra hit (physical) every time it gets 칼날상처.
const RANGE: float = 340
const SPEED: float = 560
const WOUND_MAX: int = 4
const WOUND_BLEED: int = 4
const MARK_TIME: float = 8
const MARK_RADIUS: float = 360

func release_basic(u) -> void:
	var p=shoot(u,u.combat.aim_angle,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","kind":"bladeBoomerang","speed":SPEED,"radius":22,"life":6.0,"offset":28,"piercing":true,"impulse":60})
	p.metadata["phase"]="out";p.metadata["ox"]=p.position.x;p.metadata["oy"]=p.position.y
## Out to RANGE, then home in on the thrower; caught (gone) when it gets back.
func projectile_tick(u,_dt: float) -> void:
	for p in u.battle.projectiles:
		if p.source!=u or not p.live or p.kind!="bladeBoomerang":continue
		if not u.alive:p.live=false;p.attack_instance.life=0;continue
		p.lifetime=maxf(p.lifetime,1.0)
		if String(p.metadata.get("phase",""))=="out":
			if p.position.distance_to(Vector2(float(p.metadata.ox),float(p.metadata.oy)))>=RANGE*u.combat_scale():ProjectileRules.boomerang_turn(p)
			continue
		var to: Vector2=u.position-p.position
		if to.length()<26*u.combat_scale():p.live=false;p.attack_instance.life=0;continue
		p.velocity=to.normalized()*SPEED
func projectile_hit(u,p,target) -> bool:
	if p.kind!="bladeBoomerang":return false
	var out: DamageOutcome=u.battle.damage_resolver.resolve(u,target,p.damage,p.attack_instance.options(target.position-p.velocity*.08).merged({"melee":false,"angle":p.velocity.angle()},true))
	if target.alive and not out.avoided and not out.parried:wound(u,target,2 if out.critical else 1)
	return true
## Adds `stacks` 칼날상처; a 죄수 표식 target takes its extra hit first; WOUND_MAX bursts.
func wound(u,t,stacks: int) -> void:
	if t.state_value("prisonMarkUntil")>u.battle.clock.elapsed:
		u.battle.damage_resolver.resolve(u,t,UnitStatTable.raw(u,&"mark"),{"dmg":&"mark","critical":false,"impulse":0,"attack_origin":t.position})
		u.battle.emit_combat_event(&"prison_mark_hit",t.position,{"actor_id":t.battle_id})
	if not t.alive:return
	var total: int=int(t.state_value("bladeWounds"))+stacks
	if total>=WOUND_MAX:
		total-=WOUND_MAX
		u.battle.damage_resolver.resolve(u,t,UnitStatTable.raw(u,&"wound"),{"dmg":&"wound","critical":false,"impulse":0,"attack_origin":t.position})
		ElementEffects.add_bleed(t,WOUND_BLEED)
		u.battle.emit_combat_event(&"blade_wound_burst",t.position,{"actor_id":t.battle_id})
	if t.alive:t.set_state("bladeWounds",total)
func can_ultimate(u,_t) -> bool:return u.enemies().any(func(e):return u.position.distance_to(e.position)<MARK_RADIUS*u.combat_scale())
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	var r: float=MARK_RADIUS*u.combat_scale()
	u.battle.emit_combat_event(&"prison_wave",u.position,{"actor_id":u.battle_id,"radius":r})
	for e in u.enemies(false):
		if not e.alive or e.unavailable() or u.position.distance_to(e.position)>r+22*e.combat_scale():continue
		e.set_state("prisonMarkUntil",u.battle.clock.elapsed+MARK_TIME)
		u.battle.emit_combat_event(&"prison_mark",e.position,{"actor_id":e.battle_id})
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
