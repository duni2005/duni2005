class_name ChansolAbility
extends CharacterAbility
## 찬 솔 (전설, 메아리 · 인내 · 동료; 돌격형 · 물리 탱커).
## Basic 할퀴기: claws the enemy in front (physical · melee · fire).
## Passive 강림 (not in a retried room): when the battle starts it leaps up out of sight (out of
## the fight and untouchable). AWAY s later it falls very fast onto the spot with the most enemies:
## a huge blast (physical · area · fire), and every enemy it hit is 도발 for TAUNT_TIME s.
## Ultimate 화염구: a huge fireball that bursts where it hits or where it was aimed (physical ·
## projectile · area · fire). Every DESCENT_EVERY-th cast of its own (울림 casts do not count)
## it uses 강림 again once the ultimate is over.
## State: solStart / solWait (강림 waits for the opening banner), solPending (강림 after this ultimate), solAway (in the
## air), solClock (s since the leap), solX / solY (landing spot, once chosen), solCasts.
const AWAY: float = 2.0
## The landing spot is chosen (and its glow shows) MARK s before the fall.
const MARK: float = .45
const FALL: float = .22
const RISE: float = .3
const BLAST_RADIUS: float = 190
const TAUNT_TIME: float = 4.0
const DESCENT_EVERY: int = 4
const BALL_SPEED: float = 640
const BURST_RADIUS: float = 120

static func away(u) -> bool:return u.state_value("solAway")>0
static func total() -> float:return AWAY+FALL
func locked(u) -> bool:return super(u) or away(u)
func modify_movement(u,_t,_dt: float) -> bool:return away(u)
func can_ultimate(u,t) -> bool:return t!=null and not away(u) and u.state_value("solPending")<=0
func can_cast(u) -> bool:return not away(u)

## Runs every step, also while it is in the air (an unavailable unit skips tick).
func passive_tick(u,dt: float) -> void:
	if not u.alive:return
	if away(u):_fly(u,dt);return
	if not u.battle.started or u.stun_remaining>0:return
	# The battle's opening banner first (SynergyCatalog.SUPPRESS_DELAY, as for 강탈).
	if u.state_value("solStart")>0:
		u.set_state("solWait",u.state_value("solWait")+dt)
		if u.state_value("solWait")>=SynergyCatalog.SUPPRESS_DELAY:leap(u)
	elif u.state_value("solPending")>0 and u.ultimate.cast.is_empty():leap(u)

func leap(u) -> void:
	u.set_state("solStart",0.0);u.set_state("solPending",0.0)
	u.set_state("solAway",1.0);u.set_state("solClock",0.0);u.character_specific_state.erase("solX");u.character_specific_state.erase("solY")
	u.invincible_remaining=maxf(u.invincible_remaining,total()+.1);u.combat.cancel(u);u.velocity=Vector2.ZERO;u.knockback_velocity=Vector2.ZERO
	u.battle.emit_combat_event(&"sol_rise",u.position,{"actor_id":u.battle_id})

func _fly(u,dt: float) -> void:
	var clock: float=u.state_value("solClock")+dt;u.set_state("solClock",clock)
	u.velocity=Vector2.ZERO;u.knockback_velocity=Vector2.ZERO
	if clock>=AWAY-MARK and not u.character_specific_state.has("solX"):
		var to: Vector2=landing(u)
		u.set_state("solX",to.x);u.set_state("solY",to.y);u.position=to
		u.battle.emit_combat_event(&"sol_mark",to,{"actor_id":u.battle_id,"radius":BLAST_RADIUS*u.combat_scale(),"time":MARK+FALL})
	if clock>=total():_land(u)

## The spot with the most enemies: the middle of the biggest group that fits in the blast.
static func landing(u) -> Vector2:return group_spot(u,BLAST_RADIUS)
## The middle of the biggest group of enemies that fits in `radius` (무's 파고들기 too).
static func group_spot(u,radius: float) -> Vector2:
	var foes: Array=u.enemies(false).filter(func(e):return e.alive and not e.unavailable())
	if foes.is_empty():return u.position
	var reach: float=radius*u.combat_scale();var best: Array=[];var best_score: float=-1
	for e in foes:
		var group: Array=foes.filter(func(f):return f.position.distance_to(e.position)<=reach*.9)
		var score: float=group.size()-e.position.distance_to(u.position)*.0005
		if score>best_score:best_score=score;best=group
	var middle: Vector2=Vector2.ZERO
	for e in best:middle+=e.position
	return MovementController.clamp_position(middle/best.size())

