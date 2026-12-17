extends SceneTree
## 스텟 개편 1단계: the numbers to compare every later stage against. Writes three CSV files to
## $OUT (synergies off, level 1, no items):
##  - units.csv   every playable unit's base stats and each damage instance (raw value before
##                attack %, bonuses, critical hits and defense);
##  - team.csv    the unit with a 전사 and a 궁수 against a fixed 전사 · 궁수 · 마법사 team
##                (2 seeds x both sides): win rate, damage it dealt, battle length;
##  - tiers.csv   3 copies vs 3 copies round robin inside each recruit tier (2 seeds x both sides).
##  - kit.csv     (5단계) team.csv again with the unit wearing common stat items: one for its main
##                damage kind, one for its basic attack's first tag, 에테르 if it has an element.
## Run: godot --headless --path . -s tests/stat_baseline.gd  (OUT=dir, PARTS=units,team,tiers,kit, LEVEL=n)
const SEEDS: Array[int] = [3, 11]
const LIMIT: float = 75.0
## Every unit's level (env LEVEL, 7단계 level-up checks); 0 = recruited.
var LEVEL: int = int(OS.get_environment("LEVEL"))

func _initialize():call_deferred("run")

func run():
	var out: String=OS.get_environment("OUT") if OS.get_environment("OUT")!="" else "user://"
	var parts: String=OS.get_environment("PARTS") if OS.get_environment("PARTS")!="" else "units,team,tiers"
	if "units" in parts:_write(out+"/units.csv",units_rows())
	if "team" in parts:_write(out+"/team.csv",team_rows())
	if "tiers" in parts:_write(out+"/tiers.csv",tier_rows())
	if "kit" in parts:_write(out+"/kit.csv",team_rows(true))
	quit()

func _write(path: String,rows: Array) -> void:
	var f:=FileAccess.open(path,FileAccess.WRITE)
	for r in rows:f.store_line(",".join(r.map(func(v):return str(v))))
	print("wrote ",path," (",rows.size()-1," rows)")

func _name(t: int) -> String:return CharacterCatalog.all()[t].display_name

func units_rows() -> Array:
	var rows: Array=[["id","name","tier","main","hp","defense","phys_def","magic_def","physical","magic","key","skill","kind","base","ratio","tags","raw","label"]]
	for t in CharacterCatalog.playable():
		var data: UnitData=CharacterCatalog.all()[t];var s:=UnitCombatStats.from_table(data)
		var head: Array=[t,_name(t),data.recruit_tokens,UnitStatTable.main_kind(t),snappedf(s.max_hp,.1),snappedf(s.defense,.1),s.physical_defense,s.magic_defense,snappedf(s.physical_damage,.1),snappedf(s.magic_damage,.1)]
		var table: Dictionary=UnitStatTable.DAMAGE.get(CharacterCatalog.NAMES[t],{})
		if table.is_empty():rows.append(head+["","","","","","","",""])
		for key in table:
			var sp: Dictionary=UnitStatTable.spec(t,key)
			var raw: float=sp.base+(s.physical_damage if sp.kind==&"physical" else s.magic_damage)*sp.ratio
			rows.append(head+[key,sp.skill,sp.kind,sp.base,sp.ratio," ".join(sp.tags),snappedf(raw,.1),str(sp.label).replace(","," ")])
	return rows

## One battle; returns [winner team or -1, damage dealt by placement `watch`, seconds].
func fight(placements: Array,seed: int,watch: int=-1) -> Array:
	var setup:=CustomBattleSetup.new()
	for p in placements:
		setup.add(p[0],p[1],p[2])
		if LEVEL>0:setup.set_level(int(setup.entries[-1].id),LEVEL)
		for kind in (p[3] if p.size()>3 else []):setup.equip(int(setup.entries[-1].id),kind)
	var m:=BattleManager.new();m.auto_start=false;m.custom_mode=true;root.add_child(m)
	SynergyCatalog.enabled=false
	m.start_battle(setup.placements(),seed);m.set_physics_process(false)
	SynergyCatalog.enabled=true
	var t:=0.0
	while not m.finished and t<LIMIT:m.simulate(1.0/30);t+=1.0/30
	var w:int=-1
	if m.finished and m.result!=null and m.result.end_reason in [BattleEndReason.Value.VICTORY,BattleEndReason.Value.DEFEAT]:w=m.result.winner_team
	var dealt: float=0
	if watch>=0:
		for row in m.stats.rows.values():
			if int(row.type)==int(placements[watch][0]) and int(row.team)==int(placements[watch][1]):dealt=float(row.dealt);break
	root.remove_child(m);m.free()
	return [w,dealt,t]

