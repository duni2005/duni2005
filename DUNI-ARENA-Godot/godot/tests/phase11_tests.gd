class_name Phase11Tests
extends RefCounted
var checks: int=0
var failures: int=0
var tree: SceneTree
var location: String=""
func verify(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;push_error("PHASE11 FAIL: "+label)
func semantic_equal(a: Variant,b: Variant) -> bool:return JSON.parse_string(JSON.stringify(SaveValueCodec.new().encode(a)))==JSON.parse_string(JSON.stringify(SaveValueCodec.new().encode(b)))
func equal_run(a: RunState,b: RunState) -> bool:return semantic_equal(SaveDomainCodec.new().encode(a,"run"),SaveDomainCodec.new().encode(b,"run"))
func make_save() -> SaveManager:
	return SaveManager.new(location+"/slot_%d.json"%checks)
func round_trip() -> void:
	var c: TowerController=Phase11Fixture.make();var save:=make_save();var time: int=Time.get_ticks_usec();var doc: SaveLoadResult=save.snapshot(c)
	verify(doc.ok(),"snapshot complex run "+doc.detail)
	if not doc.ok():return
	var encode_usec: int=Time.get_ticks_usec()-time;time=Time.get_ticks_usec()
	var text: String=JSON.stringify(doc.document,"  ");var parsed: Variant=JSON.parse_string(text);var restored: SaveLoadResult=SaveSnapshotLoader.restore(parsed)
	verify(restored.ok(),"v1 JSON decode "+restored.detail)
	if not restored.ok():return
	var decode_usec: int=Time.get_ticks_usec()-time
	verify(equal_run(c.guild.state,restored.run),"complete semantic run equality")
	verify(restored.run!=c.guild.state and restored.run.guild_members.values()[0]!=c.guild.state.guild_members.values()[0],"independent objects")
	verify(parsed.schema_version==SaveMigrator.CURRENT_VERSION and restored.metadata.guild_count==c.guild.all_members().size(),"schema and metadata")
	verify(restored.run.tower.map.floors.size()==20 and restored.run.tower.map.rooms.size()==177,"whole actual map")
	for member in c.guild.all_members():
		var loaded: GuildMemberState=restored.controller.guild.get_member(member.member_id)
		verify(loaded!=null and loaded.current_hp==member.current_hp and loaded.level==member.level and loaded.stars==member.stars,"individual identity growth HP")
		verify(loaded.energy==member.energy and loaded.ultimate_gauge==member.ultimate_gauge and loaded.transcendence_gauge==member.transcendence_gauge and loaded.stance==member.stance,"individual gauges stance energy")
		verify(semantic_equal(loaded.character_specific_state,member.character_specific_state) and loaded.fang_kills==member.fang_kills,"character persistence")
	verify(not restored.controller.guild.all_members()[1].is_alive(),"dead member retained")
	var next: GuildMemberState=restored.controller.guild.create_member(0);verify(next.member_id!=c.guild.all_members()[0].member_id and restored.run.next_member_number==c.guild.state.next_member_number+1,"counter and same-type new identity")
	# Restore untouched copy for subsequent counter checks.
	restored=SaveSnapshotLoader.restore(parsed)
	for item in c.guild.state.inventory:
		var loaded: ItemInstance=restored.controller.content.inventory.get_item(item.item_id)
		verify(loaded!=null and loaded.kind==item.kind and loaded.equipped_to_member_id==item.equipped_to_member_id and loaded.consumed==item.consumed,"inventory ownership")
	for card in c.guild.state.strategy_cards:
		var loaded: StrategyCardInstance=restored.run.get_strategy_card(card.card_id)
		verify(loaded!=null and loaded.wins_left==card.wins_left and loaded.consumed==card.consumed,"individual card state")
	verify(restored.run.next_item_number==c.guild.state.next_item_number and restored.run.next_strategy_card_number==c.guild.state.next_strategy_card_number,"item/card counters")
	for room in c.guild.state.tower.map.rooms.values():
		var loaded: RoomState=restored.run.tower.map.get_room(room.room_id)
		verify(loaded!=room and loaded.enemy_state.size()==room.enemy_state.size() and loaded.room_type==room.room_type,"room identity and encounter")
		for enemy in room.enemy_state.values():
			var e: EnemyRoomState=loaded.enemy_state[enemy.enemy_id]
			verify(e.current_hp==enemy.current_hp and e.position==enemy.position and e.ultimate_gauge==enemy.ultimate_gauge and semantic_equal(e.persistent_state,enemy.persistent_state),"enemy persistent state")
	verify(restored.run.strategy_use_receipts==c.guild.state.strategy_use_receipts and restored.run.transaction_receipts==c.guild.state.transaction_receipts,"receipts retained")
	verify(restored.run.tower.reward_requests[0].fulfilled and restored.run.tower.map.floors[1].conquered,"conquest request retained")
	var count: int=restored.run.inventory.size();restored.controller.process_reward_requests();verify(restored.run.inventory.size()==count,"reward receipt no duplicate")
	for kind in ["map","content","combat"]:
		var source: RandomNumberGenerator=c.generator.rng if kind=="map" else c.content_rng if kind=="content" else c.combat_rng
		var target: RandomNumberGenerator=restored.controller.generator.rng if kind=="map" else restored.controller.content_rng if kind=="content" else restored.controller.combat_rng
		verify(source.state==target.state and source.randi()==target.randi(),"exact next RNG "+kind)
	verify(save.write_document(doc.document).ok(),"atomic initial file")
	verify(save.read_document().ok(),"actual file read")
	print("PHASE11 PERFORMANCE bytes=",text.to_utf8_buffer().size()," snapshot_us=",encode_usec," JSON_parse_validate_restore_us=",decode_usec)
func invalid_saves() -> void:
	var c: TowerController=Phase11Fixture.make();var save:=make_save();var original: Dictionary=save.snapshot(c).document
	var bad: Dictionary=original.duplicate(true);bad.schema_version=99
	verify(SaveValidator.validate(bad).code==SaveLoadResult.Code.UNSUPPORTED_VERSION,"unsupported schema")
	bad=original.duplicate(true);bad.run.guild_members.append(bad.run.guild_members[0].duplicate(true));verify(not SaveValidator.validate(bad).ok(),"duplicate member")
	for edit in [["unit_type_id",CharacterCatalog.NAMES.size()],["energy",6],["ultimate_gauge",101],["level",11],["stars",3],["current_hp",-1]]:
		bad=original.duplicate(true);bad.run.guild_members[0][edit[0]]=edit[1];verify(not SaveValidator.validate(bad).ok(),"invalid member "+edit[0])
	for edit in [["gold",-1],["player_hp",-1],["next_item_number",1]]:
		bad=original.duplicate(true);bad.run[edit[0]]=edit[1];verify(not SaveValidator.validate(bad).ok(),"invalid run "+edit[0])
	bad=original.duplicate(true);bad.run.guild_members[0].current_hp=INF;verify(not SaveValidator.validate(bad).ok(),"Infinity rejected")
	bad=original.duplicate(true);bad.run.guild_members[0].current_hp=NAN;verify(not SaveValidator.validate(bad).ok(),"NaN rejected")
	bad=original.duplicate(true);bad.run.inventory[0].equipped_to_member_id="missing";verify(not SaveValidator.validate(bad).ok(),"broken equipment")
	# An opened 꾸러미 keeps its choices in the save; other choices are refused.
	var packed: TowerController=Phase11Fixture.make();var pack: ItemInstance=packed.content.inventory.give(&"itemPack_rare");PackRules.store(pack,PackRules.roll(packed.content_rng,packed.guild.state,pack.kind))
	var pack_doc: Dictionary=make_save().snapshot(packed).document;var pack_index: int=packed.guild.state.inventory.find(pack)
	verify(SaveValidator.validate(pack_doc).ok() and SaveSnapshotLoader.restore(pack_doc).run.inventory[pack_index].variant==pack.variant,"opened pack saved with its choices")
	bad=pack_doc.duplicate(true);bad.run.inventory[pack_index].variant="woodSword";verify(not SaveValidator.validate(bad).ok(),"pack with a wrong-grade choice")
	bad=original.duplicate(true);bad.run.inventory.append(bad.run.inventory[0].duplicate(true));verify(not SaveValidator.validate(bad).ok(),"duplicate item")
	bad=original.duplicate(true);bad.run.strategy_cards.append(bad.run.strategy_cards[0].duplicate(true));verify(not SaveValidator.validate(bad).ok(),"duplicate card")
	bad=original.duplicate(true);bad.run.tower.unlocked_floor=15;verify(not SaveValidator.validate(bad).ok(),"impossible floor")
	bad=original.duplicate(true);bad.run.tower.map.rooms.append(bad.run.tower.map.rooms[0].duplicate(true));verify(not SaveValidator.validate(bad).ok(),"duplicate room")
	bad=original.duplicate(true);bad.run.tower.map.rooms[3].enemy_state[0].enemy_id="other/enemy_001";verify(not SaveValidator.validate(bad).ok(),"enemy ownership")
	bad=original.duplicate(true);bad.run.tower.map.rooms[3].enemy_state[0].position.x=INF;verify(not SaveValidator.validate(bad).ok(),"bad enemy position")
	bad=original.duplicate(true);bad.run.guild_members[0].character_specific_state.brain={"intent":1};verify(not SaveValidator.validate(bad).ok(),"AI transient rejected")
	bad=original.duplicate(true);bad.run.tower.map.rooms[3].enemy_state[1].persistent_state.ultCast.erase("duration");verify(not SaveValidator.validate(bad).ok(),"incomplete cast rejected before battle")
	bad=original.duplicate(true);bad.run.tower.map.rooms[3].enemy_state[2].persistent_state.puppetControl.erase("original_team");verify(not SaveValidator.validate(bad).ok(),"incomplete control rejected")
	bad=original.duplicate(true);bad.rng.map.state=123.0;verify(not SaveValidator.validate(bad).ok(),"RNG precision required")
	bad=original.duplicate(true);bad.run.tower.map.rooms[3].enemy_state[1].persistent_state.ultCast.target="battle:12";verify(not SaveValidator.validate(bad).ok(),"transient battle ID forbidden")
	bad=original.duplicate(true);bad.run.last_formation.entries[0].position.x=INF;verify(not SaveValidator.validate(bad).ok(),"invalid formation coordinates")
	bad=original.duplicate(true);bad.run.inventory[1].equipped_to_member_id="missing";verify(not SaveValidator.validate(bad).ok(),"invalid owner reference")
	var object:=Node.new();var values:=SaveValueCodec.new();values.encode({"unit":object});verify(not values.error.is_empty(),"Node cannot enter JSON");object.free()
	values=SaveValueCodec.new();values.encode({"callback":Callable(self,"round_trip")});verify(not values.error.is_empty(),"Callable cannot enter JSON")
	values=SaveValueCodec.new();values.encode({"resource":CharacterCatalog.all()[0]});verify(not values.error.is_empty(),"Resource cannot enter JSON")
	bad=original.duplicate(true);bad.run.tower.map.rooms[0].erase("recruit");verify(not SaveValidator.validate(bad).ok(),"missing critical field")
	verify(save.read_document().code==SaveLoadResult.Code.FILE_NOT_FOUND,"missing file")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(location));save.write_text(save.path,"{");verify(save.read_document(false).code==SaveLoadResult.Code.PARSE_ERROR,"malformed JSON")
	save.write_text(save.path,"");verify(save.read_document(false).code==SaveLoadResult.Code.PARSE_ERROR,"empty JSON")
	save.write_text(save.path,"[]");verify(save.read_document(false).code==SaveLoadResult.Code.VALIDATION_ERROR,"invalid root")
	verify(save.write_document(original).ok(),"initial normal save")
	var before: String=FileAccess.get_file_as_string(save.path)
	save.write_text(save.path+".tmp","{");verify(not save.commit_temp().ok() and FileAccess.get_file_as_string(save.path)==before,"invalid temp leaves previous bytes")
	var blocked:=SaveManager.new(save.path+"/inside/slot.json");verify(not blocked.write_document(original).ok() and FileAccess.get_file_as_string(save.path)==before,"write failure preserves slot")
	var updated: Dictionary=original.duplicate(true);updated.updated_at+=1;updated.metadata.timestamp+=1
	verify(save.write_document(updated).ok() and save.read_file(save.path+".backup").ok(),"normal backup created")
	save.write_text(save.path,"broken");var backup: SaveLoadResult=save.read_document();verify(backup.ok() and backup.from_backup,"validated backup fallback")
	save.write_text(save.path,JSON.stringify({"schema_version":99}));verify(save.read_document().code==SaveLoadResult.Code.UNSUPPORTED_VERSION,"future version no silent rollback")
