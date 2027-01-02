class_name NightmareFiendAbility
extends CharacterAbility
## 악귀 (악몽잡이's summon, woken from an 악몽 포자): low HP, a little more damage; basic 할퀴기 rakes
## the front (magic · melee). It shares its 악몽잡이's critical chance (live while it stands, else
## what it had at the hatch) and critical damage (set at the hatch).
func can_ultimate(_u,_t) -> bool:return false
func on_spawn(u) -> void:u.battle.emit_combat_event(&"fiend_spawn",u.position,{"actor_id":u.battle_id})
func critical_bonus(u,_target) -> float:
	var by=u.battle.find_actor(str(u.character_specific_state.get("summoner","")))
	var want: float=NightmareCatcherAbility.crit_chance(by) if by!=null and by.alive else float(u.character_specific_state.get("fiendCrit",0.0))
	return want-(EquipmentCombatEffects.crit(u)+SynergyCatalog.crit_chance(u)+TagItems.crit(u))
