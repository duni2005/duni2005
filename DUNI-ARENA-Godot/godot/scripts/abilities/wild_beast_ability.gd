extends CharacterAbility
## 야생의 신수 (the 야생 synergy's summon, SynergyCatalog.summon_beast): bites what is in front of it.
## 야생의 포효 every ROAR_EVERY s heals allies within ROAR_RADIUS by ROAR_HEAL (per step) of their max
## HP. Ultimate 신수의 돌진: leaps onto its target and slams everyone within SLAM_RADIUS, pushing them
## away. With no other unit of its side left standing it goes back to the forest.
## 유대: BOND of the damage it deals heals the living 야생 units, split evenly.
const BOND: float = .10
const ROAR_EVERY: float = 7.0
const ROAR_RADIUS: float = 230.0
const ROAR_HEAL = [.03, .045, .06]
const SLAM_RADIUS: float = 150.0
const SLAM_PUSH: float = 420.0

func tick(u,dt: float) -> void:
	if not u.alive:return
	if not u.battle.units.any(func(v):return v.alive and v.team==u.team and not v.data.type_id in CharacterCatalog.SUMMON_TYPES):
		u.set_state("beastGone",1.0);u.battle.emit_combat_event(&"beast_fade",u.position,{"actor_id":u.battle_id})
		u.invincible_remaining=0;u.receive_damage(u.current_hp+u.shield_hp+1,null);return
	u.set_state("beastRoar",u.state_value("beastRoar")+dt)
	if u.state_value("beastRoar")>=ROAR_EVERY:
		u.set_state("beastRoar",0.0)
		var share: float=ROAR_HEAL[clampi(int(u.state_value("beastStep")),1,3)-1]
		for v in u.battle.units:
			if v.alive and v.team==u.team and v.position.distance_to(u.position)<=ROAR_RADIUS:restore_hp(v,v.max_hp*share,u)
		u.battle.emit_combat_event(&"beast_roar",u.position,{"actor_id":u.battle_id,"radius":ROAR_RADIUS})
func dealt_damage(u,_target,actual: float,_options: Dictionary) -> void:
	var wild: Array=u.battle.units.filter(func(v):return v.alive and v.team==u.team and SynergyCatalog.WILD in SynergyCatalog.of(v.data.type_id))
	for v in wild:restore_hp(v,actual*BOND/wild.size(),u)
func release_ultimate(u,a: Dictionary,_dt: float) -> bool:
	var target=ultimate_target(u)
	var at: Vector2=target.position if target!=null else u.position+Vector2.from_angle(float(a.get("angle",0)))*120
	var from: Vector2=u.position
	u.position=MovementController.clamp_position(at-(at-u.position).normalized()*30)
	u.battle.emit_combat_event(&"beast_slam",u.position,{"actor_id":u.battle_id,"radius":SLAM_RADIUS,"from":CharacterPersistence.point(from)})
	area_damage(u,u.position,SLAM_RADIUS,UnitStatTable.raw(u,&"ult_slam"),SLAM_PUSH,{"dmg":&"ult_slam","ultimate":true})
	return true
## Bigger at the higher steps; it arrives with a howl.
func on_spawn(u) -> void:
	var step: int=clampi(int(u.state_value("beastStep")),1,3)
	u.base_body_scale*=[1.0,1.2,1.4][step-1]
	u.battle.emit_combat_event(&"beast_summon",u.position,{"actor_id":u.battle_id,"step":step})
