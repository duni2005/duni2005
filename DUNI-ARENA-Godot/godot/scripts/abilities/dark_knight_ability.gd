extends CharacterAbility
## 암흑기사 (희귀, 검투사 · 파멸자). Basic 암흑검술: a two-hit combo, a sword swing then a big
## swing (physical · melee). Ultimate 저지: leaps at the nearest enemy (an armed one in reach first) and stabs it (physical ·
## targeting · melee); a weapon holder drops its weapon (놓침, WeaponDrop).
const LEAP_SPEED: float = 1400
const LEAP_TIME: float = .45

func after_recovery(u) -> void:
	if int(u.combat.attack_metadata.get("combo",0))>=1:return
	u.combat.attack_metadata.combo=1;u.combat.active_profile=next_profile(u)
	u.combat.phase_time=0;u.combat_state=CombatController.State.WINDUP;u.combat.attack_serial+=1
func next_profile(u) -> AttackData:
	var p: AttackData=u.data.attack_profile.duplicate();p.windup=.3;p.active=.2;p.reach=150;p.cone=2.2;p.impulse=320;return p
func release_basic(u) -> void:
	var key: StringName=&"basic_2" if int(u.combat.attack_metadata.get("combo",0))==1 else &"basic"
	melee(u,UnitStatTable.raw(u,key),{"dmg":key})
## An enemy holding a weapon within the leap comes first (it can be made to drop it).
func ultimate_target(u):
	var open: Array=u.enemies().filter(func(e):return e.alive and not e.unavailable())
	var armed: Array=open.filter(func(e):return WeaponDrop.holds_weapon(e) and not WeaponDrop.lost(e) and u.position.distance_to(e.position)<420*u.combat_scale())
	return nearest(u,armed if not armed.is_empty() else open)
func can_ultimate(u,t) -> bool:return t!=null and u.position.distance_to(t.position)<420*u.combat_scale()
func release_ultimate(u,a: Dictionary,dt: float) -> bool:
	if not a.has("target"):
		var first=ultimate_target(u)
		if first==null:return true
		a["target"]=first.actor_id();a["clock"]=0.0
		u.battle.emit_combat_event(&"knight_leap",u.position,{"actor_id":u.battle_id})
	var t=u.battle.find_actor(String(a.target))
	if t==null or not t.alive:return true
	u.velocity=Vector2.ZERO;a["clock"]=float(a.get("clock",0.0))+dt
	var arrived: bool=dash_to(u,t.position,LEAP_SPEED,dt,(26+18*t.combat_scale())*u.combat_scale())
	u.facing=(t.position-u.position).angle()
	if not arrived and float(a.clock)<LEAP_TIME:return false
	u.battle.damage_resolver.resolve(u,t,UnitStatTable.raw(u,&"ult"),{"dmg":&"ult","critical":true,"impulse":260,"angle":u.facing,"attack_origin":u.position,"attack_token":"%s:check%d"%[u.actor_id(),u.ultimate.serial]})
	u.battle.emit_combat_event(&"knight_stab",t.position,{"actor_id":u.battle_id})
	if t.alive and not t.unavailable():WeaponDrop.drop(t,u)
	return true
func ultimate_danger(u,observer,_a: Dictionary) -> bool:return observer.position.distance_to(u.position)<200*u.combat_scale()