const TAG_ITEMS = {&"projectile":&"quillHead",&"melee":&"steelKnuckle",&"explosion":&"powderPouch",&"area":&"broadBlade",&"dot":&"rustyNail"}
## The common stat items of the kit for unit type `t`.
func kit(t: int) -> Array:
	var items: Array=[&"woodSword" if UnitStatTable.main_kind(t)==&"physical" else &"staff"]
	var table: Dictionary=UnitStatTable.DAMAGE.get(CharacterCatalog.NAMES[t],{})
	var element: bool=false;var tag_item: StringName=&""
	for key in table:
		var sp: Dictionary=UnitStatTable.spec(t,key)
		if UnitStatTable.has_element(sp.tags):element=true
		if tag_item==&"" and sp.skill==&"basic":
			for tag in sp.tags:
				if TAG_ITEMS.has(tag):tag_item=TAG_ITEMS[tag];break
	if tag_item!=&"":items.append(tag_item)
	if element:items.append(&"ether")
	return items

func team_rows(with_kit: bool=false) -> Array:
	var rows: Array=[["id","name","tier","win_pct","avg_dealt","avg_seconds"]]
	for t in CharacterCatalog.playable():
		var score: float=0;var dealt: float=0;var time: float=0;var n: int=0
		for seed in SEEDS:
			for swap in [false,true]:
				var a: int=1 if swap else 0;var b: int=1-a
				var x: float=220 if a==0 else 580;var y: float=580 if a==0 else 220
				var r: Array=fight([[t,a,Vector2(x,400),kit(t) if with_kit else []],[0,a,Vector2(x+(40 if a==0 else -40),250)],[1,a,Vector2(x-(60 if a==0 else -60),550)],
					[0,b,Vector2(y-(40 if a==0 else -40),250)],[1,b,Vector2(y+(60 if a==0 else -60),550)],[2,b,Vector2(y,400)]],seed,0)
				score+=.5 if r[0]==-1 else (1.0 if r[0]==a else 0.0);dealt+=r[1];time+=r[2];n+=1
		rows.append([t,_name(t),CharacterCatalog.all()[t].recruit_tokens,snappedf(100*score/n,.1),roundi(dealt/n),snappedf(time/n,.1)])
		print("team ",_name(t)," ",rows[-1][3],"% ",rows[-1][4])
	return rows

func tier_rows() -> Array:
	var rows: Array=[["id","name","tier","win_pct","games"]]
	var all:=CharacterCatalog.all()
	for tier in range(1,6):
		var units: Array=CharacterCatalog.playable().filter(func(t):return all[t].recruit_tokens==tier)
		var score:={};var games:={}
		for u in units:score[u]=0.0;games[u]=0
		for i in range(units.size()):
			for j in range(i+1,units.size()):
				for seed in SEEDS:
					for swap in [false,true]:
						var a: int=units[j] if swap else units[i];var b: int=units[i] if swap else units[j]
						var p: Array=[]
						for k in range(3):p.append([a,0,Vector2(220,250+k*150)]);p.append([b,1,Vector2(580,250+k*150)])
						var w: int=fight(p,seed)[0]
						var aw: float=.5 if w==-1 else (1.0 if w==0 else 0.0)
						score[a]+=aw;score[b]+=1-aw;games[a]+=1;games[b]+=1
		for u in units:rows.append([u,_name(u),tier,snappedf(100*score[u]/maxi(1,games[u]),.1),games[u]])
		print("tier ",tier," done")
	return rows
