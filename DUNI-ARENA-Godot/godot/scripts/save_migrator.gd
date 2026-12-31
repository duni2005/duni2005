class_name SaveMigrator
extends RefCounted
## Brings older saves up to the current schema before validation. Steps work on a copy of the raw
## document, never on combat/domain objects.
## v2: members store total experience instead of a level, the run stores sortie upgrades, and the
## promotion event room is gone.
## v3: events record token shop purchases.
## v4: items store their blacksmith enhancement.
## v5: the run stores mango faith.
## v6: the run stores guild expansion (roster size and recruit odds upgrades).
## v7: items by grade (0.94): the 40 removed combined items are taken away and refunded, rooms
## store their item reward pick, blacksmith trade counts are dropped.
## v8: items store a variant (프리즘 조각's element) and a growth stage (망고 씨앗) (0.95).
## v9: 아이템 재점검 (0.96): the eleven replaced items become their replacements (inventory, reward
## picks, shop shelves) with a one-time notice; 저주받은 왕관's max-HP decay is dropped.
## v10: strategy card rework: a card keeps its kind; a cooldown counted in floors becomes the wins
## still to go (capped at the card's new cooldown), floor-use records are dropped, and the run
## stores the card loadout and the last loadout.
## v11: card kinds (active / passive) and five passive cards (0.99): owned cards, cooldowns and
## loadouts are kept as they are.
## v12: tower enemies wear items (0.99.7): enemies already generated wear none.
## v16: shops record how many times they were rerolled (0.109.5).
## v17: recruit rooms can be locked for the next one (0.115.9).
## v18: 모집 강화 keeps a gauge toward the next odds level (0.116.172).
## v19: the run keeps a 길드 계획 (planned unit types) (0.116.175).
const CURRENT_VERSION=21
const MIGRATION_LABEL="potions-v21"
static func prepare(value: Variant) -> SaveLoadResult:
	if not value is Dictionary or not SaveValueCodec.integer(value.get("schema_version")):
		return SaveLoadResult.failure(SaveLoadResult.Code.VALIDATION_ERROR,"schema_required")
	var document: Dictionary=value
	if int(document.schema_version)==1:document=v1_to_v2(document)
	if int(document.schema_version)==2:document=v2_to_v3(document)
	if int(document.schema_version)==3:document=v3_to_v4(document)
	if int(document.schema_version)==4:document=v4_to_v5(document)
	if int(document.schema_version)==5:document=v5_to_v6(document)
	if int(document.schema_version)==6:document=v6_to_v7(document)
	if int(document.schema_version)==7:document=v7_to_v8(document)
	if int(document.schema_version)==8:document=v8_to_v9(document)
	if int(document.schema_version)==9:document=v9_to_v10(document)
	if int(document.schema_version)==10:document=v10_to_v11(document)
	if int(document.schema_version)==11:document=v11_to_v12(document)
	if int(document.schema_version)==12:document=v12_to_v13(document)
	if int(document.schema_version)==13:document=v13_to_v14(document)
	if int(document.schema_version)==14:document=v14_to_v15(document)
	if int(document.schema_version)==15:document=v15_to_v16(document)
	if int(document.schema_version)==16:document=v16_to_v17(document)
	if int(document.schema_version)==17:document=v17_to_v18(document)
	if int(document.schema_version)==18:document=v18_to_v19(document)
	if int(document.schema_version)==19:document=v19_to_v20(document)
	if int(document.schema_version)==20:document=v20_to_v21(document)
	if int(document.schema_version)!=CURRENT_VERSION:return SaveLoadResult.failure(SaveLoadResult.Code.UNSUPPORTED_VERSION,"unsupported_schema")
	var result:=SaveLoadResult.new();result.document=document;return result
