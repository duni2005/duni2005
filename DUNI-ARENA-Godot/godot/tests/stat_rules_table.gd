extends SceneTree
## 스텟 개편 2단계: prints the proposed rule tables (markdown) to $OUT/STAGE2_TABLES.md:
## every skill's new formula, every item's % damage line as a flat stat, every damage synergy.
## Rules (STAGE2_RULES.md): one tag point adds 1% of the skill's Lv.1 damage, so "+1% tag" becomes
## "+1" with the same effect at Lv.1; REF = 50 (the average physical/magic damage of a Lv.1 unit)
## turns physical/magic damage % into flat points.
const REF: float = 50

func _initialize():
	var out: String=OS.get_environment("OUT") if OS.get_environment("OUT")!="" else "user://"
	var lines: PackedStringArray=[]
	lines.append_array(skills());lines.append("");lines.append_array(items());lines.append("");lines.append_array(synergies())
	var f:=FileAccess.open(out+"/STAGE2_TABLES.md",FileAccess.WRITE);f.store_string("\n".join(lines)+"\n")
	print("wrote ",out,"/STAGE2_TABLES.md")
	quit()

static func pct(v: float) -> String:
	var s: String=str(snappedf(v*100,.1));return s.trim_suffix(".0")+"%"
static func tag_name(t: StringName) -> String:return UnitStatTable.TAG_NAMES.get(t,String(t))

## "기본 10 + 물리 100% + 근접 23%" for one damage instance of unit type `t`.
static func formula(t: int,sp: Dictionary) -> String:
	var parts: PackedStringArray=[]
	if float(sp.base)>0:parts.append("기본 %s"%str(sp.base).trim_suffix(".0"))
	var ratio: float=float(sp.ratio)
	if ratio>0:
		var s:=UnitCombatStats.from_table(CharacterCatalog.all()[t])
		var coef: float=(float(sp.base)+(s.physical_damage if sp.kind==&"physical" else s.magic_damage)*ratio)/100
		var share: String=str(maxi(1,roundi(coef*100)))+"%"
		parts.append("%s %s"%[UnitStatTable.KIND_NAMES[sp.kind],pct(ratio)])
		for tag in sp.tags:parts.append("%s %s"%[tag_name(tag),share])
		if sp.skill==&"ultimate":parts.append("궁극기 %s"%share)
	if parts.is_empty():return "(특수: 다른 값에서 계산, 태그 계수 없음)"
	return " + ".join(parts)

func skills() -> PackedStringArray:
	var l: PackedStringArray=["## 1. 스킬 계산식 (기본 규칙 적용)","","| 유닛 | 스킬 | 종류 | 새 계산식 |","|---|---|---|---|"]
	for t in CharacterCatalog.playable()+CharacterCatalog.SUMMON_TYPES+CharacterCatalog.BOSS_TYPES:
		var table: Dictionary=UnitStatTable.DAMAGE.get(CharacterCatalog.NAMES[t],{})
		for key in table:
			var sp: Dictionary=UnitStatTable.spec(t,key)
			l.append("| %s | %s | %s | %s |"%[CharacterCatalog.all()[t].display_name,str(sp.label).replace("|","/"),UnitStatTable.SKILL_NAMES.get(sp.skill,""),formula(t,sp)])
	return l

func items() -> PackedStringArray:
	var l: PackedStringArray=["## 2. 아이템 환산 (피해 % → 정수)","","| 아이템 | 지금 | 바뀐 뒤 |","|---|---|---|"]
	var defs: Dictionary=ItemCatalog.all()
	for id in defs:
		var item: ItemData=ItemCatalog.get_item(id)
		if item==null:continue
		var old: PackedStringArray=[];var now: PackedStringArray=[]
		if item.physical_bonus>0:old.append("물리 피해 +"+pct(item.physical_bonus));now.append("물리 +%d"%roundi(item.physical_bonus*REF))
		if item.magic_bonus>0:old.append("마법 피해 +"+pct(item.magic_bonus));now.append("마법 +%d"%roundi(item.magic_bonus*REF))
		if item.element_bonus>0:old.append("속성 피해 +"+pct(item.element_bonus));now.append("모든 속성 +%d"%roundi(item.element_bonus*100))
		for tag in item.tag_bonuses:
			old.append("%s 피해 +%s"%[tag_name(tag),pct(float(item.tag_bonuses[tag]))]);now.append("%s +%d"%[tag_name(tag),roundi(float(item.tag_bonuses[tag])*100)])
		if item.ult_damage_bonus>0:old.append("궁극기 피해 +"+pct(item.ult_damage_bonus));now.append("궁극기 +%d"%roundi(item.ult_damage_bonus*100))
		if old.is_empty():continue
		l.append("| %s | %s | %s |"%[item.display_name," · ".join(old)," · ".join(now)])
	return l

func synergies() -> PackedStringArray:
	var l: PackedStringArray=["## 3. 시너지 환산 (단계별, 시너지 유닛 / 다른 아군)","","| 시너지 | 대상 | 지금 | 바뀐 뒤 |","|---|---|---|---|"]
	for key in SynergyCatalog.ORDER:
		var d: Dictionary=SynergyCatalog.DEFS[key]
		var target: String="";var own: Array=[];var ally: Array=[];var scale: float=100
		match d.effect:
			&"tag":
				target={&"magic":"마법",&"physical":"물리"}.get(d.tag,tag_name(d.tag))
				if d.tag in [&"magic",&"physical"]:scale=REF
				own=d.own;ally=d.ally
			&"element":target="모든 속성";own=d.own;ally=d.ally
			&"pressure":target="지속";own=d.dot;ally=d.dot
			&"area":target="범위";own=d.area;ally=d.area
			_:continue
		var was: PackedStringArray=[];var will: PackedStringArray=[]
		for i in range(own.size()):
			was.append("%s / %s"%[pct(float(own[i])),pct(float(ally[i]))])
			will.append("+%d / +%d"%[roundi(float(own[i])*scale),roundi(float(ally[i])*scale)])
		l.append("| %s | %s | %s | %s |"%[d.name,target," → ".join(was)," → ".join(will)])
	return l