func character_injection() -> void:
	var saved: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_v1.json"));var loaded: SaveLoadResult=SaveSnapshotLoader.restore(saved)
	verify(loaded.ok(),"compatibility fixture for runtime injection")
	if not loaded.ok():return
	var c: TowerController=loaded.controller
	c.content_action(&"event",{"choice":&"bathe"});c.return_map();c.select_room("0:3")
	# Fully upgraded sortie (8); the units inspected below (greatsword, shotgun, puppet owner) go first.
	c.guild.state.sortie_level=GrowthRules.SORTIE_COSTS.size()
	var living: Array=c.guild.living_members();living.sort_custom(func(x,y):return x.unit_type_id in [10,7,25] and not y.unit_type_id in [10,7,25])
	var plan:=DeploymentPlan.new(c.guild);var index: int=0
	for member in living.slice(0,GrowthRules.sortie_limit(c.guild.state)):
		verify(plan.place(member.member_id,Vector2(90+(index%3)*90,70+(index/3)*85))==DeploymentRules.Code.OK,"persistent actor placement")
		index+=1
	var b:=BattleManager.new();b.auto_start=false;tree.root.add_child(b);b.set_physics_process(false)
	verify(c.start_battle(plan,b),"complex loaded roster starts real battle")
	var sword: BattleUnit=b.units.filter(func(u):return u.data.type_id==10 and not u.source_member_id.is_empty())[0]
	verify(not sword.lost_sword.is_empty() and CharacterPersistence.vector(sword.lost_sword.point)==sword.position+Vector2(90,-35),"lostSword relative placement restored")
	var enemy: BattleUnit=b.units.filter(func(u):return not u.source_enemy_id.is_empty() and not u.ultimate.cast.is_empty())[0]
	verify(b.find_actor(enemy.ultimate.cast.target)!=null,"cast stable target reconnected")
	var controlled: BattleUnit=b.units.filter(func(u):return not u.puppet_control.is_empty())[0]
	verify(controlled.team==0 and controlled.original_team==1 and b.find_actor(controlled.puppet_control.owner)!=null,"puppet current team/original ownership")
	var shotgun: BattleUnit=b.units.filter(func(u):return u.data.type_id==7 and not u.source_member_id.is_empty())[0]
	verify(shotgun.state_value("ammo")==1 and shotgun.state_value("reloadRemaining")==2.7,"shotgun runtime persistence")
	var initial_flight: float=sword.lost_sword.flight;b.simulate(.01)
	verify(sword.lost_sword.flight<initial_flight and b.units.all(func(u):return u.position.is_finite()),"complex persistent states actually advance")
	b.free();c.release_runtime_connections()
