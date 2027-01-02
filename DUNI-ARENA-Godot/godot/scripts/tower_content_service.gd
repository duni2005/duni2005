class_name TowerContentService
extends RefCounted
## Pure content operations. UI sends IDs; no Nodes stored in content state.
const REROLL_COST = 150
const SHOP_REROLL_COST = 200
const SHOP_REROLL_STEP = 150
## Candidates per recruit room (rooms entered before 0.56.0 keep their three).
const RECRUIT_SLOTS = 5
## Hot spring: the bath gives living members HOT_SPRING_HEAL of max HP and HOT_SPRING_GAUGE of the
## ultimate gauge; the lottery costs HOT_SPRING_COST gold.
const HOT_SPRING_COST = 200
## 즉석 복권: the 1st prize (shown on the ticket) is won 4% of the time; otherwise one of LOTTERY_OTHER.
const LOTTERY_FIRST_CHANCE = .04
const LOTTERY_FIRST: Array[StringName] = [&"gold4000",&"tokens17",&"legendary3",&"ancient"]
const LOTTERY_OTHER: Array[StringName] = [&"gold300",&"miss",&"gold150",&"tokens2",&"common"]
const HOT_SPRING_HEAL = .1
## 보물상자 "생존 유닛 회복": living members heal this share of max HP.
const SUPPLY_HEAL = .17
const HOT_SPRING_GAUGE = .1
## Shops that add 재각인 (1-2) apart from the item stock (0.99.8).
const REENGRAVE_SHOP_CHANCE = .5
## Guild rest: how many dead members one revive brings back (at 20% HP).
## 길드 휴식소: one of player HP, resources, living members' HP or reviving dead members (20% HP).
const REST_PLAYER_HP = 20
const REST_GOLD = 400
const REST_TOKENS = 2
const REST_HEAL = .4
const REST_REVIVE_LIMIT = 4
const REST_REVIVE_HP = .2
## Token shop event offers: token price and how many times each can be bought in one visit
## (0 = no limit). revive: one chosen dead member at 20% HP; heal: every living member +5% HP;
## item: a random item from the floor table; card: a random strategy card; restore: one chosen
## living member to full.
## Mango sapling: a free revive of one dead member, and one of an offering of MANGO_OFFERING gold
## for one faith stack or (when faith is held on entry) a blessing that spends all faith for gold.
## Each once per room; offering and blessing exclude each other (0.99.8).
const MANGO_OFFERING = 200
const MANGO_LIMITS = {&"revive":{"limit":1},&"offer":{"limit":1},&"bless":{"limit":1}}
## Blessing gold for `faith` stacks: 500, 700, 1000, 1400, 1900... (each step 100 more than the last).
## The offering / blessing choice is still open (neither taken in this room).
static func mango_open(e: EventState) -> bool:return int(e.purchases.get("offer",0))+int(e.purchases.get("bless",0))==0
static func blessing_gold(faith: int) -> int:return 400+50*faith*(faith+1) if faith>0 else 0
## Gambler's room: each game once per room for GAMBLE_COST gold. The roulette lands on one of
## ROULETTE's equal slots; at dice, three dice against the gambler's three, the higher total
## pays double the stake and a tie returns it.
const GAMBLE_COST = 200
const GAMBLE_LIMITS = {&"roulette":{"limit":1},&"dice":{"limit":1}}
const ROULETTE = [&"miss",&"gold100",&"gold300",&"gold600",&"gold1000",&"tokens2",&"item",&"card"]
## The roulette "아이템" slot uses its own grade odds (ItemTuning.ROULETTE_ODDS).
## Per-visit purchase limits of the open events, offer name -> {"limit"}.
static func purchase_limits(event_type: StringName) -> Dictionary:
	match event_type:
		&"tokenShop":return TOKEN_SHOP
		&"mangoSapling":return MANGO_LIMITS
		&"gambler":return GAMBLE_LIMITS
	return {}
const TOKEN_SHOP = {
	&"revive":{"tokens":2,"limit":3},
	&"heal":{"tokens":1,"limit":10},
	&"item":{"tokens":2,"limit":3},
	&"card":{"tokens":2,"limit":0},
	&"restore":{"tokens":4,"limit":2},
	# 골드 구매: tokens for gold; 토큰 구매: gold for a token (dearer, so trading back pays nothing).
	&"goldBuy":{"tokens":1,"gold":200,"limit":10},
	&"tokenBuy":{"tokens":0,"gold_cost":400,"limit":10},
}
var guild: GuildManager
var rng: RandomNumberGenerator
var inventory: InventoryService
var pending_completions: Dictionary = {}
func _init(manager: GuildManager,random_source: RandomNumberGenerator) -> void:
	guild=manager;rng=random_source;inventory=InventoryService.new(guild.state)
func failure(code: StringName) -> Dictionary:return {"ok":false,"code":code}
func success(outcome: Dictionary={}) -> Dictionary:return {"ok":true,"code":&"ok","outcome":outcome}
func room() -> RoomState:return guild.state.tower.map.get_room(guild.state.tower.selected_room_id)
func live() -> bool:return not guild.state.game_over and guild.state.player_hp>0 and (pvp() or not guild.living_members().is_empty())
func valid_room(kind: StringName) -> bool:
	return live() and room()!=null and room().room_type==kind and guild.state.tower.phase==kind
func shuffle(values: Array) -> void:
	for i in range(values.size()-1,0,-1):
		var j: int=rng.randi_range(0,i);var v=values[i];values[i]=values[j];values[j]=v
func create_offers(node: RoomState,revision: int) -> Array[RecruitOffer]:
	var offers: Array[RecruitOffer]=[];var by_price: Dictionary={}
	for type in CharacterCatalog.playable():
		var price: int=guild.definition(type).recruit_tokens # the tier (the odds table is by tier)
		if not by_price.has(price):by_price[price]=[]
		by_price[price].append(type)
	for slot in range(RECRUIT_SLOTS):
		# A price first (by the guild's recruit odds, among prices with units left), then a unit of
		# that price; no unit shows twice in one room.
		var odds: Dictionary=GrowthRules.recruit_odds(guild.state);var total: float=0
		for price in by_price:
			if not by_price[price].is_empty():total+=float(odds.get(price,0))
		var roll: float=rng.randf()*total;var pick: int=-1
		for price in by_price:
			if by_price[price].is_empty() or odds.get(price,0)==0:continue
			pick=price;roll-=float(odds[price])
			if roll<0:break
		var units: Array=by_price[pick];var type: int=units.pop_at(rng.randi_range(0,units.size()-1))
		var offer:=RecruitOffer.new();offer.offer_id="%s:recruit:%d:%d"%[node.room_id,revision,slot];offer.unit_type_id=type;offer.token_price=UnitRarity.price(type);offers.append(offer)
	return offers
func ensure_recruit(node: RoomState) -> void:
	if node.recruit==null:node.recruit=RecruitState.new();node.recruit.offers=create_offers(node,0)
## A locked list comes back as it was in the next recruit room entered (its own rolled list is
## replaced), and the lock lifts.
func apply_recruit_lock(node: RoomState) -> void:
	ensure_recruit(node);var run=guild.state
	if run.recruit_lock.is_empty() or run.recruit_lock_room==node.room_id:return
	var offers: Array[RecruitOffer]=[];node.recruit.revision+=1
	for i in run.recruit_lock.size():
		var row: Dictionary=run.recruit_lock[i];var offer:=RecruitOffer.new();offer.offer_id="%s:recruit:%d:%d"%[node.room_id,node.recruit.revision,i]
		offer.unit_type_id=int(row.type);offer.token_price=int(row.price);offer.purchased=bool(row.purchased);offers.append(offer)
	node.recruit.offers=offers;run.recruit_lock=[];run.recruit_lock_room=""
## 모집 잠금: this room's candidates are kept for the next recruit room (tap again to unlock).
func recruit_locked() -> bool:return room()!=null and guild.state.recruit_lock_room==room().room_id and not guild.state.recruit_lock.is_empty()
func _save_lock() -> void:
	guild.state.recruit_lock=room().recruit.offers.map(func(o):return {"type":o.unit_type_id,"price":o.token_price,"purchased":o.purchased});guild.state.recruit_lock_room=room().room_id
func lock_recruit() -> Dictionary:
	if not valid_room(RoomType.RECRUIT):return failure(&"wrong_room")
	if recruit_locked():guild.state.recruit_lock=[];guild.state.recruit_lock_room=""
	else:_save_lock()
	return success({"locked":recruit_locked()})
## The shelf is rolled once per shop room and kept for later visits: ItemTuning.SHOP_ITEMS items
## from the floor table (all different, owned 전설 left out) priced by grade, and the strategy
## cards as before.
func ensure_shop(node: RoomState) -> void:
	if node.shop!=null:return
	node.shop=ShopState.new();_stock(node)
