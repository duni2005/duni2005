class_name RadishAbility
extends CharacterAbility
## 무 (일반, 몬스터 · 동료 · 활력; 고정 · 물리 탱커). It holds no weapon.
## Passive 신선한 무: it never walks (base move speed 0) and is rooted (no knockback or pulls, as
## 감시탑); every point of move speed it gets (items, levels) becomes SPEED_ATTACK attack.
## Basic 파고들기 (slow): it digs into the ground, out of sight and untouchable, tunnels to the spot
## with the most enemies and bursts out: area damage (physical · area) and 도발 TAUNT_TIME s on every
## enemy it hit.
## Ultimate 광합성: SUN_TIME s in the sun: no basic attacks, damage taken -SUN_GUARD, and every second
## it heals SUN_HEAL + SUN_LEVEL per level + SUN_MAGIC of its magic damage.
## State: mooCd (s to the next dig), mooUnder (underground: it sinks SINK s, tunnels, churns CHURN s
## under the spot), mooClock (s since the dig), mooArrive (mooClock when it got there), mooX / mooY
## (where it bursts out), mooRise (s of the jump out of the ground, looks only), mooSun (광합성 s left), mooTick (s to the next heal), mooDigs.
const SPEED_ATTACK: float = .006
const SINK: float = .45
const CHURN: float = .25
const RISE: float = .3
const SPEED: float = 420
const MAX_TUNNEL: float = 2.2
const POP_RADIUS: float = 120
const TAUNT_TIME: float = 3.0
const SUN_TIME: float = 5.0
const SUN_GUARD: float = .8
const SUN_HEAL: float = 5
const SUN_LEVEL: float = 5
const SUN_MAGIC: float = .05

static func under(u) -> bool:return u.state_value("mooUnder")>0
static func sunning(u) -> bool:return u.state_value("mooSun")>0
## 신선한 무: attack from the move speed it got (its base is 0).
static func speed_attack(u) -> float:return 1+SPEED_ATTACK*maxf(0,u.combat_stats.speed if u.combat_stats!=null else 0.0)
static func heal_per_second(u) -> float:
	var level: float=maxf(1,u.combat_stats.level) if u.combat_stats!=null else 1.0
	return SUN_HEAL+SUN_LEVEL*level+UnitStatTable.damage_stat(u,&"magic")*SUN_MAGIC

func on_spawn(u) -> void:
	u.set_state("mooCd",.6)
	if u.combat_stats!=null:ItemEffects._own(u).immovable=true
func attack_factor(u) -> float:return speed_attack(u)
func can_attack(_u,_target) -> bool:return false
func locked(u) -> bool:return super(u) or under(u)
## It never walks: only its tunnel moves it.
func modify_movement(u,_t,_dt: float) -> bool:
	u.velocity=Vector2.ZERO;return true
func can_ultimate(u,_t) -> bool:return not under(u) and not sunning(u)
func can_cast(u) -> bool:return not under(u)
func defensive_ultimate() -> bool:return true
func ultimate_target(u):return u
func incoming_factor(u,_source,_options) -> float:return 1-SUN_GUARD if sunning(u) else 1.0

## Runs every step, also underground (an unavailable unit skips tick).
func passive_tick(u,dt: float) -> void:
	if not u.alive:return
	if u.state_value("mooRise")>0:u.set_state("mooRise",maxf(0,u.state_value("mooRise")-dt))
	if under(u):_tunnel(u,dt);return
	if sunning(u):_sun(u,dt);return
	if not u.battle.started or u.stun_remaining>0:return
	u.set_state("mooCd",maxf(0,u.state_value("mooCd")-dt))
	if u.state_value("mooCd")<=0 and u.enemies(false).any(func(e):return e.alive and not e.unavailable()):dig(u)

## Two 무 never end up on top of each other (neither walks, so nothing would part them): the spot
## steps off every other 무 above ground until their bodies only touch.
static func clear_spot(u,at: Vector2) -> Vector2:
	for pass_no in range(3):
		var moved: bool=false
		for o in u.battle.units:
			if o==u or not o.alive or o.data.type_id!=CharacterCatalog.RADISH or under(o):continue
			var need: float=24*(u.combat_scale()+o.combat_scale())+2;var gap: Vector2=at-o.position
			if gap.length()>=need:continue
			var away: Vector2=gap.normalized() if gap.length()>.5 else Vector2.from_angle(PI*.5*(u.battle_id%4))
			at=MovementController.clamp_position(o.position+away*need);moved=true
		if not moved:break
	return at