## v1 saves: levels become the EXP that reaches them, sortie starts at 0 upgrades, and a promotion
## room turns into a supply room.
func migration() -> void:
	var v1: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_v1.json"))
	var untouched: String=JSON.stringify(v1)
	var prepared: SaveLoadResult=SaveMigrator.prepare(v1)
	verify(prepared.ok() and prepared.document.schema_version==SaveMigrator.CURRENT_VERSION and JSON.stringify(v1)==untouched,"v1 migrates on a copy")
	var loaded: SaveLoadResult=SaveSnapshotLoader.restore(v1)
	verify(loaded.ok() and loaded.document.schema_version==SaveMigrator.CURRENT_VERSION,"v1 fixture loads as v2")
	if not loaded.ok():return
	var levels: Dictionary={}
	for member in v1.run.guild_members:levels[member.member_id]=int(member.level)
	for member in loaded.run.guild_members.values():
		verify(member.total_exp==GrowthRules.exp_for_level(levels[member.member_id]) and member.level==levels[member.member_id],"level %d becomes its cumulative EXP"%levels[member.member_id])
	verify(loaded.controller.guild.get_member("member_000002").total_exp==1700 and loaded.run.sortie_level==0 and GrowthRules.sortie_limit(loaded.run)==3,"Lv.10 = 1700 EXP; old runs sortie three")
	var promo: Dictionary=v1.duplicate(true)
	for room in promo.run.tower.map.rooms:
		if room.room_id=="1:5":
			room.event_type="promotion";room.event={"choices":[],"event_type":"promotion","outcome":{},"prediction":null,"promotion_limit":2,"promotion_used":1,"resolved":false,"reward_receipt":"","selected_choice":"","treasure_kind":"","treasure_reward":""}
	loaded=SaveSnapshotLoader.restore(promo)
	var room: RoomState=loaded.run.tower.map.get_room("1:5") if loaded.ok() else null
	verify(room!=null and room.event_type==&"supply" and room.event.event_type==&"supply" and room.event.choices.size()==4 and ItemCatalog.get_item(room.event.treasure_reward)!=null,"a promotion room becomes a supply room")
	verify(loaded.ok() and SaveValidator.validate(SaveSnapshotBuilder.capture(loaded.controller,"save_migrated",1).document).ok(),"a migrated run saves again as v2")
	verify(loaded.run.tower.map.rooms.values().all(func(r):return r.event==null or r.event.purchases.is_empty()),"v1 events gain empty purchases")
	# Token shop purchases survive a save; a v2 document (no purchases) still loads; over-limit counts reject.
	var shop: TowerController=TowerController.new();shop.new_run(19,73);shop.guild.state.tokens=10
	var node: RoomState=shop.guild.state.tower.map.get_room("0:4");node.event_type=&"tokenShop";shop.select_room("0:4")
	verify(shop.content_action(&"token_shop",{"choice":&"heal"}).ok and shop.content_action(&"token_shop",{"choice":&"card"}).ok,"token shop purchases for save")
	var doc: Dictionary=SaveSnapshotBuilder.capture(shop,"save_shop",1).document
	var back: SaveLoadResult=SaveSnapshotLoader.restore(JSON.parse_string(JSON.stringify(doc)))
	verify(back.ok() and back.run.tower.map.get_room("0:4").event.purchases=={"heal":1,"card":1},"purchases round trip")
	var v2: Dictionary=JSON.parse_string(JSON.stringify(doc));v2.schema_version=2
	for r in v2.run.tower.map.rooms:
		if r.event!=null:r.event.erase("purchases")
	verify(SaveSnapshotLoader.restore(v2).ok(),"v2 save loads as v3")
	var over: Dictionary=JSON.parse_string(JSON.stringify(doc))
	for r in over.run.tower.map.rooms:
		if r.room_id=="0:4":r.event.purchases={"restore":3}
	verify(not SaveSnapshotLoader.restore(over).ok(),"over-limit purchases reject")
	# Item enhancement survives a save; v3 documents (no enhance) load; bad levels reject.
	var forge: TowerController=TowerController.new();forge.new_run(19,73)
	var gear: ItemInstance=forge.content.inventory.give(&"woodSword+hawkFeather");gear.enhance=3;forge.content.inventory.give(&"staff")
	var saved: Dictionary=JSON.parse_string(JSON.stringify(SaveSnapshotBuilder.capture(forge,"save_forge",1).document))
	var reloaded: SaveLoadResult=SaveSnapshotLoader.restore(saved.duplicate(true))
	verify(reloaded.ok() and reloaded.controller.content.inventory.get_item(gear.item_id).enhance==3,"enhance round trip")
	var v3: Dictionary=saved.duplicate(true);v3.schema_version=3
	for item in v3.run.inventory:item.erase("enhance")
	reloaded=SaveSnapshotLoader.restore(v3);verify(reloaded.ok() and reloaded.run.inventory.all(func(i):return i.enhance==0),"v3 save loads as v4, items +0")
	forge.guild.state.mango_faith=3;saved=JSON.parse_string(JSON.stringify(SaveSnapshotBuilder.capture(forge,"save_forge",1).document))
	verify(SaveSnapshotLoader.restore(saved.duplicate(true)).run.mango_faith==3,"mango faith round trip")
	var v4: Dictionary=saved.duplicate(true);v4.schema_version=4;v4.run.erase("mango_faith")
	reloaded=SaveSnapshotLoader.restore(v4);verify(reloaded.ok() and reloaded.run.mango_faith==0,"v4 save loads as v5 without faith")
	var negative: Dictionary=saved.duplicate(true);negative.run.mango_faith=-1;verify(not SaveSnapshotLoader.restore(negative).ok(),"negative faith rejects")
	forge.guild.state.roster_level=2;forge.guild.state.odds_level=3;forge.guild.state.odds_progress=500;saved=JSON.parse_string(JSON.stringify(SaveSnapshotBuilder.capture(forge,"save_forge",1).document))
	reloaded=SaveSnapshotLoader.restore(saved.duplicate(true));verify(reloaded.ok() and reloaded.run.roster_level==2 and reloaded.run.odds_level==3 and reloaded.run.odds_progress==500,"guild expansion round trip")
	var v5: Dictionary=saved.duplicate(true);v5.schema_version=5;v5.run.erase("roster_level");v5.run.erase("odds_level")
	reloaded=SaveSnapshotLoader.restore(v5);verify(reloaded.ok() and reloaded.run.roster_level==0 and reloaded.run.odds_level==0,"v5 save loads as v6 without expansion")
	var too_far: Dictionary=saved.duplicate(true);too_far.run.odds_level=GrowthRules.ODDS_COSTS.size()+1;verify(not SaveSnapshotLoader.restore(too_far).ok(),"odds level beyond the table rejects")
	var gamble: TowerController=TowerController.new();gamble.new_run(19,73);gamble.guild.state.gold=1000
	gamble.guild.state.tower.map.get_room("0:4").event_type=&"gambler";gamble.select_room("0:4")
	verify(gamble.content_action(&"gamble",{"choice":&"roulette"}).ok and gamble.content_action(&"gamble",{"choice":&"dice"}).ok,"gambler games for save")
	var played: SaveLoadResult=SaveSnapshotLoader.restore(JSON.parse_string(JSON.stringify(SaveSnapshotBuilder.capture(gamble,"save_gamble",1).document)))
	var kept: EventState=played.run.tower.map.get_room("0:4").event if played.ok() else null
	verify(kept!=null and semantic_equal(kept.outcome,gamble.current_room().event.outcome) and kept.purchases=={"roulette":1,"dice":1},"gambler results and plays survive a save")
	# 0.99.34: 일반 items enhance too; only above +5 is out of range.
	for bad in [[gear.item_id,6]]:
		var broken: Dictionary=saved.duplicate(true)
		for item in broken.run.inventory:
			if int(item.item_id)==bad[0]:item.enhance=bad[1]
		verify(not SaveSnapshotLoader.restore(broken).ok(),"enhance above +5 rejects")
func run(host: SceneTree) -> void:
	tree=host;location="user://phase11-tests/"+Crypto.new().generate_random_bytes(8).hex_encode();round_trip();invalid_saves();migration()
	var fixture: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_v1.json"));verify(fixture is Dictionary and SaveSnapshotLoader.restore(fixture).ok(),"fixed v1 compatibility fixture")
	character_injection()
	var runtime:=Phase11RuntimeTests.new();await runtime.run(tree,location+"/runtime");checks+=runtime.checks;failures+=runtime.failures
	print("PHASE 11 RESULT: ",checks," checks; ",failures," failures")
