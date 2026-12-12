class_name MultiBot
extends RefCounted
## The stage-1 opponent: plays player `index` at once whenever a phase starts. In the rooms it
## recruits what its tokens buy, buys a couple of items, takes an event choice, rests (revives the
## dead, else heals the hurt, else takes resources), wears what it
## has, raises its sortie when it has more units than it may deploy, spends the rest of its gold on
## its best units' levels and is ready; it deploys every unit it may; after a loss it takes the
## first reward.
const GOLD_RESERVE: int = 300
var index: int = 1

func act(game: MultiMatch) -> void:
	var c: TowerController = game.players[index]
	match game.phase:
		MultiMatch.Phase.ROOMS:
			if game.ready[index]:return
			_rooms(c)
			game.rooms_ready(index)
		MultiMatch.Phase.PREP:
			if not game.ready[index]:game.submit(index, game.auto_formation(index))
		MultiMatch.Phase.RESULT:
			if not game.rewards[index].is_empty():game.pick_reward(index, game.rewards[index][0])
			if not game.ready[index]:game.next_ready(index)

func _rooms(c: TowerController) -> void:
	var state: RunState = c.guild.state
	for id in state.tower.map.floors[state.strategy_progress.current_depth].room_ids:
		var room: RoomState = state.tower.map.get_room(id)
		if room.room_type not in [RoomType.SHOP, RoomType.RECRUIT, RoomType.REST, RoomType.EVENT] or room.event_type == &"prediction":continue
		if c.select_room(id) != TowerNavigationPolicy.Code.OK:continue
		match room.room_type:
			RoomType.RECRUIT:
				for offer in room.recruit.offers:
					if not offer.purchased and state.tokens >= offer.token_price:c.content_action(&"recruit", {"offer_id": offer.offer_id})
			RoomType.SHOP:
				var bought: int = 0
				for offer in room.shop.offers:
					if bought < 2 and not offer.purchased and offer.category == &"equipment" and state.gold - offer.gold_price >= GOLD_RESERVE and c.content_action(&"buy", {"offer_id": offer.offer_id}).ok:bought += 1
			RoomType.REST:
				var dead: Array = c.guild.all_members().filter(func(m):return not m.is_alive()).map(func(m):return m.member_id)
				if not dead.is_empty():c.content_action(&"rest", {"choice": &"revive", "members": dead.slice(0, c.content.rest_revive_limit())})
				elif c.guild.living_members().any(func(m):return m.current_hp < c.guild.member_max_hp(m) * .7):c.content_action(&"rest", {"choice": &"guild"})
				else:c.content_action(&"rest", {"choice": &"resources"})
			RoomType.EVENT:
				_event(c, room.event)
		c.return_map()
	# Everything bought goes on someone who has room for it.
	for item in c.content.inventory.available():
		for member in c.guild.living_members():
			if c.content_action(&"equip", {"item_id": item.item_id, "member_id": member.member_id}).ok:break
	# More units than the sortie takes: one more slot when the gold allows.
	var cost: int = GrowthRules.sortie_cost(state)
	if c.guild.living_members().size() > GrowthRules.sortie_limit(state) and cost >= 0 and state.gold - cost >= GOLD_RESERVE:c.content_action(&"sortie_upgrade")
	# The rest goes into the levels of the units it deploys, the lowest first.
	var best: Array = c.guild.living_members()
	best.sort_custom(func(a, b):return a.stars > b.stars or a.stars == b.stars and a.level > b.level)
	best = best.slice(0, GrowthRules.sortie_limit(state))
	while state.gold - GrowthRules.pack_cost() >= GOLD_RESERVE:
		var open: Array = best.filter(func(m):return not GrowthRules.at_cap(m))
		if open.is_empty():break
		open.sort_custom(func(a, b):return a.level < b.level)
		if not c.content_action(&"upgrade", {"member_id": open[0].member_id}).ok:break

## One event choice: the prize; the token shop revives the dead, then its tokens go on items.
func _event(c: TowerController, event: EventState) -> void:
	var state: RunState = c.guild.state
	match event.event_type:
		&"supply":
			c.content_action(&"event", {"choice": &"loot" if event.treasure_kind == &"item" else &"gold"})
		&"hotSpring":
			c.content_action(&"event", {"choice": &"lottery" if state.gold - TowerContentService.HOT_SPRING_COST >= GOLD_RESERVE else &"bathe"})
		_:
			if event.event_type == &"tokenShop":
				for member in c.guild.all_members():
					if not member.is_alive():c.content_action(&"token_shop", {"choice": &"revive", "member_id": member.member_id})
				while c.content_action(&"token_shop", {"choice": &"item"}).ok:pass
			c.content_action(&"event", {"choice": &"leave"})
