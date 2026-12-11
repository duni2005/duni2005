class_name MultiBot
extends RefCounted
## The stage-1 opponent: plays player `index` at once whenever a phase starts. In the rooms it
## recruits what its tokens buy, buys a couple of items, rests, wears what it has and is ready; it
## deploys every unit it may; after a loss it takes the first reward.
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
		if room.room_type not in [RoomType.SHOP, RoomType.RECRUIT, RoomType.REST]:continue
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
				c.content_action(&"rest", {"choice": &"player" if state.player_hp < 70 else &"resources"})
		c.return_map()
	# Everything bought goes on someone who has room for it.
	for item in c.content.inventory.available():
		for member in c.guild.living_members():
			if c.content_action(&"equip", {"item_id": item.item_id, "member_id": member.member_id}).ok:break
