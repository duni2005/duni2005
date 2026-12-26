class_name CharacterVisuals
extends RefCounted
## Visual vocabulary only; every cue reads an existing live state/attack.
const ABILITIES=["검격 · 반격","화살 · 도탄","마법탄 · 블랙홀","단검 · 은신","방패 · 보호","빛 · 치유","조준 · 관통탄","산탄 · 장전","붙잡기 · 승부","연속 펀치 · 링","특대검 · 방어태세","박치기 · 축소","처형 · 성장","폭탄 · 도화선","연격 · 일섬","미사일 · CC 추적","교대 강타 · 축복","펀치 · 구조","포탄 · 화염","성자 · 광분","연쇄번개 · 감전","반사광 · 거울","별 · 은하 영역","연사 · 반동","포획 · 유닛 발사","실 · 조종","망치 · 말뚝","기관차 · 관통","광선 · 위치 교환","택배 · 배달","전류 · 자기 결속","얼음 수정 · 빙결 폭풍","화염 분사 · 기름 불장판","대시 폭풍 · 돌풍","탄창 7발 · 목표지정","몸통 박치기 · 낙하 · 분열","깃털 세례 · 흉내","바늘 · 매혹","지팡이 · 역병 안개","지면 강타 · 증기 폭발","불의 검 · 화염 회전 베기","얼음 몽둥이 · 거대 눈덩이","밀치기 · 선물 배달","회전 돌진 · 폭주 회전","데저트 이글 · 현상금 집행","증폭/억제 약물 · 인지 각성 약물","일반 타격 · 무기 놓치기","산탄 · 빠른 장전","왕검 · 근위대 소환","물어뜯기 · 신수의 돌진"]
const PROJECTILE_COLORS={"lightning":Color("b8d3ff"),"slimeBlob":Color("8fe06a"),"bomb":Color("ffb361"),"tankShell":Color("eab465"),"steelSword":Color("ffc34a"),"redSlash":Color("ff5a5a"),"ashArrow":Color("ff8a4a"),"sunSeed":Color("fff0b0"),"scoutBlade":Color("c88cff"),"moonRevolver":Color("9a6aff"),"sorcererBolt":Color("b8c8ff"),"manaBolt":Color("8fd0ff"),"artilleryShell":Color("eab465"),"towerShell":Color("b9a8ff"),"mirrorLight":Color("f6b5ec"),"mirrorReflection":Color("ff94d7"),"star":Color("a8a7ff"),"missile":Color("ffa2a2"),"controlThread":Color("dcb0ff"),"sharpThread":Color("d4c7ff"),"frogTongue":Color("ffc4c3"),"swordWave":Color("fff2bd"),"starlight":Color("ffe79a"),"frostCrescent":Color("cfefff")}
static func active_badge(u: BattleUnit) -> String:
	if u.state_value("bomberFuse",-1)>=0:return "도화선"
	if u.state_value("guardRemaining")>0:return "방어태세"
	if u.state_value("mirrorReflectTime")>0:return "반사"
	if u.state_value("paladinBlessingTime")>0:return "축복"
	if u.state_value("shockStacks")>0:return "감전"
	if not u.frog_action.is_empty():return "포획"
	if not u.hero_rescue.is_empty():return "구조"
	if u.data.type_id==6 and u.combat_state==CombatController.State.WINDUP:return "조준"
	return ""
