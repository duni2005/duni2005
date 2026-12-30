extends CharacterAbility
## 굴절.
## Passive 거울 너머: at the start of battle swaps places with the farthest enemy, which is stunned
## for SWAP_STUN seconds, and turns 은신 for HIDE_TIME seconds.
## Basic 프리즘 섬광: a strong light shot (magic · light · projectile) that adds 고정 피해 of
## FIXED_SHARE of the target's max HP (ignores 방어력 · 물리 방어 · 마법 방어).
## Ultimate 전이: moves next to the farthest enemy, stuns it for WARP_STUN seconds and turns 은신
## for HIDE_TIME seconds.
const SWAP_STUN: float = 2
const WARP_STUN: float = 2
const HIDE_TIME: float = 3
const FIXED_SHARE: float = .05
## The gauge fills by damage over its own (very low) HP: slowed so 전이 comes about as often as
## other units' ultimates.
const CHARGE_RATE: float = .25
func charge_rate(_u) -> float:return CHARGE_RATE
## How long the swap / warp beam shows (refractFx).
const FX_TIME: float = .8

func farthest(u):
	var best=null;var d: float=-1
	for e in u.enemies(false):
		if e.unavailable():continue
		var dist: float=u.position.distance_to(e.position)
		if dist>d:d=dist;best=e
	return best
## 은신 for 굴절 itself (its tick keeps it in step with shadowTime; a mimicking 앵무새 only warps).
func hide(u) -> void:
	if u.data.type_id!=28:return
	u.set_state("shadowTime",maxf(u.state_value("shadowTime"),HIDE_TIME));u.hidden_from_enemies=true
func _beam(u,from: Vector2,target) -> void:
	for v in [u,target]:v.velocity=Vector2.ZERO;v.knockback_velocity=Vector2.ZERO
	u.character_specific_state["refractFrom"]=CharacterPersistence.point(from)
	u.set_state("refractFx",FX_TIME)
	u.battle.emit_combat_event(&"refract_warp",u.position,{"actor_id":u.battle_id,"from":CharacterPersistence.point(from)})
func tick(u,_dt: float) -> void:
	if u.state_value("refractOpened")<=0 and u.battle.started:
		u.set_state("refractOpened",1)
		var t=farthest(u)
		if t!=null:
			var from: Vector2=u.position
			u.position=t.position;t.position=from
			_beam(u,from,t);StatusController.stun(t,SWAP_STUN);hide(u)
	if u.alive:u.hidden_from_enemies=u.state_value("shadowTime")>0
func release_basic(u) -> void:
	shoot(u,u.combat.aim_angle,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","kind":"prism","speed":900,"radius":22,"impulse":300})
func dealt_damage(u,target,_actual: float,options: Dictionary) -> void:
	if options.get("dmg",&"")!=&"basic" or not target.alive:return
	u.battle.damage_resolver.resolve(u,target,ceilf(target.max_hp*FIXED_SHARE),{"dmg":&"prism_fixed","fixed":true,"critical":false,"impulse":0})
	u.battle.emit_combat_event(&"prism_hit",target.position,{"actor_id":target.battle_id})
func can_ultimate(u,_t) -> bool:return farthest(u)!=null
func ultimate_target(u):return farthest(u)
func release_ultimate(u,a: Dictionary,_dt: float) -> bool:
	var t=u.battle.find_actor(a.target)
	if t==null or not t.alive or t.unavailable():t=farthest(u)
	if t==null:return true
	var from: Vector2=u.position
	# Lands just in front of it, on the side it came from.
	var side: Vector2=(from-t.position).normalized() if from.distance_to(t.position)>1 else Vector2.LEFT
	u.position=MovementController.clamp_position(t.position+side*(48*u.combat_scale()))
	_beam(u,from,t);StatusController.stun(t,WARP_STUN);hide(u)
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
