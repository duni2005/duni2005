extends CharacterAbility
## 두비두밤. Passive 방어 태세: each 수호 스택 also raises 물리 · 마법 방어력 by GUARD_RESIST of its own.
## Ultimate 강타: hits harder by ULT_RESIST per point of 물리 + 마법 방어력, and its sword wave
## (wider, WAVE_RADIUS) flies to the edge of the map.
const GUARD_RESIST: float = .15
const ULT_RESIST: float = .004
const WAVE_SPEED: float = 640
const WAVE_RADIUS: float = 64
func extra_resist(u,kind: StringName) -> float:
	var stats: UnitCombatStats=u.combat_stats
	if stats==null or u.state_value("guardStacks")<=0:return 0
	return (stats.physical_defense if kind==&"physical" else stats.magic_defense)*GUARD_RESIST*u.state_value("guardStacks")
static func resist_factor(u) -> float:
	var stats: UnitCombatStats=u.combat_stats
	if stats==null:return 1
	return 1+ULT_RESIST*maxf(0,stats.physical_defense+stats.magic_defense)
func can_attack(u,_t) -> bool:return u.lost_sword.is_empty()
func profile(u) -> AttackData:
	var p: AttackData=super.profile(u);var boost: float=1+u.state_value("guardStacks")*.06;p.reach*=boost;return p
func on_attack_start(u) -> void:u.combat.attack_metadata.boost=1+u.state_value("guardStacks")*.06;u.set_state("guardStacks",0)
func movement_rate(u) -> float:return 1+u.state_value("guardStacks")*.15
func on_damage(u,_actual: float,options: Dictionary) -> void:
	if not u.alive or u.stun_remaining>0 or options.get("parry_recoil",false) or options.get("clash_recoil",false) or options.get("mirror_shard",false):return
	if u.state_value("guardRemaining")>0:u.set_state("guardStacks",u.state_value("guardStacks")+1)
	elif u.character_specific_state.get("guardReady",true) and u.ultimate.cast.is_empty():
		u.set_state("guardRemaining",4);u.set_state("guardReady",false);u.set_state("guardStacks",u.state_value("guardStacks")+1);u.guard_anchor=u.position;u.combat.cancel(u);u.ultimate.cast.clear();u.knockback_velocity=Vector2.ZERO
## The dropped greatsword flies, lands and is picked up like any 놓침 weapon (WeaponDrop).
func release_basic(u) -> void:
	u.set_state("guardReady",true)
	if u.battle.rng.randf()<.15:
		var angle: float=u.battle.rng.randf_range(-PI,PI);var dir: Vector2=Vector2.from_angle(angle)*480
		u.lost_sword={"point":CharacterPersistence.point(u.position),"vx":dir.x,"vy":dir.y,"flight":.6,"rotation":angle,"sizeBoost":u.combat.attack_metadata.get("boost",1),"scale":u.combat_scale()};return
	melee(u,UnitStatTable.raw(u,&"basic")*float(u.combat.attack_metadata.get("boost",1)),{"dmg":&"basic"});u.knockback_velocity+=Vector2.from_angle(u.combat.aim_angle)*140
func can_ultimate(u,t) -> bool:return t!=null and u.lost_sword.is_empty() and (u.position.distance_to(t.position)<430 or u.state_value("ultReadyAge")>4)
func release_ultimate(u,a,_dt: float) -> bool:
	u.combat.aim_angle=a.angle;var k: float=resist_factor(u)
	melee(u,UnitStatTable.raw(u,&"ult_slash")*k,{"dmg":&"ult_slash","reach":190,"cone":.7,"active":.25,"impulse":500,"independent":true})
	u.battle.emit_combat_event(&"great_slash",u.position,{"actor_id":u.battle_id,"angle":a.angle,"reach":190*u.combat_scale()})
	# The wave flies on to the far edge of the map.
	var span: float=ArenaMap.side*1.5
	shoot(u,a.angle,UnitStatTable.raw(u,&"ult_wave")*k,{"dmg":&"ult_wave","kind":"greatImpact","speed":WAVE_SPEED,"radius":WAVE_RADIUS,"life":span/WAVE_SPEED,"offset":48,"piercing":true,"ultimate":true,"impulse":540});return true
func can_cast(u) -> bool:return u.lost_sword.is_empty()
func debug_state(u) -> String:return " / ".join(["guardStacks", "guardRemaining"].map(func(k):return k+":"+str(u.character_specific_state.get(k,0))))