## Rolls the shelf; after a reroll the offer ids carry the reroll count (kept unique for receipts).
func _stock(node: RoomState) -> void:
	var tag: String="stock" if node.shop.rerolls==0 else "stock%d"%node.shop.rerolls
	var count: int=rng.randi_range(ItemTuning.SHOP_ITEMS.x,ItemTuning.SHOP_ITEMS.y)
	# 0.99.8 (balance layer): 재각인 is not part of the item stock; half the shops add 1-2 of it.
	var skip: Array=ItemRewards.owned_legendaries(guild.state)
	if UnitBalance.enabled:skip.append(&"reengrave")
	var items: Array=ItemRewards.roll(rng,ItemRewards.run_odds(guild.state,node.floor_index),count,skip)
	if UnitBalance.enabled and rng.randf()<REENGRAVE_SHOP_CHANCE:
		for copy in range(rng.randi_range(1,2)):items.append(&"reengrave")
	count=rng.randi_range(2,3);var cards: Array=StrategyCardCatalog.roll_many(rng,count,StrategyCardCatalog.banned(guild.state))
	for kind in items:
		var copy: int=node.shop.offers.filter(func(o):return o.kind==kind).size()
		var offer:=ShopOffer.new();offer.category=&"equipment";offer.kind=kind;offer.offer_id="%s:%s:equipment:%s:%d"%[node.room_id,tag,kind,copy]
		offer.gold_price=ItemCatalog.price(kind);node.shop.offers.append(offer)
	for kind in cards:
		var quantity: int=2 if rng.randf()<.2 else 1
		for copy in range(quantity):
			var offer:=ShopOffer.new();offer.category=&"card";offer.kind=kind;offer.offer_id="%s:%s:card:%s:%d"%[node.room_id,tag,kind,copy]
			offer.gold_price=StrategyCardCatalog.get_card(kind).gold_price;node.shop.offers.append(offer)
## 버려진 상점: one pair of ABANDONED_OFFERS on entry (in a 대전 the same pair for every player:
## it comes from the shared match id and the room); one of the two is taken. An offer is
## "gold:N" or a 꾸러미 kind, "*N" for N of it.
const ABANDONED_OFFERS = [[&"gold:1200",&"unitPack4"],[&"gold:3000",&"unitPack5"],[&"unitPack2",&"itemPack_rare"],[&"unitPack1",&"itemPack_common"],[&"itemPack_common*2",&"unitPack3"],[&"itemPack_legendary",&"itemPack_rare*3"],[&"itemPack_epic",&"unitPack2*2"]]
static func abandoned_offer(choice: StringName) -> Dictionary:
	var s: String=String(choice)
	if s.begins_with("gold:"):return {"gold":int(s.substr(5)),"kind":&"","count":0}
	var parts: PackedStringArray=s.split("*")
	return {"gold":0,"kind":StringName(parts[0]),"count":int(parts[1]) if parts.size()>1 else 1}
## 점성술사의 방: 신비로운 카드 price (tokens) and how many 특성 cards it lays out. Once paid, the
## cards can be drawn again for ASTRO_REROLL gold × (rerolls so far + 1).
const ASTRO_COST: int = 8
const ASTRO_CARDS: int = 4
const ASTRO_REROLL: int = 1000
## ASTRO_CARDS 특성 cards the run does not hold, as "card:<kind>"; those in `shown` only when
## there are not enough others.
func astro_cards(shown: Array) -> Array:
	var pool: Array=StrategyCardCatalog.TRAITS.keys().filter(func(k):return not k in StrategyCardCatalog.banned(guild.state))
	var fresh: Array=pool.filter(func(k):return not StringName("card:"+String(k)) in shown)
	var out: Array=[]
	for i in range(mini(ASTRO_CARDS,pool.size())):
		var from: Array=fresh if not fresh.is_empty() else pool
		var k: StringName=from.pop_at(rng.randi_range(0,from.size()-1));pool.erase(k);fresh.erase(k);out.append(StringName("card:"+String(k)))
	return out
func astro_reroll_cost(e: EventState) -> int:return ASTRO_REROLL*(int(e.outcome.get("rerolls",0))+1)
## 버섯 동굴: eating its 수상한 버섯 gives one of these, each as likely (bad ones first).
const MUSHROOM_OUTCOMES = [&"hurt20",&"hurt30",&"lose20",&"heal50",&"gold1000",&"gold2000",&"tokens6",&"itemPack_epic"]
const MUSHROOM_BAD = [&"hurt20",&"hurt30",&"lose20"]
## Eats the mushroom: one outcome, applied. The damage never takes a unit below 1 HP.
func mushroom_eat() -> Dictionary:
	var pick: StringName=MUSHROOM_OUTCOMES[rng.randi_range(0,MUSHROOM_OUTCOMES.size()-1)];var out: Dictionary={"mushroom":pick}
	match pick:
		&"hurt20",&"hurt30":
			var share: float=.2 if pick==&"hurt20" else .3
			for member in guild.living_members():member.current_hp=maxf(1,member.current_hp-floorf(guild.member_stats(member).max_hp*share))
		&"heal50":
			for member in guild.living_members():GuildMemberCombatStats.heal(guild,member,guild.member_stats(member).max_hp*.5)
		&"lose20":
			var gold: int=int(guild.state.gold*.2);var tokens: int=int(guild.state.tokens*.2)
			guild.state.gold-=gold;guild.state.tokens-=tokens;out["gold_lost"]=gold;out["tokens_lost"]=tokens
		&"gold1000",&"gold2000":var gold: int=int(String(pick).trim_prefix("gold"));guild.state.gold+=gold;out["gold"]=gold
		&"tokens6":guild.state.tokens+=6;out["tokens"]=6
		_:out["items"]=[inventory.give(pick,"mushroom:"+room().room_id).item_id]
	return out
func ensure_event(node: RoomState) -> void:
	if node.event!=null:return
	var event:=EventState.new();event.event_type=node.event_type;node.event=event
	match node.event_type:
		&"hotSpring":event.choices=[&"bathe",&"lottery"]
		&"supply":
			event.choices=[&"heal",&"guild",&"gold",&"loot"]
			if pvp():event.choices.erase(&"heal")
			event.treasure_kind=&"item" if rng.randf()<.5 else &"card"
			if event.treasure_kind==&"item":event.treasure_reward=ItemRewards.one(rng,guild.state,node.floor_index)
			else:
				event.treasure_reward=StrategyCardCatalog.roll(rng,StrategyCardCatalog.banned(guild.state))
		&"prediction":event.prediction=PredictionRules.create(rng)
		# The token shop stays open for any number of purchases; leaving ends the event.
		&"tokenShop":event.choices=[&"leave"]
		# The blacksmith likewise stays open until 지도로; after 'leave' its 상점 stock (two items for
		# the floor and a 재각인), a sold one marked "x:".
		&"blacksmith":
			event.choices=[&"leave"]
			for kind in ItemRewards.roll(rng,ItemRewards.run_odds(guild.state,node.floor_index),2,ItemRewards.owned_legendaries(guild.state)):event.choices.append(kind)
			event.choices.append(&"reengrave")
		# The blessing is offered only to a party that arrives with faith.
		&"gambler":event.choices=[&"leave"]
		&"mushroom":event.choices=[&"eat",&"leave"]
		&"witchHut":event.choices=[&"green",&"red"]
		&"altar":event.choices=[&"climb",&"leave"]
		# 내면의 거울: 직시한다 · 외면한다 · 부정한다, each with its 아티팩트 (one the run holds is not offered).
		&"innerMirror":
			event.choices.assign(MIRROR_ARTIFACTS.keys().filter(func(c):return not ArtifactCatalog.has(guild.state,MIRROR_ARTIFACTS[c])))
			if event.choices.is_empty():event.choices=[&"leave"]
		# 붉은 계약서: 계약하기 (a unit, GuildMemberCombatStats.contracted), 거래하기 (CONTRACT_GOLD for a
		# 고대 아이템 꾸러미) or 떠난다.
		&"redContract":event.choices=[&"sign",&"trade",&"leave"]
		# 성당: 기도한다 (up to CATHEDRAL_REVIVE_LIMIT dead units back at CATHEDRAL_REVIVE_HP), 봉헌한다
		# (CATHEDRAL_GOLD for 십자 팬던트), 성배를 챙긴다 (주인 잃은 성배) or 떠난다. An owned 아티팩트 is not offered.
		&"cathedral":
			event.choices=[&"pray"]
			for c in CATHEDRAL_ARTIFACTS:
				if not ArtifactCatalog.has(guild.state,CATHEDRAL_ARTIFACTS[c]):event.choices.append(c)
			event.choices.append(&"leave")
		# 투기장: 관중석에 앉기 (ArenaRules.SEAT_GOLD) or the fight (ArenaRules).
		&"arena":event.choices=[&"watch",&"fight"]
		# 점성술사의 방: ASTRO_CARDS 특성 cards the run does not hold ("card:<kind>"; 구매 "buy" pays
		# ASTRO_COST tokens, then one is taken), 점을 보기 (푸른 구, while the run lacks it) and 떠나기.
		&"astrologer":
			event.choices.assign(astro_cards([]))
			if not ArtifactCatalog.has(guild.state,ArtifactCatalog.BLUE_ORB):event.choices.append(&"fortune")
			event.choices.append(&"leave")
		&"abandonedShop":
			var pick: int=posmod(hash("%s/%s"%[guild.state.run_id,node.room_id]),ABANDONED_OFFERS.size()) if pvp() else rng.randi_range(0,ABANDONED_OFFERS.size()-1)
			event.choices.assign(ABANDONED_OFFERS[pick])
		&"mangoSapling":
			event.choices=[&"leave"]
			if guild.state.mango_faith>0:event.choices.append(&"bless")
