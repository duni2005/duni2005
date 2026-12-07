extends CharacterAbility
## 파멸의 군단 (파멸의 군주's summon): sword strikes (magic · 소환수); no ultimate. It fades LIFE s
## after it is summoned, or when no other unit of its side is left standing.
const LIFE: float = 10.0
func on_spawn(u) -> void:
	u.set_state("legionTime",LIFE);u.battle.emit_combat_event(&"legion_spawn",u.position,{"actor_id":u.battle_id})
func tick(u,dt: float) -> void:
	if not u.alive:return
	u.set_state("legionTime",u.state_value("legionTime")-dt)
	if u.state_value("legionTime")<=0 or not u.battle.units.any(func(v):return v.alive and v.team==u.team and not v.data.type_id in CharacterCatalog.SUMMON_TYPES):
		u.battle.emit_combat_event(&"legion_fade",u.position,{"actor_id":u.battle_id})
		u.invincible_remaining=0;u.receive_damage(u.current_hp+u.shield_hp+1,null)
