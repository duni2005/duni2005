class_name SteelOrder
extends RefCounted
## 강철 기사단 2페이즈: once every 강철기사 of a side is 행동불능, a great wave stuns all its foes
## WAVE_STUN s; the knights gather energy (CHARGE s, the screen shaking), run to the middle of
## them (GATHER s) and merge in a blast into one 강철기사단장. Runs from BattleManager.simulate_common
## while the battle holds the "steel_merge" meta.
const WAVE_STUN: float = 5.0
const CHARGE: float = 1.2
const GATHER: float = 1.0
## The 단장's HP: this share of all the knights' max HP together (at least MIN_HP_X one knight's).
const HP_SHARE: float = .7
const MIN_HP_X: float = 2.5
const DAMAGE_X: float = 1.4
const SCALE_X: float = 1.35

## True when the hit `options` from `source` came from a projectile (its damage instance's tags).
static func projectile_hit(source,options: Dictionary) -> bool:
	if source==null or not is_instance_valid(source) or not source is BattleUnit:return false
	var key: StringName=StringName(options.get("dmg",&"basic"))
	return UnitStatTable.spec(UnitStatTable.spec_type(source,key),key).get("tags",[]).has(&"projectile")
## The knights of the order on `team` (not the 단장's phase-3 knights, not already merged).
static func knights(battle,team: int) -> Array:
	return battle.units.filter(func(v):return v.data.type_id==CharacterCatalog.STEEL_KNIGHT and v.team==team and v.alive and v.state_value("steelMortal")<=0)
## After a knight falls: are they all down? Then the merge begins.
static func check(battle,team: int) -> void:
	var all: Array=knights(battle,team)
	if all.is_empty() or not all.all(func(k):return k.state_value("steelDown")>0):return
	var merges: Dictionary=battle.get_meta("steel_merge",{})
	if merges.has(team):return
	var center:=Vector2.ZERO
	for k in all:center+=k.position
	center=MovementController.clamp_position(center/all.size())
	merges[team]={"t":0.0,"stage":0,"center":CharacterPersistence.point(center),"from":all.map(func(k):return CharacterPersistence.point(k.position))}
	battle.set_meta("steel_merge",merges)
	battle.emit_combat_event(&"order_wave",center,{"team":team})
	for e in battle.units:
		if not e.alive or e.team==team or e.unavailable():continue
		var away: Vector2=(e.position-center).normalized() if e.position!=center else Vector2.RIGHT
		KnockbackController.apply(e,away*600,all[0]);StatusController.stun(e,WAVE_STUN)
		e.combat.cancel(e)
static func advance(battle,dt: float) -> void:
	var merges: Dictionary=battle.get_meta("steel_merge",{})
	for team in merges.keys():
		var m: Dictionary=merges[team];m.t=float(m.t)+dt
		var all: Array=knights(battle,int(team))
		var center: Vector2=CharacterPersistence.vector(m.center)
		match int(m.stage):
			0:
				if float(m.t)>=CHARGE:
					m.stage=1;battle.emit_combat_event(&"order_gather",center,{"team":team,"knights":all.map(func(k):return k.battle_id)})
			1:
				var k: float=clampf((float(m.t)-CHARGE)/GATHER,0,1);var ease: float=k*k
				for i in range(all.size()):
					var from: Vector2=CharacterPersistence.vector(m.from[i]) if i<m.from.size() else all[i].position
					all[i].position=from.lerp(center,ease)
				if k>=1:
					m.stage=2;_spawn(battle,all,center)
			2:
				# The 단장 is in: the knights are gone (no death, no kill).
				if battle.units.any(func(v):return v.alive and v.team==int(team) and v.data.type_id==CharacterCatalog.STEEL_COMMANDER):
					for kn in all:kn.alive=false;kn.death_emitted=true;kn.set_state("steelMerged",1.0)
					merges.erase(team)
	if merges.is_empty():battle.remove_meta("steel_merge")
	else:battle.set_meta("steel_merge",merges)
static func _spawn(battle,all: Array,center: Vector2) -> void:
	if all.is_empty():return
	var first=all[0];var data: UnitData=CharacterCatalog.all()[CharacterCatalog.STEEL_COMMANDER]
	var base: UnitCombatStats=first.combat_stats if first.combat_stats!=null else UnitCombatStats.from_table(first.data)
	var stats: UnitCombatStats=load("res://scripts/abilities/slime_ability.gd").halved(base,1.0)
	var total: float=0
	for k in all:total+=k.max_hp
	stats.max_hp=roundf(maxf(total*HP_SHARE,first.max_hp*MIN_HP_X))
	stats.physical_damage*=DAMAGE_X;stats.magic_damage*=DAMAGE_X;stats.scale*=SCALE_X
	var state: Dictionary={"orderFormed":1.0}
	if not first.source_enemy_id.is_empty():state["orderSource"]=first.source_enemy_id
	battle.queue_spawn(first,center,stats,state,Vector2.ZERO,data)
	battle.emit_combat_event(&"order_merge",center,{"team":first.team})