func completion(choice: StringName,outcome: Dictionary={},stay: bool=false) -> Dictionary:
	var node: RoomState=room();var result:=RoomContentResult.new();result.room_id=node.room_id;result.choice=choice;result.outcome=outcome.duplicate(true);result.stay_for_result=stay
	result.receipt="%s:visit:%d:complete"%[node.room_id,node.content_visits]
	if guild.state.content_receipts.has(result.receipt) or pending_completions.has(result.receipt):return failure(&"already_completed")
	pending_completions[result.receipt]=result
	return {"ok":true,"code":&"ok","outcome":outcome,"completion":result}
func recruit(offer_id: String) -> Dictionary:
	if not valid_room(RoomType.RECRUIT):return failure(&"wrong_room")
	var offer: RecruitOffer=null
	for candidate in room().recruit.offers:
		if candidate.offer_id==offer_id:offer=candidate
	if offer==null:return failure(&"invalid_offer")
	if offer.purchased:return failure(&"purchased")
	if not ResourceTransaction.can_spend(guild.state,0,offer.token_price,offer.offer_id):return failure(&"funds")
	if guild.definition(offer.unit_type_id)==null:return failure(&"invalid_type")
	if guild_full():return failure(&"guild_full")
	ResourceTransaction.spend(guild.state,0,offer.token_price,offer.offer_id)
	var member: GuildMemberState=guild.create_member(offer.unit_type_id);offer.purchased=true
	if recruit_locked():_save_lock()
	TutorialEvents.emit("unit_recruited",{"unit_type":offer.unit_type_id})
	return success({"member_id":member.member_id,"tokens_spent":offer.token_price})
## 길드원 추방 (모집 방): DISMISS_COST gold sends a unit away for good and pays back DISMISS_REFUND
## tokens by its tier; its gear goes back to the inventory. The last living unit stays.
const DISMISS_COST: int = 200
const DISMISS_REFUND = [0, 1, 2, 3, 5, 9]
static func dismiss_refund(type_id: int) -> int:return int(DISMISS_REFUND[UnitRarity.tier(type_id)])
func can_dismiss(member: GuildMemberState) -> bool:
	return member!=null and (not member.is_alive() or guild.living_members().size()>1)
func dismiss(member_id: String) -> Dictionary:
	if not valid_room(RoomType.RECRUIT):return failure(&"wrong_room")
	if not inventory.valid():return failure(&"invalid_inventory")
	var member: GuildMemberState=guild.get_member(member_id)
	if member==null:return failure(&"invalid_member")
	if not can_dismiss(member):return failure(&"last_member")
	var receipt: String="%s:dismiss:%s"%[room().room_id,member_id]
	if not ResourceTransaction.can_spend(guild.state,DISMISS_COST,0,receipt):return failure(&"funds")
	ResourceTransaction.spend(guild.state,DISMISS_COST,0,receipt)
	var refund: int=dismiss_refund(member.unit_type_id);guild.state.tokens+=refund
	var returned: Array=[]
	for item in inventory.equipped(member_id):item.equipped_to_member_id="";returned.append(item.item_id)
	guild.state.guild_members.erase(member_id)
	guild.state.last_formation.entries=guild.state.last_formation.entries.filter(func(entry):return entry.member_id!=member_id)
	return success({"dismissed":member_id,"type":member.unit_type_id,"returned":returned,"gold_spent":DISMISS_COST,"tokens":refund})
func reroll() -> Dictionary:
	if not valid_room(RoomType.RECRUIT):return failure(&"wrong_room")
	if recruit_locked():return failure(&"locked")
	var receipt: String="%s:reroll:%d"%[room().room_id,room().recruit.revision+1]
	if not ResourceTransaction.can_spend(guild.state,REROLL_COST,0,receipt):return failure(&"funds")
	var offers: Array[RecruitOffer]=create_offers(room(),room().recruit.revision+1)
	ResourceTransaction.spend(guild.state,REROLL_COST,0,receipt);room().recruit.revision+=1;room().recruit.offers=offers
	return success({"gold_spent":REROLL_COST})
## 상점 리롤: a new shelf for SHOP_REROLL_COST, SHOP_REROLL_STEP more for each reroll in this shop.
static func shop_reroll_cost(node: RoomState) -> int:return SHOP_REROLL_COST+SHOP_REROLL_STEP*(node.shop.rerolls if node!=null and node.shop!=null else 0)
func shop_reroll() -> Dictionary:
	if not valid_room(RoomType.SHOP):return failure(&"wrong_room")
	var cost: int=shop_reroll_cost(room());var receipt: String="%s:shop_reroll:%d"%[room().room_id,room().shop.rerolls+1]
	if not ResourceTransaction.can_spend(guild.state,cost,0,receipt):return failure(&"funds")
	ResourceTransaction.spend(guild.state,cost,0,receipt)
	room().shop.rerolls+=1;room().shop.offers.clear();_stock(room())
	return success({"gold_spent":cost})
func buy(offer_id: String) -> Dictionary:
	if not valid_room(RoomType.SHOP):return failure(&"wrong_room")
	if not inventory.valid():return failure(&"invalid_inventory")
	var offer: ShopOffer=null
	for candidate in room().shop.offers:
		if candidate.offer_id==offer_id:offer=candidate
	if offer==null:return failure(&"invalid_offer")
	if offer.purchased:return failure(&"sold")
	if offer.category not in [&"equipment",&"card"]:return failure(&"invalid_item")
	if offer.category==&"equipment" and ItemCatalog.get_item(offer.kind)==null or offer.category==&"card" and StrategyCardCatalog.get_card(offer.kind)==null:return failure(&"invalid_item")
	if not ResourceTransaction.can_spend(guild.state,offer.gold_price,0,offer.offer_id):return failure(&"funds")
	ResourceTransaction.spend(guild.state,offer.gold_price,0,offer.offer_id);offer.purchased=true
	TutorialEvents.emit("item_purchased",{"item_id":String(offer.kind)})
	if offer.category==&"equipment":return success({"item_id":inventory.give(offer.kind,"shop:"+offer.offer_id).item_id,"gold_spent":offer.gold_price})
	return success({"card_id":guild.state.give_strategy_card(offer.kind).card_id,"gold_spent":offer.gold_price})
## Equipment and upgrades are open whenever no battle is running: on the map, while deploying
## and inside any content room (shop, recruit, rest, events).
const MANAGE_PHASES = [&"route",&"deploy",&"shop",&"recruit",&"rest",&"event_active",&"content_result",&"cleared"]
func can_manage() -> bool:return live() and guild.state.tower.phase in MANAGE_PHASES
func equip(item_id: int,member_id: String) -> Dictionary:
	if not can_manage():return failure(&"management_locked")
	if not inventory.valid():return failure(&"invalid_inventory")
	var member: GuildMemberState=guild.get_member(member_id);var instance: ItemInstance=inventory.get_item(item_id)
	if member==null or instance==null or instance.consumed:return failure(&"invalid_target")
	var item: ItemData=ItemCatalog.get_item(instance.kind)
	if item==null or not instance.equipped_to_member_id.is_empty():return failure(&"equipped")
	var equipment: Array[ItemInstance]=inventory.equipped(member_id)
	if item.consumable:
		if instance.kind!=&"reengrave" or equipment.is_empty():return failure(&"no_equipment")
		for gear in equipment:gear.equipped_to_member_id=""
		instance.consumed=true;member.current_hp=minf(member.current_hp,guild.member_stats(member).max_hp)
		return success({"returned_items":equipment.map(func(i):return i.item_id)})
	if equipment.size()>=GuildMemberCombatStats.equipment_limit(member):return failure(&"slots_full")
	# 고대: at most ItemTuning.ANCIENT_PER_UNIT on one unit (붉은 계약: GuildMemberCombatStats.CONTRACT_ANCIENT).
	if item.grade==&"ancient" and equipment.filter(func(g):return ItemCatalog.grade_of(g.kind)==&"ancient").size()>=GuildMemberCombatStats.ancient_limit(member):return failure(&"ancient_limit")
	var state: Dictionary=member.character_specific_state
	var stats: UnitCombatStats=guild.member_stats(member)
	if item.vigor_totem and stats.vigor_totem_count==0:state["totemClock"]=5
	if item.charge_totem and stats.charge_totem_count==0:state["chargeTotemClock"]=4
	member.character_specific_state=state;instance.equipped_to_member_id=member_id
	TutorialEvents.emit("item_equipped",{"item_id":String(instance.kind),"unit_id":member_id})
	return success({"item_id":item_id,"member_id":member_id})
