class_name ItemRewards
extends RefCounted
## Rolls items from the shared grade table (ItemTuning.FLOOR_ODDS): a grade first, then an item
## of that grade, evenly. 전설 the run already owns never shows again, 고대 never in the tower, and
## one roll of several items never repeats an item.

## Grade odds (%) for a 0-based floor index, grades below `min_grade` cut out (the rest keep
## their ratio).
static func odds(floor_index: int,min_grade: StringName=&"common") -> Dictionary:
	var floor_number: int=clampi(floor_index+1,1,20);var row: Dictionary=ItemTuning.FLOOR_ODDS[0]
	for candidate in ItemTuning.FLOOR_ODDS:
		if floor_number>=int(candidate.floors[0]) and floor_number<=int(candidate.floors[1]):row=candidate
	var out: Dictionary={};var lowest: int=ItemTuning.GRADES.find(min_grade)
	for grade in [&"common",&"rare",&"epic",&"legendary"]:
		if ItemTuning.GRADES.find(grade)>=lowest:out[grade]=float(row.get(String(grade),0))
	return out
## The odds for this run: 멀티 대전 has its own table by round (ItemTuning.MULTI_ODDS, 고대 included).
static func run_odds(run: RunState,floor_index: int,min_grade: StringName=&"common") -> Dictionary:
	if run==null or not run.run_id.begins_with("pvp_"):return odds(floor_index,min_grade)
	var row: Dictionary=ItemTuning.MULTI_ODDS[clampi(floor_index,0,ItemTuning.MULTI_ODDS.size()-1)]
	var out: Dictionary={};var lowest: int=ItemTuning.GRADES.find(min_grade)
	for grade in ItemTuning.GRADES:
		if ItemTuning.GRADES.find(grade)>=lowest:out[grade]=float(row.get(String(grade),0))
	return out
## Grade odds of a won room's clear reward (the floor table cut to the room's lowest grade).
static func reward_odds(node: RoomState) -> Dictionary:
	return odds(node.floor_index,ItemTuning.REWARD_MIN_GRADE.get(node.room_type,&"common"))
## 행운: every LUCK_PER_POINT luck moves 1%p from the lowest grade still left to the grades above
## it (in their ratio).
const LUCK_PER_POINT: float = 10
static func lucky(grade_odds: Dictionary,luck: float) -> Dictionary:
	var out: Dictionary=grade_odds.duplicate();var left: float=maxf(0,luck)/LUCK_PER_POINT
	var grades: Array=[&"common",&"rare",&"epic",&"legendary"].filter(func(g):return out.has(g))
	for i in range(grades.size()-1):
		var take: float=minf(float(out[grades[i]]),left)
		if take<=0:continue
		var higher: Array=grades.slice(i+1);var weight: float=0
		for g in higher:weight+=float(out[g])
		for g in higher:out[g]=float(out[g])+take*(float(out[g])/weight if weight>0 else (1.0 if g==higher[0] else 0.0))
		out[grades[i]]=float(out[grades[i]])-take;left-=take
	return out
## Legendary items still unowned this run (owned = in the inventory, worn or not).
static func owned_legendaries(run: RunState) -> Array:
	var out: Array=[]
	for item in run.inventory:
		if not item.consumed and ItemCatalog.grade_of(item.kind)==&"legendary":out.append(item.kind)
	return out
## `count` different items rolled with `grade_odds`. Grades that have run out of candidates are
## skipped (their share goes to the others); fewer items come back only when nothing is left.
static var _bases: Dictionary={}
static func roll(rng: RandomNumberGenerator,grade_odds: Dictionary,count: int=1,exclude: Array=[]) -> Array[StringName]:
	var out: Array[StringName]=[]
	if count<=0:return out
	# Each grade's pool without the excluded kinds, kept per exclusion list (map generation rolls
	# the same one over a thousand times); later picks only drop what is already in `out`.
	var key: int=exclude.hash()
	if not _bases.has(key):
		if _bases.size()>32:_bases.clear()
		var skip: Dictionary={}
		for k in exclude:skip[StringName(k)]=true
		var built: Dictionary={}
		for grade in ItemCatalog.POOLS:built[grade]=ItemCatalog.POOLS[grade].filter(func(k):return not skip.has(StringName(k)))
		_bases[key]=built
	var base: Dictionary=_bases[key]
	for i in range(count):
		var pools: Dictionary={};var total: float=0
		for grade in grade_odds:
			var pool: Array=base[grade] if out.is_empty() else base[grade].filter(func(k):return not k in out)
			if pool.is_empty() or float(grade_odds[grade])<=0:continue
			pools[grade]=pool;total+=float(grade_odds[grade])
		if pools.is_empty():break
		var pick: float=rng.randf()*total;var grade: StringName=pools.keys().back()
		for g in pools:
			pick-=float(grade_odds[g])
			if pick<0:grade=g;break
		var pool: Array=pools[grade];out.append(pool[rng.randi_range(0,pool.size()-1)])
	return out
## One item from the floor table for this run (owned 전설 excluded).
static func one(rng: RandomNumberGenerator,run: RunState,floor_index: int,min_grade: StringName=&"common") -> StringName:
	var picked: Array[StringName]=roll(rng,run_odds(run,floor_index,min_grade),1,owned_legendaries(run))
	return picked[0] if not picked.is_empty() else &"warmNecklace"
