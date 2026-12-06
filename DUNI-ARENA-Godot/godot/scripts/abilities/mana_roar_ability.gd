extends CharacterAbility
## 마나로어 (마나 가디언's summon): thrusts mana ahead (physical · 소환수); no ultimate. With no other
## unit of its side left standing it fades away.
func tick(u,_dt: float) -> void:
	if not u.alive:return
	if not u.battle.units.any(func(v):return v.alive and v.team==u.team and not v.data.type_id in CharacterCatalog.SUMMON_TYPES):
		u.battle.emit_combat_event(&"mana_fade",u.position,{"actor_id":u.battle_id})
		u.invincible_remaining=0;u.receive_damage(u.current_hp+u.shield_hp+1,null)
func on_spawn(u) -> void:u.battle.emit_combat_event(&"mana_roar_spawn",u.position,{"actor_id":u.battle_id})