## Buys experience in packs of GrowthRules.EXP_PACK. Levels gained raise a living unit's HP by the
## max-HP gain (a fallen unit stays fallen); the rest stays as progress toward the next level.
func buy_exp(member_id: String,packs: int) -> Dictionary:
	if not inventory.valid():return failure(&"invalid_inventory")
	if not can_manage():return failure(&"management_locked")
	var member: GuildMemberState=guild.get_member(member_id)
	if member==null:return failure(&"invalid_member")
	if packs<1:return failure(&"invalid_amount")
	if GrowthRules.at_cap(member):return failure(&"level_cap")
	packs=mini(packs,ceili(float(GrowthRules.exp_cap(member.stars)-member.total_exp)/GrowthRules.EXP_PACK))
	var gained: int=packs*GrowthRules.EXP_PACK;var cost: int=packs*GrowthRules.pack_cost(member.level)
	var receipt: String="exp:%s:%d:%d"%[member_id,member.total_exp,packs]
	if not ResourceTransaction.can_spend(guild.state,cost,0,receipt):return failure(&"funds")
	var old_max: float=guild.member_stats(member).max_hp
	var old_level: int=member.level
	ResourceTransaction.spend(guild.state,cost,0,receipt);member.add_exp(gained)
	if member.level>old_level:TutorialEvents.emit("unit_leveled_up",{"unit_type":member.unit_type_id,"new_level":member.level})
	var gain: float=GuildMemberCombatStats.heal(guild,member,maxf(0,guild.member_stats(member).max_hp-old_max))
	return success({"level":member.level,"exp_gained":gained,"hp_gained":gain,"gold_spent":cost})
## Buys exactly the packs needed for the next level.
func level_up(member_id: String) -> Dictionary:
	var member: GuildMemberState=guild.get_member(member_id)
	return buy_exp(member_id,GrowthRules.packs_to_level(member.total_exp)) if member!=null else failure(&"invalid_member")
## The guild holds as many members as its roster limit (dead ones count).
## 멀티 대전 (run id "pvp_…"): no player-HP heals; its own rest and token-shop amounts.
const PVP_REST_REVIVE_LIMIT = 5
const PVP_REST_REVIVE_HP = .5
const PVP_REST_HEAL = .6
const PVP_TOKEN_SHOP = {&"revive":{"tokens":2,"limit":3},&"heal":{"tokens":3,"limit":10},&"goldBuy":{"tokens":1,"gold":500,"limit":10},&"tokenBuy":{"tokens":0,"gold_cost":1000,"limit":10}}
const PVP_TOKEN_REVIVE_HP = .6
const PVP_TOKEN_HEAL = .4
func pvp() -> bool:return guild.state.run_id.begins_with("pvp_")
## 내면의 거울: each choice's 아티팩트, and 부정한다's 플레이어 HP.
const MIRROR_ARTIFACTS: Dictionary = {&"face":ArtifactCatalog.MIND_SCAR,&"avert":ArtifactCatalog.AVERTED_GAZE,&"deny":ArtifactCatalog.FALSE_PEACE}
const MIRROR_HP: int = 20
const MIRROR_PVP_HP: int = 15
func mirror_hp_cost() -> int:return MIRROR_PVP_HP if pvp() else MIRROR_HP
## 붉은 계약서: 거래하기's price and 꾸러미.
const CONTRACT_GOLD: int = 1000
const CONTRACT_PACK: StringName = &"itemPack_ancient"
const CATHEDRAL_ARTIFACTS: Dictionary = {&"offer":ArtifactCatalog.CROSS_PENDANT,&"grail":ArtifactCatalog.LOST_GRAIL}
const CATHEDRAL_REVIVE_LIMIT: int = 3
const CATHEDRAL_REVIVE_HP: float = .6
const CATHEDRAL_GOLD: int = 500
func rest_revive_limit() -> int:return PVP_REST_REVIVE_LIMIT if pvp() else REST_REVIVE_LIMIT
func rest_revive_hp() -> float:return PVP_REST_REVIVE_HP if pvp() else REST_REVIVE_HP
func rest_heal() -> float:return PVP_REST_HEAL if pvp() else REST_HEAL
func token_offer(choice: StringName) -> Dictionary:return PVP_TOKEN_SHOP[choice] if pvp() and PVP_TOKEN_SHOP.has(choice) else TOKEN_SHOP[choice]
func token_revive_hp() -> float:return PVP_TOKEN_REVIVE_HP if pvp() else REST_REVIVE_HP
func token_heal() -> float:return PVP_TOKEN_HEAL if pvp() else .10
func guild_full() -> bool:return guild.roster_count()>=GrowthRules.roster_limit(guild.state)
func upgrade_sortie() -> Dictionary:
	if not can_manage():return failure(&"management_locked")
	var cost: int=GrowthRules.sortie_cost(guild.state)
	if cost<0:return failure(&"max_sortie")
	var receipt: String="sortie:%d"%guild.state.sortie_level
	if not ResourceTransaction.can_spend(guild.state,cost,0,receipt):return failure(&"funds")
	ResourceTransaction.spend(guild.state,cost,0,receipt);guild.state.sortie_level+=1
	TutorialEvents.emit("deploy_limit_changed",{"old":GrowthRules.sortie_limit(guild.state)-1,"new":GrowthRules.sortie_limit(guild.state)})
	return success({"sortie_limit":GrowthRules.sortie_limit(guild.state),"gold_spent":cost})
## Guild expansion: a bigger roster (+2 members) or better recruit odds (next level).
func upgrade_roster() -> Dictionary:
	if not can_manage():return failure(&"management_locked")
	var cost: int=GrowthRules.roster_cost(guild.state)
	if cost<0:return failure(&"max_roster")
	var receipt: String="roster:%d"%guild.state.roster_level
	if not ResourceTransaction.can_spend(guild.state,cost,0,receipt):return failure(&"funds")
	ResourceTransaction.spend(guild.state,cost,0,receipt);guild.state.roster_level+=1
	return success({"roster_limit":GrowthRules.roster_limit(guild.state),"gold_spent":cost})
func upgrade_odds() -> Dictionary:
	if not can_manage():return failure(&"management_locked")
	# 모집 강화: each buy puts ODDS_STEP gold in the gauge; a full gauge is the next level (the rest carries over).
	var cost: int=GrowthRules.odds_cost(guild.state)
	if cost<0:return failure(&"max_odds")
	var state: RunState=guild.state;var receipt: String="odds:%d:%d"%[state.odds_level,state.odds_progress]
	if not ResourceTransaction.can_spend(state,GrowthRules.ODDS_STEP,0,receipt):return failure(&"funds")
	ResourceTransaction.spend(state,GrowthRules.ODDS_STEP,0,receipt);var leveled: bool=GrowthRules.fill_odds(state,GrowthRules.ODDS_STEP)>0
	return success({"odds_level":state.odds_level,"odds_progress":state.odds_progress,"leveled":leveled,"gold_spent":GrowthRules.ODDS_STEP})
func finish() -> Dictionary:
	if not live() or room()==null:return failure(&"run_ended")
	if valid_room(RoomType.RECRUIT) or valid_room(RoomType.SHOP):return completion(&"close")
	return failure(&"unfinished_content")
func rest(choice: StringName,members: Array=[]) -> Dictionary:
	if not valid_room(RoomType.REST) or room().cleared:return failure(&"wrong_room")
	var out: Dictionary={"choice":choice}
	match choice:
		&"player":
			if pvp():return failure(&"invalid_choice")
			var before: float=guild.state.player_hp;guild.state.player_hp+=REST_PLAYER_HP;out["player_hp_gained"]=guild.state.player_hp-before
		&"resources":guild.state.gold+=REST_GOLD;guild.state.tokens+=REST_TOKENS;out["gold"]=REST_GOLD;out["tokens"]=REST_TOKENS
		&"guild":
			for member in guild.living_members():GuildMemberCombatStats.heal(guild,member,guild.member_stats(member).max_hp*rest_heal())
			TutorialEvents.emit("rest_heal_used")
		&"revive":
			if members.size()<1 or members.size()>rest_revive_limit():return failure(&"invalid_selection")
			var seen: Dictionary={}
			for id in members:
				var member: GuildMemberState=guild.get_member(id)
				if member==null or member.is_alive() or seen.has(id):return failure(&"invalid_selection")
				seen[id]=true
			for id in members:
				var member: GuildMemberState=guild.get_member(id);GuildMemberCombatStats.heal(guild,member,guild.member_stats(member).max_hp*rest_revive_hp(),true);GuildMemberCombatStats.reset_bomber(member)
			out["revived"]=members.duplicate()
		_:return failure(&"invalid_choice")
	return completion(choice,out)
