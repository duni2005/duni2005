extends CharacterAbility
## 엑시온 칼리버: 빛의 검 — wide sword swings (physical · melee). Passive 빛의 투지: a stack whenever it
## or an ally uses a 근접공격 attack (CharacterCombat.melee_used). Ultimate 여명: spends every stack,
## healing (HEAL_BASE + HEAL_MAGIC × magic damage) per stack, then dashes at the nearest enemy and
## spins (physical · vortex · melee · light); one more dash and spin per STACKS_PER_ROUND spent.
const HEAL_BASE: float = 20
const HEAL_MAGIC: float = .3
const STACKS_PER_ROUND: int = 20
const SPIN_RADIUS: float = 130
const DASH_SPEED: float = 1500
const DASH_TIME: float = .45
const ROUND_GAP: float = .15

func can_ultimate(u,t) -> bool:return t!=null and u.position.distance_to(t.position)<420*u.combat_scale()
func release_ultimate(u,a: Dictionary,dt: float) -> bool:
	if not a.has("rounds"):
		var spent: int=int(u.state_value("lightSpirit"));u.set_state("lightSpirit",0)
		var magic: float=u.combat_stats.magic_damage if u.combat_stats!=null else 0.0
		if spent>0:restore_hp(u,spent*(HEAL_BASE+HEAL_MAGIC*magic),u)
		a["rounds"]=1+spent/STACKS_PER_ROUND;a["round"]=0;a["clock"]=0.0;a["phase"]="dash"
		u.battle.emit_combat_event(&"dawn_start",u.position,{"actor_id":u.battle_id,"spent":spent})
	u.velocity=Vector2.ZERO
	a.clock=float(a.clock)+dt
	if a.phase=="gap":
		if float(a.clock)<ROUND_GAP:return false
		a.phase="dash";a.clock=0.0
	var t=nearest(u,u.enemies(false).filter(func(e):return not e.unavailable()))
	if t==null:return true
	var arrived: bool=dash_to(u,t.position,DASH_SPEED,dt,(28+18*t.combat_scale())*u.combat_scale())
	u.facing=(t.position-u.position).angle()
	if not arrived and float(a.clock)<DASH_TIME:return false
	var r: float=SPIN_RADIUS*u.combat_scale()
	for e in u.enemies(false):
		if e.unavailable() or e.position.distance_to(u.position)>r+22*e.combat_scale():continue
		u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"ult"),{"dmg":&"ult","critical":true,"impulse":320,"angle":(e.position-u.position).angle(),"attack_origin":u.position,"attack_token":"%s:dawn%d:%d"%[u.actor_id(),u.ultimate.serial,int(a.round)]})
	u.battle.emit_combat_event(&"dawn_spin",u.position,{"actor_id":u.battle_id,"radius":r})
	a.round=int(a.round)+1;a.phase="gap";a.clock=0.0
	return int(a.round)>=int(a.rounds)
func ultimate_danger(u,observer,_a: Dictionary) -> bool:return observer.position.distance_to(u.position)<(SPIN_RADIUS+200)*u.combat_scale()
func debug_state(u) -> String:return "spirit:%d"%int(u.state_value("lightSpirit"))