func dig(u) -> void:
	var to: Vector2=clear_spot(u,ChansolAbility.group_spot(u,POP_RADIUS))
	u.set_state("mooUnder",1.0);u.set_state("mooClock",0.0);u.set_state("mooArrive",0.0);u.set_state("mooX",to.x);u.set_state("mooY",to.y)
	u.set_state("mooFromX",u.position.x);u.set_state("mooFromY",u.position.y)
	u.combat.cancel(u);u.knockback_velocity=Vector2.ZERO
	u.battle.emit_combat_event(&"moo_dig",u.position,{"actor_id":u.battle_id})

func _tunnel(u,dt: float) -> void:
	var clock: float=u.state_value("mooClock")+dt;u.set_state("mooClock",clock)
	u.velocity=Vector2.ZERO;u.knockback_velocity=Vector2.ZERO;u.invincible_remaining=maxf(u.invincible_remaining,.1)
	if clock<SINK:return
	# Under the spot it churns the earth a moment, then bursts out.
	var arrive: float=u.state_value("mooArrive")
	if arrive>0:
		if clock-arrive>=CHURN:_pop(u)
		return
	# Along a fixed line underground, whatever bumps into it up here.
	var from:=Vector2(u.state_value("mooFromX"),u.state_value("mooFromY"));var to:=Vector2(u.state_value("mooX"),u.state_value("mooY"))
	u.position=MovementController.clamp_position(from.move_toward(to,SPEED*(clock-SINK)))
	if u.position.distance_to(to)<2 or clock>=SINK+MAX_TUNNEL:
		u.set_state("mooArrive",clock);u.battle.emit_combat_event(&"moo_churn",u.position,{"actor_id":u.battle_id})

func _pop(u) -> void:
	u.set_state("mooUnder",0.0);u.set_state("mooRise",RISE);u.invincible_remaining=minf(u.invincible_remaining,.1)
	u.position=clear_spot(u,u.position)
	var at: Vector2=u.position;var reach: float=POP_RADIUS*u.combat_scale()
	var hit: Array=u.enemies(false).filter(func(e):return e.alive and not e.unavailable() and at.distance_to(e.position)<=reach+24*e.combat_scale())
	u.battle.emit_combat_event(&"moo_pop",at,{"actor_id":u.battle_id,"radius":reach})
	var serial: int=int(u.state_value("mooDigs"))+1;u.set_state("mooDigs",float(serial))
	for e in hit:
		u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","impulse":240,"angle":(e.position-at).angle(),"attack_origin":at,"visible_hazard":true,"attack_token":"moo%d:%d:%d"%[u.battle_id,serial,e.battle_id]})
	if not u.battle.field_objects.is_empty():FieldObjects.area(u.battle,at,reach)
	# 도발: every enemy it hit goes for it alone.
	var id: String=u.source_member_id if not u.source_member_id.is_empty() else u.actor_id()
	for e in hit:
		if not e.alive:continue
		e.taunted_member_id=id;e.taunted_until=u.battle.clock.elapsed+TAUNT_TIME;e.target=u
	u.set_state("mooCd",u.data.attack_interval/maxf(.1,EquipmentCombatEffects.attack_speed(u)))

func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	u.set_state("mooSun",SUN_TIME);u.set_state("mooTick",1.0)
	u.battle.emit_combat_event(&"moo_sun",u.position,{"actor_id":u.battle_id,"time":SUN_TIME})
	return true
func _sun(u,dt: float) -> void:
	u.set_state("mooSun",maxf(0,u.state_value("mooSun")-dt))
	var tick: float=u.state_value("mooTick")-dt
	if tick<=0:
		tick+=1.0;var healed: float=restore_hp(u,heal_per_second(u),u)
		if healed>0:u.battle.emit_combat_event(&"moo_heal",u.position,{"actor_id":u.battle_id})
	u.set_state("mooTick",tick)
func debug_state(u) -> String:return "cd:%.2f under:%d sun:%.2f digs:%d"%[u.state_value("mooCd"),int(u.state_value("mooUnder")),u.state_value("mooSun"),int(u.state_value("mooDigs"))]