## Token shop: one purchase. `member_id` names the member for revive / restore.
func token_shop(choice: StringName,member_id: String="") -> Dictionary:
	if not live() or room()==null or guild.state.tower.phase!=&"event_active" or room().event==null or room().event.event_type!=&"tokenShop" or room().event.resolved:return failure(&"wrong_event")
	if not TOKEN_SHOP.has(choice):return failure(&"invalid_choice")
	var e: EventState=room().event;var offer: Dictionary=token_offer(choice);var bought: int=int(e.purchases.get(String(choice),0))
	if int(offer.limit)>0 and bought>=int(offer.limit):return failure(&"sold_out")
	var member: GuildMemberState=guild.get_member(member_id) if not member_id.is_empty() else null
	match choice:
		&"revive":
			if member==null or member.is_alive():return failure(&"invalid_target")
		&"restore":
			if member==null or not member.is_alive() or member.current_hp>=guild.member_stats(member).max_hp:return failure(&"invalid_target")
		&"heal":
			if guild.living_members().is_empty():return failure(&"no_effect")
		_:
			if not inventory.valid():return failure(&"invalid_inventory")
	var receipt: String="%s:token:%s:%d"%[room().room_id,choice,bought]
	var gold_cost: int=int(offer.get("gold_cost",0))
	if not ResourceTransaction.can_spend(guild.state,gold_cost,int(offer.tokens),receipt):return failure(&"funds" if gold_cost>0 else &"insufficient_tokens")
	ResourceTransaction.spend(guild.state,gold_cost,int(offer.tokens),receipt)
	var outcome: Dictionary={"choice":choice,"tokens_spent":int(offer.tokens),"gold_spent":gold_cost}
	match choice:
		&"revive":
			GuildMemberCombatStats.heal(guild,member,guild.member_stats(member).max_hp*token_revive_hp(),true);GuildMemberCombatStats.reset_bomber(member);outcome["revived"]=[member.member_id]
		&"restore":
			outcome["hp_gained"]=GuildMemberCombatStats.heal(guild,member,guild.member_stats(member).max_hp);outcome["member_id"]=member.member_id
		&"heal":
			for living in guild.living_members():GuildMemberCombatStats.heal(guild,living,guild.member_stats(living).max_hp*token_heal())
		&"goldBuy":guild.state.gold+=int(offer.gold);outcome["gold"]=int(offer.gold)
		&"tokenBuy":guild.state.tokens+=1;outcome["tokens"]=1
		&"item":outcome["item_id"]=inventory.give(ItemRewards.one(rng,guild.state,room().floor_index)).item_id
		&"card":
			outcome["card_id"]=guild.state.give_strategy_card(StrategyCardCatalog.roll(rng,StrategyCardCatalog.banned(guild.state))).card_id
	e.purchases[String(choice)]=bought+1
	return success(outcome)
## The open blacksmith event of the current room, or null.
func blacksmith_event() -> EventState:
	if not live() or room()==null or guild.state.tower.phase!=&"event_active" or room().event==null or room().event.event_type!=TowerController.BLACKSMITH or room().event.resolved:return null
	return room().event
## Raises a 희귀 · 영웅 · 전설 item (equipped or not) one level, up to ItemCatalog.MAX_ENHANCE;
## always succeeds.
func blacksmith_enhance(item_id: int) -> Dictionary:
	if blacksmith_event()==null:return failure(&"wrong_event")
	var instance: ItemInstance=inventory.get_item(item_id)
	if instance==null or instance.consumed or not ItemCatalog.can_enhance(instance):return failure(&"invalid_target")
	var cost: int=ItemCatalog.ENHANCE_COSTS[instance.enhance];var receipt: String="%s:enhance:%d:%d"%[room().room_id,item_id,instance.enhance+1]
	if not ResourceTransaction.can_spend(guild.state,cost,0,receipt):return failure(&"funds")
	ResourceTransaction.spend(guild.state,cost,0,receipt);instance.enhance+=1
	return success({"item_id":item_id,"enhance":instance.enhance,"gold_spent":cost})
## The 대장장이 상점 stock: [{index, kind, sold}].
func blacksmith_stock() -> Array:
	var e: EventState=blacksmith_event();var out: Array=[]
	if e==null:return out
	for i in range(1,e.choices.size()):
		var entry: String=String(e.choices[i]);var sold: bool=entry.begins_with("x:")
		out.append({"index":i,"kind":StringName(entry.trim_prefix("x:")),"sold":sold})
	return out
## Buys one 상점 item for its shop price.
func blacksmith_buy(index: int) -> Dictionary:
	var e: EventState=blacksmith_event()
	if e==null:return failure(&"wrong_event")
	if index<1 or index>=e.choices.size() or String(e.choices[index]).begins_with("x:"):return failure(&"invalid_offer")
	var kind: StringName=e.choices[index];var price: int=ItemCatalog.price(kind)
	if ItemCatalog.get_item(kind)==null or not inventory.valid():return failure(&"invalid_offer")
	var receipt: String="%s:forge_buy:%d"%[room().room_id,index]
	if not ResourceTransaction.can_spend(guild.state,price,0,receipt):return failure(&"funds")
	ResourceTransaction.spend(guild.state,price,0,receipt)
	var item: ItemInstance=inventory.give(kind);e.choices[index]=StringName("x:"+String(kind))
	return success({"item_id":item.item_id,"gold_spent":price})
## Sells any item for half its shop price (ItemTuning.SELL_RATE). A worn item comes off first;
## its wearer's HP is kept within the new maximum.
func blacksmith_sell(item_id: int) -> Dictionary:
	if blacksmith_event()==null:return failure(&"wrong_event")
	var instance: ItemInstance=inventory.get_item(item_id)
	if instance==null or instance.consumed or ItemCatalog.sell_price(instance.kind)<=0:return failure(&"invalid_target")
	var wearer: GuildMemberState=guild.get_member(instance.equipped_to_member_id) if not instance.equipped_to_member_id.is_empty() else null
	var gold: int=ItemCatalog.sell_price(instance.kind);instance.equipped_to_member_id="";instance.consumed=true;guild.state.gold+=gold
	if wearer!=null:wearer.current_hp=minf(wearer.current_hp,guild.member_stats(wearer).max_hp)
	return success({"item_id":item_id,"gold":gold,"member_id_unequipped":wearer.member_id if wearer!=null else ""})
## 클리어 보상: after a win the room offers ItemTuning.REWARD_CHOICES rewards (ClearRewards), rolled
## once: each a kind, then a grade from the floor table cut to the room's lowest grade (전투 일반+,
## 미니보스 희귀+, 보스 영웅+), lifted by the battle's 행운; owned 전설 left out.
func roll_battle_reward(node: RoomState,source: RandomNumberGenerator,extra: int=0,luck: float=0) -> void:
	if node==null or not node.item_choices.is_empty() or node.item_choice!=&"":return
	var lowest: StringName=ItemTuning.REWARD_MIN_GRADE.get(node.room_type,&"common")
	node.item_choices=ClearRewards.roll(source,guild.state,ItemRewards.lucky(ItemRewards.odds(node.floor_index,lowest),luck),ItemTuning.REWARD_CHOICES+extra)
func pending_reward(node: RoomState) -> bool:return node!=null and not node.item_choices.is_empty() and node.item_choice==&""
## Takes one offered reward (ClearRewards entry), or &"skip" for ItemTuning.SKIP_GOLD gold. Once per room.
func pick_reward(kind: StringName) -> Dictionary:
	var node: RoomState=room()
	if not pending_reward(node) or guild.state.tower.phase!=&"result":return failure(&"no_reward")
	if kind==&"skip":
		guild.state.gold+=ItemTuning.SKIP_GOLD;node.item_choice=&"skip";return success({"gold":ItemTuning.SKIP_GOLD,"skipped":true})
	if not kind in node.item_choices:return failure(&"invalid_choice")
	if not inventory.valid():return failure(&"invalid_inventory")
	var out: Dictionary=ClearRewards.apply(kind,guild,inventory,"reward:"+node.room_id)
	if out.is_empty():return failure(&"invalid_item")
	node.item_choice=kind;return success(out)
## Mango sapling: one of revive (member_id), offer or bless.
func mango(choice: StringName,member_id: String="") -> Dictionary:
	if not live() or room()==null or guild.state.tower.phase!=&"event_active" or room().event==null or room().event.event_type!=&"mangoSapling" or room().event.resolved:return failure(&"wrong_event")
	if not MANGO_LIMITS.has(choice):return failure(&"invalid_choice")
	var e: EventState=room().event;var used: int=int(e.purchases.get(String(choice),0))
	if used>=int(MANGO_LIMITS[choice].limit) or choice in [&"offer",&"bless"] and not mango_open(e):return failure(&"sold_out")
	var outcome: Dictionary={"choice":choice}
	match choice:
		&"revive":
			var member: GuildMemberState=guild.get_member(member_id)
			if member==null or member.is_alive():return failure(&"invalid_target")
			GuildMemberCombatStats.heal(guild,member,guild.member_stats(member).max_hp*REST_REVIVE_HP,true);GuildMemberCombatStats.reset_bomber(member);outcome["revived"]=[member_id]
		&"offer":
			var receipt: String="%s:mango:offer"%room().room_id
			if not ResourceTransaction.can_spend(guild.state,MANGO_OFFERING,0,receipt):return failure(&"funds")
			ResourceTransaction.spend(guild.state,MANGO_OFFERING,0,receipt);guild.state.mango_faith+=1;outcome["faith"]=guild.state.mango_faith;outcome["gold_spent"]=MANGO_OFFERING
		&"bless":
			if not &"bless" in e.choices or guild.state.mango_faith<=0:return failure(&"no_effect")
			var gold: int=blessing_gold(guild.state.mango_faith);outcome["faith_spent"]=guild.state.mango_faith;outcome["gold"]=gold
			guild.state.mango_faith=0;guild.state.gold+=gold
			# 망고 신자의 염주 loses its faith bonus with the faith.
			for m in guild.all_members():m.current_hp=minf(m.current_hp,guild.member_max_hp(m))
	e.purchases[String(choice)]=used+1
	return success(outcome)
