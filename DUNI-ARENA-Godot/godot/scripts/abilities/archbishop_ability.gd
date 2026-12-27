class_name ArchbishopAbility
extends CharacterAbility
## 대주교 (전설, 신앙 · 압박 · 섬광; 후열 · 대치형).
## Passive 집착: at the start of the fight its 궁극기 충전 and 궁극기 피해 turn into 공격력, and its
## 궁극기 게이지 only ever comes from 징조 (OMEN_MAX stacks = full; nothing else fills it).
## Basic 계시: it stops and draws a 법진 for DRAW_TIME s (÷ attack speed), taking DRAW_TAKEN of the
## damage and ignoring knockback meanwhile; done, a cross of star light flares and it gains 1 징조.
## Every OMEN_EVERY s, with 징조, a small black shard flies at every enemy (징조 × 마법 · 범위 · 지속).
## Ultimate 목도하라 (종말, at OMEN_MAX 징조): spends them all, a huge red 마법진 covers the map and
## after DOOM_DELAY s a black cross of lightning strikes every enemy (마법 · 빛 · 타겟팅) plus
## DOOM_MAX_HP of its max HP. The 법진s are DRAW_GAP s apart (÷ attack speed).
const DRAW_TIME: float = 4.0
const DRAW_GAP: float = 2.0
const DOOM_MAX_HP: float = .15
const DRAW_TAKEN: float = .3
const OMEN_MAX: int = 4
const OMEN_EVERY: float = 1.5
const SHARD_SPEED: float = 420.0
const DOOM_DELAY: float = .9

static func omens(u) -> int:return int(u.state_value("omen"))
static func drawing(u) -> bool:return u.state_value("drawing")>0
static func draw_progress(u) -> float:return clampf(u.state_value("drawDone")/DRAW_TIME,0,1)
func can_attack(_u,_t) -> bool:return false
func incoming_reduction(u) -> float:return DRAW_TAKEN if drawing(u) else 1.0
## 집착: 궁극기 충전 % and 궁극기 피해 become 공격력 (once, when the fight starts).
func _convert(u) -> void:
	u.set_state("converted",1.0)
	var s: UnitCombatStats=u.combat_stats
	if s==null:return
	var gain: float=(s.ultimate_power-1)+(s.ult_damage-1)+float(s.flat.get(UnitStatTable.ULTIMATE_STAT,0))/100+SynergyCatalog.ult_charge(u)
	s.attack+=maxf(0,gain);s.ultimate_power=1;s.ult_damage=1;s.flat.erase(UnitStatTable.ULTIMATE_STAT)
	u.set_state("obsession",maxf(0,gain))
## Stands still while drawing.
func modify_movement(u,_t,_dt: float) -> bool:return drawing(u)
func tick(u,dt: float) -> void:
	if not u.alive or not u.battle.started:return
	if u.state_value("converted")<=0:_convert(u)
	u.ultimate_gauge=100.0*mini(omens(u),OMEN_MAX)/OMEN_MAX
	if u.unavailable() or u.stun_remaining>0 or not u.ultimate.cast.is_empty():return
	if drawing(u):
		var done: float=u.state_value("drawDone")+dt*EquipmentCombatEffects.attack_speed(u)
		if done>=DRAW_TIME:
			u.set_state("drawing",0.0);u.set_state("drawDone",0.0);u.set_state("drawGap",DRAW_GAP/EquipmentCombatEffects.attack_speed(u))
			u.set_state("omen",float(mini(OMEN_MAX,omens(u)+1)));u.ultimate_gauge=100.0*omens(u)/OMEN_MAX
			u.battle.emit_combat_event(&"omen_seal",u.position,{"actor_id":u.battle_id,"omen":omens(u)})
		else:u.set_state("drawDone",done)
		return
	var gap: float=u.state_value("drawGap")-dt;u.set_state("drawGap",gap)
	if gap<=0 and omens(u)<OMEN_MAX and u.enemies(false).any(func(e):return e.alive and not e.unavailable()) and u.combat_state==CombatController.State.IDLE:
		u.set_state("drawing",1.0);u.set_state("drawDone",0.0)
		u.battle.emit_combat_event(&"omen_draw",u.position,{"actor_id":u.battle_id})
func can_ultimate(u,_t) -> bool:return omens(u)>=OMEN_MAX
func ultimate_target(u):return u.nearest_enemy()
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	u.set_state("omen",0.0);u.ultimate_gauge=0;u.set_state("drawing",0.0);u.set_state("drawDone",0.0)
	u.set_state("doomClock",DOOM_DELAY)
	u.battle.emit_combat_event(&"doom_circle",Vector2.ONE*ArenaMap.side*.5,{"actor_id":u.battle_id,"radius":ArenaMap.side*.46,"time":DOOM_DELAY})
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
## 징조 shards and 종말's strike (the strike lands even if 대주교 falls meanwhile).
func projectile_tick(u,dt: float) -> void:
	if u.state_value("doomClock")>0:
		var left: float=u.state_value("doomClock")-dt;u.set_state("doomClock",maxf(left,0.0))
		if left<=0:_doom(u)
	if not u.alive or not u.battle.started or u.unavailable():return
	if omens(u)<=0:u.set_state("omenClock",OMEN_EVERY);return
	var clock: float=u.state_value("omenClock",OMEN_EVERY)-dt
	if clock<=0:
		clock+=OMEN_EVERY
		var dmg: float=UnitStatTable.raw(u,&"omen")*omens(u)
		for e in u.enemies(false):
			if not e.alive or e.unavailable():continue
			shoot(u,(e.position-u.position).angle(),dmg,{"dmg":&"omen","kind":"omenShard","speed":SHARD_SPEED,"radius":12,"offset":24,"life":4.0,"impulse":0,"lock":e.actor_id(),"target":e.actor_id(),"omen":omens(u)})
		u.battle.emit_combat_event(&"omen_volley",u.position,{"actor_id":u.battle_id,"omen":omens(u)})
	u.set_state("omenClock",clock)
## A shard only hits the enemy it flies at.
func projectile_hit(_u,p,t) -> bool:return p.kind=="omenShard" and t.actor_id()!=str(p.metadata.get("target",""))
func _doom(u) -> void:
	u.battle.emit_combat_event(&"doom_strike",Vector2.ONE*ArenaMap.side*.5,{"actor_id":u.battle_id})
	for e in u.enemies(false):
		if not e.alive or e.unavailable():continue
		u.battle.emit_combat_event(&"doom_bolt",e.position,{"actor_id":e.battle_id})
		u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"doom"),{"dmg":&"doom","critical":true,"impulse":0,"attack_origin":e.position+Vector2(0,-200),"attack_token":"doom%d:%d:%d"%[u.battle_id,e.battle_id,int(u.battle.clock.elapsed*10)]})
		if e.alive:u.battle.damage_resolver.resolve(u,e,e.max_hp*DOOM_MAX_HP,{"dmg":&"doom_hp","plain":true,"critical":false,"impulse":0,"attack_origin":e.position,"attack_token":"doomhp%d:%d:%d"%[u.battle_id,e.battle_id,int(u.battle.clock.elapsed*10)]})
func debug_state(u) -> String:return "omen:%d draw:%.1f"%[omens(u),u.state_value("drawDone")]