## Levels become the experience that reaches them, runs start without sortie upgrades, and a
## promotion room becomes a supply (treasure) room. Malformed records are left for the validator.
static func v1_to_v2(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=2;document.migration_version=MIGRATION_LABEL
	var run=document.get("run")
	if not run is Dictionary:return document
	run["sortie_level"]=0
	for member in run.get("guild_members",[]) if run.get("guild_members") is Array else []:
		if member is Dictionary and member.has("level"):
			var level=member.level;member.erase("level")
			member["total_exp"]=GrowthRules.exp_for_level(clampi(int(level),0,10)) if SaveValueCodec.integer(level) else level
	var tower=run.get("tower");var map=tower.get("map") if tower is Dictionary else null
	for room in map.get("rooms",[]) if map is Dictionary and map.get("rooms") is Array else []:
		if not room is Dictionary:continue
		var event=room.get("event")
		if event is Dictionary:
			event.erase("promotion_limit");event.erase("promotion_used")
		if room.get("event_type")=="promotion":
			room.event_type="supply"
			if event is Dictionary:
				event.merge({"event_type":"supply","choices":["heal","guild","gold","loot"],"treasure_kind":"item","treasure_reward":"warmNecklace"},true)
	return document
## Every stored event gets an empty token shop purchase record.
static func v2_to_v3(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=3;document.migration_version=MIGRATION_LABEL
	var run=document.get("run");var tower=run.get("tower") if run is Dictionary else null;var map=tower.get("map") if tower is Dictionary else null
	for room in map.get("rooms",[]) if map is Dictionary and map.get("rooms") is Array else []:
		if room is Dictionary and room.get("event") is Dictionary and not room.event.has("purchases"):room.event["purchases"]={}
	return document
## Every item starts unenhanced.
static func v3_to_v4(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=4;document.migration_version=MIGRATION_LABEL
	var run=document.get("run")
	for item in run.get("inventory",[]) if run is Dictionary and run.get("inventory") is Array else []:
		if item is Dictionary and not item.has("enhance"):item["enhance"]=0
	return document
## Runs start without mango faith.
static func v4_to_v5(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=5;document.migration_version=MIGRATION_LABEL
	if document.get("run") is Dictionary and not document.run.has("mango_faith"):document.run["mango_faith"]=0
	return document
static func v5_to_v6(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=6;document.migration_version=MIGRATION_LABEL
	if document.get("run") is Dictionary:
		for field in ["roster_level","odds_level"]:
			if not document.run.has(field):document.run[field]=0
	return document
## Combined items that no longer exist leave the inventory (worn or not) and their two
## materials' shop price comes back as gold; the run keeps a note shown once after continuing.
## Rooms get an empty item reward; blacksmith trade counts are dropped.
static func v6_to_v7(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=7;document.migration_version=MIGRATION_LABEL
	var run=document.get("run")
	if not run is Dictionary:return document
	var kept: Array=[];var refunded: Array=[];var gold: int=0;var gone: Dictionary={}
	for item in run.get("inventory",[]) if run.get("inventory") is Array else []:
		if item is Dictionary and item.get("kind") is String and ItemCatalog.removed_combination(item.kind):
			gone[int(item.get("item_id",0))]=true
			if not item.get("consumed",false):gold+=ItemCatalog.refund(item.kind);refunded.append(item.kind)
			continue
		kept.append(item)
	if run.get("inventory") is Array:run.inventory=kept
	# Receipts that made a removed item point nowhere now.
	if run.get("inventory_receipts") is Dictionary:
		for receipt in run.inventory_receipts.keys():
			if SaveValueCodec.integer(run.inventory_receipts[receipt]) and gone.has(int(run.inventory_receipts[receipt])):run.inventory_receipts.erase(receipt)
	if gold>0 and SaveValueCodec.integer(run.get("gold")):
		run.gold=int(run.gold)+gold
		# The save list shows gold from the metadata; it must match the run.
		if document.get("metadata") is Dictionary and document.metadata.has("gold"):document.metadata.gold=run.gold
	run["item_notice"]=refund_notice(refunded,gold)
	var tower=run.get("tower");var map=tower.get("map") if tower is Dictionary else null
	for room in map.get("rooms",[]) if map is Dictionary and map.get("rooms") is Array else []:
		if not room is Dictionary:continue
		if not room.has("item_choices"):room["item_choices"]=[]
		if not room.has("item_choice"):room["item_choice"]=""
		var event=room.get("event")
		if event is Dictionary and event.get("purchases") is Dictionary:event.purchases.erase("trade")
	return document
## Every item gets an empty variant and growth stage 0 (no 0.94 item has either).
static func v7_to_v8(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=8;document.migration_version=MIGRATION_LABEL
	var run=document.get("run")
	if run is Dictionary and run.get("inventory") is Array:
		for item in run.inventory:
			if not item is Dictionary:continue
			if not item.has("variant"):item["variant"]=""
			if not item.has("growth"):item["growth"]=0
	return document
## Replaced items take their replacement's kind wherever the run names an item.
static func v8_to_v9(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=9;document.migration_version=MIGRATION_LABEL
	var run=document.get("run")
	if not run is Dictionary:return document
	var changed: Array=[]
	var swap:=func(kind):return String(ItemCatalog.REPLACED.get(StringName(str(kind)),StringName(str(kind))))
	for item in run.get("inventory",[]) if run.get("inventory") is Array else []:
		if item is Dictionary and item.get("kind") is String and ItemCatalog.REPLACED.has(StringName(item.kind)):
			if not item.get("consumed",false):changed.append(item.kind)
			item.kind=swap.call(item.kind);item["enhance"]=0
	var tower=run.get("tower");var map=tower.get("map") if tower is Dictionary else null
	for room in map.get("rooms",[]) if map is Dictionary and map.get("rooms") is Array else []:
		if not room is Dictionary:continue
		if room.get("item_choices") is Array:room.item_choices=room.item_choices.map(swap)
		if room.get("item_choice") is String and room.item_choice!="":room.item_choice=swap.call(room.item_choice)
		var shop=room.get("shop")
		if shop is Dictionary and shop.get("offers") is Array:
			for offer in shop.offers:
				if offer is Dictionary and offer.get("category")=="equipment" and offer.get("kind") is String:offer.kind=swap.call(offer.kind)
	var members=run.get("guild_members")
	for member in members.values() if members is Dictionary else members if members is Array else []:
		if member is Dictionary and member.get("character_specific_state") is Dictionary:member.character_specific_state.erase("crownDecay")
	if not changed.is_empty():
		var names: Array=changed.map(func(k):return "%s → %s"%[k,ItemCatalog.get_item(ItemCatalog.REPLACED[StringName(k)]).display_name])
		var note: String="아이템 재점검으로 바뀐 아이템 %d개: %s"%[changed.size(),", ".join(names)]
		run["item_notice"]=(str(run.get("item_notice",""))+"\n" if str(run.get("item_notice",""))!="" else "")+note
	return document
static func v9_to_v10(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=10;document.migration_version=MIGRATION_LABEL
	var run=document.get("run")
	if not run is Dictionary:return document
	var tower=run.get("tower");var unlocked: int=int(tower.get("unlocked_floor",0)) if tower is Dictionary and SaveValueCodec.integer(tower.get("unlocked_floor")) else 0
	for card in run.get("strategy_cards",[]) if run.get("strategy_cards") is Array else []:
		if not card is Dictionary:continue
		var data: StrategyCardData=StrategyCardCatalog.get_card(StringName(str(card.get("kind",""))))
		var waiting: int=maxi(0,int(card.get("ready_floor",0))-unlocked) if SaveValueCodec.integer(card.get("ready_floor")) else 0
		card["wins_left"]=mini(waiting,data.cooldown_wins) if data!=null and data.cooldown_type==&"cooldown" else 0
		for old in ["used_depth","used_floors","ready_floor"]:card.erase(old)
	run["card_loadout"]=[];run["last_card_loadout"]=[]
	return document
static func v10_to_v11(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=11;document.migration_version=MIGRATION_LABEL
	return document
static func v11_to_v12(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=12;document.migration_version=MIGRATION_LABEL
	var run=document.get("run");var tower=run.get("tower") if run is Dictionary else null;var map=tower.get("map") if tower is Dictionary else null
	for room in map.get("rooms",[]) if map is Dictionary and map.get("rooms") is Array else []:
		var encounter=room.get("encounter") if room is Dictionary else null
		for spawn in encounter.get("enemies",[]) if encounter is Dictionary and encounter.get("enemies") is Array else []:
			if spawn is Dictionary and not spawn.has("items"):spawn["items"]=[]
	return document
## 시련 (0.99.16): rooms start without; SaveSnapshotLoader gives the ones not yet entered theirs.
static func v12_to_v13(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=13;document.migration_version=MIGRATION_LABEL
	var run=document.get("run");var tower=run.get("tower") if run is Dictionary else null;var map=tower.get("map") if tower is Dictionary else null
	for room in map.get("rooms",[]) if map is Dictionary and map.get("rooms") is Array else []:
		if room is Dictionary and not room.has("trials"):room["trials"]=[];room["trials_set"]=false
	return document
## 구조물 시련 (0.99.19): rooms start with no field objects (no saved room has a 구조물 trial yet).
static func v13_to_v14(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=14;document.migration_version=MIGRATION_LABEL
	var run=document.get("run");var tower=run.get("tower") if run is Dictionary else null;var map=tower.get("map") if tower is Dictionary else null
	for room in map.get("rooms",[]) if map is Dictionary and map.get("rooms") is Array else []:
		if room is Dictionary and not room.has("field_objects"):room["field_objects"]=[]
	return document
## Runs start without synergy progress (신성, 월급, 마법 토큰).
static func v14_to_v15(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=15;document.migration_version=MIGRATION_LABEL
	if document.get("run") is Dictionary and not document.run.has("synergy_state"):document.run["synergy_state"]={}
	return document
## 상점 리롤: shops already rolled have not been rerolled.
static func v15_to_v16(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=16;document.migration_version=MIGRATION_LABEL
	var run=document.get("run");var tower=run.get("tower") if run is Dictionary else null;var map=tower.get("map") if tower is Dictionary else null
	for room in map.get("rooms",[]) if map is Dictionary and map.get("rooms") is Array else []:
		if room is Dictionary and room.get("shop") is Dictionary and not room.shop.has("rerolls"):room.shop["rerolls"]=0
	return document
static func v16_to_v17(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=17;document.migration_version=MIGRATION_LABEL
	var run=document.get("run")
	if run is Dictionary:run["recruit_lock"]=[];run["recruit_lock_room"]=""
	return document
static func v17_to_v18(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=18;document.migration_version=MIGRATION_LABEL
	if document.get("run") is Dictionary and not document.run.has("odds_progress"):document.run["odds_progress"]=0
	return document
static func v18_to_v19(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=19;document.migration_version=MIGRATION_LABEL
	if document.get("run") is Dictionary and not document.run.has("guild_plan"):document.run["guild_plan"]=[]
	return document
static func v19_to_v20(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=20;document.migration_version=MIGRATION_LABEL
	if document.get("run") is Dictionary and not document.run.has("artifacts"):document.run["artifacts"]=[]
	return document
## 마녀 오두막: members carry the 약물 they drank.
static func v20_to_v21(source: Dictionary) -> Dictionary:
	var document: Dictionary=source.duplicate(true);document.schema_version=21;document.migration_version=MIGRATION_LABEL
	var members=document.run.get("guild_members") if document.get("run") is Dictionary else null
	if members is Array or members is Dictionary:
		for member in members.values() if members is Dictionary else members:
			if member is Dictionary and not member.has("potions"):member["potions"]={}
	return document
## "아이템 개편으로 사라진 조합 아이템 2개를 회수하고 520 G를 돌려드렸습니다." (empty when nothing changed)
static func refund_notice(kinds: Array,gold: int) -> String:
	if kinds.is_empty():return ""
	return "아이템 개편으로 사라진 조합 아이템 %d개(%s)를 회수하고 %d G를 돌려드렸습니다."%[kinds.size(),", ".join(kinds.map(func(k):return ItemCatalog.removed_name(k))),gold]