## 제단: 제단에 오르기 (`climb`, with the unit) then 제단의 힘을 받기 (`power`) as often as it
## succeeds. A success adds a level (past the cap too) and lowers the next chance; a failure takes
## ALTAR_LEVEL_LOSS levels (below Lv.0 if need be), lays 제단의 저주 and ends the room.
const ALTAR_START: int = 95
const ALTAR_STEP: int = 15
const ALTAR_MIN: int = 5
const ALTAR_LEVEL_LOSS: int = 5
static func altar_chance(successes: int) -> int:return maxi(ALTAR_MIN,ALTAR_START-ALTAR_STEP*successes)
## Moves `member` to `level`, keeping what progress fits in it.
static func set_level(member: GuildMemberState,level: int) -> void:
	level=maxi(GrowthRules.MIN_LEVEL,level)
	var progress: int=mini(GrowthRules.exp_progress(member.total_exp),GrowthRules.exp_to_next(level)-1)
	member.total_exp=GrowthRules.exp_for_level(level)+maxi(0,progress)
func altar(choice: StringName,member_id: String="") -> Dictionary:
	if not live() or room()==null or guild.state.tower.phase!=&"event_active" or room().event==null or room().event.event_type!=&"altar" or room().event.resolved:return failure(&"wrong_event")
	var e: EventState=room().event
	if not choice in e.choices or not choice in [&"climb",&"power"]:return failure(&"invalid_choice")
	if choice==&"climb":
		var member: GuildMemberState=guild.get_member(member_id)
		if member==null or GuildManager.is_tower(member):return failure(&"invalid_target")
		e.outcome={"member_id":member_id,"unit_type":member.unit_type_id,"successes":0,"start_level":member.level}
		e.choices=[&"power",&"descend"]
		return success(e.outcome.duplicate())
	var m: GuildMemberState=guild.get_member(String(e.outcome.get("member_id","")))
	if m==null:return failure(&"invalid_target")
	var successes: int=int(e.outcome.get("successes",0));var chance: int=altar_chance(successes)
	var before: int=m.level;var old_max: float=guild.member_max_hp(m)
	var won: bool=rng.randi_range(1,100)<=chance
	var outcome: Dictionary={"choice":&"power","success":won,"chance":chance,"member_id":m.member_id,"unit_type":m.unit_type_id,"level_before":before}
	if won:
		set_level(m,before+1);e.outcome["successes"]=successes+1
		# The level's max HP comes with as much HP (a fallen unit stays down).
		GuildMemberCombatStats.heal(guild,m,maxf(0,guild.member_max_hp(m)-old_max))
		outcome["level"]=m.level;outcome["successes"]=successes+1;outcome["next_chance"]=altar_chance(successes+1)
		e.outcome["last"]=outcome.duplicate()
		return success(outcome)
	set_level(m,before-ALTAR_LEVEL_LOSS)
	var marks: Dictionary=m.potions.duplicate();marks["altarCurse"]=int(marks.get("altarCurse",0))+1;m.potions=marks
	m.current_hp=minf(m.current_hp,guild.member_max_hp(m))
	outcome["level"]=m.level;outcome["successes"]=successes;outcome["curses"]=int(marks.altarCurse)
	e.outcome.merge(outcome,true);e.outcome["last"]=outcome.duplicate()
	e.selected_choice=&"power";e.resolved=true
	return completion(&"power",outcome,true)
## Gambler's room: plays &"roulette" or &"dice" once. The result is kept on the event so the room
## can show it again.
func gamble(choice: StringName) -> Dictionary:
	if not live() or room()==null or guild.state.tower.phase!=&"event_active" or room().event==null or room().event.event_type!=&"gambler" or room().event.resolved:return failure(&"wrong_event")
	if not GAMBLE_LIMITS.has(choice):return failure(&"invalid_choice")
	var e: EventState=room().event;var played: int=int(e.purchases.get(String(choice),0))
	if played>=int(GAMBLE_LIMITS[choice].limit):return failure(&"sold_out")
	if choice==&"roulette" and not inventory.valid():return failure(&"invalid_inventory")
	var receipt: String="%s:gamble:%s"%[room().room_id,choice]
	if not ResourceTransaction.can_spend(guild.state,GAMBLE_COST,0,receipt):return failure(&"funds")
	ResourceTransaction.spend(guild.state,GAMBLE_COST,0,receipt)
	var outcome: Dictionary={"choice":choice,"gold_spent":GAMBLE_COST}
	if choice==&"roulette":
		var slot: int=rng.randi_range(0,ROULETTE.size()-1);var reward: StringName=ROULETTE[slot];outcome["slot"]=slot;outcome["reward"]=reward
		match reward:
			&"miss":pass
			&"tokens2":guild.state.tokens+=2;outcome["tokens"]=2
			&"item":
				var won: Array[StringName]=ItemRewards.roll(rng,ItemTuning.ROULETTE_ODDS,1,ItemRewards.owned_legendaries(guild.state))
				outcome["item_id"]=inventory.give(won[0] if not won.is_empty() else &"warmNecklace").item_id
			&"card":
				outcome["card_id"]=guild.state.give_strategy_card(StrategyCardCatalog.roll(rng,StrategyCardCatalog.banned(guild.state))).card_id
			_:var gold: int=int(String(reward).trim_prefix("gold"));guild.state.gold+=gold;outcome["gold"]=gold
	else:
		var mine: Array=[];var theirs: Array=[]
		for i in range(3):mine.append(rng.randi_range(1,6))
		for i in range(3):theirs.append(rng.randi_range(1,6))
		var a: int=mine.reduce(func(s,v):return s+v,0);var b: int=theirs.reduce(func(s,v):return s+v,0)
		var result: StringName=&"win" if a>b else &"draw" if a==b else &"lose";var payout: int={&"win":GAMBLE_COST*2,&"draw":GAMBLE_COST,&"lose":0}[result]
		guild.state.gold+=payout;outcome.merge({"player":mine,"gambler":theirs,"result":result,"payout":payout})
		if payout>0:outcome["gold"]=payout
	e.outcome[String(choice)]=outcome.duplicate(true);e.outcome["last"]=String(choice);e.purchases[String(choice)]=played+1
	return success(outcome)
