class_name Phase10Tests
extends RefCounted
var host: SceneTree
var checks: int=0
var failures: int=0
var groups: int=0
func verify(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;push_error("PHASE10 FAIL: "+label)
func tower() -> TowerController:
	var t:=TowerController.new();t.new_run(19,73);return t
func enter_event(t: TowerController,kind: StringName) -> void:
	var node: RoomState=t.guild.state.tower.map.get_room("0:4");node.event_type=kind
	verify(t.select_room(node.room_id)==TowerNavigationPolicy.Code.OK,"event enters")
func give(t: TowerController,kind: StringName,member: GuildMemberState) -> ItemInstance:
	var item: ItemInstance=t.content.inventory.give(kind)
	verify(item!=null and t.content_action(&"equip",{"item_id":item.item_id,"member_id":member.member_id}).ok,"gear equipped "+String(kind))
	return item
func create_battle(t: TowerController,ids: Array=[]) -> BattleManager:
	var plan:=DeploymentPlan.new(t.guild)
	var selected: Array=ids if not ids.is_empty() else [t.guild.all_members()[0].member_id]
	for i in range(selected.size()):verify(plan.place(selected[i],Vector2(100,220+i*100))==DeploymentRules.Code.OK,"deployment valid")
	var b:=BattleManager.new();b.auto_start=false;b.set_physics_process(false);host.root.add_child(b)
	verify(t.start_battle(plan,b),"content stats enter full session")
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.move_speed=0
	return b
func golden() -> void:
	groups+=1
	var web: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://migration/phase10-web-rules.json"))
	verify(ItemCatalog.LEGACY.size()==10 and ItemCatalog.LEGACY.all(func(k):return ItemCatalog.get_item(k)!=null),"ten web items still load (legacy grade)")
	for row in web.items:
		var item: ItemData=ItemCatalog.get_item(StringName(row.id))
		verify(item.display_name==row.name and item.gold_price==row.cost and item.description==row.help,"executed JS item "+row.id)
	# 0.99.72: card prices by rarity (소모 cards cheaper; 특성 1600).
	var card_prices: Dictionary={&"common":[100,70],&"rare":[300,160],&"epic":[700,450],&"legendary":[1500,900],&"trait":[1600,1600]}
	for row in web.cards:
		var d: StrategyCardData=StrategyCardCatalog.get_card(StringName(row.kind))
		verify(d.gold_price==card_prices[StrategyCardCatalog.rarity_of(d.kind)][1 if d.cooldown_type==&"consume" else 0],"card price by rarity")
	# Recruit prices are the rarity tiers (1-5 tokens), fewer units at the higher tiers.
	var per_tier: Array=[0,0,0,0,0,0]
	for data in CharacterCatalog.all().values():
		if data.type_id in CharacterCatalog.TEST_TYPES or data.type_id in CharacterCatalog.BOSS_TYPES or data.type_id in CharacterCatalog.SUMMON_TYPES or data.type_id in CharacterCatalog.TOWER_TYPES:continue
		verify(data.recruit_tokens>=1 and data.recruit_tokens<=5,"recruit price is a 1-5 token tier")
		per_tier[clampi(data.recruit_tokens,0,5)]+=1;verify(UnitRarity.tier(data.type_id)==data.recruit_tokens,"rarity tier follows the recruit price")
	verify(per_tier==[0,17,17,19,18,18],"17/17/19/18/18 units per rarity tier")
	verify(UnitRarity.label(27)=="전설" and UnitRarity.label(0)=="일반","rarity names")
	var g:=GuildManager.new();g.state.tower=TowerRunState.new();var inv:=InventoryService.new(g.state)
	var base: Dictionary={}
	for type in range(26):base[type]=[g.definition(type).max_hp,g.definition(type).attack,g.definition(type).defense_power,g.definition(type).move_speed]
	for row in web.samples:
		# The web gave each star 40 levels of stats; stars now add none (promotion pays EXP instead).
		if row.stars>0:continue
		g.state.inventory.clear()
		var member: GuildMemberState=g.create_member(row.type);member.level=row.level;member.stars=row.stars;member.fang_kills=row.kills
		for kind in row.gear:inv.give(StringName(kind)).equipped_to_member_id=member.member_id
		var stats: UnitCombatStats=g.member_stats(member)
		# Attack is now attack % (gear x fang growth): the web damage divided by its level-grown base.
		var grow: float=1+row.level*.08
		# The web grew 1.5% per kill; 0.99.68 grows UnitCombatStats.FANG_RATE, so its kill share is rescaled.
		var rate: float=stats.fang_rate();var web_rate: float=rate*.015/UnitCombatStats.FANG_RATE
		verify(is_equal_approx(stats.attack,row.stats.dmg/(g.definition(row.type).attack*grow)/(1+row.kills*web_rate)*(1+row.kills*rate)*(1+UnitRole.growth(row.type,&"attack")*row.level)),"executed JS gear/fang attack golden as attack %")
		# 정수 레벨업: the unit's 역할 (UnitRole) sets physical / magic, defense and HP a level.
		var lv: UnitCombatStats=UnitCombatStats.leveled(g.definition(row.type),row.level,1,1,1,1,true)
		verify(is_equal_approx(stats.physical_damage,roundf(UnitStatTable.base_physical(row.type)+UnitRole.growth(row.type,&"physical")*row.level)+UnitCombatStats.flat_damage_of(stats.physical_power-1)) and is_equal_approx(stats.defense,roundf(UnitStatTable.base_defense(row.type)+UnitRole.growth(row.type,&"defense")*row.level)),"table damage/defense with integer level growth")
		verify(absf(stats.max_hp-lv.max_hp*row.stats.hp/(g.definition(row.type).max_hp*(1+row.level*.12)))<=1 and absf(stats.speed-lv.speed*row.stats.speed/(g.definition(row.type).move_speed*(1+row.level*.02)))<.01,"web gear multipliers on top of the integer level growth")
		for pair in [["healing_power","healingPower"],["victory_gold","victoryGold"],["vigor_totem_count","totemCount"],["charge_totem_count","chargeTotemCount"],["fang_count","fangCount"],["opening_awl_count","openingAwlCount"]]:verify(is_equal_approx(stats.get(pair[0]),row.stats[pair[1]]*((1+UnitRole.growth(row.type,&"heal_out")*row.level) if pair[0]=="healing_power" else 1)),"executed JS growth/gear golden")
	var plain: GuildMemberState=g.create_member(0);var starred: GuildMemberState=g.create_member(0);plain.level=4;starred.level=4;starred.stars=2
	var one: GuildMemberState=g.create_member(0);one.level=4;one.stars=1
	var p_stats: UnitCombatStats=g.member_stats(plain);var s_stats: UnitCombatStats=g.member_stats(starred);var o_stats: UnitCombatStats=g.member_stats(one)
	verify(absf(s_stats.max_hp-p_stats.max_hp*3.5)<=1.5 and absf(s_stats.physical_damage-p_stats.physical_damage*3.5)<=.6 and absf(s_stats.defense-p_stats.defense*2.6)<=.6 and is_equal_approx(s_stats.speed,p_stats.speed*1.2) and s_stats.attack==p_stats.attack and is_equal_approx(s_stats.attack_speed,p_stats.attack_speed+.35) and is_equal_approx(o_stats.attack_speed,p_stats.attack_speed+.15) and is_equal_approx(float(s_stats.flat.get(&"melee",0)),float(p_stats.flat.get(&"melee",0))+25),"★2: HP · damage +250%, defense +160%, attack speed +35% (★1 +15%), move speed +20%, every tag +25")
	verify(absf(o_stats.max_hp-p_stats.max_hp*1.8)<=1.5 and absf(o_stats.physical_damage-p_stats.physical_damage*1.8)<=.6 and is_equal_approx(o_stats.speed,p_stats.speed*1.1),"★1: +80%, move speed +10%")
	for type in range(26):verify(base[type]==[g.definition(type).max_hp,g.definition(type).attack,g.definition(type).defense_power,g.definition(type).move_speed],"shared UnitData immutable")
func recruit_shop() -> void:
	groups+=1
	var t:=tower();t.select_room("0:0");var room: RoomState=t.current_room();var offers: Array[RecruitOffer]=room.recruit.offers
	var distinct: Dictionary={}
	for offer in offers:distinct[offer.unit_type_id]=true
	verify(offers.size()==TowerContentService.RECRUIT_SLOTS and distinct.size()==5,"five distinct offers")
	# Candidates show up with their price's odds at the guild's odds level (first slot: every price
	# still available).
	var odds_tower:=tower();odds_tower.select_room("0:0")
	for level in [0,7]:
		odds_tower.guild.state.odds_level=level;var seen: Dictionary={1:0,2:0,3:0,4:0,5:0};var table: Dictionary=GrowthRules.RECRUIT_ODDS[level]
		for i in range(3000):seen[UnitRarity.tier(odds_tower.content.create_offers(odds_tower.current_room(),i)[0].unit_type_id)]+=1
		verify(table.keys().all(func(p):return absf(seen[p]/30.0-table[p])<3.5),"recruit candidates follow the price odds, level %d"%level)
	verify(GrowthRules.RECRUIT_ODDS.all(func(t):return t.values().reduce(func(a,b):return a+b,0)==100),"every odds level adds up to 100%")
	var first: RecruitOffer=offers[0];t.guild.create_member(first.unit_type_id)
	var gold: int=t.guild.state.gold;var tokens: int=t.guild.state.tokens;var before: int=t.guild.all_members().size()
	var result: Dictionary=t.content_action(&"recruit",{"offer_id":first.offer_id})
	verify(result.ok and t.guild.all_members().size()==before+1,"recruit individual member")
	var member: GuildMemberState=t.guild.get_member(result.outcome.member_id)
	verify(member.level==0 and member.stars==0 and member.current_hp==t.guild.definition(member.unit_type_id).max_hp and member.energy==5 and member.ultimate_gauge==0 and member.transcendence_gauge==0 and member.stance==CombatStance.NORMAL and member.character_specific_state.is_empty(),"web initial member state")
	verify(t.guild.state.gold==gold and t.guild.state.tokens==tokens-first.token_price,"tokens only purchase")
	verify(not t.content_action(&"recruit",{"offer_id":first.offer_id}).ok,"purchased offer refused")
	verify(t.guild.all_members().filter(func(m):return m.unit_type_id==first.unit_type_id).size()>=2,"same type independently owned")
	t.guild.state.tokens=0;var seed: int=t.content_rng.state;var receipts: int=t.guild.state.transaction_receipts.size()
	verify(not t.content_action(&"recruit",{"offer_id":offers[1].offer_id}).ok and t.content_rng.state==seed and t.guild.state.transaction_receipts.size()==receipts and not offers[1].purchased,"failed recruit unchanged")
	t.return_map();verify(room.cleared and not room.consumed,"recruit clears on leaving but reenterable")
	t.select_room("0:0");verify(room.recruit.offers==offers and first.purchased,"revisit retains offers/purchase")
	t.guild.state.gold=1000;verify(t.content_action(&"reroll").ok and t.guild.state.gold==850 and room.recruit.revision==1,"reroll150")
	verify(room.recruit.offers[0].offer_id!=first.offer_id and room.recruit.offers.all(func(o):return not o.purchased),"reroll replaces purchase state")
	t.guild.state.gold=0;seed=t.content_rng.state;var revision: int=room.recruit.revision
	verify(not t.content_action(&"reroll").ok and t.content_rng.state==seed and room.recruit.revision==revision,"failed reroll RNG unchanged")
	# 모집 잠금: the list comes back as it was in the next recruit room, then the lock lifts.
	t.guild.state.gold=1000;t.guild.state.tokens=99;verify(t.content_action(&"lock_recruit").ok and t.content.recruit_locked() and not t.content_action(&"reroll").ok,"lock blocks reroll")
	verify(t.content_action(&"recruit",{"offer_id":room.recruit.offers[0].offer_id}).ok and t.guild.state.recruit_lock[0].purchased,"buying while locked is kept")
	var kept_types: Array=room.recruit.offers.map(func(o):return o.unit_type_id);var next_room:=RoomState.new();next_room.room_id="9:9";next_room.room_type=RoomType.RECRUIT
	# Recruit rooms roll their list when the run starts: the lock still replaces it on entry.
	t.content.ensure_recruit(next_room);t.content.apply_recruit_lock(next_room)
	verify(next_room.recruit.offers.map(func(o):return o.unit_type_id)==kept_types and next_room.recruit.offers[0].purchased and not next_room.recruit.offers[1].purchased and t.guild.state.recruit_lock.is_empty(),"locked list in the next room, lock lifted")
	verify(t.content_action(&"lock_recruit").ok and t.content_action(&"lock_recruit").ok and not t.content.recruit_locked(),"tap again unlocks");t.guild.state.gold=0
	# 길드원 추방: gold for a unit; its gear back in the inventory; never the last living unit.
	var gone: GuildMemberState=t.guild.all_members()[1];var kept: int=t.guild.all_members().size()
	var gear: ItemInstance=t.content.inventory.give(&"staff");gear.equipped_to_member_id=gone.member_id
	verify(not t.content_action(&"dismiss",{"member_id":gone.member_id}).ok and t.guild.get_member(gone.member_id)!=null,"추방 needs its gold")
	t.guild.state.gold=TowerContentService.DISMISS_COST;var tokens_before: int=t.guild.state.tokens;var refund: int=TowerContentService.dismiss_refund(gone.unit_type_id)
	verify(t.content_action(&"dismiss",{"member_id":gone.member_id}).ok and t.guild.get_member(gone.member_id)==null and t.guild.all_members().size()==kept-1 and t.guild.state.gold==0 and t.guild.state.tokens==tokens_before+refund and refund>0,"추방: the unit leaves for %d G and pays its tokens back"%TowerContentService.DISMISS_COST)
	verify(gear.equipped_to_member_id=="" and not gear.consumed and gear in t.content.inventory.available() and t.content.inventory.valid(),"…its gear goes back to the inventory")
	verify(not t.guild.state.last_formation.entries.any(func(e):return e.member_id==gone.member_id),"…and out of the saved formation")
	t.guild.state.gold=99999
	for m in t.guild.all_members().slice(1):m.current_hp=0
	var last: GuildMemberState=t.guild.all_members()[0]
	verify(not t.content_action(&"dismiss",{"member_id":last.member_id}).ok and t.guild.get_member(last.member_id)!=null,"the last living unit stays")
	verify(t.content_action(&"dismiss",{"member_id":t.guild.all_members()[1].member_id}).ok,"a fallen unit can be sent away")
	for m in t.guild.all_members():m.current_hp=t.guild.member_max_hp(m)
	t.guild.state.gold=0
	t.return_map();t.guild.state.gold=10000;t.select_room("0:1");room=t.current_room()
	var stock: Array[ShopOffer]=room.shop.offers
	for category in [&"equipment",&"card"]:
		var kinds: Dictionary={}
		for offer in stock:
			if offer.category==category:kinds[offer.kind]=true
		# Items: 3~5 different ones (ItemTuning.SHOP_ITEMS); cards: 2~3 kinds.
		verify(kinds.size() in ([3,4,5] if category==&"equipment" else [2,3]),"shop distinct kinds: items 3..5, cards 2..3")
	verify(stock.size()>=4 and stock.size()<=12,"shop individual stock copies4..12")
	var offer: ShopOffer=stock.filter(func(o):return o.category==&"equipment")[0];gold=t.guild.state.gold
	result=t.content_action(&"buy",{"offer_id":offer.offer_id})
	verify(result.ok and t.guild.state.gold==gold-offer.gold_price and t.content.inventory.get_item(result.outcome.item_id).kind==offer.kind,"shop buy exact cost/item")
	verify(not t.content_action(&"buy",{"offer_id":offer.offer_id}).ok,"sold duplicate refused")
	var card: ShopOffer=stock.filter(func(o):return o.category==&"card")[0];var cards: int=t.guild.state.strategy_cards.size()
	verify(t.content_action(&"buy",{"offer_id":card.offer_id}).ok and t.guild.state.strategy_cards.size()==cards+1,"shop card new instance")
	var unsold: ShopOffer=stock.filter(func(o):return not o.purchased)[0];t.guild.state.gold=0;seed=t.content_rng.state;receipts=t.guild.state.transaction_receipts.size()
	verify(not t.content_action(&"buy",{"offer_id":unsold.offer_id}).ok and t.content_rng.state==seed and t.guild.state.transaction_receipts.size()==receipts and not unsold.purchased,"shop failure atomic")
	t.return_map();verify(room.cleared and not room.consumed,"shop reenterable")
	t.select_room("0:1");verify(room.shop.offers==stock and offer.purchased,"shop stock persists")
	var a: ItemInstance=t.content.inventory.give(&"vital");var b: ItemInstance=t.content.inventory.give(&"vital")
	verify(a.item_id!=b.item_id,"same kind separate IDs")
	t.guild.state.gold=1000;t.guild.state.next_item_number=1;gold=t.guild.state.gold;seed=t.content_rng.state
	verify(not t.content_action(&"buy",{"offer_id":unsold.offer_id}).ok and t.guild.state.gold==gold and t.content_rng.state==seed,"invalid inventory cannot debit")
	# 상점 리롤: 200 G, then 150 G more each time; a whole new shelf with fresh offer ids.
	var old_ids: Array=room.shop.offers.map(func(o):return o.offer_id);t.guild.state.gold=1000
	verify(t.content_action(&"shop_reroll").ok and t.guild.state.gold==800 and TowerContentService.shop_reroll_cost(room)==350,"shop reroll 200, next 350")
	verify(t.content_action(&"shop_reroll").ok and t.guild.state.gold==450 and room.shop.offers.size()>=4 and room.shop.offers.all(func(o):return not o.purchased and not o.offer_id in old_ids),"second reroll 350, fresh shelf")
	t.guild.state.gold=499;verify(not t.content_action(&"shop_reroll").ok and t.guild.state.gold==499 and room.shop.rerolls==2,"reroll needs the gold")
func equipment_growth() -> void:
	groups+=1
	var t:=tower();var member: GuildMemberState=t.guild.all_members()[0];var base: UnitData=t.guild.definition(0);member.current_hp=40
	var vital: ItemInstance=give(t,&"vital",member)
	verify(t.guild.member_stats(member).max_hp==180 and member.current_hp==40,"vital20% no free equip heal")
	var fang: ItemInstance=give(t,&"fang",member)
	verify(is_equal_approx(t.guild.member_stats(member).attack,1.15),"fang15% attack")
	var boots: ItemInstance=t.content.inventory.give(&"boots")
	verify(not t.content_action(&"equip",{"item_id":boots.item_id,"member_id":member.member_id}).ok and boots.equipped_to_member_id.is_empty(),"two slots enforce")
	verify(not t.content_action(&"equip",{"item_id":vital.item_id,"member_id":t.guild.all_members()[1].member_id}).ok,"no move/double equip")
	member.stars=1;verify(t.content_action(&"equip",{"item_id":boots.item_id,"member_id":member.member_id}).ok,"one star three slots")
	verify(is_equal_approx(t.guild.member_stats(member).speed,base.move_speed*1.1*1.1),"★1 + boots speed")
	member.stars=2;give(t,&"boots",member)
	verify(GuildMemberCombatStats.equipment_limit(member)==4 and is_equal_approx(t.guild.member_stats(member).speed,base.move_speed*1.2*1.21),"two stars4 slots /boots multiply")
	var ids: Array=t.content.inventory.equipped(member.member_id).map(func(i):return i.item_id)
	var recovery: ItemInstance=t.content.inventory.give(&"reengrave")
	verify(t.content_action(&"equip",{"item_id":recovery.item_id,"member_id":member.member_id}).ok and recovery.consumed,"reengrave consumes")
	verify(ids.all(func(id):return t.content.inventory.get_item(id).equipped_to_member_id.is_empty()) and not t.content_action(&"equip",{"item_id":recovery.item_id,"member_id":member.member_id}).ok,"returns same IDs once")
	member.stars=0;member.current_hp=0;give(t,&"greenNecklace",member);give(t,&"greenNecklace",member)
	verify(is_equal_approx(t.guild.member_stats(member).healing_power,1.21) and member.current_hp==0,"dead equip permitted /necklace multiplication")
	t.guild.state.gold=10000
	var result: Dictionary=t.content_action(&"upgrade",{"member_id":member.member_id})
	verify(result.ok and member.total_exp==100 and member.level==1 and GrowthRules.exp_progress(member.total_exp)==20 and member.current_hp==0 and t.guild.state.gold==9900,"one 100 EXP pack: dead unit levels but stays dead, excess kept")
	verify(t.content_action(&"level_up",{"member_id":member.member_id}).ok and member.level==2 and member.total_exp==200 and t.guild.state.gold==9900-GrowthRules.pack_cost(1),"instant level-up buys the one pack still needed (105 G at Lv.1)")
	while member.level<10:verify(t.content_action(&"level_up",{"member_id":member.member_id}).ok,"level-up repeats")
	verify(member.level==10 and 10000-t.guild.state.gold>member.total_exp and member.total_exp>=1700 and member.total_exp<1800,"packs cost more as the level rises; overshoot stays as progress")
	var stats: UnitCombatStats=t.guild.member_stats(member)
	verify(stats.max_hp==350 and is_equal_approx(stats.attack,1.04) and is_equal_approx(stats.physical_damage,roundf(UnitStatTable.base_physical(0)+30)) and is_equal_approx(stats.magic_damage,roundf(UnitStatTable.base_magic(0)+20)) and is_equal_approx(stats.defense,roundf(UnitStatTable.base_defense(0)+UnitRole.growth(0,&"defense")*10)) and is_equal_approx(stats.speed,base.move_speed+10) and stats.physical_defense==10 and stats.flat.get(&"melee",0)==10 and stats.flat.get(&"ultimate",0)==10,"integer growth: hp +20, damage +3, defense +1.5, defenses / tags / 궁극기 +1, speed +1")
	var gold: int=t.guild.state.gold;var packs: int=GrowthRules.packs_to_level(member.total_exp)
	verify(t.content_action(&"level_up",{"member_id":member.member_id}).ok and member.level==11 and gold-t.guild.state.gold==packs*GrowthRules.pack_cost(10),"no level cap; level-up spends packs x 150 G at Lv.10")
	verify(t.guild.member_stats(member).max_hp==370,"growth keeps going past 10 (hp +20/level)")
	var other: GuildMemberState=t.guild.all_members()[1];t.guild.state.gold=0;var hp: float=other.current_hp
	verify(not t.content_action(&"upgrade",{"member_id":other.member_id}).ok and other.current_hp==hp and other.level==0,"failed upgrade unchanged")
	var bomber: GuildMemberState=t.guild.create_member(13);bomber.current_hp=0;bomber.character_specific_state={"bomberRush":true,"bomberRushTime":4,"bomberFuse":1};t.guild.state.gold=100
	verify(t.content_action(&"upgrade",{"member_id":bomber.member_id}).ok and not bomber.is_alive(),"dead bomber levels but stays dead")
func growth_rules() -> void:
	groups+=1
	verify(GrowthRules.exp_to_next(0)==80 and GrowthRules.exp_to_next(9)==260 and GrowthRules.exp_for_level(10)==1700,"EXP per level = 80 + 20L, same as the old gold cost")
	verify(GrowthRules.level_for_exp(1699)==9 and GrowthRules.level_for_exp(1700)==10 and GrowthRules.exp_progress(1750)==50,"level and in-level progress from total EXP")
	verify(GrowthRules.EXP_PACK==100 and GrowthRules.pack_cost()==100 and GrowthRules.pack_cost(10)==150 and GrowthRules.packs_to_level(GrowthRules.exp_for_level(3)+50)==1 and GrowthRules.packs_to_level(GrowthRules.exp_for_level(5))==2,"EXP sold in 100 packs; level-up buys ceil(missing/100)")
	var m:=GuildMemberState.new();m.level=7;verify(m.total_exp==GrowthRules.exp_for_level(7) and m.level==7,"setting a level stores its cumulative EXP")
	var t:=tower();t.guild.state.gold=10000;var limits: Array=[];var spent: Array=[]
	verify(GrowthRules.sortie_limit(t.guild.state)==3,"three units sortie by default")
	for i in range(5):
		var gold: int=t.guild.state.gold;var result: Dictionary=t.content_action(&"sortie_upgrade")
		limits.append(result.outcome.sortie_limit if result.ok else -1);spent.append(gold-t.guild.state.gold)
	verify(limits==[4,5,6,7,8] and spent==[500,900,1500,2300,3300],"five sortie upgrades: 500/900/1500/2300/3300 G, +1 each")
	var gold: int=t.guild.state.gold
	t.guild.state.gold=100000
	for i in range(6):t.content_action(&"sortie_upgrade")
	gold=t.guild.state.gold
	verify(not t.content_action(&"sortie_upgrade").ok and t.guild.state.gold==gold and GrowthRules.sortie_limit(t.guild.state)==14,"sortie tops out at fourteen")
	t=tower();t.guild.state.gold=499;verify(not t.content_action(&"sortie_upgrade").ok and t.guild.state.sortie_level==0,"sortie upgrade needs the gold")
	# Guild expansion: roster +2 per upgrade from 10, recruit odds up to level 5.
	t=tower();t.guild.state.gold=10000;verify(GrowthRules.roster_limit(t.guild.state)==10,"ten members by default")
	limits.clear();spent.clear()
	for i in range(GrowthRules.ROSTER_COSTS.size()+1):
		gold=t.guild.state.gold;var result: Dictionary=t.content_action(&"roster_upgrade")
		limits.append(result.outcome.roster_limit if result.ok else -1);spent.append(gold-t.guild.state.gold)
	verify(limits==[12,14,16,18,-1] and spent==[300,500,800,1200,0],"roster upgrades: 300/500/800/1200 G, +2 each, then max")
	# 모집 강화: every buy is 100 G into the gauge; 400 G fills Lv.1 -> Lv.2, the rest carries over.
	t.guild.state.gold=100000;gold=t.guild.state.gold
	for i in range(3):t.content_action(&"odds_upgrade")
	verify(t.guild.state.odds_level==0 and t.guild.state.odds_progress==300 and gold-t.guild.state.gold==300,"모집 강화: 100 G a buy into the gauge")
	var up: Dictionary=t.content_action(&"odds_upgrade")
	verify(up.ok and up.outcome.leveled and t.guild.state.odds_level==1 and t.guild.state.odds_progress==0 and GrowthRules.recruit_odds(t.guild.state)[4]==1,"a full gauge (400 G) is Lv.2")
	var buys: int=0
	while t.content_action(&"odds_upgrade").ok:buys+=1
	verify(buys*100==20400 and t.guild.state.odds_level==7 and t.guild.state.odds_progress==0 and GrowthRules.recruit_odds(t.guild.state)[5]==30 and gold-t.guild.state.gold==20800,"모집 강화 tops out at Lv.8 (전설 30%) after 20800 G")
	t.guild.state.odds_level=0;t.guild.state.odds_progress=0;t.guild.state.gold=99
	verify(not t.content_action(&"odds_upgrade").ok and t.guild.state.odds_progress==0,"모집 강화 needs 100 G")
	# A full guild cannot recruit: nothing is spent and the candidate stays.
	t=tower();t.select_room("0:0");t.guild.state.tokens=30
	while t.guild.all_members().size()<GrowthRules.roster_limit(t.guild.state):t.guild.create_member(0)
	var offer: RecruitOffer=t.current_room().recruit.offers[0];var full: Dictionary=t.content_action(&"recruit",{"offer_id":offer.offer_id})
	verify(not full.ok and full.code==&"guild_full" and t.guild.state.tokens==30 and not offer.purchased,"full guild refuses recruiting")
	t.guild.state.gold=1000;verify(t.content_action(&"roster_upgrade").ok and t.content_action(&"recruit",{"offer_id":offer.offer_id}).ok,"expanding the guild makes room")
func promotion() -> void:
	groups+=1
	for seed in range(12):
		var e:=TowerController.new();e.new_run(seed+3,seed+5);e.select_room("0:4")
		verify(e.current_room().event_type in TowerController.EVENT_TYPES,"promotion is no longer an event room")
	var t:=tower();t.guild.state.gold=10000
	var members: Array=[t.guild.all_members()[0],t.guild.create_member(0),t.guild.create_member(0)]
	var lead: GuildMemberState=members[0]
	members[0].level=3;members[1].level=1;members[2].total_exp=50
	members[0].current_hp=100;members[1].current_hp=60;members[2].current_hp=20
	var sword: ItemInstance=give(t,&"woodSword",lead)
	var ancient: ItemInstance=give(t,&"phoenixFeather",members[1]);var staff: ItemInstance=give(t,&"staff",members[1])
	var rare: ItemInstance=give(t,&"duelistGlove",members[2]);var feather: ItemInstance=give(t,&"hawkFeather",members[2])
	t.guild.state.last_formation.capture([DeploymentEntry.new(lead.member_id,Vector2(100,100)),DeploymentEntry.new(members[1].member_id,Vector2(100,200)),DeploymentEntry.new(members[2].member_id,Vector2(100,300))])
	var before: int=t.guild.all_members().size();var other: GuildMemberState=t.guild.create_member(1)
	verify(t.content.promotion_eligible(lead) and not t.content.promotion_eligible(other),"three same-character same-star units, no level gate")
	verify(not t.content_action(&"promote",{"member_id":lead.member_id,"materials":[members[1].member_id]}).ok,"needs two materials")
	verify(not t.content_action(&"promote",{"member_id":lead.member_id,"materials":[members[1].member_id,other.member_id]}).ok,"different character rejected")
	verify(not t.content_action(&"promote",{"member_id":lead.member_id,"materials":[members[1].member_id,members[1].member_id]}).ok,"duplicate material rejected")
	members[2].current_hp=0
	verify(not t.content_action(&"promote",{"member_id":lead.member_id,"materials":[members[1].member_id,members[2].member_id]}).ok,"dead material rejected")
	members[2].current_hp=20
	t.guild.state.guild_members.erase(other.member_id);before=t.guild.all_members().size()
	var result: Dictionary=t.content_action(&"promote",{"member_id":lead.member_id,"materials":[members[1].member_id,members[2].member_id]})
	verify(result.ok and t.guild.get_member(lead.member_id)==lead and lead.stars==1 and t.guild.all_members().size()==before-2,"lead kept, two consumed")
	verify(lead.total_exp==300+80+50+GrowthRules.PROMOTION_BONUS_EXP and lead.level==GrowthRules.level_for_exp(lead.total_exp) and lead.level==5,"EXP pooled plus bonus, level recomputed")
	verify(is_equal_approx(lead.current_hp,t.guild.member_stats(lead).max_hp),"a promoted unit comes back at full HP")
	var worn: Array=t.content.inventory.equipped(lead.member_id)
	verify(worn.size()==3 and sword in worn and ancient in worn and rare in worn,"legendary then rare fill the free slots first")
	verify(not sword.consumed,"nothing fuses on the lead")
	var leftover: Array=[staff,feather].filter(func(i):return not i.consumed and i.equipped_to_member_id.is_empty())
	verify(leftover.size()==2,"gear without a free slot goes back to the inventory")
	verify(t.guild.state.last_formation.entries.size()==1 and t.guild.state.last_formation.entries[0].member_id==lead.member_id,"formation removes consumed IDs")
	var count: int=t.guild.all_members().size();verify(not t.content_action(&"promote",{"member_id":lead.member_id,"materials":[members[1].member_id,members[2].member_id]}).ok and t.guild.all_members().size()==count,"consumed materials cannot promote again")
	# Second star: four slots; full HP at the new maximum; stars stop at two.
	t=tower();members=[t.guild.all_members()[0],t.guild.create_member(0),t.guild.create_member(0)]
	for m in members:m.stars=1;m.level=10;m.current_hp=9999
	verify(t.content_action(&"promote",{"member_id":members[0].member_id,"materials":[members[1].member_id,members[2].member_id]}).ok and members[0].stars==2 and GuildMemberCombatStats.equipment_limit(members[0])==4,"second star /four slots")
	verify(members[0].current_hp==t.guild.member_stats(members[0]).max_hp,"full HP at the new maximum")
	var more: Array=[t.guild.create_member(0),t.guild.create_member(0)]
	for m in more:m.stars=2
	verify(not t.content.promotion_eligible(members[0]) and not t.content_action(&"promote",{"member_id":members[0].member_id,"materials":[more[0].member_id,more[1].member_id]}).ok,"highest star rejected")
func rest_events() -> void:
	groups+=1
	for choice in [&"player",&"resources",&"guild",&"revive"]:
		var t:=tower();t.guild.state.player_hp=50;var m: GuildMemberState=t.guild.all_members()[0];var reserve: GuildMemberState=t.guild.create_member(0)
		m.current_hp=40;m.energy=1;reserve.current_hp=0
		give(t,&"greenNecklace",m)
		var gold: int=t.guild.state.gold;var tokens: int=t.guild.state.tokens;t.select_room("0:2")
		var result: Dictionary=t.content_action(&"rest",{"choice":choice,"members":[reserve.member_id]})
		verify(result.ok and t.current_room().cleared and t.current_room().consumed,"rest single completion "+String(choice))
		match choice:
			&"player":verify(t.guild.state.player_hp==70,"rest player20")
			&"resources":verify(t.guild.state.gold==gold+50+400 and t.guild.state.tokens==tokens+2,"rest400/2")
			&"guild":verify(is_equal_approx(m.current_hp,minf(40+150*.4*1.1,t.guild.member_stats(m).max_hp)) and reserve.current_hp==0 and m.energy==1,"rest living40 incoming bonus, no energy")
			&"revive":verify(reserve.current_hp==30 and reserve.energy==5,"rest dead20%, no energy change")
		verify(t.select_room("0:2")==TowerNavigationPolicy.Code.COMPLETED and not t.content_action(&"rest",{"choice":choice}).ok,"consumed rest stays shut")
	var t:=tower();t.guild.all_members()[0].current_hp=0;t.guild.all_members()[1].current_hp=0;t.select_room("0:2")
	verify(not t.content_action(&"rest",{"choice":&"revive","members":[t.guild.all_members()[0].member_id,t.guild.all_members()[0].member_id]}).ok,"duplicate revive IDs reject")
	var m: GuildMemberState=t.guild.all_members()[0];t.return_map();m.current_hp=40;m.energy=0;m.ultimate_gauge=30;give(t,&"greenNecklace",m)
	enter_event(t,&"hotSpring")
	verify(not t.return_map() and not t.new_run(9,1),"active event locks map/newrun")
	verify(t.content_action(&"event",{"choice":&"bathe"}).ok and is_equal_approx(m.current_hp,56.5) and m.energy==0 and is_equal_approx(m.ultimate_gauge,40),"hotSpring living10% with incoming healing, gauge +10%, no energy")
	verify(t.guild.all_members()[1].current_hp==0 and t.guild.all_members()[1].energy==5,"bathe dead unaffected")
	verify(t.return_map(),"resolved event allows map")
	var rewards: Dictionary={};var wins: int=0
	for seed_value in range(300):
		t=tower();enter_event(t,&"hotSpring");t.content_rng.seed=seed_value;var before: int=t.guild.state.gold;var tokens: int=t.guild.state.tokens
		var result: Dictionary=t.content_action(&"event",{"choice":&"lottery"})
		verify(result.ok and t.current_room().event.resolved and t.current_room().consumed,"lottery one completion")
		var o: Dictionary=result.outcome;var reward: StringName=o.reward;rewards[reward]=true;wins+=int(o.won)
		verify(o.cells.size()==6 and o.cells.count(o.number)==(1 if o.won else 0) and o.first in TowerContentService.LOTTERY_FIRST,"lottery ticket: six cells, the prize number in one only on a win")
		verify(reward==(o.first if o.won else reward) and (o.won or reward in TowerContentService.LOTTERY_OTHER),"lottery: a win pays the ticket's 1st prize")
		var gold: int=int(String(reward).trim_prefix("gold")) if String(reward).begins_with("gold") else 0
		var gained: int=int(String(reward).trim_prefix("tokens")) if String(reward).begins_with("tokens") else 0
		verify(t.guild.state.gold==before-200+gold and t.guild.state.tokens==tokens+gained,"lottery gold and tokens exact (200 G)")
		var grades: Array=t.content.inventory.available().map(func(i):return ItemCatalog.grade_of(i.kind))
		verify(grades=={&"legendary3":[&"legendary",&"legendary",&"legendary"],&"ancient":[&"ancient"],&"common":[&"common"]}.get(reward,[]),"lottery items: 전설 3, 고대 1 or 일반 1")
		before=t.guild.state.gold;var random_state: int=t.content_rng.state
		verify(not t.content_action(&"event",{"choice":&"lottery"}).ok and t.guild.state.gold==before and t.content_rng.state==random_state,"repeat lottery unchanged")
	verify(TowerContentService.LOTTERY_OTHER.all(func(r):return rewards.has(r)),"all five other lottery rewards come up")
	verify(wins>=3 and wins<=25,"lottery 1st prize about 4%% (%d of 300)"%wins)
	# The ticket: rubbing most of the foil peels the rest; a tap then closes it, once.
	var show:=LotteryShow.open(host,{"reward":&"miss","first":&"ancient","number":7,"cells":[1,2,3,4,5,6],"won":false})
	show.size=Vector2(390,844);show.age=LotteryShow.INTRO;var closed: Array=[0];show.finished.connect(func():closed[0]+=1)
	var tr: Rect2=show.ticket_rect();var k: float=tr.size.x/LotteryShow.ART.x;var c: Rect2=LotteryShow.CELLS[0]
	show.scratch(tr.position+c.position*k,tr.position+c.end*k)
	verify(show.progress()>0 and show.progress()<LotteryShow.REVEAL_AT and show.flakes.size()>0,"lottery: a stroke rubs some foil off, flakes flying")
	show.scratch_all();show._process(.016)
	verify(show.peeled_at>=0,"lottery: past 75% the rest peels by itself")
	var tap:=InputEventMouseButton.new();tap.button_index=MOUSE_BUTTON_LEFT;tap.pressed=true
	for i in range(100):show._process(.02)
	show._gui_input(tap)
	for i in range(30):show._process(.02)
	verify(closed[0]==1,"lottery: a tap after the result closes it once")
	show.get_parent().free()
	t=tower();enter_event(t,&"hotSpring");t.guild.state.gold=199;var random_state: int=t.content_rng.state
	verify(not t.content_action(&"event",{"choice":&"lottery"}).ok and t.guild.state.gold==199 and t.content_rng.state==random_state and not t.current_room().cleared,"insufficient lottery no RNG/receipt")
	for choice in [&"heal",&"guild",&"gold",&"loot"]:
		t=tower();t.guild.state.player_hp=40;m=t.guild.all_members()[0];m.current_hp=30;m.energy=0
		enter_event(t,&"supply");var event: EventState=t.current_room().event;var kind: StringName=event.treasure_kind;var selected: StringName=event.treasure_reward
		var result: Dictionary=t.content_action(&"event",{"choice":choice})
		verify(result.ok and t.current_room().cleared and t.current_room().consumed,"supply single choice")
		match choice:
			&"heal":verify(t.guild.state.player_hp==50,"supply player10")
			&"guild":verify(is_equal_approx(m.current_hp,minf(t.guild.member_stats(m).max_hp,30+t.guild.member_stats(m).max_hp*.17)) and m.energy==0,"supply living17%, no energy")
			&"gold":verify(t.guild.state.gold==1550 and t.guild.state.tokens==6,"supply300/1 + discovery50")
			&"loot":verify(t.content.inventory.available().any(func(i):return i.kind==selected) if kind==&"item" else t.guild.state.strategy_cards.any(func(c):return c.kind==selected),"preselected loot actual pool")
	t=tower();enter_event(t,&"supply");verify(t.abandon(true) and t.guild.state.game_over,"web allows abandon from active event before prediction battle")
func token_shop() -> void:
	groups+=1
	var t:=tower();var dead: Array=[t.guild.all_members()[0],t.guild.all_members()[1],t.guild.all_members()[2]]
	for m in dead:m.current_hp=0
	t.select_room("0:2")
	verify(t.content_action(&"rest",{"choice":&"revive","members":dead.map(func(m):return m.member_id)}).ok and dead.all(func(m):return m.is_alive()),"rest revives three")
	t=tower()
	while t.guild.all_members().size()<6:t.guild.create_member(0)
	var fallen: Array=t.guild.all_members().slice(0,5)
	for m in fallen:m.current_hp=0
	t.select_room("0:2");verify(not t.content_action(&"rest",{"choice":&"revive","members":fallen.map(func(m):return m.member_id)}).ok,"rest revive caps at four")
	verify(t.content_action(&"rest",{"choice":&"revive","members":fallen.slice(0,4).map(func(m):return m.member_id)}).ok and fallen.slice(0,4).all(func(m):return m.is_alive()),"rest revives four")
	t=tower();t.guild.state.tokens=30;var down: GuildMemberState=t.guild.all_members()[0];var hurt: GuildMemberState=t.guild.all_members()[1];down.current_hp=0;hurt.current_hp=10
	verify(not t.content_action(&"token_shop",{"choice":&"heal"}).ok,"token shop needs its event")
	enter_event(t,&"tokenShop");verify(not t.return_map(),"active token shop locks map")
	verify(not t.content_action(&"token_shop",{"choice":&"revive","member_id":hurt.member_id}).ok and t.guild.state.tokens==30,"revive needs a dead member")
	verify(t.content_action(&"token_shop",{"choice":&"revive","member_id":down.member_id}).ok and down.current_hp==30 and t.guild.state.tokens==28,"revive 2 tokens 20%")
	verify(t.content_action(&"token_shop",{"choice":&"restore","member_id":hurt.member_id}).ok and hurt.current_hp==t.guild.member_stats(hurt).max_hp and t.guild.state.tokens==24,"restore 4 tokens full HP")
	verify(not t.content_action(&"token_shop",{"choice":&"restore","member_id":hurt.member_id}).ok and t.guild.state.tokens==24,"restore needs a hurt member")
	var before: float=down.current_hp
	verify(t.content_action(&"token_shop",{"choice":&"heal"}).ok and is_equal_approx(down.current_hp,before+150*.10) and t.guild.state.tokens==23,"heal 1 token all living 10%")
	var items: int=t.content.inventory.available().size()
	verify(t.content_action(&"token_shop",{"choice":&"item"}).ok and t.content.inventory.available().size()==items+1 and ItemCatalog.grade_rank(t.content.inventory.available().back().kind)>=0 and ItemCatalog.grade_of(t.content.inventory.available().back().kind)!=&"ancient" and t.guild.state.tokens==21,"item 2 tokens, a random item")
	var cards: int=t.guild.state.strategy_cards.size()
	verify(t.content_action(&"token_shop",{"choice":&"card"}).ok and t.guild.state.strategy_cards.size()==cards+1 and t.guild.state.tokens==19,"card 2 tokens")
	for i in range(2):t.content_action(&"token_shop",{"choice":&"item"})
	verify(not t.content_action(&"token_shop",{"choice":&"item"}).ok and t.guild.state.tokens==15 and t.current_room().event.purchases["item"]==3,"item sold out after three")
	t.guild.state.tokens=1;verify(not t.content_action(&"token_shop",{"choice":&"card"}).ok and t.guild.state.tokens==1,"insufficient tokens refuse")
	verify(t.content_action(&"event",{"choice":&"leave"}).ok and t.current_room().cleared and t.return_map(),"leave clears shop")
	verify(not t.content_action(&"token_shop",{"choice":&"heal"}).ok,"left shop sells nothing")
	t=tower();t.guild.state.tokens=30;enter_event(t,&"tokenShop")
	for i in range(10):t.content_action(&"token_shop",{"choice":&"heal"})
	verify(not t.content_action(&"token_shop",{"choice":&"heal"}).ok and t.guild.state.tokens==20,"heal ten times max")
	# 골드 구매 (토큰 1 → 골드 200) and 토큰 구매 (골드 400 → 토큰 1), ten each.
	var g0: int=t.guild.state.gold
	verify(t.content_action(&"token_shop",{"choice":&"goldBuy"}).ok and t.guild.state.tokens==19 and t.guild.state.gold==g0+200,"골드 구매: 토큰 1 → 골드 200")
	t.guild.state.gold=5000
	verify(t.content_action(&"token_shop",{"choice":&"tokenBuy"}).ok and t.guild.state.tokens==20 and t.guild.state.gold==4600,"토큰 구매: 골드 400 → 토큰 1")
	for i in range(9):t.content_action(&"token_shop",{"choice":&"tokenBuy"})
	verify(not t.content_action(&"token_shop",{"choice":&"tokenBuy"}).ok and t.guild.state.tokens==29 and t.guild.state.gold==1000,"토큰 구매: ten a visit")
	var t2:=tower();enter_event(t2,&"tokenShop");t2.guild.state.tokens=5;t2.guild.state.gold=100
	verify(not t2.content_action(&"token_shop",{"choice":&"tokenBuy"}).ok and t2.guild.state.gold==100 and t2.guild.state.tokens==5,"토큰 구매 needs 400 gold")
## 꾸러미: 3 units / 4 items of the pack's grade, 새로고침 500 then 1000 gold, one pick uses it up;
## a unit pack does not open while the guild is full.
func packs() -> void:
	groups+=1
	for kind in PackRules.kinds():verify(ItemCatalog.get_item(kind)!=null and ItemCatalog.get_item(kind).consumable and not kind in ItemCatalog.current(),"pack is a consumable in no pool "+String(kind))
	var t:=tower();t.guild.state.gold=2000
	var pack: ItemInstance=t.content.inventory.give(&"unitPack3")
	var opened: Dictionary=t.content_action(&"open_pack",{"item_id":pack.item_id});var picks: Array=opened.outcome.get("choices",[])
	verify(opened.ok and picks.size()==3 and picks.all(func(p):return UnitRarity.tier(p)==3) and picks.size()==Dictionary(Array(picks).reduce(func(d,p):d[p]=1;return d,{})).size(),"unit pack: 3 different 희귀 units")
	verify(t.content_action(&"open_pack",{"item_id":pack.item_id}).outcome.choices==picks,"opening again shows the same choices")
	verify(t.content_action(&"pack_reroll",{"item_id":pack.item_id}).ok and t.guild.state.gold==1500,"first 새로고침 costs 500")
	verify(t.content_action(&"pack_reroll",{"item_id":pack.item_id}).ok and t.guild.state.gold==500,"second 새로고침 costs 1000")
	verify(t.content_action(&"pack_reroll",{"item_id":pack.item_id}).code==&"reroll_used" and t.guild.state.gold==500,"no third 새로고침")
	var count: int=t.guild.roster_count();var want: int=PackRules.choices(pack)[1]
	var took: Dictionary=t.content_action(&"pack_take",{"item_id":pack.item_id,"index":1})
	verify(took.ok and pack.consumed and t.guild.roster_count()==count+1 and t.guild.get_member(took.outcome.member_id).unit_type_id==want,"the picked unit joins and the pack is used")
	verify(not t.content_action(&"pack_take",{"item_id":pack.item_id,"index":0}).ok,"a used pack gives nothing more")
	# Guild full: the pack stays closed.
	var full: ItemInstance=t.content.inventory.give(&"unitPack1")
	while not t.content.guild_full():t.guild.create_member(CharacterCatalog.playable()[0])
	verify(t.content_action(&"open_pack",{"item_id":full.item_id}).code==&"guild_full" and not PackRules.opened(full) and not full.consumed,"full guild: the unit pack is not used")
	# Item pack: 4 different items of its grade.
	var items: ItemInstance=t.content.inventory.give(&"itemPack_epic")
	var shown: Array=t.content_action(&"open_pack",{"item_id":items.item_id}).outcome.choices
	verify(shown.size()==4 and shown.all(func(k):return ItemCatalog.grade_of(k)==&"epic"),"item pack: 4 영웅 items")
	var before: int=t.guild.state.inventory.size();var got: Dictionary=t.content_action(&"pack_take",{"item_id":items.item_id,"index":3})
	verify(got.ok and items.consumed and t.guild.state.inventory.size()==before+1 and got.outcome.item_kind==shown[3],"the picked item goes to the bag")
	verify(not t.content_action(&"equip",{"item_id":t.content.inventory.give(&"itemPack_rare").item_id,"member_id":t.guild.all_members()[0].member_id}).ok,"a pack is not equipped")
## 버섯 동굴: 먹기 gives one of eight outcomes and stays for its result; 떠나기 leaves at once.
func mushroom() -> void:
	groups+=1
	var seen: Dictionary={}
	for seed in range(80):
		var t:=TowerController.new();t.new_run(seed,73);enter_event(t,&"mushroom");var e: EventState=t.current_room().event
		verify(e!=null and Array(e.choices)==[&"eat",&"leave"],"eat or leave")
		t.guild.state.gold=1000;t.guild.state.tokens=10
		var hp: Dictionary={}
		for m in t.guild.living_members():hp[m.member_id]=m.current_hp
		var bag: int=t.guild.state.inventory.size()
		var r: Dictionary=t.content_action(&"event",{"choice":&"eat"});var pick: StringName=StringName(r.get("outcome",{}).get("mushroom",&""))
		verify(r.ok and pick in TowerContentService.MUSHROOM_OUTCOMES,"eating gives an outcome");seen[pick]=true
		verify(t.guild.state.tower.phase==&"content_result" and t.current_room().cleared,"stays for the result")
		var st: RunState=t.guild.state
		match pick:
			&"gold1000":verify(st.gold==2000,"gold +1000")
			&"gold2000":verify(st.gold==3000,"gold +2000")
			&"tokens6":verify(st.tokens==16,"tokens +6")
			&"lose20":verify(st.gold==800 and st.tokens==8,"20% gold and tokens lost")
			&"itemPack_epic":verify(st.inventory.size()==bag+1,"epic item pack given")
			&"hurt20",&"hurt30":
				for m in t.guild.living_members():verify(m.current_hp>=1 and m.current_hp<hp[m.member_id],"hurt, never below 1 HP")
	verify(seen.size()==TowerContentService.MUSHROOM_OUTCOMES.size(),"every outcome comes up")
	var t:=TowerController.new();t.new_run(3,73);enter_event(t,&"mushroom")
	var gold: int=t.guild.state.gold
	verify(t.content_action(&"event",{"choice":&"leave"}).ok and t.guild.state.tower.phase==&"route" and t.current_room().cleared and t.guild.state.gold==gold,"leaving goes to the map with nothing")
	verify(t.select_room(t.current_room().room_id)!=TowerNavigationPolicy.Code.OK or t.guild.state.tower.phase==&"cleared","the room cannot be played again")
## 마녀 오두막: a 약물 for one picked unit, permanent and kept through 승급 and saves.
func witch_hut() -> void:
	groups+=1
	for choice in [&"green",&"red"]:
		var t:=TowerController.new();t.new_run(5,73);enter_event(t,&"witchHut");var e: EventState=t.current_room().event
		verify(e!=null and Array(e.choices)==[&"green",&"red"],"two potions")
		var m: GuildMemberState=t.guild.living_members()[0];var before: UnitCombatStats=t.guild.member_stats(m);var hp: float=m.current_hp
		verify(not t.content_action(&"event",{"choice":choice}).ok,"a potion needs a unit")
		var r: Dictionary=t.content_action(&"event",{"choice":choice,"member_id":m.member_id});var after: UnitCombatStats=t.guild.member_stats(m)
		verify(r.ok and t.guild.state.tower.phase==&"content_result" and t.current_room().cleared and int(m.potions.get(String(choice),0))==1,"the unit drinks it, the room shows its result")
		if choice==&"green":
			verify(after.max_hp==before.max_hp+500 and is_equal_approx(after.attack,before.attack*.7) and m.current_hp==hp+500,"초록 약물: 최대 HP +500 (with the HP), 공격력 -30%")
		else:
			verify(after.max_hp==before.max_hp and is_equal_approx(after.attack,before.attack*1.25) and is_equal_approx(after.damage_taken,1.3),"붉은 약물: 공격력 +25%, 받는 피해 +30%")
		verify(StatusCatalog.collect(m,after).any(func(row):return row.key==StringName("potion_"+String(choice))),"shown as a status")
		var doc: Dictionary=JSON.parse_string(JSON.stringify(SaveSnapshotBuilder.capture(t,"witch",1).document))
		var back: SaveLoadResult=SaveSnapshotLoader.restore(doc)
		verify(back.ok() and int(back.run.guild_members[m.member_id].potions.get(String(choice),0))==1,"saved and loaded")
		doc.schema_version=20
		for member in doc.run.guild_members:member.erase("potions")
		verify(SaveSnapshotLoader.restore(doc).ok(),"a v20 save loads without potions")
	# 승급: the lead keeps its potion and gets the materials'.
	var t:=tower();t.guild.state.gold=10000
	var members: Array=[t.guild.all_members()[0],t.guild.create_member(t.guild.all_members()[0].unit_type_id),t.guild.create_member(t.guild.all_members()[0].unit_type_id)]
	members[0].potions={"green":1};members[2].potions={"red":1}
	var r: Dictionary=t.content_action(&"promote",{"member_id":members[0].member_id,"materials":[members[1].member_id,members[2].member_id]})
	verify(r.ok and members[0].potions=={"green":1,"red":1},"promotion keeps every potion")
	# 붉은 약물 in battle: the unit takes 30% more.
	var stats: UnitCombatStats=t.guild.member_stats(members[0])
	verify(is_equal_approx(stats.damage_taken,1.3),"받는 피해 on the battle stats")
## 제단: climb with a unit, take the power while it succeeds (95, 80, 65 … at least 5%); a failure
## takes 5 levels (below Lv.0 too) and lays 제단의 저주; 내려오기 / 떠나기 leave at once.
## 점성술사의 방: 구매 pays 8 tokens, then one of 4 특성 cards not held is taken; 점을 보기 gives 푸른 구
## (승급: +1000 G, 대전 +1200), offered only while the run lacks it.
## 붉은 계약서: 계약하기 (up to 4 고대 on the unit, 받는 피해 +15% per other item), 거래하기
## (1000 G for a 고대 아이템 꾸러미) or 떠난다.
func red_contract() -> void:
	groups+=1
	var t:=tower();var run: RunState=t.guild.state
	enter_event(t,&"redContract");var room: RoomState=t.current_room()
	verify(room.event.choices==[&"sign",&"trade",&"leave"] and EventStory.has(&"redContract"),"붉은 계약서: 계약하기 · 거래하기 · 떠난다")
	var ms: Array=t.guild.all_members();var m: GuildMemberState=ms[0];var other: GuildMemberState=ms[1]
	var taken: float=t.guild.member_stats(m).damage_taken
	verify(t.content_action(&"event",{"choice":&"sign","member_id":m.member_id}).ok and GuildMemberCombatStats.contracted(m) and room.event.resolved,"계약하기: the unit signs")
	verify(GuildMemberCombatStats.ancient_limit(m)==4 and GuildMemberCombatStats.ancient_limit(other)==1,"붉은 계약: 고대 4 (others 1)")
	t.return_map();m.stars=GrowthRules.MAX_STARS;other.stars=GrowthRules.MAX_STARS;run.tower.phase=&"route"
	var ancients: Array=ItemCatalog.ANCIENT.slice(0,4)
	for i in range(3):give(t,ancients[i],m)
	give(t,ancients[3],other)
	var second: ItemInstance=t.content.inventory.give(ancients[0])
	verify(not t.content_action(&"equip",{"item_id":second.item_id,"member_id":other.member_id}).ok,"without it: one 고대")
	verify(is_equal_approx(t.guild.member_stats(m).damage_taken,taken),"only 고대: no more damage taken")
	give(t,&"woodSword",m)
	verify(is_equal_approx(t.guild.member_stats(m).damage_taken,taken*1.15),"붉은 계약: 3 고대 on, 받는 피해 +15% for an item that is not 고대")
	var node: RoomState=run.tower.map.get_room("0:5");node.room_type=RoomType.EVENT;node.event_type=&"redContract";node.event=null
	verify(t.select_room("0:5")==TowerNavigationPolicy.Code.OK and not t.content_action(&"event",{"choice":&"sign","member_id":m.member_id}).ok,"a unit signs once")
	run.gold=999
	verify(not t.content_action(&"event",{"choice":&"trade"}).ok,"거래하기 needs 1000 G")
	run.gold=1500
	var r: Dictionary=t.content_action(&"event",{"choice":&"trade"})
	var pack: ItemInstance=t.content.inventory.get_item(int(r.get("outcome",{}).get("items",[0])[0])) if r.ok else null
	verify(r.ok and run.gold==500 and pack!=null and pack.kind==&"itemPack_ancient","거래하기: 1000 G for a 고대 아이템 꾸러미")
## Random events by weight: 자주 6 · 보통 4 · 드물게 2 · 아주 드물게 1 (met before: a quarter).
func event_weights() -> void:
	groups+=1
	var W: Dictionary=TowerController.EVENT_WEIGHTS
	verify(TowerController.EVENT_TYPES.all(func(e):return W.has(e)) and MultiMatch.EVENTS.all(func(e):return W.has(e)) and not &"tokenShop" in MultiMatch.EVENTS,"every event has a weight; 대전 draws no 토큰 상점")
	var rng:=RandomNumberGenerator.new();rng.seed=5;var count: Dictionary={}
	for i in range(20000):
		var e: StringName=TowerController.pick_event(rng,TowerController.EVENT_TYPES);count[e]=int(count.get(e,0))+1
	var total: float=0
	for e in TowerController.EVENT_TYPES:total+=W[e]
	verify(TowerController.EVENT_TYPES.all(func(e):return absf(count.get(e,0)/20000.0-W[e]/total)<.012),"events come as often as their weight")
	count.clear()
	for i in range(20000):
		var e: StringName=TowerController.pick_event(rng,[&"supply",&"innerMirror"],[&"supply"]);count[e]=int(count.get(e,0))+1
	verify(absf(count.get(&"supply",0)/20000.0-1.5/2.5)<.02,"an event met before comes a quarter as often")
	var n: int=MultiMatch.EVENTS.size()
	for s in [3,77,901]:
		var first: Array=range(1,n+1).map(func(r):return MultiMatch.round_event(s,r))
		var second: Array=range(n+1,2*n+1).map(func(r):return MultiMatch.round_event(s,r))
		verify(MultiMatch.EVENTS.all(func(e):return first.count(e)==1 and second.count(e)==1),"대전: every event once in the first %d rounds, then again"%n)
## 성당: 기도한다 (up to 3 dead units at HP 60%), 봉헌한다 (500 G for 십자 팬던트), 성배를 챙긴다
## (주인 잃은 성배) or 떠난다; an owned 아티팩트 is not offered again.
func cathedral() -> void:
	groups+=1
	var t:=tower();var run: RunState=t.guild.state;var A=ArtifactCatalog
	while t.guild.all_members().size()<5:t.guild.create_member(t.guild.all_members()[0].unit_type_id)
	enter_event(t,&"cathedral");var room: RoomState=t.current_room()
	verify(room.event.choices==[&"pray",&"offer",&"grail",&"leave"] and EventStory.has(&"cathedral"),"성당: 기도한다 · 봉헌한다 · 성배를 챙긴다 · 떠난다")
	var ms: Array=t.guild.all_members()
	verify(not t.content_action(&"event",{"choice":&"pray","members":[ms[0].member_id]}).ok,"기도한다: only dead units")
	for m in ms.slice(0,4):m.current_hp=0
	verify(not t.content_action(&"event",{"choice":&"pray","members":ms.slice(0,4).map(func(m):return m.member_id)}).ok,"기도한다: at most 3")
	var r: Dictionary=t.content_action(&"event",{"choice":&"pray","members":ms.slice(0,3).map(func(m):return m.member_id)})
	verify(r.ok and room.event.resolved and ms.slice(0,3).all(func(m):return is_equal_approx(m.current_hp,t.guild.member_stats(m).max_hp*.6)) and not ms[3].is_alive(),"기도한다: 3 units back at HP 60%")
	for m in ms:m.current_hp=t.guild.member_max_hp(m)
	t.return_map()
	var node: RoomState=run.tower.map.get_room("0:5");node.room_type=RoomType.EVENT;node.event_type=&"cathedral";node.event=null
	verify(t.select_room("0:5")==TowerNavigationPolicy.Code.OK,"a second 성당")
	run.gold=499
	verify(not t.content_action(&"event",{"choice":&"offer"}).ok and not A.has(run,A.CROSS_PENDANT),"봉헌한다 needs 500 G")
	run.gold=800
	verify(t.content_action(&"event",{"choice":&"offer"}).ok and run.gold==300 and A.has(run,A.CROSS_PENDANT) and A.grade_of(A.CROSS_PENDANT)==&"rare","봉헌한다: 500 G, 십자 팬던트 (희귀)")
	t.return_map()
	node=run.tower.map.get_room("0:2");node.room_type=RoomType.EVENT;node.event_type=&"cathedral";node.event=null
	verify(t.select_room("0:2")==TowerNavigationPolicy.Code.OK and node.event.choices==[&"pray",&"grail",&"leave"],"again: 봉헌한다 is gone (십자 팬던트 is held)")
	var before: float=t.guild.member_stats(ms[0]).healing_received
	verify(t.content_action(&"event",{"choice":&"grail"}).ok and A.has(run,A.LOST_GRAIL),"성배를 챙긴다: 주인 잃은 성배")
	# In battle: 성배 +10% attack, 받는 보호막 및 회복량 -15%; 팬던트 saves the first lethal blow only.
	t.return_map();t.select_room("0:3")
	var b: BattleManager=create_battle(t,[ms[0].member_id,ms[1].member_id])
	var mine: Array=b.units.filter(func(u):return u.team==0 and u.alive)
	verify(is_equal_approx(mine[0].healing_received,before*.85),"주인 잃은 성배: 받는 보호막 및 회복량 -15%")
	run.artifacts.erase(String(A.LOST_GRAIL));var without: float=A.attack_factor(t.guild,mine);run.artifacts.append(String(A.LOST_GRAIL))
	verify(is_equal_approx(A.attack_factor(t.guild,mine),without*1.1),"주인 잃은 성배: 공격력 +10%")
	verify(CharacterLifecycle.intercept_lethal(mine[0],mine[0].current_hp+50) and mine[0].alive and is_equal_approx(mine[0].current_hp,mine[0].max_hp*.1) and mine[0].invincible_remaining>=2,"십자 팬던트: HP 10%, 무적 2초")
	verify(not CharacterLifecycle.intercept_lethal(mine[1],mine[1].current_hp+50),"십자 팬던트: once a battle")
	b.free()
## 내면의 거울: 직시한다 (a unit's copy + 마음의 상흔), 외면한다 (시선 회피), 부정한다
## (플레이어 HP -20, 대전 -15, + 거짓된 평온); an owned 아티팩트's choice is not offered again.
func inner_mirror() -> void:
	groups+=1
	var t:=tower();var run: RunState=t.guild.state;var A=ArtifactCatalog
	enter_event(t,&"innerMirror");var room: RoomState=t.current_room()
	verify(room.event.choices==[&"face",&"avert",&"deny"] and EventStory.has(&"innerMirror"),"내면의 거울: 직시한다 · 외면한다 · 부정한다")
	var src: GuildMemberState=t.guild.all_members()[0];src.stars=1;src.level=7;src.potions={"green":1}
	var count: int=t.guild.roster_count();run.roster_level=0
	while t.guild.roster_count()<GrowthRules.roster_limit(run):t.guild.create_member(src.unit_type_id)
	verify(not t.content_action(&"event",{"choice":&"face","member_id":src.member_id}).ok and not A.has(run,A.MIND_SCAR),"직시한다: not with a full guild")
	for m in t.guild.all_members().slice(count):t.guild.state.guild_members.erase(m.member_id)
	var r: Dictionary=t.content_action(&"event",{"choice":&"face","member_id":src.member_id})
	var copy: GuildMemberState=t.guild.get_member(String(r.get("outcome",{}).get("member_id","")))
	verify(r.ok and copy!=null and copy.unit_type_id==src.unit_type_id and copy.stars==1 and copy.level==7 and copy.potions=={"green":1} and copy.current_hp==t.guild.member_max_hp(copy) and t.guild.roster_count()==count+1,"직시한다: the unit's copy (level, stars, 약물)")
	verify(A.has(run,A.MIND_SCAR) and room.event.resolved,"직시한다: 마음의 상흔")
	t.return_map()
	var node: RoomState=run.tower.map.get_room("0:5");node.room_type=RoomType.EVENT;node.event_type=&"innerMirror";node.event=null
	verify(t.select_room("0:5")==TowerNavigationPolicy.Code.OK and node.event.choices==[&"avert",&"deny"],"again: 직시한다 is gone (its 아티팩트 is held)")
	run.player_hp=20
	verify(not t.content_action(&"event",{"choice":&"deny"}).ok and run.player_hp==20,"부정한다: not the last 플레이어 HP")
	run.player_hp=80;var sortie: int=GrowthRules.sortie_limit(run)
	verify(t.content_action(&"event",{"choice":&"deny"}).ok and run.player_hp==60 and A.has(run,A.FALSE_PEACE) and GrowthRules.sortie_limit(run)==sortie-1,"부정한다: 플레이어 HP -20, 거짓된 평온 (출정 -1)")
	verify(A.loadout_size(run)==StrategyCardTuning.LOADOUT_SIZE,"no 시선 회피 yet: five cards")
	A.grant(run,A.AVERTED_GAZE)
	verify(A.loadout_size(run)==StrategyCardTuning.LOADOUT_SIZE-1,"시선 회피: one card fewer")
	var id: String=run.run_id;run.run_id="pvp_1";var pvp_cost: int=t.content.mirror_hp_cost();run.run_id=id
	verify(pvp_cost==15 and t.content.mirror_hp_cost()==20,"대전: 부정한다 costs 15")
	# In battle: 마음의 상흔 at the start and after a turning point; 거짓된 평온 stuns the sturdiest foe.
	t.return_map();t.select_room("0:3")
	for c in range(6):run.give_strategy_card(&"shield")
	run.card_loadout.assign(run.strategy_cards.map(func(c):return c.card_id).slice(0,5))
	var b: BattleManager=create_battle(t,[t.guild.all_members()[1].member_id])
	var mine: Array=b.units.filter(func(u):return u.team==0 and u.alive)
	var foes: Array=b.units.filter(func(u):return u.team==1 and u.alive);foes.sort_custom(func(x,y):return x.max_hp>y.max_hp)
	verify(mine.all(func(u):return is_equal_approx(u.current_hp,maxf(1,t.guild.member_max_hp(t.guild.get_member(u.source_member_id))-floorf(u.max_hp*.05)))),"마음의 상흔: 최대 HP 5% at the start")
	verify(not foes.is_empty() and foes[0].stun_remaining>5 and foes[0].stun_remaining<=5.5,"거짓된 평온: the sturdiest foe is stunned 5.5 s")
	verify(b.turning.hand.size()==4,"시선 회피: four cards go in")
	var hp: float=mine[0].current_hp;b.clock.elapsed=12;b.turning.advance(.01);b.turning.advance(2)
	if b.turning.is_paused():b.turning.resolve()
	verify(is_equal_approx(mine[0].current_hp,maxf(1,hp-floorf(mine[0].max_hp*.05))),"마음의 상흔: again when a turning point ends")
	b.free()
## 투기장: 관중석 (600 G, then the map) or one unit against one strong elite (no 서포터, no
## retreat); a win pays the floor's gold and no item; win or lose, the room ends.
func arena() -> void:
	groups+=1
	verify(not ArenaRules.pool().is_empty() and ArenaRules.pool().all(func(t):return UnitRole.of(t)!=UnitRole.SU),"투기장: no 서포터 champion")
	var t:=TowerController.new();t.new_run(8,73);var run: RunState=t.guild.state;run.gold=1000
	enter_event(t,&"arena");var room: RoomState=t.current_room()
	verify(room.event.choices==[&"watch",&"fight"] and not t.can_leave(),"투기장: 관중석 or the fight, no leaving before")
	run.gold=1000
	verify(t.content_action(&"event",{"choice":&"watch"}).ok and run.gold==400 and room.cleared and run.tower.phase==&"route","관중석: 600 G, then the map")
	t=TowerController.new();t.new_run(9,73);run=t.guild.state;run.gold=300
	enter_event(t,&"arena");room=t.current_room()
	run.gold=599
	verify(not t.content_action(&"event",{"choice":&"watch"}).ok and run.gold==599,"관중석 needs 600 G")
	verify(t.content_action(&"event",{"choice":&"fight"}).ok and run.tower.phase==&"deploy" and room.fights() and not room.cleared,"the fight: deployment next")
	var e: EnemySpawnEntry=room.encounter.enemies[0]
	verify(room.encounter.enemies.size()==1 and room.living_enemies().size()==1 and e.rank==&"elite" and e.level==TowerMapGenerator.average_level(room.floor_index)+ArenaRules.LEVEL_BONUS and UnitRole.of(e.unit_type_id)!=UnitRole.SU,"one elite champion, %d levels above the floor"%ArenaRules.LEVEL_BONUS)
	verify(is_equal_approx(e.hp_multiplier,ArenaRules.CHAMPION_HP*ArenaRules.HP_BUFF) and room.gold_reward==ArenaRules.gold(room.floor_index,false) and room.token_reward==0,"투기장의 환호: more HP; a win pays the floor's gold")
	verify(SaveValidator.validate_room(room)=="" and SaveValidator.validate_run(run).ok(),"a chosen fight is a valid save: %s"%SaveValidator.validate_room(room))
	var two:=DeploymentPlan.new(t.guild);var ms: Array=t.guild.living_members()
	two.place(ms[0].member_id,Vector2(120,300));two.place(ms[1].member_id,Vector2(120,500))
	var b2:=BattleManager.new();b2.auto_start=false;b2.set_physics_process(false);host.root.add_child(b2)
	verify(not t.start_battle(two,b2),"투기장: one unit only")
	var one:=DeploymentPlan.new(t.guild);one.place(ms[0].member_id,Vector2(120,400))
	var b: BattleManager=b2
	verify(t.start_battle(one,b),"투기장: one unit goes in")
	verify(b.started and b.has_meta("arena") and int(b.get_meta("sortie_limit"))==1 and t.session.retreat.check(b,run)==RetreatController.Code.TRIAL_LOCKED,"one unit, no retreat")
	verify(b.units.filter(func(u):return u.team==1).all(func(u):return u.state_value("arenaCheer")>0),"the champion wears 투기장의 환호")
	var step: int=0
	while not b.finished and step<30*240:b.simulate(1.0/30);step+=1
	verify(b.finished and room.cleared and room.item_choices.is_empty() and run.tower.phase in [&"result",&"gameover"],"win or lose, the room ends; no item pick")
	verify(t.select_room(room.room_id)!=TowerNavigationPolicy.Code.OK or run.tower.phase==&"cleared","the fought 투기장 does not open again")
	b.queue_free()
	verify(ArenaRules.level(9,true)==floori(ArenaRules.PVP_LEVEL_PER_ROUND*9+.5)+ArenaRules.LEVEL_BONUS and ArenaRules.gold(9,true)==ArenaRules.PVP_GOLD_BASE+ArenaRules.PVP_GOLD_STEP*9,"대전: the round's level and gold")
	# 대전: a fight still on when the rooms' time is up goes on to its result; its 전투 준비 waits.
	var m:=MultiMatch.new(41,2);verify(&"arena" in MultiMatch.EVENTS,"대전: 투기장 is one of the round's events")
	var mine: TowerController=m.players[0];var arena_room: RoomState=mine.guild.state.tower.map.get_room("0:2")
	arena_room.room_type=RoomType.EVENT;arena_room.event_type=&"arena";arena_room.event=null
	verify(mine.select_room("0:2")==TowerNavigationPolicy.Code.OK and mine.content_action(&"event",{"choice":&"fight"}).ok and arena_room.gold_reward==ArenaRules.gold(0,true),"대전 투기장: the fight, the round's gold")
	mine.guild.state.tower.phase=&"battle";m.time_left=0;m.advance(.1)
	verify(m.phase==MultiMatch.Phase.PREP and m.in_arena(0) and mine.guild.state.tower.phase==&"battle" and m.players[1].guild.state.tower.phase==&"deploy","time up: the fight goes on, the other player deploys")
	m.time_left=0;m.advance(.1)
	verify(not m.ready[0],"its deployment is not sent while it fights")
	mine.guild.state.tower.phase=&"route";m.leave_arena(0)
	verify(mine.guild.state.tower.phase==&"deploy","back from the fight: 전투 준비")
func astrologer() -> void:
	groups+=1
	var t:=TowerController.new();t.new_run(5,73);var run: RunState=t.guild.state
	run.strategy_cards.clear();run.give_strategy_card(&"the_fool");run.tokens=10
	enter_event(t,&"astrologer");var e: EventState=t.current_room().event
	var cards: Array=e.choices.filter(func(c):return String(c).begins_with("card:"))
	verify(cards.size()==4 and &"fortune" in e.choices and &"leave" in e.choices,"four cards, 점을 보기, 떠나기")
	verify(cards.all(func(c):return StrategyCardCatalog.TRAITS.has(StringName(String(c).substr(5))) and c!=&"card:the_fool"),"only 특성 cards the run does not hold")
	verify(not t.content_action(&"event",{"choice":cards[0]}).ok,"a card is taken only after paying")
	var r: Dictionary=t.content_action(&"event",{"choice":&"buy"})
	verify(r.ok and run.tokens==2 and not e.resolved and not t.content_action(&"event",{"choice":&"buy"}).ok and not t.content_action(&"event",{"choice":&"fortune"}).ok,"구매: 8 tokens, the room stays, the cards only")
	run.gold=3500
	verify(t.content_action(&"event",{"choice":&"reroll"}).ok and run.gold==2500 and t.content.astro_reroll_cost(e)==2000,"새로고침: 1000 G, then 2000 G")
	var again: Array=e.choices.filter(func(c):return String(c).begins_with("card:"))
	verify(again.size()==4 and again.all(func(c):return not c in cards and c!=&"card:the_fool"),"새로고침: four other cards, none held")
	verify(t.content_action(&"event",{"choice":&"reroll"}).ok and run.gold==500 and not t.content_action(&"event",{"choice":&"reroll"}).ok,"새로고침: 2000 G, then 3000 G is too much")
	cards=e.choices.filter(func(c):return String(c).begins_with("card:"))
	r=t.content_action(&"event",{"choice":cards[1]})
	verify(r.ok and t.current_room().cleared and run.strategy_cards.any(func(c):return String(c.kind)==String(cards[1]).substr(5)) and t.guild.state.tower.phase==&"content_result","the card is taken, the room shows its result")
	t=TowerController.new();t.new_run(6,73);run=t.guild.state;run.tokens=3
	enter_event(t,&"astrologer")
	verify(not t.content_action(&"event",{"choice":&"buy"}).ok and run.tokens==3,"구매 needs 8 tokens")
	verify(not t.content_action(&"event",{"choice":&"reroll"}).ok,"새로고침 only after paying")
	verify(t.content_action(&"event",{"choice":&"fortune"}).ok and ArtifactCatalog.has(run,ArtifactCatalog.BLUE_ORB),"점을 보기: 푸른 구")
	var members: Array=[t.guild.all_members()[0],t.guild.create_member(t.guild.all_members()[0].unit_type_id),t.guild.create_member(t.guild.all_members()[0].unit_type_id)]
	for m in members:m.stars=0
	run.tower.phase=&"route";var gold: int=run.gold
	verify(t.content_action(&"promote",{"member_id":members[0].member_id,"materials":[members[1].member_id,members[2].member_id]}).ok and run.gold==gold+1000,"푸른 구: 승급 +1000 G")
	var g:=GuildManager.new(RunState.new());g.state.run_id="pvp_1";ArtifactCatalog.grant(g.state,ArtifactCatalog.BLUE_ORB);MagicShopRules.on_promote(g)
	verify(g.state.gold==1200,"대전: +1200 G")
	var node: RoomState=t.guild.state.tower.map.get_room("0:5");node.event_type=&"astrologer";node.event=null
	t.content.ensure_event(node);verify(not &"fortune" in node.event.choices,"no 점을 보기 once the run has 푸른 구")
func altar() -> void:
	groups+=1
	verify([0,1,2,3,4,5,6,7].map(func(n):return TowerContentService.altar_chance(n))==[95,80,65,50,35,20,5,5],"chances 95/80/65/... never below 5%")
	var won: int=0;var lost: int=0
	for seed in range(60):
		var t:=TowerController.new();t.new_run(seed,73);enter_event(t,&"altar");var e: EventState=t.current_room().event
		verify(Array(e.choices)==[&"climb",&"leave"],"climb or leave")
		verify(not t.content_action(&"altar",{"choice":&"power"}).ok,"no power before climbing")
		var m: GuildMemberState=t.guild.living_members()[0];m.level=2
		verify(t.content_action(&"altar",{"choice":&"climb","member_id":m.member_id}).ok and Array(e.choices)==[&"power",&"descend"],"on the altar: power or step down")
		var level: int=m.level;var r: Dictionary=t.content_action(&"altar",{"choice":&"power"});var o: Dictionary=r.get("outcome",{})
		verify(r.ok and int(o.chance)==95,"first try at 95%")
		if o.success:
			won+=1
			verify(m.level==level+1 and not e.resolved and int(o.next_chance)==80 and t.guild.state.tower.phase==&"event_active","success: Lv +1, the altar stays, next 80%")
			var r2: Dictionary=t.content_action(&"altar",{"choice":&"power"})
			verify(r2.ok and int(r2.outcome.chance)==80,"second try at 80%")
			if r2.outcome.success:
				verify(t.content_action(&"event",{"choice":&"descend"}).ok and t.guild.state.tower.phase==&"route" and t.current_room().cleared,"stepping down leaves the room")
		else:
			lost+=1
			verify(m.level==level-5 and m.level==-3 and int(m.potions.get("altarCurse",0))==1 and e.resolved and t.guild.state.tower.phase==&"content_result","failure: Lv -5 (to Lv.-3), 제단의 저주, its result page")
			verify(is_equal_approx(t.guild.member_stats(m).damage_taken,1.1),"제단의 저주: 받는 피해 +10%")
			verify(StatusCatalog.collect(m,t.guild.member_stats(m)).any(func(row):return row.key==&"altar_curse"),"the curse shows as a status")
			var doc: Dictionary=JSON.parse_string(JSON.stringify(SaveSnapshotBuilder.capture(t,"altar",1).document));var back: SaveLoadResult=SaveSnapshotLoader.restore(doc)
			verify(back.ok() and back.run.guild_members[m.member_id].level==-3,"a level under 0 saves and loads")
	verify(won>40 and lost>0,"both outcomes come up (%d / %d)"%[won,lost])
	var t:=TowerController.new();t.new_run(3,73);enter_event(t,&"altar")
	verify(t.content_action(&"event",{"choice":&"leave"}).ok and t.guild.state.tower.phase==&"route" and t.current_room().cleared,"leaving goes to the map")
	# Levels under 0: one pack each (the Lv.1 → Lv.2 step), priced as at Lv.1, with Lv.0 stats.
	verify(GrowthRules.level_for_exp(GrowthRules.exp_for_level(-3))==-3 and GrowthRules.level_for_exp(-1)==-1 and GrowthRules.exp_to_next(-3)==GrowthRules.exp_to_next(1) and GrowthRules.pack_cost(-3)==GrowthRules.pack_cost(1),"levels under 0")
	var g:=tower();g.guild.state.gold=10000;var u: GuildMemberState=g.guild.all_members()[0];var base: float=g.guild.member_stats(u).max_hp
	u.total_exp=GrowthRules.exp_for_level(-3)
	verify(u.level==-3 and g.guild.member_stats(u).max_hp==base and GrowthRules.packs_to_level(u.total_exp)==1,"Lv.-3: Lv.0 stats, one pack to Lv.-2")
	verify(g.content_action(&"level_up",{"member_id":u.member_id}).ok and u.level==-2,"levels up from under 0")
	# 성공 lifts a unit past the level cap.
	var c:=TowerController.new();c.new_run(7,73);enter_event(c,&"altar");var top: GuildMemberState=c.guild.living_members()[0];top.level=GrowthRules.BASE_LEVEL_CAP
	c.content_action(&"altar",{"choice":&"climb","member_id":top.member_id})
	var res: Dictionary=c.content_action(&"altar",{"choice":&"power"})
	verify(not res.outcome.success or top.level==GrowthRules.BASE_LEVEL_CAP+1,"success goes past the cap")
## 버려진 상점: one of seven pairs on entry, the same pair for every player of a 대전.
func abandoned_shop() -> void:
	groups+=1
	for pair in TowerContentService.ABANDONED_OFFERS:
		for choice in pair:
			var o: Dictionary=TowerContentService.abandoned_offer(choice)
			verify(o.gold>0 or ItemCatalog.get_item(o.kind)!=null and PackRules.is_pack(o.kind) and o.count>=1,"abandoned offer parses "+String(choice))
	var seen: Dictionary={}
	for seed in range(40):
		var t:=TowerController.new();t.new_run(seed,73);enter_event(t,&"abandonedShop");var e: EventState=t.current_room().event
		verify(e!=null and TowerContentService.ABANDONED_OFFERS.has(Array(e.choices)),"two offers of one pair");seen[str(e.choices)]=true
		if seed==0:
			var gold: int=t.guild.state.gold;var bag: int=t.guild.state.inventory.size();var pick: StringName=e.choices[1]
			var r: Dictionary=t.content_action(&"event",{"choice":pick});var o: Dictionary=TowerContentService.abandoned_offer(pick)
			verify(r.ok and (t.guild.state.gold==gold+o.gold if o.gold>0 else t.guild.state.inventory.size()==bag+o.count),"the taken offer is given")
	verify(seen.size()>=5,"different pairs come up")
	# 대전: the pair comes from the shared match id and the room.
	var pairs: Array=[]
	for i in range(2):
		var t:=TowerController.new();t.new_run(11+i*7,73);t.guild.state.run_id="pvp_4242";enter_event(t,&"abandonedShop");pairs.append(t.current_room().event.choices)
	verify(pairs[0]==pairs[1],"대전: every player gets the same pair")
func blacksmith() -> void:
	groups+=1
	verify(ItemCatalog.POOLS[&"common"].all(func(k):return ItemCatalog.get_item(k).consumable or ItemCatalog.get_item(k).gold_price==100),"일반 items 100")
	verify(ItemCatalog.sell_price(&"currentOrb")==50 and ItemCatalog.sell_price(&"verdantStone")==50 and ItemCatalog.sell_price(&"duelistGlove")==150 and ItemCatalog.sell_price(&"chainRing")==350 and ItemCatalog.sell_price(&"sovereignSword")==750,"sell half: every grade")
	verify(TowerContentService.purchase_limits(TowerController.BLACKSMITH).is_empty(),"no trade limit left")
	var found: int=0
	for seed_value in range(8):
		var run:=TowerController.new();run.new_run(seed_value+1,seed_value+2)
		for room in run.guild.state.tower.map.rooms.values():
			if room.event_type==TowerController.BLACKSMITH:found+=1;verify(room.room_type==RoomType.EVENT and room.floor_index>0 and room.floor_index%5!=4,"blacksmith is a service-slot event room")
		run.select_room("0:4");verify(run.current_room().event_type in TowerController.EVENT_TYPES,"blacksmith never rolled on discovery")
	verify(found>=8,"blacksmith rooms generated (%d)"%found)
	var t:=tower();t.guild.state.gold=10000;var m: GuildMemberState=t.guild.all_members()[0];var other: GuildMemberState=t.guild.all_members()[1]
	var rare: ItemInstance=t.content.inventory.give(&"woodSword+hawkFeather")
	var before: float=t.guild.member_stats(m).physical_damage
	t.content_action(&"equip",{"item_id":rare.item_id,"member_id":m.member_id})
	before=t.guild.member_stats(m).attack_speed
	verify(rare.equipped_to_member_id==m.member_id and not t.content_action(&"enhance",{"item_id":rare.item_id}).ok,"enhance needs the blacksmith")
	enter_event(t,TowerController.BLACKSMITH);verify(not t.return_map(),"open blacksmith locks map")
	var start: int=t.guild.state.gold
	for i in range(5):verify(t.content_action(&"enhance",{"item_id":rare.item_id}).ok and rare.enhance==i+1,"equipped rare enhances to +%d"%(i+1))
	verify(t.guild.state.gold==start-3060 and not t.content_action(&"enhance",{"item_id":rare.item_id}).ok and t.guild.state.gold==start-3060,"+5 costs 3060, then stops")
	var base: ItemData=ItemCatalog.get_item(rare.kind);var up: ItemData=ItemCatalog.of(rare)
	verify(is_equal_approx(up.physical_bonus,base.physical_bonus*1.6) and is_equal_approx(up.attack_speed_bonus,base.attack_speed_bonus*1.6) and is_equal_approx(up.speed_multiplier-1,(base.speed_multiplier-1)*1.6),"+5 boosts stats by 60%")
	verify(up.opening_awl==base.opening_awl and is_equal_approx(up.ability_power,base.ability_power) and up.display_name==base.display_name+" +5" and base.display_name.find("+")<0,"abilities unchanged, name shows +5")
	verify(t.guild.member_stats(m).attack_speed>before,"enhanced gear counts in combat stats")
	var epic: ItemInstance=t.content.inventory.give(&"chainRing");var legend: ItemInstance=t.content.inventory.give(&"sovereignSword");var ancient: ItemInstance=t.content.inventory.give(&"gamblerDice")
	verify(t.content_action(&"enhance",{"item_id":epic.item_id}).ok and t.content_action(&"enhance",{"item_id":legend.item_id}).ok and not t.content_action(&"enhance",{"item_id":ancient.item_id}).ok,"영웅 · 전설 enhance, 고대 does not")
	verify(ItemCatalog.of(legend).physical_bonus>ItemCatalog.get_item(&"sovereignSword").physical_bonus,"legendary stats grow with enhancement")
	var staff: ItemInstance=t.content.inventory.give(&"staff");var gold: int=t.guild.state.gold
	verify(t.content_action(&"enhance",{"item_id":staff.item_id}).ok and staff.enhance==1 and t.guild.state.gold==gold-ItemCatalog.ENHANCE_COSTS[0],"일반 items enhance too")
	gold=t.guild.state.gold
	verify(t.content_action(&"sell",{"item_id":staff.item_id}).ok and t.guild.state.gold==gold+50 and staff.consumed,"sell staff for 50")
	var glove: ItemInstance=t.content.inventory.give(&"duelistGlove")
	verify(t.content_action(&"sell",{"item_id":glove.item_id}).ok and t.guild.state.gold==gold+50+150,"sell a rare for 150")
	verify(not t.content_action(&"sell",{"item_id":staff.item_id}).ok and t.guild.state.gold==gold+200,"no resale")
	verify(t.content_action(&"sell",{"item_id":epic.item_id}).ok and t.guild.state.gold==gold+200+350,"영웅 items sell too")
	var worn: ItemInstance=t.content.inventory.give(&"leatherArmor");t.content_action(&"equip",{"item_id":worn.item_id,"member_id":other.member_id})
	var vital: ItemInstance=t.content.inventory.give(&"vital");t.content_action(&"equip",{"item_id":vital.item_id,"member_id":other.member_id});other.current_hp=t.guild.member_stats(other).max_hp
	verify(t.content_action(&"sell",{"item_id":worn.item_id}).ok and worn.consumed and worn.equipped_to_member_id=="" and t.guild.state.gold==gold+200+350+50,"equipped items sell too: taken off first")
	verify(t.content_action(&"sell",{"item_id":vital.item_id}).ok and other.current_hp<=t.guild.member_stats(other).max_hp+.001,"…and the wearer's HP stays within its new maximum")
	# 상점: two items and a 재각인, each once, at the shop price.
	var stock: Array=t.content.blacksmith_stock()
	verify(stock.size()==3 and stock.back().kind==&"reengrave" and stock.all(func(o):return not o.sold),"상점: two items and a 재각인")
	t.guild.state.gold=5000;var before_buy: int=t.guild.state.inventory.size()
	verify(t.content_action(&"forge_buy",{"index":stock[0].index}).ok and t.guild.state.gold==5000-ItemCatalog.price(stock[0].kind) and t.guild.state.inventory.size()==before_buy+1,"buying costs the shop price")
	verify(not t.content_action(&"forge_buy",{"index":stock[0].index}).ok and t.content.blacksmith_stock()[0].sold,"…once")
	var x: ItemInstance=t.content.inventory.give(&"staff");var y: ItemInstance=t.content.inventory.give(&"redThorn")
	verify(not t.content_action(&"trade",{"items":[x.item_id,y.item_id],"kind":&"duelistGlove"}).ok and not x.consumed,"the trade tab is gone")
	verify(t.content_action(&"event",{"choice":&"leave"}).ok and t.current_room().cleared and t.return_map(),"지도로 clears the blacksmith")
	# Back in again (re-entry) and out again: 지도로 must stay open each time.
	var forge: String=t.current_room().room_id
	for i in range(2):
		verify(t.select_room(forge)==TowerNavigationPolicy.Code.OK and t.guild.state.tower.phase==&"event_active","blacksmith re-entry %d"%i)
		verify(t.can_leave() and t.return_map() and t.guild.state.tower.phase==&"route","re-entered blacksmith returns to the map %d"%i)
	verify(not t.content_action(&"sell",{"item_id":x.item_id}).ok,"closed blacksmith does nothing")
func mango_sapling() -> void:
	groups+=1
	verify([1,2,3,4,5].map(TowerContentService.blessing_gold)==[500,700,1000,1400,1900] and TowerContentService.blessing_gold(0)==0,"blessing 500/700/1000/1400/1900")
	var t:=tower();t.guild.state.gold=1000;var dead: GuildMemberState=t.guild.create_member(0);dead.current_hp=0
	enter_event(t,&"mangoSapling");var gold: int=t.guild.state.gold
	verify(not &"bless" in t.current_room().event.choices and not t.content_action(&"mango",{"choice":&"bless"}).ok,"no blessing without faith on entry")
	verify(not t.return_map(),"open mango sapling locks map")
	verify(t.content_action(&"mango",{"choice":&"revive","member_id":dead.member_id}).ok and dead.current_hp==30 and t.guild.state.gold==gold,"free revive at 20%")
	dead.current_hp=0;verify(not t.content_action(&"mango",{"choice":&"revive","member_id":dead.member_id}).ok and dead.current_hp==0,"revive once per room")
	verify(t.content_action(&"mango",{"choice":&"offer"}).ok and t.guild.state.mango_faith==1 and t.guild.state.gold==gold-200,"offering 200 G -> faith 1")
	verify(not t.content_action(&"mango",{"choice":&"offer"}).ok and t.guild.state.mango_faith==1 and t.guild.state.gold==gold-200,"offering once per room")
	verify(not t.content_action(&"event",{"choice":&"bless"}).ok and t.content_action(&"event",{"choice":&"leave"}).ok and t.current_room().cleared and t.return_map(),"지도로 ends the sapling")
	for faith in [3,4]:
		t=tower();t.guild.state.mango_faith=faith;enter_event(t,&"mangoSapling");gold=t.guild.state.gold
		verify(&"bless" in t.current_room().event.choices,"blessing offered with faith on entry")
		var result: Dictionary=t.content_action(&"mango",{"choice":&"bless"})
		verify(result.ok and t.guild.state.mango_faith==0 and t.guild.state.gold==gold+TowerContentService.blessing_gold(faith) and int(result.outcome.gold)==[0,0,0,1000,1400][faith],"blessing spends all faith for gold")
		verify(not t.content_action(&"mango",{"choice":&"bless"}).ok and not t.content_action(&"mango",{"choice":&"offer"}).ok and t.guild.state.mango_faith==0,"bless once, and no offering after a blessing")
	t=tower();t.guild.state.mango_faith=2;enter_event(t,&"mangoSapling")
	verify(t.content_action(&"mango",{"choice":&"offer"}).ok and not t.content_action(&"mango",{"choice":&"bless"}).ok and t.guild.state.mango_faith==3,"offering or blessing, not both")
	t=tower();t.guild.state.gold=150;enter_event(t,&"mangoSapling");t.guild.state.gold=150
	verify(not t.content_action(&"mango",{"choice":&"offer"}).ok and t.guild.state.mango_faith==0 and t.guild.state.gold==150,"offering needs 200 G")
func gambler() -> void:
	groups+=1
	var rewards: Dictionary={};var results: Dictionary={}
	for seed_value in range(60):
		var t:=tower();t.guild.state.gold=1000;enter_event(t,&"gambler");t.content_rng.seed=seed_value
		var gold: int=t.guild.state.gold;var tokens: int=t.guild.state.tokens;var items: int=t.content.inventory.available().size();var cards: int=t.guild.state.strategy_cards.size()
		var spin: Dictionary=t.content_action(&"gamble",{"choice":&"roulette"});var reward: StringName=spin.outcome.reward;rewards[reward]=true
		verify(spin.ok and TowerContentService.ROULETTE[int(spin.outcome.slot)]==reward,"roulette lands on a slot")
		match reward:
			&"miss":verify(t.guild.state.gold==gold-200,"roulette miss")
			&"tokens2":verify(t.guild.state.gold==gold-200 and t.guild.state.tokens==tokens+2,"roulette tokens")
			&"item":verify(t.content.inventory.available().size()==items+1 and ItemCatalog.grade_rank(t.content.inventory.available().back().kind)>=0 and ItemCatalog.grade_of(t.content.inventory.available().back().kind)!=&"ancient","roulette item")
			&"card":verify(t.guild.state.strategy_cards.size()==cards+1,"roulette card")
			_:verify(t.guild.state.gold==gold-200+int(String(reward).trim_prefix("gold")),"roulette gold")
		verify(not t.content_action(&"gamble",{"choice":&"roulette"}).ok and t.current_room().event.outcome.roulette.reward==reward,"roulette once per room, result kept")
		gold=t.guild.state.gold;var dice: Dictionary=t.content_action(&"gamble",{"choice":&"dice"})
		var a: int=dice.outcome.player.reduce(func(s,v):return s+v,0);var b: int=dice.outcome.gambler.reduce(func(s,v):return s+v,0)
		verify(dice.ok and dice.outcome.player.size()==3 and dice.outcome.gambler.size()==3 and dice.outcome.player.all(func(v):return v>=1 and v<=6),"three dice each")
		var expected: StringName=&"win" if a>b else &"draw" if a==b else &"lose";results[expected]=true
		verify(dice.outcome.result==expected and t.guild.state.gold==gold-200+{&"win":400,&"draw":200,&"lose":0}[expected],"higher total wins double, tie refunds")
		verify(not t.content_action(&"gamble",{"choice":&"dice"}).ok,"dice once per room")
	verify(rewards.size()==8 and results.size()==3,"every roulette slot and dice result occurs")
	var t:=tower();enter_event(t,&"gambler");t.guild.state.gold=199
	verify(not t.content_action(&"gamble",{"choice":&"dice"}).ok and t.guild.state.gold==199,"games need 200 G")
	verify(not t.content_action(&"event",{"choice":&"roulette"}).ok and t.content_action(&"event",{"choice":&"leave"}).ok and t.return_map(),"지도로 ends the gambler's room")
func rewards_transactions() -> void:
	groups+=1
	var t:=tower();var member: GuildMemberState=t.guild.all_members()[0];give(t,&"greenNecklace",member);member.current_hp=0;member.energy=0
	var floor: FloorState=t.guild.state.tower.map.floors[0];floor.bonus=&"heal"
	for id in floor.room_ids:t.guild.state.tower.map.get_room(id).cleared=true
	t.refresh_progress(0);verify(member.current_hp==33 and member.energy==0,"conquest20% revives with incoming1.1, no energy")
	t=tower();floor=t.guild.state.tower.map.floors[0];floor.bonus=&"item";floor.bonus_item_kind=&"vigorTotem"
	for id in floor.room_ids:t.guild.state.tower.map.get_room(id).cleared=true
	t.refresh_progress(0);verify(t.content.inventory.available().size()==1 and t.guild.state.tower.reward_requests[0].fulfilled,"conquest item given immediately once")
	t.process_reward_requests();t.refresh_progress(0);verify(t.content.inventory.available().size()==1,"reward receipt prevents rerender duplicate")
	var request:=RewardRequest.new();request.reward_id="other";request.kind=&"item";request.item_kind=&"fang"
	verify(t.content.inventory.consume_reward(request) and not t.content.inventory.consume_reward(request),"RewardRequest single fulfill")
	var run: RunState=t.guild.state;var gold: int=run.gold
	verify(ResourceTransaction.spend(run,10,1,"test") and not ResourceTransaction.spend(run,10,1,"test") and run.gold==gold-10,"transaction single receipt")
	var receipts: int=run.transaction_receipts.size();verify(not ResourceTransaction.spend(run,-1,0,"negative") and run.transaction_receipts.size()==receipts,"negative resource transaction refuses")
	# Completion cannot be forged from a UI-created result object.
	var forged:=RoomContentResult.new();forged.room_id="0:2";forged.receipt="fake"
	verify(not t.complete_room_content("0:2",forged),"unissued completion rejected")
func prediction() -> void:
	groups+=1
	var rng:=RandomNumberGenerator.new();rng.seed=73
	for i in range(30):
		var state: PredictionState=PredictionRules.create(rng);verify(state.teams.size()>=2 and state.teams.size()<=6 and PredictionRules.valid(state),"prediction 2-6 teams")
		for team in state.teams:verify(team.types.size()>=1 and team.types.size()<=PredictionRules.MAX_CROWD and team.types.all(func(type):return type>=0 and type<CharacterCatalog.NAMES.size()),"prediction types/size")
	for verdict in [&"correct",&"incorrect",&"draw"]:
		var t:=tower();enter_event(t,&"prediction");var event: EventState=t.current_room().event;var state: PredictionState=event.prediction
		verify(not t.return_map() and not t.choose_prediction_stake(51),"prediction navigation/invalid stake")
		verify(t.choose_prediction_team(0) and t.choose_prediction_stake(50),"independent team/stake selection")
		var gold: int=t.guild.state.gold;var hp: float=t.guild.state.player_hp;var member_hp: float=t.guild.all_members()[0].current_hp
		var b:=BattleManager.new();b.auto_start=false;b.set_physics_process(false);host.root.add_child(b)
		verify(t.start_prediction(b) and t.guild.state.gold==gold-50 and not t.return_map() and not t.abandon(true),"stake paid /no exit during watch")
		verify(b.common_combat_enabled and b.full_characters_enabled and b.turning==null and b.units.all(func(u):return u.source_member_id.is_empty()),"isolated full prediction battle")
		for u in b.units:
			if verdict==&"draw" or u.original_team!=(0 if verdict==&"correct" else 1):u.receive_damage(10000,b.units[0])
		b.check_outcome()
		verify(state.result==verdict and t.current_room().cleared and t.current_room().consumed,"actual battle verdict clears event")
		verify(t.guild.state.gold==gold-50+(100 if verdict==&"correct" else 50 if verdict==&"draw" else 0) and t.guild.state.tokens==5+int(verdict==&"correct"),"prediction payout actual")
		verify(t.guild.state.player_hp==hp and t.guild.all_members()[0].current_hp==member_hp and t.guild.all_members()[0].energy==5,"spectator battle cannot damage/settle guild")
		var paid: int=t.guild.state.gold;t._prediction_finished(b.result);verify(t.guild.state.gold==paid,"prediction duplicate ignored")
		verify(t.return_map(),"resolved prediction returns map");b.free()
func combat() -> void:
	groups+=1
	var t:=tower();var members: Array=t.guild.all_members();var m: GuildMemberState=members[0];var friend: GuildMemberState=members[1]
	m.level=2;m.stars=1;give(t,&"greenNecklace",m);give(t,&"vigorTotem",m);give(t,&"greenNecklace",friend)
	t.select_room("0:3");var b:=create_battle(t,[m.member_id,friend.member_id]);var u: BattleUnit=b.units[0];var a: BattleUnit=b.units[1];var stats: UnitCombatStats=t.guild.member_stats(m)
	verify(u.max_hp==stats.max_hp and is_equal_approx(u.attack_power,stats.physical_damage*stats.attack) and u.defense_power==stats.defense and u.data==t.guild.definition(0),"level/star/gear derived Unit stats")
	u.current_hp=100;a.current_hp=50;u.position=Vector2(100,300);a.position=Vector2(200,300)
	EquipmentCombatEffects.advance(u,5)
	verify(is_equal_approx(u.current_hp,100+3.6*1.1*1.1) and is_equal_approx(a.current_hp,50+6*1.1*1.1),"totem self/outgoing/incoming math")
	CharacterAbility.restore_hp(u,10,u);verify(is_equal_approx(u.current_hp,100+3.6*1.21+10*1.21),"self heal double multiplier")
	u.current_hp=40;b.clock.elapsed=12;b.turning.advance(.01);b.turning.advance(2)
	var clock: float=u.state_value("totemClock");var hp: float=u.current_hp;b.simulate(1)
	verify(u.state_value("totemClock")==clock and u.current_hp==hp,"hold freezes totem")
	var card: StrategyCardInstance=t.guild.state.strategy_cards[0];b.turning.hand.append(card.card_id);b.turning.current.selected_member_id=m.member_id;b.turning.current.selected_actor_id="";b.turning.select_card(card.card_id)
	verify(b.turning.use_selected_card().get("code")==StrategyCardExecutor.Code.OK and is_equal_approx(u.current_hp,40+u.max_hp*.3*1.1),"mango through real gear healing")
	u.transcendence_gauge=100;u.ultimate.cast.clear();u.stun_remaining=0;u.combat.cancel(u)
	verify(b.transcendence.begin(u,Vector2.ZERO),"manual transcend aim")
	clock=u.state_value("totemClock");b.simulate(.5);verify(u.state_value("totemClock")==clock,"transcendence freezes totem")
	b.transcendence.release(true);b.turning.resolve();u.current_hp=100
	for enemy in b.units:
		if enemy.original_team==1:enemy.receive_damage(10000,u)
	b.check_outcome()
	verify(is_equal_approx(m.current_hp,100) and b.result.final_hp_by_member_id[m.member_id]==m.current_hp,"no victory heal; snapshot keeps battle HP")
	b.free()
	# Charge totem + CC blocks, first battle awl, permanent fangs and retry.
	t=tower();m=t.guild.all_members()[0];friend=t.guild.all_members().filter(func(x):return x!=m and not CharacterCatalog.all()[x.unit_type_id].tags.has("방황") and CharacterCatalog.all()[x.unit_type_id].ultimate_windup>=0)[0];give(t,&"chargeTotem",m);give(t,&"thickAwl",m);give(t,&"predatorFang",friend);give(t,&"predatorFang",friend)
	t.select_room("0:5");b=create_battle(t,[m.member_id,friend.member_id]);u=b.units[0];a=b.units[1]
	verify(b.projectiles.filter(func(p):return p.kind=="openingAwl").size()==1,"opening awl first attempt once")
	var awl: BattleProjectile=b.projectiles.filter(func(p):return p.kind=="openingAwl")[0]
	verify(awl.velocity==Vector2(1050,0) and awl.hit_radius==28 and awl.power==45 and awl.lifetime==1.1,"exact awl parameters")
	var enemy: BattleUnit=b.units[2];enemy.parry_remaining=0;enemy.invincible_remaining=0;var enemy_hp: float=enemy.current_hp
	ProjectileRules.hit(awl,enemy);verify(enemy.stun_remaining==4 and enemy.current_hp==enemy_hp,"awl stuns4 no damage")
	u.position=Vector2(100,300);a.position=Vector2(200,300);u.ultimate_gauge=0;a.ultimate_gauge=0;a.stun_remaining=2
	EquipmentCombatEffects.advance(u,4);verify(u.ultimate_gauge==2.4 and a.ultimate_gauge==0,"charge self2.4/CC blocks ally")
	a.stun_remaining=0;EquipmentCombatEffects.advance(u,4);verify(u.ultimate_gauge==4.8 and a.ultimate_gauge==4,"charge ally4")
	var base_attack: float=a.attack_power;enemy.receive_damage(10000,a)
	verify(a.equipment_fang_kills==2 and is_equal_approx(a.attack_power,base_attack*1.016),"two fangs linear +1.6% on kill")
	b.clock.elapsed=20;verify(t.session.request_retreat(),"gear retreat")
	verify(friend.fang_kills==2 and t.content.inventory.equipped(friend.member_id).size()==2,"fang/ownership persists")
	t.return_map();t.select_room("0:5");b.free();b=create_battle(t,[m.member_id,friend.member_id])
	verify(not b.projectiles.any(func(p):return p.kind=="openingAwl") and is_equal_approx(b.units[1].attack_power,base_attack*1.016),"retry skips awl but retains growth")
	b.free()
	# Healer's actual windup release applies both equipped healing factors.
	t=tower();var healer: GuildMemberState=t.guild.all_members()[3];m=t.guild.all_members()[0]
	give(t,&"greenNecklace",healer);give(t,&"greenNecklace",m);give(t,&"vigorTotem",m)
	t.select_room("0:3");b=create_battle(t,[healer.member_id,m.member_id]);u=b.units[0];a=b.units[1]
	u.position=Vector2(100,300);a.position=Vector2(200,300);a.current_hp=30
	u.combat.start_heal(u,a);u.combat.advance(u,2,b)
	verify(is_equal_approx(a.current_hp,30+22*1.21),"actual healer release outgoing/incoming necklace")
	# Web equipment loop is alive/faction based, even while a frog carries the ally.
	u.current_hp=20;u.frog_carrier=a.actor_id();EquipmentCombatEffects.advance(a,5)
	verify(is_equal_approx(u.current_hp,20+6*1.21),"totem includes living swallowed ally")
	b.clock.elapsed=20;verify(t.session.request_retreat(),"heal/totem retreat");b.free()
	# Golden token applies only to participating survivors on FIRST victory.
	t=tower();m=t.guild.all_members()[0];give(t,&"goldToken",m);give(t,&"goldToken",m);t.select_room("0:3");b=create_battle(t)
	var gold: int=t.guild.state.gold
	for gold_enemy in b.units:
		if gold_enemy.original_team==1:gold_enemy.receive_damage(10000,b.units[0])
	var kill_gold: int=t.guild.state.gold-gold;b.check_outcome()
	verify(t.guild.state.gold==gold+kill_gold+t.current_room().gold_reward+80,"two golden tokens +80 victory")
	gold=t.guild.state.gold;t._settled(b.result,BattleSettlement.Status.APPLIED);verify(t.guild.state.gold==gold,"battle rewards not duplicated by content")
	b.free()
func invalid_operations() -> void:
	groups+=1
	var t:=tower();t.select_room("0:1");var offer: ShopOffer=t.current_room().shop.offers[0];offer.category=&"invalid"
	var gold: int=t.guild.state.gold;var rng_state: int=t.content_rng.state
	verify(not t.content_action(&"buy",{"offer_id":offer.offer_id}).ok and t.guild.state.gold==gold and t.content_rng.state==rng_state,"invalid stock category transaction unchanged")
	t=tower();enter_event(t,&"prediction");t.choose_prediction(0,50)
	t.current_room().event.prediction.teams[0].types=[999];var combat_state: int=t.combat_rng.state;gold=t.guild.state.gold
	var b:=BattleManager.new();b.auto_start=false;host.root.add_child(b)
	verify(not t.start_prediction(b) and t.combat_rng.state==combat_state and t.guild.state.gold==gold and t.guild.state.transaction_receipts.is_empty(),"invalid prediction fails atomically including combat RNG")
	b.free();t=tower()
	for member in t.guild.all_members():member.current_hp=0
	verify(not t.content_action(&"upgrade",{"member_id":t.guild.all_members()[0].member_id}).ok and t.guild.state.game_over,"content does not revive a gameover guild")
func run(tree: SceneTree) -> void:
	# Source-parity formulas: checked without the 0.75.0 balance layer.
	UnitBalance.enabled=false
	host=tree;golden();recruit_shop();equipment_growth();growth_rules();promotion();rest_events();token_shop();packs();abandoned_shop();mushroom();witch_hut();astrologer();arena();inner_mirror();red_contract();cathedral();event_weights();altar();blacksmith();mango_sapling();gambler();rewards_transactions();prediction();combat();invalid_operations()
	UnitBalance.enabled=true
	print("PHASE 10 RESULT: ",groups," groups; ",checks," checks; ",failures," failures")
