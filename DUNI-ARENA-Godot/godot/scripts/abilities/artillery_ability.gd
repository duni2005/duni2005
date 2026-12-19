extends CharacterAbility
## 포병 (희귀, 용병단 · 폭발!). Basic 포격: a long windup — it sets the cannon down and loads a shell
## (attack speed plays the windup faster: CombatController) — then fires. The shell flies very
## fast and bursts where it hits or where it was aimed (physical · explosion · projectile). The
## critical roll is made once per shell: a critical shell bursts CRIT_RADIUS times wider and every
## enemy in it takes a critical hit.
## Ultimate 폭격: BOMBARD_TIME seconds of critical chance +BOMBARD_CRIT and attack speed
## +BOMBARD_SPEED; while it lasts, every EXTRA_STEP of critical chance over 100% fires one more
## shell with each basic attack (at most EXTRA_MAX).
## State: bombardTime.
const BLAST_RADIUS: float = 80
const CRIT_RADIUS: float = 1.6
const SHELL_SPEED: float = 1500
const BOMBARD_TIME: float = 15
const BOMBARD_CRIT: float = .5
const BOMBARD_SPEED: float = .3
const EXTRA_STEP: float = .1
const EXTRA_MAX: int = 10
## Extra shells land around the target, up to this far from it.
const EXTRA_SCATTER: float = 70

func tick(u,dt: float) -> void:
	if u.state_value("bombardTime")>0:u.set_state("bombardTime",maxf(0,u.state_value("bombardTime")-dt))
func bombarding(u) -> bool:return u.state_value("bombardTime")>0
func critical_bonus(u,_t) -> float:return BOMBARD_CRIT if bombarding(u) else 0.0
func attack_rate(u) -> float:return 1+BOMBARD_SPEED if bombarding(u) else 1.0
## The whole critical chance the damage resolver would use.
static func crit_chance(u) -> float:
	return EquipmentCombatEffects.crit(u)+u.ability.critical_bonus(u,null)+SynergyCatalog.crit_chance(u)+TagItems.crit(u)
static func extra_shells(u) -> int:
	if not u.ability.bombarding(u):return 0
	return clampi(int(floorf((crit_chance(u)-1)/EXTRA_STEP+.0001)),0,EXTRA_MAX)
func release_basic(u) -> void:
	var t=u.target if is_instance_valid(u.target) and u.target.alive else null
	var aim: Vector2=t.position if t!=null else u.position+Vector2.from_angle(u.combat.aim_angle)*u.data.attack_range*u.combat_scale()
	fire(u,aim)
	var r: RandomNumberGenerator=u.battle.rng
	for i in extra_shells(u):fire(u,aim+Vector2.from_angle(r.randf()*TAU)*r.randf_range(25,EXTRA_SCATTER)*u.combat_scale())
	u.battle.emit_combat_event(&"artillery_fire",u.position,{"actor_id":u.battle_id,"angle":u.combat.aim_angle,"shells":1+extra_shells(u)})
func fire(u,aim: Vector2) -> void:
	aim=aim.clamp(Vector2(24,24),ArenaMap.hi(24))
	var r: RandomNumberGenerator=u.battle.rng
	var crit: bool=r.randf()<TagItems.lucky(u,clampf(crit_chance(u),0,1))
	var angle: float=(aim-u.position).angle()
	var radius: float=BLAST_RADIUS*(CRIT_RADIUS if crit else 1.0)*u.combat_scale()
	shoot(u,angle,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","kind":"artilleryShell","speed":SHELL_SPEED,"radius":16,"offset":40,"life":clampf(u.position.distance_to(aim)/SHELL_SPEED,.05,.6),"blast_radius":radius,"crit":crit,"visual_scale":u.combat_scale()*(1.4 if crit else 1.0)})
func projectile_hit(u,p,_t) -> bool:
	if p.kind!="artilleryShell":return false
	burst(u,p);return true
## A shell that reaches its mark without hitting anyone bursts there.
func projectile_tick(u,dt: float) -> void:
	for p in u.battle.projectiles:
		if p.source==u and p.live and p.kind=="artilleryShell" and p.lifetime<=dt*1.5:burst(u,p)
func burst(u,p) -> void:
	if p.metadata.get("detonated",false):return
	p.metadata.detonated=true
	var point: Vector2=p.position
	var radius: float=BuildItems.blast_radius(u,float(p.metadata.get("blast_radius",BLAST_RADIUS))) if u.battle.full_characters_enabled else float(p.metadata.get("blast_radius",BLAST_RADIUS))
	p.metadata.blast_radius=radius
	var crit: bool=p.metadata.get("crit",false)
	u.battle.emit_combat_event(&"artillery_blast",point,{"actor_id":u.battle_id,"radius":radius,"crit":crit})
	for e in u.enemies(false):
		if e.unavailable() or e.position.distance_to(point)>radius+24*e.combat_scale():continue
		u.battle.damage_resolver.resolve(u,e,p.damage,{"dmg":&"basic","force_crit":crit,"impulse":p.attack_instance.impulse*(1.5 if crit else 1.0),"angle":(e.position-point).angle(),"attack_origin":point,"visible_hazard":true,"hidden_launch":p.hidden_launch,"attack_token":p.projectile_id})
	if not u.battle.field_objects.is_empty():FieldObjects.area(u.battle,point,radius)
	p.live=false;p.attack_instance.life=0

func can_ultimate(u,t) -> bool:return t!=null and not bombarding(u)
func can_cast(u) -> bool:return not bombarding(u)
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	u.set_state("bombardTime",BOMBARD_TIME)
	u.battle.emit_combat_event(&"artillery_bombard",u.position,{"actor_id":u.battle_id,"time":BOMBARD_TIME})
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
func windup_track_fraction(_u) -> float:return .8
func debug_state(u) -> String:return "bombard:%.1f crit:%.2f extra:%d"%[u.state_value("bombardTime"),crit_chance(u),extra_shells(u)]