## `member_id`: the unit that drinks a 마녀 오두막 약물.
func event(choice: StringName,member_id: String="",members: Array=[]) -> Dictionary:
	if not live() or room()==null or guild.state.tower.phase!=&"event_active" or room().cleared or room().event==null or room().event.resolved:return failure(&"wrong_event")
	var e: EventState=room().event;var outcome: Dictionary={"choice":choice}
	if not choice in e.choices and not (e.event_type==&"astrologer" and choice in [&"buy",&"reroll"]):return failure(&"invalid_choice")
	if e.event_type==&"hotSpring":
		if choice==&"bathe":
			for member in guild.living_members():
				GuildMemberCombatStats.heal(guild,member,guild.member_stats(member).max_hp*HOT_SPRING_HEAL)
				member.ultimate_gauge+=GuildMemberState.MAX_GAUGE*HOT_SPRING_GAUGE
		else:
			if not inventory.valid():return failure(&"invalid_inventory")
			var receipt: String=room().room_id+":lottery"
			if not ResourceTransaction.can_spend(guild.state,HOT_SPRING_COST,0,receipt):return failure(&"funds")
			ResourceTransaction.spend(guild.state,HOT_SPRING_COST,0,receipt)
			outcome.merge(lottery(),true)
	elif e.event_type in [&"tokenShop",TowerController.BLACKSMITH,&"mangoSapling",&"gambler"]:
		# Open events end only by leaving; their offers have their own actions.
		if choice!=&"leave":return failure(&"invalid_choice")
		outcome["purchases"]=e.purchases.duplicate()
	elif e.event_type==&"abandonedShop":
		var offer: Dictionary=abandoned_offer(choice)
		if offer.gold>0:guild.state.gold+=offer.gold;outcome["gold"]=offer.gold
		else:
			if not inventory.valid():return failure(&"invalid_inventory")
			var ids: Array=[]
			for i in range(offer.count):ids.append(inventory.give(offer.kind,"abandoned:%s:%d"%[room().room_id,i]).item_id)
			outcome["items"]=ids
	elif e.event_type==&"mushroom":
		if choice==&"eat":
			if not inventory.valid():return failure(&"invalid_inventory")
			outcome.merge(mushroom_eat(),true)
	elif e.event_type==&"altar":
		# 떠나기 and 제단에서 내려오기 end the room; climbing and the rite are altar().
		if not choice in [&"leave",&"descend"]:return failure(&"invalid_choice")
		outcome["successes"]=int(e.outcome.get("successes",0))
	elif e.event_type==&"astrologer":
		# 구매: the tokens are paid first (the room stays), then one of the cards is taken.
		var paid: bool=e.outcome.get("paid",false)
		if choice==&"buy":
			if paid:return failure(&"invalid_choice")
			var receipt: String=room().room_id+":astrologer"
			if not ResourceTransaction.can_spend(guild.state,0,ASTRO_COST,receipt):return failure(&"funds")
			ResourceTransaction.spend(guild.state,0,ASTRO_COST,receipt);e.outcome["paid"]=true
			return success({"choice":choice,"tokens_spent":ASTRO_COST})
		if choice==&"reroll":
			if not paid:return failure(&"invalid_choice")
			var cost: int=astro_reroll_cost(e);var receipt: String="%s:astrologer:reroll:%d"%[room().room_id,int(e.outcome.get("rerolls",0))]
			if not ResourceTransaction.can_spend(guild.state,cost,0,receipt):return failure(&"funds")
			ResourceTransaction.spend(guild.state,cost,0,receipt);e.outcome["rerolls"]=int(e.outcome.get("rerolls",0))+1
			var shown: Array=e.choices.filter(func(c):return String(c).begins_with("card:"));var rest: Array=e.choices.filter(func(c):return not String(c).begins_with("card:"))
			e.choices.assign(astro_cards(shown)+rest)
			return success({"choice":choice,"gold_spent":cost})
		if String(choice).begins_with("card:")!=paid:return failure(&"invalid_choice")
		if paid:
			outcome["card_id"]=guild.state.give_strategy_card(StringName(String(choice).substr(5))).card_id;outcome["tokens_spent"]=ASTRO_COST
		elif choice==&"fortune":
			ArtifactCatalog.grant(guild.state,ArtifactCatalog.BLUE_ORB);outcome["artifact"]=String(ArtifactCatalog.BLUE_ORB)
	elif e.event_type==&"innerMirror":
		if choice!=&"leave":
			var artifact: StringName=MIRROR_ARTIFACTS[choice]
			if ArtifactCatalog.has(guild.state,artifact):return failure(&"invalid_choice")
			if choice==&"face":
				# 직시한다: a copy of one unit (its level, stars and 약물 · 저주; no items, full HP).
				var member: GuildMemberState=guild.get_member(member_id)
				if member==null or GuildManager.is_tower(member):return failure(&"invalid_target")
				if guild_full():return failure(&"guild_full")
				var copy: GuildMemberState=guild.create_member(member.unit_type_id)
				if copy==null:return failure(&"invalid_target")
				copy.stars=member.stars;copy.total_exp=member.total_exp;copy.potions=member.potions.duplicate(true);copy.current_hp=guild.member_max_hp(copy)
				outcome["member_id"]=copy.member_id;outcome["unit_type"]=copy.unit_type_id;outcome["source_id"]=member_id
			elif choice==&"deny":
				# 부정한다: 플레이어 HP (never the last of it).
				var cost: int=mirror_hp_cost()
				if guild.state.player_hp<=cost:return failure(&"funds")
				guild.state.player_hp-=cost;outcome["player_hp_lost"]=cost
			ArtifactCatalog.grant(guild.state,artifact);outcome["artifact"]=String(artifact)
	elif e.event_type==&"redContract":
		if choice==&"sign":
			var member: GuildMemberState=guild.get_member(member_id)
			if member==null or GuildManager.is_tower(member) or GuildMemberCombatStats.contracted(member):return failure(&"invalid_target")
			var potions: Dictionary=member.potions.duplicate();potions["redContract"]=1;member.potions=potions
			outcome["member_id"]=member_id;outcome["unit_type"]=member.unit_type_id
		elif choice==&"trade":
			if not inventory.valid():return failure(&"invalid_inventory")
			var receipt: String=room().room_id+":contract:trade"
			if not ResourceTransaction.can_spend(guild.state,CONTRACT_GOLD,0,receipt):return failure(&"funds")
			ResourceTransaction.spend(guild.state,CONTRACT_GOLD,0,receipt)
			outcome["gold_spent"]=CONTRACT_GOLD;outcome["items"]=[inventory.give(CONTRACT_PACK,"contract:"+room().room_id).item_id]
	elif e.event_type==&"cathedral":
		if choice==&"pray":
			if members.size()<1 or members.size()>CATHEDRAL_REVIVE_LIMIT:return failure(&"invalid_selection")
			var seen: Dictionary={}
			for id in members:
				var member: GuildMemberState=guild.get_member(id)
				if member==null or member.is_alive() or seen.has(id):return failure(&"invalid_selection")
				seen[id]=true
			for id in members:
				var member: GuildMemberState=guild.get_member(id);GuildMemberCombatStats.heal(guild,member,guild.member_stats(member).max_hp*CATHEDRAL_REVIVE_HP,true);GuildMemberCombatStats.reset_bomber(member)
			outcome["revived"]=members.duplicate()
		elif CATHEDRAL_ARTIFACTS.has(choice):
			var artifact: StringName=CATHEDRAL_ARTIFACTS[choice]
			if ArtifactCatalog.has(guild.state,artifact):return failure(&"invalid_choice")
			if choice==&"offer":
				var receipt: String=room().room_id+":cathedral:offer"
				if not ResourceTransaction.can_spend(guild.state,CATHEDRAL_GOLD,0,receipt):return failure(&"funds")
				ResourceTransaction.spend(guild.state,CATHEDRAL_GOLD,0,receipt);outcome["gold_spent"]=CATHEDRAL_GOLD
			ArtifactCatalog.grant(guild.state,artifact);outcome["artifact"]=String(artifact)
	elif e.event_type==&"arena":
		if choice==&"watch":
			var receipt: String=room().room_id+":arena:seat"
			if not ResourceTransaction.can_spend(guild.state,ArenaRules.SEAT_GOLD,0,receipt):return failure(&"funds")
			ResourceTransaction.spend(guild.state,ArenaRules.SEAT_GOLD,0,receipt);outcome["gold_spent"]=ArenaRules.SEAT_GOLD
		else:
			# The fight: the room turns into its battle (deployment next; the room ends after it).
			if not ArenaRules.fighting(room()):ArenaRules.setup(room(),guild.state)
			e.selected_choice=choice;guild.state.tower.phase=&"deploy"
			return success({"choice":choice,"fight":true})
	elif e.event_type==&"witchHut":
		var member: GuildMemberState=guild.get_member(member_id)
		if member==null or GuildManager.is_tower(member):return failure(&"invalid_target")
		var before: float=guild.member_max_hp(member)
		var potions: Dictionary=member.potions.duplicate();potions[String(choice)]=int(potions.get(String(choice),0))+1;member.potions=potions
		# 초록 약물's 최대 HP comes with as much HP; a fallen unit stays down.
		var after: float=guild.member_max_hp(member)
		if member.is_alive():member.current_hp=clampf(member.current_hp+maxf(0,after-before),1,after)
		outcome["member_id"]=member_id;outcome["unit_type"]=member.unit_type_id
	elif e.event_type==&"supply":
		match choice:
			&"heal":guild.state.player_hp+=10
			&"guild":
				for member in guild.living_members():GuildMemberCombatStats.heal(guild,member,guild.member_stats(member).max_hp*SUPPLY_HEAL)
			&"gold":guild.state.gold+=300;guild.state.tokens+=1;outcome["gold"]=300;outcome["tokens"]=1
			&"loot":
				if not inventory.valid():return failure(&"invalid_inventory")
				if e.treasure_kind==&"item":outcome["item_id"]=inventory.give(e.treasure_reward,"treasure:"+room().room_id).item_id
				else:outcome["card_id"]=guild.state.give_strategy_card(e.treasure_reward).card_id
	else:return failure(&"invalid_event")
	e.selected_choice=choice;e.resolved=true;e.outcome=outcome.duplicate(true)
	# The hot spring and an eaten mushroom stay for their result page; leaving goes straight to the map.
	return completion(choice,outcome,e.event_type in [&"hotSpring",&"witchHut"] or choice==&"eat" or e.event_type in [&"astrologer",&"innerMirror",&"redContract",&"cathedral"] and choice!=&"leave")
