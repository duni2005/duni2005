class_name DreamKnightAbility
extends CharacterAbility
## 꿈결의 기사 (희귀, 꿈의 파편 · 수호; 물리 탱커).
## Basic 메이스: a full circle swing (physical · vortex · melee · area) that knocks back; the damage it
## deals is split as shields among the allies around it (SHARE_RADIUS).
## Ultimate 몽환: a dream zone (ZONE_RADIUS) for ZONE_TIME s where it stands. For its side inside it:
## (and the knight itself, wherever it stands) no damage from enemies outside it, defense +DEFENSE, and every shield given becomes a heal of
## HEAL_SHIELD of the shield + HEAL_MAGIC of the 꿈결의 기사's magic damage.
## State: dreamTime (zone time left; it runs on if the knight falls), dreamAt (zone centre).
const SHARE_RADIUS: float = 220
const SHARE_TIME: float = 4.0
const ZONE_TIME: float = 5.0
const ZONE_RADIUS: float = 230
const DEFENSE: float = .25
const HEAL_SHIELD: float = .5
const HEAL_MAGIC: float = .2
static var _healing: bool = false

static func zone_radius(u) -> float:return ZONE_RADIUS*u.combat_scale()
## The knights whose 몽환 zone covers `u` (its own side's zones only). A knight's own zone always
## covers the knight itself, wherever it stands.
static func zones_over(u) -> Array:
	if u==null or not is_instance_valid(u) or u.battle==null:return []
	return u.battle.units.filter(func(k):return k.state_value("dreamTime")>0 and k.team==u.team and k.data.type_id==CharacterCatalog.DREAM_KNIGHT and (k==u or u.position.distance_to(k.character_specific_state.get("dreamAt",k.position))<=zone_radius(k)))
static func in_zone(u) -> bool:return u.alive and not zones_over(u).is_empty()
## An ally inside a zone takes no damage from an enemy standing outside that zone.
static func shelters(target,source) -> bool:
	if not is_instance_valid(source) or source.team==target.team:return false
	for k in zones_over(target):
		if source.position.distance_to(k.character_specific_state.get("dreamAt",k.position))>zone_radius(k):return true
	return false
## A shield given to an ally inside a zone heals instead (CharacterAbility.shield_gain). True if it did.
static func dream_heal(target,amount: float) -> bool:
	if _healing or amount<=0 or not target.alive:return false
	var over: Array=zones_over(target)
	if over.is_empty():return false
	var k=over[0];_healing=true
	var healed: float=restore_hp(target,amount*HEAL_SHIELD+UnitStatTable.damage_stat(k,&"magic")*HEAL_MAGIC,k)
	_healing=false
	target.battle.emit_combat_event(&"dream_heal",target.position,{"actor_id":target.battle_id,"amount":healed})
	return true
func dealt_damage(u,target,actual: float,options: Dictionary) -> void:
	if options.get("dmg",&"")!=&"basic" or actual<=0 or target.team==u.team:return
	var near: Array=u.friends().filter(func(v):return v!=u and v.alive and v.position.distance_to(u.position)<=SHARE_RADIUS*u.combat_scale())
	if near.is_empty():return
	for a in near:
		a.shield_hp+=shield_gain(a,actual/near.size(),u);a.shield_remaining=maxf(a.shield_remaining,SHARE_TIME)
	u.battle.emit_combat_event(&"dream_share",u.position,{"actor_id":u.battle_id,"to":near.map(func(v):return v.battle_id)})
func can_ultimate(u,t) -> bool:return t!=null and t.position.distance_to(u.position)<=zone_radius(u)*1.2
func release_ultimate(u,_a: Dictionary,_dt: float) -> bool:
	u.set_state("dreamTime",ZONE_TIME);u.character_specific_state["dreamAt"]=u.position
	u.battle.emit_combat_event(&"dream_cast",u.position,{"actor_id":u.battle_id,"radius":zone_radius(u)})
	return true
## Every unit, every tick (ElementEffects.advance, a fallen knight's too).
static func upkeep(u,dt: float) -> void:
	u.set_state("dreamTime",maxf(0,u.state_value("dreamTime")-dt))
	if u.state_value("dreamTime")<=0:u.character_specific_state.erase("dreamAt")
func debug_state(u) -> String:return "dream" if u.state_value("dreamTime")>0 else ""
