extends CharacterAbility
## 별바라기 (고급, 마법길드 · 폭발!). Basic 별빛: a starlight bolt (magic · explosion · projectile ·
## light). Ultimate 혜성: a comet falls on every ally's spot (itself too); FALL_TIME s later it lands
## as an area blast (COMET_RADIUS) and breaks into SHARDS starlight shards flying every way.
const FALL_TIME: float = .8
const COMET_RADIUS: float = 100
const SHARDS: int = 6
func release_basic(u) -> void:
	shoot(u,u.combat.aim_angle,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","kind":"starlight","radius":20,"offset":30})
func tick(u,dt: float) -> void:
	var comets: Array=u.character_specific_state.get("comets",[])
	if comets.is_empty():return
	for c in comets:c.t-=dt
	for c in comets.filter(func(c):return c.t<=0):_land(u,Vector2(c.x,c.y))
	u.set_state("comets",comets.filter(func(c):return c.t>0))
func _land(u,at: Vector2) -> void:
	var r: float=COMET_RADIUS*u.combat_scale()
	u.battle.emit_combat_event(&"comet_impact",at,{"actor_id":u.battle_id,"radius":r})
	area_damage(u,at,r,UnitStatTable.raw(u,&"ult"),320,{"dmg":&"ult","critical":false})
	var turn: float=u.battle.rng.randf()*TAU
	for i in range(SHARDS):
		var p=shoot(u,turn+i*TAU/SHARDS,UnitStatTable.raw(u,&"shard"),{"dmg":&"shard","kind":"starlight","radius":16,"speed":300,"life":1.1,"visual_scale":.8})
		p.position=at+Vector2.from_angle(turn+i*TAU/SHARDS)*20;p.previous_position=p.position
		p.attack_instance.position=p.position;p.attack_instance.start_position=p.position
func can_ultimate(_u,t) -> bool:return t!=null
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	var comets: Array=u.character_specific_state.get("comets",[]).duplicate()
	for ally in u.battle.units:
		if not ally.alive or ally.team!=u.team:continue
		comets.append({"x":ally.position.x,"y":ally.position.y,"t":FALL_TIME})
		u.battle.emit_combat_event(&"comet_fall",ally.position,{"actor_id":u.battle_id,"radius":COMET_RADIUS*u.combat_scale(),"time":FALL_TIME})
	u.set_state("comets",comets);return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