## Draws one ticket and pays it. The ticket shows the 1st prize and its number; six cells hold
## different numbers, one of them that number only when the ticket wins.
func lottery() -> Dictionary:
	var first: StringName=LOTTERY_FIRST[rng.randi_range(0,LOTTERY_FIRST.size()-1)];var number: int=rng.randi_range(1,99)
	var won: bool=rng.randf()<LOTTERY_FIRST_CHANCE;var pool: Array=range(1,100);pool.erase(number);var cells: Array=[]
	for i in range(6):cells.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	if won:cells[rng.randi_range(0,5)]=number
	var reward: StringName=first if won else LOTTERY_OTHER[rng.randi_range(0,LOTTERY_OTHER.size()-1)]
	var out: Dictionary={"reward":reward,"first":first,"number":number,"cells":cells,"won":won}
	var grades: Dictionary={&"legendary3":&"legendary",&"ancient":&"ancient",&"common":&"common"}
	if grades.has(reward):
		var count: int=3 if reward==&"legendary3" else 1;var kinds: Array=ItemRewards.roll(rng,{grades[reward]:1.0},count,ItemRewards.owned_legendaries(guild.state))
		# Run out of 전설 the guild does not own yet: the rest come as 영웅.
		if kinds.size()<count:kinds.append_array(ItemRewards.roll(rng,{&"epic":1.0},count-kinds.size(),kinds))
		out["items"]=kinds.map(func(k):return inventory.give(k).item_id)
	elif String(reward).begins_with("tokens"):var tokens: int=int(String(reward).trim_prefix("tokens"));guild.state.tokens+=tokens;out["tokens"]=tokens
	elif String(reward).begins_with("gold"):var gold: int=int(String(reward).trim_prefix("gold"));guild.state.gold+=gold;out["gold"]=gold
	return out
## Material gear fills the lead in grade order (ItemTuning.GEAR_PRIORITY): 고대 > 전설 > 영웅 > 희귀 > 일반.
const GEAR_PRIORITY = ItemTuning.GEAR_PRIORITY
## A unit can promote with two more living units of the same character and star rank.
func promotion_eligible(member: GuildMemberState) -> bool:
	if member==null or not member.is_alive() or member.stars>=GrowthRules.MAX_STARS or GuildManager.is_tower(member):return false
	return guild.living_members().filter(func(m):return m.unit_type_id==member.unit_type_id and m.stars==member.stars).size()>=3
## The lead stays and gains a star; the two materials are consumed. Experience is pooled with a
## bonus, HP becomes the three units' average, and the materials' gear fills the lead's free slots
## (highest grade first; random within a grade; leftovers go to the inventory).
func promote(lead_id: String,material_ids: Array) -> Dictionary:
	if not inventory.valid():return failure(&"invalid_inventory")
	if not can_manage():return failure(&"management_locked")
	if material_ids.size()!=2:return failure(&"invalid_selection")
	var lead: GuildMemberState=guild.get_member(lead_id);var members: Array=[lead];var seen: Dictionary={lead_id:true}
	for id in material_ids:
		if seen.has(id):return failure(&"invalid_selection")
		seen[id]=true;members.append(guild.get_member(id))
	if members.any(func(m):return m==null or not m.is_alive() or GuildManager.is_tower(m)) or lead.stars>=GrowthRules.MAX_STARS:return failure(&"ineligible")
	if members.any(func(m):return m.unit_type_id!=lead.unit_type_id or m.stars!=lead.stars):return failure(&"ineligible")
	var total_exp: int=GrowthRules.PROMOTION_BONUS_EXP
	for member in members:total_exp+=member.total_exp
	var gear: Array=[]
	for other in members.slice(1):
		for item in inventory.equipped(other.member_id):item.equipped_to_member_id="";gear.append(item)
		# 마녀 오두막 약물 stay through 승급: a material's pass to the promoted unit.
		for key in other.potions:lead.potions[key]=int(lead.potions.get(key,0))+int(other.potions[key])
		guild.state.guild_members.erase(other.member_id)
		guild.state.last_formation.entries=guild.state.last_formation.entries.filter(func(entry):return entry.member_id!=other.member_id)
	lead.stars+=1;lead.total_exp=total_exp
	MagicShopRules.on_promote(guild)
	shuffle(gear)
	gear.sort_custom(func(a,b):return GEAR_PRIORITY.get(ItemCatalog.get_item(a.kind).grade,0)>GEAR_PRIORITY.get(ItemCatalog.get_item(b.kind).grade,0))
	var placed: Array=[];var returned: Array=[]
	for item in gear:
		var result: Dictionary=equip(item.item_id,lead.member_id)
		if result.ok:placed.append(item.item_id)
		else:returned.append(item.item_id)
	# A promoted unit comes back at full HP (its new maximum, gear included).
	lead.current_hp=guild.member_stats(lead).max_hp
	TutorialEvents.emit("unit_promoted",{"unit_type":lead.unit_type_id})
	return success({"member_id":lead.member_id,"stars":lead.stars,"level":lead.level,"equipped":placed,"returned":returned})
## 꾸러미 (PackRules): 사용하기 opens it (the choices are kept on the pack), 새로고침 rolls new ones
## for gold, a pick takes one and uses the pack up. A unit pack does not open (or give) while the
## guild is full.
func _pack(item_id: int) -> ItemInstance:
	var instance: ItemInstance=inventory.get_item(item_id)
	return instance if instance!=null and not instance.consumed and PackRules.is_pack(instance.kind) else null
func open_pack(item_id: int) -> Dictionary:
	if not can_manage():return failure(&"management_locked")
	var pack: ItemInstance=_pack(item_id)
	if pack==null:return failure(&"invalid_target")
	if PackRules.is_unit(pack.kind) and guild_full():return failure(&"guild_full")
	if not PackRules.opened(pack):
		var picks: Array=PackRules.roll(rng,guild.state,pack.kind)
		if picks.is_empty():return failure(&"empty_pack")
		PackRules.store(pack,picks)
	return success({"item_id":item_id,"choices":PackRules.choices(pack)})
func reroll_pack(item_id: int) -> Dictionary:
	if not can_manage():return failure(&"management_locked")
	var pack: ItemInstance=_pack(item_id)
	if pack==null or not PackRules.opened(pack):return failure(&"invalid_target")
	var cost: int=PackRules.reroll_cost(pack)
	if cost<0:return failure(&"reroll_used")
	var receipt: String="pack:%d:%d"%[item_id,pack.growth]
	if not ResourceTransaction.can_spend(guild.state,cost,0,receipt):return failure(&"funds")
	var picks: Array=PackRules.roll(rng,guild.state,pack.kind)
	if picks.is_empty():return failure(&"empty_pack")
	ResourceTransaction.spend(guild.state,cost,0,receipt);PackRules.store(pack,picks);pack.growth+=1
	return success({"item_id":item_id,"choices":picks,"gold_spent":cost})
func take_pack(item_id: int,index: int) -> Dictionary:
	if not can_manage():return failure(&"management_locked")
	var pack: ItemInstance=_pack(item_id)
	if pack==null or not PackRules.opened(pack):return failure(&"invalid_target")
	var picks: Array=PackRules.choices(pack)
	if index<0 or index>=picks.size():return failure(&"invalid_offer")
	if PackRules.is_unit(pack.kind):
		if guild_full():return failure(&"guild_full")
		var member: GuildMemberState=guild.create_member(int(picks[index]));pack.consumed=true
		return success({"member_id":member.member_id,"unit_type":int(picks[index])})
	var item: ItemInstance=inventory.give(picks[index]);pack.consumed=true
	return success({"item_id":item.item_id,"item_kind":picks[index]})
func execute(action: StringName,options: Dictionary={}) -> Dictionary:
	var result: Dictionary=_execute(action,options)
	if result.get("ok",false):guild.clamp_member_hp()
	return result
func _execute(action: StringName,options: Dictionary) -> Dictionary:
	match action:
		&"recruit":return recruit(options.get("offer_id",""))
		&"reroll":return reroll()
		&"lock_recruit":return lock_recruit()
		&"shop_reroll":return shop_reroll()
		&"buy":return buy(options.get("offer_id",""))
		&"equip":return equip(options.get("item_id",0),options.get("member_id",""))
		&"open_pack":return open_pack(options.get("item_id",0))
		&"pack_reroll":return reroll_pack(options.get("item_id",0))
		&"pack_take":return take_pack(options.get("item_id",0),int(options.get("index",-1)))
		&"upgrade":return buy_exp(options.get("member_id",""),1)
		&"level_up":return level_up(options.get("member_id",""))
		&"finish":return finish()
		&"rest":return rest(options.get("choice",&""),options.get("members",[]))
		&"event":return event(options.get("choice",&""),options.get("member_id",""),options.get("members",[]))
		&"token_shop":return token_shop(options.get("choice",&""),options.get("member_id",""))
		&"enhance":return blacksmith_enhance(options.get("item_id",0))
		&"pick_reward":return pick_reward(options.get("kind",&""))
		&"sell":return blacksmith_sell(options.get("item_id",0))
		&"dismiss":return dismiss(options.get("member_id",""))
		&"forge_buy":return blacksmith_buy(int(options.get("index",0)))
		&"altar":return altar(options.get("choice",&""),options.get("member_id",""))
		&"mango":return mango(options.get("choice",&""),options.get("member_id",""))
		&"gamble":return gamble(options.get("choice",&""))
		&"sortie_upgrade":return upgrade_sortie()
		&"roster_upgrade":return upgrade_roster()
		&"odds_upgrade":return upgrade_odds()
		&"promote":return promote(options.get("member_id",""),options.get("materials",[]))
	return failure(&"invalid_action")
