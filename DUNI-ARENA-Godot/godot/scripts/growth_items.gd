class_name Growth
extends RefCounted
## Battle effects of the 성장형 빌드 아이템 (docs/item_plans/GROWTH_ITEMS_2026_12.md) from 바람개비 on.
## Each grows with a stat or a count, up to a cap; GapItemFx draws how far it has grown. GapItems
## calls in here.

static func has(u,effect: StringName) -> bool:return ItemEffects.has(u,effect)
static func _now(u) -> float:return u.battle.clock.elapsed
static func _foes(u,at: Vector2,r: float) -> Array:
	return u.enemies(false).filter(func(e):return e.alive and not e.unavailable() and e.position.distance_to(at)<=r)

## 회전 가속: more gust stacks.
static func wind_cap(u) -> float:return ElementEffects.WIND_MAX+(ItemTuning.PINWHEEL_EXTRA if has(u,&"pinwheel") else 0)
## 수정 탄막 / 회전 칼날 / 성운: how many, from the damage stat.
static func crystals(u) -> int:return mini(ItemTuning.CRYSTAL_MAX,int(UnitStatTable.damage_stat(u,&"magic")/ItemTuning.CRYSTAL_PER))
static func blades(u) -> int:return mini(ItemTuning.ORBIT_MAX,int(UnitStatTable.damage_stat(u,&"physical")/ItemTuning.ORBIT_PER))
static func stars(u) -> int:return mini(ItemTuning.NEBULA_MAX,int(UnitStatTable.damage_stat(u,&"magic")/ItemTuning.NEBULA_PER))
## Angle of blade i (shared with the drawing).
static func blade_angle(u,i: int,n: int) -> float:return _now(u)*ItemTuning.ORBIT_SPIN+i*TAU/n
static func blade_radius(u) -> float:return ItemTuning.ORBIT_RADIUS*u.combat_scale()
## 돌격 준비: the bonus of the next basic attack, from move speed.
static func spur_bonus(u) -> float:return clampf(u.move_speed-ItemTuning.SPUR_BASE,0,ItemTuning.SPUR_MAX*100)/100.0
## 멀리서 한 방: critical damage from range.
static func crit_damage(u) -> float:
	if not has(u,&"longScope"):return 0.0
	return minf(ItemTuning.SCOPE_CRIT_MAX,floorf(u.data.attack_range/100.0)*ItemTuning.SCOPE_CRIT_STEP)
## 피의 값: bleed attacks grow with the HP lost.
static func blood_price(u) -> float:
	return minf(ItemTuning.CONTRACT_MAX,floorf((1-u.current_hp/u.max_hp)*10+.0001)*ItemTuning.CONTRACT_STEP)

## Damage the bearer deals: 돌격 준비, 누적 기폭, 피의 값.
static func outgoing(source,spec: Dictionary,direct: bool) -> float:
	var factor: float=1.0;var now: float=_now(source);var tags: Array=spec.get("tags",[])
	if direct and spec.get("skill",&"")==&"basic" and has(source,&"chargeSpur"):
		if source.state_value("spurReady")>0:
			source.set_state("spurReady",0.0);source.set_state("spurAt",now);source.set_state("spurBonus",spur_bonus(source));ItemEffects.proc(source,&"chargeSpur")
		if source.character_specific_state.has("spurAt") and is_equal_approx(source.state_value("spurAt"),now):factor*=1+source.state_value("spurBonus")
	if &"explosion" in tags and has(source,&"chainDetonator"):factor*=1+source.state_value("detonateStacks")*ItemTuning.DETONATE_STEP
	if &"bleed" in tags and has(source,&"bloodContract"):factor*=1+blood_price(source)
	return factor

## Battle start: 철벽 공세 turns defense into physical damage (the defense stays).
static func on_battle_start(u,stats: UnitCombatStats) -> void:
	if stats.has(&"shieldLord"):
		var gain: float=floorf(CombatRules.armor(u)/2.0)
		ItemEffects._own(u).physical_damage+=gain;u.set_state("lordGain",gain)

