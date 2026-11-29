extends "res://scripts/abilities/warrior_ability.gd"
## 왕실 전사 (every chapter's boss, alone). Phase 1: the warrior's kit, bigger — a wide sword swing; its
## ultimate is a stronger 넓게 베기 with three sword waves. Phase 2 (HP at PHASE_HP or below, once):
## a red burst and GUARDS ordinary 전사 come to its side; every guard still alive after ABSORB_TIME s
## is absorbed into it and heals it by ABSORB_HEAL of its max HP. Its own strategies (도약 후
## 내려치기, 왕실의 축복) alternate at every turning point (EnemyTurningPlan.EXCLUSIVE).
const PHASE_HP: float = .5
const GUARDS: int = 4
const GUARD_RING: float = 110.0
const ABSORB_TIME: float = 20.0
const ABSORB_HEAL: float = .1
const WARRIOR: int = 0

func release_ultimate(u,a,_dt: float) -> bool:
	u.combat.aim_angle=float(a.angle)
	melee(u,UnitStatTable.raw(u,&"ult_slash"),{"dmg":&"ult_slash","reach":260,"cone":1.9,"active":.32,"impulse":560,"independent":true})
	for spread in [-.28,0.0,.28]:
		shoot(u,float(a.angle)+spread,UnitStatTable.raw(u,&"ult_wave"),{"dmg":&"ult_wave","kind":"swordWave","speed":420,"radius":58,"offset":46,"life":3,"piercing":true,"ultimate":true,"impulse":480})
	return true

func tick(u,dt: float) -> void:
	if not u.alive:return
	if u.state_value("royalBlessing")>0:u.set_state("royalBlessing",maxf(0,u.state_value("royalBlessing")-dt))
	if u.state_value("royalPhase")<2 and u.current_hp<=u.max_hp*PHASE_HP:_phase_two(u)
	# Guards still standing after their time are taken back into the king.
	var now: float=u.battle.clock.elapsed
	for g in u.battle.units:
		if g.alive and str(g.character_specific_state.get("royalGuardOf",""))==u.actor_id() and now>=g.state_value("royalAbsorbAt"):
			g.set_state("royalAbsorbed",1.0)
			u.battle.emit_combat_event(&"royal_absorb",g.position,{"to":u.actor_id(),"actor_id":g.battle_id})
			g.invincible_remaining=0;g.receive_damage(g.current_hp+g.shield_hp+1,null)
			StrategyEffects.heal(u,u.max_hp*ABSORB_HEAL)
## Phase 2: the red burst and the guards.
func _phase_two(u) -> void:
	u.set_state("royalPhase",2.0)
	u.battle.emit_combat_event(&"royal_phase",u.position,{"actor_id":u.battle_id})
	var data: UnitData=CharacterCatalog.all()[WARRIOR]
	var entry:=EnemySpawnEntry.new();entry.unit_type_id=WARRIOR;entry.level=u.combat_stats.level if u.combat_stats!=null else 0
	var stats: UnitCombatStats=TowerEnemyStatsAssembler.assemble(data,entry)
	for i in range(GUARDS):
		var at: Vector2=u.position+Vector2.from_angle(i*TAU/GUARDS+PI/4)*GUARD_RING*u.combat_scale()
		u.battle.queue_spawn(u,at,stats,{"royalGuardOf":u.actor_id(),"royalAbsorbAt":u.battle.clock.elapsed+ABSORB_TIME},Vector2.ZERO,data)
