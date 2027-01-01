class_name PowderAbility
extends CharacterAbility
## 파우더 (전설, 감시자 · 동료 · 궁극의 힘; 마법 딜러). It holds no weapon.
## Basic 수리 깃 (projectile · magic · wind): a sharp feather that pierces every enemy in its way, deals
## SHIELD_FACTOR x damage to shields, flies FLIGHT and stays on the ground (no limit).
## Ultimate 월광 폭풍: the feathers on the ground glow and rise (LIFT s), fly back to it fast, piercing
## the enemies on the way for a little damage (projectile · magic); each one that reaches it is 1 월광.
## It gathers the moonlight (GATHER s), then for STORM s sprays golden piercing feathers over a fan in
## bursts of 2 or 3 (projectile · magic): storm_count = BASE + PER_MOON per 월광 + PER_LUCK per LUCK_STEP 행운
## above the base.
## State: powFeathers ([[x, y, angle], ...] on the ground), powMoon (월광 of this cast).
## The cast (`a`) holds phase (lift / return / gather / storm), pt (s into the phase), total, fired, next.
const SPEED: float = 760
const FLIGHT: float = 460
const SHIELD_FACTOR: float = 2.0
const LIFT: float = .4
const RETURN_SPEED: float = 1100
const RETURN_MAX: float = 1.6
const GATHER: float = .6
const STORM: float = 3.0
const BASE: int = 5
const PER_MOON: int = 2
const LUCK_STEP: float = 5
const PER_LUCK: int = 2
const FAN: float = .5
const GOLD_SPEED: float = 1250
const GOLD_FLIGHT: float = 620

static func feathers(u) -> Array:return u.character_specific_state.get("powFeathers",[])
static func moon(u) -> int:return int(u.state_value("powMoon"))
static func storm_count(u) -> int:
	var luck: float=u.combat_stats.luck if u.combat_stats!=null else UnitStatTable.BASE_LUCK
	return BASE+PER_MOON*moon(u)+PER_LUCK*int(floorf(maxf(0,luck-UnitStatTable.BASE_LUCK)/LUCK_STEP))

func release_basic(u) -> void:
	shoot(u,u.combat.aim_angle,UnitStatTable.raw(u,&"basic"),{"dmg":&"basic","kind":"powFeather","piercing":true,"speed":SPEED,"radius":14,"life":FLIGHT/SPEED,"shield_factor":SHIELD_FACTOR})

## A feather at the end of its flight (or at the edge of the field) lies down there; returning ones
## steer to it and count as 월광 when they reach it.
func projectile_tick(u,dt: float) -> void:
	for p in u.battle.projectiles:
		if p.source!=u or not p.live:continue
		if p.kind=="powFeather":
			var edge: bool=p.position.x<26 or p.position.y<26 or p.position.x>ArenaMap.side-26 or p.position.y>ArenaMap.side-26
			if p.lifetime<=dt*1.5 or edge:
				_drop(u,MovementController.clamp_position(p.position),p.velocity.angle());p.live=false;p.attack_instance.life=0
		elif p.kind=="powReturn":
			if not u.alive:p.live=false;p.attack_instance.life=0;continue
			var gap: Vector2=u.position-p.position
			if gap.length()<30*u.combat_scale():
				p.live=false;p.attack_instance.life=0;u.set_state("powMoon",float(moon(u)+1))
				u.battle.emit_combat_event(&"powder_catch",u.position,{"actor_id":u.battle_id,"moon":moon(u)})
				continue
			p.velocity=gap.normalized()*RETURN_SPEED;p.attack_instance.velocity=p.velocity
func _drop(u,at: Vector2,angle: float) -> void:
	var list: Array=feathers(u).duplicate()
	list.append([at.x,at.y,angle])
	u.character_specific_state["powFeathers"]=list
	u.battle.emit_combat_event(&"powder_drop",at,{"actor_id":u.battle_id})

func can_ultimate(u,_t) -> bool:return u.enemies(false).any(func(e):return e.alive and not e.unavailable())
func ultimate_target(u):return u.nearest_enemy()
func release_ultimate(u,a: Dictionary,dt: float) -> bool:
	if not a.has("phase"):
		a["phase"]="lift";a["pt"]=0.0;u.set_state("powMoon",0.0)
		u.battle.emit_combat_event(&"powder_lift",u.position,{"actor_id":u.battle_id,"count":feathers(u).size()})
	a.pt=float(a.pt)+dt
	match str(a.phase):
		"lift":
			if float(a.pt)<LIFT:return false
			for f in feathers(u):
				var from:=Vector2(float(f[0]),float(f[1]))
				var p=shoot(u,(u.position-from).angle(),UnitStatTable.raw(u,&"recall"),{"dmg":&"recall","kind":"powReturn","piercing":true,"speed":RETURN_SPEED,"radius":16,"life":RETURN_MAX+.3,"impulse":0,"ultimate":true})
				p.position=from;p.previous_position=from;p.attack_instance.position=from;p.attack_instance.start_position=from
			u.character_specific_state["powFeathers"]=[]
			a.phase="return";a.pt=0.0
		"return":
			var flying: bool=u.battle.projectiles.any(func(p):return p.source==u and p.live and p.kind=="powReturn")
			if flying and float(a.pt)<RETURN_MAX:return false
			a.phase="gather";a.pt=0.0
			u.battle.emit_combat_event(&"powder_gather",u.position,{"actor_id":u.battle_id,"moon":moon(u)})
		"gather":
			if float(a.pt)<GATHER:return false
			a.phase="storm";a.pt=0.0;a["total"]=storm_count(u);a["fired"]=0;a["next"]=0.0
		"storm":
			var total: int=int(a.total);var gap: float=STORM/ceilf(total/2.5)
			a.next=float(a.next)-dt
			while int(a.fired)<total and (float(a.next)<=0 or float(a.pt)>=STORM):
				var shots: int=mini(total-int(a.fired),2+u.battle.rng.randi_range(0,1))
				var t=ultimate_target(u);var aim: float=(t.position-u.position).angle() if t!=null else u.facing
				u.facing=aim
				for i in range(shots):
					shoot(u,aim+u.battle.rng.randf_range(-FAN,FAN),UnitStatTable.raw(u,&"storm"),{"dmg":&"storm","kind":"powGold","piercing":true,"speed":GOLD_SPEED,"radius":15,"life":GOLD_FLIGHT/GOLD_SPEED,"ultimate":true})
				a.fired=int(a.fired)+shots;a.next=float(a.next)+gap*u.battle.rng.randf_range(.6,1.4)
				u.battle.emit_combat_event(&"powder_volley",u.position,{"actor_id":u.battle_id,"angle":aim})
			if int(a.fired)<total:return false
			u.set_state("powMoon",0.0);return true
	return false
func ultimate_danger(u,observer,_a: Dictionary) -> bool:return observer.position.distance_to(u.position)<GOLD_FLIGHT
func debug_state(u) -> String:return "feathers:%d moon:%d"%[feathers(u).size(),moon(u)]
