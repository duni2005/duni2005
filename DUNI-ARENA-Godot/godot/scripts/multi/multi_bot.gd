class_name MultiBot
extends RefCounted
## The stage-1 opponent: plays player `index` at once whenever a phase starts. In the rooms it
## recruits what its tokens buy, buys a couple of items, takes an event choice, rests (revives the
## dead, else heals the hurt, else takes resources), wears what it
## has, raises its sortie when it has more units than it may deploy, spends the rest of its gold on
## its best units' levels and is ready; it deploys every unit it may with its ready strategy cards;
## at a turning point it plays most of its cards on fitting targets; after a loss it takes the
## first reward.
const GOLD_RESERVE: int = 300
var index: int = 1

func _init(i: int = 1) -> void:index = i

func act(game: MultiMatch) -> void:
	var c: TowerController = game.players[index]
	match game.phase:
		MultiMatch.Phase.ROOMS:
			if game.ready[index]:return
			_rooms(c)
			game.rooms_ready(index)
		MultiMatch.Phase.PREP:
			if not game.ready[index]:
				var state: RunState = c.guild.state
				var ready: Array = state.strategy_cards.filter(func(card):return StrategyCardExecutor.availability(card)).map(func(card):return card.card_id)
				state.card_loadout.assign(ready.slice(0, ArtifactCatalog.loadout_size(state)))
				game.submit(index, game.auto_formation(index))
		MultiMatch.Phase.RESULT:
			if not game.rewards[index].is_empty():game.pick_reward(index, game.rewards[index][0])
			if not game.ready[index]:game.next_ready(index)

## A turning point opened: each ready card (most of them) on a fitting target.
func play_cards(m: TurningPointManager) -> void:
	var own: Array = m.battle.units.filter(func(u):return u.alive and u.team == m.team)
	var foes: Array = m.battle.units.filter(func(u):return u.alive and m.is_foe(u))
	if own.is_empty():return
	var mid := Vector2.ZERO
	for u in own:mid += u.position
	mid /= own.size()
	var front: Vector2 = mid
	if not foes.is_empty():
		var c := Vector2.ZERO
		for u in foes:c += u.position
		front = mid.lerp(c / foes.size(), .35)
	for card in m.hand_cards():
		if StrategyCardExecutor.hand_state(m, card) != &"ready" or randf() > .75:continue
		var data: StrategyCardData = StrategyCardCatalog.get_card(card.kind)
		match data.usage:
			&"instant":m.play(card.card_id)
			&"position":
				var foe_mid: Vector2 = front
				if not foes.is_empty():
					foe_mid = Vector2.ZERO
					for u in foes:foe_mid += u.position
					foe_mid /= foes.size()
				m.play(card.card_id, "", front if card.kind == &"barrier" else foe_mid if card.kind in [&"meteor", &"gravity_orb"] else mid)
			_:
				var targets: Array = StrategyCardExecutor.targets(m, data)
				if targets.is_empty():continue
				# The most hurt first.
				targets.sort_custom(func(a, b):return a.current_hp / maxf(1, a.max_hp) < b.current_hp / maxf(1, b.max_hp))
				m.play(card.card_id, targets[0].actor_id())

func _rooms(c: TowerController) -> void:
	var state: RunState = c.guild.state
	for id in state.tower.map.floors[state.strategy_progress.current_depth].room_ids:
		var room: RoomState = state.tower.map.get_room(id)
		if room.room_type not in [RoomType.SHOP, RoomType.RECRUIT, RoomType.REST, RoomType.EVENT] or room.event_type in [&"prediction", &"arena"]:continue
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
	while true:
		var open: Array = best.filter(func(m):return not GrowthRules.at_cap(m))
		if open.is_empty():break
		open.sort_custom(func(a, b):return a.level < b.level)
		if state.gold - GrowthRules.pack_cost(open[0].level) < GOLD_RESERVE:break
		if not c.content_action(&"upgrade", {"member_id": open[0].member_id}).ok:break