func _land(u) -> void:
	u.set_state("solAway",0.0);u.set_state("solClock",0.0);u.invincible_remaining=minf(u.invincible_remaining,.15)
	var at: Vector2=u.position;var reach: float=BLAST_RADIUS*u.combat_scale()
	var hit: Array=u.enemies(false).filter(func(e):return e.alive and not e.unavailable() and at.distance_to(e.position)<=reach+24*e.combat_scale())
	u.battle.emit_combat_event(&"sol_land",at,{"actor_id":u.battle_id,"radius":reach})
	var serial: int=int(u.state_value("solLandings"))+1;u.set_state("solLandings",float(serial))
	for e in hit:
		u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"descent"),{"dmg":&"descent","impulse":320,"angle":(e.position-at).angle(),"attack_origin":at,"visible_hazard":true,"attack_token":"sol%d:%d:%d"%[u.battle_id,serial,e.battle_id]})
	if not u.battle.field_objects.is_empty():FieldObjects.area(u.battle,at,reach)
	# 도발: every enemy it hit goes for it alone.
	var id: String=u.source_member_id if not u.source_member_id.is_empty() else u.actor_id()
	for e in hit:
		if not e.alive:continue
		e.taunted_member_id=id;e.taunted_until=u.battle.clock.elapsed+TAUNT_TIME;e.target=u
	u.combat.cooldown=maxf(u.combat.cooldown,.3)

## 할퀴기 leaves claw marks on what it hit (presentation only).
func melee_hit(u,attack,target,outcome) -> void:
	if target==null or not is_instance_valid(target) or outcome==null or not outcome.accepted or outcome.avoided:return
	u.battle.emit_combat_event(&"sol_claw",target.position,{"actor_id":u.battle_id,"angle":float(attack.angle),"size":66*target.combat_scale()})
func release_ultimate(u,a: Dictionary,_dt: float) -> bool:
	var aim: Vector2=CharacterPersistence.vector(a.point)
	var angle: float=(aim-u.position).angle()
	shoot(u,angle,UnitStatTable.raw(u,&"fireball"),{"dmg":&"fireball","kind":"solFireball","speed":BALL_SPEED,"radius":30,"offset":36,"life":clampf(u.position.distance_to(aim)/BALL_SPEED,.1,1.4),"impulse":260,"ultimate":true,"visual_scale":u.combat_scale()*1.3})
	u.battle.emit_combat_event(&"sol_fireball",u.position,{"actor_id":u.battle_id,"angle":angle})
	# 울림 casts do not count towards 강림.
	if not a.get("echo",false):
		var casts: int=int(u.state_value("solCasts"))+1;u.set_state("solCasts",float(casts))
		if casts%DESCENT_EVERY==0:u.set_state("solPending",1.0)
	return true
func projectile_hit(u,p,_t) -> bool:
	if p.kind!="solFireball":return false
	burst(u,p);return true
## A fireball that reaches its mark without hitting anyone bursts there.
func projectile_tick(u,dt: float) -> void:
	for p in u.battle.projectiles:
		if p.source==u and p.live and p.kind=="solFireball" and p.lifetime<=dt*1.5:burst(u,p)
func burst(u,p) -> void:
	if p.metadata.get("detonated",false):return
	p.metadata.detonated=true
	var point: Vector2=p.position;var radius: float=BURST_RADIUS*u.combat_scale()
	u.battle.emit_combat_event(&"sol_burst",point,{"actor_id":u.battle_id,"radius":radius})
	for e in u.enemies(false):
		if e.unavailable() or e.position.distance_to(point)>radius+24*e.combat_scale():continue
		u.battle.damage_resolver.resolve(u,e,p.damage,{"dmg":&"fireball","impulse":p.attack_instance.impulse,"angle":(e.position-point).angle(),"attack_origin":point,"visible_hazard":true,"hidden_launch":p.hidden_launch,"attack_token":"solball%d:%d"%[p.projectile_id,e.battle_id]})
	if not u.battle.field_objects.is_empty():FieldObjects.area(u.battle,point,radius)
	p.live=false;p.attack_instance.life=0
func cast_area(u,a: Dictionary) -> Dictionary:return {"point":a.point,"radius":BURST_RADIUS*u.combat_scale()}
func debug_state(u) -> String:return "away:%d clock:%.2f casts:%d pending:%d"%[int(u.state_value("solAway")),u.state_value("solClock"),int(u.state_value("solCasts")),int(u.state_value("solPending"))]
