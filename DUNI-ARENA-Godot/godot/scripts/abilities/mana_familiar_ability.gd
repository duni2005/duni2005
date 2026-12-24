extends CharacterAbility
## 마나 소환수 (소서러's summon, 대치형). Basic 마나 투사체 (very slow; magic · projectile · 소환수), at
## its sorcerer's attack speed. After SHOTS shots it flies at the nearest enemy (DIVE_SPEED) and
## bursts there: 충격파 (magic · area · 소환수) on every enemy within SHOCK_RADIUS, then it is gone.
## It fades too when no non-summon unit of its side is left.
const SHOTS: int = 5
const DIVE_SPEED: float = 560
const SHOCK_RADIUS: float = 120
## Flying this long without reaching anyone, it bursts where it is.
const DIVE_TIME: float = 2.5

func on_spawn(u) -> void:
	u.battle.emit_combat_event(&"familiar_spawn",u.position,{"actor_id":u.battle_id})
static func sorcerer(u):return u.battle.find_actor(String(u.character_specific_state.get("summoner","")))
static func diving(u) -> bool:return u.state_value("manaDive")>0
## The sorcerer's attack speed (its own rate and its whole attack speed stat), not the summon's.
func attack_rate(u) -> float:
	var s=sorcerer(u)
	if s==null or not s.alive:return 1.0
	return s.ability.attack_rate(s)*EquipmentCombatEffects.attack_speed(s)/maxf(.2,EquipmentCombatEffects.attack_speed(u))
func tick(u,_dt: float) -> void:
	if not u.alive:return
	if not u.battle.units.any(func(v):return v.alive and v.team==u.team and not v.data.type_id in CharacterCatalog.SUMMON_TYPES):
		_vanish(u,&"familiar_fade")
func can_attack(u,_t) -> bool:return not diving(u)
func release_basic(u) -> void:
	shoot(u,u.combat.aim_angle,UnitStatTable.raw(u,&"basic"),{"kind":"manaBolt","dmg":&"basic","speed":u.data.attack_profile.projectile_speed,"radius":18,"life":u.data.attack_profile.projectile_lifetime})
	u.set_state("manaShots",u.state_value("manaShots")+1)
	if u.state_value("manaShots")>=SHOTS:
		u.set_state("manaDive",DIVE_TIME)
		u.battle.emit_combat_event(&"familiar_dive",u.position,{"actor_id":u.battle_id})
## After the fifth shot: flies at the nearest enemy and bursts on reaching it.
func modify_movement(u,_target,dt: float) -> bool:
	if not diving(u):return false
	u.set_state("manaDive",u.state_value("manaDive")-dt)
	var foe=u.nearest_enemy()
	var arrived: bool=foe==null or dash_to(u,foe.position,DIVE_SPEED,dt,24*u.combat_scale())
	if arrived or u.state_value("manaDive")<=0:_burst(u)
	return true
func _burst(u) -> void:
	if not u.alive:return
	area_damage(u,u.position,SHOCK_RADIUS,UnitStatTable.raw(u,&"shock"),260,{"dmg":&"shock","critical":false})
	u.battle.emit_combat_event(&"familiar_burst",u.position,{"actor_id":u.battle_id,"radius":SHOCK_RADIUS})
	_vanish(u,&"")
func _vanish(u,event: StringName) -> void:
	if event!=&"":u.battle.emit_combat_event(event,u.position,{"actor_id":u.battle_id})
	u.set_state("manaDive",0.0);u.invincible_remaining=0;u.receive_damage(u.current_hp+u.shield_hp+1,null)
func can_ultimate(_u,_t) -> bool:return false