## One event choice: the prize; the token shop revives the dead, then its tokens go on items.
func _event(c: TowerController, event: EventState) -> void:
	var state: RunState = c.guild.state
	match event.event_type:
		&"supply":
			c.content_action(&"event", {"choice": &"loot" if event.treasure_kind == &"item" else &"gold"})
		# 버려진 상점: the first offer; 버섯 동굴: it eats. Packs it gets are opened at once (the first choice).
		&"abandonedShop", &"mushroom":
			var result: Dictionary = c.content_action(&"event", {"choice": event.choices[0]})
			for id in result.get("outcome", {}).get("items", []):
				if c.content_action(&"open_pack", {"item_id": id}).ok:c.content_action(&"pack_take", {"item_id": id, "index": 0})
		# 점성술사의 방: 점을 보기 while it can, else the first card when it has the tokens, else it leaves.
		&"astrologer":
			if &"fortune" in event.choices and c.content_action(&"event", {"choice": &"fortune"}).ok:pass
			elif String(event.choices[0]).begins_with("card:") and c.content_action(&"event", {"choice": &"buy"}).ok:c.content_action(&"event", {"choice": event.choices[0]})
			else:c.content_action(&"event", {"choice": &"leave"})
		# 내면의 거울: 외면한다 (one card fewer), else 부정한다 while its HP allows, else a copy of its best unit.
		&"innerMirror":
			var best: Array=c.guild.all_members().filter(func(m):return not GuildManager.is_tower(m))
			best.sort_custom(func(a, b):return a.stars > b.stars or a.stars == b.stars and a.level > b.level)
			if &"avert" in event.choices:c.content_action(&"event", {"choice": &"avert"})
			elif &"deny" in event.choices and state.player_hp > c.content.mirror_hp_cost():c.content_action(&"event", {"choice": &"deny"})
			elif &"face" in event.choices and not best.is_empty() and c.content_action(&"event", {"choice": &"face", "member_id": best[0].member_id}).ok:pass
			elif &"leave" in event.choices:c.content_action(&"event", {"choice": &"leave"})
		# 붉은 계약서: 거래하기 when the gold allows, else it leaves.
		&"redContract":
			if state.gold - TowerContentService.CONTRACT_GOLD < GOLD_RESERVE or not c.content_action(&"event", {"choice": &"trade"}).ok:c.content_action(&"event", {"choice": &"leave"})
			else:
				for id in c.content.room().event.outcome.get("items", []):
					if c.content_action(&"open_pack", {"item_id": id}).ok:c.content_action(&"pack_take", {"item_id": id, "index": 0})
		# 성당: 기도한다 for its dead (best first), else 봉헌한다 when the gold allows, else the 성배, else it leaves.
		&"cathedral":
			var dead: Array=c.guild.all_members().filter(func(m):return not m.is_alive())
			dead.sort_custom(func(a, b):return a.stars > b.stars or a.stars == b.stars and a.level > b.level)
			var ids: Array=dead.slice(0, TowerContentService.CATHEDRAL_REVIVE_LIMIT).map(func(m):return m.member_id)
			if not ids.is_empty() and c.content_action(&"event", {"choice": &"pray", "members": ids}).ok:pass
			elif &"offer" in event.choices and state.gold - TowerContentService.CATHEDRAL_GOLD >= GOLD_RESERVE and c.content_action(&"event", {"choice": &"offer"}).ok:pass
			elif &"grail" in event.choices:c.content_action(&"event", {"choice": &"grail"})
			else:c.content_action(&"event", {"choice": &"leave"})
		# 마녀 오두막: 초록 약물 for its sturdiest unit.
		&"witchHut":
			var members: Array = c.guild.living_members().filter(func(m):return not GuildManager.is_tower(m))
			if members.is_empty():members = c.guild.all_members().filter(func(m):return not GuildManager.is_tower(m))
			members.sort_custom(func(a, b):return c.guild.member_max_hp(a) > c.guild.member_max_hp(b))
			if not members.is_empty():c.content_action(&"event", {"choice": &"green", "member_id": members[0].member_id})
		# 제단: its highest-level unit takes the power once (95%), then steps down.
		&"altar":
			var climbers: Array = c.guild.all_members().filter(func(m):return not GuildManager.is_tower(m))
			climbers.sort_custom(func(a, b):return a.level > b.level)
			if climbers.is_empty() or not c.content_action(&"altar", {"choice": &"climb", "member_id": climbers[0].member_id}).ok:
				c.content_action(&"event", {"choice": &"leave"})
			elif c.content_action(&"altar", {"choice": &"power"}).get("outcome", {}).get("success", false):
				c.content_action(&"event", {"choice": &"descend"})
		&"hotSpring":
			c.content_action(&"event", {"choice": &"lottery" if state.gold - TowerContentService.HOT_SPRING_COST >= GOLD_RESERVE else &"bathe"})
		_:
			if event.event_type == &"tokenShop":
				for member in c.guild.all_members():
					if not member.is_alive():c.content_action(&"token_shop", {"choice": &"revive", "member_id": member.member_id})
				while c.content_action(&"token_shop", {"choice": &"item"}).ok:pass
			c.content_action(&"event", {"choice": &"leave"})
