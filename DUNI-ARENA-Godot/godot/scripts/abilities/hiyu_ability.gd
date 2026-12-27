class_name HiyuAbility
extends CharacterAbility
## 히유 (전설, 꿈의 파편 · 동료 · 정밀).
## Passive 양정령: a 양정령 (소환수, SheepSpiritAbility) joins each battle beside it; a fallen one comes
## back SHEEP_BACK s later while 히유 stands.
## Basic 햇빛지팡이: a slow star that pierces enemies, slows down and fades. Touching it hurts
## (투사체 · 마법 · 빛); every STAR_PULSE s it also hurts up to STAR_TARGETS enemies within STAR_RADIUS
## (타겟팅 · 마법 · 빛 · 지속).
## Ultimate 찬란한 별: every HEAL_PER HP its side heals gives a 별의 잔향 stack (state starStacks);
## the ultimate spends them all on a huge piercing star: GIANT_BASE + GIANT_STACK per stack, bigger
## per stack.
const SHEEP_HP_SHARE: float = .5
const SHEEP_BACK: float = 12.0
const STAR_SPEED: float = 230.0
const STAR_DRAG: float = .7
const STAR_LIFE: float = 3.0
const STAR_PULSE: float = .5
const STAR_RADIUS: float = 120.0
const STAR_TARGETS: int = 3
const HEAL_PER: float = 50.0
const GIANT_STACK: float = 50.0
const GIANT_SPEED: float = 320.0
const GIANT_RADIUS: float = 40.0
const GIANT_GROW: float = 5.0
const GIANT_GROW_MAX: int = 16

static func stacks(u) -> int:return int(u.state_value("starStacks"))
## The 양정령 of `u` that are alive.
static func sheep(u) -> Array:
	return u.battle.units.filter(func(v):return v.alive and v.data.type_id==CharacterCatalog.SHEEP_SPIRIT and String(v.character_specific_state.get("summoner",""))==u.actor_id())
func _queued(u) -> bool:
	return u.battle.spawn_queue.any(func(r):return r.get("data")!=null and r.data.type_id==CharacterCatalog.SHEEP_SPIRIT and String(r.state.get("summoner",""))==u.actor_id())
func _summon(u) -> void:
	var data: UnitData=CharacterCatalog.all()[CharacterCatalog.SHEEP_SPIRIT]
	var at: Vector2=u.position+Vector2.from_angle(u.facing+PI*.6)*50*u.combat_scale()
	u.battle.queue_spawn(u,at,CharacterCombat.summon_stats(u,data,SHEEP_HP_SHARE),{"summoner":u.actor_id()},Vector2.ZERO,data)
	u.battle.emit_combat_event(&"sheep_call",at,{"actor_id":u.battle_id})
func on_spawn(u) -> void:
	if u.state_value("sheepCalled")>0:return
	u.set_state("sheepCalled",1.0);u.set_state("sheepBack",SHEEP_BACK)
	u.set_state("healSeen",float(u.battle.stats.team_healed.get(u.team,0.0)))
	_summon(u)
func release_basic(u) -> void:
	shoot(u,u.combat.aim_angle,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","kind":"hiyuStar","speed":STAR_SPEED,"radius":22,"offset":30,"life":STAR_LIFE,"piercing":true,"impulse":30,"pulse":STAR_PULSE})
	u.battle.emit_combat_event(&"hiyu_swing",u.position,{"actor_id":u.battle_id,"angle":u.combat.aim_angle})
func can_ultimate(_u,t) -> bool:return t!=null
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	var n: int=stacks(u);u.set_state("starStacks",0.0)
	var t=ultimate_target(u)
	var angle: float=(t.position-u.position).angle() if t!=null else u.facing
	var grow: float=1+GIANT_GROW*mini(n,GIANT_GROW_MAX)/GIANT_RADIUS
	shoot(u,angle,UnitStatTable.raw(u,&"giant")+GIANT_STACK*n,{"dmg":&"giant","kind":"hiyuGiant","speed":GIANT_SPEED,"radius":GIANT_RADIUS*grow,"offset":40,"life":3.5,"piercing":true,"impulse":120,"ultimate":true,"stacks":n,"visual_scale":u.combat_scale()*grow})
	u.battle.emit_combat_event(&"hiyu_giant",u.position,{"actor_id":u.battle_id,"angle":angle,"stacks":n})
	return true
## Stars slowing and pulsing (they keep going if 히유 falls); 별의 잔향 from healing; the 양정령 coming back.
func projectile_tick(u,dt: float) -> void:
	for p in u.battle.projectiles:
		if p.source!=u or not p.live or p.kind!="hiyuStar":continue
		p.velocity*=exp(-STAR_DRAG*dt);p.attack_instance.velocity=p.velocity
		var left: float=float(p.metadata.get("pulse",STAR_PULSE))-dt
		if left<=0:left+=STAR_PULSE;_pulse(u,p)
		p.metadata["pulse"]=left
	if not u.alive:return
	var total: float=float(u.battle.stats.team_healed.get(u.team,0.0))
	var pool: float=u.state_value("healPool")+total-u.state_value("healSeen");u.set_state("healSeen",total)
	if pool>=HEAL_PER:
		var gained: int=floori(pool/HEAL_PER);pool-=gained*HEAL_PER
		u.set_state("starStacks",float(stacks(u)+gained))
		u.battle.emit_combat_event(&"hiyu_stack",u.position,{"actor_id":u.battle_id,"stacks":stacks(u)})
	u.set_state("healPool",pool)
	if u.state_value("sheepCalled")<=0:return
	if not sheep(u).is_empty() or _queued(u):u.set_state("sheepBack",SHEEP_BACK);return
	var back: float=u.state_value("sheepBack")-dt
	if back<=0:back=SHEEP_BACK;_summon(u)
	u.set_state("sheepBack",back)
func _pulse(u,p) -> void:
	var r: float=STAR_RADIUS*float(p.metadata.get("scale",1.0))
	var foes: Array=u.enemies(false).filter(func(e):return e.alive and not e.unavailable() and e.position.distance_to(p.position)<=r+20*e.combat_scale())
	foes.sort_custom(func(a,b):return a.position.distance_to(p.position)<b.position.distance_to(p.position))
	var hit: Array=[]
	for e in foes.slice(0,STAR_TARGETS):
		hit.append(CharacterPersistence.point(e.position))
		u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"star"),{"dmg":&"star","critical":false,"impulse":0,"attack_origin":p.position,"attack_token":"star%d:%d:%d:%d"%[u.battle_id,p.projectile_id,e.battle_id,int(u.battle.clock.elapsed*10)]})
	if not hit.is_empty():u.battle.emit_combat_event(&"hiyu_star_pulse",p.position,{"actor_id":u.battle_id,"targets":hit})
func debug_state(u) -> String:return "stacks:%d sheepBack:%.1f"%[stacks(u),u.state_value("sheepBack")]
