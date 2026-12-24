class_name EndgamePhase
extends RefCounted
## 게임 종료 단계 (멀티 대전 START, 탑 전투 TOWER_START; 커스텀 전투 by its button): once a battle has run that long, every unit loses fixed HP each
## second that nothing can lower (no defence, shield, evasion or invincibility): BASE of its max
## HP on the first second, GROWTH times more each second after.
const START: float = 70.0
const TOWER_START: float = 120.0
const BASE: float = .01
const GROWTH: float = 1.15

## The damage share of max HP on second `n` (1, 2, 3...).
static func share(n: int) -> float:return BASE*pow(GROWTH,n-1)
static func active(battle) -> bool:return battle.endgame_at>=0 and battle.clock.elapsed>=battle.endgame_at
static func advance(battle,_delta: float) -> void:
	if battle.endgame_at<0 or battle.finished or battle.ending:return
	var due: int=int(floor(battle.clock.elapsed-battle.endgame_at))+1 if battle.clock.elapsed>=battle.endgame_at else 0
	if battle.endgame_ticks==0 and due>0:battle.emit_combat_event(&"endgame_start",Vector2.ZERO,{})
	while battle.endgame_ticks<due and not battle.finished:
		battle.endgame_ticks+=1
		var part: float=share(battle.endgame_ticks)
		for u in battle.units.duplicate():
			if not u.alive:continue
			var lost: float=u.receive_damage(maxf(1,ceilf(u.max_hp*part)),null)
			if lost>0:battle.emit_combat_event(&"endgame_burn",u.position,{"actor_id":u.battle_id,"hp_damage":lost})
