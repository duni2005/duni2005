extends CharacterAbility
## 마나 가디언: 솟아나는 마나 — mana bursts up under the SPRING_TARGETS nearest enemies within reach
## (physical · targeting). Passive 마나 압축: every 마법 토큰 the guild spends raises its max HP for
## good (SynergyCatalog.MANA_HP_PER_TOKEN). Ultimate 마나로어: summons one 마나로어, plus one per
## ROAR_HP of its max HP.
const SPRING_TARGETS: int = 2
const ROAR_HP: float = 1000
## 마나로어's HP as a share of the guardian's max HP (before 소환수 HP).
const ROAR_HP_SHARE: float = .35

func release_basic(u) -> void:
	var reach: float=(u.data.attack_range+40)*u.combat_scale()
	var near: Array=u.enemies().filter(func(e):return not e.unavailable() and e.position.distance_to(u.position)<=reach+20*e.combat_scale())
	near.sort_custom(func(a,b):return a.position.distance_to(u.position)<b.position.distance_to(u.position))
	for e in near.slice(0,SPRING_TARGETS):
		u.battle.damage_resolver.resolve(u,e,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","critical":true,"impulse":120,"angle":-PI/2,"attack_origin":e.position,"attack_token":"%s:spring%d:%d"%[u.actor_id(),u.combat.attack_serial,e.battle_id]})
		u.battle.emit_combat_event(&"mana_spring",e.position,{"actor_id":u.battle_id})
## How many 마나로어 one cast summons.
static func roar_count(u) -> int:return 1+int(u.max_hp/ROAR_HP)
func can_ultimate(u,t) -> bool:return t!=null and u.position.distance_to(t.position)<320*u.combat_scale()
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	var data: UnitData=CharacterCatalog.all()[CharacterCatalog.MANA_ROAR];var n: int=roar_count(u)
	for i in range(n):
		var at: Vector2=u.position+Vector2.from_angle(u.facing+(i-(n-1)*.5)*.9)*70*u.combat_scale()
		u.battle.queue_spawn(u,at,CharacterCombat.summon_stats(u,data,ROAR_HP_SHARE),{"summoner":u.actor_id()},Vector2.ZERO,data)
	u.battle.emit_combat_event(&"mana_summon",u.position,{"actor_id":u.battle_id,"count":n})
	return true
func ultimate_danger(_u,_observer,_a: Dictionary) -> bool:return false