## 충격 흡수: five parries charge the shield; the next parry sends the shockwave.
static func on_parry(u) -> void:
	if not has(u,&"recoilShield"):return
	if u.state_value("recoilCharge")<ItemTuning.RECOIL_CHARGES:u.set_state("recoilCharge",u.state_value("recoilCharge")+1);return
	u.set_state("recoilCharge",0.0);ItemEffects.proc(u,&"recoilShield");ItemEffects.fx(u,&"recoilShield",u.position)
	for e in _foes(u,u.position,ItemTuning.RECOIL_RADIUS*u.combat_scale()):
		ItemEffects._hit(u,e,&"recoil_wave",&"item_recoil",CombatRules.armor(u)*ItemTuning.RECOIL_ARMOR,{"plain":true})
		if e.alive:KnockbackController.apply(e,(e.position-u.position).normalized()*ItemTuning.RECOIL_PUSH,u)

## An ultimate starts: 성운 calls down its stars.
static func on_cast(u) -> void:
	if not has(u,&"nebulaCrown") or stars(u)<=0:return
	var foes: Array=_foes(u,u.position,9999)
	if foes.is_empty():return
	var queue: Array=u.character_specific_state.get("stars",[])
	for i in range(stars(u)):
		var e=foes[i%foes.size()]
		queue.append({"t":ItemTuning.NEBULA_DELAY+i*ItemTuning.NEBULA_GAP,"p":CharacterPersistence.point(e.position+Vector2(u.battle.rng.randf_range(-20,20),u.battle.rng.randf_range(-20,20)))})
	u.character_specific_state["stars"]=queue;ItemEffects.proc(u,&"nebulaCrown")

static func advance(u,stats: UnitCombatStats,dt: float) -> void:
	var now: float=_now(u)
	# 돌격 준비: moving without a stop.
	if stats.has(&"chargeSpur"):
		u.set_state("spurMove",u.state_value("spurMove")+dt if u.velocity.length()>10 else 0.0)
		if u.state_value("spurMove")>=ItemTuning.SPUR_TIME and u.state_value("spurReady")<=0:u.set_state("spurReady",1.0)
	# 수정 탄막: every few seconds, one crystal shot per crystal at the nearest enemies.
	if stats.has(&"resonanceCrystal") and now>=u.state_value("crystalNext"):
		u.set_state("crystalNext",now+ItemTuning.CRYSTAL_EVERY)
		var foes: Array=_foes(u,u.position,ItemTuning.CRYSTAL_RANGE*u.combat_scale())
		foes.sort_custom(func(a,b):return a.position.distance_to(u.position)<b.position.distance_to(u.position))
		if not foes.is_empty():
			ItemEffects.proc(u,&"resonanceCrystal")
			for i in range(crystals(u)):
				var e=foes[i%mini(3,foes.size())]
				if not e.alive:continue
				ItemEffects.fx(u,&"resonanceCrystal",u.position+Vector2(0,-44*u.combat_scale()),{"to":CharacterPersistence.point(e.position),"i":i,"trail":true})
				ItemEffects._hit(u,e,&"crystal_shot",&"item_crystal",UnitStatTable.raw(u,&"crystal_shot"))
	# 회전 칼날: blades turn around the bearer; each enemy is cut at most every ORBIT_COOLDOWN.
	if stats.has(&"bladeOrbit") and blades(u)>0:
		var n: int=blades(u);var r: float=blade_radius(u)
		for e in _foes(u,u.position,r+ItemTuning.ORBIT_WIDTH*u.combat_scale()):
			var key: String="orbit:"+u.actor_id()
			if now<e.state_value(key) or absf(e.position.distance_to(u.position)-r)>ItemTuning.ORBIT_WIDTH*u.combat_scale():continue
			var a: float=(e.position-u.position).angle()
			for i in range(n):
				if absf(angle_difference(a,blade_angle(u,i,n)))<ItemTuning.ORBIT_ARC:
					e.set_state(key,now+ItemTuning.ORBIT_COOLDOWN);ItemEffects._hit(u,e,&"orbit_blade",&"item_orbit",UnitStatTable.raw(u,&"orbit_blade"));break
	# 성운: the stars land.
	if u.character_specific_state.has("stars"):
		var left: Array=[]
		for star in u.character_specific_state["stars"]:
			star.t=float(star.t)-dt
			if float(star.t)>0:left.append(star);continue
			var at: Vector2=CharacterPersistence.vector(star.p);ItemEffects.fx(u,&"nebulaCrown",at,{"trail":true})
			for e in _foes(u,at,ItemTuning.NEBULA_RADIUS*u.combat_scale()):ItemEffects._hit(u,e,&"nebula_star",&"item_nebula",UnitStatTable.raw(u,&"nebula_star"))
		if left.is_empty():u.character_specific_state.erase("stars")
		else:u.character_specific_state["stars"]=left
