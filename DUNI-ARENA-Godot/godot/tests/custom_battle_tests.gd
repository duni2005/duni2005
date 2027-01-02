class_name CustomBattleTests
extends RefCounted
## Custom battle (web custom mode): roster rules and real multi-team / free-for-all battles.
var checks: int=0
var failures: int=0
func verify(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;push_error("CUSTOM: "+label)
func run(tree: SceneTree) -> void:
	var setup:=CustomBattleSetup.new()
	verify(setup.validate()!="","empty roster cannot start")
	verify(setup.add(0,0,Vector2(100,100))=="","place warrior for blue")
	verify(setup.add(0,0,Vector2(130,100))!="","58 spacing enforced")
	verify(setup.add(1,0,Vector2(400,400))=="","second blue unit")
	verify(setup.validate()!="","one faction cannot start")
	verify(setup.add(5,1,Vector2(5,900))=="" and setup.entries[-1].position==Vector2(40,760),"placement clamps to 40..760 over the whole map")
	verify(setup.validate()=="","two factions can start")
	verify(setup.move(int(setup.entries[0].id),Vector2(700,700))=="" and setup.entries[0].position==Vector2(700,700),"free move")
	verify(setup.move(int(setup.entries[0].id),setup.entries[1].position)!="","move respects spacing")
	verify(setup.team_spending(0)==int(CharacterCatalog.all()[0].base_gold_cost+CharacterCatalog.all()[1].base_gold_cost),"team cost sums base cost")
	var id: int=int(setup.entries[0].id)
	verify(setup.equip(id,&"woodSword")=="" and setup.equip(id,&"dragonHeart")=="" and setup.get_entry(id).items==[&"woodSword",&"dragonHeart"],"items stay separate (no combining)")
	verify(setup.equip(id,&"verdantStone")=="" and setup.get_entry(id).items.size()==3,"no item slot cap");setup.unequip(id,2)
	verify(setup.equip(id,&"reengrave")!="","consumables are not equippable")
	verify(is_equal_approx(setup.stats_for(setup.get_entry(id)).physical_power,1.12) and setup.stats_for(setup.get_entry(id)).dragon_heart_count==1,"items change stats")
	verify(setup.unequip(id,0) and setup.get_entry(id).items.size()==1,"items removable")
	setup.set_stance(id,CombatStance.RUSH);verify(setup.get_entry(id).stance==CombatStance.RUSH,"per-unit stance")
	verify(setup.remove(id) and setup.entries.size()==2,"eraser removes one")
	setup.clear();verify(setup.entries.is_empty(),"clear all")
	for i in range(30):setup.add(i%26,CustomBattleSetup.TEAM_ORDER[i%5])
	verify(setup.entries.size()==30,"no participant cap (auto placement)")
	var lv: Dictionary=setup.entries[0];var base: float=setup.stats_for(lv).max_hp;setup.set_level(int(lv.id),10)
	verify(CustomBattleSetup.level_of(lv)==10 and setup.stats_for(lv).max_hp>base*2.1,"custom: unit level with guild growth")
	setup.set_level(int(lv.id),999);verify(CustomBattleSetup.level_of(lv)==CustomBattleSetup.MAX_LEVEL,"custom: level capped")
	# Four teams plus free-for-all solo units fight to a single winner.
	setup.clear()
	var spots: Array=[Vector2(150,150),Vector2(650,150),Vector2(150,650),Vector2(650,650),Vector2(400,400),Vector2(400,120)]
	for i in range(4):setup.add(0,i,spots[i])
	setup.add(1,CustomBattleSetup.SOLO,spots[4]);setup.add(1,CustomBattleSetup.SOLO,spots[5])
	verify(setup.faction_count()==6,"two solo units are separate factions")
	var b:=BattleManager.new();b.auto_start=false;b.custom_mode=true;tree.root.add_child(b)
	verify(b.start_battle(setup.placements(),77),"custom placements start")
	b.set_physics_process(false)
	verify(b.units[0].team_color()==CustomBattleSetup.TEAM_COLORS[0] and b.units[3].team_color()==CustomBattleSetup.TEAM_COLORS[3],"four team colours")
	verify(b.units[4].team_color()==CustomBattleSetup.TYPE_COLORS[1],"solo unit uses its character colour")
	b.units[2].transcendence_gauge=100
	verify(b.transcendence.ready(b.units[2]),"any team may use transcendence in custom mode")
	var guard: int=0
	while not b.finished and guard<60*240:b.simulate(1.0/60);guard+=1
	verify(b.finished,"multi-faction battle reaches an end")
	var alive: Dictionary={}
	for u in b.units:
		if u.alive:alive[u.original_team]=true
	verify(alive.size()<=1,"at most one faction survives")
	b.queue_free()
	await new_characters(tree)
	element_effects(tree)
	attack_speed_pace(tree)
	hero_moves(tree)
	await custom_result_flow(tree)
	await status_sheet(tree)
	griffin_and_crossbow(tree)
	stun_rush_and_travel(tree)
	balance_layer(tree)
	parrot_and_whisperer(tree)
	plague_and_golem(tree)
	flame_blade_and_tags(tree)
	snowman_and_santa(tree)
	battle_stats(tree)
	prediction_variety(tree)
	balance_0845(tree)
	top_and_bounty(tree)
	fixes_0860(tree)
	puppet_0861(tree)
	researcher(tree)
	ai_fluid(tree)
	fixes_0910(tree)
	fumble(tree)
	shotgun_master(tree)
	view_zoom(tree)
	royal_warrior(tree)
	await royal_retreat(tree)
	rps_luck(tree)
	await card_drag_deploy(tree)
	await item_drag_equip(tree)
	banner_skip()
	synergy(tree)
	synergy_more(tree)
	wild_beast(tree)
	christmas_gifts(tree)
	light_trials(tree)
	city_jet_magic(tree)
	custom_synergies(tree)
	king_storm_bombs(tree)
	forbidden_gear(tree)
	luck_focus_endure(tree)
	chapter_four()
	card_rarity(tree)
	krampus(tree)
	ski_master(tree)
	round_0998b()
	giant_slayer(tree)
	hollywood(tree)
	red_hunter(tree)
	monk(tree)
	units_0988(tree)
	summons_0989(tree)
	breacher(tree)
	axion_calibur(tree)
	doom_lord(tree)
	commander_synergy(tree);tag_rares(tree);tag_ancients(tree);gap_items_1(tree);gap_items_2(tree);growth_items_1(tree);growth_items_2(tree);artillery(tree);enemy_reload_hp();watch_towers(tree);parry_rules(tree);echo_synergy(tree);flare_synergy(tree);ruler_synergy(tree);unit_icon_rims();tutorial_affordable();await tutorial_rooms(tree);recruit_rolls_on_entry();await guild_plan(tree);await item_fit(tree);await loadout_drag_cleared(tree);await growth_level_show(tree);await plan_scroll_taps(tree);jet_settles(tree);await codex_grow_cut(tree);await codex_common_status(tree);await magic_shop_window(tree);await artifacts(tree);multi_recruit_lock();multi_resend();multi_after_battle();custom_turning(tree);giant_slime(tree);black_hunter(tree)
	wraith(tree)
	dark_knight(tree)
	fire_spirit(tree)
	primal_whale(tree)
	cursed_one(tree)
	flat_stats(tree)
	description_rules()
	stargazer(tree)
	lightning_rod(tree)
	storm_knight(tree)
	prison_hunter(tree)
	hound_lord(tree)
	sorcerer(tree)
	endgame_phase(tree)
	void_nova(tree)
	multi_match(tree)
	multi_turning(tree)
	multi_players(tree)
	multi_bots(tree)
	multi_jet(tree)
	might(tree)
	ruin_synergy(tree)
	singularity_synergy(tree)
	clear_reward_choices()
	items_0940(tree)
	items_0960(tree)
	items_0970(tree)
	cards_0980(tree)
	cards_0116(tree)
	cards_0990(tree)
	attack_flow_0994(tree)
	balance_0995()
	enemy_items_0997()
	balance_0998()
	slime_unit(tree)
	items(tree)
	multikill(tree)
	stairs()
	await unit_sheet(tree)
	stat_damage(tree)
	stances(tree)
	tactical_mind(tree)
	await map_wallet_return(tree)
	await map_resize_build(tree)
	ai_health(tree)
	print("CUSTOM BATTLE RESULT: ",checks," checks; ",failures," failures")
func duel(tree: SceneTree,rows: Array,seed: int=5) -> BattleManager:
	var setup:=CustomBattleSetup.new()
	for row in rows:setup.add(row[0],row[1],row[2])
	var b:=BattleManager.new();b.auto_start=false;b.custom_mode=true;tree.root.add_child(b)
	# Synergies are applied by the tests that check them (SynergyCatalog.apply), never twice.
	SynergyCatalog.enabled=false
	b.start_battle(setup.placements(),seed);b.set_physics_process(false)
	SynergyCatalog.enabled=true
	# Parrying is automatic: hits land as written unless a test readies the parry itself.
	for u in b.units:u.parry_cooldown=999
	return b
func step(b: BattleManager,seconds: float) -> void:
	for i in range(roundi(seconds*60)):
		if b.finished:return
		b.simulate(1.0/60)
func new_characters(tree: SceneTree) -> void:
	verify(CharacterCatalog.all().size()==105 and CharacterCatalog.playable().size()==89,"105 characters in the catalog (one test unit, seven boss units, eight summons)")
	# 말뚝: opening stake tethers the nearest enemy to a small circle.
	var b:=duel(tree,[[26,0,Vector2(150,400)],[1,1,Vector2(450,400)],[1,1,Vector2(700,700)]])
	step(b,.2)
	var near: BattleUnit=b.units[1]
	verify(near.state_value("tetherTime")>0 and near.current_hp<near.max_hp,"stake opens with damage and a tether on the nearest enemy")
	verify(b.units[2].state_value("tetherTime")<=0,"only the nearest enemy is staked")
	var stake: Vector2=CharacterPersistence.vector(near.character_specific_state.tetherPoint)
	step(b,3)
	verify(near.position.distance_to(stake)<=BindingController.TETHER_RADIUS+1,"tethered unit stays near the stake")
	b.queue_free()
	# 굴절 거울 너머: swaps with the farthest enemy at the start (it is stunned), then hides.
	b=duel(tree,[[28,0,Vector2(100,100)],[0,1,Vector2(300,100)],[0,1,Vector2(700,700)]])
	step(b,.05)
	var rf: BattleUnit=b.units[0];var far: BattleUnit=b.units[2]
	verify(rf.position.distance_to(Vector2(700,700))<20 and far.position.distance_to(Vector2(100,100))<20,"refraction swaps with the farthest enemy")
	verify(far.stun_remaining>1.8 and b.units[1].stun_remaining<=0 and rf.hidden_from_enemies and rf.state_value("shadowTime")>2.8,"거울 너머: the swapped enemy is stunned 2 s, 굴절 hides 3 s")
	step(b,3.1)
	verify(not rf.hidden_from_enemies,"…and shows again after 3 s")
	# 프리즘 섬광: + 고정 피해 of 5% of the target's max HP, through any defense.
	var near_w: BattleUnit=b.units[1];near_w.current_hp=near_w.max_hp;near_w.additional_defense=500
	rf.ability.dealt_damage(rf,near_w,1,{"dmg":&"basic"})
	verify(is_equal_approx(near_w.max_hp-near_w.current_hp,ceilf(near_w.max_hp*.05)),"프리즘 섬광: 고정 피해 5% of max HP, defense ignored (%d)"%[near_w.max_hp-near_w.current_hp])
	# 전이: warps beside the farthest enemy, stuns it 2 s and hides 3 s.
	rf.position=Vector2(100,100);far.position=Vector2(700,700);far.stun_remaining=0;rf.set_state("shadowTime",0)
	verify(rf.data.ultimate_windup>=0 and rf.ability.ultimate_target(rf)==far,"전이 aims at the farthest enemy")
	rf.ability.release_ultimate(rf,{"target":far.actor_id()},0)
	verify(rf.position.distance_to(far.position)<70 and far.stun_remaining>1.9 and rf.hidden_from_enemies and rf.state_value("shadowTime")>2.9,"전이: beside the farthest enemy, which is stunned; 굴절 hides")
	b.queue_free()
	# 배달부: a parcel arrives, is carried to a fighter, and buffs it.
	b=duel(tree,[[29,0,Vector2(400,700)],[4,0,Vector2(400,760)],[4,1,Vector2(400,80)]])
	var courier: BattleUnit=b.units[0]
	courier.set_state("parcelRespawn",0)
	step(b,.1)
	verify(courier.character_specific_state.get("parcel",{}).get("held",false),"the first parcel starts in the courier's hands")
	var delivered: bool=false
	for i in range(60*20):
		step(b,1.0/60)
		if b.units[1].state_value("deliveryFx")>0:delivered=true;break
	verify(delivered,"courier picks up the parcel and delivers a buff to its fighter")
	verify(courier.character_specific_state.get("parcel",{}).is_empty() and courier.state_value("parcelRespawn")>2,"next parcel arrives a few seconds later")
	var fast: float=courier.ability.movement_rate(courier);courier.combat_stats.attack_speed+=.5
	verify(courier.ability.movement_rate(courier)>fast,"courier: attack speed speeds up its walk")
	b.units[1].receive_damage(9999,b.units[2]);step(b,.1)
	verify(not courier.alive,"courier dies when no fighting ally remains")
	b.queue_free()
	# 자석: ultimate links the two farthest enemies, pulls them together and holds them.
	b=duel(tree,[[30,0,Vector2(100,400)],[4,1,Vector2(500,150)],[4,1,Vector2(500,650)],[4,1,Vector2(300,400)]])
	var magnet: BattleUnit=b.units[0];magnet.ultimate_gauge=100
	for i in range(60*4):
		step(b,1.0/60)
		if b.units[1].state_value("magnetTime")>0:break
	verify(b.units[1].state_value("magnetTime")>0 and b.units[2].state_value("magnetTime")>0,"magnet links two enemies")
	step(b,1)
	verify(b.units[3].state_value("magnetTime")<=0,"the nearer enemy is not linked")
	verify(b.units[1].position.distance_to(b.units[2].position)<BindingController.MAGNET_GAP+12,"linked enemies are pulled together")
	var partner_hp: float=b.units[2].current_hp
	# A hit without the lightning tag, so no chain jump adds to the partner's damage.
	var hit: DamageOutcome=b.damage_resolver.resolve(magnet,b.units[1],100,{"dmg":&"transcend","critical":false,"impulse":0})
	verify(hit.hp_damage>0 and is_equal_approx(partner_hp-b.units[2].current_hp,CombatRules.js_round(CombatRules.js_round(hit.hp_damage*.1)*CombatRules.mitigation(b.units[2],&"magic"))),"linked partner takes 10% of the damage, after its own defense")
	b.queue_free()
	# The pair is the two enemies farthest apart from each other, not the two farthest from the magnet.
	b=duel(tree,[[30,0,Vector2(100,400)],[4,1,Vector2(700,400)],[4,1,Vector2(650,450)],[4,1,Vector2(150,700)]])
	b.units[0].ultimate_gauge=100
	for i in range(60*4):
		step(b,1.0/60)
		if b.units[1].state_value("magnetTime")>0 or b.units[2].state_value("magnetTime")>0:break
	verify(b.units[1].state_value("magnetTime")>0 and b.units[3].state_value("magnetTime")>0 and b.units[2].state_value("magnetTime")<=0,"magnet links the two enemies farthest apart")
	b.queue_free()
	# 기관사: the train hits enemies on the line hard and shoves allies lightly.
	b=duel(tree,[[27,0,Vector2(100,400)],[4,0,Vector2(250,400)],[1,1,Vector2(500,400)],[1,1,Vector2(650,400)]])
	var conductor: BattleUnit=b.units[0];conductor.ultimate_gauge=100
	# The enemies stand still on the line, so the check is about the train, not where they wander.
	for foe in [b.units[2],b.units[3]]:foe.move_speed=0
	verify(not conductor.ability.can_attack(conductor,b.units[2]),"conductor has no basic attack")
	var enemy_hp: float=b.units[2].current_hp+b.units[3].current_hp;var ally_hp: float=b.units[1].current_hp
	var ran: bool=false
	for i in range(60*5):
		step(b,1.0/60)
		if conductor.state_value("trainFx")>0 and not ran:
			ran=true;var track: Dictionary=conductor.ultimate.cast.track
			verify(absf(float(track.angle))<.3 and float(track.from)<-80,"train enters behind the conductor and heads toward the enemies")
		if ran and conductor.state_value("trainFx")<=0:break
	verify(ran,"conductor runs the train")
	verify(enemy_hp-b.units[2].current_hp-b.units[3].current_hp>=60,"train deals heavy damage to enemies on the track")
	verify(ally_hp-b.units[1].current_hp<20,"allies take only a little train damage")
	b.queue_free()
	verify(CharacterCatalog.all()[29].move_speed<CharacterCatalog.all()[0].move_speed+10,"courier is no faster than a fighter")
	# 말뚝 궁극기 lands with a shockwave cue.
	b=duel(tree,[[26,0,Vector2(200,400)],[1,1,Vector2(500,400)]])
	b.units[0].ultimate_gauge=100;step(b,3)
	verify(b.combat_event_counts.get(&"ult_impact",0)>=1,"stake ultimate emits a landing shockwave")
	b.queue_free()
	# 빙결술사: three crystals per attack, frost stacks, freeze at 10, drifting storm.
	b=duel(tree,[[31,0,Vector2(200,400)],[4,1,Vector2(480,400)]])
	var frost: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1]
	var before: int=b.projectiles.size();frost.ability.release_basic(frost)
	verify(b.projectiles.size()-before==3 and b.projectiles.slice(before).all(func(p):return p.kind=="iceShard"),"frost fires three ice crystals")
	frost.ability.dealt_damage(frost,foe,5,{"melee":false})
	verify(foe.state_value("frostStacks")==1,"a crystal hit adds one frost stack")
	for i in range(9):frost.ability.dealt_damage(frost,foe,5,{"melee":false})
	verify(foe.state_value("frozenTime")>0 and foe.stun_remaining>=3.9 and foe.state_value("frostStacks")==0,"ten frost stacks freeze the enemy for 4 seconds")
	step(b,4.2)
	verify(foe.state_value("frozenTime")<=0,"the freeze thaws")
	b.queue_free()
	b=duel(tree,[[31,0,Vector2(150,400)],[6,1,Vector2(330,400)],[8,1,Vector2(400,460)]])
	frost=b.units[0];frost.ultimate_gauge=100
	# Pin the targets so this checks the storm itself, not how well the AI dodges it.
	for e in b.units.slice(1):StatusController.stun(e,6)
	for i in range(60*3):
		step(b,1.0/60)
		if frost.character_specific_state.has("storm"):break
	verify(frost.character_specific_state.has("storm"),"frost ultimate summons an ice storm")
	var storm_start: Vector2=CharacterPersistence.vector(frost.character_specific_state.storm)
	step(b,1.5)
	var drifted: bool=frost.character_specific_state.has("storm") and CharacterPersistence.vector(frost.character_specific_state.storm).distance_to(storm_start)>50
	verify(drifted,"the storm drifts forward slowly")
	verify(b.units.slice(1).any(func(e):return e.state_value("frostStacks")>0 or e.state_value("frozenTime")>0),"enemies in the storm gain frost")
	b.queue_free()
	# 화염방사기: piercing flame puffs burn oil, oil refills while idle, the ultimate lights an oil
	# patch and refills the tank.
	b=duel(tree,[[32,0,Vector2(200,400)],[4,1,Vector2(330,400)],[6,1,Vector2(400,400)]])
	var flamer: BattleUnit=b.units[0]
	verify(flamer.state_value("oil")==30 and flamer.ability.can_attack(flamer,b.units[1]),"starts with a full tank")
	before=b.projectiles.size();flamer.combat.aim_angle=0;flamer.ability.release_basic(flamer)
	var puff: BattleProjectile=b.projectiles.back()
	verify(b.projectiles.size()-before==1 and puff.kind=="flame" and puff.piercing and flamer.state_value("oil")==29,"a flame puff pierces and burns one oil")
	flamer.set_state("oil",5);verify(not flamer.ability.can_attack(flamer,b.units[1]),"too little oil to start a spray")
	for e in b.units.slice(1):StatusController.stun(e,10)
	flamer.combat.cooldown=999;flamer.set_state("oil",10);step(b,1)
	verify(flamer.state_value("oil")>12,"oil refills while not spraying")
	# Rush stance attacks at once instead of the standoff AI's spacing and hesitation.
	flamer.combat.cooldown=0;flamer.set_state("oil",30);flamer.stance=CombatStance.RUSH;flamer.brain.stance_changed(flamer)
	var hp: Array=b.units.slice(1).map(func(e):return e.current_hp)
	for i in range(60*3):step(b,1.0/60)
	verify(b.units[1].current_hp<hp[0] and b.units[2].current_hp<hp[1],"the spray burns both enemies in a line")
	b.queue_free()
	# 공격속도 never speeds the spray; it raises the basic damage instead.
	var fl0: BattleUnit=duel(tree,[[32,0,Vector2(200,400)],[4,1,Vector2(380,400)]]).units[0]
	var as0: float=EquipmentCombatEffects.attack_speed(fl0)
	fl0.combat_stats.attack_speed*=1.5;var as1: float=EquipmentCombatEffects.attack_speed(fl0)
	verify(as1>as0*1.4 and is_equal_approx(fl0.ability.attack_rate(fl0)*as1,1.0),"화염방사기: the spray keeps its pace at any attack speed")
	fl0.set_state("oil",30);fl0.ability.release_basic(fl0)
	verify(is_equal_approx(fl0.battle.projectiles.back().damage,UnitStatTable.raw(fl0,&"basic")*as1),"…and its basic damage grows with attack speed")
	fl0.battle.free()
	b=duel(tree,[[32,0,Vector2(200,400)],[4,1,Vector2(380,400)]])
	flamer=b.units[0];flamer.set_state("oil",2);flamer.ultimate_gauge=100;StatusController.stun(b.units[1],8)
	for i in range(60*3):
		step(b,1.0/60)
		if b.zones.entries.any(func(z):return z.kind=="oilFire"):break
	var fire: Array=b.zones.entries.filter(func(z):return z.kind=="oilFire")
	verify(fire.size()==1 and fire[0].puddles.size()==7 and flamer.state_value("oil")>=29,"ultimate throws seven oil bottles and refills the tank")
	verify(fire[0].puddles.all(func(p):return float(p.ignite)>=float(p.land)),"each puddle catches fire only after its bottle lands")
	# Stun the thrower: the sequence plays on by itself, and its spray cannot muddy the check.
	StatusController.stun(flamer,8)
	hp=[b.units[1].current_hp];step(b,.9)
	verify(b.units[1].current_hp==hp[0],"nothing burns before the oil is lit")
	step(b,1.6)
	verify(b.units[1].current_hp<hp[0],"the lit oil burns an enemy standing in it")
	var probe: Dictionary={"total":7.0,"life":5.0,"puddles":[{"x":100,"y":100,"r":50,"land":.5,"ignite":1.5},{"x":300,"y":100,"r":50,"land":.6,"ignite":3.0}]}
	verify(BattleZones.burning(probe,Vector2(110,100)) and not BattleZones.burning(probe,Vector2(300,100)) and not BattleZones.burning(probe,Vector2(200,100)),"only lit oil burns; the gap between puddles does not")
	b.queue_free()
	# Tower: new types are recruitable members and fight in ordinary (non-custom) battles.
	var guild:=GuildManager.new(RunState.new())
	verify(range(26,32).all(func(t):return guild.create_member(t)!=null),"new types can join the guild")
	var setup:=CustomBattleSetup.new()
	for row in [[26,0,Vector2(200,300)],[29,0,Vector2(200,420)],[27,0,Vector2(200,540)],[28,1,Vector2(600,300)],[30,1,Vector2(600,420)],[0,1,Vector2(600,540)]]:setup.add(row[0],row[1],row[2])
	b=BattleManager.new();b.auto_start=false;tree.root.add_child(b)
	verify(b.start_battle(setup.placements(),9),"tower-mode battle starts with new types");b.set_physics_process(false)
	step(b,90)
	verify(b.finished,"tower-mode battle with new types finishes")
	b.queue_free()
	# Each new character survives a full battle without errors.
	for type in range(26,32):
		b=duel(tree,[[type,0,Vector2(200,400)],[4,0,Vector2(200,500)],[0,1,Vector2(600,400)],[1,1,Vector2(600,500)]],type)
		step(b,60)
		verify(b.units.size()==4,"type %d battle runs" % type)
		b.queue_free()
func map_wallet_return(tree: SceneTree) -> void:
	# Gold changed inside a room must not replay on the map as a drop followed by a count-up.
	var ui:=TowerScreen.new();tree.root.add_child(ui);ui.controller.new_run(19,73);ui.show_map()
	for i in range(5):await tree.process_frame
	ui.body.get_parent().hide();ui.map_scroll.hide();ui.controller.guild.state.gold+=150
	for i in range(5):await tree.process_frame
	ui.show_map()
	var low: float=INF
	for i in range(60):
		await tree.process_frame;low=minf(low,ui.wallet.shown_gold)
	verify(low==ui.controller.guild.state.gold,"map wallet shows the current gold on return")
	ui.queue_free()
func ai_health(tree: SceneTree) -> void:
	# Target hold: two enemies at nearly the same range must not make the unit flick between them.
	var b:=duel(tree,[[0,0,Vector2(400,400)],[0,1,Vector2(560,330)],[0,1,Vector2(560,470)]],3)
	var u: BattleUnit=b.units[0];var flips: int=0;var last=null
	for i in range(60*3):
		b.simulate(1.0/60)
		if u.target!=null and last!=null and u.target!=last:flips+=1
		last=u.target
	verify(flips<=2,"target held between near-equal enemies (%d switches in 3s)"%flips)
	b.queue_free()
	# Idle and churn budget over a few mixed 6v6 battles.
	var rng:=RandomNumberGenerator.new();rng.seed=11
	var idle_time: float=0;var unit_time: float=0;var switches: int=0
	for n in range(3):
		var rows: Array=[]
		for i in range(6):rows.append([rng.randi_range(0,31),0,Vector2(rng.randf_range(60,300),80+i*120)])
		for i in range(6):rows.append([rng.randi_range(0,31),1,Vector2(rng.randf_range(500,740),80+i*120)])
		b=duel(tree,rows,500+n);var still: Dictionary={};var pos: Dictionary={};var tgt: Dictionary={};var shots: Dictionary={}
		for f in range(60*30):
			if b.finished:break
			b.simulate(1.0/60)
			if b.clock.is_turning_paused():continue
			for v in b.units:
				if not v.alive or v.stun_remaining>0 or v.unavailable() or v.target==null or v.data.type_id==29:continue
				unit_time+=1.0/60
				var id: String=v.target.actor_id()
				if tgt.has(v.battle_id) and tgt[v.battle_id]!=id:switches+=1
				tgt[v.battle_id]=id
				var moved: float=v.position.distance_to(pos.get(v.battle_id,v.position));pos[v.battle_id]=v.position
				var acting: bool=v.combat_state!=CombatController.State.IDLE or not v.ultimate.cast.is_empty() or v.combat.attacks_released!=int(shots.get(v.battle_id,v.combat.attacks_released))
				shots[v.battle_id]=v.combat.attacks_released
				still[v.battle_id]=float(still.get(v.battle_id,0))+1.0/60 if moved<.25 and not acting else 0.0
				if float(still[v.battle_id])>1.2:idle_time+=1.0/60
		b.queue_free()
	verify(idle_time/unit_time<.06,"units rarely stand idle (%.1f%%)"%(idle_time/unit_time*100))
	verify(switches/(unit_time/60)<25,"target churn bounded (%.1f per unit-minute)"%(switches/(unit_time/60)))
func items(tree: SceneTree) -> void:
	# Grades (0.94): 일반 12 + 재각인, 희귀 8, 영웅 3, 전설 6, 고대 3; nothing combines.
	var all: Dictionary=ItemCatalog.all();var count: Dictionary={}
	for k in all:
		if not PackRules.is_pack(k):count[all[k].grade]=int(count.get(all[k].grade,0))+1
	verify(count.get(&"common")==43 and count.get(&"rare")==51 and count.get(&"epic")==50 and count.get(&"legendary")==50 and count.get(&"ancient")==42,"item grades 43 / 51 / 50 / 50 / 42 / 30 / 27 (+10 태그 일반)")
	var tagged:=UnitCombatStats.from_table(CharacterCatalog.all()[0])
	for kind in [&"summonBell",&"fourLeafClover",&"breezeCloak",&"aimMark"]:tagged.apply_item(ItemCatalog.get_item(kind))
	verify(is_equal_approx(tagged.summon_damage,1.1) and is_equal_approx(tagged.summon_hp,1.1) and is_equal_approx(tagged.luck,UnitStatTable.BASE_LUCK+15) and is_equal_approx(tagged.evasion,8) and is_equal_approx(float(tagged.flat.get(&"targeting",0)),15) and is_equal_approx(float(tagged.flat.get(&"summon",0)),10),"tag commons: 소환수 피해 · HP, 행운, 회피, 타겟팅, 소환수 points")
	verify(ItemCatalog.get_item(&"summonBell").description.contains("소환수 HP +10%") and ItemCatalog.get_item(&"breezeCloak").description.contains("회피 +8") and ItemCatalog.get_item(&"luckyCoin").description.contains("행운 +10"),"tag commons: stat lines")
	verify(ItemCatalog.get_item(&"woodSword+woodSword")==null and ItemCatalog.removed_combination("woodSword+woodSword") and ItemCatalog.refund("woodSword+staff")==260,"combined items are gone (refund = two material prices)")
	verify(ItemCatalog.get_item(&"warmNecklace+verdantStone").vigor_totem and ItemCatalog.grade_of(&"woodSword+redThorn")==&"epic" and is_equal_approx(ItemCatalog.get_item(&"woodSword+redThorn").physical_bonus,.4),"the five ability items keep their effect; their stats follow the grade (영웅: 물리 피해 +20)")
	verify(ItemCatalog.grade_of(&"phoenixFeather")==&"legendary" and ItemCatalog.grade_of(&"mimicMask")==&"ancient","old ancients are 전설; 고대 is new")
	verify([&"rare",&"epic",&"legendary"].all(func(g):return ItemCatalog.POOLS[g].all(func(k):return ItemCatalog.price(k)==ItemTuning.GRADE_PRICES[g])),"grade prices 300 / 700 / 1500")
	# Tower: two basics on one unit stay two items in two slots.
	var t:=TowerController.new();t.new_run(19,73);var m: GuildMemberState=t.guild.all_members()[0]
	var ids: Array=[]
	for kind in [&"woodSword",&"redThorn",&"staff"]:ids.append(t.content.inventory.give(kind).item_id)
	var results: Array=ids.map(func(id):return t.content_action(&"equip",{"item_id":id,"member_id":m.member_id}))
	verify(results[0].ok and results[1].ok and not results[2].ok and t.content.inventory.equipped(m.member_id).size()==2 and not t.content.inventory.get_item(ids[0]).consumed,"basics never fuse; each takes a slot")
	var mask: ItemInstance=t.content.inventory.give(&"mimicMask");var other: GuildMemberState=t.guild.all_members()[1]
	verify(t.content_action(&"equip",{"item_id":mask.item_id,"member_id":other.member_id}).ok and not t.content_action(&"equip",{"item_id":t.content.inventory.give(&"cursedCrown").item_id,"member_id":other.member_id}).ok,"고대 one per unit (tower)")
	var setup:=CustomBattleSetup.new();setup.add(0,0,Vector2(200,200));var id: int=int(setup.entries[0].id)
	verify(setup.equip(id,&"woodSword")=="" and setup.equip(id,&"staff")=="" and setup.get_entry(id).items==[&"woodSword",&"staff"],"custom: basics stay separate")
	setup.add(1,0,Vector2(500,500));var second: int=int(setup.entries.back().id)
	verify(setup.equip(second,&"gamblerDice")=="" and setup.equip(second,&"cursedCrown")=="" and setup.get_entry(second).items.size()==2,"custom: any number of 고대")
	verify(CustomBattleSetup.equippable_items().has(&"mimicMask") and not CustomBattleSetup.equippable_items().has(&"reengrave"),"custom offers every grade (no consumables)")
	# Reward table: floor odds, cut grades keep their ratio, no repeats, owned 전설 and 고대 never offered.
	verify(ItemRewards.odds(0)=={&"common":69.5,&"rare":25.0,&"epic":5.0,&"legendary":0.5} and ItemRewards.odds(14)[&"legendary"]==12.0,"floor odds 1-3 and 13-15")
	verify(ItemRewards.odds(9,&"epic")=={&"epic":24.0,&"legendary":8.0},"boss cut keeps the epic : legendary ratio")
	var r:=RandomNumberGenerator.new();r.seed=5;var seen_dupe: bool=false;var bad_grade: bool=false
	for n in range(200):
		var picks: Array[StringName]=ItemRewards.roll(r,ItemRewards.odds(12,&"rare"),3,[&"hourglass"])
		if picks.size()!=3 or picks[0]==picks[1] or picks[0]==picks[2] or picks[1]==picks[2]:seen_dupe=true
		if picks.any(func(k):return ItemCatalog.grade_rank(k)<1 or ItemCatalog.grade_of(k)==&"ancient" or k==&"hourglass"):bad_grade=true
	verify(not seen_dupe and not bad_grade,"three different items, rare or better, owned legendary left out")
	r.seed=7;var tally: Dictionary={}
	for n in range(4000):
		var k: StringName=ItemRewards.roll(r,ItemRewards.odds(0),1)[0];tally[ItemCatalog.grade_of(k)]=int(tally.get(ItemCatalog.grade_of(k),0))+1
	verify(absf(tally.get(&"common",0)/4000.0-.7)<.03 and absf(tally.get(&"rare",0)/4000.0-.25)<.03 and tally.get(&"legendary",0)/4000.0<.02,"floor 1 draws about 70 / 25 / 5, 전설 rarely")
	# Damage types: 목검 only boosts physical hitters, 에테르 only elemental hits.
	var b:=duel(tree,[[0,0,Vector2(150,400)],[2,1,Vector2(650,400)]])
	var warrior: BattleUnit=b.units[0];var mage: BattleUnit=b.units[1]
	for u in [warrior,mage]:u.combat_stats.physical_power=1.3;u.combat_stats.element_power=2
	verify(is_equal_approx(EquipmentCombatEffects.damage_factor(warrior,{}),1.3) and is_equal_approx(EquipmentCombatEffects.damage_factor(mage,{}),1),"physical bonus skips a magic hitter")
	verify(is_equal_approx(EquipmentCombatEffects.damage_factor(mage,{"element":&"fire"}),2),"elemental bonus applies to elemental hits")
	verify(CharacterCatalog.damage_label(31)=="마법 · 얼음" and CharacterCatalog.damage_label(0)=="물리","damage labels")
	# 불사조의 깃털: one lethal blow per battle is survived.
	warrior.combat_stats.phoenix_count=1
	verify(CharacterLifecycle.intercept_lethal(warrior,warrior.current_hp+50) and warrior.invincible_remaining>=2 and warrior.alive,"phoenix revives once")
	verify(not EquipmentCombatEffects.phoenix(warrior),"phoenix is spent for this battle")
	# 시간의 모래시계: the gauge refills after an ultimate.
	mage.combat_stats.hourglass_count=1;mage.ultimate_gauge=0;EquipmentCombatEffects.after_ultimate(mage)
	verify(is_equal_approx(mage.ultimate_gauge,35),"hourglass refills 35%")
	b.queue_free()
func multikill(tree: SceneTree) -> void:
	# Original spectator rule: kills by one living unit within 6 battle seconds chain 2..6.
	var b:=duel(tree,[[0,0,Vector2(100,100)],[1,1,Vector2(700,100)],[1,1,Vector2(700,300)],[1,1,Vector2(700,500)],[2,2,Vector2(400,700)]])
	var p:=CombatPresentation.new();p.battle=b
	var killer: BattleUnit=b.units[0]
	p._count_kill(b.units[1],killer);verify(p.multi_banner.is_empty(),"first kill is not a multi-kill")
	b.clock.elapsed+=3;p._count_kill(b.units[2],killer);verify(p.multi_banner.get("count")==2,"second kill within 6s is a double kill")
	b.clock.elapsed+=5;p._count_kill(b.units[3],killer);verify(p.multi_banner.get("count")==3,"chain keeps going inside the window")
	b.clock.elapsed+=7;p._count_kill(b.units[4],killer);verify(p.multi_banner.get("count")==3,"a kill after 6s starts a new chain")
	p._count_kill(killer,b.units[4]);verify(not p.kill_streaks.has(killer.actor_id()),"a dead killer's streak ends")
	# 0.116.151: 소환수 are not part of kill streaks, as killer or as victim.
	var sb:=duel(tree,[[CharacterCatalog.WILD_BEAST,0,Vector2(100,100)],[1,1,Vector2(700,100)],[1,1,Vector2(700,300)],[0,0,Vector2(100,500)],[CharacterCatalog.HOUND,1,Vector2(700,500)],[CharacterCatalog.HOUND,1,Vector2(700,700)]])
	var sp:=CombatPresentation.new();sp.battle=sb
	sp._count_kill(sb.units[1],sb.units[0]);sp._count_kill(sb.units[2],sb.units[0])
	sp._count_kill(sb.units[4],sb.units[3]);sp._count_kill(sb.units[5],sb.units[3])
	verify(sp.multi_banner.is_empty() and sp.kill_streaks.is_empty(),"소환수: no kill streak for a summon's kills or for killing summons")
	verify(UnitRarity.label(CharacterCatalog.SHOTGUN_MASTER)=="보스" and UnitRarity.label(CharacterCatalog.HOUND)=="소환수" and UnitRarity.color(CharacterCatalog.SHOTGUN_MASTER)==Color("ff4d4d") and UnitRarity.label(0)==UnitRarity.NAMES[UnitRarity.tier(0)],"등급: 보스 (red) and 소환수 (white) shown as their own grades")
	sp.free();sb.queue_free()
	verify(CombatPresentation.MULTI_KILL_NAMES[6]=="헥사 킬","names run up to hexa kill")
	p.free();b.queue_free()
func stairs() -> void:
	# The map shows one floor; meeting its clear requirement opens stairs, and climbing leaves it behind.
	var t:=TowerController.new();t.new_run(19,73)
	verify(t.current_floor()==0 and not t.can_ascend() and not t.ascend(),"no stairs before the clear requirement")
	var f: FloorState=t.guild.state.tower.map.floors[0]
	for id in f.room_ids.slice(0,f.required_clear_count):t.guild.state.tower.map.get_room(id).cleared=true
	f.cleared_count=f.required_clear_count;t.refresh_progress(0)
	verify(t.can_ascend() and t.ascend() and t.current_floor()==1,"stairs open and climb one floor")
	verify(t.select_room(f.room_ids[-1])==TowerNavigationPolicy.Code.LOCKED_FLOOR,"rooms of a passed floor stay closed")
	verify(t.select_room(t.guild.state.tower.map.floors[1].room_ids[0])==TowerNavigationPolicy.Code.OK,"rooms of the new floor open")
func unit_sheet(tree: SceneTree) -> void:
	# Every unit has its description text, and the sheet opens with every section for a guild member.
	var complete: bool=true
	for id in range(CharacterCatalog.NAMES.size()):
		if UnitLore.story(id).is_empty() or UnitLore.attack(id).is_empty() or UnitLore.passive(id).is_empty() or UnitLore.ultimate(id).is_empty():complete=false
	verify(complete and UnitLore.STORY.size()==CharacterCatalog.NAMES.size(),"unit description text for every unit")
	# 설명 작성 규칙: a summary line, then "• " lines; no damage-kind tags in the text; effects typed.
	var tidy: bool=true
	for id in range(CharacterCatalog.NAMES.size()):
		for text in [UnitLore.attack(id),UnitLore.passive(id),UnitLore.ultimate(id)]:
			var lines: PackedStringArray=text.split("\n")
			if lines[0].begins_with("· ") or lines.size()>5 or text.contains("(물리") or text.contains("(마법"):tidy=false
			for line in lines.slice(1):
				if not line.begins_with("· "):tidy=false
		for e in UnitLore.EFFECTS.get(id,[]):
			if not e[0] in [&"basic",&"passive",&"ultimate"] or not e[1] in ["회복","보호막","강화","약화","제어","기타"]:tidy=false
	verify(tidy,"every description follows the writing rules (summary, bullet lines, no damage tags, typed effects)")
	var font_chars: bool=true
	for id in range(CharacterCatalog.NAMES.size()):
		for text in [UnitLore.attack(id),UnitLore.passive(id),UnitLore.ultimate(id)]:
			for ch in ["「","」","•","✓","↻","＋"]:
				if text.contains(ch):font_chars=false
	verify(font_chars,"descriptions use only characters the game font has")
	var t:=TowerController.new();t.new_run(5,9);var m: GuildMemberState=t.guild.all_members()[0]
	var host:=Control.new();tree.root.add_child(host)
	var sheet:=UnitInfoSheet.open(host,m.unit_type_id,t.guild.member_stats(m),m);await tree.process_frame
	var titles: Array=sheet.find_children("*","Label",true,false).map(func(l):return l.text)
	verify(["행동성향","기본공격","패시브","궁극기","초월 스킬","생존","공격","특수 스탯"].all(func(x):return x in titles),"unit sheet shows every section")
	var buttons: Array=sheet.find_children("*","Button",true,false)
	verify(buttons.any(func(x):return x.text=="전체 보기") and not buttons.any(func(x):return x.text=="자세히 보기"),"stats fold behind 전체 보기; skill details are always shown")
	var special: Label=sheet.find_children("*","Label",true,false).filter(func(l):return l.text=="특수 스탯")[0]
	sheet._show_tab("stats")
	verify(not special.is_visible_in_tree() and sheet.tab_buttons.size()==3,"special stats wait behind 전체 보기; an owned unit's sheet has the 상태 tab")
	buttons.filter(func(x):return x.text=="전체 보기")[0].pressed.emit()
	verify(special.is_visible_in_tree(),"전체 보기 shows the special stats")
	var researcher:=UnitInfoSheet.open(host,45);await tree.process_frame
	var heal_row: bool=researcher.find_children("*","Label",true,false).any(func(l):return l.text=="증폭 약물: 회복")
	verify(heal_row,"skill details list heals and buffs with their numbers")
	researcher.queue_free()
	# 능력: one skill at a time (패시브 first); 기본공격 is the second.
	verify(sheet.skill_pages[&"passive"].visible and not sheet.skill_pages[&"basic"].visible,"the ability page opens on 패시브 alone")
	sheet._show_tab("ability");sheet.skill_tabs[&"basic"].pressed.emit()
	verify(sheet.find_children("*","Label",true,false).any(func(l):return l.is_visible_in_tree() and l.text=="물리 100%") and sheet.find_children("Formula","Label",true,false).any(func(l):return l.is_visible_in_tree() and l.text.is_valid_int()),"basic attack detail: chips with their shares (물리 100%) and the expected damage")
	sheet.queue_free()
	# Without a member the sheet shows the table's base numbers.
	sheet=UnitInfoSheet.open(host,30);await tree.process_frame
	var pole_magic: float=UnitStatTable.base_magic(30)*UnitBalance.damage(CharacterCatalog.all()[30])
	verify(is_equal_approx(sheet.stats.magic_damage,roundf(pole_magic)) and sheet.find_children("*","Label",true,false).any(func(l):return l.text=="기본 10") and sheet.find_children("*","Label",true,false).any(func(l):return l.text=="마법 85%") and sheet.find_children("Formula","Label",true,false).any(func(l):return l.text.is_valid_int()),"base sheet: magnet's pole hit is 기본 10 + 마법 85% + tags of its (balanced) magic damage")
	sheet.queue_free();host.queue_free()
## Player stances (StanceRules): numbers, the cautious counter, and effects the situational
## mind must never switch on.
func stances(tree: SceneTree) -> void:
	var b:=duel(tree,[[0,0,Vector2(300,400)],[0,1,Vector2(380,400)],[0,1,Vector2(380,560)]]);b.started=true
	var u: BattleUnit=b.units[0];var e: BattleUnit=b.units[1]
	u.stance=CombatStance.RUSH
	verify(is_equal_approx(CombatRules.stance_factor(u),StanceRules.RUSH_DAMAGE) and is_equal_approx(CombatRules.taken(u),StanceRules.RUSH_TAKEN) and StanceRules.reaction(u).z==0,"rush deals x1.1, takes x1.2, no counter bonus")
	u.stance=CombatStance.CAUTIOUS
	verify(is_equal_approx(CombatRules.stance_factor(u),StanceRules.CAUTIOUS_DAMAGE) and is_equal_approx(CombatRules.taken(u),StanceRules.CAUTIOUS_TAKEN),"cautious deals x1, takes x0.85")
	# Counter: a dodged hit readies +50% on the next hit, +100% after blocking a rusher; no stacking.
	e.stun_remaining=1000;e.combat_stats.max_hp=10000;e.current_hp=10000
	u.evade_remaining=1
	var out: DamageOutcome=b.damage_resolver.resolve(e,u,40,{"critical":false,"impulse":0})
	verify(out.avoided and StanceRules.counter_ready(u) and u.state_value("counterBoostBonus")==StanceRules.COUNTER_BONUS,"cautious dodge readies the counter")
	u.evade_remaining=0
	var plain:=func(raw: float) -> float:return CombatRules.js_round(raw*CombatRules.attack_factor(u)*CombatRules.taken(e)*CombatRules.mitigation(e,&"physical"))
	out=b.damage_resolver.resolve(u,e,100,{"dmg":&"basic","critical":false,"impulse":0})
	verify(out.hp_damage==plain.call(150) and not StanceRules.counter_ready(u),"counter adds 50% to the next hit and is spent")
	out=b.damage_resolver.resolve(u,e,100,{"dmg":&"basic","critical":false,"impulse":0})
	verify(out.hp_damage==plain.call(100),"the hit after it is normal")
	e.stance=CombatStance.RUSH;e.stun_remaining=0
	for i in range(2):u.evade_remaining=1;b.damage_resolver.resolve(e,u,40,{"critical":false,"impulse":0})
	e.stun_remaining=1000;u.evade_remaining=0
	out=b.damage_resolver.resolve(u,e,100,{"dmg":&"basic","critical":false,"impulse":0})
	verify(u.state_value("counterBoosts")==3 and out.hp_damage==CombatRules.js_round(200*CombatRules.attack_factor(u)*CombatRules.taken(e)*CombatRules.mitigation(e,&"physical")),"blocking a rusher doubles the counter; a second block only refreshes it")
	# A merely cautious mood (normal stance) gets no counter.
	u.stance=CombatStance.NORMAL;u.mind.temper=-1;e.stun_remaining=0;u.evade_remaining=1
	out=b.damage_resolver.resolve(e,u,40,{"critical":false,"impulse":0})
	verify(out.avoided and not StanceRules.counter_ready(u),"a normal-stance dodge (cautious mood or not) never readies the counter")
	u.evade_remaining=0;u.mind.temper=0;e.stance=CombatStance.NORMAL
	b.queue_free()
	# Rush keeps the nearest enemy until it dies; a normal unit switches to a far closer one.
	b=duel(tree,[[0,0,Vector2(300,400)],[0,1,Vector2(420,400)],[0,1,Vector2(650,400)]]);b.started=true
	u=b.units[0];var near: BattleUnit=b.units[1];var far: BattleUnit=b.units[2]
	u.stance=CombatStance.RUSH;u.target=u.target_selector.select_target(u,b.units)
	far.position=Vector2(330,420)
	verify(u.target==near and u.target_selector.select_target(u,b.units)==near,"rush sticks to its target")
	u.stance=CombatStance.NORMAL;u.mind.temper=1
	verify(u.mind.charging(u) and u.target_selector.select_target(u,b.units)==far,"a charging mood does not make a normal unit stick")
	u.stance=CombatStance.RUSH;near.receive_damage(99999,far)
	verify(u.target_selector.select_target(u,b.units)==far,"rush retargets once its target falls")
	u.brain.released(u)
	verify(u.brain.disengage_until==0 and u.brain.mode=="approach","rush does not step back after attacking")
	u.stance=CombatStance.CAUTIOUS;u.brain.released(u)
	verify(u.brain.disengage_until>b.clock.elapsed and u.brain.mode=="retreat","cautious steps back after attacking")
	b.queue_free()
	# Cautious targets whoever attacks it, else the most isolated enemy.
	b=duel(tree,[[0,0,Vector2(300,400)],[0,1,Vector2(450,400)],[0,1,Vector2(500,450)],[0,1,Vector2(300,650)]]);b.started=true
	u=b.units[0];u.stance=CombatStance.CAUTIOUS
	verify(u.target_selector.cautious_target(u)==b.units[3],"cautious prefers the isolated enemy")
	b.units[1].combat_state=CombatController.State.WINDUP;b.units[1].combat.attack_target=u
	verify(u.target_selector.cautious_target(u)==b.units[1],"cautious answers the enemy attacking it")
	b.units[1].combat_state=CombatController.State.IDLE
	b.queue_free()
	# Cautious waits for the enemy's first swing (up to a limit), and does not chase a runner.
	b=duel(tree,[[0,0,Vector2(300,400)],[0,1,Vector2(360,400)]]);b.started=true;b.clock.elapsed=1
	u=b.units[0];e=b.units[1];u.stance=CombatStance.CAUTIOUS;u.mind.enabled=false
	u.brain.update_spacing(u,e);u.brain.spacing.probe=0;u.brain.next_initiative_at=0;u.brain.hesitations=2;u.combat.cooldown=0;u.parry_cooldown=99
	u.brain.advance(u,e,1.0/60)
	verify(u.brain.commit_until==0,"cautious holds its first attack until the enemy swings")
	b.clock.elapsed=1+StanceRules.CAUTIOUS_FIRST_WAIT+.1;u.brain.spacing.probe=0;u.brain.advance(u,e,1.0/60)
	verify(u.brain.commit_until>b.clock.elapsed,"cautious takes the initiative after the wait limit")
	u.brain.commit_until=0;u.brain.attack_decision.clear()
	verify(not u.brain.move_home(u,e,.1) and u.brain.home_set,"contact remembers where the cautious unit fought")
	e.position=Vector2(650,400)
	verify(u.brain.move_home(u,e,.1) and u.brain.movement_override=="cautious_return","a runner is not chased: back to its spot")
	b.clock.elapsed+=StanceRules.CAUTIOUS_HOME_TIME+.1
	verify(not u.brain.move_home(u,e,.1),"after waiting, it closes in again")
	u.stance=CombatStance.NORMAL;u.brain.home_set=true;u.brain.home_since=-1
	verify(not u.brain.move_stance(u,e,.1) or u.brain.movement_override!="cautious_return","the leash is cautious-only")
	# Situational mood flips show a short popup; the stance itself is a fixed icon.
	u.mind.enabled=true
	var marks:=StanceMarks.new();u.mind.temper=.8;marks.track(b,1)
	var first: Dictionary=marks.popups.get(u.battle_id,{})
	marks.track(b,1.2)
	verify(int(first.get("mood",0))==1 and is_equal_approx(float(marks.popups[u.battle_id].start),1),"charging mood pops up once when it starts")
	u.mind.temper=-.6;marks.track(b,2)
	verify(int(marks.popups[u.battle_id].mood)==-1,"cautious mood pops up when it starts")
	b.queue_free()
## Stat table coverage and the damage formula on live custom-battle units.
func stat_damage(tree: SceneTree) -> void:
	var tagged: bool=true
	for id in range(CharacterCatalog.NAMES.size()):
		var unit_name: String=CharacterCatalog.NAMES[id]
		if not UnitStatTable.STATS.has(unit_name) or not UnitStatTable.DAMAGE.has(unit_name):tagged=false
		for d in UnitStatTable.instances(id):
			if not UnitStatTable.KIND_NAMES.has(d.kind) or not d.tags.all(func(t):return t in UnitStatTable.ELEMENTS+UnitStatTable.DAMAGE_TAGS):tagged=false
	verify(tagged and CharacterCatalog.NAMES.size()==105,"all 105 units have base stats and exactly one kind plus known tags per damage instance")
	verify(UnitStatTable.mitigation(0)==1 and UnitStatTable.mitigation(100)==.5 and is_equal_approx(UnitStatTable.mitigation(-100),1.5),"mitigation 100/(100+def), 2-100/(100-def) below zero")
	# Bomber (fire · explosion · area) hits a mage.
	var b:=duel(tree,[[13,0,Vector2(300,400)],[2,1,Vector2(380,400)]]);var src: BattleUnit=b.units[0];var tgt: BattleUnit=b.units[1];b.started=true
	# Stunned: no dodge, parry or unique defense gets in the way of the numbers.
	tgt.stun_remaining=1000;tgt.combat_stats.max_hp=10000;tgt.current_hp=10000
	var st: UnitCombatStats=src.combat_stats
	# 정수 스텟: 폭발 20 + 범위 10 + 화염 30 + 모든 속성 50 = 110 points on 폭탄 (얼음 is not its tag).
	st.flat={&"explosion":20.0,&"area":10.0,&"fire":30.0,&"ice":500.0,&"element":50.0};st.crit_damage=2;st.ult_damage=3
	var lv1: float=UnitStatTable.flat_factor(st,13,UnitStatTable.spec(13,&"basic"),110)
	var bsp: Dictionary=UnitStatTable.spec(13,&"basic")
	verify(is_equal_approx(lv1,1+110*UnitStatTable.coef(13,bsp)/(bsp.base+st.physical_damage*bsp.ratio)) and absf(lv1-(1+1.1*UnitStatTable.AREA_SCALE))<.1,"at Lv.1, 110 points = about +110%% x 범위 0.8 (got %.3f)"%lv1)
	var expect:=func(raw: float,factor: float,kind: StringName) -> float:return CombatRules.js_round(raw*CombatRules.attack_factor(src)*factor*CombatRules.taken(tgt)*CombatRules.mitigation(tgt,kind))
	var hp: float=tgt.current_hp
	var out: DamageOutcome=b.damage_resolver.resolve(src,tgt,100,{"dmg":&"basic","critical":false,"impulse":0})
	verify(out.hp_damage==expect.call(100,lv1,&"physical") and hp-tgt.current_hp==out.hp_damage,"matching tag, element and 모든 속성 points add up, an unrelated element is ignored")
	tgt.current_hp=tgt.max_hp;st.crit=1
	out=b.damage_resolver.resolve(src,tgt,100,{"dmg":&"basic","impulse":0})
	verify(out.critical and out.hp_damage==expect.call(100,lv1*2,&"physical"),"critical hits use crit damage")
	tgt.current_hp=tgt.max_hp;st.crit=0
	out=b.damage_resolver.resolve(src,tgt,100,{"dmg":&"ult","critical":false,"impulse":0})
	verify(out.ultimate and out.hp_damage==expect.call(100,UnitStatTable.flat_factor(st,13,UnitStatTable.spec(13,&"ult"),110)*3,&"physical"),"ultimate damage % on ultimate instances")
	tgt.current_hp=tgt.max_hp
	out=b.damage_resolver.resolve(src,tgt,100,{"dmg":&"basic","mirror_raw":true,"critical":false,"impulse":0})
	verify(out.hp_damage==CombatRules.js_round(100*CombatRules.taken(tgt)*CombatRules.mitigation(tgt,&"physical")),"reflected damage meets only the target's defense")
	tgt.current_hp=tgt.max_hp;tgt.combat_stats.physical_defense=-300
	out=b.damage_resolver.resolve(src,tgt,100,{"dmg":&"basic","mirror_raw":true,"critical":false,"impulse":0})
	verify(out.hp_damage>100 and out.hp_damage==CombatRules.js_round(100*CombatRules.taken(tgt)*(2-100.0/(100-(CombatRules.defense_sum(tgt)-300)))),"negative defense increases damage")
	tgt.combat_stats.physical_defense=0
	verify(is_equal_approx(UnitStatTable.raw(src,&"self_destruct"),st.physical_damage*2.5) and is_equal_approx(UnitStatTable.raw(b.units[1],&"basic"),tgt.combat_stats.magic_damage),"raw = base + kind damage x ratio")
	b.queue_free()
	# Level growth: HP +25, damage +3, defense +1.5, defenses +1 per level; elites scale attack %.
	var g:=GuildManager.new();g.state.tower=TowerRunState.new();var m: GuildMemberState=g.create_member(2);m.total_exp=GrowthRules.exp_for_level(5)
	var grown: UnitCombatStats=g.member_stats(m)
	var mage_bal: float=UnitBalance.damage(CharacterCatalog.all()[2])
	verify(is_equal_approx(grown.magic_damage,roundf(UnitStatTable.base_magic(2)*mage_bal+15)) and is_equal_approx(grown.defense,floorf(UnitCombatStats.from_table(CharacterCatalog.all()[2]).defense+UnitRole.growth(2,&"defense")*5+.5)) and grown.magic_defense==15 and is_equal_approx(grown.attack,1.02) and is_equal_approx(grown.attack_speed,1+.008*5),"growth by 역할 (마법사 마법 딜러): 마법 피해 +3, 공격력 +0.4%, 공격속도 +0.8% a level")
	var entry:=EnemySpawnEntry.new();entry.level=0;entry.set_rank(&"elite")
	var elite: UnitCombatStats=TowerEnemyStatsAssembler.assemble(CharacterCatalog.all()[2],entry)
	verify(is_equal_approx(elite.attack,entry.damage_multiplier*TowerEnemyStatsAssembler.RANK_DAMAGE[&"elite"]) and elite.attack>1 and is_equal_approx(elite.magic_damage,roundf(UnitStatTable.base_magic(2)*mage_bal*.8)),"elite damage multiplier becomes attack %")
func tactical_mind(tree: SceneTree) -> void:
	# Every unit has a base role, shown first among its traits.
	var roles: bool=true
	for data in CharacterCatalog.all().values():
		if TacticalMind.trait_names(data)[0] not in TacticalMind.ROLE_NAMES.values():roles=false
	verify(roles,"every unit has one base role")
	var make:=func(rows: Array) -> BattleManager:
		var b:=BattleManager.new();b.auto_start=false;tree.root.add_child(b);var placements: Array[Dictionary]=[]
		for row in rows:placements.append({"data":CharacterCatalog.all()[row[0]],"team":row[1],"position":row[2]})
		b.start_battle(placements,11);b.set_physics_process(false);b.clock.elapsed=1;return b
	# HP and the balance of the fight move the temper.
	var b: BattleManager=make.call([[0,0,Vector2(300,400)],[0,1,Vector2(500,400)]]);var u: BattleUnit=b.units[0]
	u.mind.next_eval=-INF;var healthy: float=u.mind.bias(u)
	u.current_hp=u.max_hp*.15;u.mind.next_eval=-INF;var hurt: float=u.mind.bias(u)
	verify(hurt<healthy-.3,"low HP turns a unit cautious")
	verify(u.mind.parry_factor(u)>1 and u.mind.parry_mistake(u,.3)<.3,"a cautious mind parries better and times it better")
	b.free()
	b=make.call([[0,0,Vector2(300,400)],[1,0,Vector2(250,300)],[5,0,Vector2(250,500)],[0,1,Vector2(500,400)]]);u=b.units[0];u.mind.next_eval=-INF
	verify(u.mind.bias(u)>.45 and u.mind.charging(u),"a healthy melee unit that outnumbers the enemy presses the attack")
	b.free()
	# A far-off swing at someone else is ignored; a shot aimed at a healthy unit is parried, not dodged.
	b=make.call([[0,0,Vector2(150,400)],[0,0,Vector2(560,420)],[0,1,Vector2(620,400)],[1,1,Vector2(620,200)]]);u=b.units[0]
	var foe: BattleUnit=b.units[2];foe.combat.attack_target=b.units[1];foe.combat_state=CombatController.State.WINDUP
	verify(u.mind.adjust_reaction(u,{"parry":.4,"dodge":.2,"counter":.3,"hold":.1},foe).hold==1.0,"a distant attack on an ally is ignored")
	var archer: BattleUnit=b.units[3];archer.combat.attack_target=u;u.parry_cooldown=0
	var odds: Dictionary=u.mind.adjust_reaction(u,{"parry":.4,"dodge":.2,"counter":.3,"hold":.1},archer)
	verify(odds.dodge==0 and odds.parry>.4,"a healthy unit blocks a shot aimed at it")
	u.current_hp=u.max_hp*.2;u.mind.next_eval=-INF
	odds=u.mind.adjust_reaction(u,{"parry":.4,"dodge":.2,"counter":.3,"hold":.1},archer)
	verify(odds.dodge>odds.parry,"a hurt unit sidesteps a shot aimed at it")
	b.free()
	# A guard goes for whoever is attacking a nearby ally.
	b=make.call([[4,0,Vector2(300,400)],[1,0,Vector2(380,400)],[0,1,Vector2(450,400)],[0,1,Vector2(250,300)]]);u=b.units[0]
	var attacker: BattleUnit=b.units[2];attacker.combat.attack_target=b.units[1];attacker.combat_state=CombatController.State.WINDUP
	verify(u.mind.pick_target(u,b.units[3])==attacker,"a guard targets the enemy attacking its ally")
	b.free()

## Element statuses (ElementEffects): burn, poison, frost/frostbite, shock + chain, wind, light, dark.
func element_effects(tree: SceneTree) -> void:
	var b:=duel(tree,[[13,0,Vector2(150,250)],[30,0,Vector2(150,330)],[5,0,Vector2(150,410)],[2,0,Vector2(150,490)],[0,0,Vector2(150,570)],[8,1,Vector2(500,400)],[6,1,Vector2(500,470)],[8,1,Vector2(570,400)]])
	step(b,.05)
	var bomber: BattleUnit=b.units[0];var magnet: BattleUnit=b.units[1];var healer: BattleUnit=b.units[2];var mage: BattleUnit=b.units[3];var warrior: BattleUnit=b.units[4]
	var foe: BattleUnit=b.units[5];var near: BattleUnit=b.units[6];var side: BattleUnit=b.units[7]
	var calm:=func():
		for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.move_speed=0;u.ultimate_gauge=0;u.stance=CombatStance.NORMAL
	var hit:=func(source: BattleUnit,target: BattleUnit,key: StringName) -> DamageOutcome:
		var out: DamageOutcome=b.damage_resolver.resolve(source,target,UnitStatTable.raw(source,key),{"dmg":key,"critical":false,"impulse":0})
		calm.call();return out
	calm.call()
	# 화염: procs on fire hits, burns a stack every half second and scorches nearby allies only.
	for i in range(20):
		hit.call(bomber,foe,&"basic")
		for u in b.units:u.current_hp=u.max_hp
	verify(foe.state_value("burnStacks")>0 and foe.state_value("burnStacks")<=ElementEffects.BURN_MAX,"fire hits add burn stacks (capped)")
	for u in b.units:u.current_hp=u.max_hp;u.character_specific_state.clear()
	ElementEffects.add_burn(bomber,foe,2)
	step(b,ElementEffects.BURN_EVERY+.05);calm.call()
	verify(foe.state_value("burnStacks")==1 and foe.current_hp<foe.max_hp,"a burn tick spends one stack for damage")
	verify(near.current_hp<near.max_hp and near.state_value("burnStacks")==0,"the burning unit scorches a nearby ally without passing stacks")
	verify(bomber.current_hp==bomber.max_hp,"burn spread never touches the other side")
	# 맹독: stacks stay, tick every second by stack count, and cut healing.
	for u in b.units:u.current_hp=u.max_hp;u.character_specific_state.clear()
	foe.set_state("poisonStacks",3);foe.set_state("poisonSource",bomber.actor_id())
	step(b,1.05);calm.call()
	var lost: float=foe.max_hp-foe.current_hp
	verify(lost>0 and foe.state_value("poisonStacks")==3,"poison ticks and its stacks never fade")
	foe.current_hp=foe.max_hp*.5
	var gain: float=CharacterAbility.restore_hp(foe,20)
	verify(is_equal_approx(gain,20*foe.healing_received*ElementEffects.POISON_HEAL),"poisoned units receive 60% healing")
	# 얼음: 10 stacks freeze for 4s, then frostbite (+10% taken, frost turns into a 5 damage hit).
	for u in b.units:u.current_hp=u.max_hp;u.character_specific_state.clear();u.stun_remaining=0
	ElementEffects.add_frost(bomber,foe,10)
	verify(foe.state_value("frozenTime")>0 and foe.stun_remaining>=3.9,"ten frost stacks freeze for 4 seconds")
	ElementEffects.add_frost(bomber,foe,3)
	verify(foe.state_value("frostStacks")==0,"no frost builds while frozen")
	step(b,4.1);calm.call()
	verify(foe.state_value("frozenTime")<=0 and foe.state_value("frostbiteTime")>0 and is_equal_approx(CombatRules.taken(foe),ElementEffects.FROSTBITE_TAKEN*StanceRules.taken(foe)),"thawing leaves frostbite (+10% damage taken)")
	var before: float=foe.current_hp
	ElementEffects.add_frost(bomber,foe,1);step(b,.05);calm.call()
	verify(foe.state_value("frostStacks")==0 and foe.current_hp<before,"frost on a frostbitten unit deals extra damage instead of stacking")
	# 번개: shock stacks stun at 5; lightning hits jump to other enemies for 60%.
	step(b,4);for u in b.units:u.current_hp=u.max_hp;u.character_specific_state.clear();u.stun_remaining=0
	calm.call()
	var out: DamageOutcome=hit.call(magnet,foe,&"basic")
	verify(near.current_hp<near.max_hp and side.current_hp<side.max_hp,"the hit jumps on to the other enemies")
	verify(out.hp_damage>0 and side.max_hp-side.current_hp<=out.hp_damage+out.shield_absorbed,"jumps deal at most the hit's damage")
	# 0.114.45: a plain lightning hit shocks at 20%; 자석's 극 부착 always adds one more.
	var shocked: int=0
	for i in range(300):
		foe.set_state("shockStacks",0.0);foe.stun_remaining=0;foe.current_hp=foe.max_hp
		b.damage_resolver.resolve(magnet,foe,1.0,{"dmg":&"basic","critical":false,"impulse":0,"plain":true})
		if foe.state_value("shockStacks")>0:shocked+=1
	calm.call()
	verify(shocked>=30 and shocked<=90,"a lightning hit adds a shock stack about one time in five (%d/300)"%shocked)
	foe.set_state("shockStacks",0.0);foe.stun_remaining=0;foe.current_hp=foe.max_hp
	hit.call(magnet,foe,&"ult")
	verify(foe.state_value("shockStacks")>=1,"자석's 극 부착 always shocks")
	foe.set_state("shockStacks",4.0);foe.current_hp=foe.max_hp;hit.call(magnet,foe,&"ult")
	verify(foe.stun_remaining>0 and foe.state_value("shockStacks")==0,"five shock stacks stun")
	foe.current_hp=foe.max_hp;hit.call(magnet,foe,&"ult")
	verify(foe.state_value("shockStacks")==0,"no shock builds while stunned")
	# 바람: gusts raise attack speed until a direct hit lands; headwind slows.
	for u in b.units:u.current_hp=u.max_hp;u.character_specific_state.clear();u.stun_remaining=0
	var speed: float=EquipmentCombatEffects.attack_speed(warrior)
	warrior.set_state("windStacks",4)
	verify(is_equal_approx(EquipmentCombatEffects.attack_speed(warrior),speed*1.2),"each gust stack adds 5% attack speed")
	hit.call(foe,warrior,&"basic")
	verify(warrior.state_value("windStacks")==0,"a direct hit resets the gusts")
	var walk: float=foe.move_speed;foe.set_state("headwindTime",2)
	verify(is_equal_approx(foe.move_speed,walk*ElementEffects.HEADWIND_MOVE),"headwind slows movement")
	# 빛: light damage heals allies around the attacker; another unit's hit pops the mark.
	for u in b.units:u.current_hp=u.max_hp*.5;u.character_specific_state.clear()
	foe.current_hp=foe.max_hp
	hit.call(healer,foe,&"basic")
	verify(healer.current_hp>healer.max_hp*.5 and mage.current_hp>mage.max_hp*.5,"light damage heals the attacker and nearby allies")
	verify(str(foe.character_specific_state.get("lightMark",""))==healer.actor_id(),"light marks the target")
	var w: float=warrior.current_hp
	hit.call(warrior,foe,&"basic")
	verify(not foe.character_specific_state.has("lightMark") and warrior.current_hp>w,"another unit's direct hit pops the mark and heals")
	# 어둠: erosion hurts on actions and boosts crits taken; another unit's hit pops the mark for +20%.
	for u in b.units:u.current_hp=u.max_hp;u.character_specific_state.clear()
	hit.call(mage,foe,&"ult")
	verify(foe.state_value("erosionTime")>0 and str(foe.character_specific_state.get("darkMark",""))==mage.actor_id(),"dark hits erode and mark")
	verify(is_equal_approx(ElementEffects.crit_taken(foe),.25),"eroded units take +25% critical damage")
	before=foe.current_hp
	ElementEffects.on_action(foe);step(b,.02);calm.call()
	verify(foe.current_hp<before,"acting while eroded hurts")
	var spec: Dictionary=UnitStatTable.spec(warrior.data.type_id,&"basic")
	verify(is_equal_approx(ElementEffects.outgoing(warrior,foe,spec,{}),ElementEffects.DARK_POP) and is_equal_approx(ElementEffects.outgoing(mage,foe,spec,{}),1),"the mark boosts only another unit's hit")
	hit.call(warrior,foe,&"basic")
	verify(not foe.character_specific_state.has("darkMark"),"a direct hit pops the dark mark")
	b.queue_free()
	# Element tags per unit (0.65.0).
	var tagged:=func(type: int,element: StringName) -> bool:
		return UnitStatTable.instances(type).all(func(d):return d.key==&"transcend" or d.tags.has(element))
	verify(tagged.call(1,&"wind") and tagged.call(11,&"ice") and tagged.call(24,&"poison"),"archer wind, dolphin ice, frog poison on every attack")
	verify(tagged.call(15,&"lightning") and not UnitStatTable.instances(15).any(func(d):return d.tags.has(&"fire") or d.tags.has(&"light")) and CharacterCatalog.all()[15].recruit_tokens==4,"satellite deals lightning (0.81.0) and is a hero-grade unit")
	var zeal: Dictionary=UnitStatTable.spec(19,&"basic")
	verify(zeal.kind==&"physical" and zeal.tags.has(&"bleed") and not zeal.tags.has(&"light"),"fanatic basic is physical bleed")
	verify(tagged.call(22,&"dark") and UnitStatTable.spec(22,&"ult").tags.has(&"dot"),"galaxy deals dark, its ultimate over time")
	b=duel(tree,[[22,0,Vector2(200,400)],[8,1,Vector2(480,400)]])
	step(b,.05)
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.move_speed=0
	var star: BattleUnit=b.units[0];foe=b.units[1]
	b.zones.add(star,"galaxy",foe.position,270,7,{"target":foe.actor_id()})
	before=foe.current_hp
	step(b,1.05)
	verify(foe.current_hp<before and foe.state_value("erosionTime")>0,"galaxy state deals dark damage over time")
	b.queue_free()

## Attack speed must show in how often units actually attack, not only in the cooldown (0.66.0).
func attack_speed_pace(tree: SceneTree) -> void:
	var rates: Array=[]
	for factor in [1.0,2.0]:
		var released: float=0
		for seed in range(1,4):
			var b:=duel(tree,[[3,0,Vector2(250,330)],[3,0,Vector2(250,470)],[3,1,Vector2(550,330)],[3,1,Vector2(550,470)]],seed)
			for u in b.units:
				u.combat_stats.max_hp=6000;u.current_hp=6000
				if u.team==0:u.combat_stats.attack_speed=factor
			step(b,20)
			for u in b.units:
				if u.team==0:released+=u.combat.attacks_released
			b.queue_free()
		rates.append(released)
	verify(is_equal_approx(PhysicalAttackSystem.shot_touch(12,1),31) and is_equal_approx(PhysicalAttackSystem.shot_touch(12,2),56),"판정: a shot hits when it touches the round icon (radius 25 × scale)")
	var kb_shot: float=KnockbackController.scale_for({"skill":&"basic","tags":[&"projectile"]},120);var kb_melee: float=KnockbackController.scale_for({"skill":&"basic","tags":[&"melee"]},300)
	var kb_ult: float=KnockbackController.scale_for({"skill":&"ultimate","tags":[&"projectile"]},300);var kb_heavy: float=KnockbackController.scale_for({"skill":&"basic","tags":[&"projectile"]},500)
	verify(is_equal_approx(kb_melee,.7) and is_equal_approx(kb_shot,.385) and is_equal_approx(kb_ult,.7) and is_equal_approx(kb_heavy,.7),"넉백: every attack ×0.7, basic shots ×0.385 (ultimates and heavy shots ×0.7)")
	# 0.116.139: with lighter knockback the fighters stay in reach and trade more blows, so the gap is smaller.
	verify(rates[1]>=rates[0]*1.2,"double attack speed attacks clearly more often (%d -> %d)"%[rates[0],rates[1]])

## 히어로 (0.67.0): the rescue shields the ally the moment it triggers; the ultimate grabs the enemy,
## holds it while the fist is drawn back, then punches.
func hero_moves(tree: SceneTree) -> void:
	var b:=duel(tree,[[17,0,Vector2(150,250)],[0,0,Vector2(420,520)],[4,1,Vector2(520,560)]])
	step(b,.05)
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.move_speed=0
	var hero: BattleUnit=b.units[0];var ally: BattleUnit=b.units[1];var foe: BattleUnit=b.units[2]
	ally.current_hp=3
	b.damage_resolver.resolve(foe,ally,200,{"critical":false})
	verify(ally.alive and not hero.hero_rescue.is_empty() and ally.shield_hp>=60 and b.combat_event_counts.get(&"hero_call",0)==1,"rescue cancels the lethal hit and shields the ally at once")
	step(b,1.5)
	verify(b.combat_event_counts.get(&"hero_rescue",0)==1,"the hero lands with a shockwave")
	b.queue_free()
	b=duel(tree,[[17,0,Vector2(200,400)],[8,1,Vector2(480,400)]])
	step(b,.05)
	hero=b.units[0];foe=b.units[1]
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000
	hero.ultimate_gauge=100
	var grabbed: bool=false;var held: bool=true
	for i in range(60*5):
		step(b,1.0/60)
		if b.combat_event_counts.get(&"hero_grab",0)>0 and hero.ultimate.cast.get("phase","")=="punch":
			grabbed=true
			held=held and foe.stun_remaining>0 and foe.position.distance_to(hero.position)<90
		if b.combat_event_counts.get(&"hero_punch",0)>0:break
	verify(grabbed and held,"the ultimate grabs and holds the enemy while charging")
	verify(b.combat_event_counts.get(&"hero_punch",0)==1,"then punches with a shockwave")
	b.queue_free()

## Custom battle result (0.69.0): shown shortly after the end, owned by its battle, and a rematch or a
## paused spectator view never leaves the old battle's result or picture behind.
func custom_result_flow(tree: SceneTree) -> void:
	var cs:=CustomBattleScreen.new();tree.root.add_child(cs);await tree.process_frame
	cs.setup.add(13,1,Vector2(200,400));cs.setup.add(0,2,Vector2(320,400))
	cs.start_battle();await tree.process_frame
	cs.battle.finish_with_reason(BattleEndReason.Value.VICTORY,1)
	cs._process(.5)
	verify(not cs.winner_panel.visible,"the result waits for the final slow motion")
	cs.start_battle();await tree.process_frame
	cs._process(2.0)
	verify(not cs.winner_panel.visible and not cs.battle.finished,"a rematch drops the old battle's pending result")
	cs._toggle_pause()
	cs.start_battle();await tree.process_frame
	verify(not cs.watch_paused and cs.board.presentation.is_processing(),"a rematch resumes a paused view")
	cs.battle.finish_with_reason(BattleEndReason.Value.VICTORY,1)
	verify(cs.battle.ending and not cs.battle.finished and cs.battle.result!=null,"an on-screen battle plays its last moments slowly, its result already taken")
	var hp: float=cs.battle.units[0].current_hp
	verify(cs.battle.units[0].receive_damage(50,null)==0 and cs.battle.units[0].current_hp==hp,"no HP is lost in the slow ending")
	cs.battle.simulate(BattleManager.AFTERMATH*.5)
	verify(not cs.battle.finished,"the slow ending lasts its full time")
	cs.battle.simulate(BattleManager.AFTERMATH*.5+.01)
	verify(cs.battle.finished and not cs.battle.ending,"then the battle stops")
	cs._process(.8);cs._process(.7)
	verify(cs.winner_panel.visible,"the result shows about 1.4 s after the end")
	cs.queue_free();await tree.process_frame

## 상태이상 (0.70.0): StatusCatalog lists what a unit carries; the unit sheet's 상태 tab shows it.
func status_sheet(tree: SceneTree) -> void:
	var b:=duel(tree,[[12,0,Vector2(200,400)],[23,1,Vector2(480,400)]])
	step(b,.05)
	var predator: BattleUnit=b.units[0];var gunner: BattleUnit=b.units[1]
	predator.set_state("predatorStacks",3);predator.set_state("burnStacks",4);predator.set_state("darkMark",gunner.actor_id())
	StatusController.stun(predator,2);predator.shield_hp=40;predator.shield_remaining=5
	var keys: Array=StatusCatalog.collect(predator).map(func(r):return r.key)
	verify(keys.has(&"predator") and keys.has(&"burn") and keys.has(&"dark_mark") and keys.has(&"stun") and keys.has(&"shield"),"collect lists growth, debuffs, marks, control and buffs")
	verify(StatusCatalog.collect(gunner).any(func(r):return r.key==&"ammo"),"unit resources such as ammo are listed")
	verify(not StatusCatalog.collect(gunner).any(func(r):return r.key==&"surge_cut"),"치유 감소: not shown without a healing cut")
	gunner.set_state("poisonStacks",3)
	var cut: Array=StatusCatalog.collect(gunner).filter(func(r):return r.key==&"surge_cut")
	verify(cut.size()==1 and cut[0].value=="-%d%%"%roundi((1-ElementEffects.POISON_HEAL)*100),"치유 감소: a poisoned unit shows its received-healing cut (%s)"%[cut])
	gunner.set_state("poisonStacks",0)
	for row in StatusCatalog.collect(predator):verify(StatusCatalog.ENTRIES.has(row.key),"every collected status is described in the codex")
	var t:=TowerController.new();t.new_run(5,9);var m: GuildMemberState=t.guild.all_members()[0]
	m.character_specific_state={"predatorStacks":2,"shieldHp":30.0,"shieldTime":4.0}
	var member_keys: Array=StatusCatalog.collect(m,t.guild.member_stats(m)).map(func(r):return r.key)
	verify(member_keys.has(&"predator") and member_keys.has(&"shield"),"a waiting guild member's carried statuses are listed")
	var host:=Control.new();tree.root.add_child(host);await tree.process_frame
	verify(host.get_window()!=null,"sheet host is in a window")
	if host.get_window()==null:return
	var sheet:=UnitInfoSheet.open(host,predator.data.type_id,predator.combat_stats,null,predator);await tree.process_frame
	sheet._show_tab("status");await tree.process_frame
	verify(sheet.tab_buttons.size()==3 and sheet.status_body.visible and not sheet.info_body.visible,"a field unit's sheet has 능력 / 스탯 / 상태 tabs")
	verify(sheet.status_body.get_child_count()>=5+keys.size()-1,"상태 tab shows the gauges and one row per status")
	sheet._show_tab("ability");sheet.queue_free()
	var plain:=UnitInfoSheet.open(host,3);await tree.process_frame
	verify(plain.tab_buttons.size()==2 and plain.info_body.visible,"a sheet without a unit instance has only 능력 / 스탯 tabs")
	plain.queue_free();host.queue_free();b.queue_free();await tree.process_frame

const CrossbowAbilityRef=preload("res://scripts/abilities/crossbow_ability.gd")
## 그리핀 (33) and 석궁 (34), 0.72.0.
func griffin_and_crossbow(tree: SceneTree) -> void:
	# 그리핀: fixed (never walks), dashes in on its attack and leaves a wind storm.
	var b:=duel(tree,[[33,0,Vector2(200,400)],[4,1,Vector2(420,400)]])
	step(b,.05)
	var griffin: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1]
	verify(TacticalMind.role(griffin.data)==TacticalMind.FIXED and griffin.data.recruit_tokens==4,"griffin is a fixed 4-token unit")
	foe.move_speed=0;foe.combat.cooldown=1000;foe.parry_cooldown=1000;foe.defense_cooldown=1000
	var start: Vector2=griffin.position
	for i in range(60*4):
		step(b,1.0/60)
		if b.zones.entries.any(func(z):return z.kind=="griffinStorm"):break
	verify(b.zones.entries.any(func(z):return z.kind=="griffinStorm") and griffin.position.distance_to(start)>60,"griffin dashes in and raises a storm")
	var hp: float=foe.current_hp
	step(b,1.2)
	verify(foe.current_hp<hp and foe.state_value("headwindTime")>0,"the storm deals wind damage over time")
	b.queue_free()
	# Gust: knocks back, and a unit thrown into another is stunned.
	# The blocker is the griffin's own ally, outside the cone, so only the thrown enemy flies.
	b=duel(tree,[[33,0,Vector2(200,400)],[8,1,Vector2(330,400)],[4,0,Vector2(440,400)]])
	step(b,.05)
	griffin=b.units[0];var front: BattleUnit=b.units[1];var back: BattleUnit=b.units[2]
	front.position=Vector2(330,400);back.position=Vector2(440,400)
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.move_speed=0
	griffin.ability.gust(griffin,0.0)
	verify(front.knockback_velocity.length()>200 and front.current_hp<front.max_hp,"the gust damages and throws enemies back")
	var stunned: bool=false
	for i in range(60):
		step(b,1.0/60)
		if front.stun_remaining>0 or back.stun_remaining>0:stunned=true;break
	verify(stunned,"a unit thrown into another is stunned")
	b.queue_free()
	# 석궁: a magazine of seven bolts, each bolt its own basic attack, then a reload.
	b=duel(tree,[[34,0,Vector2(200,400)],[4,1,Vector2(480,400)],[4,1,Vector2(520,450)]])
	step(b,.05)
	var bow: BattleUnit=b.units[0]
	for u in b.units.slice(1):u.move_speed=0;u.combat.cooldown=1000
	var seen: Dictionary={};var released0: int=bow.combat.attacks_released;var reloaded: bool=false
	for i in range(60*10):
		step(b,1.0/60)
		for p in b.projectiles:
			if p.source==bow and p.kind=="crossBolt":seen[p.projectile_id]=true
		if bow.state_value("reloadRemaining")>0:reloaded=true
		if seen.size()>=7:break
	verify(seen.size()>=7 and bow.combat.attacks_released-released0==seen.size(),"crossbow: every bolt is one basic attack (%d bolts, %d attacks)"%[seen.size(),bow.combat.attacks_released-released0])
	verify(reloaded and int(bow.state_value("bolts"))==0 and not bow.combat.can_start(bow,b.units[1]),"after seven bolts the crossbow reloads before shooting again")
	step(b,CrossbowAbilityRef.RELOAD+.1)
	verify(int(bow.state_value("bolts"))==7 and StatusCatalog.collect(bow).any(func(r):return r.key==&"bolts"),"the reload refills the magazine (shown in 상태이상)")
	for e in b.units.slice(1):ItemEffects._own(e).luck=0
	bow.ability.burst(bow,b.units[1].position)
	var marked: Array=b.units.slice(1).filter(func(e):return e.state_value("targetedTime")>0)
	verify(marked.size()==2,"the marking shell bursts and marks every enemy in the blast")
	var spec: Dictionary=UnitStatTable.spec(34,&"basic");bow.set_state("windStacks",0)
	verify(is_equal_approx(ElementEffects.taken(marked[0]),1.1*(ElementEffects.FROSTBITE_TAKEN if marked[0].state_value("frostbiteTime")>0 else 1.0)) and is_equal_approx(ElementEffects.outgoing(bow,marked[0],spec,{})*ElementEffects.TARGETED_TAKEN,ElementEffects.TARGETED_WIND),"목표: +10% damage taken, +15% wind damage taken")
	verify(StatusCatalog.collect(marked[0]).any(func(r):return r.key==&"targeted"),"목표 shows in the unit's 상태이상")
	b.queue_free()

## 불의 검사 (40) and the 0.81.0 tag changes.
func flame_blade_and_tags(tree: SceneTree) -> void:
	verify(UnitStatTable.spec(0,&"basic").tags.has(&"melee") and UnitStatTable.spec(17,&"ult").tags.has(&"melee") and not UnitStatTable.spec(1,&"basic").tags.has(&"melee") and UnitStatTable.TAG_NAMES[&"melee"]=="근접공격","근접공격 tag on melee hits only")
	verify(UnitStatTable.instances(17).all(func(d):return d.key==&"transcend" or d.tags.has(&"lightning")) and CharacterCatalog.element(17)==&"lightning","히어로: every hit carries lightning")
	verify(UnitStatTable.instances(15).all(func(d):return not d.tags.has(&"light") and (d.key==&"transcend" or d.tags.has(&"lightning"))),"소형 위성: lightning instead of light")
	verify(CharacterCatalog.all()[38].tags.has("대치형"),"역병 is 대치형")
	var b:=duel(tree,[[40,0,Vector2(300,400)],[4,1,Vector2(370,400)],[0,1,Vector2(330,470)]])
	step(b,.05)
	var fb: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1];var side: BattleUnit=b.units[2]
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.move_speed=0;u.evade_remaining=0
	b.damage_resolver.resolve(fb,foe,10,{"dmg":&"basic","critical":false,"transcendent":true})
	verify(int(foe.state_value("burnStacks"))==5,"불의 검: each slash sets 5 burn stacks")
	side.set_state("burnStacks",8.0)
	var hp: float=side.current_hp;fb.ultimate_gauge=100
	verify(fb.ultimate.request(fb,foe),"the swordsman starts its ultimate")
	var ignited: bool=false
	for i in range(60*2):
		step(b,1.0/60)
		if b.combat_event_counts.get(&"ignite",0)>0:ignited=true;break
	verify(ignited and side.state_value("burnStacks")==0 and side.current_hp<hp-UnitStatTable.raw(fb,&"ult")*.3,"the circular cut ignites every burn stack for extra damage")
	b.queue_free()

## 눈사람 (41) and 산타 (42), 0.82.0.
func snowman_and_santa(tree: SceneTree) -> void:
	verify(UnitStatTable.spec(41,&"basic").tags.has(&"melee") and UnitStatTable.spec(41,&"basic").tags.has(&"ice") and UnitStatTable.spec(41,&"basic").kind==&"magic","눈사람: ice club is magic · ice · melee")
	verify(UnitStatTable.spec(41,&"burst").tags.has(&"explosion") and UnitStatTable.spec(42,&"basic").kind==&"physical" and CharacterCatalog.all()[42].tags.has("방황"),"burst is an explosion; 산타 is physical and 방황")
	var b:=duel(tree,[[41,0,Vector2(200,400)],[4,1,Vector2(330,400)],[0,1,Vector2(400,460)]])
	step(b,.05)
	var sm: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1];var foe2: BattleUnit=b.units[2]
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.move_speed=0;u.evade_remaining=0
	var hp: float=foe.current_hp+foe2.current_hp;sm.ultimate_gauge=100
	verify(sm.ultimate.request(sm,foe),"the snowman starts its ultimate")
	var furthest: float=0;var burst: bool=false
	for i in range(60*4):
		step(b,1.0/60);furthest=maxf(furthest,foe.position.x)
		if b.combat_event_counts.get(&"snowball_burst",0)>0:burst=true;break
	verify(burst and furthest>600,"the snowball drags the enemies it hits to the wall and bursts")
	verify(foe.current_hp+foe2.current_hp<hp and (foe.state_value("frostStacks")>=3 or foe.state_value("frozenTime")>0),"the roll and burst hurt and put 3 frost stacks on")
	verify(not sm.character_specific_state.has("snowball"),"the ball is gone after bursting")
	b.queue_free()
	b=duel(tree,[[42,0,Vector2(300,400)],[4,0,Vector2(240,400)],[0,1,Vector2(420,400)],[4,1,Vector2(460,460)]])
	step(b,.05)
	var santa: BattleUnit=b.units[0];var ally: BattleUnit=b.units[1];foe=b.units[2];foe2=b.units[3]
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.move_speed=0;u.evade_remaining=0
	santa.ultimate_gauge=100
	verify(santa.ultimate.request(santa,foe),"Santa starts the ultimate")
	var gone: bool=false
	for i in range(60*2):
		step(b,1.0/60)
		if santa.state_value("santaAway")>0:gone=true;break
	verify(gone and santa.unavailable() and not AttackVisuals.body_visible(santa),"Santa vanishes and cannot be targeted")
	step(b,SantaRef.AWAY_TIME+.2)
	verify(b.combat_event_counts.get(&"santa_gift",0)==3 and not santa.unavailable() and b.combat_event_counts.get(&"santa_back",0)==1,"a gift lands on every other unit, then Santa returns")
	ally.set_state("giftPowerTime",0);foe.set_state("giftWeakTime",0)
	var plain: float=ElementEffects.taken(foe)*ElementEffects.outgoing(ally,foe,UnitStatTable.spec(4,&"basic"),{})
	santa.ability.give(santa,foe,&"weak");santa.ability.give(santa,ally,&"power")
	verify(is_equal_approx(ElementEffects.taken(foe)*ElementEffects.outgoing(ally,foe,UnitStatTable.spec(4,&"basic"),{}),plain*2.25),"받는 피해 +50% and 공격력 +50% gifts stack")
	foe.ultimate_gauge=80;santa.ability.give(santa,foe,&"drain");santa.ability.give(santa,foe,&"root")
	foe.move_speed=100;foe.velocity=Vector2(100,0);var at: Vector2=foe.position;step(b,.5)
	verify(foe.ultimate_gauge<1 and foe.position.distance_to(at)<2 and StatusCatalog.collect(foe).any(func(r):return r.key==&"rooted"),"the gauge empties and a rooted enemy cannot move")
	var low: float=ally.max_hp*.4;ally.current_hp=low;santa.ability.give(santa,ally,&"heal30");ally.ultimate_gauge=0;santa.ability.give(santa,ally,&"ult_full")
	verify(ally.current_hp>low+ally.max_hp*.25 and ally.ultimate_gauge>=99,"ally gifts heal and fill the gauge")
	b.queue_free()

## 통계 page totals (0.83.0).
func battle_stats(tree: SceneTree) -> void:
	var b:=duel(tree,[[0,0,Vector2(300,400)],[4,0,Vector2(240,460)],[35,1,Vector2(380,400)],[1,1,Vector2(600,600)]])
	step(b,.05)
	var w: BattleUnit=b.units[0];var ally: BattleUnit=b.units[1];var slime: BattleUnit=b.units[2];var archer: BattleUnit=b.units[3]
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.move_speed=0;u.evade_remaining=0
	var hp: float=archer.current_hp
	b.damage_resolver.resolve(w,archer,40,{"dmg":&"basic","critical":false,"transcendent":true})
	var hit: float=hp-archer.current_hp
	ally.current_hp=ally.max_hp*.5;var healed: float=CharacterAbility.restore_hp(ally,30,w)
	w.ultimate_gauge=100;w.ultimate.request(w,archer);step(b,.6)
	# The slime splits instead of dying: only the last piece's fall is a kill.
	for i in range(8):
		for s in b.units.filter(func(v):return v.alive and v.data.type_id==35):b.damage_resolver.resolve(w,s,s.current_hp+s.shield_hp+500,{"dmg":&"basic","critical":false,"transcendent":true})
		step(b,.5)
	var rows: Array=b.stats.snapshot(b)
	var mine: Dictionary=rows.filter(func(r):return r.type==0)[0];var arow: Dictionary=rows.filter(func(r):return r.type==1)[0]
	var srows: Array=rows.filter(func(r):return r.type==35)
	verify(rows.size()==4 and srows.size()==1,"one row per placed unit; slime splits add to their original's row")
	verify(mine.dealt>=hit and arow.taken>=hit and mine.healed>=healed-.01 and rows.filter(func(r):return r.type==4)[0].heal_received>=healed-.01,"damage dealt / taken and healing done / received are recorded")
	verify(mine.ultimates>=1 and mine.kills==1+int(not arow.alive) and not srows[0].alive and mine.group=="블루 팀","ultimates and kills count; a slime family is one kill once its last piece falls")
	b.queue_free()

## 전투 예측 situations (0.99.14): 2-6 teams of about the same 전투력, built from units and up to
## four items each.
func prediction_variety(tree: SceneTree) -> void:
	var rng:=RandomNumberGenerator.new();rng.seed=11;var labels: Dictionary={};var counts: Dictionary={};var valid: bool=true;var balanced: int=0;var lowest: float=INF;var highest: float=0;var items_ok: bool=true;var uneven: int=0
	var skip: Array=EnemyItems.excluded()
	for i in range(300):
		var state: PredictionState=PredictionRules.create(rng);labels[PredictionRules.label(state)]=true;counts[state.teams.size()]=true
		var units: int=0;var powers: Array=[]
		for t in state.teams:
			units+=t.types.size();powers.append(PredictionRules.team_power(t))
			for row in t.items:items_ok=items_ok and row.size()<=PredictionRules.MAX_UNIT_ITEMS and row.all(func(k):return not StringName(k) in skip)
		valid=valid and PredictionRules.valid(state) and units<=PredictionRules.MAX_UNITS
		var average: float=powers.reduce(func(a,b):return a+b,0.0)/powers.size()
		lowest=minf(lowest,average);highest=maxf(highest,average)
		balanced+=int(float(powers.max())-float(powers.min())<=2*PredictionRules.power_tolerance(average)+.001)
		var sizes: Array=state.teams.map(func(t):return t.types.size())
		uneven+=int(sizes.max()!=sizes.min())
	verify(valid and items_ok and counts.size()==5 and counts.has(2) and counts.has(6),"every situation is valid: 2-6 teams, up to 4 usable items per unit, at most 30 units")
	verify(balanced>=285,"teams within a few points of the same 전투력 in nearly every situation (%d/300)"%balanced)
	verify(lowest<12 and highest>70,"average 전투력 from small to large fights (%.1f-%.1f)"%[lowest,highest])
	verify(uneven>100 and labels.keys().any(func(k):return k.ends_with("수적 열세")) and labels.keys().any(func(k):return k.contains("난전")),"teams of different sizes but equal power; outnumbered and brawl situations appear")
	var hero: int=PredictionRules.types_of_tier(4)[0];var commons: Array=PredictionRules.types_of_tier(1)
	var rares: Array=PredictionRules.item_pool(&"rare")
	verify(is_equal_approx(PredictionRules.unit_power(hero,[rares[0],rares[1]]),10) and is_equal_approx(PredictionRules.team_power({"types":[commons[0],commons[1],commons[2]],"items":[[],[],[]]}),10.5),"전투력: a hero with two rare items is 10, three common units 10.5")
	var demo:=PredictionState.new();demo.teams.assign([{"team":0,"types":[hero],"items":[[String(rares[0]),String(rares[1])]]},{"team":1,"types":[commons[0],commons[1]],"items":[[],[]]}])
	var placed: Array[Dictionary]=PredictionRules.placements(demo,rng)
	verify(placed[0].has("combat_stats") and placed[0].combat_stats.items.size()==2 and not placed[1].has("combat_stats"),"units carry their items into the battle")
## 0.84.5 balance: 소형 위성 damage and its ult-to-gauge refill, 마법사 블랙홀, 암살자.
func balance_0845(tree: SceneTree) -> void:
	verify(is_equal_approx(UnitStatTable.spec(2,&"ult").ratio,.04) and is_equal_approx(UnitStatTable.spec(2,&"ult").base,4.0) and is_equal_approx(UnitStatTable.spec(2,&"basic").ratio,1.0),"마법사 블랙홀 -20% (basic unchanged)")
	verify(is_equal_approx(UnitBalance.damage(CharacterCatalog.all()[3]),.88*UnitBalance.tier(CharacterCatalog.all()[3])) and is_equal_approx(UnitBalance.damage(CharacterCatalog.all()[15]),.8*.88*.95*UnitBalance.tier(CharacterCatalog.all()[15])),"암살자 ×0.88, 소형 위성 ×0.8 damage")
	var b:=duel(tree,[[15,0,Vector2(300,400)],[18,1,Vector2(420,400)]])
	step(b,.05)
	var sat: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1]
	var out:=DamageOutcome.new();out.hp_damage=60
	sat.ultimate_gauge=0;CharacterCombat.after_hit(sat,foe,out,{"dmg":&"basic"});var plain: float=sat.ultimate_gauge
	sat.ultimate_gauge=0;CharacterCombat.after_hit(sat,foe,out,{"dmg":&"ult"});var from_ult: float=sat.ultimate_gauge
	verify(plain>0 and is_equal_approx(from_ult,plain*float(UnitBalance.ULT_SELF_CHARGE[15])),"소형 위성: its ultimate damage charges the gauge at only 5%")
	b.queue_free()

## 팽이 (43) and 바운티 헌터 (44), 0.85.0.
func top_and_bounty(tree: SceneTree) -> void:
	verify(UnitStatTable.spec(43,&"basic").tags.has(&"melee") and UnitStatTable.spec(43,&"basic").tags.has(&"dot") and UnitStatTable.spec(43,&"basic").tags.has(&"wind"),"팽이: melee · over time · wind")
	var b:=duel(tree,[[43,0,Vector2(200,400)],[4,1,Vector2(560,400)]])
	step(b,.05)
	var top: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1]
	foe.move_speed=0;foe.combat.cooldown=1000;foe.parry_cooldown=1000;foe.defense_cooldown=1000;foe.evade_remaining=0
	top.set_state("topAngle",0.0);var hp: float=foe.current_hp;var bounced: bool=false;var moved: float=0;var last: Vector2=top.position
	for i in range(60*10):
		step(b,1.0/60);moved+=top.position.distance_to(last);last=top.position
		if b.combat_event_counts.get(&"top_bounce",0)>0 and foe.current_hp<hp:bounced=true
	verify(foe.current_hp<hp and b.combat_event_counts.get(&"top_hit",0)>=2 and bounced and moved>1200,"팽이 keeps spinning forward, bouncing, and hits the enemies it touches")
	var base_rate: float=top.ability.movement_rate(top);top.set_state("topBoost",5.0)
	verify(top.ability.movement_rate(top)>base_rate*1.5,"폭주 회전 speeds the top up")
	b.queue_free()
	b=duel(tree,[[44,0,Vector2(200,400)],[4,1,Vector2(500,300)],[0,1,Vector2(520,520)],[1,1,Vector2(600,420)]])
	step(b,.05)
	var hunter: BattleUnit=b.units[0]
	var marked: Array=b.units.filter(func(v):return v.character_specific_state.has("bountyBy"))
	verify(marked.size()==2 and marked.all(func(v):return v.team==1),"현상금 on two random enemies at the start")
	var m: BattleUnit=marked[0]
	verify(is_equal_approx(ElementEffects.taken(m),1.05),"a bountied enemy takes 5% more damage")
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.move_speed=0;u.evade_remaining=0
	hunter.combat.cooldown=0;hunter.combat.aim_angle=0;var shots: int=0
	for i in range(6):hunter.ability.release_basic(hunter);shots+=1
	verify(int(hunter.state_value("rounds"))==0 and hunter.state_value("reloadRemaining")>0 and b.projectiles.filter(func(p):return p.kind=="deagle").size()==6,"six Desert Eagle rounds, then a reload")
	var hp2: float=marked[1].current_hp;hunter.ultimate_gauge=100
	verify(hunter.ultimate.request(hunter,marked[1]),"the hunter starts its ultimate")
	step(b,1.0)
	verify(marked[1].current_hp<hp2 and marked[1].state_value("rootedUntil")>b.clock.elapsed+3,"현상금 집행 hits every bountied enemy and roots them for 5 s")
	m.receive_damage(m.current_hp+1,hunter);m.announce_death(hunter);step(b,.1)
	verify(int(hunter.state_value("bountyGold"))==100 and b.combat_event_counts.get(&"bounty_paid",0)==1,"a fallen bounty pays 100 gold")
	b.queue_free()

## 0.86.0: tank shell speed, mirror 6 s, UFC ring nerf, flamethrower throws at enemies, charmed
## units always walk to the charmer, and the rock-paper-scissors hands are recorded for display.
func fixes_0860(tree: SceneTree) -> void:
	verify(is_equal_approx(UnitStatTable.spec(9,&"ring").ratio,.49) and is_equal_approx(UnitStatTable.spec(9,&"ring").base,7.0),"UFC 링 줄 충돌 -30%")
	var b:=duel(tree,[[18,0,Vector2(200,400)],[21,1,Vector2(520,400)],[32,0,Vector2(200,600)],[0,1,Vector2(560,640)],[4,1,Vector2(640,700)]])
	step(b,.05)
	var tank: BattleUnit=b.units[0];var mirror: BattleUnit=b.units[1];var flame: BattleUnit=b.units[2]
	var before: int=b.projectiles.size();tank.facing=0;tank.ability.release_basic(tank)
	var shells: Array=b.projectiles.slice(before).filter(func(p):return p.kind=="tankShell")
	verify(not shells.is_empty() and shells[0].velocity.length()>=1200,"tank shells fly about twice as fast")
	mirror.ability.release_ultimate(mirror,{},0)
	verify(is_equal_approx(mirror.state_value("mirrorReflectTime"),7.0),"금간 거울 reflects for 7 s")
	var aim: Vector2=flame.ability.ultimate_point(flame,flame.position)
	verify(aim.distance_to(Vector2(600,670))<90 and flame.position.distance_to(aim)<=FlameRef2.PATCH_REACH+1,"화염방사기 throws its bottles at the enemy group within the longer reach")
	b.queue_free()
	# 매혹: a charmed unit under a projectile threat still walks to its charmer.
	b=duel(tree,[[37,0,Vector2(200,400)],[0,1,Vector2(500,400)],[1,0,Vector2(500,700)]])
	step(b,.05)
	var whisperer: BattleUnit=b.units[0];var victim: BattleUnit=b.units[1]
	victim.set_state("charmTime",3.0);victim.character_specific_state["charmBy"]=whisperer.actor_id()
	var gap: float=victim.position.distance_to(whisperer.position)
	b.units[2].combat.aim_angle=-PI*.5;b.units[2].ability.release_basic(b.units[2])
	step(b,.6)
	verify(victim.position.distance_to(whisperer.position)<gap-12,"a charmed unit keeps walking to the charmer even with a projectile coming")
	b.queue_free()
	b=duel(tree,[[8,0,Vector2(300,400)],[0,1,Vector2(360,400)]])
	step(b,.05)
	verify(CharacterLifecycle.begin_duel(b.units[0],b.units[1]),"a rock-paper-scissors duel starts")
	step(b,1.8)
	var d: Dictionary=b.units[0].duel if not b.units[0].duel.is_empty() else {}
	verify(d.has("ms") and d.has("ts") and int(d.ms) in [0,1,2],"both hands are recorded for the duel display")
	b.queue_free()

## 0.86.1: 인형술사 control lasts 10 s and its thread cuts the controlled unit; 석궁 / 팽이 nerfs.
func puppet_0861(tree: SceneTree) -> void:
	verify(is_equal_approx(UnitBalance.damage(CharacterCatalog.all()[34]),.85*UnitBalance.tier(CharacterCatalog.all()[34])) and is_equal_approx(UnitBalance.hp(CharacterCatalog.all()[43]),.82*1.08*UnitBalance.tier(CharacterCatalog.all()[43])),"석궁 damage ×0.85, 팽이 HP ×0.82")
	var b:=duel(tree,[[25,0,Vector2(200,400)],[0,1,Vector2(420,400)],[4,1,Vector2(600,600)]])
	step(b,.05)
	var puppet: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1]
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.move_speed=0;u.evade_remaining=0
	verify(CharacterLifecycle.control(foe,puppet,PuppetRef.CONTROL_TIME) and is_equal_approx(float(foe.puppet_control.remaining),10.0),"the control thread holds an enemy for 10 s")
	var hp: float=foe.current_hp;step(b,1.6)
	verify(foe.current_hp<hp and b.combat_event_counts.get(&"puppet_cut",0)>=3 and not foe.puppet_control.is_empty(),"the controlled unit takes magic damage every 0.5 s while held")
	b.queue_free()

## 금단의 연구원 (45), 0.87.0.
func researcher(tree: SceneTree) -> void:
	var b:=duel(tree,[[45,0,Vector2(200,400)],[0,0,Vector2(240,560)],[4,1,Vector2(420,400)],[0,1,Vector2(470,470)],[1,1,Vector2(520,380)]])
	step(b,.05)
	var r: BattleUnit=b.units[0];var ally: BattleUnit=b.units[1];var foe: BattleUnit=b.units[2]
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.move_speed=0;u.evade_remaining=0
	ally.current_hp=ally.max_hp*.4;var hp: float=ally.current_hp
	r.ability.release_basic(r);step(b,.6)
	verify(ally.current_hp>hp and ally.shield_hp>0 and b.combat_event_counts.get(&"boost_drug",0)==1,"증폭 약물 heals and shields the most hurt ally")
	r.combat.aim_angle=0;r.ability.release_basic(r);step(b,.6)
	verify(b.units.any(func(v):return v.team==1 and v.state_value("suppressTime")>0 and v.state_value("slowTime")>0) and b.combat_event_counts.get(&"suppress_drug",0)>=1,"억제 약물 slows the enemy's attacks and movement")
	verify(is_equal_approx(ElementEffects.attack_speed(b.units.filter(func(v):return v.state_value("suppressTime")>0)[0]),.7),"억제 약물: attack speed ×0.7")
	r.ultimate_gauge=100
	verify(r.ultimate.request(r,foe),"the researcher throws the drug bomb")
	var burst: bool=false
	for i in range(60*4):
		step(b,1.0/60)
		if b.combat_event_counts.get(&"drug_bomb_burst",0)>0:burst=true;break
	var mad: Array=b.units.filter(func(v):return v.state_value("frenzyTime")>0)
	verify(burst and not mad.is_empty() and mad.all(func(v):return v.original_team==1 and v.stance==CombatStance.RUSH and v.team!=1),"the bomb bursts as it lands and drives the enemies it hits into 광란")
	var m: BattleUnit=mad[0];var mates: Array=b.units.filter(func(v):return v!=m and v.alive and v.team==1)
	if not mates.is_empty():verify(m.target_selector.select_target(m,b.units).team==1,"a frenzied unit goes for its own side first")
	verify(not b.units.filter(func(v):return v!=m and v.alive and v.original_team==1 and v.state_value("frenzyTime")<=0).any(func(v):return v.enemies(false).has(m)),"its (calm) allies do not target it back")
	verify(ElementEffects.taken(m)>=1.149 and m.team_color()==b.units[2].team_color(),"광란 +15% damage taken; it keeps its side's colour")
	step(b,6.2)
	verify(m.state_value("frenzyTime")<=0 and m.team==1 and m.stance!=CombatStance.RUSH or not m.alive,"광란 ends after 6 s and the unit returns to its side")
	b.queue_free()

const PuppetRef=preload("res://scripts/abilities/puppet_ability.gd")
const FlameRef2=preload("res://scripts/abilities/flamethrower_ability.gd")
const SantaRef=preload("res://scripts/abilities/santa_ability.gd")
const FlameRef=preload("res://scripts/abilities/flame_blade_ability.gd")
## 역병 (38) and 빙하 골렘 (39), 0.79.0.
func plague_and_golem(tree: SceneTree) -> void:
	var b:=duel(tree,[[38,0,Vector2(200,400)],[4,1,Vector2(280,400)],[0,1,Vector2(740,740)]])
	step(b,.05)
	var pl: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1];var far: BattleUnit=b.units[2]
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.move_speed=0;u.evade_remaining=0
	var hp: float=foe.current_hp
	b.damage_resolver.resolve(pl,foe,10,{"dmg":&"basic","critical":false,"transcendent":true})
	var plain: float=hp-foe.current_hp
	foe.set_state("poisonStacks",5);hp=foe.current_hp
	b.damage_resolver.resolve(pl,foe,10,{"dmg":&"basic","critical":false,"transcendent":true})
	verify(hp-foe.current_hp>plain+1,"역병: the staff hits harder per poison stack on the target")
	foe.set_state("poisonStacks",0);var hp_near: float=foe.current_hp;var hp_far: float=far.current_hp
	pl.ability.release_ultimate(pl,{},0);step(b,1.1)
	verify(foe.current_hp<hp_near and far.current_hp<hp_far and pl.state_value("fogTime")>0,"the plague fog hurts every enemy anywhere on the map")
	verify(UnitStatTable.spec(38,&"ult").tags.has(&"poison") and UnitStatTable.spec(38,&"ult").tags.has(&"dark") and UnitStatTable.spec(38,&"ult").kind==&"magic","fog: magic · dark · poison · area · over time")
	step(b,PlagueRef.FOG_TIME)
	verify(pl.state_value("fogTime")<=0,"the fog lifts after 5 s")
	b.queue_free()
	b=duel(tree,[[39,0,Vector2(300,400)],[4,1,Vector2(380,400)],[0,1,Vector2(700,400)]])
	step(b,.05)
	var golem: BattleUnit=b.units[0];foe=b.units[1];far=b.units[2]
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.move_speed=0;u.evade_remaining=0
	hp=foe.current_hp;step(b,1.1)
	verify(foe.current_hp<hp and foe.state_value("frostStacks")>=1 and far.state_value("frostStacks")==0,"빙하 골렘's cold hurts nearby enemies and adds a sure frost stack")
	hp=foe.current_hp;golem.combat.aim_angle=0;golem.ability.release_basic(golem)
	verify(foe.current_hp<hp and foe.state_value("slowTime")>0,"the ground slam hurts and slows")
	golem.ultimate_gauge=100
	verify(golem.ultimate.request(golem,foe),"the golem starts charging")
	step(b,GolemRef.CHARGE_TIME-.6)
	verify(foe.state_value("frozenTime")<=0 and golem.state_value("golemCharge")>0,"no burst while the vapour is gathering")
	foe.set_state("frostStacks",0);hp=foe.current_hp;step(b,1.2)
	verify(foe.current_hp<hp and foe.state_value("frozenTime")>0,"after 4 s the burst hits and freezes at once")
	b.queue_free()
	# 증기 폭발 starts: slowed 4 s, or stunned 4 s if already slowed; drawn in; damage + defense.
	b=duel(tree,[[39,0,Vector2(300,400)],[4,1,Vector2(440,400)],[4,1,Vector2(300,530)]])
	golem=b.units[0];var slowed: BattleUnit=b.units[1];var fresh: BattleUnit=b.units[2]
	for v in [slowed,fresh]:v.combat.cooldown=99
	slowed.set_state("slowTime",1.0);var gap: float=slowed.position.distance_to(golem.position)
	var gc: Dictionary={};golem.ability.release_ultimate(golem,gc,1.0/60)
	verify(slowed.stun_remaining>3.9 and fresh.stun_remaining<=0 and fresh.state_value("slowTime")>3.9,"증기 폭발: 둔화 4초, already slowed → 기절 4초")
	for i in range(60):golem.ability.release_ultimate(golem,gc,1.0/60)
	verify(slowed.position.distance_to(golem.position)<gap-20,"…and the vapour draws them in (%.0f → %.0f)"%[gap,slowed.position.distance_to(golem.position)])
	var gs: UnitCombatStats=golem.combat_stats;var base_blast: float=GolemRef.blast_damage(golem);gs.physical_defense+=10;gs.magic_defense+=5
	verify(is_equal_approx(GolemRef.blast_damage(golem)-base_blast,15*GolemRef.DEFENSE_DAMAGE),"…the blast grows with 물리 · 마법 방어력")
	b.queue_free()
	verify(is_equal_approx(float(UnitBalance.ULT_SELF_CHARGE[15]),.05) and float(UnitBalance.ULT_SELF_CHARGE[15])<UnitBalance.ULT_DAMAGE_CHARGE*.2,"소형 위성: its salvo barely charges its gauge")

const PlagueRef=preload("res://scripts/abilities/plague_ability.gd")
const GolemRef=preload("res://scripts/abilities/golem_ability.gd")
## 앵무새 (36) and 속삭이는 자 (37), 0.78.0.
func parrot_and_whisperer(tree: SceneTree) -> void:
	# 깃털 세례: five feathers fanned out.
	var b:=duel(tree,[[36,0,Vector2(200,400)],[33,1,Vector2(420,400)],[0,1,Vector2(560,250)],[24,1,Vector2(520,620)]])
	step(b,.05)
	var parrot: BattleUnit=b.units[0];var griffin: BattleUnit=b.units[1]
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000
	for u in b.units.slice(1):u.move_speed=0
	var before: int=b.projectiles.size();parrot.combat.aim_angle=0;parrot.ability.release_basic(parrot)
	var feathers: Array=b.projectiles.slice(before).filter(func(p):return p.kind=="feather")
	var spread: float=feathers.map(func(p):return p.velocity.angle()).max()-feathers.map(func(p):return p.velocity.angle()).min()
	verify(feathers.size()==5 and spread>.5,"앵무새 fans out five feathers")
	verify(UnitStatTable.spec(36,&"basic").tags.has(&"wind") and UnitStatTable.spec(36,&"basic").kind==&"physical","feathers are physical · wind · projectile")
	# 흉내: the nearest enemy loses 50 gauge and the parrot casts its ultimate.
	verify(parrot.ability.mimic_source(parrot)==griffin,"the nearest enemy is the one copied")
	griffin.ultimate_gauge=80;parrot.ultimate_gauge=100
	verify(parrot.ultimate.request(parrot,griffin),"the parrot starts its ultimate")
	var hp: float=griffin.current_hp+b.units[2].current_hp
	for i in range(60*2):
		step(b,1.0/60);griffin.ultimate_gauge=minf(griffin.ultimate_gauge,30)
		if parrot.character_specific_state.has("mimicType"):break
	verify(int(parrot.state_value("mimicType"))==33 and griffin.ultimate_gauge<=30.0001,"the parrot drains 50 gauge and copies the griffin's ultimate")
	verify(UnitStatTable.spec_type(parrot,&"ult")==33 and UnitStatTable.spec_type(parrot,&"basic")==36,"while copying, ultimate damage follows the copied unit's table")
	step(b,1.5)
	verify(griffin.current_hp+b.units[2].current_hp<hp,"the copied ultimate hits")
	verify(StatusCatalog.collect(parrot).any(func(r):return r.key==&"mimic"),"흉내 shows in the parrot's 상태이상")
	step(b,ParrotRef.MIMIC_TIME+.5)
	verify(not parrot.character_specific_state.has("mimicType"),"the copy wears off")
	b.queue_free()
	# A next-basic ultimate (탱크) arms the parrot's next basic attack with the tank's flame shell.
	b=duel(tree,[[36,0,Vector2(200,400)],[18,1,Vector2(450,400)]])
	step(b,.05)
	parrot=b.units[0];var tank: BattleUnit=b.units[1]
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.move_speed=0
	tank.ultimate_gauge=10;parrot.ultimate_gauge=100;parrot.ultimate.request(parrot,tank)
	for i in range(60):
		step(b,1.0/60);tank.combat.cooldown=1000
		if parrot.character_specific_state.has("mimicBasic"):break
	verify(int(parrot.state_value("mimicBasic"))==18 and tank.ultimate_gauge<1,"even an empty gauge can be stolen; the tank's ultimate arms the parrot's next basic")
	var shot_from: int=b.projectiles.size();parrot.combat.aim_angle=0;parrot.ability.release_basic(parrot)
	var shells: int=b.projectiles.slice(shot_from).filter(func(p):return p.kind=="tankShell").size()
	parrot.ability.after_recovery(parrot)
	verify(shells>0 and not parrot.character_specific_state.has("mimicBasic"),"the next basic attack is the tank's shell, then the parrot is back to feathers")
	b.queue_free()
	# 속삭이는 자: the third needle hit bursts for 5% of max HP.
	b=duel(tree,[[37,0,Vector2(200,400)],[4,1,Vector2(400,400)],[0,1,Vector2(520,400)]])
	step(b,.05)
	var w: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1];var back: BattleUnit=b.units[2]
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.evade_remaining=0
	for u in b.units.slice(1):u.move_speed=0
	for i in range(2):b.damage_resolver.resolve(w,foe,5,{"dmg":&"basic","critical":false,"transcendent":true})
	verify(int(foe.state_value("whisperStacks"))==2 and StatusCatalog.collect(foe).any(func(r):return r.key==&"whisper"),"needles stack 속삭임 (shown in 상태이상)")
	var hp_before: float=foe.current_hp
	b.damage_resolver.resolve(w,foe,5,{"dmg":&"basic","critical":false,"transcendent":true})
	verify(int(foe.state_value("whisperStacks"))==0 and hp_before-foe.current_hp>=foe.max_hp*.05*.5,"the third stack bursts for extra damage (max HP 5%)")
	# 하트: pierces and charms every enemy it hurts.
	foe.move_speed=100;back.move_speed=100;w.move_speed=0
	w.ability.release_ultimate(w,{"angle":0.0},0)
	for i in range(60):
		step(b,1.0/60)
		if back.state_value("charmTime")>0:break
	verify(foe.state_value("charmTime")>0 and back.state_value("charmTime")>0,"the heart flies through and charms both enemies")
	foe.combat.cooldown=0
	verify(not foe.combat.can_start(foe,w),"a charmed unit cannot attack")
	var gap: float=foe.position.distance_to(w.position);step(b,1.0)
	verify(foe.position.distance_to(w.position)<gap-10 and foe.brain.movement_override=="charmed","a charmed unit walks slowly toward the whisperer")
	verify(StatusCatalog.collect(foe).any(func(r):return r.key==&"charm"),"매혹 shows in the unit's 상태이상")
	step(b,WhispererRef.CHARM_TIME)
	verify(foe.state_value("charmTime")<=0,"매혹 ends after 5 s")
	b.queue_free()

const ParrotRef=preload("res://scripts/abilities/parrot_ability.gd")
const WhispererRef=preload("res://scripts/abilities/whisperer_ability.gd")
## 0.75.0 balance layer: tier and per-unit HP/damage multipliers on the source values.
func balance_layer(_tree: SceneTree) -> void:
	var all: Dictionary=CharacterCatalog.all()
	var stats:=func(t: int) -> UnitCombatStats:return UnitCombatStats.from_table(all[t])
	verify(is_equal_approx(stats.call(14).max_hp,all[14].max_hp) and is_equal_approx(stats.call(14).physical_damage,UnitStatTable.base_physical(14)),"2-token units keep their source stats")
	verify(is_equal_approx(stats.call(12).max_hp,all[12].max_hp*UnitBalance.TIER[4]*400.0/(315.0*1.15)*.85*1.12*1.1) and is_equal_approx(stats.call(3).max_hp,all[3].max_hp*UnitBalance.TIER[0]) and is_equal_approx(UnitBalance.TIER[0],.95*.95) and is_equal_approx(UnitBalance.TIER[2],1.05*1.05) and is_equal_approx(UnitBalance.TIER[3],1.1*1.15*1.1) and is_equal_approx(UnitBalance.TIER[4],1.15*1.2*1.4),"tier multiplier (0.99.5 + 0.99.6): 일반 -5%, 희귀 +5%, 영웅 +15% then +10%, 전설 +20% then +40%")
	verify(UnitBalance.max_hp(all[27])==floorf(150*UnitBalance.TIER[4]*2.464+.5) and is_equal_approx(stats.call(27).physical_damage,UnitStatTable.base_physical(27)*UnitBalance.TIER[4]*1.736),"기관사: tier and its own correction stack")
	verify(is_equal_approx(stats.call(0).max_hp,all[0].max_hp*UnitBalance.TIER[0]*.9) and is_equal_approx(stats.call(13).physical_damage,UnitStatTable.base_physical(13)*.88),"strong cheap units are toned down")
	verify(is_equal_approx(stats.call(33).max_hp,all[33].max_hp*UnitBalance.TIER[3]*1.2*1.1) and is_equal_approx(stats.call(33).magic_damage,UnitStatTable.base_magic(33)*UnitBalance.TIER[3]*.8*1.1),"그리핀: more HP, less damage (0.76.0)")
	verify(is_equal_approx(stats.call(35).physical_damage,UnitStatTable.base_physical(35)*UnitBalance.TIER[1]*.8*.92),"슬라임: base damage ×0.8 (0.77.0)")
	verify(is_equal_approx(UnitStatTable.spec(17,&"ult").ratio,3.0) and is_equal_approx(UnitStatTable.spec(35,&"ult").ratio,.9),"히어로 · 슬라임 ultimates hit softer (0.76.0)")
	var setup:=CustomBattleSetup.new();setup.add(27,0,Vector2(200,400))
	verify(is_equal_approx(setup.placements()[0].combat_stats.max_hp,UnitBalance.max_hp(all[27])),"custom battles use the balanced stats")
	UnitBalance.enabled=false
	verify(is_equal_approx(stats.call(27).max_hp,all[27].max_hp),"the layer can be switched off for source-parity tests")
	UnitBalance.enabled=true

## 0.74.0: no standoff against a stunned enemy; 그리핀 dashes to travel when nothing is in reach.
func stun_rush_and_travel(tree: SceneTree) -> void:
	var first_swing:=func(stunned: bool) -> float:
		var b:=duel(tree,[[17,0,Vector2(250,400)],[0,1,Vector2(520,400)]],9)
		step(b,.05)
		var hero: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1]
		foe.move_speed=0;foe.combat.cooldown=1000;foe.parry_cooldown=1000;foe.defense_cooldown=1000
		var t: float=-1
		for i in range(60*8):
			if stunned:foe.stun_remaining=1.0
			step(b,1.0/60)
			if hero.combat.attacks_started>0:t=i/60.0;break
		var calm: bool=hero.brain.defensive(hero)
		b.queue_free()
		return t if not stunned or not calm else -2.0
	var slow: float=first_swing.call(false);var fast: float=first_swing.call(true)
	verify(fast>=0 and fast<2.0 and (slow<0 or fast<slow),"a standoff unit rushes a stunned enemy (first swing %.2fs vs %.2fs)"%[fast,slow])
	var b:=duel(tree,[[33,0,Vector2(100,400)],[4,1,Vector2(720,400)]])
	step(b,.05)
	var griffin: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1]
	foe.move_speed=0;foe.combat.cooldown=1000
	var d0: float=griffin.position.distance_to(foe.position)
	verify(griffin.ability.travel_attack(griffin,foe),"griffin: no enemy in reach → the basic attack is used to travel")
	for i in range(60*4):
		step(b,1.0/60)
		if griffin.position.distance_to(foe.position)<griffin.data.attack_range:break
	verify(griffin.position.distance_to(foe.position)<minf(d0-200,griffin.data.attack_range),"griffin dashes across the field toward a far enemy")
	verify(not griffin.ability.travel_attack(griffin,foe),"within reach the dash is an ordinary attack again")
	b.queue_free()

const SlimeAbilityRef=preload("res://scripts/abilities/slime_ability.gd")
## 슬라임 (35), 0.73.0: splits twice on death, slam slows, the family leaps together (0.75.0: the last split cannot).
func slime_unit(tree: SceneTree) -> void:
	var b:=duel(tree,[[35,0,Vector2(200,400)],[4,1,Vector2(560,400)]])
	step(b,.05)
	var slime: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1]
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000;u.move_speed=0
	var full_hp: float=slime.max_hp;var full_damage: float=slime.combat_stats.physical_damage
	var slimes:=func():return b.units.filter(func(u):return u.alive and u.data.type_id==35)
	var F: float=SlimeAbilityRef.SPLIT_FACTOR;var H: float=SlimeAbilityRef.SPLIT_HP
	b.damage_resolver.resolve(foe,slime,9999,{"critical":false,"transcendent":true});step(b,1.0/60)
	verify(slime.alive and is_equal_approx(slime.max_hp,full_hp*H) and is_equal_approx(slime.combat_stats.physical_damage,full_damage*F) and slimes.call().size()==2,"a lethal blow splits the slime into two weaker slimes (HP %d%%, damage %d%%)"%[roundi(H*100),roundi(F*100)])
	# Family leap: every slime of the family jumps at once and lands on the nearest enemy.
	for s in slimes.call():s.invincible_remaining=0
	var hp: float=foe.current_hp
	slimes.call()[0].ability.release_ultimate(slimes.call()[0],{},0)
	verify(slimes.call().all(func(s):return s.character_specific_state.has("slimeLeap")),"the ultimate makes the whole family leap")
	step(b,.9)
	verify(foe.current_hp<hp and not slimes.call().any(func(s):return s.character_specific_state.has("slimeLeap")),"the slimes land on the enemy")
	for s in slimes.call():s.invincible_remaining=0
	for s in slimes.call():b.damage_resolver.resolve(foe,s,9999,{"critical":false,"transcendent":true})
	step(b,1.0/60)
	verify(slimes.call().size()==4 and slimes.call().all(func(s):return is_equal_approx(s.max_hp,full_hp*H*H)),"each slime splits again: four smaller slimes")
	# The last split can no longer use the ultimate, nor joins a family leap.
	verify(slimes.call().all(func(s):return not s.ability.can_cast(s) and not s.ability.can_ultimate(s,foe)),"slimes of the last split cannot use the ultimate")
	slimes.call()[0].ability.release_ultimate(slimes.call()[0],{},0)
	verify(not slimes.call().any(func(s):return s.character_specific_state.has("slimeLeap")),"last-split slimes do not leap")
	var last=slimes.call()[0];last.invincible_remaining=0
	b.damage_resolver.resolve(foe,last,9999,{"critical":false,"transcendent":true});step(b,1.0/60)
	verify(not last.alive and slimes.call().size()==3,"after two splits a slime dies for good")
	verify(b.units.filter(func(u):return u.data.type_id==35).all(func(s):return s.source_member_id.is_empty()) and b.units.filter(func(u):return u.data.type_id==35 and u!=slime).all(func(s):return s.character_specific_state.get("slimeFamily","")==slime.character_specific_state.get("slimeFamily","")),"split slimes are battle-only and share the family")
	b.queue_free()
	# Body slam: knockback and a 2 s slow.
	b=duel(tree,[[35,0,Vector2(200,400)],[8,1,Vector2(320,400)]])
	step(b,.05)
	slime=b.units[0];foe=b.units[1]
	for u in b.units:u.combat.cooldown=1000;u.parry_cooldown=1000;u.defense_cooldown=1000
	foe.position=slime.position+Vector2(40,0);var walk: float=foe.move_speed
	slime.ability.release_basic(slime)
	verify(foe.current_hp<foe.max_hp and foe.knockback_velocity.length()>50 and foe.state_value("slowTime")>0,"the slam damages, knocks back and slows")
	verify(foe.move_speed<walk and StatusCatalog.collect(foe).any(func(r):return r.key==&"slow"),"둔화 slows movement and shows as a status")
	b.queue_free()
func ai_fluid(tree: SceneTree) -> void:
	var b:=duel(tree,[[0,0,Vector2(300,400)],[1,1,Vector2(420,400)]])
	step(b,.05)
	var w: BattleUnit=b.units[0];var a: BattleUnit=b.units[1]
	a.brain.heading=Vector2.RIGHT;a.brain.movement_override=""
	verify(a.brain.flee_rate(a)<.8,"running straight away from a close enemy is slower")
	a.brain.heading=Vector2.LEFT
	verify(is_equal_approx(a.brain.flee_rate(a),1.0),"moving toward the enemy keeps full speed")
	a.brain.heading=Vector2.RIGHT;a.position=Vector2(760,400)
	verify(is_equal_approx(a.brain.flee_rate(a),1.0),"no slowdown far from every enemy")
	# Nobody swung for a while: the unit stops waiting and commits.
	w.combat.cooldown=0;w.threat_response.response.clear();w.brain.commit_until=0;w.brain.disengage_until=0;w.brain.return_until=0;w.brain.punish_until=0
	w.brain.next_initiative_at=b.clock.elapsed+30;w.brain.last_action=b.clock.elapsed-30
	w.brain.advance(w,a,1.0/60)
	verify(w.brain.commit_until>b.clock.elapsed and w.brain.mode=="approach","a long lull makes the unit go in")
	b.queue_free()
func fixes_0910(tree: SceneTree) -> void:
	# 가위바위보 마스터: losing its ultimate duel costs it nothing.
	var b:=duel(tree,[[8,0,Vector2(300,400)],[0,1,Vector2(360,400)]])
	step(b,.05)
	var m: BattleUnit=b.units[0];var t: BattleUnit=b.units[1];var hurt: bool=false
	for i in range(30):
		m.duel={};t.duel={};m.current_hp=m.max_hp*.5;t.current_hp=t.max_hp;m.set_state("duelRounds",1.0+i*3)
		var hp: float=m.current_hp
		CharacterLifecycle.begin_duel(m,t,true)
		for k in range(12):CharacterLifecycle.advance_duel(m,.15)
		if m.current_hp<hp-.01:hurt=true
	verify(not hurt,"가위바위보 ultimate duel: the master never loses HP")
	b.queue_free()
	# 광신도: the saint gains CHARGE gauge per cast.
	verify(load("res://scripts/abilities/fanatic_ability.gd").CHARGE>=35,"광신도 ultimate charges the saint by 35")
	# 슬라임 splits in 전투 예측 too (placements carry no combat stats there).
	var st:=PredictionState.new();st.teams=[{"team":0,"types":[35]},{"team":1,"types":[0]}]
	var mgr:=BattleManager.new();mgr.auto_start=false;mgr.common_combat_enabled=true;mgr.full_characters_enabled=true;tree.root.add_child(mgr)
	var rng:=RandomNumberGenerator.new();rng.seed=4
	mgr.start_battle(PredictionRules.placements(st,rng),4,PredictionRules.map_for(st));mgr.set_physics_process(false)
	var slime: BattleUnit=mgr.units.filter(func(u):return u.data.type_id==35)[0]
	verify(slime.combat_stats==null,"prediction units start without combat stats")
	verify(CharacterLifecycle.intercept_lethal(slime,slime.current_hp+10),"a prediction slime splits instead of dying")
	step(mgr,.1)
	verify(mgr.units.filter(func(u):return u.data.type_id==35 and u.alive).size()==2,"the split slime appears")
	mgr.queue_free()
	# 사각 정원 · 소/중/대
	verify(ArenaMap.label(ArenaMap.SMALL)=="사각 정원 · 소" and ArenaMap.label(ArenaMap.LARGE)=="사각 정원 · 대","map names")
	var big:=BattleManager.new();big.auto_start=false;big.custom_mode=true;tree.root.add_child(big)
	var setup:=CustomBattleSetup.new();setup.add(0,0,Vector2(700,700));setup.add(0,1,Vector2(100,100))
	big.start_battle(setup.placements(),3,ArenaMap.LARGE);big.set_physics_process(false)
	verify(is_equal_approx(ArenaMap.side,1400) and big.units[0].position.distance_to(Vector2(1225,1225))<1,"a large map scales placements to 1400 units")
	verify(MovementController.clamp_position(Vector2(1390,1390)).x>1300,"units can stand past the old 800 edge on a large map")
	big.queue_free()
	var small:=duel(tree,[[0,0,Vector2(200,400)],[0,1,Vector2(600,400)]])
	verify(is_equal_approx(ArenaMap.side,800) and MovementController.clamp_position(Vector2(1000,1000)).x<=772,"the next battle is back on the small map")
	small.queue_free()
	# A big map keeps characters at their size: the camera travels instead of shrinking the view.
	var cam:=ArenaCameraController.new();cam.side=1400;cam.reset()
	cam.set_framing([{"position":Vector2(100,100)},{"position":Vector2(1300,1300)}])
	for i in range(240):cam.advance(1.0/60)
	verify(cam.zoom>=ArenaCameraController.BIG_MIN_ZOOM-.001 and cam.center.x>0 and cam.center.x<1400,"big map camera keeps units near full size and stays over the map")
	cam.set_framing([{"position":Vector2(1250,1250)}])
	for i in range(300):cam.advance(1.0/60)
	verify(cam.center.distance_to(Vector2(1250,1250))<300,"the camera follows the fight across the big map")
	# Per-map battle view (characters ×1 / ×0.85 / ×0.73) and pinch limit; 준비 시간 zoom and pan.
	var board:=CustomBattleBoard.new();board.setup=CustomBattleSetup.new();board.size=Vector2(400,400);tree.root.add_child(board)
	verify(is_equal_approx(board.view_side(),800) and board.edit_zoom==1,"placing view starts on the whole board")
	board.edit_zoom_by(2,Vector2(400,400))
	verify(is_equal_approx(board.edit_zoom,2) and board.logical_point(Vector2(200,200)).distance_to(Vector2(400,400))<1 and board.logical_point(Vector2(0,0)).distance_to(Vector2(200,200))<1,"pinching the placing view zooms around the fingers and taps land where they are drawn")
	board.edit_pan_by(Vector2(100,0))
	verify(board.logical_point(Vector2(200,200)).x<400,"dragging the zoomed placing view pans it")
	board.setup.map=ArenaMap.LARGE
	verify(board.edit_zoom_max()>3,"a large garden may be zoomed in further while placing")
	var lb:=BattleManager.new();lb.auto_start=false;lb.custom_mode=true;board.add_child(lb)
	var ls:=CustomBattleSetup.new();ls.add(0,0,Vector2(300,400));ls.add(0,1,Vector2(500,400))
	lb.start_battle(ls.placements(),5,ArenaMap.LARGE);lb.set_physics_process(false);board.battle=lb;board.editing=false;board._process(.016)
	verify(is_equal_approx(board.view_side(),ArenaMap.VIEWS[ArenaMap.LARGE]) and ArenaMap.VIEWS[ArenaMap.LARGE]>ArenaMap.VIEWS[ArenaMap.SMALL],"a large map shows more of itself in battle (smaller characters)")
	verify(board._zoomable() and is_equal_approx(board.presentation.camera.user_zoom_max,ArenaMap.ZOOMS[ArenaMap.LARGE]),"pinch zoom works in battle, limited by the map")
	board.queue_free()
	verify(ArenaMap.for_units(6)==ArenaMap.SMALL and ArenaMap.for_units(12)==ArenaMap.MEDIUM and ArenaMap.for_units(24)==ArenaMap.LARGE,"prediction map grows with the crowd")
	# The unit sheet keeps drags to itself (the list behind it does not scroll).
	var host:=Control.new();tree.root.add_child(host)
	var sheet=UnitInfoSheet.open(host,0,null,null,null)
	verify(sheet.is_in_group(DragScroll.MODAL),"unit sheet is a drag-scroll modal")
	sheet.queue_free();host.queue_free()
func fumble(tree: SceneTree) -> void:
	# 놓침: the weapon flies off; no basic attack or ultimate until it is picked up again.
	var b:=duel(tree,[[0,0,Vector2(300,400)],[35,1,Vector2(400,400)],[46,1,Vector2(560,400)]])
	step(b,.05)
	var w: BattleUnit=b.units[0];var slime: BattleUnit=b.units[1];var f: BattleUnit=b.units[2]
	verify(WeaponDrop.holds_weapon(w) and not WeaponDrop.holds_weapon(slime) and not WeaponDrop.holds_weapon(f),"only units holding a weapon can lose it")
	verify(not WeaponDrop.drop(slime),"a unit without a weapon is never disarmed")
	w.combat.cooldown=0;w.ultimate_gauge=100
	verify(WeaponDrop.drop(w,f) and not w.lost_sword.is_empty(),"놓침 knocks the weapon away")
	verify(not w.combat.can_start(w,slime) and not w.ultimate.request(w,slime),"no basic attack and no ultimate while the weapon is lost")
	verify(StatusCatalog.collect(w).any(func(e):return e.key==&"disarmed"),"놓침 shows in the status list")
	step(b,.7)
	var spot: Vector2=CharacterPersistence.vector(w.lost_sword.point)
	verify(spot.distance_to(Vector2(300,400))>150,"the weapon lands away from the unit")
	var before: float=w.position.distance_to(spot)
	step(b,.5)
	verify(w.position.distance_to(spot)<before-20 or w.lost_sword.is_empty(),"the disarmed unit heads for its weapon first")
	for i in range(60*6):
		step(b,1.0/60)
		if w.lost_sword.is_empty():break
	verify(w.lost_sword.is_empty(),"standing on the weapon picks it up again")
	b.queue_free()
	# 놓침 (test unit): its gauge fills fast; the ultimate disarms every enemy holding a weapon.
	var c:=duel(tree,[[46,0,Vector2(400,400)],[0,1,Vector2(520,330)],[1,1,Vector2(560,470)],[35,1,Vector2(520,520)]])
	step(c,.05)
	var t: BattleUnit=c.units[0]
	verify(t.ability.charge_rate(t)>=5,"the test unit's ultimate charges very fast")
	t.ultimate_gauge=100
	verify(t.ultimate.request(t,c.units[1]),"the test unit casts its ultimate")
	step(c,.6)
	verify(not c.units[1].lost_sword.is_empty() and not c.units[2].lost_sword.is_empty() and c.units[3].lost_sword.is_empty(),"its ultimate disarms every enemy with a weapon, and only those")
	c.queue_free()
	# The test unit stays out of the tower, recruiting and 전투 예측.
	verify(not 46 in CharacterCatalog.playable() and CharacterCatalog.playable().size()==89,"test unit is not playable outside custom battles")
	var seen: bool=false
	for seed in range(40):
		var r:=RandomNumberGenerator.new();r.seed=seed
		var st: PredictionState=PredictionRules.create(r)
		if st!=null and st.teams.any(func(team):return 46 in team.types):seen=true
	verify(not seen,"전투 예측 never picks the test unit")
## A custom battle whose units carry items: rows of [type, team, position, [item kinds]].
func gear_duel(tree: SceneTree,rows: Array,seed: int=5) -> BattleManager:
	var setup:=CustomBattleSetup.new()
	for row in rows:
		setup.add(row[0],row[1],row[2])
		for kind in row[3]:setup.equip(int(setup.entries.back().id),kind)
	var b:=BattleManager.new();b.auto_start=false;b.custom_mode=true;tree.root.add_child(b)
	b.start_battle(setup.placements(),seed);b.set_physics_process(false)
	return b
func items_0940(tree: SceneTree) -> void:
	# 일반: defenses and range.
	var setup:=CustomBattleSetup.new();setup.add(0,0,Vector2(200,200));var id: int=int(setup.entries[0].id)
	var plain: UnitCombatStats=setup.stats_for(setup.get_entry(id))
	setup.equip(id,&"magicCloak");setup.equip(id,&"sturdyShield")
	var worn: UnitCombatStats=setup.stats_for(setup.get_entry(id))
	verify(is_equal_approx(worn.magic_defense-plain.magic_defense,20) and is_equal_approx(worn.physical_defense-plain.physical_defense,20),"마법 망토 / 튼튼한 방패: +20 defense")
	var b:=gear_duel(tree,[[1,0,Vector2(200,400),[&"scopeLens"]],[1,1,Vector2(600,400),[]]])
	verify(is_equal_approx(b.units[0].data.attack_range,CharacterCatalog.all()[1].attack_range+ItemCatalog.get_item(&"scopeLens").range_bonus) and is_equal_approx(b.units[1].data.attack_range,CharacterCatalog.all()[1].attack_range) and is_equal_approx(CharacterCatalog.all()[1].attack_range,b.units[1].data.attack_range),"망원 렌즈: 사거리 +N (정수) range for its bearer only")
	b.queue_free()
	# 희귀: duelist stacks on one target, vanguard early, elementalist on status targets.
	b=gear_duel(tree,[[0,0,Vector2(200,400),[&"duelistGlove",&"elementTome"]],[0,1,Vector2(300,400),[&"vanguardShield"]],[0,1,Vector2(300,520),[]]])
	var a: BattleUnit=b.units[0];var t1: BattleUnit=b.units[1];var t2: BattleUnit=b.units[2]
	var f: Array=[ItemEffects.outgoing(a,t1,{}),ItemEffects.outgoing(a,t1,{}),ItemEffects.outgoing(a,t1,{}),ItemEffects.outgoing(a,t2,{})]
	verify(is_equal_approx(f[0],1) and is_equal_approx(f[1],1.05) and is_equal_approx(f[2],1.1) and is_equal_approx(f[3],1),"결투가의 장갑: +5% per hit on the same target, reset on a switch")
	for i in range(10):ItemEffects.outgoing(a,t2,{})
	verify(is_equal_approx(ItemEffects.outgoing(a,t2,{}),1.3),"결투가의 장갑 caps at +30%")
	t1.set_state("burnStacks",2);a.set_state("duelTarget","")
	verify(is_equal_approx(ItemEffects.outgoing(a,t1,{}),1.2),"원소술사의 서: +20% against a burning target")
	verify(is_equal_approx(ItemEffects.incoming(t1),.7) and is_equal_approx(ItemEffects.incoming(t2),1),"선봉의 방패: -30% taken at the start")
	b.clock.elapsed=11;verify(is_equal_approx(ItemEffects.incoming(t1),1),"선봉의 방패 ends after 10 s")
	b.queue_free()
	# 영웅: enchanted blade element, overcharge refund, chain ring every third basic hit.
	b=gear_duel(tree,[[0,0,Vector2(200,400),[&"enchantedBlade",&"chainRing"]],[2,0,Vector2(200,560),[&"overchargeCore"]],[0,1,Vector2(320,400),[]],[0,1,Vector2(380,470),[]]])
	var w: BattleUnit=b.units[0];var mage: BattleUnit=b.units[1]
	var spec: Dictionary=ItemEffects.adjust_spec(w,UnitStatTable.spec(0,&"basic"))
	verify(spec.tags.has(&"fire") and not UnitStatTable.spec(0,&"basic").tags.has(&"fire"),"마법 부여 검: a basic hit gains fire (no element of its own)")
	verify(not ItemEffects.adjust_spec(w,UnitStatTable.spec(0,&"ult_slash")).tags.has(&"fire"),"only basic attacks are enchanted")
	mage.ultimate_gauge=0;ItemEffects.after_ultimate(mage);w.ultimate_gauge=0;ItemEffects.after_ultimate(w)
	verify(is_equal_approx(mage.ultimate_gauge,25) and is_equal_approx(w.ultimate_gauge,0),"과충전 코어: 25% back after an ultimate")
	var near: BattleUnit=b.units[3];var hp: float=near.current_hp
	for i in range(3):
		var out:=DamageOutcome.new();out.hp_damage=10;out.resolved_damage=10
		ItemEffects.after_hit(w,b.units[2],out,UnitStatTable.spec(0,&"basic"),{})
	verify(near.current_hp<hp and int(w.state_value("chainCount"))==3,"연쇄의 고리: the third basic hit jumps to the nearest other enemy")
	b.queue_free()
	# 전설: sovereign attack and kill aura, giant heart size and immovability, sanctuary lamp.
	b=gear_duel(tree,[[0,0,Vector2(200,400),[&"sovereignSword"]],[0,0,Vector2(260,480),[&"giantHeart"]],[2,0,Vector2(420,620),[&"sanctuaryLamp"]],[0,1,Vector2(600,400),[]]])
	var king: BattleUnit=b.units[0];var giant: BattleUnit=b.units[1];var lamp: BattleUnit=b.units[2]
	var plain_king:=CustomBattleSetup.new();plain_king.add(0,0,Vector2(200,200))
	verify(is_equal_approx(king.combat_stats.physical_damage,plain_king.stats_for(plain_king.entries[0]).physical_damage+21),"군주의 검: physical · magic damage +21 (전설 30 x 70%)")
	var base_factor: float=CombatRules.attack_factor(giant);ItemEffects.on_kill(king)
	verify(is_equal_approx(CombatRules.attack_factor(giant),base_factor*1.1) and int(giant.state_value("sovereignStacks"))==1,"군주의 검: a kill gives nearby allies +10% attack")
	for i in range(5):ItemEffects.on_kill(king)
	verify(int(king.state_value("sovereignStacks"))==3,"군주의 검 stacks up to three")
	verify(is_equal_approx(giant.combat_stats.scale,1.2) and giant.max_hp>king.max_hp*1.3,"거인의 심장: bigger body, +40% HP")
	KnockbackController.apply(giant,Vector2(500,0),b.units[3]);verify(giant.knockback_velocity==Vector2.ZERO,"거인의 심장: no knockback")
	verify(is_equal_approx(ItemEffects.incoming(lamp),.8) and is_equal_approx(ItemEffects.incoming(king),1) and is_equal_approx(ItemEffects.incoming(b.units[3]),1),"성역의 등불: allies in range take -20%, others not")
	b.queue_free()
	# 고대: 왕의 왕관 raises every stat by 12% (0.116.55) and lifts every ally while worn; 행운의 주사위 rolls one stat up.
	setup=CustomBattleSetup.new();setup.add(0,0,Vector2(200,200));id=int(setup.entries[0].id);plain=setup.stats_for(setup.get_entry(id))
	setup.equip(id,&"cursedCrown");var crowned: UnitCombatStats=setup.stats_for(setup.get_entry(id))
	verify(absf(crowned.max_hp-plain.max_hp*1.12)<=1 and is_equal_approx(crowned.defense,plain.defense*1.12),"왕의 왕관: every stat +12%")
	b=gear_duel(tree,[[0,0,Vector2(200,400),[&"cursedCrown"]],[0,0,Vector2(200,560),[]],[0,1,Vector2(600,400),[&"gamblerDice"]]])
	var ally: BattleUnit=b.units[1];var foe: BattleUnit=b.units[2]
	verify(is_equal_approx(ItemEffects.attack_speed(ally),1.05) and is_equal_approx(ItemEffects.attack_speed(foe),1) and &"king_aura" in _keys(ally),"왕의 왕관: allies +5% while the bearer lives (왕의 가호)")
	b.units[0].receive_damage(99999,foe);verify(is_equal_approx(ItemEffects.attack_speed(ally),1),"the aura ends with the bearer")
	verify(foe.character_specific_state.has("diceUp") and foe.state_value("diceRoll")>=.6 and foe.state_value("diceRoll")<=1.2,"행운의 주사위: one stat +60~120%, nothing lowered")
	b.queue_free()
	var t:=TowerController.new();t.new_run(19,73);var m: GuildMemberState=t.guild.all_members()[0]
	# 클리어 보상: three rewards (kind first, then grade), room minimum grade, pick once or skip for 50 G.
	t=TowerController.new();t.new_run(19,73)
	var node: RoomState=t.guild.state.tower.map.rooms.values().filter(func(r):return r.room_type==RoomType.BATTLE)[0]
	t.guild.state.tower.selected_room_id=node.room_id;t.guild.state.tower.phase=&"result";node.cleared=true
	var r:=RandomNumberGenerator.new();r.seed=3;t.content.roll_battle_reward(node,r)
	verify(node.item_choices.size()==3 and node.item_choices.all(ClearRewards.valid) and t.content.pending_reward(node) and not t.return_map(),"three rewards offered; the map waits for the pick")
	verify(not t.content_action(&"pick_reward",{"kind":&"item:twoFacedMask"}).ok,"only an offered reward")
	node.item_choices.assign([&"gold:rare",&"item:warmNecklace",&"card:rally"]);var gold0: int=t.guild.state.gold
	verify(t.content_action(&"pick_reward",{"kind":&"gold:rare"}).ok and t.guild.state.gold==gold0+350,"골드 (희귀) +350")
	verify(not t.content_action(&"pick_reward",{"kind":&"item:warmNecklace"}).ok and t.return_map(),"one pick per room, then back to the map")
	var give_ok: bool=true
	for e in [[&"item:warmNecklace","item"],[&"card:rally","card"],[&"tokens:legendary","tokens"],[&"heal:epic","heal"],[&"restore:common","restore"]]:
		var tt:=TowerController.new();tt.new_run(5,5);tt.guild.state.player_hp=50;var mm: GuildMemberState=tt.guild.all_members()[0];mm.current_hp=10
		var before: Array=[tt.guild.state.inventory.size(),tt.guild.state.strategy_cards.size(),tt.guild.state.tokens]
		ClearRewards.apply(e[0],tt.guild,tt.content.inventory,"test")
		match e[1]:
			"item":give_ok=give_ok and tt.guild.state.inventory.size()==before[0]+1 and tt.guild.state.inventory.back().kind==&"warmNecklace"
			"card":give_ok=give_ok and tt.guild.state.strategy_cards.size()==before[1]+1 and tt.guild.state.strategy_cards.back().kind==&"rally"
			"tokens":give_ok=give_ok and tt.guild.state.tokens==before[2]+5
			"heal":give_ok=give_ok and tt.guild.state.player_hp==65
			"restore":give_ok=give_ok and is_equal_approx(mm.current_hp,minf(tt.guild.member_stats(mm).max_hp,10+tt.guild.member_stats(mm).max_hp*float(ClearRewards.AMOUNTS.restore[&"common"])*tt.guild.member_stats(mm).healing_received))
		if not give_ok:push_error("reward "+String(e[0]))
	verify(give_ok,"each reward kind gives its amount (item, card, tokens 5, player HP 15, members restore %)")
	verify(ClearRewards.valid(&"warmNecklace") and ClearRewards.item_kind(&"warmNecklace")==&"warmNecklace" and not ClearRewards.valid(&"gold:ancient"),"a bare item kind (older saves) is an item reward")
	var counts: Dictionary={}
	for n in range(400):
		node.item_choices.clear();node.item_choice=&"";t.content.roll_battle_reward(node,r)
		for k in node.item_choices:var ty: StringName=ClearRewards.parse(k).type;counts[ty]=int(counts.get(ty,0))+1
	verify(counts.get(&"item",0)>counts.get(&"card",0) and counts.get(&"card",0)>counts.get(&"gold",0) and counts.get(&"gold",0)>counts.get(&"heal",0) and counts.get(&"heal",0)>0 and counts.get(&"restore",0)>0,"kinds follow 50 / 20 / 10 / 10 / 5 / 5")
	node.item_choices.clear();node.item_choice=&"";t.guild.state.tower.phase=&"result";t.content.roll_battle_reward(node,r);var gold: int=t.guild.state.gold
	verify(t.content_action(&"pick_reward",{"kind":&"skip"}).ok and t.guild.state.gold==gold+50 and node.item_choice==&"skip","건너뛰기 pays 50 G")
	var low: bool=true
	for kind in [RoomType.MINIBOSS,RoomType.BOSS]:
		for n in range(30):
			node.room_type=kind;node.item_choices.clear();node.item_choice=&"";t.content.roll_battle_reward(node,r)
			if node.item_choices.any(func(k):return ClearRewards.grade(k)!=&"" and ItemTuning.GRADES.find(ClearRewards.grade(k))<(1 if kind==RoomType.MINIBOSS else 2)):low=false
	verify(low,"미니보스 rewards are 희귀+, 보스 rewards 영웅+")
	node.room_type=RoomType.BATTLE
	# Legendary once per run: an owned 전설 is never offered again.
	for kind in ItemCatalog.LEGENDARY.slice(1):t.content.inventory.give(kind)
	var only: bool=true
	for n in range(60):
		var picks: Array[StringName]=ItemRewards.roll(r,ItemRewards.odds(14,&"legendary"),3,ItemRewards.owned_legendaries(t.guild.state))
		if picks!=[ItemCatalog.LEGENDARY[0]]:only=false
	verify(only,"전설 already owned never comes again")
	# Shop: 3~5 different items priced by grade.
	var shop_ok: bool=true
	for seed_value in range(12):
		var s:=TowerController.new();s.new_run(seed_value+3,seed_value+9)
		var room: RoomState=s.guild.state.tower.map.rooms.values().filter(func(x):return x.room_type==RoomType.SHOP)[0]
		s.content.ensure_shop(room)
		var stock: Array=room.shop.offers.filter(func(o):return o.category==&"equipment" and o.kind!=&"reengrave")
		var kinds: Dictionary={}
		for o in stock:kinds[o.kind]=true
		if stock.size()<3 or stock.size()>5 or kinds.size()!=stock.size() or stock.any(func(o):return o.gold_price!=ItemCatalog.price(o.kind) or ItemCatalog.grade_of(o.kind)==&"ancient"):shop_ok=false
	verify(shop_ok,"shop: 3~5 different items at grade prices (재각인 extra)")
	# Save v6 -> v7: a removed combination worn by a member is taken back and refunded once.
	t=TowerController.new();t.new_run(19,73);m=t.guild.all_members()[0]
	var doc: Dictionary=JSON.parse_string(JSON.stringify(SaveSnapshotBuilder.capture(t,"save_v6",1).document))
	doc.schema_version=6;var gold_before: int=int(doc.run.gold);var next: int=int(doc.run.next_item_number)
	doc.run.inventory.append({"item_id":next,"kind":"woodSword+staff","equipped_to_member_id":m.member_id,"consumed":false,"enhance":2})
	doc.run.inventory_receipts["combine:1:2"]=next;doc.run.next_item_number=next+1;doc.run.erase("item_notice")
	for room in doc.run.tower.map.rooms:
		room.erase("item_choices");room.erase("item_choice")
		if room.get("event") is Dictionary:room.event.purchases={"trade":2} if room.event_type=="blacksmith" else room.event.purchases
	var loaded: SaveLoadResult=SaveSnapshotLoader.restore(doc)
	verify(loaded.ok() and loaded.run.gold==gold_before+260 and loaded.run.inventory.all(func(i):return String(i.kind)!="woodSword+staff"),"v6 save: removed combination refunded 260 G")
	verify(loaded.ok() and loaded.run.item_notice.contains("마검") and loaded.run.item_notice.contains("260 G"),"one-time notice names the item and the gold")
	verify(SaveMigrator.CURRENT_VERSION==21,"save version 21")

## 0.95: fifty more items (ten per grade) and their twenty statuses.
func _spec(skill: StringName,kind: StringName,tags: Array) -> Dictionary:return {"key":&"basic","skill":skill,"kind":kind,"base":0.0,"ratio":1.0,"tags":tags,"label":""}
func _out(dealt: float,critical: bool=false) -> DamageOutcome:
	var out:=DamageOutcome.new();out.hp_damage=dealt;out.resolved_damage=dealt;out.critical=critical;out.accepted=true;return out
func _tick(b: BattleManager,seconds: float,step: float=.1) -> void:
	var n: int=roundi(seconds/step)
	for i in range(n):b.clock.elapsed+=step;ItemEffects.advance(b,step)
func _keys(u) -> Array:return StatusCatalog.collect(u).map(func(r):return r.key)
## 0.96 아이템 재점검: every item of 희귀 and up has stat lines plus one effect and no penalty; eleven
## items were replaced. Checks each revised effect and the item statuses.
func items_0960(tree: SceneTree) -> void:
	var all: Dictionary=ItemCatalog.all();var stats_ok: bool=true;var icons: bool=true;var texts: bool=true
	for grade in [&"rare",&"epic",&"legendary",&"ancient"]:
		for kind in ItemCatalog.POOLS[grade]:
			var item: ItemData=all[kind];var e:=CustomBattleSetup.new();e.add(0,0,Vector2(200,200));var plain: UnitCombatStats=e.stats_for(e.entries[0])
			e.equip(int(e.entries[0].id),kind);var worn: UnitCombatStats=e.stats_for(e.entries[0])
			var stronger: bool=worn.max_hp>plain.max_hp or worn.physical_damage>plain.physical_damage or worn.magic_damage>plain.magic_damage or worn.armor>plain.armor or worn.attack_speed>plain.attack_speed or worn.crit>plain.crit or worn.crit_damage>plain.crit_damage or worn.ultimate_power>plain.ultimate_power or worn.element_power>plain.element_power or worn.speed>plain.speed or worn.range_multiplier>plain.range_multiplier or worn.range_bonus>plain.range_bonus or worn.healing_power>plain.healing_power or worn.physical_defense>plain.physical_defense or worn.luck>plain.luck or worn.evasion>plain.evasion or worn.summon_damage>plain.summon_damage or not worn.flat.is_empty()
			if not stronger:stats_ok=false;push_error("no stat line: "+String(kind))
			if ArenaIcon.texture(String(kind))==null:icons=false;push_error("no icon: "+String(kind))
			if not kind in [&"weakEye",&"permafrostScepter",&"trackArrow"] and item.description.contains("받는 피해 +") or item.description.contains("행동 불가") or item.description.contains("회복하지 못"):texts=false
	verify(stats_ok,"0.96: every 희귀+ item has at least one stat line")
	verify(icons,"0.96: every item has an icon")
	verify(texts,"0.96: no penalties left in the texts")
	verify(ItemCatalog.REPLACED.size()==11 and ItemCatalog.REPLACED.keys().all(func(k):return ItemCatalog.get_item(k)==null) and ItemCatalog.REPLACED.values().all(func(k):return ItemCatalog.get_item(k)!=null),"eleven items replaced")
	verify(ItemCatalog.get_item(&"woodSword+redThorn").description=="물리 피해 +20 · [처치 성장]\n적을 처치할 때마다 공격력 +0.8%를 얻는다. (런 동안 유지)","texts in one sentence, as in the plan")
	# 희귀
	var b:=gear_duel(tree,[[0,0,Vector2(200,400),[&"firstStrikeRing",&"poisonDagger"]],[0,0,Vector2(200,560),[&"guardFeather",&"lifeChalice"]],[0,1,Vector2(300,400),[]],[0,1,Vector2(600,600),[]]])
	var ring: BattleUnit=b.units[0];var feather: BattleUnit=b.units[1];var foe: BattleUnit=b.units[2]
	var basic: Dictionary=_spec(&"basic",&"physical",[&"melee"])
	verify(&"first_strike" in _keys(ring) and is_equal_approx(ItemEffects.outgoing(ring,foe,{},basic),2.0) and is_equal_approx(ItemEffects.outgoing(ring,foe,{},basic),1),"첫 일격의 반지: the next basic attack +100%")
	_tick(b,8.05);verify(is_equal_approx(ItemEffects.outgoing(ring,foe,{},basic),2.0),"첫 일격의 반지: ready again after 8 s")
	var poisoned: bool=false
	for i in range(60):
		ItemEffects.after_hit(ring,foe,_out(5),basic,{})
		if foe.state_value("poisonStacks")>0:poisoned=true;break
	verify(poisoned,"독 바른 단검: basic attacks poison sometimes")
	feather.current_hp=feather.max_hp*.25;feather.shield_hp=0;ItemEffects.after_hit(foe,feather,_out(10),basic,{})
	verify(is_equal_approx(feather.shield_hp,feather.max_hp*.25*feather.healing_power*feather.healing_received),"수호의 깃털: under 30% HP, a 25% shield")
	feather.shield_hp=0;ItemEffects.after_hit(foe,feather,_out(10),basic,{});verify(feather.shield_hp==0,"수호의 깃털: once per battle")
	ring.shield_hp=0;ring.current_hp=ring.max_hp;CharacterAbility.restore_hp(ring,ring.max_hp,feather)
	verify(is_equal_approx(ring.shield_hp,ring.max_hp*.2),"생명의 성배: overhealing becomes a shield up to 20%")
	b.queue_free()
	# 영웅
	b=gear_duel(tree,[[0,0,Vector2(200,400),[&"piercingAwl",&"weakEye"]],[4,0,Vector2(200,560),[&"guardChain"]],[0,0,Vector2(260,620),[&"executionScythe",&"swiftCloak"]],[0,1,Vector2(300,400),[]],[0,1,Vector2(360,470),[]]])
	var awl: BattleUnit=b.units[0];var chain: BattleUnit=b.units[1];var friend: BattleUnit=b.units[2];var e1: BattleUnit=b.units[3];var e2: BattleUnit=b.units[4]
	e1.combat_stats.defense=100;var full: float=CombatRules.mitigation(e1,&"physical");var pierced: float=CombatRules.mitigation(e1,&"physical",ItemEffects.defense_pen(awl,false))
	verify(pierced>full and is_equal_approx(ItemEffects.defense_pen(awl,false),.3),"관통의 송곳: 30% of the defense ignored")
	ItemEffects.after_hit(awl,e1,_out(5),basic,{})
	verify(e1.state_value("weakTime")>0 and is_equal_approx(ItemEffects.incoming(e1),1.12) and &"weak_exposed" in _keys(e1),"약점 간파의 눈: the target takes +12% for 4 s (약점 노출)")
	var shares: Array=ItemEffects.plan_share(friend,100,e1,&"physical")
	verify(shares.size()==1 and shares[0].unit==chain and is_equal_approx(float(shares[0].cut),20) and is_equal_approx(float(shares[0].damage),10),"수호의 사슬: takes 20% of its nearest ally's hit, at half")
	verify(is_equal_approx(ItemEffects.incoming(friend,_spec(&"basic",&"physical",[&"projectile"])),.75) and is_equal_approx(ItemEffects.incoming(friend,basic),1),"신속의 망토: projectile damage taken -25%")
	e2.current_hp=e2.max_hp*.14;ItemEffects.after_hit(friend,e2,_out(1),basic,{})
	verify(not e2.alive,"처형의 낫: an attack on an enemy at 15% HP or less kills it (no critical needed)")
	e1.current_hp=e1.max_hp*.1;e1.combat_stats.rank=&"boss";ItemEffects.after_hit(friend,e1,_out(1),basic,{})
	verify(e1.alive and is_equal_approx(ItemEffects.outgoing(friend,e1,{},basic),1.3),"처형의 낫: a boss takes +30% instead")
	b.queue_free()
	b=gear_duel(tree,[[0,0,Vector2(200,400),[&"elementStone",&"rageHorn"]],[0,1,Vector2(400,400),[]],[0,1,Vector2(450,450),[]]])
	var stone: BattleUnit=b.units[0];var v1: BattleUnit=b.units[1];var v2: BattleUnit=b.units[2]
	v1.set_state("burnStacks",3);var v2_hp: float=v2.current_hp;stone.current_hp=stone.max_hp*.5
	ItemEffects.on_kill(stone,v1)
	verify(int(v2.state_value("burnStacks"))>=2 and v2.current_hp<v2_hp,"원소 폭발석: a kill on a burning enemy bursts and passes 2 burn")
	verify(is_equal_approx(stone.current_hp,stone.max_hp*.65),"광폭의 뿔: a kill heals 15%")
	b.queue_free()
	# 전설
	b=gear_duel(tree,[[3,0,Vector2(200,400),[&"oblivionVeil"]],[0,0,Vector2(200,560),[&"elderHeart",&"warDrum"]],[2,0,Vector2(260,620),[&"lifeResonance",&"frostCrown"]],[0,1,Vector2(400,400),[]],[0,1,Vector2(600,600),[&"bloodChalice"]]])
	var veil: BattleUnit=b.units[0];var elder: BattleUnit=b.units[1];var reso: BattleUnit=b.units[2];var x1: BattleUnit=b.units[3];var cup: BattleUnit=b.units[4]
	verify(veil.state_value("shadowTime")>=3 and &"veil_strike" in _keys(veil) and is_equal_approx(ItemEffects.outgoing(veil,x1,{},basic),2.0),"암살자의 장막: hidden at the start, attacks x2")
	ItemEffects.on_action(veil,true);verify(is_equal_approx(ItemEffects.outgoing(veil,x1,{},basic),2.0) and is_equal_approx(ItemEffects.outgoing(veil,x1,{},basic),1),"the attack that reveals it still hits x2, once")
	ItemEffects.on_kill(veil,x1);verify(veil.state_value("shadowTime")>=3,"암살자의 장막: hidden again after a kill")
	elder.current_hp=elder.max_hp*.5;var eh: float=elder.current_hp;_tick(b,1.05)
	verify(is_equal_approx(elder.current_hp-eh,elder.max_hp*.015),"거목의 심장: 1.5% of max HP every second")
	verify(is_equal_approx(ItemEffects.attack_speed(reso),1.3) and &"war_drum" in _keys(reso) and is_equal_approx(ItemEffects.attack_speed(cup),1),"전쟁의 북: allies +30% for the first 10 s")
	b.clock.elapsed=20;verify(is_equal_approx(ItemEffects.attack_speed(reso),1.15),"전쟁의 북: +15% after")
	reso.current_hp=reso.max_hp*.5;elder.current_hp=elder.max_hp*.5;ItemEffects.after_ultimate(reso)
	verify(is_equal_approx(reso.current_hp,reso.max_hp*.7) and elder.state_value("regenTime")>0 and is_equal_approx(ItemEffects.incoming(elder),.7),"생명의 공명: an ultimate heals 20% around and -30% taken for 3 s")
	cup.current_hp=cup.max_hp*.5;var ch: float=cup.current_hp;ItemEffects.after_hit(cup,veil,_out(100),basic,{})
	verify(is_equal_approx(cup.current_hp-ch,20),"피의 성배: the bearer heals 20% of its direct damage")
	var frosted: int=int(x1.state_value("frostStacks"))
	ElementEffects.on_hit(reso,x1,_out(5),_spec(&"basic",&"magic",[&"ice"]),{})
	verify(int(x1.state_value("frostStacks"))==frosted+2,"원소 왕관: element stacks always land, one more")
	b.queue_free()
	setup_edge_check()
	# 고대
	b=gear_duel(tree,[[0,0,Vector2(200,400),[&"twinMirror"]],[0,0,Vector2(200,560),[&"mangoSeed"]],[0,0,Vector2(260,620),[&"rewindClock"]],[0,1,Vector2(600,400),[&"soulReaper"]],[2,1,Vector2(620,560),[&"invertedHourglass"]],[0,1,Vector2(560,650),[&"starShard"]]],7)
	var twin: BattleUnit=b.units[0];var mango: BattleUnit=b.units[1];var rewind: BattleUnit=b.units[2];var reaper: BattleUnit=b.units[3];var glass: BattleUnit=b.units[4]
	verify(twin.shield_hp>=twin.max_hp*.15-.01 and rewind.shield_hp>0 and reaper.shield_hp<=0,"황금 망고: every ally starts with a 15% shield")
	b.simulate(.016)
	var clones: Array=b.units.filter(func(u):return u.character_specific_state.has("mirrorOf"))
	verify(clones.size()==1 and absf(clones[0].max_hp-twin.max_hp*.7)<1 and clones[0].combat_stats.effects.is_empty(),"쌍둥이의 거울: a copy at 70% HP and damage")
	var start_hp: float=rewind.current_hp;var start_at: Vector2=rewind.position
	_tick(b,6.0)
	rewind.position=Vector2(500,300);rewind.current_hp=5
	verify(&"rewind_ready" in _keys(rewind) and CharacterLifecycle.intercept_lethal(rewind,999) and rewind.alive and rewind.current_hp>5 and rewind.position.distance_to(start_at)<40,"시간술사의 시계: a lethal blow goes back 5 s in HP and place")
	verify(not CharacterLifecycle.intercept_lethal(rewind,99999) or rewind.has_meta("never"),"시간술사의 시계: once a battle")
	glass.ultimate_gauge=0;b.clock.elapsed=11.9;_tick(b,.2)
	verify(is_equal_approx(glass.ultimate_gauge,100),"끝없는 모래시계: a full gauge at the turning-point times")
	var tg: float=glass.transcendence_gauge;glass.ultimate.charge(glass,200,true);verify(glass.transcendence_gauge>tg,"끝없는 모래시계: the transcendence gauge charges as usual now")
	reaper.current_hp=reaper.max_hp*.5;var rhp: float=reaper.max_hp;clones[0].receive_damage(99999,twin)
	verify(int(reaper.state_value("soulStacks"))==1 and reaper.max_hp>rhp*1.04 and &"soul_harvest" in _keys(reaper),"영혼 수확자: a death anywhere grows it (영혼 수확)")
	var star_foes: Array=[twin,mango,rewind].map(func(u):return u.current_hp)
	b.units[5].set_state("starClock",.05);_tick(b,.1)
	verify([twin,mango,rewind].any(func(u):return u.current_hp<star_foes[[twin,mango,rewind].find(u)]),"별의 파편: meteors fall on enemies")
	b.queue_free()
	b=gear_duel(tree,[[0,0,Vector2(200,400),[&"shadowDoll"]],[0,1,Vector2(300,400),[&"overdriveEngine"]],[0,1,Vector2(600,600),[&"greedPouch"]]])
	var doll: BattleUnit=b.units[0];var engine: BattleUnit=b.units[1];var greed: BattleUnit=b.units[2]
	var ehp: float=engine.current_hp;ItemEffects.after_hit(engine,doll,_out(100),basic,{})
	verify(engine.current_hp<ehp and engine.current_hp>ehp-30.5 and is_equal_approx(ItemEffects.outgoing(doll,engine,{}),1),"저주 인형: 30% of a hit goes back, no damage penalty")
	_tick(b,40.0);verify(is_equal_approx(ItemEffects.attack_speed(engine),1.9) and engine.stun_remaining<=0,"폭주 기관: +3% a second up to +90%, no overheat")
	ItemEffects.on_kill(greed,doll);verify(ItemEffects.greed_gold(greed)==15 and is_equal_approx(ItemEffects.incoming(greed),1),"탐욕의 황금손: 15 G a kill, no damage-taken penalty")
	verify(is_equal_approx(ItemEffects.greed_attack(1250),.12) and is_equal_approx(ItemEffects.greed_attack(99999),.5),"탐욕의 황금손: +1% attack per 100 G, up to +50%")
	b.queue_free()
	# 흉내쟁이의 가면: the ultimate goes again at half.
	b=gear_duel(tree,[[2,0,Vector2(200,400),[&"mimicMask"]],[0,1,Vector2(400,400),[]]])
	var mimic: BattleUnit=b.units[0];mimic.ultimate.cast.clear();ItemEffects.after_ultimate(mimic)
	verify(not mimic.ultimate.cast.is_empty() and mimic.state_value("mimicEcho")>0,"흉내쟁이의 가면: the same ultimate starts once more")
	verify(is_equal_approx(ItemEffects.outgoing(mimic,b.units[1],{},_spec(&"ultimate",&"magic",[])),.5),"흉내쟁이의 가면: at half power")
	mimic.ultimate.cast.clear();ItemEffects.after_ultimate(mimic);verify(mimic.ultimate.cast.is_empty() and mimic.state_value("mimicEcho")<=0,"no echo of the echo")
	b.queue_free()
	# 지휘관의 홀: its bearer does not take a sortie place.
	var t:=TowerController.new();t.new_run(19,73);var members: Array=t.guild.all_members()
	var scepter: ItemInstance=t.content.inventory.give(&"commanderScepter");t.content_action(&"equip",{"item_id":scepter.item_id,"member_id":members[0].member_id})
	var entries: Array=[]
	for mm in members:var de:=DeploymentEntry.new();de.member_id=mm.member_id;entries.append(de)
	verify(DeploymentRules.counted(t.guild,entries)==members.size()-1,"지휘관의 홀: one more unit can go out")
	# Save v8 -> v9: a replaced item becomes its replacement, with a notice.
	t=TowerController.new();t.new_run(19,73)
	var doc: Dictionary=JSON.parse_string(JSON.stringify(SaveSnapshotBuilder.capture(t,"v8",1).document))
	doc.schema_version=8;var next: int=int(doc.run.next_item_number)
	doc.run.inventory.append({"item_id":next,"kind":"voidHeart","equipped_to_member_id":"","consumed":false,"enhance":0,"variant":"","growth":3})
	doc.run.inventory.append({"item_id":next+1,"kind":"regenCore","equipped_to_member_id":"","consumed":false,"enhance":2,"variant":"","growth":0})
	doc.run.next_item_number=next+2;doc.run.erase("item_notice");doc.run["item_notice"]=""
	var back: SaveLoadResult=SaveSnapshotLoader.restore(doc)
	verify(back.ok() and back.run.inventory.any(func(i):return i.kind==&"soulReaper") and back.run.inventory.any(func(i):return i.kind==&"lifeResonance" and i.enhance==0) and back.run.item_notice.contains("영혼 수확자"),"v8 save: replaced items become their replacements, with a notice")
	# The item statuses are in the catalog with their kinds and icons.
	var kinds: Dictionary={&"bleed":&"debuff",&"weak_exposed":&"debuff",&"berserk":&"buff",&"hunt":&"buff",&"first_strike":&"buff",&"counter_crit":&"buff",&"veil_strike":&"buff",&"regen_barrier":&"buff",&"soul_harvest":&"growth",&"overdrive":&"growth",&"smash_ready":&"unique",&"mirror_clone":&"unique",&"rewind_ready":&"unique",&"blood_blessing":&"item",&"war_drum":&"item",&"king_aura":&"item",&"greed":&"item"}
	verify(kinds.keys().all(func(k):return StatusCatalog.ENTRIES.has(k) and StatusCatalog.ENTRIES[k][1]==kinds[k] and ArenaIcon.texture(StatusCatalog.ENTRIES[k][2])!=null),"item statuses with their kinds and icons")
	verify(not [&"salvation",&"overheat",&"frame",&"void_charge",&"shadow_link",&"elder_growth",&"mango_growth"].any(func(k):return StatusCatalog.ENTRIES.has(k)),"statuses of removed effects are gone")
## 0.97 빌드 지원 아이템: 66 items (일반 10 · 희귀 14 · 영웅 14 · 전설 14 · 고대 14), the build items'
## battle effects and the system items' tower rules.
func items_0970(tree: SceneTree) -> void:
	var fresh: Array=ItemCatalog.BUILD_COMMON+ItemCatalog.RARE.slice(18,31)+ItemCatalog.EPIC.slice(13,28)+ItemCatalog.LEGENDARY.slice(16,30)+ItemCatalog.ANCIENT.slice(13,27)
	verify(fresh.size()==66 and fresh.all(func(k):return ItemCatalog.get_item(k)!=null and ArenaIcon.texture(String(k))!=null),"0.97: 66 new items, each with an icon")
	verify(ItemCatalog.BUILD_COMMON.all(func(k):return ItemCatalog.get_item(k).description.count("+")==(3 if ItemCatalog.get_item(k).healing_multiplier>1 else 2)),"0.97 일반: two stat lines each (주는 · 받는 치유: one line each)")
	verify(fresh.all(func(k):return ItemCatalog.get_item(k).grade==&"common" or ItemCatalog.get_item(k).description.split(" · ").size()>=2),"희귀 and up: stats and an effect")
	verify(ItemCatalog.cost_text(&"huntLicense").begins_with("대가") and ItemCatalog.cost_text(&"pactSeal").contains("20 G") and ItemCatalog.cost_text(&"lastStandSeal").contains("사망") and ItemCatalog.cost_text(&"giantRing")=="","대가 items carry a separate cost line")
	verify(not ItemCatalog.body_text(ItemCatalog.get_item(&"lastStandSeal")).contains("대가") and ItemCatalog.get_item(&"lastStandSeal").description.contains("대가"),"the body text leaves the cost for the red line")
	var e:=CustomBattleSetup.new();e.add(0,0,Vector2(200,200));var plain: UnitCombatStats=e.stats_for(e.entries[0]);e.equip(int(e.entries[0].id),&"guardianBadge")
	verify(is_equal_approx(e.stats_for(e.entries[0]).healing_received,plain.healing_received*1.1),"수호자의 휘장: healing received +10%")
	var basic: Dictionary=_spec(&"basic",&"physical",[&"melee"])
	# 희귀 · 빌드
	var b:=gear_duel(tree,[[0,0,Vector2(200,400),[&"fangNecklace",&"frostOrb"]],[0,0,Vector2(200,560),[&"emberFlint",&"shadowClaw"]],[0,1,Vector2(300,400),[]],[0,1,Vector2(330,560),[&"tailwindFan"]],[0,1,Vector2(600,640),[&"stormWings"]],[0,0,Vector2(120,700),[&"shieldHammer"]]])
	var a: BattleUnit=b.units[0];var c: BattleUnit=b.units[1];var foe: BattleUnit=b.units[2];var fan: BattleUnit=b.units[3];var wings: BattleUnit=b.units[4];var hammer: BattleUnit=b.units[5]
	verify(is_equal_approx(ItemEffects.outgoing(a,foe,{},basic),1),"no bonus with no condition")
	foe.set_state("poisonStacks",5);verify(is_equal_approx(ItemEffects.outgoing(a,foe,{},basic),1.2),"독니 목걸이: +20% vs 5 poison")
	foe.set_state("poisonStacks",0);foe.set_state("frostbiteTime",2);verify(is_equal_approx(ItemEffects.outgoing(a,foe,{},basic),1.3),"서리 구슬: +30% vs frostbite")
	foe.set_state("frostbiteTime",0);hammer.shield_hp=10;hammer.shield_remaining=3;verify(is_equal_approx(ItemEffects.outgoing(hammer,foe,{},basic),1.2),"방패 대장장이의 망치: +20% while shielded")
	verify(is_equal_approx(BuildItems.erosion_time(c),4) and is_equal_approx(BuildItems.erosion_time(a),2),"그림자 손톱: erosion lasts 4 s")
	fan.set_state("windStacks",8);wings.set_state("windStacks",8);foe.set_state("windStacks",8)
	var o:=_out(5);var wind: Dictionary=_spec(&"basic",&"physical",[&"melee"])
	for t in [fan,wings,foe]:ElementEffects.on_hit(a,t,o,wind,{})
	verify(fan.state_value("windStacks")==4 and wings.state_value("windStacks")==8 and foe.state_value("windStacks")==0,"순풍의 부채 keeps half the gusts, 폭풍의 날개 all")
	verify(is_equal_approx(BuildItems.move_speed(wings),1.16),"폭풍의 날개: +2% move speed per gust")
	foe.set_state("burnStacks",1);foe.set_state("burnTick",0.01);foe.set_state("burnSource",c.actor_id());var hp: float=foe.current_hp
	ElementEffects.advance(b,.05);var lit: float=hp-foe.current_hp
	ItemEffects._own(a).flat[&"dot"]=float(c.combat_stats.flat.get(&"dot",0)) # 독니 목걸이's 지속 points aside
	foe.set_state("burnStacks",1);foe.set_state("burnTick",0.01);foe.set_state("burnSource",a.actor_id());hp=foe.current_hp
	ElementEffects.advance(b,.05);verify(lit>hp-foe.current_hp,"불씨 부싯돌: its burns hurt more")
	b.queue_free()
	b=gear_duel(tree,[[0,0,Vector2(200,400),[&"lightningRod"]],[0,1,Vector2(300,100),[]],[0,1,Vector2(300,200),[]],[0,1,Vector2(300,300),[]],[0,1,Vector2(300,400),[]],[0,1,Vector2(300,500),[]],[0,1,Vector2(300,600),[]],[0,1,Vector2(300,700),[]],[0,1,Vector2(400,700),[]]])
	for u in b.units.slice(1):u.combat_stats.max_hp=100000;u.current_hp=100000
	var before: int=int(b.combat_event_counts.get(&"chain_shock",0));ElementEffects._chain(b.units[0],b.units[1],5000)
	verify(int(b.combat_event_counts.get(&"chain_shock",0))-before==7,"피뢰침: the chain jumps 7 times")
	b.queue_free()
	# 수련용 목검 · 결투가의 망토 · 패왕의 건틀릿
	b=gear_duel(tree,[[0,0,Vector2(200,400),[&"practiceSword",&"overlordGauntlet"]],[0,0,Vector2(200,560),[&"duelCape"]],[0,1,Vector2(260,400),[]],[0,1,Vector2(600,600),[]]])
	var sword: BattleUnit=b.units[0];var cape: BattleUnit=b.units[1];var near: BattleUnit=b.units[2]
	sword.current_hp=sword.max_hp*.5;var nh: float=near.current_hp;ItemEffects.on_defended(sword,true)
	verify(is_equal_approx(sword.current_hp,sword.max_hp*.58) and near.current_hp<nh and near.knockback_velocity.length()>0,"수련용 목검 heals 8% on a parry; 패왕의 건틀릿 sends a shockwave")
	verify(ParryController.success_chance(sword,1000)>ParryController.success_chance(near,1000),"패왕의 건틀릿: parries succeed more")
	ItemEffects.on_defended(cape,false);ItemEffects.on_defended(cape,false)
	verify(is_equal_approx(BuildItems.attack_speed(cape),1.2) and &"cape_dodge" in _keys(cape),"결투가의 망토: each dodge +10% attack speed")
	var dodged: int=0
	for i in range(400):
		b.clock.elapsed+=2
		if BuildItems.dodge(cape):dodged+=1
	verify(dodged>20 and dodged<110,"결투가의 망토: about 15% dodge")
	b.queue_free()
	# 영웅
	b=gear_duel(tree,[[1,0,Vector2(200,400),[&"twinCrossbow",&"giantSpear"]],[0,0,Vector2(200,560),[&"knightCrest",&"ultScore"]],[0,0,Vector2(160,640),[&"vengeanceMask"]],[0,1,Vector2(320,420),[]],[0,1,Vector2(340,560),[]],[0,1,Vector2(700,700),[]]])
	var bow: BattleUnit=b.units[0];var crest: BattleUnit=b.units[1];var mask: BattleUnit=b.units[2];var f1: BattleUnit=b.units[3];var f2: BattleUnit=b.units[4]
	var shots: int=b.projectiles.size();CharacterAbility.shoot(bow,0,10,{"dmg":&"basic"})
	verify(b.projectiles.size()-shots==2 and is_equal_approx(b.projectiles[-1].damage,4),"쌍발 석궁: a second shot at 40%")
	hp=f1.current_hp;ItemEffects.after_hit(bow,f1,_out(1),basic,{})
	verify(hp-f1.current_hp>=floorf(f1.max_hp*.03)-1,"거인 사냥 창: +3% of the target's max HP")
	BuildItems._taunt(crest);verify(f1.taunted_until>b.clock.elapsed and f1.taunted_member_id==crest.actor_id() and f1.target==crest and TargetSelector.new().select_target(f1,[f2,crest,bow])==crest,"수호 기사의 문장: the nearest enemies go for the bearer")
	verify(&"crest_taunt" in _keys(f1),"기사의 도전 status")
	bow.ultimate_gauge=0;BuildItems.after_ultimate(crest,crest.combat_stats);verify(is_equal_approx(bow.ultimate_gauge,15),"궁극의 악보: other allies +15 gauge")
	bow.current_hp=0;bow.alive=false;ItemEffects.on_death(bow)
	verify(is_equal_approx(BuildItems.attack_factor(mask),1.15) and is_equal_approx(BuildItems.attack_speed(mask),1.15),"복수의 가면: +15% attack and attack speed per fallen ally")
	b.queue_free()
	b=gear_duel(tree,[[0,0,Vector2(200,400),[&"chargeHorn",&"spiritLantern"]],[0,1,Vector2(500,400),[]],[0,1,Vector2(700,700),[]]])
	var horn: BattleUnit=b.units[0];var far: BattleUnit=b.units[1];var start: float=horn.position.distance_to(far.position)
	for i in range(10):BuildItems.advance(horn,horn.combat_stats,.05)
	verify(horn.position.distance_to(far.position)<start-100,"돌격 나팔: dashes at the nearest enemy")
	ItemEffects.after_hit(horn,far,_out(3),basic,{});verify(far.stun_remaining>=1.9,"돌격 나팔: the first hit stuns 2 s")
	hp=far.current_hp;horn.position=far.position-Vector2(150,0);horn.set_state("spiritClock",.01);BuildItems.advance(horn,horn.combat_stats,.05)
	verify(far.current_hp<hp,"정령 등불: the spirit shoots every 2 s")
	b.queue_free()
	# 전설
	b=gear_duel(tree,[[0,0,Vector2(200,400),[&"volcanoHeart",&"plagueChalice"]],[0,0,Vector2(200,560),[&"permafrostScepter",&"legionBanner"]],[0,1,Vector2(300,400),[]],[0,1,Vector2(360,440),[]],[0,1,Vector2(700,700),[]]])
	var vol: BattleUnit=b.units[0];var perm: BattleUnit=b.units[1];var p1: BattleUnit=b.units[2];var p2: BattleUnit=b.units[3]
	ElementEffects.add_burn(vol,p1,30);verify(p1.state_value("burnStacks")==20,"화산의 심장: burn stacks up to 20")
	ElementEffects.add_frost(perm,p2,6);verify(p2.state_value("frozenTime")>0 and is_equal_approx(BuildItems.incoming(p2),1.25),"영구 동토의 왕홀: frozen at 6, takes +25%")
	p2.set_state("frozenTime",0.0);p1.set_state("poisonStacks",4);p1.set_state("poisonSource",vol.actor_id());p1.set_state("poisonTick",.99);hp=p1.current_hp
	ElementEffects.advance(b,.02);verify(is_equal_approx(hp-p1.current_hp,8) or hp-p1.current_hp>=7,"역병 군주의 잔: poison deals double")
	var p2hp: float=p2.current_hp;p1.current_hp=0;p1.alive=false;ItemEffects.on_death(p1)
	verify(p2.state_value("poisonStacks")>=4 and p2.current_hp<p2hp,"역병 군주의 잔 · 화산의 심장: poison moves on, the burning enemy bursts")
	verify(BuildItems.bannered(perm) and is_equal_approx(BuildItems.attack_factor(perm),1.2) and &"banner_aura" in _keys(perm),"군단장의 깃발: allies near the flag +20% attack")
	perm.position+=Vector2(400,0);verify(not BuildItems.bannered(perm),"…only near the flag")
	b.queue_free()
	b=gear_duel(tree,[[0,0,Vector2(200,400),[&"thunderHammer",&"dawnSword"]],[0,0,Vector2(200,560),[&"abyssScythe"]],[0,1,Vector2(260,400),[]],[0,1,Vector2(300,450),[]]])
	var th: BattleUnit=b.units[0];var hurt: BattleUnit=b.units[1];var q1: BattleUnit=b.units[2];var q2: BattleUnit=b.units[3]
	hurt.current_hp=hurt.max_hp*.5;var hh: float=hurt.current_hp
	for i in range(4):b.clock.elapsed+=.5;ItemEffects.after_hit(th,q1,_out(10),basic,{})
	verify(q2.state_value("shockStacks")>=2,"뇌신의 망치: every 4th basic calls lightning (shock 2)")
	verify(hurt.current_hp>hh,"여명의 성검: damage heals the ally lowest on HP")
	q1.set_state("erosionTime",2);verify(ItemEffects.sure_crit(hurt,{},q1) and not ItemEffects.sure_crit(hurt,{},q2) and not ItemEffects.sure_crit(th,{},q1),"심연의 낫: eroded targets are struck critically")
	b.queue_free()
	# 고대
	b=gear_duel(tree,[[0,0,Vector2(200,400),[&"thiefWatch"]],[0,0,Vector2(200,560),[&"soulLantern"]],[0,0,Vector2(160,640),[&"dragonEgg"]],[0,1,Vector2(300,400),[]],[0,1,Vector2(300,560),[]],[0,0,Vector2(100,300),[&"beastHide"]]])
	var watch: BattleUnit=b.units[0];var lamp: BattleUnit=b.units[1];var drake: BattleUnit=b.units[2];var w1: BattleUnit=b.units[3];var beast: BattleUnit=b.units[5]
	BuildItems._time_stop(watch);verify(w1.stun_remaining>=1.9 and &"time_stop" in _keys(w1),"시간 도둑의 회중시계: every enemy stops 2 s")
	beast.current_hp=beast.max_hp*.4;BuildItems.was_struck(beast,beast.combat_stats)
	verify(beast.state_value("beastTime")>=15 and is_equal_approx(BuildItems.attack_speed(beast),1.4) and &"beast_form" in _keys(beast),"야수의 가죽: below half HP, a beast for 15 s")
	verify(&"dragon_stage" in _keys(drake),"새끼 용 단계 status")
	var count: int=b.units.size();drake.current_hp=0;drake.alive=false;ItemEffects.on_death(drake);b._flush_spawns()
	verify(b.units.size()==count+1 and b.units[-1].character_specific_state.has("spiritOf") and &"spirit" in _keys(b.units[-1]),"영혼의 등불: a fallen ally fights on as a spirit")
	var ghost: BattleUnit=b.units[-1];ghost.invincible_remaining=0;_tick(b,10.1)
	verify(not ghost.alive and lamp.alive,"…for 10 s")
	b.queue_free()
	b=gear_duel(tree,[[0,0,Vector2(200,400),[&"blackHoleOrb",&"mirrorShield"]],[0,1,Vector2(500,300),[]],[0,1,Vector2(560,330),[]],[0,1,Vector2(520,380),[]]])
	var hole: BattleUnit=b.units[0];var gap: float=b.units[1].position.distance_to(b.units[3].position)
	BuildItems._open_hole(hole);_tick(b,1.0)
	verify(b.units[1].position.distance_to(b.units[3].position)<gap,"블랙홀 구슬: pulls the enemies together")
	b.queue_free()
	# 시스템 연계 (tower)
	var t:=TowerController.new();t.new_run(19,73);var members: Array=t.guild.all_members();var m0: GuildMemberState=members[0];var m1: GuildMemberState=members[1]
	var give:=func(kind: StringName,m: GuildMemberState) -> ItemInstance:
		var inst: ItemInstance=t.content.inventory.give(kind);inst.equipped_to_member_id=m.member_id;return inst
	var reserve: ItemInstance=give.call(&"reserveBadge",m0);var streak: ItemInstance=give.call(&"streakBelt",m1)
	var result:=BattleResult.new();result.end_reason=BattleEndReason.Value.VICTORY;result.participating_member_ids.assign([m1.member_id]);result.surviving_member_ids.assign([m1.member_id])
	var atk0: float=t.guild.member_stats(m1).attack
	BuildItems.settle(t.guild,result);BuildItems.settle(t.guild,result)
	verify(reserve.growth==2 and streak.growth==2 and is_equal_approx(t.guild.member_stats(m1).attack,atk0*1.08) and is_equal_approx(t.guild.member_stats(m0).attack,t.guild.member_stats(m0).attack),"예비대의 휘장 grows while resting, 연승의 띠 with each win")
	result.end_reason=BattleEndReason.Value.RETREAT;BuildItems.settle(t.guild,result);verify(streak.growth==0,"연승의 띠: a retreat resets it")
	var cup: ItemInstance=give.call(&"victoryCup",m1);var rookie: ItemInstance=give.call(&"rookieBadge",m1)
	m1.current_hp=t.guild.member_max_hp(m1)*.5;var exp_before: int=m1.total_exp;var gold: int=t.guild.state.gold;result.end_reason=BattleEndReason.Value.VICTORY
	BuildItems.settle(t.guild,result)
	verify(is_equal_approx(m1.current_hp,t.guild.member_max_hp(m1)*.75) or m1.current_hp>t.guild.member_max_hp(m1)*.74,"승전의 술잔: a win heals 25%")
	verify(m1.total_exp==exp_before+40,"신참의 배지: +40 EXP for a win survived")
	var map: ItemInstance=give.call(&"pioneerMap",m0);gold=t.guild.state.gold;BuildItems.on_room_discovered(t.guild);verify(t.guild.state.gold==gold+30,"개척자의 지도: +30 G a new room")
	var crown: ItemInstance=give.call(&"conquerorCrown",m0);var hp0: float=t.guild.member_max_hp(m0);BuildItems.on_floor_conquered(t.guild)
	verify(crown.growth==1 and t.guild.member_max_hp(m0)>hp0*1.04,"정복자의 왕관: +5% all stats a conquered floor")
	# 대전: 정복자의 왕관 grows as each round passes; every battle counts as a boss room (용사의 휘장).
	var cmm:=MultiMatch.new(21);var cmg: GuildManager=cmm.players[0].guild;var cmem: GuildMemberState=cmg.all_members()[0]
	var cmi: ItemInstance=InventoryService.new(cmg.state).give(&"conquerorCrown");cmi.equipped_to_member_id=cmem.member_id
	cmm._open_round();cmm._open_round()
	verify(cmi.growth==2,"정복자의 왕관 (대전): +1 each time a round passes (%d)"%cmi.growth)
	var cmb:=BattleManager.new();cmb.room_id="pvp:3";verify(BuildItems.boss_room(cmb),"용사의 휘장 (대전): every battle counts as a boss room");cmb.free()
	verify(BattleSettlement.new().death_loss(t.guild,m0)>0,"a death costs player HP")
	give.call(&"guardianOath",m0);verify(BattleSettlement.new().death_loss(t.guild,m0)==0,"수호 서약: no player HP lost for its bearer")
	give.call(&"huntLicense",m1)
	for room in t.guild.state.tower.map.rooms.values():
		if room.room_type==RoomType.BOSS:t.guild.state.tower.selected_room_id=room.room_id;break
	verify(DeploymentRules.boss_locked(t.guild,m1) and not DeploymentRules.boss_locked(t.guild,m0),"사냥 허가증: its bearer cannot go into a boss room")
	var entry:=DeploymentEntry.new();entry.member_id=m1.member_id;entry.position=Vector2(200,600)
	verify(DeploymentRules.validate(t.guild,entry,[],[])==DeploymentRules.Code.BOSS_LOCKED,"…and the deployment refuses it")
	var cleared:=BattleResult.new();cleared.end_reason=BattleEndReason.Value.VICTORY;cleared.participating_member_ids.assign([m0.member_id]);cleared.surviving_member_ids.assign([m0.member_id])
	give.call(&"goldenGoose",m0);verify(int(BuildItems.settle(t.guild,cleared).choices)==1,"황금 거위: one more reward choice")
## 0.98 전략카드 개편: kinds (소모 / 일반 / 쿨타임 N by won rooms), conditions, the loadout of
## five, unit / position / instant use, disruption by grade, 봉인의 낙인, 방벽, 망고 연회, save v10.
func cards_0980(tree: SceneTree) -> void:
	var expect: Dictionary={&"mango":["소모",&"unit_ally",70],&"shield":["일반",&"unit_ally",100],&"taunt":["일반",&"unit_ally",100],&"charge":["쿨타임 1",&"unit_ally",300],&"evade":["일반",&"unit_ally",100],&"iron":["일반",&"unit_ally",700],&"disrupt":["일반",&"unit_enemy",100],&"block":["쿨타임 2",&"unit_enemy",700],&"seal":["소모",&"unit_enemy",160],&"barrier":["쿨타임 1",&"position",300],&"feast":["소모",&"instant",900]}
	var data_ok: bool=StrategyCardCatalog.DEFINITIONS.size()==84
	for k in expect:
		var d: StrategyCardData=StrategyCardCatalog.get_card(k)
		if d==null or d.passive() or d.kind_text()!=expect[k][0] or d.usage!=expect[k][1] or d.gold_price!=expect[k][2]:data_ok=false;push_error("card data "+String(k))
	verify(data_ok,"the 11 active cards keep kind, use and price")
	verify(StrategyCardCatalog.get_card(&"iron").tags()==["일반","조건: 근접형"] and StrategyCardCatalog.get_card(&"block").tags()==["쿨타임 2"] and StrategyCardCatalog.get_card(&"block").description.contains("위험 등급 이하"),"tags: [kind] [조건]; disruption written in the effect")
	verify(StrategyCardCatalog.get_card(&"iron").description.contains("3초") and StrategyCardCatalog.get_card(&"mango").amount==.3,"old effects kept (철벽방어's 3 s is an effect number)")
	verify(DEFINITIONS_ICONS(),"every card and use mode has an icon")
	var helper:=Phase5Tests.new();helper.host=tree;var f: Dictionary=helper.fixture();helper.pause(f);f.tp.current.enemy_plans.clear()
	var tp: TurningPointManager=f.tp;var st: RunState=f.guild.state;var b: BattleManager=f.battle
	var ids: Dictionary={}
	for k in StrategyCardCatalog.DEFINITIONS:
		if not StrategyCardCatalog.get_card(k).passive():ids[k]=st.give_strategy_card(k).card_id
	var warrior: BattleUnit=b.units[0];var foe: BattleUnit=b.units[2]
	verify(StrategyCardExecutor.apply(tp,ids.mango,warrior.source_member_id,"x0").code==StrategyCardExecutor.Code.NOT_IN_HAND,"only the cards taken in can be played")
	for k in ids:tp.hand.append(ids[k])
	# Conditions: 철벽방어 needs a 근접형 ally.
	var archer=null
	for u in b.units:
		if u.team==0 and u.data.attack_range>=StrategyCardTuning.MELEE_RANGE:archer=u
	if archer!=null:verify(StrategyCardExecutor.apply(tp,ids.iron,archer.source_member_id,"x1").code==StrategyCardExecutor.Code.CONDITION,"철벽방어 refused on a ranged ally")
	verify(StrategyCardExecutor.target_hint(StrategyCardCatalog.get_card(&"iron"))=="근접형 아군을 선택하세요","the reason shown when the target does not fit")
	# Disruption by grade.
	verify(StrategyCardExecutor.hand_state(tp,st.get_strategy_card(ids.disrupt))==&"blocked","no enemy prepares a strategy: disruption cards are dimmed")
	var plan:=helper.make_plan(f,EnemyTurningPlan.SMASH);tp.current.enemy_plans.append(plan)
	verify(StrategyCardExecutor.targets(tp,StrategyCardCatalog.get_card(&"disrupt")).is_empty() and StrategyCardExecutor.targets(tp,StrategyCardCatalog.get_card(&"block"))==[foe],"교란 cannot reach a 위험 strategy, 차단 can")
	verify(StrategyCardExecutor.apply(tp,ids.disrupt,foe.actor_id(),"x2").code==StrategyCardExecutor.Code.CONDITION,"교란 refused on a 위험 strategy")
	var events: int=int(b.combat_event_counts.get(&"plan_broken",0))
	verify(tp.play(ids.block,foe.actor_id()).code==StrategyCardExecutor.Code.OK and not plan in tp.current.enemy_plans and int(b.combat_event_counts.get(&"plan_broken",0))==events+1,"차단 removes the strategy (its badge breaks)")
	verify(st.get_strategy_card(ids.block).wins_left==2 and StrategyCardExecutor.hand_state(tp,st.get_strategy_card(ids.block))==&"used","차단: used face down, 2 wins of cooldown")
	plan=helper.make_plan(f,EnemyTurningPlan.SWEEP);tp.current.enemy_plans.append(plan)
	verify(tp.play(ids.seal,foe.actor_id()).code==StrategyCardExecutor.Code.OK and st.get_strategy_card(ids.seal).consumed and tp.plan_of(foe)==null,"해제 마법서 removes even 고위험 and is consumed")
	verify(foe.state_value("planSealedThrough")==0 and StrategyCardCatalog.get_card(&"seal").display_name=="해제 마법서","…without sealing the next turning point")
	# Position: 방벽 설치.
	verify(tp.play(ids.barrier,"",Vector2(-50,300)).code==StrategyCardExecutor.Code.NO_POSITION,"방벽 outside the field is refused")
	verify(tp.play(ids.barrier,"",Vector2(400,400)).code==StrategyCardExecutor.Code.OK and b.card_walls.size()==1 and is_equal_approx(Vector2(b.card_walls[0].a).distance_to(Vector2(b.card_walls[0].b)),160),"방벽 설치: a 160-long wall")
	var shot: BattleProjectile=CharacterAbility.shoot(foe,PI,10,{"dmg":&"basic"});shot.position=Vector2(420,400);shot.velocity=Vector2(-600,0)
	var wall: Dictionary=b.card_walls[0];wall.a=Vector2(400,320);wall.b=Vector2(400,480)
	shot.previous_position=Vector2(420,400);shot.position=Vector2(390,400)
	verify(CardWalls.blocks(shot) and not shot.live,"an enemy shot crossing the wall stops")
	var own: BattleProjectile=CharacterAbility.shoot(warrior,0,10,{"dmg":&"basic"});own.previous_position=Vector2(390,400);own.position=Vector2(410,400)
	verify(not CardWalls.blocks(own),"allied shots pass")
	CardWalls.advance(b,8.1);verify(b.card_walls.is_empty(),"the wall lasts 8 s")
	# Instant: 망고 연회.
	for u in b.units:
		if u.team==0:u.current_hp=u.max_hp*.5;u.ultimate_gauge=10
	verify(tp.play(ids.feast).code==StrategyCardExecutor.Code.OK and is_equal_approx(warrior.current_hp,warrior.max_hp*.8) and is_equal_approx(warrior.ultimate_gauge,60) and st.get_strategy_card(ids.feast).consumed,"망고 연회: every ally +30% HP and +50 gauge, consumed")
	verify(not tp.hand_cards().any(func(c):return c.card_id==ids.feast),"a consumed card leaves the hand")
	# 일반 once per battle; a retried battle gives it back.
	verify(tp.play(ids.shield,warrior.actor_id()).code==StrategyCardExecutor.Code.OK and tp.play(ids.shield,warrior.actor_id()).code==StrategyCardExecutor.Code.USED,"일반: once per battle")
	var fresh:=TurningPointManager.new(b,f.guild);verify(fresh.used_cards.is_empty(),"…and ready again in the next battle")
	# Cooldowns count won rooms only.
	st.count_card_win();verify(st.get_strategy_card(ids.block).wins_left==1 and st.get_strategy_card(ids.barrier).wins_left==0,"a won room counts down every cooldown")
	# 0.99.10: the battle a card was taken into does not count toward its own cooldown.
	st.get_strategy_card(ids.barrier).wins_left=1;st.count_card_win([ids.barrier])
	verify(st.get_strategy_card(ids.barrier).wins_left==1 and st.get_strategy_card(ids.block).wins_left==0,"cooldown counts only the wins after the battle it was taken into")
	st.count_card_win();verify(st.get_strategy_card(ids.barrier).wins_left==0,"the next won room makes a 쿨타임 1 card ready")
	# 0.99.11: 치유 장판 (5 s area, 6% of max HP a second) and 압박 (enemy ultimate gauge to 0).
	for u in b.units:
		if u.team==0:u.current_hp=u.max_hp*.5
	verify(tp.play(ids.heal_zone,"",warrior.position).code==StrategyCardExecutor.Code.OK and b.card_zones.size()==1 and st.get_strategy_card(ids.heal_zone).wins_left==2,"치유 장판: a healing area at the point, 쿨타임 2")
	var hp0: float=warrior.current_hp
	CardWalls.advance_zones(b,1.0)
	verify(warrior.current_hp>hp0+warrior.max_hp*.05 and warrior.current_hp<hp0+warrior.max_hp*.07,"…allies inside heal 6% a second")
	CardWalls.advance_zones(b,4.1);verify(b.card_zones.is_empty(),"…for 5 seconds")
	foe.ultimate_gauge=70
	verify(tp.play(ids.pressure,foe.actor_id()).code==StrategyCardExecutor.Code.OK and foe.ultimate_gauge==0 and st.get_strategy_card(ids.pressure).wins_left==2,"압박: the enemy's ultimate gauge resets, 쿨타임 2")
	# Loadout: hand from the run's choice.
	st.card_loadout.assign([ids.mango,ids.shield]);var t2:=TurningPointManager.new(b,f.guild)
	verify(t2.hand==[ids.mango,ids.shield],"the hand is the loadout chosen before deployment")
	b.finish_with_reason(BattleEndReason.Value.RETREAT,-1);b.free()
	# The selection panel: five slots, cooldown cards cannot go in, 이전 구성.
	var t:=TowerController.new();t.new_run(19,73);var rs: RunState=t.guild.state
	for k in [&"disrupt",&"block",&"seal",&"barrier",&"feast"]:rs.give_strategy_card(k)
	rs.strategy_cards[-1].wins_left=1
	var panel:=CardLoadoutPanel.new();tree.root.add_child(panel);panel.open(t.guild)
	var added: int=0
	for c in rs.strategy_cards:
		if panel.add(c.card_id):added+=1
	verify(added==5 and panel.chosen.size()==5,"at most five cards")
	verify(not panel.add(rs.strategy_cards[-1].card_id) and not rs.strategy_cards[-1].card_id in panel.chosen,"a card on cooldown cannot be chosen")
	panel.confirm();verify(rs.card_loadout==panel.chosen and rs.last_card_loadout==panel.chosen,"확정 stores the loadout and the last loadout")
	rs.strategy_cards[0].consumed=true;panel.open(t.guild);panel.fill_previous()
	verify(panel.chosen.size()==4 and not rs.strategy_cards[0].card_id in panel.chosen,"이전 구성 refills, leaving out cards that are gone")
	panel.queue_free()
	# Save v10.
	var doc: Dictionary=JSON.parse_string(JSON.stringify(SaveSnapshotBuilder.capture(t,"v9",1).document))
	doc.schema_version=9;doc.run.erase("card_loadout");doc.run.erase("last_card_loadout")
	for c in doc.run.strategy_cards:c.erase("wins_left");c["used_depth"]=0;c["used_floors"]=[0];c["ready_floor"]=0
	doc.run.strategy_cards[1]["ready_floor"]=int(doc.run.tower.unlocked_floor)+3
	var charge_doc: Dictionary=doc.run.strategy_cards[1]
	var back: SaveLoadResult=SaveSnapshotLoader.restore(doc)
	var kind: StringName=StringName(charge_doc.kind);var cd: StrategyCardData=StrategyCardCatalog.get_card(kind)
	var expected: int=mini(3,cd.cooldown_wins) if cd.cooldown_type==&"cooldown" else 0
	verify(back.ok() and back.run.strategy_cards.size()==rs.strategy_cards.size() and back.run.get_strategy_card(int(charge_doc.card_id)).wins_left==expected,"v9 save: cards kept, a floor cooldown becomes wins (capped), floor records dropped")
	verify(back.ok() and back.run.card_loadout.is_empty(),"v9 save: no loadout yet")
	rs.card_loadout.assign([999]);verify(not SaveSnapshotLoader.restore(JSON.parse_string(JSON.stringify(SaveSnapshotBuilder.capture(t,"bad",1).document))).ok(),"a loadout naming an unknown card is rejected")
## 0.99: card kinds (액티브 / 패시브), use modes and cooldown types, the five passives.
func cards_0990(tree: SceneTree) -> void:
	var passives: Dictionary={&"rally":["일반",300],&"resonance":["일반",700],&"command_flag":["쿨타임 2",1500],&"indomitable":["쿨타임 3",1500],&"lunchbox":["소모",70]}
	var ok: bool=true
	for k in passives:
		var d: StrategyCardData=StrategyCardCatalog.get_card(k)
		if d==null or not d.passive() or d.usage!=&"none" or d.kind_text()!=passives[k][0] or d.gold_price!=passives[k][1] or d.type_text()!="패시브":ok=false;push_error("passive "+String(k))
	verify(ok,"five passives: 패시브, no use mode, cooldown type and price as planned")
	var all_ok: bool=true
	for k in StrategyCardCatalog.DEFINITIONS:
		var d: StrategyCardData=StrategyCardCatalog.get_card(k)
		if not d.card_kind in [&"active",&"passive"] or not d.usage in [&"unit_ally",&"unit_enemy",&"unit_any",&"position",&"instant",&"none"] or not d.cooldown_type in [&"consume",&"normal",&"cooldown"] or (d.cooldown_type==&"cooldown")!=(d.cooldown_wins>0) or (d.usage==&"none")!=d.passive():all_ok=false;push_error("axes "+String(k))
	verify(all_ok,"every card has kind, usage and cooldown type (cooldown wins only on 쿨타임)")
	verify(StrategyCardCatalog.get_card(&"shield").type_text()=="액티브 · 유닛 지정(아군)" and StrategyCardCatalog.get_card(&"block").type_text()=="액티브 · 유닛 지정(적)" and StrategyCardCatalog.get_card(&"barrier").type_text()=="액티브 · 위치 지정" and StrategyCardCatalog.get_card(&"feast").type_text()=="액티브 · 즉시 시전","type band texts")
	verify(StrategyCardCatalog.get_card(&"iron").conditions==[&"melee"] and StrategyCardCatalog.get_card(&"iron").tags().has("조건: 근접형") and StrategyCardCatalog.get_card(&"resonance").conditions.is_empty() and StrategyCardCatalog.get_card(&"block").conditions.is_empty(),"only real restrictions are conditions (차단 · 원소 공명 have none)")
	verify(StrategyCardCatalog.DEFINITIONS.values().all(func(d):return d.image=="") and StatusCatalog.ENTRIES.has(&"card_rally") and StatusCatalog.ENTRIES.has(&"card_indomitable"),"placeholder art (image path empty) and passive statuses registered")
	# A battle taken in with passives: 전열 정비 twice (applies once), 지휘 깃발, 불굴의 의지, 망고 도시락.
	var guild := GuildManager.new()
	for type in [1,1,0]:guild.create_member(type)
	var st: RunState=guild.state
	var ids: Array[int]=[]
	for k in [&"rally",&"rally",&"command_flag",&"indomitable",&"lunchbox"]:ids.append(st.give_strategy_card(k).card_id)
	st.card_loadout.assign(ids)
	var room := RoomState.new();room.add_enemy("e1",BattleManager.WARRIOR,Vector2(640,220));room.add_enemy("e2",BattleManager.ARCHER,Vector2(710,620))
	var b := BattleManager.new();b.common_combat_enabled=false;b.full_characters_enabled=false;b.auto_start=false;tree.root.add_child(b);b.set_physics_process(false)
	var plan := DeploymentPlan.new(guild)
	var members: Array=guild.all_members()
	plan.place(members[0].member_id,Vector2(100,220));plan.place(members[1].member_id,Vector2(100,620))
	var session := RoomBattleSession.new(guild,room)
	verify(session.start(plan,b,31),"a room battle with passives starts")
	verify(b.endgame_at==EndgamePhase.TOWER_START and EndgamePhase.TOWER_START==120.0,"탑 전투 reach 게임 종료 단계 at 2:00")
	var tp: TurningPointManager=b.turning
	var allies: Array=BattlePassives.allies(b)
	verify(BattlePassives.active(b)==[&"rally",&"command_flag",&"indomitable",&"lunchbox"],"passives on once per kind, in hand order")
	verify(allies.size()==2 and allies.all(func(u):return is_equal_approx(u.shield_hp,u.max_hp*.1) and is_equal_approx(u.shield_remaining,10)),"전열 정비: every ally starts with a 10% shield for 10 s (twice taken, once applied)")
	verify(st.get_strategy_card(ids[4]).consumed and st.get_strategy_card(ids[2]).wins_left==2 and tp.used_cards.has(ids[0]) and tp.used_cards.has(ids[1]),"used at battle start: 소모 consumed, 쿨타임 on cooldown, 일반 used")
	verify(tp.hand_cards().size()==5 and tp.hand_cards().all(func(c):return StrategyCardExecutor.hand_state(tp,c)==&"passive"),"passives stay in the hand as 적용 중 (the consumed one too)")
	for u in allies:u.current_hp=u.max_hp*.5;u.shield_hp=0
	verify(tp.interval==TurningPointManager.INTERVAL,"지휘 깃발 no longer changes the turning point interval")
	b.clock.elapsed=12;b.simulate(1.0);b.simulate(1.0)
	verify(tp.is_paused() and allies.all(func(u):return u.current_hp>=u.max_hp*.59),"지휘 깃발: every turning point heals the allies 10%")
	verify(StrategyCardExecutor.apply(tp,ids[0],"","p1").code==StrategyCardExecutor.Code.PASSIVE,"a passive cannot be played")
	verify(StatusCatalog.collect(allies[0]).any(func(r):return r.key==&"card_indomitable" and r.value=="준비") and StatusCatalog.collect(allies[0]).any(func(r):return r.key==&"card_command_flag"),"passive effects in the unit's status tab")
	# 불굴의 의지: the first lethal hit on an ally is ignored, then 5 s invincible; once.
	var first: BattleUnit=allies[0];var second: BattleUnit=allies[1];var hp_before: float=first.current_hp
	var got: bool=CharacterLifecycle.intercept_lethal(first,first.current_hp+999)
	verify(got and is_equal_approx(first.current_hp,hp_before) and is_equal_approx(first.invincible_remaining,5) and int(b.combat_event_counts.get(&"passive_indomitable",0))==1,"불굴의 의지: the hit is ignored and 5 s invincible, with its effect")
	verify(not CharacterLifecycle.intercept_lethal(second,second.current_hp+999),"…only for the first ally")
	verify(float(b.get_meta("passive_fired",{}).get(&"indomitable",-1.0))>=0,"its HUD icon flashes")
	# 망고 도시락: a won battle heals the deployed survivors by 15%.
	for m in [members[0],members[1]]:m.current_hp=guild.member_stats(m).max_hp*.5
	var bench: float=members[2].current_hp
	var healed: Dictionary=BattlePassives.settle(b,guild,true)
	verify(healed.size()==2 and is_equal_approx(members[0].current_hp,guild.member_stats(members[0]).max_hp*.65) and members[2].current_hp==bench,"망고 도시락: the two deployed survivors heal 15% (the bench does not)")
	verify(BattlePassives.settle(b,guild,false).is_empty(),"…nothing when the battle is not won")
	b.finish_with_reason(BattleEndReason.Value.RETREAT,-1);b.free()
	# Retry after a retreat: the consumed passive does not come back, the cooldown one stays waiting.
	var panel:=CardLoadoutPanel.new();tree.root.add_child(panel)
	if panel.owned==null:panel._ready() # The test tree is not running yet.
	panel.open(guild)
	verify(not panel.add(ids[4]) and not panel.add(ids[2]) and panel.add(ids[0]),"after a retreat: 망고 도시락 is gone, 지휘 깃발 still on cooldown, 전열 정비 ready")
	# Selection order (0.116.53): by grade, 전설 first; within a grade 액티브 → 패시브.
	st.give_strategy_card(&"shield");st.give_strategy_card(&"windstorm");panel.render()
	var grades: Array=panel.owned.get_children().map(func(t):return StrategyCardCatalog.grade_order(t.card_kind))
	var sorted_grades: Array=grades.duplicate();sorted_grades.sort()
	verify(grades==sorted_grades and StrategyCardCatalog.rarity_of(panel.owned.get_child(0).card_kind)==&"legendary","owned cards: by grade, 전설 first")
	panel.set_filter(&"passive");verify(panel.owned.get_child_count()>0 and panel.owned.get_children().all(func(t):return StrategyCardCatalog.get_card(t.card_kind).passive()),"패시브 tab shows passives only")
	panel.set_filter(&"active");verify(panel.owned.get_children().all(func(t):return not StrategyCardCatalog.get_card(t.card_kind).passive()),"액티브 tab shows actives only")
	panel.queue_free()
	# 원소 공명: two allies of one element (archers: wind); off when one falls.
	var g2 := GuildManager.new();g2.create_member(1);g2.create_member(1)
	var rid: int=g2.state.give_strategy_card(&"resonance").card_id;g2.state.card_loadout.assign([rid])
	var r2 := RoomState.new();r2.add_enemy("e1",BattleManager.WARRIOR,Vector2(640,220))
	var b2 := BattleManager.new();b2.common_combat_enabled=false;b2.full_characters_enabled=false;b2.auto_start=false;tree.root.add_child(b2);b2.set_physics_process(false)
	var p2 := DeploymentPlan.new(g2);p2.place(g2.all_members()[0].member_id,Vector2(100,220));p2.place(g2.all_members()[1].member_id,Vector2(100,620))
	verify(RoomBattleSession.new(g2,r2).start(p2,b2,7),"a battle with 원소 공명 starts")
	var archers: Array=BattlePassives.allies(b2)
	verify(BattlePassives.paired_elements(b2)==[&"wind"] and is_equal_approx(BattlePassives.outgoing(archers[0]),1.2) and int(b2.combat_event_counts.get(&"passive_resonance",0))==1,"원소 공명: wind allies deal +20%, with the lines between them")
	verify(BattlePassives.outgoing(b2.units.filter(func(u):return u.team==1)[0])==1.0,"…not the enemy")
	archers[1].alive=false
	verify(is_equal_approx(BattlePassives.outgoing(archers[0]),1.1) and StrategyCardExecutor.hand_state(b2.turning,g2.state.get_strategy_card(rid))==&"passive","…+10% per ally of the element: one left, +10%")
	b2.finish_with_reason(BattleEndReason.Value.RETREAT,-1);b2.free()
	# A 쿨타임 card starts its cooldown when it is taken into a battle, and stays playable in it.
	var g3 := GuildManager.new();g3.create_member(0);g3.create_member(0)
	var cid: int=g3.state.give_strategy_card(&"charge").card_id;var sid: int=g3.state.give_strategy_card(&"shield").card_id;g3.state.card_loadout.assign([cid,sid])
	var r3 := RoomState.new();r3.add_enemy("e1",BattleManager.WARRIOR,Vector2(640,220))
	var b3 := BattleManager.new();b3.common_combat_enabled=false;b3.full_characters_enabled=false;b3.auto_start=false;tree.root.add_child(b3);b3.set_physics_process(false)
	var p3 := DeploymentPlan.new(g3);p3.place(g3.all_members()[0].member_id,Vector2(100,220))
	RoomBattleSession.new(g3,r3).start(p3,b3,5)
	var charge: StrategyCardInstance=g3.state.get_strategy_card(cid)
	verify(charge.wins_left==1 and g3.state.get_strategy_card(sid).wins_left==0 and StrategyCardExecutor.hand_state(b3.turning,charge)==&"ready","쿨타임 1: on cooldown from the start of the battle, still ready in it")
	b3.finish_with_reason(BattleEndReason.Value.RETREAT,-1);b3.free()
	verify(not StrategyCardExecutor.availability(charge),"…and a retry after a retreat cannot take it again")
	# 미니보스 floors open the next floor only once the 미니보스 is cleared.
	var tc:=TowerController.new();tc.new_run(19,73)
	var mfloor: FloorState=tc.guild.state.tower.map.floors[2]
	var mini_room: RoomState=null
	for id in mfloor.room_ids:
		if tc.guild.state.tower.map.get_room(id).room_type==RoomType.MINIBOSS:mini_room=tc.guild.state.tower.map.get_room(id)
	var cleared: int=0
	for id in mfloor.room_ids:
		var rr: RoomState=tc.guild.state.tower.map.get_room(id)
		if rr!=mini_room and cleared<mfloor.room_ids.size()-1:rr.cleared=true;cleared+=1
	mfloor.cleared_count=cleared
	verify(mini_room!=null and cleared>=mfloor.required_clear_count and not TowerController.floor_opens_next(tc.guild.state.tower.map,mfloor),"3층: enough rooms cleared but not the 미니보스 → the next floor stays shut")
	mini_room.cleared=true;mfloor.cleared_count+=1
	verify(TowerController.floor_opens_next(tc.guild.state.tower.map,mfloor) and TowerController.milestone_name(tc.guild.state.tower.map,mfloor)=="미니보스","…clearing it opens the next floor")
	# Save v10 → v11 keeps the cards.
	var t:=TowerController.new();t.new_run(5,9);t.guild.state.give_strategy_card(&"lunchbox")
	var doc: Dictionary=JSON.parse_string(JSON.stringify(SaveSnapshotBuilder.capture(t,"v10",1).document));doc.schema_version=10
	var back: SaveLoadResult=SaveSnapshotLoader.restore(doc)
	verify(SaveMigrator.CURRENT_VERSION>=11 and back.ok() and back.run.strategy_cards.size()==t.guild.state.strategy_cards.size() and back.run.strategy_cards[-1].kind==&"lunchbox","v10 save loads as v11 with every card")
## 0.99.4: attacks are not lost to interruptions or a turret that never turns.
func attack_flow_0994(tree: SceneTree) -> void:
	var setup:=CustomBattleSetup.new();setup.add(18,0,Vector2(300,400));setup.add(0,1,Vector2(560,400))
	var b:=BattleManager.new();b.auto_start=false;b.custom_mode=true;tree.root.add_child(b);b.start_battle(setup.placements(),5);b.set_physics_process(false)
	var tank: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1]
	tank.target=foe;tank.facing=PI*.5
	for i in range(240):tank.ability.modify_movement(tank,foe,1.0/60)
	verify(absf(wrapf((foe.position-tank.position).angle()-tank.facing,-PI,PI))<.2,"탱크: the turret turns to its target while idle")
	tank.combat.cooldown=0;tank.combat_state=CombatController.State.WINDUP;tank.combat.fired=false;tank.combat.cooldown=4.0
	tank.combat.cancel(tank)
	verify(tank.combat.cooldown<=CombatController.CANCEL_COOLDOWN+.001,"a windup cut before its release keeps only a short cooldown")
	b.queue_free()
## 0.99.5: recruit prices, enemy rarity by floor, unit buffs.
func balance_0995() -> void:
	var prices_ok: bool=true
	for type in CharacterCatalog.playable():prices_ok=prices_ok and UnitRarity.price(type)==[0,2,3,5,7,15][UnitRarity.tier(type)]
	verify(prices_ok,"recruit prices: 일반 2 · 고급 3 · 희귀 5 · 영웅 7 · 전설 15 tokens (0.99.40)")
	var order_ok: bool=true
	for depth in range(15):
		var o: Array[float]=TowerMapGenerator.tier_odds(depth)
		for i in range(4):order_ok=order_ok and (o[i]>o[i+1] or o[i]==0 and o[i+1]==0)
	verify(order_ok and TowerMapGenerator.tier_odds(0)[4]==0 and TowerMapGenerator.tier_odds(14)[4]>TowerMapGenerator.tier_odds(7)[4],"enemy rarity: lower tiers always likelier, 전설 grows by floor")
	var g:=TowerMapGenerator.new();g.rng.seed=17;var low: Array=[0,0,0,0,0,0];var high: Array=[0,0,0,0,0,0]
	for n in range(400):
		low[UnitRarity.tier(g.pick(CharacterCatalog.playable(),[] as Array[EnemySpawnEntry],0))]+=1
		high[UnitRarity.tier(g.pick(CharacterCatalog.playable(),[] as Array[EnemySpawnEntry],14))]+=1
	print("ENEMY TIERS floor1 ",low.slice(1)," floor15 ",high.slice(1))
	verify(low[1]+low[2]>low[3]+low[4]+low[5] and high[4]+high[5]>low[4]+low[5],"floor 1 mostly 일반-고급, higher floors more 영웅-전설")
	verify(TowerMapGenerator.new().catalog.size()>0 and load("res://scripts/abilities/santa_ability.gd").CHARGE>1 and load("res://scripts/abilities/tank_ability.gd").ENHANCED_RADIUS>160,"산타 gauge faster, 탱크 bigger ultimate blast")
	verify(UnitBalance.max_hp(CharacterCatalog.all()[12])==floorf(400*1.2*1.4*.85*1.12*1.1+.5),"포식자 HP 400, then the 전설 +20% and +40%, then -15% (0.99.40), then +12% (0.114.42) and +10% (0.114.43)")
## 0.99.7: tower enemies wear items; 미니보스 / 보스 rooms are harder.
func enemy_items_0997() -> void:
	var r:=RandomNumberGenerator.new();r.seed=11
	var first: Array=[];var last: Array=[];var boss: Array=[];var grades_low: float=0;var grades_high: float=0
	for n in range(600):
		var a: Array[StringName]=EnemyItems.roll(r,0,&"normal");first.append(a.size())
		var b: Array[StringName]=EnemyItems.roll(r,14,&"normal");last.append(b.size())
		var c: Array[StringName]=EnemyItems.roll(r,4,&"boss");boss.append(c.size())
		for k in a:grades_low+=ItemCatalog.grade_rank(k)
		for k in b:grades_high+=ItemCatalog.grade_rank(k)
	var avg:=func(v: Array) -> float:return v.reduce(func(x,y):return x+y,0)/float(v.size())
	var low_items: int=first.filter(func(x):return x>0).size()
	print("ENEMY ITEMS floor1 avg %.2f (with items %d/600) floor15 avg %.2f boss@5 avg %.2f" % [avg.call(first),low_items,avg.call(last),avg.call(boss)])
	verify(first.all(func(x):return x<=1) and absf(low_items/600.0-.1)<.04,"floor 1: a 10% chance of one item")
	verify(avg.call(last)>avg.call(first)+1.5 and last.all(func(x):return x<=EnemyItems.MAX_ITEMS) and avg.call(boss)>avg.call(first)+1.5,"more items higher up and on bosses (at most 4)")
	verify(not EnemyItems.excluded().has(&"woodSword") and EnemyItems.excluded().has(&"pactSeal"),"no 대가 or run-economy items on enemies")
	var e:=EnemySpawnEntry.new();e.level=2;e.set_rank(&"boss");var plain: UnitCombatStats=TowerEnemyStatsAssembler.assemble(CharacterCatalog.all()[0],e)
	e.items.assign([&"leatherArmor"]);var worn: UnitCombatStats=TowerEnemyStatsAssembler.assemble(CharacterCatalog.all()[0],e)
	verify(worn.items.size()==1 and worn.level==2 and (worn.armor!=plain.armor or worn.physical_damage!=plain.physical_damage or worn.max_hp!=plain.max_hp or worn.physical_defense!=plain.physical_defense),"an enemy's items change its stats; its level is kept")
	# Every chapter boss now fights alone, so the rule is checked on the count itself.
	var with_layer:=TowerMapGenerator.new();with_layer.rng.seed=3;var on: int=with_layer.enemy_count(RoomType.BOSS,9)
	UnitBalance.enabled=false
	var without:=TowerMapGenerator.new();without.rng.seed=3;var off: int=without.enemy_count(RoomType.BOSS,9)
	UnitBalance.enabled=true
	verify(on==off+1,"보스 rooms bring one more enemy (the count rule; chapter bosses fight alone)")
## 0.99.8: conquest heals 5%, clear-reward restore smaller, enemy levels up / counts down,
## 14 sorties, 재각인 apart from the shop stock, item slots at Lv.10 and Lv.20.
func balance_0998() -> void:
	verify(is_equal_approx(TowerController.CONQUEST_HEAL,.05) and is_equal_approx(float(ClearRewards.AMOUNTS.restore[&"common"]),.10),"conquest player HP +5%; clear-reward unit HP 10% from 일반 (0.99.48)")
	verify(TowerMapGenerator.average_level(0)==1 and TowerMapGenerator.average_level(4)==8 and TowerMapGenerator.average_level(12)==28 and TowerMapGenerator.average_level(14)==33 and TowerMapGenerator.average_level(19)==44 and TowerMapGenerator.average_level(14)>floori(14*1.6+.5),"enemy level grows faster with the floor")
	var g:=TowerMapGenerator.new();g.rng.seed=5;var most: int=0
	for n in range(200):most=maxi(most,g.enemy_count(RoomType.BATTLE,14))
	verify(most==10 and g.enemy_count(RoomType.BATTLE,0)<=4,"normal rooms: at most 10 enemies on floor 15")
	verify(GrowthRules.SORTIE_BASE+GrowthRules.SORTIE_COSTS.size()==14,"sortie upgrades reach 14")
	var t:=TowerController.new();t.new_run(19,73);var m: GuildMemberState=t.guild.all_members()[0];m.stars=0
	var slots: Array=[]
	for lv in [9,10,19,20,30]:m.level=lv;slots.append(GuildMemberCombatStats.equipment_limit(m))
	verify(slots==[2,3,3,4,4] and GuildMemberCombatStats.level_slots(10)-GuildMemberCombatStats.level_slots(9)==1 and GuildMemberCombatStats.level_slots(9)-GuildMemberCombatStats.level_slots(8)==0,"item slots +1 at Lv.10 and Lv.20")
	var with: int=0;var stocked: bool=false;var copies_ok: bool=true
	for n in range(200):
		var room:=RoomState.new();room.room_id="shop_%d"%n;room.floor_index=n%15;t.content.ensure_shop(room)
		var eq: Array=room.shop.offers.filter(func(o):return o.category==&"equipment")
		var re: int=eq.filter(func(o):return o.kind==&"reengrave").size()
		if re>0:with+=1
		copies_ok=copies_ok and re<=2 and eq.size()-re>=ItemTuning.SHOP_ITEMS.x
		var ids: Array=room.shop.offers.map(func(o):return o.offer_id)
		for id in ids:stocked=stocked or ids.count(id)>1
	print("SHOP reengrave in %d/200 shops" % with)
	verify(absf(with/200.0-.5)<.1 and copies_ok and not stocked,"재각인: 1-2 extra in about half the shops, never in the item stock; offer ids unique")
## 0.116 전략카드: 집중 포화, 덫 지대, 피의 계약, 처형 선고, 유성 낙하, 중력 구슬, 올인, 연속 지휘.
func cards_0116(tree: SceneTree) -> void:
	var helper:=Phase5Tests.new();helper.host=tree;var f: Dictionary=helper.fixture(false);helper.pause(f);f.tp.current.enemy_plans.clear()
	var tp: TurningPointManager=f.tp;var st: RunState=f.guild.state;var b: BattleManager=f.battle
	var ids: Dictionary={}
	for k in [&"focus_fire",&"trap",&"blood_pact",&"chain_command",&"execute",&"meteor",&"gravity_orb",&"all_in"]:ids[k]=st.give_strategy_card(k).card_id;tp.hand.append(ids[k])
	var warrior: BattleUnit=b.units[0];var foe: BattleUnit=b.units[2]
	var foe2: BattleUnit=b.units[3]
	verify(tp.play(ids.focus_fire,foe.actor_id()).code==StrategyCardExecutor.Code.OK and b.focus_fire[0].id==foe.actor_id() and TargetSelector.new().focus_target(warrior)==foe,"집중 포화: the side aims at the marked enemy")
	verify(tp.play(ids.trap,"",foe.position+Vector2(40,0)).code==StrategyCardExecutor.Code.NO_POSITION and tp.play(ids.trap,"",Vector2(380,420)).code==StrategyCardExecutor.Code.OK,"덫 지대: never next to an enemy")
	var whp: float=warrior.current_hp
	verify(tp.play(ids.blood_pact,warrior.actor_id()).code==StrategyCardExecutor.Code.OK and is_equal_approx(whp-warrior.current_hp,warrior.max_hp*.2) and warrior.state_value("bloodPactTime")==15,"피의 계약: 최대 HP 20% for 15 s of 공격력 +40%")
	foe2.current_hp=foe2.max_hp*.5
	verify(tp.play(ids.execute,foe2.actor_id()).code==StrategyCardExecutor.Code.CONDITION,"처형 선고 needs an enemy at HP 30% or less")
	foe2.current_hp=foe2.max_hp*.25
	verify(tp.play(ids.execute,foe2.actor_id()).code==StrategyCardExecutor.Code.OK and tp.play(ids.meteor,"",foe.position).code==StrategyCardExecutor.Code.OK and tp.play(ids.gravity_orb,"",Vector2(380,80)).code==StrategyCardExecutor.Code.OK,"처형 선고, 유성 낙하, 중력 구슬 played")
	for u in b.units:
		if u.team==0:u.ultimate_gauge=0
	verify(tp.play(ids.all_in).code==StrategyCardExecutor.Code.OK and warrior.ultimate_gauge==100 and st.get_strategy_card(ids.all_in).consumed,"올인: every ally's ultimate full, consumed")
	tp.resolve();foe.current_hp=foe.max_hp;var fhp: float=foe.current_hp
	CardWalls.advance_zones(b,2.02)
	verify(is_equal_approx(fhp-foe.current_hp,foe.max_hp*.2) and foe.stun_remaining>0,"유성 낙하: 최대 HP 20% and 기절 after 2 s")
	CardWalls.advance_zones(b,1.0)
	verify(not foe2.alive or is_equal_approx(foe2.current_hp,foe2.max_hp*.05),"처형 선고: 최대 HP 20% after 3 s")
	foe.current_hp=foe.max_hp;foe.position=Vector2(380,420);CardWalls.advance_zones(b,.05)
	verify(is_equal_approx(foe.max_hp-foe.current_hp,foe.max_hp*.1) and foe.state_value("rootedUntil")-b.clock.elapsed>4.9,"덫 지대: the first enemy in takes 최대 HP 10% and 속박 5초")
	b.free()
	# 연속 지휘: the next cards of the turning point are twice as strong.
	f=helper.fixture(false);helper.pause(f);f.tp.current.enemy_plans.clear();tp=f.tp;st=f.guild.state;b=f.battle
	var chain: int=st.give_strategy_card(&"chain_command").card_id;var meteor: int=st.give_strategy_card(&"meteor").card_id;tp.hand.append_array([chain,meteor])
	verify(tp.play(chain).code==StrategyCardExecutor.Code.OK and tp.play(meteor,"",b.units[2].position).code==StrategyCardExecutor.Code.OK and is_equal_approx(float(b.card_zones[-1].pct),.4),"연속 지휘: 유성 낙하 hits for 40%")
	b.free()
	# 재사용, 지휘관의 리듬, 운명의 주사위, 단련의 방패, 역이용, 역습 준비.
	f=helper.fixture(false);helper.pause(f);f.tp.current.enemy_plans.clear();tp=f.tp;st=f.guild.state;b=f.battle
	var k2: Dictionary={}
	for k in [&"reuse",&"mango",&"fate_dice",&"temper_shield",&"usurp",&"shield"]:k2[k]=st.give_strategy_card(k).card_id;tp.hand.append(k2[k])
	var w: BattleUnit=b.units[0];var e: BattleUnit=b.units[2]
	b.set_meta("passives",[&"rhythm"])
	var speed0: float=EquipmentCombatEffects.attack_speed(w)
	w.current_hp=w.max_hp*.3
	verify(tp.play(k2.reuse).code==StrategyCardExecutor.Code.OK and tp.play(k2.mango,w.actor_id()).code==StrategyCardExecutor.Code.OK and StrategyCardExecutor.hand_state(tp,st.get_strategy_card(k2.mango))==&"ready","재사용: the next card comes back as a copy")
	verify(tp.play(k2.mango,w.actor_id()).code==StrategyCardExecutor.Code.OK and st.get_strategy_card(k2.mango).consumed and tp.copies.is_empty(),"…played once more, then gone")
	verify(is_equal_approx(EquipmentCombatEffects.attack_speed(w),speed0*(1+.2*3)/(1.0)) or EquipmentCombatEffects.attack_speed(w)>speed0*1.5,"지휘관의 리듬: 공격속도 +20% for every active card")
	verify(tp.play(k2.fate_dice).code==StrategyCardExecutor.Code.OK and int(b.combat_event_counts.get(&"card_dice",0))==1,"운명의 주사위 rolls")
	st.synergy_state["temper_shield"]=3
	verify(tp.play(k2.temper_shield,w.actor_id()).code==StrategyCardExecutor.Code.OK and is_equal_approx(w.shield_hp,90) and int(st.synergy_state.temper_shield)==4,"단련의 방패: 보호막 60 +10 a use before")
	var plan2:=helper.make_plan(f,EnemyTurningPlan.SMASH);tp.current.enemy_plans.append(plan2)
	verify(tp.play(k2.usurp,e.actor_id()).code==StrategyCardExecutor.Code.OK and tp.plan_of(e)==null and tp.current.stolen.size()==1,"역이용 takes the strategy")
	tp.countered_serial=tp.serial;var shield_before: float=w.shield_hp
	verify(tp.play(k2.shield,w.actor_id()).get("countered",false) and is_equal_approx(w.shield_hp,shield_before) and StrategyCardExecutor.hand_state(tp,st.get_strategy_card(k2.shield))==&"used","역습 준비: the first card is spent for nothing")
	var taker: BattleUnit=b.find_actor(String(tp.current.stolen[0].actor));taker.position=e.position-Vector2(90,0)
	tp.resolve()
	verify(tp.current.stolen.is_empty() and not taker.strategy_cast.is_empty() and taker.strategy_cast.kind==EnemyTurningPlan.SMASH,"…the nearest ally runs the stolen 강타")
	b.free()
	f=helper.fixture(false);b=f.battle;b.set_meta("passives",[&"training"])
	var won:=BattleResult.new();won.end_reason=BattleEndReason.Value.VICTORY;var m0: GuildMemberState=f.guild.all_members()[0];won.participating_member_ids.assign([m0.member_id]);var exp0: int=m0.total_exp
	verify(BattlePassives.train(b,f.guild,won)==80 and m0.total_exp==exp0+80,"훈련 교본: a won battle gives its units 경험치 +80")
	b.free()
	verify(not &"counter" in StrategyCardCatalog.roll_many(RandomNumberGenerator.new(),31,StrategyCardCatalog.banned(f.guild.state)),"역습 준비 never drops outside 멀티 대전")
	# 손이 미끄러짐, 강풍, 완전 치유, 부활, 매드무비.
	f=helper.fixture(false);helper.pause(f);f.tp.current.enemy_plans.clear();tp=f.tp;st=f.guild.state;b=f.battle
	var k3: Dictionary={}
	for k in [&"slip",&"windstorm",&"full_heal",&"revive"]:k3[k]=st.give_strategy_card(k).card_id;tp.hand.append(k3[k])
	var a0: BattleUnit=b.units[0];var a1: BattleUnit=b.units[1];var e0: BattleUnit=b.units[2];var e1: BattleUnit=b.units[3]
	verify(tp.play(k3.slip,e0.actor_id()).code==StrategyCardExecutor.Code.OK and WeaponDrop.lost(e0),"손이 미끄러짐: 놓침")
	var ehp: float=e1.current_hp
	verify(tp.play(k3.windstorm).code==StrategyCardExecutor.Code.OK and WeaponDrop.lost(e1) and e1.current_hp==ehp,"강풍: 놓침 at once, no damage while paused")
	a0.current_hp=a0.max_hp*.2;a0.set_state("burnStacks",5.0);a0.set_state("slowTime",3.0);a0.stun_remaining=2
	verify(tp.play(k3.full_heal,a0.actor_id()).code==StrategyCardExecutor.Code.OK and a0.current_hp==a0.max_hp and is_equal_approx(a0.shield_hp,a0.max_hp*.2) and a0.state_value("burnStacks")==0 and a0.state_value("slowTime")==0 and a0.stun_remaining==0,"완전 치유: HP full, 보호막 20%, debuffs gone")
	verify(tp.play(k3.revive).code==StrategyCardExecutor.Code.NO_EFFECT,"부활 needs a fallen ally")
	var php: float=st.player_hp
	a1.current_hp=0;a1.alive=false;a1.announce_death(e0)
	verify(a1.state_value("diedAt")>0 and st.player_hp<php,"the fall time is kept; the fall cost player HP")
	verify(tp.play(k3.revive).code==StrategyCardExecutor.Code.OK and a1.alive and is_equal_approx(a1.current_hp,a1.max_hp*.45) and st.get_strategy_card(k3.revive).consumed and is_equal_approx(st.player_hp,php),"부활: back at HP 45%, the player HP given back, consumed")
	tp.resolve();e1.current_hp=ehp;CardWalls.advance_zones(b,.016)
	verify(is_equal_approx(ehp-e1.current_hp,60) and b.card_zones.is_empty(),"…피해 60 once the battle goes on")
	b.free()
	f=helper.fixture(false);b=f.battle;b.set_meta("passives",[&"mad_movie"])
	var s0: BattleUnit=b.units[0];var s1: BattleUnit=b.units[1];s0.max_hp=s1.max_hp*2
	s1.alive=false
	verify(is_equal_approx(BattlePassives.mad_movie(s0),1.09) and BattlePassives.mad_movie(s1)==1.0,"매드무비: the strongest ally gets +9% for each fallen ally")
	b.free()
	cards_0116_4(tree)
## The fourth batch: 비장의 카드, 빈손의 지휘관, 무기 가로채기, 전염, 잔향, 과부하, 빚 계약, 현상금, 보험,
## 미끼 인형, 모방.
func cards_0116_4(tree: SceneTree) -> void:
	var helper:=Phase5Tests.new();helper.host=tree;var f: Dictionary=helper.fixture(false);helper.pause(f);f.tp.current.enemy_plans.clear()
	var tp: TurningPointManager=f.tp;var st: RunState=f.guild.state;var b: BattleManager=f.battle
	var a0: BattleUnit=b.units[0];var a1: BattleUnit=b.units[1];var e0: BattleUnit=b.units[2];var e1: BattleUnit=b.units[3]
	var ids: Dictionary={}
	for k in [&"shield",&"slip",&"disarm",&"contagion",&"overload",&"bounty",&"decoy"]:ids[k]=st.give_strategy_card(k).card_id
	tp.hand.assign([ids.shield]);b.set_meta("passives",[&"sole_card",&"empty_hand",&"echo"]);b.set_meta("empty_slots",3)
	verify(tp.play(ids.shield,a0.actor_id()).code==StrategyCardExecutor.Code.OK and is_equal_approx(a0.shield_hp,200),"비장의 카드: the only active card counts twice")
	verify(is_equal_approx(BattlePassives.empty_hand(a0),1.18) and BattlePassives.empty_hand(e0)==1.0,"빈손의 지휘관: 공격력 +6% for each empty slot")
	tp.hand.append_array([ids.slip,ids.disarm,ids.contagion,ids.overload,ids.bounty,ids.decoy])
	verify(tp.play(ids.disarm,e0.actor_id()).code==StrategyCardExecutor.Code.CONDITION,"무기 가로채기 needs 놓침")
	tp.play(ids.slip,e0.actor_id())
	verify(tp.play(ids.disarm,e0.actor_id()).code==StrategyCardExecutor.Code.OK and e0.lost_sword.get("seized",false) and (a0.state_value("seizeTime")==15 or a1.state_value("seizeTime")==15),"…the nearest ally takes the weapon: 공격력 +20% for 15 s")
	e0.position=CharacterPersistence.vector(e0.lost_sword.point);WeaponDrop.advance(e0,1.0)
	verify(WeaponDrop.lost(e0) and not WeaponDrop.move(e0,.1),"the enemy never gets it back")
	e1.position=e0.position+Vector2(80,0);e0.set_state("burnStacks",5.0);e0.set_state("burnSource",a0.actor_id());e0.set_state("slowTime",3.0)
	verify(tp.play(ids.contagion,e0.actor_id()).code==StrategyCardExecutor.Code.OK and e1.state_value("burnStacks")==5 and e1.state_value("slowTime")==3 and str(e1.character_specific_state.get("burnSource",""))==a0.actor_id(),"전염: the debuffs go to the enemies around")
	a0.ultimate_gauge=50;a0.current_hp=a0.max_hp*.5
	verify(tp.play(ids.overload,a0.actor_id()).code==StrategyCardExecutor.Code.OK and a0.ultimate_gauge==100 and is_equal_approx(a0.current_hp,a0.max_hp*.65) and a0.state_value("overloadStun")==3,"과부하: full gauge, HP 0.3% per spilled 1%")
	verify(tp.play(ids.bounty,e1.actor_id()).code==StrategyCardExecutor.Code.OK and e1.state_value("cardBountyGold")==350 and e1.state_value("cardBountyTime")==10,"현상금: 350 G on an ordinary enemy for 10 s")
	var spot: Vector2=e0.position+Vector2(0,60);var count: int=b.units.size()
	verify(tp.play(ids.decoy,"",spot).code==StrategyCardExecutor.Code.OK and b.units.size()==count+1,"미끼 인형 stands up")
	var doll: BattleUnit=b.units[-1]
	verify(doll.character_specific_state.has("decoyTime") and is_equal_approx(doll.max_hp,maxf(a0.max_hp,a1.max_hp)*.5) and e1.taunted_member_id==doll.actor_id(),"…HP 50% of the toughest ally, the enemies around go for it")
	tp.resolve()
	a1.ultimate_gauge=0;BattlePassives.echo(a0)
	verify(a1.ultimate_gauge==15,"잔향: the nearest ally gets 궁극기 게이지 +15%")
	BattlePassives.after_ultimate(a0)
	verify(a0.stun_remaining>=2.9 and a0.state_value("overloadStun")==0,"…과부하: 기절 3초 once its ultimate is over")
	f.room.floor_index=0;var gold0: int=st.gold;e1.receive_damage(e1.current_hp+e1.shield_hp+999,a0)
	verify(st.gold-gold0>=350,"…killed in time: 골드 +350")
	StrategyEffects.advance(doll,6.0)
	verify(not doll.alive,"the doll is gone after its time")
	b.free()
	# 보험 and 빚 계약.
	f=helper.fixture(false);b=f.battle;st=f.guild.state;b.set_meta("passives",[&"insurance",&"debt"])
	var hp0: float=st.player_hp;var u: BattleUnit=b.units[0];var full: float=f.session.settlement.death_loss(f.guild,f.guild.get_member(u.source_member_id))
	u.receive_damage(u.current_hp+u.shield_hp+999,b.units[2])
	verify(full>0 and is_equal_approx(hp0-st.player_hp,full*.5),"보험: a fall costs half the player HP")
	var g0: int=st.gold
	verify(BattlePassives.debt(b,f.guild,BattleEndReason.Value.VICTORY).gold==400 and st.gold==g0+400,"빚 계약: a win pays 골드 +400")
	hp0=st.player_hp
	verify(BattlePassives.debt(b,f.guild,BattleEndReason.Value.RETREAT).hp==10 and is_equal_approx(hp0-st.player_hp,10),"…a retreat costs player HP 10 more")
	b.free()
	# 하이리스크 하이리턴 / 최정예.
	f=helper.fixture(false);b=f.battle;st=f.guild.state;b.set_meta("passives",[&"high_risk",&"elite_squad"])
	var ally: BattleUnit=b.units[0];var g1: int=st.gold;var t1: int=st.tokens
	verify(is_equal_approx(BattlePassives.taken(ally),1.35) and BattlePassives.taken(b.units[2])==1.0,"하이리스크 하이리턴: allies take +35%")
	BattlePassives.win_cards(b,f.guild,BattleEndReason.Value.VICTORY)
	verify(st.gold==g1+650+400 and st.tokens==t1+3,"…a win pays 골드 +650 · 토큰 +2, 최정예 골드 +400 · 토큰 +1")
	b.free()
	# 잠입 / 최정예: the sortie limit of the confirmed loadout.
	var rs:=RunState.new();var inf: int=rs.give_strategy_card(&"infiltrate").card_id;var eli: int=rs.give_strategy_card(&"elite_squad").card_id
	rs.card_loadout.assign([inf]);var plus: int=StrategyCardCatalog.room_sortie(rs,3)
	rs.card_loadout.assign([eli]);var minus: int=StrategyCardCatalog.room_sortie(rs,3)
	rs.card_loadout.assign([eli]);var floor_one: int=StrategyCardCatalog.room_sortie(rs,1)
	verify(plus==4 and minus==2 and floor_one==1,"잠입 +1, 최정예 -1 출정 (never below 1)")
	# New mango and shield cards; 무기 가로채기 never on a boss.
	f=helper.fixture(false);helper.pause(f);f.tp.current.enemy_plans.clear();tp=f.tp;st=f.guild.state;b=f.battle
	var w0: BattleUnit=b.units[0];var big: int=st.give_strategy_card(&"big_mango").card_id;var endless: int=st.give_strategy_card(&"endless_mango").card_id;var sp: int=st.give_strategy_card(&"shield_plus").card_id;tp.hand.append_array([big,endless,sp])
	w0.current_hp=w0.max_hp*.1
	verify(tp.play(big,w0.actor_id()).code==StrategyCardExecutor.Code.OK and is_equal_approx(w0.current_hp,w0.max_hp*.65) and st.get_strategy_card(big).consumed,"대용량 망고주스!: 최대 HP 55%, consumed")
	verify(tp.play(endless,w0.actor_id()).code==StrategyCardExecutor.Code.OK and is_equal_approx(w0.current_hp,w0.max_hp) and not st.get_strategy_card(endless).consumed,"무제한 망고주스!: 35%, not consumed")
	verify(tp.play(sp,w0.actor_id()).code==StrategyCardExecutor.Code.OK and is_equal_approx(w0.shield_hp,350),"강화 보호막: 보호막 350")
	var boss_unit: BattleUnit=b.units[2];WeaponDrop.drop(boss_unit,w0);if boss_unit.combat_stats==null:boss_unit.combat_stats=UnitCombatStats.from_table(boss_unit.data)
	boss_unit.combat_stats.rank=&"boss"
	verify(not StrategyCardExecutor.target_condition(tp,StrategyCardCatalog.get_card(&"disarm"),boss_unit),"무기 가로채기: never on a boss")
	b.free()
	# 모방 (멀티 대전).
	f=helper.fixture(false);helper.pause(f);f.tp.current.enemy_plans.clear();tp=f.tp;st=f.guild.state;b=f.battle
	var other:=GuildManager.new();var tp2:=TurningPointManager.new(b,other,1);tp.pair(tp2);tp2._open(tp)
	var mimic: int=st.give_strategy_card(&"mimic").card_id;tp.hand.append(mimic)
	var r1: int=other.state.give_strategy_card(&"reuse").card_id;var r2: int=other.state.give_strategy_card(&"chain_command").card_id;tp2.hand.append_array([r1,r2])
	verify(tp2.play(r1).code==StrategyCardExecutor.Code.OK and tp.play(mimic).code==StrategyCardExecutor.Code.OK and tp.mimic_copies.size()==1 and st.get_strategy_card(tp.mimic_copies[0]).kind==&"reuse","모방: the rival's first card comes as a copy")
	var copy: int=tp.mimic_copies[0]
	tp2.play(r2)
	verify(tp.mimic_copies.size()==1,"…only its first card")
	tp.resolve()
	verify(tp.mimic_copies.is_empty() and not copy in tp.hand and st.get_strategy_card(copy).consumed,"…the copy is gone when the turning point ends")
	b.free()
func DEFINITIONS_ICONS() -> bool:
	for k in StrategyCardCatalog.DEFINITIONS:
		if ArenaIcon.texture(String(k))==null:return false
	for k in ["use_unit","use_place","use_instant","card_back"]:
		if ArenaIcon.texture(k)==null:return false
	return true
## 무한의 칼날: critical hits ignore 30% of the defense; the stat lines are on the item.
func setup_edge_check() -> void:
	var e:=CustomBattleSetup.new();e.add(0,0,Vector2(200,200));var plain: UnitCombatStats=e.stats_for(e.entries[0]);e.equip(int(e.entries[0].id),&"infinityEdge")
	var worn: UnitCombatStats=e.stats_for(e.entries[0])
	verify(is_equal_approx(worn.crit-plain.crit,.2) and is_equal_approx(worn.crit_damage-plain.crit_damage,.6) and worn.physical_damage>plain.physical_damage,"무한의 칼날: +15% physical, +20%p critical, +60% critical damage")

## 강화된 샷건 마스터 (0.99.21): the shotgun's boss — 9-pellet fan, 빠른 장전, 폭발 슬러그 탄약.
func shotgun_master(tree: SceneTree) -> void:
	const M = preload("res://scripts/abilities/shotgun_master_ability.gd")
	var t:=CharacterCatalog.SHOTGUN_MASTER
	verify(CharacterCatalog.all()[t].display_name=="강화된 샷건 마스터" and not t in CharacterCatalog.playable() and t in TowerMapGenerator.MINIBOSS_TYPES,"a boss unit: never recruited or an ordinary enemy, a 미니보스 candidate")
	var b:=duel(tree,[[t,1,Vector2(400,400)],[0,0,Vector2(250,400)],[4,0,Vector2(520,600)]])
	step(b,.05)
	var boss: BattleUnit=b.units[0];var near: BattleUnit=b.units[1];var far: BattleUnit=b.units[2]
	for u in b.units:u.combat.cooldown=999
	boss.combat.aim_angle=PI;var before: int=b.projectiles.size()
	boss.ability.release_basic(boss)
	verify(b.projectiles.size()-before==M.PELLETS and boss.state_value("ammo")==1,"a shot is a fan of %d pellets" % M.PELLETS)
	verify(not boss.ability.can_ultimate(boss,near),"빠른 장전 waits until it has to reload")
	boss.ability.release_basic(boss)
	verify(boss.state_value("ammo")==0 and is_equal_approx(boss.state_value("reloadRemaining"),M.RELOAD) and boss.ability.can_ultimate(boss,near),"two shots, then a reload; now 빠른 장전 may be used")
	boss.ability.release_ultimate(boss,{},0)
	verify(boss.state_value("ammo")==2 and boss.state_value("reloadRemaining")==0 and is_equal_approx(boss.shield_hp,boss.max_hp*M.SHIELD) and not boss.strategy_dash.is_empty() and boss.strategy_dash.direction.dot((near.position-boss.position).normalized())>.9,"빠른 장전: reloaded at once, a dash at the target and a shield")
	b.free()
	# 폭발 슬러그 탄약: every turning point, whatever the roll.
	var s:=duel(tree,[[t,1,Vector2(400,400)],[0,0,Vector2(300,400)],[4,0,Vector2(150,430)],[2,0,Vector2(400,700)]])
	step(s,.05)
	var master: BattleUnit=s.units[0];master.source_enemy_id="boss"
	for u in s.units:u.combat.cooldown=999;StatusController.stun(u,99)
	var always: bool=true
	for seed_value in range(20):
		var rng:=RandomNumberGenerator.new();rng.seed=seed_value
		var plan: EnemyTurningPlan=EnemyStrategyPlanner.plan(master,0.0,rng,5,&"elite",false)
		always=always and plan!=null and plan.plan_type==EnemyTurningPlan.SLUG
	verify(always and EnemyTurningPlan.TIERS[EnemyTurningPlan.SLUG]==EnemyTurningPlan.HIGH,"the boss uses its own strategy at every turning point (even at the bottom of the tower, past the 고위험 cap)")
	var rng:=RandomNumberGenerator.new();rng.seed=1
	var slug: EnemyTurningPlan=EnemyStrategyPlanner.plan(master,.5,rng)
	slug.source_enemy_id="boss"
	for u in s.units.slice(1):u.max_hp=5000;u.current_hp=5000
	var hp: Array=s.units.map(func(u):return u.current_hp)
	EnemyPlanExecutor.execute(slug,s)
	for i in range(80):EnemyPlanExecutor.advance(master,1.0/60)
	var close: BattleUnit=s.units[1];var wide: BattleUnit=s.units[2];var aside: BattleUnit=s.units[3]
	verify(close.current_hp<float(hp[1]) and wide.current_hp<float(hp[2]) and aside.current_hp==float(hp[3]),"a wide fan: the ones in front are hit, the one off to the side is not")
	verify(close.state_value("burnStacks")>=EnemyTurningPlan.SLUG_NEAR_BURN and wide.state_value("burnStacks")>=EnemyTurningPlan.SLUG_BURN and wide.state_value("burnStacks")<EnemyTurningPlan.SLUG_NEAR_BURN,"화상 7 up close, 4 further out")
	s.free()
	var found: bool=false
	for seed_value in range(6):
		var c:=TowerController.new();c.new_run(100+seed_value,7)
		for room in c.guild.state.tower.map.rooms.values():
			if room.room_type==RoomType.MINIBOSS and room.encounter.enemies.any(func(e):return e.unit_type_id==t and e.rank==&"elite"):found=true
			if room.room_type!=RoomType.MINIBOSS and room.encounter.enemies.any(func(e):return e.unit_type_id==t):found=false;break
	verify(found,"it leads some 미니보스 rooms, and no other room")

## Zoom and pan (0.99.22): one rule set for the battle camera and the placing view (ViewZoom).
func view_zoom(tree: SceneTree) -> void:
	var z:=ViewZoom.new();z.visible=Rect2(0,-150,800,1100);z.content=Rect2(-60,-60,920,920);z.reset()
	verify(z.transform()==Transform2D.IDENTITY,"zoom 1 changes nothing")
	var finger:=Vector2(120,90);var held: Vector2=z.under(finger)
	z.zoom_by(2,finger)
	verify(z.transform()*held==finger or (z.transform()*held).distance_to(finger)<20,"the point under the fingers stays (as far as the field allows)")
	z.pan_by(Vector2(5000,5000))
	var shown: Rect2=Rect2(z.under(z.visible.position),z.visible.size/z.zoom)
	verify(z.content.encloses(shown.grow(-.5)),"zoomed in, the screen never leaves the field and its fringe (no gap at the edges)")
	z.zoom_by(10,Vector2(400,400))
	verify(is_equal_approx(z.zoom,z.max_zoom),"zoom stops at its limit")
	for i in range(120):z.relax(1.0/60,1,6)
	verify(z.zoom==1 and z.transform()==Transform2D.IDENTITY,"relaxing goes back to the whole view")
	# In battle a zoom eases back by itself a moment after the fingers leave; at a turning point it stays.
	var board:=CustomBattleBoard.new();board.setup=CustomBattleSetup.new();board.size=Vector2(400,560);tree.root.add_child(board)
	var lb:=BattleManager.new();lb.auto_start=false;lb.custom_mode=true;board.add_child(lb)
	var ls:=CustomBattleSetup.new();ls.add(0,0,Vector2(300,400));ls.add(0,1,Vector2(500,400))
	lb.start_battle(ls.placements(),5);lb.set_physics_process(false);board.battle=lb;board.editing=false;board._process(.016)
	var cam: ArenaCameraController=board.presentation.camera
	cam.user_zoom_by(2,Vector2(400,100))
	for i in range(10):board._process(.1)
	verify(cam.user_zoom>=cam.user_zoom_max-.01 and cam.user_zoom>1.4,"a battle zoom holds while the player looks")
	for i in range(40):board._process(.1)
	verify(cam.user_zoom==1,"…then eases back to the whole field by itself")
	lb.clock.state=BattleClock.State.TURNING_PAUSED;board._process(.016)
	cam.user_zoom_by(2,Vector2(400,100))
	for i in range(60):board._process(.1)
	verify(cam.user_zoom>1.9,"at a turning point the zoom stays until the player changes it")
	board.queue_free()
	# 출정 확장 bought while placing counts at once.
	var t:=TowerController.new();t.new_run(19,73)
	var plan:=DeploymentPlan.new(t.guild,[])
	plan.sortie_rule=func():return GrowthRules.sortie_limit(t.guild.state)
	var members: Array=t.guild.all_members()
	for i in range(3):plan.place(members[i].member_id,Vector2(80+i*90,120))
	var refused: bool=plan.place(members[3].member_id,Vector2(80,300))==DeploymentRules.Code.SORTIE_FULL
	t.guild.state.sortie_level+=1
	verify(refused and plan.place(members[3].member_id,Vector2(80,300))==DeploymentRules.Code.OK,"a sortie upgrade during deployment lets one more unit go out in this battle")

## 왕실 전사 (0.99.23): 1챕터 보스 — phase 2 guards and their absorption, alternating strategies.
## Chapter clear / floor conquest banners: a tap skips them.
func banner_skip() -> void:
	var d:=TowerSceneDirector.new();d.context("run","","route")
	for kind in ["chapter","conquest"]:
		verify(d.enqueue({"kind":kind,"key":kind,"title":"t","kicker":"k","detail":""}),"%s banner plays"%kind)
		d.advance(.1)
		verify(d.skip_recruit() and d.active.is_empty(),"a tap skips the %s banner"%kind)
	d.free()
## Inventory: long-press an item and slide it onto a unit card equips it on that unit.
func item_drag_equip(tree: SceneTree) -> void:
	var s:=MultiScreen.new();tree.root.add_child(s)
	var c=s.game.players[0]
	for i in range(2):c.guild.create_member(i*5+3)
	var inv:=InventoryService.new(c.guild.state);var kind: StringName=CustomBattleSetup.equippable_items()[0];inv.give(kind)
	for i in 10:await tree.process_frame
	s.open_guild();var p: GuildManagementPanel=s.guild_panel;p.show_tab("inventory")
	for i in 10:await tree.process_frame
	var item: ItemInstance=c.guild.state.inventory.filter(func(x):return x.kind==kind)[0]
	var slot: ArenaCard=p.inventory_grid.get_node("item_%d"%item.item_id);var target: ArenaCard=p.roster.get_child(1)
	var mouse:=func(at: Vector2,down: bool) -> InputEventMouseButton:
		var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;e.position=at;return e
	var move:=func(at: Vector2) -> InputEventMouseMotion:
		var e:=InputEventMouseMotion.new();e.position=at;e.button_mask=MOUSE_BUTTON_MASK_LEFT;return e
	var from: Vector2=slot.get_global_rect().get_center();var drop: Vector2=target.get_global_rect().get_center()+Vector2(0,50)
	p._input(mouse.call(from,true));p._input(move.call(from+Vector2(0,40)));p._hold_item(.5);p._input(mouse.call(drop,false))
	verify(item.equipped_to_member_id.is_empty(),"a quick swipe on an item does not drag it")
	p._input(mouse.call(from,true));p._hold_item(.35)
	verify(p.item_ghost!=null and p.item_ghost.visible,"holding an item lifts its icon")
	p._input(move.call(drop));p._input(mouse.call(drop,false))
	verify(item.equipped_to_member_id==String(target.name) and p.item_ghost.state in ["land",""],"…and letting go on a unit card equips it on that unit (the icon settles into it)")
	# Sliding an item up towards the units picks it at once (no hold).
	var second: ItemInstance=inv.give(kind);for i in 5:await tree.process_frame
	slot=p.inventory_grid.get_node("item_%d"%second.item_id);from=slot.get_global_rect().get_center();target=p.roster.get_child(0);drop=target.get_global_rect().get_center()+Vector2(0,50)
	p._input(mouse.call(from,true));p._input(move.call(from+Vector2(0,-30)))
	verify(p.item_hold.get("active",false),"sliding an item up picks it at once")
	p._input(move.call(drop));p._input(mouse.call(drop,false))
	verify(second.equipped_to_member_id==String(target.name),"…and it equips where it is let go")
	# Letting go just off a card (within GuildManagementPanel.DROP_MARGIN) still lands on it; the
	# list under the item does not scroll while it is held.
	var third: ItemInstance=inv.give(kind);for i in 5:await tree.process_frame
	slot=p.inventory_grid.get_node("item_%d"%third.item_id);from=slot.get_global_rect().get_center();target=p.roster.get_child(1)
	var tr: Rect2=target.get_global_rect();drop=Vector2(tr.get_center().x,tr.end.y+20)+Vector2(0,50)
	var sv: int=p.inventory_scroll.scroll_vertical
	p._input(mouse.call(from,true));p._hold_item(.35);p.inventory_scroll.scroll_vertical=sv+40;p._hold_item(.016)
	verify(p.inventory_scroll.scroll_vertical==sv,"…the inventory list stays put while an item is held")
	p._input(move.call(drop));p._input(mouse.call(drop,false))
	verify(third.equipped_to_member_id==String(target.name),"…and a drop a little off the unit card still equips it there")
	s.queue_free();await tree.process_frame
## Placing: long-press a unit card and slide it onto the field places that unit where its icon is
## let go; a quick swipe does not.
func card_drag_deploy(tree: SceneTree) -> void:
	var screen: RoomBattleScreen=load("res://scenes/room_battle.tscn").instantiate();tree.root.add_child(screen)
	screen.card_stage=false
	for i in 6:await tree.process_frame
	screen.plan.clear()
	var card: ArenaCard=screen.roster.get_child(1);var id: String=card.name
	var mouse:=func(at: Vector2,down: bool) -> InputEventMouseButton:
		var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;e.position=at;return e
	var move:=func(at: Vector2) -> InputEventMouseMotion:
		var e:=InputEventMouseMotion.new();e.position=at;e.button_mask=MOUSE_BUTTON_MASK_LEFT;return e
	var from: Vector2=card.get_global_rect().get_center()
	var zone: Vector2=screen.board.get_global_transform()*(screen.board.board_rect().position+screen.board.board_rect().size*Vector2(.2,.5))
	# A quick swipe: nothing is placed.
	screen._input(mouse.call(from,true));screen._input(move.call(from+Vector2(40,0)));screen._hold_card(.5);screen._input(mouse.call(zone,false))
	verify(screen.roster.is_visible_in_tree() and screen.plan.get_entry(id)==null,"a quick swipe on a unit card does not drag it")
	screen._input(mouse.call(from,true));screen._hold_card(.35)
	verify(screen.card_ghost!=null and screen.card_ghost.visible and screen.board.selected_id==id,"holding a unit card lifts its icon and selects the unit")
	screen._input(move.call(zone));screen._input(mouse.call(zone,false))
	var entry=screen.plan.get_entry(id)
	verify(entry!=null and entry.position.distance_to(screen.board.logical_point(screen.board.get_global_transform().affine_inverse()*(zone-Vector2(0,screen.card_ghost.radius+22))))<1 and screen.card_ghost.state in ["land",""],"…and letting go on the field places it under the icon (the icon settles there)")
	# Sliding a card up towards the field drags it at once (no hold).
	card=screen.roster.get_child(2);id=card.name;from=card.get_global_rect().get_center()
	zone=screen.board.get_global_transform()*(screen.board.board_rect().position+screen.board.board_rect().size*Vector2(.3,.6))
	screen._input(mouse.call(from,true));screen._input(move.call(from+Vector2(4,-30)))
	verify(screen.card_hold.get("active",false) and screen.board.selected_id==id,"sliding a unit card up lifts it at once")
	screen._input(move.call(zone));screen._input(mouse.call(zone,false))
	verify(screen.plan.get_entry(id)!=null,"…and places it where it is let go")
	screen.queue_free();await tree.process_frame
## 왕실 전사 after a retreat: its second phase does not come again, and the guards it called stay
## in the room (saved with it) for the next attempt.
func royal_retreat(tree: SceneTree) -> void:
	var tc:=TowerController.new();tc.new_run(19,73)
	var room: RoomState=null
	for f in tc.guild.state.tower.map.floors:
		for id in f.room_ids:
			var r: RoomState=tc.guild.state.tower.map.rooms[id]
			if room==null and r.encounter!=null and r.encounter.enemies.size()==1 and r.encounter.enemies[0].unit_type_id==CharacterCatalog.ROYAL_WARRIOR:room=r
	var start := func(seed_value: int) -> Array:
		var b := BattleManager.new();b.auto_start=false;tree.root.add_child(b);b.set_physics_process(false)
		var plan := DeploymentPlan.new(tc.guild);plan.place(tc.guild.all_members()[0].member_id,Vector2(120,400))
		var session := RoomBattleSession.new(tc.guild,room)
		return [b,session,session.start(plan,b,seed_value)]
	var first: Array=start.call(11);var b: BattleManager=first[0]
	var king: BattleUnit=b.units.filter(func(u):return u.team==1)[0]
	verify(first[2] and king.data.type_id==CharacterCatalog.ROYAL_WARRIOR,"the chapter boss room starts")
	b.clock.elapsed=15.0;king.current_hp=king.max_hp*.4;king.ability.tick(king,.05);b._flush_spawns()
	var guards: Array=b.units.filter(func(u):return u.alive and u.character_specific_state.has("royalGuardOf"))
	guards[0].receive_damage(guards[0].max_hp*.5,null);guards[1].alive=false;guards[1].current_hp=0
	b.clock.elapsed=25.0
	verify(first[1].request_retreat() and first[1].settlement_status==BattleSettlement.Status.APPLIED,"retreat after phase 2 settles")
	var kept: Array=room.living_enemies().filter(func(e):return e.unit_type_id==0)
	var king_state: EnemyRoomState=room.enemy_state[king.source_enemy_id]
	verify(kept.size()==3 and room.encounter.enemies.size()==4 and float(king_state.persistent_state.get("royalPhase",0))>=2,"three living guards stay in the room; the king remembers its phase")
	verify(kept.all(func(e):return e.combat_stats!=null and str(e.persistent_state.get("royalGuardOf",""))==king.actor_id() and float(e.persistent_state.get("royalAbsorbLeft",-1))>0),"guards keep their master and the time left")
	verify(SaveValidator.validate_room(room).is_empty(),"the room with its guards is still a valid save: "+SaveValidator.validate_room(room))
	b.queue_free()
	var second: Array=start.call(12);var b2: BattleManager=second[0]
	var king2: BattleUnit=b2.units.filter(func(u):return u.team==1 and u.data.type_id!=0)[0]
	var before: int=b2.units.size()
	king2.ability.tick(king2,.05);b2._flush_spawns()
	verify(second[2] and b2.units.filter(func(u):return u.team==1 and u.data.type_id==0 and u.alive).size()==3,"the guards are on the field again")
	verify(b2.units.size()==before and int(b2.combat_event_counts.get(&"royal_phase",0))==0,"phase 2 does not come again after the retreat")
	b2.finish_with_reason(BattleEndReason.Value.RETREAT,-1);b2.queue_free();await tree.process_frame
func royal_warrior(tree: SceneTree) -> void:
	const R = preload("res://scripts/abilities/royal_warrior_ability.gd")
	var t:=CharacterCatalog.ROYAL_WARRIOR
	verify(CharacterCatalog.all()[t].display_name=="왕실 전사" and not t in CharacterCatalog.playable(),"a boss unit, never recruited")
	var b:=duel(tree,[[t,1,Vector2(500,400)],[0,0,Vector2(200,400)],[1,0,Vector2(120,650)]])
	step(b,.05)
	var king: BattleUnit=b.units[0]
	for u in b.units:u.combat.cooldown=999
	verify(king.state_value("royalPhase")<2,"phase 1 at full HP")
	king.current_hp=king.max_hp*.45
	step(b,.05)
	var guards: Array=b.units.filter(func(u):return u.alive and str(u.character_specific_state.get("royalGuardOf",""))==king.actor_id())
	verify(king.state_value("royalPhase")>=2 and guards.size()==R.GUARDS and guards.all(func(g):return g.data.type_id==0 and g.team==king.team) and int(b.combat_event_counts.get(&"royal_phase",0))==1,"at half HP: phase 2 and four 전사 guards at its side")
	king.current_hp=king.max_hp*.2;var before: float=king.current_hp
	guards[0].current_hp=0;guards[0].receive_damage(9999,null)
	for g in guards:if g.alive:g.set_state("royalAbsorbAt",0.0)
	step(b,.05)
	verify(guards.all(func(g):return not g.alive) and absf(king.current_hp-before-king.max_hp*R.ABSORB_HEAL*3)<2,"the guards still standing are absorbed: +10%% HP each (3 left → +30%%)")
	king.current_hp=king.max_hp*.3;step(b,.05)
	verify(b.units.filter(func(u):return str(u.character_specific_state.get("royalGuardOf",""))==king.actor_id()).size()==R.GUARDS,"phase 2 comes once")
	b.free()
	var s:=duel(tree,[[t,1,Vector2(500,400)],[0,0,Vector2(420,400)],[1,0,Vector2(100,700)]])
	step(s,.05)
	var boss: BattleUnit=s.units[0];boss.source_enemy_id="king"
	for u in s.units:u.combat.cooldown=999
	for u in s.units.slice(1):u.max_hp=5000;u.current_hp=5000
	var kinds: Array=[]
	for i in range(3):kinds.append(EnemyStrategyPlanner.plan(boss,.3,RandomNumberGenerator.new()).plan_type)
	verify(kinds==[EnemyTurningPlan.LEAP,EnemyTurningPlan.BLESSING,EnemyTurningPlan.LEAP],"every turning point it takes the other of its two strategies")
	boss.set_state("exclusiveTurn",0.0)
	var leap: EnemyTurningPlan=EnemyStrategyPlanner.plan(boss,.3,RandomNumberGenerator.new());leap.source_enemy_id="king"
	var far: BattleUnit=s.units[2];var hp: float=far.current_hp
	verify(CharacterPersistence.vector(leap.metadata.center).distance_to(far.position)<1,"도약 후 내려치기 aims at the farthest foe")
	EnemyPlanExecutor.execute(leap,s)
	for i in range(40):EnemyPlanExecutor.advance(boss,1.0/60)
	verify(boss.position.distance_to(far.position)<80 and far.current_hp<hp,"…it lands there and slams")
	var bless: EnemyTurningPlan=EnemyStrategyPlanner.plan(boss,.3,RandomNumberGenerator.new());bless.source_enemy_id="king"
	var taken: float=CombatRules.taken(boss);var attack: float=CombatRules.attack_factor(boss)
	EnemyPlanExecutor.execute(bless,s)
	verify(bless.plan_type==EnemyTurningPlan.BLESSING and is_equal_approx(CombatRules.taken(boss),taken*.95) and is_equal_approx(CombatRules.attack_factor(boss),attack*1.1) and StatusCatalog.collect(boss).any(func(r):return r.key==&"royal_blessing"),"왕실의 축복: 10초간 받는 피해 -5%, 공격력 +10%")
	boss.ability.tick(boss,10.1)
	verify(is_equal_approx(CombatRules.taken(boss),taken),"…for ten seconds")
	s.free()
	var c:=TowerController.new();c.new_run(31,9)
	var rooms: Array=c.guild.state.tower.map.rooms.values()
	var boss_rooms: Array=rooms.filter(func(r):return r.room_type==RoomType.BOSS);boss_rooms.sort_custom(func(a,b):return a.floor_index<b.floor_index)
	var mini_rooms: Array=rooms.filter(func(r):return r.room_type==RoomType.MINIBOSS);mini_rooms.sort_custom(func(a,b):return a.floor_index<b.floor_index)
	verify(boss_rooms.size()==4 and range(4).all(func(i):return boss_rooms[i].encounter.enemies.size()==(5 if i==2 else 1) and boss_rooms[i].encounter.enemies.all(func(e):return e.rank==&"boss") and boss_rooms[i].encounter.enemies[0].unit_type_id==(CharacterCatalog.BLACK_HUNTER if i==1 else CharacterCatalog.STEEL_KNIGHT if i==2 else t) and boss_rooms[i].encounter.enemies[0].rank==&"boss"),"every chapter's 보스 방: its boss alone (2챕터 검은 사냥꾼, 3챕터 강철기사 5명)")
	verify(mini_rooms.size()>=3 and mini_rooms.all(func(r):return r.encounter.enemies[0].unit_type_id==TowerMapGenerator.CHAPTER_MINIBOSS[r.floor_index/5+1]) and TowerMapGenerator.CHAPTER_MINIBOSS[2]==CharacterCatalog.GIANT_SLIME,"each chapter's 미니보스: 샷건 마스터, 2챕터는 거대 슬라임")
	verify(boss_rooms[0].encounter.enemies[0].level<boss_rooms[1].encounter.enemies[0].level and boss_rooms[1].encounter.enemies[0].level<boss_rooms[2].encounter.enemies[0].level and mini_rooms[0].encounter.enemies[0].level<mini_rooms[-1].encounter.enemies[0].level,"…stronger by level chapter after chapter")
	# 챕터 보스 버프: from chapter 2 the boss gets more levels and HP, more each chapter.
	var lv_ok: bool=true
	for r in boss_rooms:
		var ch: int=r.floor_index/5+1
		if r.encounter.enemies[0].level!=TowerMapGenerator.average_level(r.floor_index)+ChapterBossBuff.level(ch):lv_ok=false
	verify(lv_ok and ChapterBossBuff.level(1)==0 and ChapterBossBuff.level(3)-ChapterBossBuff.level(2)<ChapterBossBuff.level(4)-ChapterBossBuff.level(3),"챕터 보스 버프: boss levels +0 / +2 / +5 / +9")
	var plain:=EnemySpawnEntry.new();plain.unit_type_id=t;plain.set_rank(&"boss");plain.level=20;plain.enemy_id="9:a/enemy_000"
	var hp_now: float=TowerEnemyStatsAssembler.assemble(CharacterCatalog.all()[t],plain).max_hp
	var hp_ch1: float=hp_now/(1+ChapterBossBuff.hp(2))
	verify(ChapterBossBuff.hp(2)>0 and hp_now>hp_ch1*1.15,"챕터 보스 버프: chapter 2 boss HP +20%")
	var mini_ok: bool=true
	for r in mini_rooms:
		var ch: int=r.floor_index/5+1;var m: EnemySpawnEntry=r.encounter.enemies[0]
		if m.level!=TowerMapGenerator.average_level(r.floor_index)+ChapterBossBuff.mini_level(ch) and m.level!=TowerMapGenerator.average_level(r.floor_index)+ChapterBossBuff.mini_level(ch)-1 and m.level!=TowerMapGenerator.average_level(r.floor_index)+ChapterBossBuff.mini_level(ch)+1:mini_ok=false
		if not is_equal_approx(m.hp_multiplier,2.5*(1+ChapterBossBuff.mini_hp(ch))*ChapterBossBuff.MINI_EXTRA_HP):mini_ok=false
	verify(mini_ok,"챕터 보스 버프: 미니보스 levels +1 / +3 / +6, HP +15% / +35% / +65%")

## Clear rewards never offer the same reward twice (0.99.23).
func clear_reward_choices() -> void:
	var run:=RunState.new();var ok: bool=true
	for seed_value in range(300):
		var rng:=RandomNumberGenerator.new();rng.seed=seed_value
		var out: Array=ClearRewards.roll(rng,run,ItemRewards.odds(seed_value%15,&"common"),4)
		var types: Array=out.map(func(e):return ClearRewards.parse(e).type).filter(func(k):return ClearRewards.AMOUNTS.has(k))
		for k in types:if types.count(k)>1:ok=false
		for e in out:if out.count(e)>1:ok=false
	verify(ok,"300 reward rolls: no repeated reward, at most one of each amount kind")

## 시너지 (0.99.27): counted from the player's deployed units (copies each count), stepped, given to
## that side for that battle only; enemies and bosses have none.
func synergy(tree: SceneTree) -> void:
	var glad: StringName=SynergyCatalog.GLADIATOR
	verify(CharacterCatalog.playable().all(func(t):return SynergyCatalog.of(t).filter(func(k):return SynergyCatalog.is_main(k)).size()<=3) and SynergyCatalog.of(CharacterCatalog.ROYAL_WARRIOR).is_empty(),"0~3 메인 synergies per unit (bosses none)")
	verify(SynergyCatalog.of(40).has(glad) and SynergyCatalog.of(40).has(SynergyCatalog.BLAZE) and SynergyCatalog.of(14)==[glad,SynergyCatalog.ECHO,SynergyCatalog.BLADE] and SynergyCatalog.of(32).has(SynergyCatalog.BLAZE),"불의 검사: 용병단 + 타오르는 힘; 검객 용병단 · 검술; 화염방사기 타오르는 힘")
	verify(SynergyCatalog.counts([0,0,0,1]).get(glad,0)==1 and SynergyCatalog.counts([0,10,14,0]).get(glad,0)==3 and SynergyCatalog.tier(glad,1)==0 and SynergyCatalog.tier(glad,2)==1 and SynergyCatalog.tier(glad,6)==2 and SynergyCatalog.tier(glad,7)==3,"the same unit counts once; 검투사 steps 2 / 4 / 7")
	# 용병단 · 검술 2: melee hits +10% for allies, +15% for 검술 units; enemies untouched.
	var b:=duel(tree,[[14,0,Vector2(200,300)],[64,0,Vector2(200,500)],[1,0,Vector2(150,400)],[0,0,Vector2(250,650)],[0,1,Vector2(600,400)],[1,1,Vector2(650,450)]])
	for u in b.units.filter(func(v):return v.team==0):u.source_member_id="m%d"%u.battle_id
	SynergyCatalog.apply(b)
	var warrior: BattleUnit=b.units[0];var archer: BattleUnit=b.units[2];var foe: BattleUnit=b.units[4]
	var melee: Dictionary={"tags":[&"melee"],"kind":&"physical"}
	verify(b.synergy_tiers[0].get(glad,0)==1 and is_equal_approx(SynergyCatalog.flat_points(warrior,melee).x,30) and is_equal_approx(SynergyCatalog.flat_points(archer,melee).x,22),"검술 2: melee +15% on its units, +10% on other allies")
	verify(is_equal_approx(SynergyCatalog.flat_points(archer,{"tags":[&"projectile"],"kind":&"physical"}).x,0) and is_equal_approx(SynergyCatalog.flat_points(foe,melee).x,0),"…other hits and the enemies unchanged")
	verify(int(b.combat_event_counts.get(&"synergy",0))==3 and StatusCatalog.collect(warrior).any(func(r):return r.key==&"synergy") and is_equal_approx(warrior.synergy_attack,1.25*1.15) and is_equal_approx(archer.synergy_attack,1.0),"one 시너지 event per active synergy (용병단, 메아리, 검술); shown in the unit's status; 용병단 공격력 ×1.25 · 메아리 ×1.15 on their units (%s)"%warrior.synergy_attack)
	b.free()
	# 활력 2 (힐러 + 저주받은 자): healing received +12% on them, +8% on the others.
	var w:=duel(tree,[[5,0,Vector2(200,300)],[67,0,Vector2(200,500)],[0,0,Vector2(150,400)],[0,1,Vector2(600,400)]])
	for u in w.units.filter(func(v):return v.team==0):u.source_member_id="m%d"%u.battle_id
	var before: Array=w.units.map(func(u):return u.healing_received)
	SynergyCatalog.apply(w)
	verify(is_equal_approx(w.units[0].healing_received,before[0]*1.35) and is_equal_approx(w.units[2].healing_received,before[2]*1.25) and is_equal_approx(w.units[3].healing_received,before[3]),"활력 2: healing received +12% / +8%")
	w.free()
	# 금단의 기술 and 장비 work from the guild (player HP, worn items).
	var t:=TowerController.new();t.new_run(19,73);t.guild.state.player_hp=60
	var g:=duel(tree,[[25,0,Vector2(200,300)],[45,0,Vector2(200,500)],[43,0,Vector2(150,400)],[30,0,Vector2(150,600)],[0,1,Vector2(600,400)]])
	var ids: Array=[]
	for u in g.units.filter(func(v):return v.team==0):
		var m: GuildMemberState=t.guild.create_member(u.data.type_id);u.source_member_id=m.member_id;ids.append(m.member_id)
	var legend: ItemInstance=t.content.inventory.give(&"sovereignSword");legend.equipped_to_member_id=ids[0]
	var common: ItemInstance=t.content.inventory.give(&"staff");common.equipped_to_member_id=ids[1];common.enhance=1
	SynergyCatalog.apply(g,t.guild)
	verify(is_equal_approx(g.synergy_attack[0],(1+.03+.015+.015)*(1+40*.004)),"장비 2 (전설 +2%, 일반 +1%, 강화 +1%) × 금단의 기술 1단계 (HP 40 잃음 → +8%)")
	verify(is_equal_approx(SynergyCatalog.attack_factor(g.units[0]),g.synergy_attack[0]*1.3) and is_equal_approx(SynergyCatalog.attack_factor(g.units[4]),1.0),"the side's attack only")
	g.free()
	# 타오르는 힘 연쇄발화: a fire kill burns the nearest enemy (step 1).
	var f:=duel(tree,[[40,0,Vector2(150,400)],[32,0,Vector2(150,500)],[0,1,Vector2(500,400)],[1,1,Vector2(560,420)],[2,1,Vector2(700,700)]])
	for u in f.units.filter(func(v):return v.team==0):u.source_member_id="m%d"%u.battle_id
	SynergyCatalog.apply(f)
	var tank: BattleUnit=f.units[0];var victim: BattleUnit=f.units[2];var near: BattleUnit=f.units[3];var far: BattleUnit=f.units[4]
	for u in f.units:u.combat.cooldown=999
	victim.current_hp=1;var hp_near: float=near.current_hp;var hp_far: float=far.current_hp
	f.damage_resolver.resolve(tank,victim,500,{"dmg":&"basic","critical":false,"impulse":0})
	verify(not victim.alive and near.current_hp<hp_near and near.state_value("burnStacks")>=SynergyCatalog.CHAIN_BURN and far.current_hp==hp_far and int(f.combat_event_counts.get(&"synergy_chain",0))==1,"연쇄발화: the nearest enemy takes fire and 화상; the far one does not")
	f.free()

## 0.99.28 synergies: 압박, 특수부대, 서리, 몬스터, 강인한 결의, 사수, 짜릿한 힘.
func synergy_more(tree: SceneTree) -> void:
	verify(SynergyCatalog.of(18)==[SynergyCatalog.SQUAD,SynergyCatalog.DESTROY,SynergyCatalog.SIGHTLINE] and SynergyCatalog.of(7).has(SynergyCatalog.MIGHT) and SynergyCatalog.of(7).has(SynergyCatalog.SQUAD) and SynergyCatalog.of(27)==[SynergyCatalog.CITY,SynergyCatalog.RESOLVE,SynergyCatalog.FOCUS] and SynergyCatalog.of(13)==[SynergyCatalog.FLARE,SynergyCatalog.GEAR,SynergyCatalog.BOOM] and SynergyCatalog.of(15).has(SynergyCatalog.SQUAD) and SynergyCatalog.of(46).is_empty(),"탱크 특수부대 · 파괴; 샷건 무력 + 특수부대; 기관사 도시 · 강인한 결의 · 집중; 폭탄 산화 · 장비 · 폭발!; 소형 위성 특수부대; 놓침 none")
	var side:=func(b: BattleManager):
		for u in b.units.filter(func(v):return v.team==0):u.source_member_id="m%d"%u.battle_id
	# 압박 2 (은하 + 금단의 연구원): damage over time +8%.
	var p:=duel(tree,[[22,0,Vector2(200,300)],[45,0,Vector2(200,500)],[0,1,Vector2(600,400)]]);side.call(p);SynergyCatalog.apply(p)
	verify(is_equal_approx(SynergyCatalog.flat_points(p.units[0],{"tags":[&"dot"],"kind":&"magic"}).x,12),"압박 2: 지속 +8%")
	p.free()
	# 특수부대 2 · 집행자 2: crit chance +5%, no ultimate charge; 일제사격 once per 특수부대 unit.
	var q:=duel(tree,[[6,0,Vector2(150,300)],[23,0,Vector2(150,450)],[3,0,Vector2(150,600)],[0,0,Vector2(200,400)],[0,1,Vector2(600,400)],[1,1,Vector2(650,500)]]);side.call(q);SynergyCatalog.apply(q)
	for u in q.units:u.combat.cooldown=999
	verify(is_equal_approx(SynergyCatalog.crit_chance(q.units[3]),.08) and is_equal_approx(SynergyCatalog.ult_charge(q.units[3]),0.0),"집행자 2: 치명타 확률 +5% · 특수부대: 궁극기 충전 없음")
	verify(is_equal_approx(SynergyCatalog.crit_damage(q.units[3]),.15) and SynergyCatalog.DEFS[SynergyCatalog.EXECUTOR].crit_damage==[.15,.35,.90],"집행자: 치명타 피해량 +15% / +35% / +90%")
	verify(SynergyCatalog.DEFS[SynergyCatalog.SQUAD].steps==[2,4,6,8] and SynergyCatalog.DEFS[SynergyCatalog.SQUAD].attack==[.25,.50,.85,1.55] and SynergyCatalog.DEFS[SynergyCatalog.SQUAD].volley==[1,1,2,4],"특수부대 2/4/6/8: 공격력 +25/50/85/155%, 일제사격 1/1/2/4발")
	verify(SynergyCatalog.DEFS[SynergyCatalog.GLADIATOR].steps==[2,4,7,10] and SynergyCatalog.DEFS[SynergyCatalog.GLADIATOR].attack==[.25,.50,.95,1.90] and SynergyCatalog.DEFS[SynergyCatalog.GLADIATOR].king_hold==[18.0,17.0,14.0,10.0],"용병단 2/4/7/10: 공격력 +25/50/95/190%, 검의 왕 18/17/14/10초")
	q.emit_combat_event(&"ultimate",q.units[3].position,{"actor":q.units[3].actor_id(),"type":0})
	verify(int(q.combat_event_counts.get(&"synergy_shot",0))==2,"일제사격: each of the two 특수부대 units shoots once")
	q.free()
	# 강인한 결의 2 (수호자 + 성기사): max HP +15% / +10%, taken off again when the battle is saved.
	var r:=duel(tree,[[4,0,Vector2(150,300)],[16,0,Vector2(150,450)],[1,0,Vector2(150,600)],[0,1,Vector2(600,400)]]);side.call(r)
	var hp: Array=r.units.map(func(u):return u.max_hp)
	SynergyCatalog.apply(r)
	verify(is_equal_approx(r.units[0].max_hp,hp[0]+roundf(hp[0]*.35)) and is_equal_approx(r.units[2].max_hp,hp[2]+roundf(hp[2]*.25)) and r.units[0].current_hp==r.units[0].max_hp and is_equal_approx(r.units[3].max_hp,hp[3]),"강인한 결의 2: 최대 HP +15% / +10%, filled")
	var result:=BattleResult.new();result.capture_member(r.units[0])
	verify(is_equal_approx(r.units[0].max_hp,hp[0]) and float(result.final_hp_by_member_id[r.units[0].source_member_id])<=hp[0],"…and it comes off when the battle is saved")
	r.free()
	# 사냥꾼 2 (석궁 + 바운티 헌터): every 4th basic attack of a 사냥꾼 unit adds a golden shot; 제압 stuns the strongest foe.
	var m:=duel(tree,[[34,0,Vector2(150,300)],[44,0,Vector2(150,500)],[0,0,Vector2(150,650)],[0,1,Vector2(400,400)],[4,1,Vector2(420,560)]]);side.call(m);SynergyCatalog.apply(m)
	var archer: BattleUnit=m.units[0];var foe: BattleUnit=m.units[3];foe.max_hp=9999;foe.current_hp=9999
	var strong: BattleUnit=m.units[3] if m.units[3].max_hp*maxf(1,UnitStatTable.damage_stat(m.units[3],UnitStatTable.main_kind(0)))>m.units[4].max_hp*maxf(1,UnitStatTable.damage_stat(m.units[4],UnitStatTable.main_kind(4))) else m.units[4]
	verify(strong.stun_remaining<=0,"제압 waits for the BATTLE stamp…")
	SynergyCatalog.tick(m,SynergyCatalog.SUPPRESS_DELAY+.05)
	verify(strong.stun_remaining>=1.9 and strong.stun_remaining<=2.0 and int(m.combat_event_counts.get(&"hunter_suppress",0))==1,"…then the strongest foe is stunned 2 s")
	for n in range(4):SynergyCatalog.after_hit(archer,foe,{"skill":&"basic","tags":[&"projectile"]},{"attack_token":100+n})
	verify(int(m.combat_event_counts.get(&"support_shot",0))==1 and foe.current_hp<9999,"보조사격: the 4th basic attack fires a golden shot")
	SynergyCatalog.after_hit(archer,foe,{"skill":&"basic","tags":[&"projectile"]},{"attack_token":103})
	verify(archer.synergy_hits==4,"…one count per attack, not per target hit")
	for n in range(8):SynergyCatalog.after_hit(m.units[2],foe,{"skill":&"basic","tags":[&"projectile"]},{"attack_token":200+n})
	verify(int(m.combat_event_counts.get(&"support_shot",0))==1,"…only 사냥꾼 units fire it")
	m.free()
	# 햄스터: seeds every 3 s (1 + 1 per 10% attack speed); eating one heals it and the nearest ally and spits a seed; 흡입! eats them all.
	var ham:=duel(tree,[[CharacterCatalog.HAMSTER,0,Vector2(150,400)],[0,0,Vector2(180,520)],[0,1,Vector2(600,400)]])
	var hm: BattleUnit=ham.units[0];var mate: BattleUnit=ham.units[1]
	hm.combat_stats.attack_speed=1.2;hm.current_hp=50;mate.current_hp=50;hm.position=Vector2(-500,-500)
	hm.ability.tick(hm,HamsterAbility.SEED_EVERY+.01)
	verify(HamsterAbility.seeds(hm).size()==3 and not hm.ability.can_attack(hm,ham.units[2]),"해바라기 씨!: 1 + 2 seeds at 공격속도 +20%; no attack of its own")
	hm.position=CharacterPersistence.vector(HamsterAbility.seeds(hm)[0]);var shots0: int=ham.projectiles.size();hm.ability.tick(hm,.01)
	var gain: float=HamsterAbility.heal_amount(hm)
	verify(HamsterAbility.seeds(hm).size()==2 and is_equal_approx(hm.current_hp,minf(hm.max_hp,50+gain)) and is_equal_approx(mate.current_hp,minf(mate.max_hp,50+gain)) and ham.projectiles.size()==shots0+1,"…eating one: HP +%d for it and the nearest ally, and a seed is spat"%int(gain))
	verify(is_equal_approx(gain,HamsterAbility.HEAL+HamsterAbility.HEAL_PER_LEVEL*maxi(0,hm.combat_stats.level)),"…30 + 5 per level")
	hm.position=Vector2(-500,-500);hm.ability.release_ultimate(hm,{},0)
	verify(HamsterAbility.seeds(hm).is_empty() and ham.projectiles.size()==shots0+3,"흡입!: every seed eaten at once")

	# 방황: it never walks at the enemy; after eating it stands still a moment to spit.
	hm.position=Vector2(150,400);hm.character_specific_state.erase("spitPause")
	verify(hm.ability.modify_movement(hm,ham.units[2],.1) and hm.velocity.length()>0,"방황: with no seed it wanders by itself")
	hm.character_specific_state["seeds"]=[CharacterPersistence.point(Vector2(150,200))];hm.character_specific_state.erase("seedGoal")
	hm.ability.modify_movement(hm,ham.units[2],.1);verify(hm.velocity.normalized().dot(Vector2.UP)>.5,"…and runs to a seed, not to the enemy")
	hm.position=Vector2(150,200);hm.ability.tick(hm,.01);hm.ability.modify_movement(hm,ham.units[2],.1)
	verify(hm.velocity==Vector2.ZERO and absf(angle_difference(hm.facing,(ham.units[2].position-hm.position).angle()))<.01,"…after eating it stops and faces the enemy")
	hm.ability.modify_movement(hm,ham.units[2],HamsterAbility.SPIT_PAUSE);hm.ability.modify_movement(hm,ham.units[2],.1);verify(hm.velocity.length()>0,"…then wanders on")
	ham.free()
	# 몰락한 척후병: 칼날 stacks (+0.2% damage taken each); 칼날의 저주: attack speed +40%, 10 magic damage per 5 칼날.
	var sc:=duel(tree,[[CharacterCatalog.FALLEN_SCOUT,0,Vector2(150,400)],[0,1,Vector2(600,400)]])
	var scout: BattleUnit=sc.units[0];var mark: BattleUnit=sc.units[1];mark.max_hp=9999;mark.current_hp=9999
	for n in range(5):scout.ability.dealt_damage(scout,mark,1,{"dmg":&"basic"})
	verify(int(mark.state_value("scoutBlades"))==5 and mark.current_hp==9999 and is_equal_approx(scout.ability.attack_rate(scout),1.0),"칼날: one stack a hit; no bonus outside the curse")
	var bare: float=CombatRules.taken(mark)/(1+5*FallenScoutAbility.BLADE_TAKEN);mark.set_state("scoutBlades",0.0);var plain: float=CombatRules.taken(mark);mark.set_state("scoutBlades",5.0)
	verify(is_equal_approx(bare,plain) and is_equal_approx(CombatRules.taken(mark),plain*1.01),"칼날 5: 받는 피해 +1%")
	scout.ability.release_ultimate(scout,{},0)
	verify(is_equal_approx(scout.ability.attack_rate(scout),1.4) and is_equal_approx(scout.state_value("bladeCurseTime"),9.0),"칼날의 저주: 9 s, 공격속도 +40%")
	scout.ability.dealt_damage(scout,mark,1,{"dmg":&"basic"})
	verify(mark.current_hp<9999 and int(mark.state_value("scoutBlades"))==6 and int(sc.combat_event_counts.get(&"blade_curse_hit",0))==1,"…a basic hit adds magic damage for 5 칼날")
	scout.ability.tick(scout,9.1);verify(not FallenScoutAbility.cursed(scout),"…and ends after 9 s")
	verify(UnitRarity.tier(CharacterCatalog.HAMSTER)==1 and UnitRarity.tier(CharacterCatalog.FALLEN_SCOUT)==3 and SynergyCatalog.of(CharacterCatalog.FALLEN_SCOUT).has(SynergyCatalog.RUIN) and SynergyCatalog.of(CharacterCatalog.FALLEN_SCOUT).has(SynergyCatalog.ARCHER) and SynergyCatalog.of(CharacterCatalog.HAMSTER).has(SynergyCatalog.WILD) and SynergyCatalog.of(CharacterCatalog.HAMSTER).has(SynergyCatalog.LUCK),"햄스터 일반 · 야생 · 행운; 척후병 희귀 · 파멸자 · 사수")
	sc.free()
	# 서리귀: 혹한의 숨결 puffs spread in a cone, slow down and fade; touching foes take damage every 0.6 s.
	var fgb:=duel(tree,[[CharacterCatalog.FROST_GHOST,0,Vector2(150,400)],[0,1,Vector2(600,400)]])
	var fg: BattleUnit=fgb.units[0];var fgf: BattleUnit=fgb.units[1];fgf.max_hp=9999;fgf.current_hp=9999
	fg.combat.aim_angle=0;fg.ability.release_basic(fg)
	var puffs: Array=FrostGhostAbility.mist(fg);var ys: Array=puffs.map(func(p):return float(p.vy))
	verify(puffs.size()==FrostGhostAbility.PUFFS and ys.min()<-50 and ys.max()>50,"혹한의 숨결: %d puffs fanned out in a cone"%FrostGhostAbility.PUFFS)
	var v0: float=Vector2(float(puffs[0].vx),float(puffs[0].vy)).length();fg.ability.projectile_tick(fg,.5)
	verify(Vector2(float(puffs[0].vx),float(puffs[0].vy)).length()<v0*.4,"…they slow down")
	fgf.position=Vector2(float(puffs[3].x),float(puffs[3].y));fg.ability.projectile_tick(fg,.01);var fh1: float=fgf.current_hp
	fg.ability.projectile_tick(fg,.3);var fh2: float=fgf.current_hp;fg.ability.projectile_tick(fg,.35)
	verify(fh1<9999 and is_equal_approx(fh2,fh1) and fgf.current_hp<fh2,"…a foe in the mist takes damage every 0.6 s")
	var fgs: Dictionary=UnitStatTable.spec(CharacterCatalog.FROST_GHOST,&"basic");verify(fgs.kind==&"magic" and [&"ice",&"dark",&"dot",&"area"].all(func(x):return x in fgs.tags),"…magic · ice · dark · dot · area")
	fg.ability.projectile_tick(fg,FrostGhostAbility.PUFF_LIFE*1.2);verify(FrostGhostAbility.mist(fg).is_empty(),"…and fade away")
	# A fallen (or stunned) ghost's mist still fades, harmlessly: it used to stay on the map.
	fg.ability.release_basic(fg);fg.alive=false;var fh3: float=fgf.current_hp
	fgf.position=Vector2(float(FrostGhostAbility.mist(fg)[3].x),float(FrostGhostAbility.mist(fg)[3].y));fg.ability.projectile_tick(fg,.05)
	verify(fgf.current_hp==fh3,"…a fallen ghost's mist does no harm")
	for i in range(60):fg.ability.projectile_tick(fg,.05)
	verify(FrostGhostAbility.mist(fg).is_empty(),"…and fades away too");fg.alive=true
	# 얼어붙은 원념: the nearest foe is frozen, after damage for each frost stack it held.
	fgf.current_hp=9999;fgf.set_state("frostStacks",6);fgf.set_state("frostDecay",4)
	fg.ability.release_ultimate(fg,{},0)
	var fg_lost: float=9999-fgf.current_hp
	verify(fgf.state_value("frozenTime")>0 and fg_lost>0,"얼어붙은 원념: frozen, after damage for its 6 빙결 스택")
	fgf.set_state("frozenTime",0);fgf.stun_remaining=0;fgf.current_hp=9999;fgf.set_state("frostStacks",0);fg.ability.release_ultimate(fg,{},0)
	verify(fgf.state_value("frozenTime")>0 and is_equal_approx(fgf.current_hp,9999),"…with no 빙결 스택: frozen, no damage")
	verify(UnitRarity.tier(CharacterCatalog.FROST_GHOST)==1 and SynergyCatalog.of(CharacterCatalog.FROST_GHOST).has(SynergyCatalog.FORBIDDEN) and SynergyCatalog.of(CharacterCatalog.FROST_GHOST).has(SynergyCatalog.RESONANCE),"서리귀 일반 · 금단의 기술 · 원소공명")
	fgb.free()
	# 벨라트릭스: 파동 shoots one ally and one enemy; 울림 / 격류 at 5 turn into 울려퍼지는 메아리 / 요동치는 격류.
	var bb:=duel(tree,[[CharacterCatalog.BELLATRIX,0,Vector2(200,400)],[0,0,Vector2(300,400)],[0,1,Vector2(600,400)],[0,1,Vector2(680,400)],[0,1,Vector2(640,520)]])
	var bx: BattleUnit=bb.units[0];var bally: BattleUnit=bb.units[1];var bfoe: BattleUnit=bb.units[2];bb.started=true
	verify(not bx.ability.can_attack(bx,bfoe) and bx.data.tags.has("방황"),"벨라트릭스: no normal attack; 방황")
	var before: int=bb.projectiles.size();bx.ability.tick(bx,BellatrixAbility.WAVE_EVERY/EquipmentCombatEffects.attack_speed(bx)+.01)
	var shots: Array=bb.projectiles.slice(before)
	verify(shots.size()==2 and shots.any(func(p):return p.kind=="waveAlly") and shots.any(func(p):return p.kind=="waveFoe"),"파동: one homing shot at an ally, one at an enemy")
	var before2: int=bb.projectiles.size();bx.ability.release_ultimate(bx,{},0)
	var ult_shots: Array=bb.projectiles.slice(before2)
	var foe_ids: Dictionary={}
	for shot in ult_shots.filter(func(q):return q.kind=="waveFoe"):foe_ids[shot.metadata.target]=true
	verify(ult_shots.size()==8 and ult_shots.filter(func(p):return p.kind=="waveAlly").size()==4 and foe_ids.size()==3,"성운의 순환: 4 at allies, 4 at enemies (all 3 enemies, one twice)")
	# 폭풍의 정령 (0.116.152): 낙뢰 falls 1 s later where the nearest foe stood; 폭풍우 strikes 2 random foes a second.
	var stb:=duel(tree,[[CharacterCatalog.STORM_SPIRIT,0,Vector2(150,400)],[0,1,Vector2(500,400)],[0,1,Vector2(500,600)],[0,1,Vector2(700,200)]])
	var st: BattleUnit=stb.units[0];var sf: Array=stb.units.slice(1)
	for f in sf:f.max_hp=9999;f.current_hp=9999;f.defense_cooldown=99;f.parry_cooldown=99
	st.ability.release_basic(st)
	var st_mark: Dictionary=StormSpiritAbility.bolts(st)[0]
	verify(StormSpiritAbility.bolts(st).size()==1 and Vector2(st_mark.x,st_mark.y).distance_to(sf[0].position)<1,"낙뢰: marks where the nearest foe stands")
	st.ability.projectile_tick(st,.5);verify(sf[0].current_hp==9999,"…nothing before 1 s")
	st.ability.projectile_tick(st,.6);verify(sf[0].current_hp<9999 and sf[2].current_hp==9999 and StormSpiritAbility.bolts(st).is_empty(),"…then a bolt hits the foes there")
	var sspec: Dictionary=UnitStatTable.spec(CharacterCatalog.STORM_SPIRIT,&"basic");var rspec: Dictionary=UnitStatTable.spec(CharacterCatalog.STORM_SPIRIT,&"rain")
	verify(sspec.kind==&"magic" and [&"lightning",&"area"].all(func(x):return x in sspec.tags) and rspec.kind==&"magic" and [&"lightning",&"targeting"].all(func(x):return x in rspec.tags),"…magic · lightning · area; 폭풍우 magic · lightning · targeting")
	for f in sf:f.current_hp=9999
	st.ability.release_ultimate(st,{},0);verify(StormSpiritAbility.storming(st),"폭풍우: the storm starts")
	st.ability.projectile_tick(st,.6)
	verify(sf.filter(func(f):return f.current_hp<9999).size()==2,"…a small bolt on 2 random foes")
	for i in 20:st.ability.projectile_tick(st,.5)
	verify(not StormSpiritAbility.storming(st),"…and it ends after 10 s")
	verify(UnitRarity.tier(CharacterCatalog.STORM_SPIRIT)==2 and SynergyCatalog.of(CharacterCatalog.STORM_SPIRIT).has(SynergyCatalog.RULER) and SynergyCatalog.of(CharacterCatalog.STORM_SPIRIT).has(SynergyCatalog.RESONANCE),"폭풍의 정령: 고급 · 지배자 · 원소공명")
	stb.queue_free()
	# 히유 (0.116.156): 양정령 at the start (back 12 s after it falls); slow piercing stars that pulse;
	# 별의 잔향 from its side's healing, spent on 찬란한 별.
	var hb:=duel(tree,[[CharacterCatalog.HIYU,0,Vector2(150,400)],[0,0,Vector2(160,560)],[0,1,Vector2(330,400)],[0,1,Vector2(340,470)],[0,1,Vector2(345,330)],[0,1,Vector2(340,250)]])
	var hy: BattleUnit=hb.units[0];var hpal: BattleUnit=hb.units[1];var hf: Array=hb.units.slice(2)
	if not hb.spawn_queue.is_empty():hb._flush_spawns()
	var lamb: Array=HiyuAbility.sheep(hy)
	verify(lamb.size()==1 and lamb[0].data.type_id in CharacterCatalog.SUMMON_TYPES,"양정령: summoned at the start of the battle")
	for f in hf:f.max_hp=9999;f.current_hp=9999;f.defense_cooldown=99;f.parry_cooldown=99
	hpal.current_hp=hpal.max_hp*.3;var php: float=hpal.current_hp;var lmb: BattleUnit=lamb[0]
	lmb.character_specific_state["healTo"]=hpal.actor_id();lmb.position=hpal.position+Vector2(30,0);lmb.set_state("healClock",0.0)
	lmb.ability.tick(lmb,.02)
	verify(hpal.current_hp>php and is_equal_approx(hpal.current_hp-php,minf(SheepSpiritAbility.heal_amount(lmb),hpal.max_hp-php)),"…it heals the ally it went to")
	var weak: float=SheepSpiritAbility.heal_amount(lmb);lmb.combat_stats.magic_damage*=2
	verify(SheepSpiritAbility.heal_amount(lmb)>weak,"…more with more 소환수 피해 (its magic damage)")
	lmb.invincible_remaining=0;lmb.receive_damage(lmb.current_hp+lmb.shield_hp+1,null)
	hy.ability.projectile_tick(hy,6);verify(HiyuAbility.sheep(hy).is_empty(),"…a fallen 양정령 is not back at once")
	hy.ability.projectile_tick(hy,6.1);hb._flush_spawns()
	verify(HiyuAbility.sheep(hy).size()==1,"…it comes back 12 s later")
	hy.combat.aim_angle=0.0;var hn0: int=hb.projectiles.size();hy.ability.release_basic(hy)
	var hstar: BattleProjectile=hb.projectiles[hn0];var sv: float=hstar.velocity.length()
	verify(hstar.kind=="hiyuStar" and hstar.piercing,"햇빛지팡이: a piercing star")
	hstar.position=Vector2(330,400);hy.ability.projectile_tick(hy,.51)
	verify(hstar.velocity.length()<sv and hf.filter(func(f):return f.current_hp<9999).size()==3,"…it slows down, and its pulse hurts the 3 nearest foes")
	var bspec: Dictionary=UnitStatTable.spec(CharacterCatalog.HIYU,&"basic");var pspec: Dictionary=UnitStatTable.spec(CharacterCatalog.HIYU,&"star");var gspec: Dictionary=UnitStatTable.spec(CharacterCatalog.HIYU,&"giant")
	verify(bspec.kind==&"magic" and [&"light",&"projectile"].all(func(x):return x in bspec.tags) and [&"light",&"targeting",&"dot"].all(func(x):return x in pspec.tags) and gspec.base==100 and gspec.skill==&"ultimate","…touch: magic · light · projectile; pulse: magic · light · targeting · dot; 찬란한 별 base 100")
	hy.ability.projectile_tick(hy,.01);hy.set_state("starStacks",0.0);hy.set_state("healPool",0.0);hpal.max_hp=500;hpal.current_hp=1
	CharacterAbility.restore_hp(hpal,120,null);hy.ability.projectile_tick(hy,.01)
	verify(HiyuAbility.stacks(hy)==2,"별의 잔향: 1 stack per 50 HP its side heals (120 -> 2)")
	verify(StatusCatalog.collect(hy).any(func(r):return r.key==&"starEcho" and r.value=="2"),"…shown in 히유's 상태 (별의 잔향 2)")
	hy.current_hp=1;CharacterAbility.restore_hp(hy,60,null);hy.ability.projectile_tick(hy,.01)
	verify(HiyuAbility.stacks(hy)==3,"…히유's own healing counts too")
	var raw_ult: float=UnitStatTable.raw(hy,&"giant");var hn1: int=hb.projectiles.size();hy.ability.release_ultimate(hy,{},0)
	var giant: BattleProjectile=hb.projectiles[hn1]
	verify(giant.kind=="hiyuGiant" and giant.piercing and is_equal_approx(giant.damage,raw_ult+150) and HiyuAbility.stacks(hy)==0 and giant.hit_radius>HiyuAbility.GIANT_RADIUS*hy.combat_scale(),"찬란한 별: spends every stack, +50 each, bigger with them")
	# 양정령 goes to its chosen ally on the map.
	var lmb2: BattleUnit=HiyuAbility.sheep(hy)[0];lmb2.character_specific_state["healTo"]=hpal.actor_id();lmb2.position=Vector2(600,200);hpal.position=Vector2(200,600)
	var gap0: float=lmb2.position.distance_to(hpal.position)
	for i in range(30):lmb2.movement.advance(lmb2,1.0/30)
	verify(lmb2.position.distance_to(hpal.position)<gap0-60,"…양정령 moves to the ally it will heal")
	var srt: Array=UnitRarity.sorted(range(CharacterCatalog.NAMES.size()),true);var ranks: Array=srt.map(func(x):return UnitRarity.grade(x))
	var ordered: bool=true
	for i in range(1,ranks.size()):
		var g0: int=ranks[i-1];var g1: int=ranks[i];var k0: int=g0 if g0>5 else 6-g0;var k1: int=g1 if g1>5 else 6-g1
		if k1<k0:ordered=false
	verify(ordered and UnitRarity.grade(srt[0])==5 and UnitRarity.grade(srt[-1])==UnitRarity.GRADE_SUMMON,"lists: 전설 → 일반, then 보스, then 소환수 (none mixed in)")
	verify(UnitRarity.label(CharacterCatalog.SHEEP_SPIRIT)=="소환수" and UnitRarity.label(CharacterCatalog.HIYU)=="전설","양정령 is a 소환수")
	hb.queue_free()
	# 대주교 (0.116.160): 계시 draws a 법진 (4 s ÷ attack speed, -70% damage, no knockback) for 1 징조;
	# 징조 shards every 1.5 s; the gauge only follows 징조; 4 징조 -> 종말 strikes every enemy.
	var ab:=duel(tree,[[CharacterCatalog.ARCHBISHOP,0,Vector2(150,400)],[0,1,Vector2(600,400)],[0,1,Vector2(620,560)]])
	var arch: BattleUnit=ab.units[0];var af: Array=ab.units.slice(1)
	for f in af:f.max_hp=9999;f.current_hp=9999;f.defense_cooldown=99;f.parry_cooldown=99
	arch.combat_stats.ult_damage=1.3;arch.combat_stats.ultimate_power=1.2;var atk0: float=arch.combat_stats.attack
	arch.ability.tick(arch,.01)
	verify(is_equal_approx(arch.combat_stats.attack,atk0+.5) and arch.combat_stats.ult_damage==1 and arch.combat_stats.ultimate_power==1,"집착: 궁극기 충전 +20% and 궁극기 피해 +30% become 공격력 +50%")
	arch.ultimate_gauge=60;arch.ultimate.gain(arch,30);arch.ability.tick(arch,.01)
	verify(arch.ultimate_gauge==0,"…nothing but 징조 fills its gauge")
	arch.set_state("drawGap",0.0);arch.ability.tick(arch,.01)
	verify(ArchbishopAbility.drawing(arch) and arch.ability.incoming_reduction(arch)==ArchbishopAbility.DRAW_TAKEN,"계시: it starts a 법진 and takes 70% less damage")
	KnockbackController.apply(arch,Vector2(500,0));verify(arch.knockback_velocity.length()<1,"…and no knockback while drawing")
	for i in range(30):arch.ability.tick(arch,.1)
	verify(ArchbishopAbility.omens(arch)==0 and ArchbishopAbility.drawing(arch),"…not done before 4 s")
	for i in range(12):arch.ability.tick(arch,.1)
	verify(ArchbishopAbility.omens(arch)==1 and not ArchbishopAbility.drawing(arch) and is_equal_approx(arch.ultimate_gauge,25),"…done at 4 s: 징조 1, gauge 25")
	var an0: int=ab.projectiles.size();arch.set_state("omenClock",.01);arch.ability.projectile_tick(arch,.02)
	var shards: Array=ab.projectiles.slice(an0)
	verify(shards.size()==2 and shards.all(func(p):return p.kind=="omenShard"),"징조: a shard at every enemy every 1.5 s")
	var ospec: Dictionary=UnitStatTable.spec(CharacterCatalog.ARCHBISHOP,&"omen");var dspec: Dictionary=UnitStatTable.spec(CharacterCatalog.ARCHBISHOP,&"doom")
	verify([&"dot",&"area"].all(func(x):return x in ospec.tags) and ospec.kind==&"magic" and [&"light",&"targeting"].all(func(x):return x in dspec.tags) and dspec.skill==&"ultimate","…dot · area (magic); 종말: magic · light · targeting")
	arch.set_state("omen",3.0);arch.ability.tick(arch,.01);verify(not arch.ability.can_ultimate(arch,af[0]),"종말 waits for 징조 4")
	arch.set_state("omen",4.0);arch.ability.tick(arch,.01)
	verify(arch.ability.can_ultimate(arch,af[0]) and arch.ultimate_gauge==100,"…at 징조 4 the gauge is full")
	arch.ability.release_ultimate(arch,{},0);verify(ArchbishopAbility.omens(arch)==0,"…종말 spends every 징조")
	arch.ability.projectile_tick(arch,ArchbishopAbility.DOOM_DELAY+.05)
	verify(af.all(func(f):return f.current_hp<9999),"…and strikes every enemy")
	verify(is_equal_approx(ArchbishopAbility.DOOM_MAX_HP,.15) and UnitStatTable.spec(CharacterCatalog.ARCHBISHOP,&"doom_hp").skill==&"ultimate","…plus 15% of each enemy's max HP")
	arch.set_state("drawGap",0.0);arch.set_state("omen",0.0);arch.ability.tick(arch,.01)
	for i in range(41):arch.ability.tick(arch,.1)
	verify(not ArchbishopAbility.drawing(arch) and arch.state_value("drawGap")>1.5,"계시: about 2 s of rest after each 법진")
	verify(UnitRarity.label(CharacterCatalog.ARCHBISHOP)=="전설" and [SynergyCatalog.JET,SynergyCatalog.PRESSURE,SynergyCatalog.FLASH].all(func(k):return k in SynergyCatalog.of(CharacterCatalog.ARCHBISHOP)),"대주교: 전설 · 신앙 · 압박 · 섬광")
	ab.queue_free()
	# 찬 솔 (0.116.225): 강림 at the start (leap, 2 s away untouchable, fall on the biggest group: area
	# damage and 도발 4 s); 화염구 bursts where it hits; every 4th cast (울림 counted) -> 강림 again.
	var cb:=duel(tree,[[CharacterCatalog.CHANSOL,0,Vector2(150,400)],[0,1,Vector2(600,300)],[0,1,Vector2(660,380)],[0,1,Vector2(300,700)]]);cb.started=true
	var sol: BattleUnit=cb.units[0];var solf: Array=cb.units.slice(1)
	for f in solf:f.max_hp=9999;f.current_hp=9999;f.defense_cooldown=99;f.parry_cooldown=99
	sol.set_state("solStart",1.0);sol.ability.passive_tick(sol,1.0);verify(not ChansolAbility.away(sol),"강림 waits for the opening banner");sol.ability.passive_tick(sol,SynergyCatalog.SUPPRESS_DELAY)
	verify(ChansolAbility.away(sol) and sol.unavailable() and not AttackVisuals.body_visible(sol),"강림: it leaps up out of the fight")
	sol.ability.passive_tick(sol,ChansolAbility.AWAY-ChansolAbility.MARK-.05)
	verify(ChansolAbility.away(sol) and not sol.character_specific_state.has("solX"),"…still in the air before the landing is chosen")
	sol.ability.passive_tick(sol,.1)
	verify(sol.position.distance_to(Vector2(630,340))<5,"…it picks the middle of the biggest group of enemies")
	sol.ability.passive_tick(sol,ChansolAbility.MARK+ChansolAbility.FALL)
	var snow: float=cb.clock.elapsed
	verify(not ChansolAbility.away(sol) and solf[0].current_hp<9999 and solf[1].current_hp<9999 and solf[2].current_hp==9999,"…lands at 2 s: the group takes the blast, the far enemy does not")
	verify(solf[0].taunted_until>=snow+ChansolAbility.TAUNT_TIME-.01 and solf[1].taunted_until>snow and solf[2].taunted_until<=snow and solf[0].target==sol,"…and the enemies it hit are 도발 for 4 s")
	var sds: Dictionary=UnitStatTable.spec(CharacterCatalog.CHANSOL,&"descent");var sfs: Dictionary=UnitStatTable.spec(CharacterCatalog.CHANSOL,&"fireball");var sbs: Dictionary=UnitStatTable.spec(CharacterCatalog.CHANSOL,&"basic")
	verify(sds.kind==&"physical" and [&"fire",&"area"].all(func(x):return x in sds.tags) and sfs.skill==&"ultimate" and [&"projectile",&"area",&"fire"].all(func(x):return x in sfs.tags) and [&"melee",&"fire"].all(func(x):return x in sbs.tags),"할퀴기 melee · fire, 강림 area · fire, 화염구 projectile · area · fire (all physical)")
	for f in solf:f.current_hp=9999
	var sc0: int=cb.projectiles.size()
	cb.ultimate_actor=sol;sol.ability.release_ultimate(sol,{"point":CharacterPersistence.point(solf[2].position)},0);cb.ultimate_actor=null
	var sball: BattleProjectile=cb.projectiles[sc0]
	verify(sball.kind=="solFireball","화염구: a fireball flies at the mark")
	sball.position=solf[2].position;sol.ability.projectile_hit(sol,sball,solf[2])
	verify(not sball.live and solf[2].current_hp<9999,"…and bursts where it hits")
	for k in range(2):sol.ability.release_ultimate(sol,{"point":CharacterPersistence.point(solf[2].position)},0)
	sol.ability.release_ultimate(sol,{"point":CharacterPersistence.point(solf[2].position),"echo":true},0)
	verify(sol.state_value("solPending")>0 and int(sol.state_value("solCasts"))==4,"…3 casts and one 울림 call 강림 (울림 casts count)")
	sol.ability.passive_tick(sol,.01);verify(ChansolAbility.away(sol),"…강림 again once the ultimate is over")
	verify(UnitRarity.label(CharacterCatalog.CHANSOL)=="전설" and UnitRole.of(CharacterCatalog.CHANSOL)==UnitRole.PT and [SynergyCatalog.ECHO,SynergyCatalog.ENDURE,SynergyCatalog.COMPANION].all(func(k):return k in SynergyCatalog.of(CharacterCatalog.CHANSOL)),"찬 솔: 전설 · 메아리 · 인내 · 동료, 물리 탱커")
	verify(not CharacterCatalog.CHANSOL in WeaponDrop.HOLDERS and not CharacterCatalog.CHANSOL in WeaponMotion.LATER_WEAPONS,"찬 솔 holds no weapon (its claws are its own)")
	cb.queue_free()
	# 무 (0.116.248): never walks; move speed -> attack; 파고들기 tunnels hidden to the biggest group,
	# bursts out (physical · area) and 도발 3 s; 광합성 5 s: no digging, damage taken -80%, heals every second.
	var mb:=duel(tree,[[CharacterCatalog.RADISH,0,Vector2(150,400)],[0,1,Vector2(600,300)],[0,1,Vector2(660,380)],[0,1,Vector2(300,700)]]);mb.started=true
	var moo: BattleUnit=mb.units[0];var moof: Array=mb.units.slice(1)
	for f in moof:f.max_hp=9999;f.current_hp=9999;f.defense_cooldown=99;f.parry_cooldown=99
	verify(moo.move_speed==0 and moo.ability.modify_movement(moo,moof[0],.1) and not moo.ability.can_attack(moo,moof[0]),"신선한 무: it never walks and has no ordinary attack")
	var moo_stats:=UnitCombatStats.new();moo_stats.speed=50;var keep_stats=moo.combat_stats;moo.combat_stats=moo_stats
	verify(is_equal_approx(moo.ability.attack_factor(moo),1.3),"…50 move speed gives attack +30%")
	moo.combat_stats=keep_stats
	moo.set_state("mooCd",0.0);var moo_at: Vector2=moo.position;moo.ability.passive_tick(moo,.01)
	verify(RadishAbility.under(moo) and moo.unavailable() and not AttackVisuals.body_visible(moo),"파고들기: it digs in, out of sight and untouchable")
	for i in range(80):
		if not RadishAbility.under(moo):break
		moo.ability.passive_tick(moo,.05)
	var mnow: float=mb.clock.elapsed
	verify(not RadishAbility.under(moo) and moo.position.distance_to(Vector2(630,340))<5 and moo_at.distance_to(moo.position)>300,"…tunnels to the middle of the biggest group and bursts out")
	verify(moof[0].current_hp<9999 and moof[1].current_hp<9999 and moof[2].current_hp==9999 and moof[0].taunted_until>=mnow+RadishAbility.TAUNT_TIME-.01 and moof[0].target==moo,"…area damage to the group (not the far foe) and 도발 3 s")
	verify(moo.state_value("mooCd")>2,"…then a slow wait to the next dig")
	var mbs: Dictionary=UnitStatTable.spec(CharacterCatalog.RADISH,&"basic")
	verify(mbs.kind==&"physical" and &"area" in mbs.tags,"파고들기: physical · area")
	moo.current_hp=100;moo.set_state("mooCd",0.0);moo.ability.release_ultimate(moo,{},0)
	verify(RadishAbility.sunning(moo) and is_equal_approx(moo.ability.incoming_factor(moo,moof[0],{}),.2),"광합성: damage taken -80%")
	moo.ability.passive_tick(moo,.5);verify(not RadishAbility.under(moo),"…no digging while it basks")
	var hp_before: float=moo.current_hp;moo.ability.passive_tick(moo,.55)
	verify(moo.current_hp>hp_before and is_equal_approx(RadishAbility.heal_per_second(moo),5+5*maxf(1,moo.combat_stats.level if moo.combat_stats!=null else 1.0)+UnitStatTable.damage_stat(moo,&"magic")*.05),"…heals 5 + 5 per level + 5% magic damage every second")
	moo.ability.passive_tick(moo,5.0);verify(not RadishAbility.sunning(moo) and is_equal_approx(moo.ability.incoming_factor(moo,moof[0],{}),1.0),"…and ends after 5 s")
	verify(UnitRarity.label(CharacterCatalog.RADISH)=="일반" and UnitRole.of(CharacterCatalog.RADISH)==UnitRole.PT and [SynergyCatalog.MONSTER,SynergyCatalog.COMPANION,SynergyCatalog.VITALITY].all(func(k):return k in SynergyCatalog.of(CharacterCatalog.RADISH)),"무: 일반 · 몬스터 · 동료 · 활력, 물리 탱커")
	verify(not CharacterCatalog.RADISH in WeaponDrop.HOLDERS and not CharacterCatalog.RADISH in WeaponMotion.LATER_WEAPONS and ResourceLoader.exists("res://assets/ui/unit-icons/97.png"),"무 holds no weapon; its icon is in place")
	mb.queue_free()
	# Two 무 never stand on top of each other; 무 shrugs off knockback.
	var m2:=duel(tree,[[CharacterCatalog.RADISH,0,Vector2(150,400)],[CharacterCatalog.RADISH,1,Vector2(600,400)]]);m2.started=true
	var ma: BattleUnit=m2.units[0];var mz: BattleUnit=m2.units[1];mz.max_hp=9999;mz.current_hp=9999
	ma.set_state("mooCd",0.0);ma.ability.passive_tick(ma,.01)
	for i in range(80):
		if not RadishAbility.under(ma):break
		ma.ability.passive_tick(ma,.05)
	verify(not RadishAbility.under(ma) and ma.position.distance_to(mz.position)>=24*(ma.combat_scale()+mz.combat_scale())-.01 and mz.current_hp<9999,"파고들기 onto an enemy 무: it bursts out beside it, not on top")
	KnockbackController.apply(mz,Vector2(600,0),ma)
	verify(mz.knockback_velocity.length()<1,"무 takes no knockback")
	m2.queue_free()
	# 파우더 (0.116.250): 수리 깃 pierces, hits shields twice as hard and stays on the ground;
	# 월광 폭풍 calls the feathers back (1 월광 each), then sprays 5 + 2 per 월광 golden feathers.
	var pb:=duel(tree,[[CharacterCatalog.POWDER,0,Vector2(200,400)],[0,1,Vector2(420,400)],[0,1,Vector2(500,400)]]);pb.started=true
	var pow: BattleUnit=pb.units[0];var powf: Array=pb.units.slice(1)
	for f in powf:f.defense_cooldown=99;f.parry_cooldown=99;f.evade_remaining=0
	var pshield: BattleUnit=powf[0];pshield.shield_hp=500;pshield.shield_remaining=9
	var pout: DamageOutcome=pb.damage_resolver.resolve(pow,pshield,40,{"dmg":&"basic","critical":false,"impulse":0,"shield_factor":2.0})
	verify(is_equal_approx(pout.shield_absorbed,pout.resolved_damage*2) and pout.hp_damage==0,"수리 깃: a shield takes twice the damage")
	pshield.shield_hp=10;pout=pb.damage_resolver.resolve(pow,pshield,40,{"dmg":&"basic","critical":false,"impulse":0,"shield_factor":2.0})
	verify(is_equal_approx(pout.shield_absorbed,10) and is_equal_approx(pout.hp_damage,pout.resolved_damage-5),"…a small shield breaks for half as much of the hit")
	pshield.shield_hp=0;pshield.shield_remaining=0
	for f in powf:f.max_hp=9999;f.current_hp=9999
	# It only does what the test asks (no attacks or ultimates of its own), and lives through it.
	pow.max_hp=9999;pow.current_hp=9999;pow.stun_remaining=99;pow.ultimate_gauge=0
	pow.combat.aim_angle=0;var pc0: int=pb.projectiles.size();pow.ability.release_basic(pow)
	var pfeather: BattleProjectile=pb.projectiles[pc0]
	verify(pfeather.kind=="powFeather" and pfeather.piercing and float(pfeather.metadata.get("shield_factor",1))==2.0,"수리 깃: a piercing feather")
	for i in range(90):
		if not pfeather.live:break
		pb.simulate(1.0/60)
	var pland: Array=PowderAbility.feathers(pow)
	verify(powf[0].current_hp<9999 and powf[1].current_hp<9999 and pland.size()==1 and absf(float(pland[0][0])-(200+PowderAbility.FLIGHT))<60,"…pierces both enemies in a line and lies on the ground at the end of its flight")
	var pfs: Dictionary=UnitStatTable.spec(CharacterCatalog.POWDER,&"basic");var prs: Dictionary=UnitStatTable.spec(CharacterCatalog.POWDER,&"recall");var pss: Dictionary=UnitStatTable.spec(CharacterCatalog.POWDER,&"storm")
	verify(pfs.kind==&"magic" and [&"projectile",&"wind"].all(func(x):return x in pfs.tags) and prs.skill==&"ultimate" and &"projectile" in prs.tags and pss.skill==&"ultimate" and pss.kind==&"magic","수리 깃 projectile · magic · wind; 월광 폭풍 projectile · magic (ultimate)")
	pow.character_specific_state["powFeathers"]=[[700.0,300.0,0.0],[700.0,500.0,0.0],[760.0,400.0,0.0]]
	for i in range(40):PowderAbility.new()._drop(pow,Vector2(900,600),0)
	verify(PowderAbility.feathers(pow).size()==43,"…feathers on the ground have no limit")
	var pluck: float=pow.combat_stats.luck;pow.combat_stats.luck=UnitStatTable.BASE_LUCK+11;pow.set_state("powMoon",3.0)
	verify(PowderAbility.storm_count(pow)==5+6+4,"…5 + 2 per 월광 + 2 per 행운 5 (+11 행운: +4)")
	pow.combat_stats.luck=pluck;pow.set_state("powMoon",0.0)
	pow.character_specific_state["powFeathers"]=[[700.0,300.0,0.0],[700.0,500.0,0.0],[760.0,400.0,0.0]]
	var pcast: Dictionary={"angle":0.0};var pgold0: int=-1;var pdone: bool=false;var pmoon: int=0
	for i in range(60*8):
		pb.ultimate_actor=pow;pdone=pow.ability.release_ultimate(pow,pcast,1.0/60);pb.ultimate_actor=null
		if str(pcast.get("phase",""))=="gather":pmoon=PowderAbility.moon(pow)
		if pgold0<0 and str(pcast.get("phase",""))=="storm":pgold0=pb.projectiles.filter(func(p):return p.source==pow and p.kind=="powGold").size()
		if pdone:break
		pb.simulate(1.0/60)
	var pgold: int=int(pcast.get("fired",0))
	verify(pmoon==3 and PowderAbility.feathers(pow).is_empty(),"월광 폭풍: the 3 feathers fly home (3 월광)")
	verify(pdone and pgold==PowderAbility.BASE+PowderAbility.PER_MOON*3 and PowderAbility.moon(pow)==0,"…then 5 + 2 per 월광 = 11 golden feathers, and the 월광 is spent")
	verify(UnitRarity.label(CharacterCatalog.POWDER)=="전설" and UnitRole.of(CharacterCatalog.POWDER)==UnitRole.MD and [SynergyCatalog.WATCHER,SynergyCatalog.COMPANION,SynergyCatalog.ULTIMATE].all(func(k):return k in SynergyCatalog.of(CharacterCatalog.POWDER)),"파우더: 전설 · 감시자 · 동료 · 궁극의 힘, 마법 딜러")
	verify(not CharacterCatalog.POWDER in WeaponDrop.HOLDERS and not CharacterCatalog.POWDER in WeaponMotion.LATER_WEAPONS and ResourceLoader.exists("res://assets/ui/unit-icons/98.png"),"파우더 holds no weapon; its icon is in place")
	pb.queue_free()
	# 성운지기 (0.116.255): 성운의 표식 on the nearest ally (받는 보호막 및 회복량 +(5 + 마법 피해 15%)%), moved
	# to the 성운지기 when the bearer falls; every 3rd punch leaves a 2.5 s vortex; 성운의 힘 shields the bearer.
	var nbk:=duel(tree,[[CharacterCatalog.NEBULA_KEEPER,0,Vector2(200,400)],[0,0,Vector2(260,420)],[0,0,Vector2(420,250)],[0,1,Vector2(700,400)]]);nbk.started=true
	var nk: BattleUnit=nbk.units[0];var nnear: BattleUnit=nbk.units[1];var nfoe: BattleUnit=nbk.units[3]
	for v in nbk.units:v.stun_remaining=99;v.max_hp=9999;v.current_hp=9999;v.ultimate_gauge=0
	var nheal0: float=nnear.healing_received;var nself0: float=nk.healing_received;var nbonus: float=NebulaKeeperAbility.mark_bonus(nk)
	nk.ability.tick(nk,.016)
	verify(NebulaKeeperAbility.bearer(nk)==nnear and is_equal_approx(nnear.healing_received,nheal0+nbonus) and is_equal_approx(nbonus,(5+.15*UnitStatTable.damage_stat(nk,&"magic"))/100),"성운의 표식: the nearest ally, 받는 보호막 및 회복량 +(5 + 마법 피해 15%)%")
	verify(&"neb_mark" in StatusCatalog.collect(nnear).map(func(r):return r.key) and not &"neb_mark" in StatusCatalog.collect(nbk.units[2]).map(func(r):return r.key) and &"neb_hits" in StatusCatalog.collect(nk).map(func(r):return r.key),"…상태창: the bearer shows 성운의 표식, the 성운지기 its 성운 주먹 count")
	nbk.ultimate_actor=nk;nk.ability.release_ultimate(nk,{},.016);nbk.ultimate_actor=null
	verify(nnear.shield_hp>0 and is_equal_approx(nnear.shield_remaining,NebulaKeeperAbility.SHIELD_TIME) and is_equal_approx(nnear.shield_hp,CharacterAbility.shield_gain(nnear,NebulaKeeperAbility.shield_amount(nk),nk)),"성운의 힘: a 5 s shield on the marked ally")
	nnear.alive=false;nk.ability.tick(nk,.016)
	verify(NebulaKeeperAbility.bearer(nk)==nk and is_equal_approx(nk.healing_received,nself0+nbonus),"…the fallen bearer's mark goes to the 성운지기")
	for i in range(3):
		var na:=AttackInstance.new();na.attack_id=9000+i;na.metadata["dmg"]=&"basic"
		nk.ability.melee_hit(nk,na,nfoe,null)
		if i==1:
			nk.ability.melee_hit(nk,na,nfoe,null)
			verify(nbk.zones.entries.filter(func(z):return z.kind=="nebula").is_empty(),"성운 주먹: one punch counts once, no vortex before the 3rd")
	var nzone: Array=nbk.zones.entries.filter(func(z):return z.kind=="nebula")
	verify(nzone.size()==1 and is_equal_approx(float(nzone[0].life),NebulaKeeperAbility.VORTEX_TIME) and CharacterPersistence.vector(nzone[0].point).distance_to(nfoe.position)<1,"…the 3rd punch leaves a 2.5 s vortex where it struck")
	for i in range(40):nbk.simulate(1.0/60)
	verify(nfoe.current_hp<9999,"…the vortex hurts the enemy standing in it")
	for i in range(150):nbk.simulate(1.0/60)
	verify(nbk.zones.entries.filter(func(z):return z.kind=="nebula").is_empty(),"…and fades after 2.5 s")
	var nbs: Dictionary=UnitStatTable.spec(CharacterCatalog.NEBULA_KEEPER,&"basic");var nvs: Dictionary=UnitStatTable.spec(CharacterCatalog.NEBULA_KEEPER,&"nebula")
	verify(nbs.kind==&"physical" and &"melee" in nbs.tags and nvs.kind==&"magic" and [&"dot",&"area",&"vortex"].all(func(x):return x in nvs.tags),"성운 주먹 physical · melee; 소용돌이 magic · dot · area · vortex")
	verify(UnitRarity.label(CharacterCatalog.NEBULA_KEEPER)=="일반" and UnitRole.of(CharacterCatalog.NEBULA_KEEPER)==UnitRole.MT and [SynergyCatalog.SINGULARITY,SynergyCatalog.GUARD].all(func(k):return k in SynergyCatalog.of(CharacterCatalog.NEBULA_KEEPER)),"성운지기: 일반 · 마법 탱커 · 특이점 · 수호")
	verify(not CharacterCatalog.NEBULA_KEEPER in WeaponDrop.HOLDERS and not CharacterCatalog.NEBULA_KEEPER in WeaponMotion.LATER_WEAPONS and ResourceLoader.exists("res://assets/ui/unit-icons/99.png"),"성운지기 holds no weapon; its icon is in place")
	nbk.queue_free()
	# 백작 (0.116.256): every 4th bite leaves 상처 5 s and heals 40% of the damage; 만찬의 시간 drains every
	# enemy in range each second (÷ attack speed) for 선혈, then the orb is slammed down.
	var ct_cb:=duel(tree,[[CharacterCatalog.COUNT,0,Vector2(300,400)],[0,1,Vector2(380,400)],[0,1,Vector2(420,480)],[0,1,Vector2(900,400)]]);ct_cb.started=true
	var ct_ck: BattleUnit=ct_cb.units[0];var ct_cfoe: BattleUnit=ct_cb.units[1]
	for v in ct_cb.units:v.stun_remaining=99;v.max_hp=9999;v.current_hp=9999;v.ultimate_gauge=0;v.defense_cooldown=99;v.parry_cooldown=99;v.evade_remaining=0
	ct_ck.current_hp=100;var ct_hp0: float=ct_ck.current_hp
	for i in range(4):
		var ct_ca:=AttackInstance.new();ct_ca.attack_id=9100+i;ct_ca.metadata["dmg"]=&"basic"
		var ct_co:=DamageOutcome.new();ct_co.hp_damage=50
		ct_ck.ability.melee_hit(ct_ck,ct_ca,ct_cfoe,ct_co)
		if i==2:verify(ct_cfoe.state_value("bleedTime")<=0 and ct_ck.current_hp==ct_hp0,"흡혈: nothing extra before the 4th bite")
	verify(is_equal_approx(ct_cfoe.state_value("bleedTime"),CountAbility.WOUND_TIME) and ct_cfoe.state_value("bleedPer")>0 and ct_ck.current_hp>ct_hp0,"…the 4th bite leaves 상처 5 s and heals the 백작")
	verify(is_equal_approx(ct_ck.current_hp-ct_hp0,50*CountAbility.DRAIN*ct_ck.healing_power*ct_ck.healing_received),"…by 40% of the damage")
	var ct_cbs: Dictionary=UnitStatTable.spec(CharacterCatalog.COUNT,&"basic");var ct_css: Dictionary=UnitStatTable.spec(CharacterCatalog.COUNT,&"slam")
	verify(ct_cbs.kind==&"physical" and [&"melee",&"bleed"].all(func(x):return x in ct_cbs.tags) and ct_css.kind==&"magic" and [&"area",&"bleed"].all(func(x):return x in ct_css.tags),"흡혈 physical · melee · bleed; 진홍빛 선혈 magic · bleed · area")
	ct_cfoe.set_state("bleedTime",0.0);ct_cfoe.set_state("bleedPer",0.0)
	ct_cb.ultimate_actor=ct_ck;ct_ck.ability.release_ultimate(ct_ck,{},.016);ct_cb.ultimate_actor=null
	verify(CountAbility.feasting(ct_ck) and CountAbility.blood(ct_ck)==0,"진홍빛 선혈: 6 s of 만찬의 시간")
	var ct_chp: Array=ct_cb.units.map(func(v):return v.current_hp)
	for i in range(65):ct_ck.ability.tick(ct_ck,1.0/60)
	verify(CountAbility.blood(ct_ck)==2 and ct_cb.units[1].current_hp<ct_chp[1] and ct_cb.units[2].current_hp<ct_chp[2] and ct_cb.units[3].current_hp==ct_chp[3],"…each second it drains every enemy in range: 선혈 +1 each (not the far one)")
	var ct_cspeed: float=ct_ck.combat_stats.attack_speed;ct_ck.combat_stats.attack_speed=ct_cspeed*2
	for i in range(62):ct_ck.ability.tick(ct_ck,1.0/60)
	verify(CountAbility.blood(ct_ck)==6,"…twice the attack speed drains twice as often")
	ct_ck.combat_stats.attack_speed=ct_cspeed
	var ct_cdmg: float=CountAbility.slam_damage(ct_ck);var ct_crad: float=CountAbility.slam_radius(ct_ck)
	verify(is_equal_approx(ct_cdmg,UnitStatTable.raw(ct_ck,&"slam")+6*UnitStatTable.raw(ct_ck,&"blood")) and ct_crad>CountAbility.SLAM_RADIUS*ct_ck.combat_scale(),"…선혈 makes the slam hit harder and wider")
	var ct_cfar: float=ct_cb.units[3].current_hp;var ct_cnear: float=ct_cb.units[1].current_hp
	for i in range(60*5):
		if not CountAbility.feasting(ct_ck):break
		ct_ck.ability.tick(ct_ck,1.0/60)
	verify(not CountAbility.feasting(ct_ck) and CountAbility.blood(ct_ck)==0 and ct_cb.units[1].current_hp<ct_cnear and ct_cb.units[3].current_hp==ct_cfar,"…when the feast ends the orb is slammed down on the enemies around it")
	verify(UnitRarity.label(CharacterCatalog.COUNT)=="영웅" and UnitRole.of(CharacterCatalog.COUNT)==UnitRole.MW and [SynergyCatalog.WATCHER,SynergyCatalog.ULTIMATE,SynergyCatalog.RED].all(func(k):return k in SynergyCatalog.of(CharacterCatalog.COUNT)),"백작: 영웅 · 마법 전사 · 감시자 · 궁극의 힘 · 붉은 힘")
	verify(not CharacterCatalog.COUNT in WeaponDrop.HOLDERS and not CharacterCatalog.COUNT in WeaponMotion.LATER_WEAPONS and ResourceLoader.exists("res://assets/ui/unit-icons/100.png"),"백작 holds no weapon; its icon is in place")
	ct_cb.queue_free()
	# 부패한 마법사 (0.116.263): 부패 spits at the 3 nearest enemies; a hit one rots (magic each second,
	# defense -60%, its shield takes double).
	var cm_b:=duel(tree,[[CharacterCatalog.CORRUPT_MAGE,0,Vector2(300,400)],[0,1,Vector2(500,400)],[0,1,Vector2(520,480)],[0,1,Vector2(540,320)],[0,1,Vector2(1000,400)]]);cm_b.started=true
	var cm_u: BattleUnit=cm_b.units[0]
	for v in cm_b.units:v.stun_remaining=99;v.max_hp=9999;v.current_hp=9999;v.ultimate_gauge=0;v.defense_cooldown=99;v.parry_cooldown=99;v.evade_remaining=0
	var cm_p0: int=cm_b.projectiles.size()
	cm_b.ultimate_actor=cm_u;cm_u.ability.release_ultimate(cm_u,{},.016);cm_b.ultimate_actor=null
	var cm_shots: Array=cm_b.projectiles.slice(cm_p0).filter(func(p):return p.kind=="rotSpit")
	var cm_locks: Array=cm_shots.map(func(p):return p.metadata.get("lock",""))
	verify(cm_shots.size()==3 and [1,2,3].all(func(i):return cm_b.units[i].actor_id() in cm_locks) and not cm_b.units[4].actor_id() in cm_locks,"부패: 3 thick spits at the 3 nearest enemies")
	var cm_t: BattleUnit=cm_b.units[1];var cm_o: BattleUnit=cm_b.units[2]
	var cm_def: float=CombatRules.defense_sum(cm_t)
	cm_u.ability.dealt_damage(cm_u,cm_t,1,{"dmg":&"spit"})
	verify(CorruptMageAbility.rotting(cm_t) and is_equal_approx(cm_t.state_value("rotTime"),CorruptMageAbility.ROT_BASE+CorruptMageAbility.ROT_MAGIC*UnitStatTable.damage_stat(cm_u,&"magic")),"…a hit enemy rots for 3.5 + 마법 피해 8% s")
	verify(is_equal_approx(CombatRules.defense_sum(cm_t),cm_def*.4),"…its defense -60%")
	cm_t.shield_hp=500;cm_t.shield_remaining=30;cm_o.shield_hp=500;cm_o.shield_remaining=30
	var cm_ot: DamageOutcome=cm_b.damage_resolver.resolve(cm_u,cm_t,20,{"dmg":&"basic","critical":false,"impulse":0})
	var cm_oo: DamageOutcome=cm_b.damage_resolver.resolve(cm_u,cm_o,20,{"dmg":&"basic","critical":false,"impulse":0})
	verify(cm_oo.shield_absorbed>0 and cm_ot.shield_absorbed>=cm_oo.shield_absorbed*1.99,"…its shield takes twice the damage (%.1f / %.1f)"%[cm_ot.shield_absorbed,cm_oo.shield_absorbed])
	cm_t.shield_hp=0;var cm_hp: float=cm_t.current_hp
	CorruptMageAbility.upkeep(cm_t,.5);verify(cm_t.current_hp==cm_hp,"…no rot damage before a second")
	CorruptMageAbility.upkeep(cm_t,.55);verify(cm_t.current_hp<cm_hp,"…then magic damage each second")
	for i in range(20):CorruptMageAbility.upkeep(cm_t,.5)
	verify(not CorruptMageAbility.rotting(cm_t) and is_equal_approx(CombatRules.defense_sum(cm_t),cm_def),"…and it wears off")
	var cm_bs: Dictionary=UnitStatTable.spec(CharacterCatalog.CORRUPT_MAGE,&"basic");var cm_ss: Dictionary=UnitStatTable.spec(CharacterCatalog.CORRUPT_MAGE,&"spit");var cm_rs: Dictionary=UnitStatTable.spec(CharacterCatalog.CORRUPT_MAGE,&"rot")
	verify(cm_bs.kind==&"physical" and [&"poison",&"projectile"].all(func(x):return x in cm_bs.tags) and cm_ss.kind==&"physical" and [&"poison",&"projectile"].all(func(x):return x in cm_ss.tags) and cm_rs.kind==&"magic" and &"dot" in cm_rs.tags,"산화 · 부패 physical · projectile · poison; 부패 damage magic · dot")
	verify(UnitRarity.label(CharacterCatalog.CORRUPT_MAGE)=="일반" and UnitRole.of(CharacterCatalog.CORRUPT_MAGE)==UnitRole.PD and [SynergyCatalog.ECHO,SynergyCatalog.SIGHTLINE].all(func(k):return k in SynergyCatalog.of(CharacterCatalog.CORRUPT_MAGE)) and ResourceLoader.exists("res://assets/ui/unit-icons/101.png"),"부패한 마법사: 일반 · 물리 딜러 · 메아리 · 사선 장악; its icon is in place")
	cm_b.queue_free()
	# 악몽잡이 (0.116.265): 꿈의 구체화 stands still gathering for 2 s, then throws a piercing 악몽의 손길; each
	# enemy hit carries an 악몽 포자 that wakes as a 악귀 5 s later.
	var nm_b:=duel(tree,[[CharacterCatalog.NIGHTMARE_CATCHER,0,Vector2(300,400)],[0,1,Vector2(500,400)],[0,1,Vector2(600,400)]]);nm_b.started=true
	var nm_u: BattleUnit=nm_b.units[0]
	for v in nm_b.units:v.stun_remaining=0;v.max_hp=9999;v.current_hp=9999;v.ultimate_gauge=0;v.defense_cooldown=99;v.parry_cooldown=99;v.evade_remaining=0
	var nm_p0: int=nm_b.projectiles.size()
	nm_b.ultimate_actor=nm_u;nm_u.ability.release_ultimate(nm_u,{"angle":0.0},.016);nm_b.ultimate_actor=null
	verify(NightmareCatcherAbility.charging(nm_u) and nm_u.ability.locked(nm_u) and nm_b.projectiles.size()==nm_p0,"꿈의 구체화: it stands still gathering power first")
	verify(&"nm_charge" in StatusCatalog.collect(nm_u).map(func(r):return r.key),"…상태창: 꿈의 구체화 while it gathers")
	for i in range(60*2+2):nm_u.ability.tick(nm_u,1.0/60)
	var nm_hand: Array=nm_b.projectiles.slice(nm_p0).filter(func(p):return p.kind=="nightmareHand")
	verify(not NightmareCatcherAbility.charging(nm_u) and nm_hand.size()==1 and nm_hand[0].piercing and absf(nm_hand[0].velocity.angle())<.01,"…after 2 s it throws one piercing 악몽의 손길 the set way")
	var nm_hs: Dictionary=UnitStatTable.spec(CharacterCatalog.NIGHTMARE_CATCHER,&"hand");var nm_bs: Dictionary=UnitStatTable.spec(CharacterCatalog.NIGHTMARE_CATCHER,&"basic");var nm_fs: Dictionary=UnitStatTable.spec(CharacterCatalog.NIGHTMARE_FIEND,&"basic")
	verify(nm_hs.kind==&"magic" and [&"projectile",&"area",&"poison"].all(func(x):return x in nm_hs.tags) and nm_bs.kind==&"magic" and &"melee" in nm_bs.tags and &"melee" in nm_fs.tags,"배어내기 magic · melee; 악몽의 손길 magic · projectile · area · poison; 할퀴기 melee")
	var nm_t: BattleUnit=nm_b.units[1]
	nm_u.ability.dealt_damage(nm_u,nm_t,1,{"dmg":&"hand"});nm_u.ability.dealt_damage(nm_u,nm_b.units[2],1,{"dmg":&"hand"})
	verify(is_equal_approx(NightmareCatcherAbility.spore(nm_t),5.0),"…a hit enemy carries an 악몽 포자 for 5 s")
	verify(StatusCatalog.collect(nm_t).any(func(r):return r.key==&"nm_spore" and r.value=="5.0초"),"…상태창: the hit enemy shows 악몽 포자 and its time")
	nm_u.ability.dealt_damage(nm_u,nm_t,1,{"dmg":&"basic"});verify(is_equal_approx(NightmareCatcherAbility.spore(nm_t),5.0),"…only the hand plants spores")
	nm_b.units[2].alive=false
	var nm_n0: int=nm_b.units.size()
	for i in range(10):NightmareCatcherAbility.upkeep(nm_t,.45);NightmareCatcherAbility.upkeep(nm_b.units[2],.45)
	verify(nm_b.spawn_queue.is_empty() and NightmareCatcherAbility.spore(nm_t)>0,"…no 악귀 before 5 s")
	nm_u.combat_stats.crit_damage=2.3
	for i in range(2):NightmareCatcherAbility.upkeep(nm_t,.45);NightmareCatcherAbility.upkeep(nm_b.units[2],.45)
	nm_b._flush_spawns()
	var nm_f: Array=nm_b.units.slice(nm_n0).filter(func(v):return v.data.type_id==CharacterCatalog.NIGHTMARE_FIEND)
	verify(nm_f.size()==2 and nm_f.all(func(v):return v.team==nm_u.team and v.character_specific_state.get("summoner","")==nm_u.actor_id()),"…then each spore wakes as a 악귀 of its side (a fallen host's too)")
	var nm_fv: BattleUnit=nm_f[0]
	verify(nm_fv.max_hp<nm_u.max_hp*.5 and nm_fv.combat_stats.magic_damage>nm_u.combat_stats.magic_damage*nm_u.combat_stats.summon_damage*SynergyCatalog.summon_factor(nm_u)*1.1,"악귀: low HP, a little more damage")
	nm_u.combat_stats.crit=.35
	var nm_want: float=NightmareCatcherAbility.crit_chance(nm_u)
	var nm_have: float=EquipmentCombatEffects.crit(nm_fv)+nm_fv.ability.critical_bonus(nm_fv,null)+SynergyCatalog.crit_chance(nm_fv)+TagItems.crit(nm_fv)
	verify(is_equal_approx(nm_have,nm_want) and nm_want>.3 and is_equal_approx(nm_fv.combat_stats.crit_damage,2.3),"…it shares the 악몽잡이's critical chance and critical damage")
	verify(CharacterCatalog.NIGHTMARE_FIEND in CharacterCatalog.SUMMON_TYPES and not CharacterCatalog.NIGHTMARE_FIEND in CharacterCatalog.playable() and CharacterCatalog.all()[CharacterCatalog.NIGHTMARE_FIEND].ultimate_windup<0,"악귀 is a summon, not recruitable")
	verify(UnitRarity.label(CharacterCatalog.NIGHTMARE_CATCHER)=="일반" and UnitRole.of(CharacterCatalog.NIGHTMARE_CATCHER)==UnitRole.MW and [SynergyCatalog.RULER,SynergyCatalog.COMMANDER].all(func(k):return k in SynergyCatalog.of(CharacterCatalog.NIGHTMARE_CATCHER)) and ResourceLoader.exists("res://assets/ui/unit-icons/102.png") and ResourceLoader.exists("res://assets/ui/unit-icons/103.png"),"악몽잡이: 일반 · 마법 전사 · 꿈의 파편 · 지휘자; icons in place")
	nm_b.queue_free()
	# 꿈결의 기사 (0.116.266): 메이스 shares the damage it deals as shields; 몽환 is a 5 s zone where its side
	# takes nothing from enemies outside, has defense +25% and heals from the shields it gets.
	var dk_b:=duel(tree,[[CharacterCatalog.DREAM_KNIGHT,0,Vector2(300,400)],[0,0,Vector2(360,400)],[0,0,Vector2(300,470)],[0,0,Vector2(80,150)],[0,1,Vector2(560,420)],[0,1,Vector2(1000,400)]]);dk_b.started=true
	var dk_u: BattleUnit=dk_b.units[0];var dk_a: BattleUnit=dk_b.units[1];var dk_a2: BattleUnit=dk_b.units[2];var dk_far: BattleUnit=dk_b.units[3];var dk_e: BattleUnit=dk_b.units[4];var dk_out: BattleUnit=dk_b.units[5]
	dk_e.position=Vector2(360,440)
	for v in dk_b.units:v.stun_remaining=99;v.max_hp=9999;v.current_hp=9999;v.ultimate_gauge=0;v.defense_cooldown=99;v.parry_cooldown=99;v.evade_remaining=0;v.parry_remaining=0
	dk_u.ability.dealt_damage(dk_u,dk_e,30,{"dmg":&"basic"})
	verify(dk_a.shield_hp>14.9 and is_equal_approx(dk_a.shield_hp,dk_a2.shield_hp) and dk_far.shield_hp==0 and dk_u.shield_hp==0,"메이스: the damage dealt is split as shields among the allies around it (%.1f)"%dk_a.shield_hp)
	var dk_bs: Dictionary=UnitStatTable.spec(CharacterCatalog.DREAM_KNIGHT,&"basic")
	verify(dk_bs.kind==&"physical" and [&"vortex",&"melee",&"area"].all(func(x):return x in dk_bs.tags) and dk_u.data.attack_profile.cone>6.2 and dk_u.data.attack_profile.impulse>0,"…a full circle swing (physical · vortex · melee · area) that knocks back")
	dk_a.shield_hp=0;dk_a2.shield_hp=0
	var dk_def: float=CombatRules.defense_sum(dk_a);var dk_edef: float=CombatRules.defense_sum(dk_e)
	dk_b.ultimate_actor=dk_u;dk_u.ability.release_ultimate(dk_u,{},.016);dk_b.ultimate_actor=null
	verify(is_equal_approx(dk_u.state_value("dreamTime"),5.0) and DreamKnightAbility.in_zone(dk_a) and not DreamKnightAbility.in_zone(dk_far),"몽환: a 5 s zone where it stands")
	var dk_at: Vector2=dk_u.position;dk_u.position=Vector2(1200,700)
	verify(DreamKnightAbility.in_zone(dk_u) and &"dream_zone" in StatusCatalog.collect(dk_u).map(func(r):return r.key) and &"dream_zone" in StatusCatalog.collect(dk_a).map(func(r):return r.key) and not &"dream_zone" in StatusCatalog.collect(dk_e).map(func(r):return r.key),"…the knight itself gets the zone wherever it stands; 상태창 shows 몽환 on its side inside")
	dk_u.position=dk_at
	verify(is_equal_approx(CombatRules.defense_sum(dk_a),dk_def*1.25) and is_equal_approx(CombatRules.defense_sum(dk_e),dk_edef),"…its side inside has defense +25% (not the enemies)")
	var dk_o1: DamageOutcome=dk_b.damage_resolver.resolve(dk_out,dk_a,40,{"dmg":&"basic","critical":false,"impulse":0})
	var dk_o2: DamageOutcome=dk_b.damage_resolver.resolve(dk_e,dk_a,40,{"dmg":&"basic","critical":false,"impulse":0})
	var dk_o3: DamageOutcome=dk_b.damage_resolver.resolve(dk_out,dk_far,40,{"dmg":&"basic","critical":false,"impulse":0})
	verify(dk_o1.hp_damage==0 and dk_o2.hp_damage>0 and dk_o3.hp_damage>0,"…an ally inside takes nothing from an enemy outside (an enemy inside still hurts it)")
	dk_a.current_hp=dk_a.max_hp-60;var dk_hp: float=dk_a.current_hp
	dk_a.shield_hp+=CharacterAbility.shield_gain(dk_a,40,dk_u)
	var dk_want: float=40*DreamKnightAbility.HEAL_SHIELD+UnitStatTable.damage_stat(dk_u,&"magic")*DreamKnightAbility.HEAL_MAGIC
	verify(dk_a.shield_hp==0 and absf(dk_a.current_hp-dk_hp-dk_want)<.6,"…a shield given inside heals instead: 50%% of it + 마법 피해 20%% (%.1f / %.1f)"%[dk_a.current_hp-dk_hp,dk_want])
	dk_far.shield_hp+=CharacterAbility.shield_gain(dk_far,40,dk_u);verify(dk_far.shield_hp>39,"…outside the zone a shield stays a shield")
	for i in range(11):ElementEffects.advance(dk_b,.5)
	verify(dk_u.state_value("dreamTime")<=0 and not DreamKnightAbility.in_zone(dk_a) and is_equal_approx(CombatRules.defense_sum(dk_a),dk_def),"…and the zone fades after 5 s")
	verify(UnitRarity.label(CharacterCatalog.DREAM_KNIGHT)=="희귀" and UnitRole.of(CharacterCatalog.DREAM_KNIGHT)==UnitRole.PT and [SynergyCatalog.RULER,SynergyCatalog.GUARD].all(func(k):return k in SynergyCatalog.of(CharacterCatalog.DREAM_KNIGHT)) and ResourceLoader.exists("res://assets/ui/unit-icons/104.png"),"꿈결의 기사: 희귀 · 물리 탱커 · 꿈의 파편 · 수호; icon in place")
	dk_b.queue_free()
	var aw: BattleProjectile=ult_shots.filter(func(p):return p.kind=="waveAlly")[0];aw.position=bally.position;bx.ability.projectile_tick(bx,.016)
	verify(not aw.live and int(bally.state_value("ringStacks"))==1,"…an ally hit gains 울림 1")
	for i in range(4):bx.ability._stack(bx,bally,"ringStacks")
	verify(int(bally.state_value("ringStacks"))==0 and BellatrixAbility.echoing(bally),"울림 5: spent for 울려퍼지는 메아리")
	bally.current_hp=bally.max_hp*.5;bally.ultimate_gauge=0;var bhp: float=bally.current_hp
	bx.ability.projectile_tick(bx,.01)
	verify(bally.current_hp>bhp and bally.ultimate_gauge>0,"울려퍼지는 메아리: heals and charges the ultimate")
	var opt: Dictionary={"dmg":&"basic"}
	for i in range(5):bx.ability.dealt_damage(bx,bfoe,1,opt)
	verify(int(bfoe.state_value("torrentStacks"))==0 and BellatrixAbility.surging(bfoe),"격류 5: spent for 요동치는 격류")
	var nb: BattleUnit=bb.units[3];var far_b: BattleUnit=bb.units[4];far_b.position=Vector2(900,900)
	var h_near: float=nb.current_hp;var h_far: float=far_b.current_hp
	bx.ability.projectile_tick(bx,.01)
	verify(nb.current_hp<h_near and far_b.current_hp==h_far and BellatrixAbility.heal_cut(nb),"요동치는 격류: damages its side around it and cuts their healing")
	bfoe.current_hp=bfoe.max_hp*.3;var hg2: float=CharacterAbility.restore_hp(bfoe,10);bfoe.set_state("surgeCutUntil",0);bfoe.set_state("surgeUntil",0);var hn2: float=CharacterAbility.restore_hp(bfoe,10)
	verify(hn2>0 and is_equal_approx(hg2,hn2*.6),"…받는 치유 -40%")
	verify(UnitRarity.tier(CharacterCatalog.BELLATRIX)==5 and [SynergyCatalog.ECHO,SynergyCatalog.VITALITY,SynergyCatalog.STORM].all(func(k):return SynergyCatalog.of(CharacterCatalog.BELLATRIX).has(k)),"벨라트릭스 전설 · 메아리 · 활력 · 기류")
	bb.free()
	# 천국 문지기: each enemy hit gives 보호막 10/30/80 + 10% magic; 파수꾼 shields 3 allies and breaks enemy projectiles.
	var hgb:=duel(tree,[[CharacterCatalog.HEAVEN_GATE,0,Vector2(300,400)],[0,0,Vector2(220,400)],[1,0,Vector2(240,280)],[4,0,Vector2(240,520)],[5,0,Vector2(80,120)],[1,1,Vector2(700,400)]])
	var hgk: BattleUnit=hgb.units[0];hgb.started=true
	verify(is_equal_approx(HeavenGateAbility.hit_shield(hgk),10+UnitStatTable.damage_stat(hgk,&"magic")*.1) and is_equal_approx(HeavenGateAbility.ward_shield(hgk),30+UnitStatTable.damage_stat(hgk,&"magic")*.3),"천국 문지기: 보호막 10 / 30 + 마법 피해량 10% / 30%")
	hgk.combat_stats.stars=2;verify(is_equal_approx(HeavenGateAbility.hit_shield(hgk),80+UnitStatTable.damage_stat(hgk,&"magic")*.1) and is_equal_approx(HeavenGateAbility.ward_shield(hgk),250+UnitStatTable.damage_stat(hgk,&"magic")*.3),"…★2: 80 / 250");hgk.combat_stats.stars=0
	var ghit:=DamageOutcome.new();var g_s0: float=hgk.shield_hp;hgk.ability.melee_hit(hgk,null,hgb.units[5],ghit);hgk.ability.melee_hit(hgk,null,hgb.units[5],ghit)
	verify(is_equal_approx(hgk.shield_hp-g_s0,2*HeavenGateAbility.hit_shield(hgk)) and hgk.shield_remaining<=HeavenGateAbility.HIT_SHIELD_TIME+.01,"…shield per enemy hit, for 2 s")
	hgk.ability.release_ultimate(hgk,{},0)
	var g_guarded:=hgb.units.filter(func(v):return HeavenGateAbility.warded(v))
	verify(g_guarded.size()==3 and not hgb.units[4] in g_guarded and not hgk in g_guarded and g_guarded.all(func(v):return v.shield_hp>=HeavenGateAbility.ward_shield(hgk)-.01),"파수꾼: the 3 nearest allies get 보호막 and 파수꾼의 보호")
	var g_shooter: BattleUnit=hgb.units[5];var g_ally: BattleUnit=hgb.units[1]
	var g_arrow:=BattleProjectile.new();g_arrow.source=g_shooter;g_arrow.live=true;g_arrow.hit_radius=8;g_arrow.position=g_ally.position+Vector2(20,0);hgb.projectiles.append(g_arrow);hgb.add_child(g_arrow)
	var g_far_arrow:=BattleProjectile.new();g_far_arrow.source=g_shooter;g_far_arrow.live=true;g_far_arrow.hit_radius=8;g_far_arrow.position=hgb.units[4].position+Vector2(10,0);hgb.projectiles.append(g_far_arrow);hgb.add_child(g_far_arrow)
	hgk.ability.projectile_tick(hgk,.016)
	verify(not g_arrow.live and g_far_arrow.live,"파수꾼의 보호: enemy projectiles touching the barrier break, others fly on")
	hgb.clock.elapsed+=HeavenGateAbility.WARD_TIME+.1;verify(not HeavenGateAbility.warded(g_ally),"…for 5 s")
	verify(UnitRarity.tier(CharacterCatalog.HEAVEN_GATE)==2 and SynergyCatalog.of(CharacterCatalog.HEAVEN_GATE).has(SynergyCatalog.LIGHT) and SynergyCatalog.of(CharacterCatalog.HEAVEN_GATE).has(SynergyCatalog.ENDURE),"천국 문지기 고급 · 환상 · 인내")
	hgb.free()
	# 지켜보는자: 응시 on the nearest enemy (받는 치유 -40%, damage every 2 s, faster with attack speed); 경외감 roots it and drains its gauge.
	var wb:=duel(tree,[[CharacterCatalog.WATCHER_EYE,0,Vector2(150,400)],[0,1,Vector2(400,400)],[0,1,Vector2(650,400)]])
	var we: BattleUnit=wb.units[0];var near: BattleUnit=wb.units[1];var far2: BattleUnit=wb.units[2];wb.started=true
	near.current_hp=near.max_hp*.3
	we.ability.tick(we,.01)
	verify(WatcherAbility.target_of(we)==near and WatcherAbility.gazed(near) and not WatcherAbility.gazed(far2) and not we.ability.can_attack(we,near),"억압하는 시선: 응시 on the nearest enemy only; no attack of its own")
	var hg: float=CharacterAbility.restore_hp(near,20);var gid: float=near.state_value("gazedBy");near.set_state("gazedBy",0);var hn: float=CharacterAbility.restore_hp(near,20);near.set_state("gazedBy",gid)
	verify(hn>0 and is_equal_approx(hg,hn*.6),"응시: 받는 치유 -40% (%.1f vs %.1f)"%[hg,hn])
	var spd: float=EquipmentCombatEffects.attack_speed(we);var h1: float=near.current_hp
	we.ability.tick(we,WatcherAbility.TICK/spd*.9);verify(near.current_hp==h1,"…no damage before 2 s")
	we.ability.tick(we,WatcherAbility.TICK/spd*.15);verify(near.current_hp<h1,"…damage every 2 s (÷ attack speed)")
	var fast: float=we.state_value("gazeClock");we.combat_stats.attack_speed*=2;we.set_state("gazeClock",0);we.ability.tick(we,.5)
	verify(we.state_value("gazeClock")>.5*spd*1.9,"…attack speed makes it tick faster")
	near.ultimate_gauge=80;we.ability.release_ultimate(we,{},0)
	verify(near.state_value("rootedUntil")>=wb.clock.elapsed+2.99 and is_equal_approx(near.ultimate_gauge,50),"경외감: 속박 3초, 궁극기 게이지 -30")
	near.receive_damage(99999,we);we.ability.tick(we,.01)
	verify(WatcherAbility.target_of(we)==far2,"…when it falls, 응시 moves to the next nearest")
	verify(UnitRarity.tier(CharacterCatalog.WATCHER_EYE)==3 and SynergyCatalog.of(CharacterCatalog.WATCHER_EYE).has(SynergyCatalog.WATCHER) and SynergyCatalog.of(CharacterCatalog.WATCHER_EYE).has(SynergyCatalog.ARCANE),"지켜보는자 희귀 · 감시자 · 비전")
	wb.free()
	# 고블린: 강탈 takes an item of the strongest foe (back when it falls); gold per 5th attack and per foe dashed through.
	var gob:=duel(tree,[[CharacterCatalog.GOBLIN,0,Vector2(150,400)],[0,1,Vector2(450,400)],[4,1,Vector2(600,700)]])
	var gb: BattleUnit=gob.units[0];var rich: BattleUnit=GoblinAbility.strongest(gb);var gem: ItemData=ItemCatalog.all().values().filter(func(i):return i is ItemData and i.hp_bonus>0)[0]
	rich.combat_stats.add_item_live(gem);var ghp0: float=rich.max_hp;var gatk0: float=rich.combat_stats.attack
	gb.character_specific_state["gobRaidWait"]=.01
	for n in range(240):
		gb.ability.tick(gb,1.0/60)
		if not gb.character_specific_state.has("gobRaid") and n>2:break
	verify(int(gob.combat_event_counts.get(&"goblin_steal",0))==1 and not gem in rich.combat_stats.items and gem in gb.combat_stats.items and gb.position.distance_to(Vector2(150,400))<5,"강탈: leaps to the strongest foe, takes its item, comes back")
	verify(is_equal_approx(rich.combat_stats.attack,gatk0/gem.attack_multiplier) and absf(rich.max_hp-(ghp0-gem.hp_bonus)/gem.max_hp_multiplier)<.01,"…the foe loses the item's stats")
	gb.ability.on_death(gb)
	verify(gem in rich.combat_stats.items and absf(rich.max_hp-ghp0)<.01 and is_equal_approx(rich.combat_stats.attack,gatk0),"…and gets it back when the goblin falls")
	for n in range(5):gb.ability.release_basic(gb)
	verify(int(gb.state_value("bountyGold"))==10,"단검: the 5th basic attack earns 10 gold")
	var far_hp: float=gob.units[2].current_hp;gb.position=Vector2(150,400);gb.ability.release_ultimate(gb,{},0)
	for n in range(60):gb.ability.tick(gb,1.0/60)
	var gnear: BattleUnit=gob.units[1]
	verify(int(gb.state_value("bountyGold"))==40 and gnear.current_hp<gnear.max_hp and gnear.state_value("noHealUntil")>gob.clock.elapsed+3.5 and gnear.state_value("bleedStacks")>=3 and gob.units[2].current_hp==far_hp,"슬쩍하기: passes through the near foe: damage, 치유불가 4초, 출혈 3, 30 gold (not the far one)")
	verify(UnitRarity.tier(CharacterCatalog.GOBLIN)==4 and SynergyCatalog.of(CharacterCatalog.GOBLIN).has(SynergyCatalog.MONSTER) and SynergyCatalog.of(CharacterCatalog.GOBLIN).has(SynergyCatalog.SWIFT) and SynergyCatalog.of(CharacterCatalog.GOBLIN).has(SynergyCatalog.RED) and UnitRarity.tier(35)==2,"고블린: 영웅 · 몬스터 · 신속 · 붉은 힘; 슬라임: 고급")
	gob.free()
	# 재의 주술사: 잿빛 화살 sets 화상 2; 붉은 여명 charges 2 s ÷ attack speed, then a beam hits along its line with 화상 5.
	var ash:=duel(tree,[[CharacterCatalog.ASH_SHAMAN,0,Vector2(150,400)],[0,1,Vector2(500,400)],[0,1,Vector2(700,410)],[0,1,Vector2(500,700)]])
	var sh: BattleUnit=ash.units[0];for u in ash.units.slice(1):u.max_hp=9999;u.current_hp=9999
	sh.ability.dealt_damage(sh,ash.units[1],1,{"dmg":&"basic"})
	verify(ash.units[1].state_value("burnStacks")==2,"잿빛 화살: 화상 2")
	sh.combat_stats.attack_speed=2.0;sh.ability.release_ultimate(sh,{"angle":0.0},0)
	verify(is_equal_approx(float(sh.character_specific_state.ashCharge.time),1.0) and sh.ability.locked(sh),"붉은 여명: 2초 ÷ 공격속도 2 = 1초 모으기, 움직이지 않음")
	sh.ability.tick(sh,.5);verify(int(ash.combat_event_counts.get(&"ash_beam",0))==0,"…no beam yet")
	sh.ability.tick(sh,.6)
	verify(int(ash.combat_event_counts.get(&"ash_beam",0))==1 and ash.units[1].current_hp<9999 and ash.units[2].current_hp<9999 and ash.units[3].current_hp==9999 and ash.units[2].state_value("burnStacks")>=5,"…then the beam hits both enemies on its line (화상 5), not the one off it")
	verify(is_equal_approx(AshShamanAbility.beam_width(sh),64),"붉은 여명: 공격속도 2 -> beam 4x as wide (16 -> 64)")
	sh.combat_stats.attack_speed=.5;verify(is_equal_approx(AshShamanAbility.beam_width(sh),8),"…공격속도 0.5 -> half as wide")
	verify(CharacterCatalog.ASH_SHAMAN in SynergyCatalog.DEFS[SynergyCatalog.MAGIC].units and CharacterCatalog.ASH_SHAMAN in SynergyCatalog.DEFS[SynergyCatalog.BLAZE].units and CharacterCatalog.ASH_SHAMAN in SynergyCatalog.DEFS[SynergyCatalog.SWIFT].units and UnitRarity.tier(CharacterCatalog.ASH_SHAMAN)==5,"재의 주술사: 전설 · 학회 · 타오르는 힘 · 신속")
	ash.free()
	# 몬스터 2: damage by the HP lost; kills grow its units for the run; 괴수 도약; 파괴 2: area damage +10%.
	var t:=TowerController.new();t.new_run(19,73)
	var g:=duel(tree,[[35,0,Vector2(150,300)],[39,0,Vector2(150,500)],[18,0,Vector2(150,700)],[0,1,Vector2(600,400)],[0,1,Vector2(640,560)]])
	for u in g.units.filter(func(v):return v.team==0):u.source_member_id=t.guild.create_member(u.data.type_id).member_id
	SynergyCatalog.apply(g,t.guild)
	verify(is_equal_approx(SynergyCatalog.damage_factor(g.units[0],{"tags":[&"area"],"kind":&"physical"}),1.0) and is_equal_approx(SynergyCatalog.flat_points(g.units[0],{"tags":[&"area"],"kind":&"physical"}).x,15),"몬스터 2: no bonus at full HP; area +10")
	g.units[0].current_hp=g.units[0].max_hp*.5
	verify(is_equal_approx(SynergyCatalog.damage_factor(g.units[0],{"tags":[],"kind":&"physical"}),1.075) and is_equal_approx(SynergyCatalog.damage_factor(g.units[2],{"tags":[],"kind":&"physical"}),1.0),"몬스터: half HP lost → +7.5% (0.3% per 2%); not on other allies")
	# 궁극의 힘: ultimate hits only; 궁극의 힘 units more (15 / 22 at 2, 130 / 200 at 6).
	var ud: Dictionary=SynergyCatalog.DEFS[SynergyCatalog.ULTIMATE]
	var saved_tiers: Dictionary=g.synergy_tiers[0].duplicate()
	g.synergy_tiers[0]={SynergyCatalog.ULTIMATE:1};var mage: BattleUnit=g.units[0];var bolt_type: int=mage.data.type_id
	verify(ud.units==[20,98,100] and ud.steps==[2,4,6] and SynergyCatalog.ULTIMATE in SynergyCatalog.of(20),"궁극의 힘: 번개 마법사 · 파우더, steps 2 / 4 / 6")
	var ult_spec: Dictionary={"tags":[],"kind":&"magic","skill":&"ultimate"}
	verify(SynergyCatalog.flat_points(mage,ult_spec).x==15 and SynergyCatalog.flat_points(mage,{"tags":[],"kind":&"magic","skill":&"basic"}).x==0,"궁극의 힘 2: every ally's ultimate +15, not its basic attack")
	g.synergy_tiers[0]={SynergyCatalog.ULTIMATE:3}
	verify(SynergyCatalog.flat_points(mage,ult_spec).x==130 and bolt_type!=20,"궁극의 힘 6: ultimate +130 for other allies")
	# 수호: 5 s shields (50 / 70 at 2), and 신성한 수호 +5% damage while a shield holds.
	var gd: Dictionary=SynergyCatalog.DEFS[SynergyCatalog.GUARD]
	verify(gd.units==[55,99,104] and gd.ally==[50,90,190] and gd.own==[70,130,290] and SynergyCatalog.GUARD in SynergyCatalog.of(55),"수호: 승려, shields 50 / 90 / 190, 수호 units 70 / 130 / 290")
	g.synergy_tiers[0]={SynergyCatalog.GUARD:1};var before_shield: float=mage.shield_hp;mage.shield_hp=0
	var unshielded: float=SynergyCatalog.damage_factor(mage,{"tags":[],"skill":&"basic"})
	SynergyCatalog.guard_shields(g,0)
	verify(is_equal_approx(mage.shield_hp,50) and mage.shield_remaining>=5.0,"수호 2: every ally gets shield 50 for 5 s")
	verify(is_equal_approx(SynergyCatalog.damage_factor(mage,{"tags":[],"skill":&"basic"}),unshielded*1.05),"신성한 수호: +5% while shielded")
	# 주는 · 받는 보호막 및 회복량 scale shields too.
	var keep_in: float=mage.healing_received;mage.healing_received=1.5;mage.shield_hp=0;SynergyCatalog.guard_shields(g,0)
	var giver: BattleUnit=g.units.filter(func(v):return v.team==mage.team and v!=mage)[0] if g.units.any(func(v):return v.team==mage.team and v!=mage) else mage
	var keep_out: float=giver.healing_power;giver.healing_power=2.0
	verify(is_equal_approx(mage.shield_hp,75) and is_equal_approx(CharacterAbility.shield_gain(mage,10,giver),30),"받는 보호막 및 회복량 ×1.5 → 수호 shield 75; 주는 ×2 doubles a shield given")
	mage.healing_received=keep_in;giver.healing_power=keep_out
	var keep_poison: float=mage.state_value("poisonStacks");mage.set_state("poisonStacks",1.0)
	verify(is_equal_approx(CharacterAbility.shield_gain(mage,10,giver),10*giver.healing_power*mage.healing_received*ElementEffects.POISON_HEAL) and "받는 보호막 및 회복량 -40%" in StatusCatalog.ENTRIES[&"poison"][3],"맹독: 받는 보호막 -40% too, and its text says so")
	mage.set_state("poisonStacks",keep_poison)
	mage.shield_hp=before_shield
	# 사선 장악: range +15 (melee half), 저격수 +0% near up to +30% at 500.
	var sd: Dictionary=SynergyCatalog.DEFS[SynergyCatalog.SIGHTLINE]
	verify(sd.units==[18,101] and sd.ally==[15,40,130] and sd.own==[20,55,180],"사선 장악: 탱크, range 15 / 40 / 130, 사선 장악 units 20 / 55 / 180")
	var foe_u: BattleUnit=g.units.filter(func(v):return v.team!=mage.team)[0];var keep_at: Vector2=foe_u.position;var keep_data: UnitData=mage.data
	var reach_before: float=mage.data.attack_range;SynergyCatalog.add_range(mage,15)
	verify(is_equal_approx(mage.data.attack_range,reach_before+15) and keep_data.attack_range==reach_before,"사선 장악: +15 range on this unit only")
	mage.data=keep_data;g.synergy_tiers[0]={SynergyCatalog.SIGHTLINE:1}
	foe_u.position=mage.position+Vector2(80,0);var near_f: float=SynergyCatalog.sniper_factor(mage,foe_u)
	foe_u.position=mage.position+Vector2(300,0);var mid_f: float=SynergyCatalog.sniper_factor(mage,foe_u)
	foe_u.position=mage.position+Vector2(700,0);var far_f: float=SynergyCatalog.sniper_factor(mage,foe_u)
	verify(is_equal_approx(near_f,1.0) and is_equal_approx(mid_f,1.15) and is_equal_approx(far_f,1.3),"저격수: +0% at 80, +15% at 300, +30% at 700")
	foe_u.position=keep_at
	g.synergy_tiers[0]=saved_tiers
	var md: Dictionary=SynergyCatalog.DEFS[SynergyCatalog.MONSTER]
	verify(md.steps==[2,4,7,10] and md.attack==[.15,.35,.80,1.55] and md.leap_stun==[.5,.8,1.5,3.0] and is_equal_approx(float(md.lost[3])*200,2.5),"몬스터: 2 / 4 / 7 / 10, 공격력 15 / 35 / 80 / 155%, 2%당 0.3 / 0.6 / 1.2 / 2.5%, 기절 0.5 / 0.8 / 1.5 / 3초")
	var beast: BattleUnit=g.units[1];var hp0: float=beast.max_hp;var size0: float=beast.combat_scale()
	g.units[3].invincible_remaining=0;g.units[3].receive_damage(g.units[3].current_hp+g.units[3].shield_hp+1,beast)
	verify(not g.units[3].alive and is_equal_approx(beast.max_hp,hp0+10) and beast.combat_scale()>size0,"무시무시한 괴물: a kill → max HP +10 and a little bigger")
	SynergyCatalog.settle_monster(t.guild,g)
	verify(SynergyCatalog.monster_kills(t.guild.state,beast.source_member_id)==1 and SynergyCatalog.monster_hp(t.guild.state,beast.source_member_id)==10,"…kept for the run (+10 max HP in the guild)")
	var mfoe: BattleUnit=g.units[4];var hp1: float=mfoe.current_hp
	SynergyCatalog.tick(g,SynergyCatalog.SUPPRESS_DELAY-.01);SynergyCatalog.tick(g,.02)
	verify(int(g.combat_event_counts.get(&"monster_leap",0))==2,"괴수 도약: at the start every 몬스터 unit leaps at its nearest foe")
	for n in range(40):SynergyCatalog.tick(g,1.0/60)
	verify(mfoe.current_hp<hp1 and mfoe.stun_remaining>=.4 and int(g.combat_event_counts.get(&"monster_land",0))>=1,"…lands for area damage and a 0.5 s stun")
	g.free()

## 야생의 신수 (0.99.29): joins the 야생 side, outside the sortie; stronger per step; leaves when
## the side's guild units are all down.
func wild_beast(tree: SceneTree) -> void:
	verify(not CharacterCatalog.WILD_BEAST in CharacterCatalog.playable() and SynergyCatalog.of(CharacterCatalog.WILD_BEAST).is_empty(),"the 신수 is never recruited and has no synergy")
	var hp: Array=[]
	for rows in [[[24,0,Vector2(150,300)],[11,0,Vector2(150,450)],[0,1,Vector2(650,400)]],[[24,0,Vector2(150,250)],[11,0,Vector2(150,350)],[36,0,Vector2(150,450)],[33,0,Vector2(150,550)],[0,1,Vector2(650,400)]]]:
		var b:=duel(tree,rows)
		for u in b.units.filter(func(v):return v.team==0):u.source_member_id="m%d"%u.battle_id
		var before: int=b.units.size()
		SynergyCatalog.apply(b);step(b,.05)
		var beasts: Array=b.units.filter(func(u):return u.data.type_id==CharacterCatalog.WILD_BEAST)
		verify(b.units.size()==before+beasts.size() and beasts.size()==int(SynergyCatalog.DEFS[SynergyCatalog.WILD].beasts[int(b.synergy_tiers[0][SynergyCatalog.WILD])-1]) and beasts[0].team==0 and beasts[0].source_member_id.is_empty() and int(b.combat_event_counts.get(&"beast_summon",0))==beasts.size(),"야생 %d단계: one 신수 joins the side (no guild member, not in the sortie)"%int(b.synergy_tiers[0][SynergyCatalog.WILD]))
		hp.append(beasts[0].max_hp)
		var tier: int=int(b.synergy_tiers[0][SynergyCatalog.WILD])
		var wild: Array=b.units.filter(func(v):return v.team==0 and not v.source_member_id.is_empty())
		verify(wild.all(func(v):return is_equal_approx(v.synergy_attack,1+SynergyCatalog.DEFS[SynergyCatalog.WILD].attack[tier-1])),"야생 %d단계: its units' attack +%d%%"%[tier,roundi(SynergyCatalog.DEFS[SynergyCatalog.WILD].attack[tier-1]*100)])
		if rows.size()==3:
			for v in wild:v.current_hp=v.max_hp-100
			beasts[0].ability.dealt_damage(beasts[0],b.units[2],200,{})
			verify(wild.all(func(v):return v.current_hp>v.max_hp-100 and v.current_hp<v.max_hp-100+20+.01),"유대: 10% of the 신수's damage heals the 야생 units, split")
			SynergyCatalog.summon_beast(b,wild,3,null);step(b,.05)
			verify(b.units.filter(func(u):return u.data.type_id==CharacterCatalog.WILD_BEAST and u.alive).size()==4,"야생 3단계: two 신수 join")
			for u in b.units.filter(func(v):return v.team==0 and not v.source_member_id.is_empty()):u.receive_damage(9999,null)
			step(b,.05)
			verify(b.units.filter(func(u):return u.data.type_id==CharacterCatalog.WILD_BEAST).all(func(u):return not u.alive) and int(b.combat_event_counts.get(&"beast_fade",0))==4,"with its guild units down every 신수 goes back to the forest")
		b.free()
	verify(absf(hp[1]-hp[0]/SynergyCatalog.BEAST_HP[0]*SynergyCatalog.BEAST_HP[1])<=2,"step 2: 매우 강해진 신수 (HP %d → %d)"%[hp[0],hp[1]])
	var fb:=duel(tree,[[24,0,Vector2(150,300)],[11,0,Vector2(150,450)],[0,1,Vector2(650,400)]]);var wl: Array=fb.units.filter(func(v):return v.team==0)
	var beast_of: Callable=func():return fb.units.filter(func(u):return u.data.type_id==CharacterCatalog.WILD_BEAST).back()
	SynergyCatalog.summon_beast(fb,wl,1,null);step(fb,.05);var plain=beast_of.call()
	wl[0].combat_stats.summon_hp+=1.0;wl[1].combat_stats.summon_damage+=.5
	SynergyCatalog.summon_beast(fb,wl,1,null);step(fb,.05);var fed=beast_of.call()
	verify(fed!=plain and absf(fed.max_hp-plain.max_hp*1.2)<=2 and is_equal_approx(fed.combat_stats.physical_damage,plain.combat_stats.physical_damage*1.1),"신수: 20%% of each 야생 unit's 소환수 HP · 소환수 피해 (HP %d → %d)"%[plain.max_hp,fed.max_hp])
	fb.free()

## 크리스마스 (0.99.29): a gift after every battle from the table; step 2 doubles amounts and lifts
## item grades.
func christmas_gifts(tree: SceneTree) -> void:
	var t:=TowerController.new();t.new_run(19,73)
	var b:=duel(tree,[[42,0,Vector2(150,300)],[41,0,Vector2(150,450)],[0,1,Vector2(650,400)]])
	verify(SynergyCatalog.christmas_gift(t.guild,b,RandomNumberGenerator.new()).is_empty(),"no 크리스마스 on the side: no gift")
	b.synergy_tiers[0]={SynergyCatalog.CHRISTMAS:1}
	var rng:=RandomNumberGenerator.new();rng.seed=7;var kinds: Dictionary={};var golds: Array=[]
	for n in range(1000):
		var before: int=t.guild.state.gold
		var g: Dictionary=SynergyCatalog.christmas_gift(t.guild,b,rng);kinds[g.kind]=int(kinds.get(g.kind,0))+1
		if g.kind==&"gold":golds.append(t.guild.state.gold-before)
	print("CHRISTMAS ",kinds)
	verify(absf(kinds.get(&"gold",0)/1000.0-.51)<.05 and absf(kinds.get(&"tokens",0)/1000.0-.27)<.05 and absf(kinds.get(&"heal",0)/1000.0-.10)<.03 and golds.all(func(x):return x in [150,350,500]),"step 1: gold 51% (150 / 350), tokens 27%, heal 10%")
	b.synergy_tiers[0]={SynergyCatalog.CHRISTMAS:2};golds.clear();var items: Array=[]
	for n in range(600):
		var before: int=t.guild.state.gold;var count: int=t.guild.state.inventory.size()
		var g: Dictionary=SynergyCatalog.christmas_gift(t.guild,b,rng)
		if g.kind==&"gold":golds.append(t.guild.state.gold-before)
		if t.guild.state.inventory.size()>count:items.append(ItemCatalog.grade_of(t.guild.state.inventory.back().kind))
	verify(golds.all(func(x):return x in [300,700,500]) and not items.is_empty() and not items.has(&"common"),"step 2: gold doubled (300 / 700), items a grade higher (no 일반)")
	b.free()

## 환상 찬란한 혜성: after a turning point comets fall near enemies; every enemy hit gives 1 신성
## (4 a comet at most), and 신성 (kept with the tower run) brings more comets.
func light_trials(tree: SceneTree) -> void:
	var d: Dictionary=SynergyCatalog.DEFS[SynergyCatalog.LIGHT]
	verify(d.attack==[.30,.50,1.20] and d.comet_per==[20,15,10],"환상: 공격력 +30/50/120%, 신성 20/15/10당 혜성 +1")
	var t:=TowerController.new();t.new_run(19,73);var run: RunState=t.guild.state
	var b:=duel(tree,[[5,0,Vector2(150,300)],[28,0,Vector2(150,450)],[0,1,Vector2(650,400)],[0,1,Vector2(710,400)],[0,1,Vector2(590,400)],[0,1,Vector2(650,460)],[0,1,Vector2(650,340)]])
	for u in b.units.filter(func(v):return v.team==0):u.source_member_id=t.guild.create_member(u.data.type_id).member_id
	for u in b.units:u.stun_remaining=999
	for u in b.units.filter(func(v):return v.team==1):u.max_hp=99999;u.current_hp=99999
	SynergyCatalog.apply(b,t.guild)
	verify(is_equal_approx(b.units[0].synergy_attack,1.3),"환상 2: its units' attack +30% (no 신성 bonus)")
	SynergyCatalog.light_comets(b,0)
	verify(b.synergy_bombs.filter(func(x):return x.get("comet",false)).size()==1,"신성 0: one comet")
	verify(b.units.filter(func(v):return v.team==1).size()==5,"five enemies")
	for x in b.synergy_bombs:x.point=b.units[2].position
	var hp: float=b.units[2].current_hp
	for i in range(80):b.simulate(1.0/60)
	verify(b.units[2].current_hp<hp and SynergyCatalog.divinity(run)==4 and int(b.get_meta("light_result",0))==4,"the comet hits 5 enemies: big damage, 신성 +4 (at most 4 a comet), kept with the run")
	run.synergy_state["divinity"]=41;b.synergy_counts["divinity_0"]=41;b.synergy_bombs.clear()
	SynergyCatalog.light_comets(b,0)
	verify(b.synergy_bombs.filter(func(x):return x.get("comet",false)).size()==3,"신성 41: 1 + 2 comets")
	# 대전: 신성 from a comet counts double.
	b.synergy_bombs.clear();b.synergy_counts["divinity_0"]=0;b.room_id="pvp:1";SynergyCatalog.light_comets(b,0)
	b.synergy_bombs=b.synergy_bombs.slice(0,1);b.synergy_bombs[0].point=b.units[2].position
	for i in range(80):b.simulate(1.0/60)
	verify(int(b.synergy_counts["divinity_0"])==8,"대전: a comet hitting 5 gives 신성 8 (×2)")
	run.synergy_state["divinity"]=41
	verify(d.comet_radius==[165.0,215.0,275.0] and d.comet_share==[3.5,5.5,9.0],"환상 혜성: 범위 165/215/275, 피해 ×3.5/5.5/9")
	b.free()
	# Saved with the run.
	var doc: Dictionary=JSON.parse_string(JSON.stringify(SaveSnapshotBuilder.capture(t,"light",1).document))
	var back: SaveLoadResult=SaveSnapshotLoader.restore(doc)
	verify(back.ok() and SynergyCatalog.divinity(back.run)==41,"신성 is saved with the run")
	verify(SaveMigrator.v14_to_v15({"schema_version":14,"run":{}}).run.synergy_state=={},"older saves start without synergy progress")

## 도시의 영웅 일당, 신앙, 마법 토큰.
func city_jet_magic(tree: SceneTree) -> void:
	var t:=TowerController.new();t.new_run(19,73);var run: RunState=t.guild.state;var rng:=RandomNumberGenerator.new();rng.seed=3
	# 도시의 영웅 일당: by the result, kills and fallen allies; 청산 pays the stack, 유지 adds 피로.
	var b:=duel(tree,[[17,0,Vector2(150,300)],[29,0,Vector2(150,450)],[0,1,Vector2(650,400)],[0,1,Vector2(650,500)],[0,1,Vector2(650,600)]])
	b.units[1].source_member_id="m";b.synergy_tiers[0]={SynergyCatalog.CITY:1}
	for k in [1,2,3]:b.units[k].alive=false
	var room:=RoomState.new();room.room_type=RoomType.BATTLE;var boss:=RoomState.new();boss.room_type=RoomType.BOSS
	verify(SynergyCatalog.settle_city(t.guild,b,BattleEndReason.Value.VICTORY,room,rng).text=="일당 +3 (3)","타워 승리: 1 + 아군 사망 2 (no kill 일당 before step 4)")
	SynergyCatalog.settle_city(t.guild,b,BattleEndReason.Value.VICTORY,boss,rng);SynergyCatalog.settle_city(t.guild,b,BattleEndReason.Value.DEFEAT,room,rng)
	verify(SynergyCatalog.salary(run)==3+7+5,"보스 승리 5 · 패배 3 (+ the same deaths)")
	run.synergy_state["salary"]=0
	SynergyCatalog.settle_city(t.guild,b,BattleEndReason.Value.VICTORY,null,rng,0,true);SynergyCatalog.settle_city(t.guild,b,BattleEndReason.Value.DEFEAT,null,rng,0,true)
	verify(SynergyCatalog.salary(run)==3+6,"대전: 승리 3 · 패배 6 (no kill 일당 before step 4)")
	run.synergy_state["salary"]=0;b.synergy_tiers[0]={SynergyCatalog.CITY:2}
	SynergyCatalog.settle_city(t.guild,b,BattleEndReason.Value.VICTORY,room,rng);SynergyCatalog.settle_city(t.guild,b,BattleEndReason.Value.VICTORY,null,rng,0,true)
	verify(SynergyCatalog.salary(run)==6+9,"4단계: every part +1 and 1 per 2 kills (대전: 승리 5 + 처치당 2)")
	run.synergy_state["salary"]=12;run.synergy_state["fatigue"]=2;var gold: int=run.gold;var items: int=run.inventory.size()
	var paid: String=SynergyCatalog.cash_out(run,rng)
	verify(not paid.is_empty() and SynergyCatalog.salary(run)==0 and SynergyCatalog.fatigue(run)==0 and run.gold==gold+600 and run.inventory.size()==items+3,"청산 12: 600 G and 3 items; 일당 and 피로 clear")
	run.synergy_state["salary"]=95;gold=run.gold;var tokens: int=run.tokens
	SynergyCatalog.cash_out(run,rng)
	verify(run.gold>=gold+8000 and run.tokens==tokens+20 and run.inventory.filter(func(i):return ItemCatalog.grade_of(i.kind)==&"ancient").size()==2,"일당 90+: 8000 G, 20 tokens, 2 고대 items")
	run.synergy_state["salary"]=12;gold=run.gold
	SynergyCatalog.cash_out(run,rng,true)
	verify(run.gold==gold+600*SynergyCatalog.SALARY_PVP,"대전 청산: twice the gold and tokens")
	run.synergy_state["salary"]=0;var others: int=run.guild_members.values().filter(func(m):return m.is_alive() and not SynergyCatalog.CITY in SynergyCatalog.of(m.unit_type_id)).size()
	var kept: int=SynergyCatalog.keep_salary(run,rng)+SynergyCatalog.keep_salary(run,rng)
	verify(SynergyCatalog.fatigue(run)==2 and SynergyCatalog.salary(run)==kept and kept<=2*others,"유지: 피로 +1 each time; other units may add 일당")
	var lucky:=RandomNumberGenerator.new();var total: int=0;var legend:=t.guild.create_member(CharacterCatalog.playable().filter(func(k):return UnitRarity.tier(k)==5 and not SynergyCatalog.CITY in SynergyCatalog.of(k))[0])
	for m in run.guild_members.values().filter(func(v):return v!=legend):m.current_hp=0
	for n in range(2000):lucky.seed=n;total+=SynergyCatalog.keep_salary(run,lucky)
	verify(total>200 and total<400,"전설 unit: about 15%% (%d / 2000)"%total)
	run.synergy_state["fatigue"]=2
	b.free()
	var c:=duel(tree,[[17,0,Vector2(150,300)],[29,0,Vector2(150,450)],[0,0,Vector2(150,600)],[0,1,Vector2(650,400)]])
	for u in c.units.filter(func(v):return v.team==0):u.source_member_id=t.guild.create_member(u.data.type_id).member_id
	SynergyCatalog.apply(c,t.guild)
	var waiting: int=t.guild.living_members().size()-3
	verify(waiting>0 and is_equal_approx(SynergyCatalog.damage_factor(c.units[0],{"tags":[],"kind":&"physical"}),1+.02*waiting) and is_equal_approx(SynergyCatalog.damage_factor(c.units[2],{"tags":[],"kind":&"physical"}),1.0),"시민들의 응원: +2%% per unit left waiting (%d), 도시의 영웅 units only"%waiting)
	verify(is_equal_approx(SynergyCatalog.fatigue_taken(c.units[0]),1.06) and is_equal_approx(SynergyCatalog.fatigue_taken(c.units[2]),1.0),"피로 2: 도시의 영웅 units take +6%")
	c.free()
	# 신앙 (3 units): the unit on the circle vanishes for 재물 by grade; three 신앙 deaths call the 사도.
	var j:=duel(tree,[[37,0,Vector2(120,250)],[50,0,SynergyCatalog.OFFERING_POINT],[16,0,Vector2(120,600)],[0,1,Vector2(650,400)]])
	for u in j.units.filter(func(v):return v.team==0):u.source_member_id=t.guild.create_member(u.data.type_id).member_id
	run.synergy_state["offerings"]=0;var gone_id: String=j.units[1].source_member_id
	SynergyCatalog.apply(j,t.guild);step(j,.05)
	verify(not j.units[1].alive and j.units[0].alive and int(run.synergy_state.offerings)==UnitRarity.tier(50) and int(j.combat_event_counts.get(&"jet_offering",0))==1,"the unit on the circle is offered; 재물 = its grade (%d)"%UnitRarity.tier(50))
	verify(is_equal_approx(SynergyCatalog.attack_factor(j.units[0]),1.3),"신앙 3: its units' attack +30%, no 재물 attack")
	j.units[3].stun_remaining=999;j.units[3].invincible_remaining=999
	for k in [0,2]:j.units[k].invincible_remaining=0;j.units[k].receive_damage(j.units[k].current_hp+j.units[k].shield_hp+1,null)
	step(j,.1)
	verify(SynergyCatalog.gathering(j,0) and not j.finished,"three 신앙 down: the energy gathers and the battle goes on with no unit left")
	step(j,SynergyCatalog.APOSTLE_GATHER+.2)
	var apostle: Array=j.units.filter(func(v):return v.alive and v.data.type_id==CharacterCatalog.APOSTLE)
	verify(apostle.size()==1 and apostle[0].team==0 and not j.finished and int(j.combat_event_counts.get(&"apostle_burst",0))==1,"…then the 사도 bursts out at the middle for its side")
	var want: float=0.0
	for k in [0,1,2]:want+=j.units[k].combat_stats.max_hp*.1
	verify(SynergyCatalog.DEFS[SynergyCatalog.JET].apostle==[1.0,1.8,3.5],"사도 단계 배율 ×1 / ×1.8 / ×3.5");verify(apostle.size()==1 and is_equal_approx(apostle[0].max_hp,roundf((CharacterCatalog.all()[CharacterCatalog.APOSTLE].max_hp*UnitBalance.hp(CharacterCatalog.all()[CharacterCatalog.APOSTLE])+want)*SynergyCatalog.DEFS[SynergyCatalog.JET].apostle[0]*(1+.006*UnitRarity.tier(50)))),"사도 HP: its own + 10% of each 신앙 unit, ×0.8 at 3 신앙, ×(1 + 0.6% per 재물)")
	# 세라핌: 실명 and 치유불가 on every enemy.
	if apostle.size()==1:
		apostle[0].ability.release_ultimate(apostle[0],{},0)
		verify(j.units[3].state_value("blindTime")>=4.9 and j.units[3].state_value("noHealUntil")>j.clock.elapsed+4.9,"세라핌: 실명 · 치유불가 5초")
	SynergyCatalog.settle_jet(t.guild,j)
	verify(t.guild.get_member(gone_id)==null and t.guild.get_member(j.units[0].source_member_id)!=null,"소멸: the offered unit has left the guild")
	j.free()
	# 마법 토큰: more for a loss; a won boss room opens the shop; buying spends tokens; the next battle closes it.
	run.synergy_state["magic_tokens"]=0
	var m:=duel(tree,[[2,0,Vector2(150,300)],[20,0,Vector2(150,450)],[0,1,Vector2(650,400)]])
	m.synergy_tiers[0]={SynergyCatalog.MAGIC:1}
	SynergyCatalog.settle_magic(t.guild,m,BattleEndReason.Value.DEFEAT,room,rng);SynergyCatalog.settle_magic(t.guild,m,BattleEndReason.Value.VICTORY,room,rng)
	verify(SynergyCatalog.magic_tokens(run)==17 and SynergyCatalog.magic_shop(run).get("open",false),"마법 토큰: defeat +9, win +3; any battle with 학회 on opens the shop")
	run.synergy_state["magic_tokens"]=0;SynergyCatalog.settle_magic(t.guild,m,BattleEndReason.Value.DEFEAT,null,rng,0,SynergyCatalog.MULTI_MAGIC_FACTOR)
	verify(SynergyCatalog.magic_tokens(run)==24,"마법 토큰: 대전 gives twice as many (%d)"%SynergyCatalog.magic_tokens(run))
	run.synergy_state["magic_shop"]={};m.synergy_tiers[0]={}
	SynergyCatalog.settle_magic(t.guild,m,BattleEndReason.Value.VICTORY,boss,rng)
	verify(not SynergyCatalog.magic_shop(run).get("open",false),"…not without 학회");m.synergy_tiers[0]={SynergyCatalog.MAGIC:1}
	run.synergy_state["magic_tokens"]=40
	var out: Dictionary=SynergyCatalog.settle_magic(t.guild,m,BattleEndReason.Value.VICTORY,boss,rng)
	var offers: Array=SynergyCatalog.magic_shop(run).offers
	verify(out.get("shop",false) and offers.filter(func(o):return o.category=="stat").size()==2 and offers.filter(func(o):return o.category=="unit").size()==2 and offers.filter(func(o):return o.category=="artifact").size()==1 and offers.size()==7,"a won boss room opens the 마법 토큰 상점 (level 1: 2 stats, 2 random, 2 units, 1 아티팩트)")
	magic_shop_levels(rng)
	m.free()
	var next:=duel(tree,[[0,0,Vector2(150,300)],[0,1,Vector2(650,400)]])
	for u in next.units.filter(func(v):return v.team==0):u.source_member_id=t.guild.all_members()[0].member_id
	SynergyCatalog.apply(next,t.guild)
	verify(not SynergyCatalog.magic_shop(run).get("open",false),"the next battle closes the shop")
	next.free()

## 마법 토큰 상점 window: four sections of cards with a 구매 button each; a card opens its detail;
## 상점 강화 restocks at the new level; 부활 asks which fallen unit.
func magic_shop_window(tree: SceneTree) -> void:
	var t:=TowerController.new();t.new_run(5,9);var run: RunState=t.guild.state;var rng:=RandomNumberGenerator.new();rng.seed=11
	run.synergy_state["magic_tokens"]=200;run.synergy_state["magic_shop"]={"open":true,"offers":MagicShopRules.stock(run,rng,t.guild)}
	var shop:=MagicShop.open(tree.root,t);await tree.process_frame;await tree.process_frame
	var counts: Array=[]
	for key in ["stat","unit","random","special"]:
		shop.tabs.get_node(key).pressed.emit();await tree.process_frame
		counts.append(shop.shelf.get_child_count())
	verify(counts==[2,2,2,2],"마법 토큰 상점 tabs: 학술 훈련 2 · 유닛 영입 2 · 무작위 상품 2 · 아티팩트 + 상점 강화 (%s)"%[counts])
	shop.tabs.get_node("unit").pressed.emit();await tree.process_frame
	verify(shop.shelf.get_child(0).get_node("Card").card_type=="recruit","유닛 영입: recruit cards")
	var buy_style: StyleBox=shop.shelf.get_child(0).get_node("Buy").get_theme_stylebox("normal")
	verify(buy_style is ArenaFrame and buy_style.face.border_color==Color("b48cff"),"마법 토큰 구매 button is violet")
	verify(ArenaIcon.painted("magic_token"),"마법 토큰 uses the painted coin")
	shop.tabs.get_node("stat").pressed.emit();await tree.process_frame
	shop.shelf.get_child(0).get_node("Card").pressed.emit();await tree.process_frame
	verify(is_instance_valid(shop.info) and shop.info.find_child("Text",true,false)!=null,"a stat card opens its window")
	shop._upgrade();await tree.process_frame;await tree.process_frame
	verify(MagicShopRules.level(run)==2 and SynergyCatalog.magic_tokens(run)==175,"상점 강화 from the window: Lv.2, 25 tokens")
	var dead: GuildMemberState=t.guild.all_members()[1];dead.current_hp=0
	run.synergy_state["magic_shop"]={"open":true,"offers":[{"id":"r1","category":"revive","kind":"revive","amount":.5,"level":3,"bought":false}]}
	shop.render();shop._buy("r1");await tree.process_frame
	var picks: Array=shop.info.find_children("*","ArenaCard",true,false) if is_instance_valid(shop.info) else []
	verify(picks.size()==1,"부활 asks which fallen unit (%d)"%picks.size())
	if picks.size()==1:picks[0].pressed.emit();await tree.process_frame
	verify(dead.is_alive(),"…and the one tapped comes back")
	shop.queue_free();await tree.process_frame
## 마법 토큰 상점 levels: stock sizes, upgrade costs, 학회 스탯 강화 on owned and later units,
## 무작위 상품 gates, 학회 유닛 odds and 부활.
func magic_shop_levels(rng: RandomNumberGenerator) -> void:
	var t:=TowerController.new();t.new_run(5,9);var run: RunState=t.guild.state;var g: GuildManager=t.guild
	run.synergy_state["magic_tokens"]=500
	run.synergy_state["magic_shop"]={"open":true,"offers":MagicShopRules.stock(run,rng,g)}
	var unit_offer: Dictionary=SynergyCatalog.magic_shop(run).offers.filter(func(o):return o.category=="unit")[0]
	verify(MagicShopRules.is_magic_unit(int(unit_offer.kind)) and SynergyCatalog.magic_buy(g,unit_offer.id,t.content).ok and SynergyCatalog.magic_tokens(run)==500-int(unit_offer.price) and int(unit_offer.price)==10,"buying a 학회 unit (마법사) costs 10 마법 토큰")
	verify(not SynergyCatalog.magic_buy(g,unit_offer.id,t.content).ok,"…once")
	run.synergy_state["magic_tokens"]=500
	var sizes: Array=[];var costs: Array=[]
	for lv in range(1,5):
		var offers: Array=SynergyCatalog.magic_shop(run).offers
		sizes.append([offers.filter(func(o):return o.category=="stat").size(),offers.filter(func(o):return not o.category in ["stat","unit","artifact"]).size(),offers.filter(func(o):return o.category=="unit").size()])
		costs.append(MagicShopRules.upgrade_cost(run))
		if lv<4:verify(MagicShopRules.upgrade(g,rng).ok and MagicShopRules.level(run)==lv+1,"상점 강화 %d → %d"%[lv,lv+1])
	verify(sizes==[[2,2,2],[2,2,2],[3,3,3],[4,4,4]],"stock by level: stats 2/2/3/4, random 2/2/3/4, units 2/2/3/4 (%s)"%[sizes])
	verify(costs==[25,55,110,-1] and not MagicShopRules.upgrade(g,rng).ok,"상점 강화 costs 25 · 55 · 110, none past level 4")
	var pvp:=RunState.new();pvp.run_id="pvp_1"
	var pvp_costs: Array=[]
	for lv in range(1,5):pvp.synergy_state["magic_level"]=lv;pvp_costs.append(MagicShopRules.upgrade_cost(pvp))
	verify(pvp_costs==[12,30,60,-1],"대전: 상점 강화 costs 12 · 30 · 60")
	verify(SynergyCatalog.magic_tokens(run)==500-190,"the upgrades spent their tokens")
	# 학회 스탯 강화: every 학회 unit, owned now or recruited later; others untouched.
	var mage: GuildMemberState=g.create_member(2);var warrior: GuildMemberState=g.all_members().filter(func(m):return m.unit_type_id==0)[0]
	var before_mage: UnitCombatStats=g.member_stats(mage);var before_warrior: UnitCombatStats=g.member_stats(warrior)
	var offer: Dictionary={"id":"s1","category":"stat","kind":"hp","amount":MagicShopRules.stat_amount("hp",4),"level":4,"bought":false}
	var offer2: Dictionary={"id":"s2","category":"stat","kind":"magic","amount":MagicShopRules.stat_amount("magic",4),"level":4,"bought":false}
	run.synergy_state["magic_shop"]={"open":true,"offers":[offer,offer2]}
	verify(MagicShopRules.price(offer)==26 and SynergyCatalog.magic_buy(g,"s1",t.content).ok and SynergyCatalog.magic_buy(g,"s2",t.content).ok,"학회 스탯 강화 at level 4 costs 26")
	var after_mage: UnitCombatStats=g.member_stats(mage)
	verify(is_equal_approx(after_mage.max_hp-before_mage.max_hp,80) and after_mage.magic_damage>before_mage.magic_damage and is_equal_approx(g.member_stats(warrior).max_hp,before_warrior.max_hp),"HP +80 and 마법 피해 on the 학회 unit only")
	var later: GuildMemberState=g.create_member(31)
	verify(is_equal_approx(g.member_stats(later).max_hp-GuildMemberCombatStats.assemble(g.definition(31),later,InventoryService.new(RunState.new())).max_hp,80),"…and on a 학회 unit recruited later")
	# 무작위 상품 gates: packs from level 2, 영웅 · 전설 꾸러미 and 부활 from level 3.
	var seen: Dictionary={}
	for lv in range(1,5):
		run.synergy_state["magic_level"]=lv
		for i in range(60):
			for o in MagicShopRules.stock(run,rng,g):seen["%d:%s"%[lv,o.get("pack",o.category)]]=true
	verify(not seen.has("1:pack_rare") and seen.has("2:pack_rare") and not seen.has("2:pack_epic") and seen.has("3:pack_legendary") and not seen.has("2:revive"),"꾸러미 from level 2, 영웅 · 전설 꾸러미 and 부활 from level 3")
	# 학회 유닛 odds: level 1 only 일반 (학회 has no 고급), level 4 mostly 영웅 · 전설.
	var tiers1: Dictionary={};var high: int=0
	for i in range(200):
		tiers1[UnitRarity.tier(MagicShopRules._magic_unit(rng,1))]=true
		if UnitRarity.tier(MagicShopRules._magic_unit(rng,4))>=4:high+=1
	verify(tiers1.keys()==[1] and high>150,"학회 유닛: level 1 일반 only, level 4 mostly 영웅 · 전설 (%d/200)"%high)
	# 부활: a fallen unit comes back at 50% HP.
	mage.current_hp=0
	run.synergy_state["magic_shop"]={"open":true,"offers":[{"id":"r1","category":"revive","kind":"revive","amount":.5,"level":3,"bought":false}]}
	var wrong: bool=SynergyCatalog.magic_buy(g,"r1",t.content,warrior.member_id).ok
	var right: bool=SynergyCatalog.magic_buy(g,"r1",t.content,mage.member_id).ok
	verify(not wrong and right and mage.is_alive() and absf(mage.current_hp-g.member_max_hp(mage)*.5)<1.01,"부활: only a fallen unit, back at HP 50%% (%.0f/%.0f)"%[mage.current_hp,g.member_max_hp(mage)])
	# 마법 토큰 수입 강화: one shop-only 아티팩트 a stock, never one owned; 성과 from level 3, 결말 from 4.
	var arts: Dictionary={}
	for lv in range(1,5):
		run.synergy_state["magic_level"]=lv
		for i in range(80):
			for o in MagicShopRules.stock(run,rng,g).filter(func(o):return o.category=="artifact"):arts["%d:%s"%[lv,o.kind]]=true
	verify(arts.has("1:token_mark") and not arts.has("2:achievement") and arts.has("3:achievement") and not arts.has("3:finale") and arts.has("4:finale") and arts.keys().all(func(k):return ArtifactCatalog.DEFS[StringName(k.get_slice(":",1))].get("shop",false)),"아티팩트 slot: shop-only ones, 성과 from level 3, 결말 from level 4")
	run.synergy_state["magic_level"]=4
	var all_offers: Array=MagicShopRules.stock(run,rng,g).filter(func(o):return o.category=="artifact")
	verify(all_offers.size()==1,"one 아티팩트 a stock")
	run.synergy_state["magic_shop"]={"open":true,"offers":all_offers}
	verify(SynergyCatalog.magic_buy(g,all_offers[0].id,t.content).ok and ArtifactCatalog.has(run,StringName(all_offers[0].kind)),"buying the 아티팩트 grants it")
	for id in MagicShopRules.artifacts(4):ArtifactCatalog.grant(run,id)
	verify(MagicShopRules.stock(run,rng,g).all(func(o):return o.category!="artifact"),"no 아티팩트 slot once all are owned")
	# Effects.
	run.synergy_state["magic_tokens"]=0
	MagicShopRules.on_card(g);verify(SynergyCatalog.magic_tokens(run)==2,"조커: an active card +2")
	mage.current_hp=0;GuildMemberCombatStats.heal(g,mage,50,true);verify(SynergyCatalog.magic_tokens(run)==4,"귀환: a revive +2")
	GuildMemberCombatStats.heal(g,mage,50,true);verify(SynergyCatalog.magic_tokens(run)==4,"…not a heal of a living unit")
	MagicShopRules.on_promote(g);verify(SynergyCatalog.magic_tokens(run)==9,"진화: a promotion +5")
	run.synergy_state["magic_tokens"]=37
	verify(MagicShopRules.on_floor(run)==3 and SynergyCatalog.magic_tokens(run)==40 and MagicShopRules.on_floor(run,true)==8,"성과: +1 per 10 held on a floor, +2 per 10 in 대전")
	var gold: int=run.gold;run.synergy_state["magic_spent"]=7
	SynergyCatalog.spend_magic_tokens(g,5);SynergyCatalog.spend_magic_tokens(g,20)
	verify(run.gold-gold==2100,"결말: 700 G for every 10 tokens spent (7 → 32: three tens)")
	var b:=BattleManager.new();var foes: Array=[]
	for i in range(100):
		var u:=BattleUnit.new();u.team=1;u.original_team=1;u.alive=false;u.source_enemy_id="e%d"%i;b.units.append(u);foes.append(u)
	run.synergy_state["magic_tokens"]=0
	var got: int=MagicShopRules.on_battle(g,b,rng)
	verify(got>0 and got<30 and SynergyCatalog.magic_tokens(run)==got,"증표: about 10%% of fallen enemies give a token (%d/100)"%got)
	for u in foes:u.free()
	b.free()
## Custom battles (0.99.31): every team gets the synergies of its own placed units.
func custom_synergies(tree: SceneTree) -> void:
	var b:=duel(tree,[[0,0,Vector2(150,300)],[10,0,Vector2(150,450)],[24,1,Vector2(650,300)],[11,1,Vector2(650,450)],[2,2,Vector2(400,700)]])
	SynergyCatalog.apply(b);step(b,.05)
	verify(b.synergy_tiers.get(0,{}).get(SynergyCatalog.GLADIATOR,0)==1 and not b.synergy_tiers.get(0,{}).has(SynergyCatalog.WILD),"블루: 검투사 from its own 전사 + 두비두밤")
	verify(b.synergy_tiers.get(1,{}).get(SynergyCatalog.WILD,0)==1 and b.units.any(func(u):return u.data.type_id==CharacterCatalog.WILD_BEAST and u.team==1),"레드: 야생, and its 신수 joins red")
	verify(b.synergy_tiers.get(2,{}).is_empty(),"a lone unit turns nothing on")
	verify(is_equal_approx(b.units[0].synergy_attack,1.25) and is_equal_approx(b.units[4].synergy_attack,1.0),"each team only its own bonuses")
	b.free()
	var g:=duel(tree,[[43,0,Vector2(150,300)],[30,0,Vector2(150,450)],[0,1,Vector2(650,400)]])
	for u in g.units.filter(func(v):return v.team==0):ItemEffects._own(u).items.assign([&"sovereignSword"])
	SynergyCatalog.apply(g)
	verify(is_equal_approx(g.synergy_attack[0],1+.03*2),"장비 in a custom battle: the items the units carry (전설 +2% each)")
	g.free()

## 검의 왕, 혹한의 폭풍, 폭탄 투하 (0.99.34).
func king_storm_bombs(tree: SceneTree) -> void:
	var t:=TowerController.new();t.new_run(19,73)
	var make:=func(rows: Array) -> BattleManager:
		var b: BattleManager=duel(tree,rows)
		for u in b.units.filter(func(v):return v.team==0):u.source_member_id=t.guild.create_member(u.data.type_id).member_id
		return b
	# The unit on the spot becomes 검의 왕: more HP and attack, standing still until 30 s.
	var b: BattleManager=make.call([[0,0,Vector2(120,250)],[3,0,Vector2(120,550)],[14,0,SynergyCatalog.KING_POINT],[0,1,Vector2(650,400)]])
	var king: BattleUnit=b.units[2];var hp: float=king.max_hp
	SynergyCatalog.apply(b,t.guild)
	verify(king.has_meta("sword_king") and is_equal_approx(king.max_hp,hp+roundf(hp*.4)) and is_equal_approx(king.synergy_attack,1.4*1.25) and is_equal_approx(king.synergy_hold_until,SynergyCatalog.KING_HOLD) and not b.units[0].has_meta("sword_king"),"검의 왕 on the spot: HP ×1.6, attack ×1.5, waits 20 s")
	var at: Vector2=king.position;step(b,1.0)
	verify(king.position.distance_to(at)<1,"…it does not move while it waits")
	king.synergy_hold_until=b.clock.elapsed+.01;step(b,.1)
	verify(int(b.combat_event_counts.get(&"sword_king_awake",0))==1 and king.synergy_hold_until==0,"…then it wakes")
	b.free()
	var room: RoomState=t.guild.state.tower.map.rooms.values()[0];room.battle_attempt_count=1
	var r: BattleManager=make.call([[0,0,Vector2(120,250)],[3,0,Vector2(120,550)],[14,0,SynergyCatalog.KING_POINT],[0,1,Vector2(650,400)]]);r.room_id=room.room_id
	SynergyCatalog.apply(r,t.guild)
	verify(not r.units[2].has_meta("sword_king"),"a retried room brings no 검의 왕 (nor 재물)")
	r.free();room.battle_attempt_count=0
	# 폭탄 투하: losing 12% of the side's HP drops a bomb (step 1); it lands and blasts.
	var m: BattleManager=make.call([[13,0,Vector2(150,300)],[68,0,Vector2(150,500)],[0,1,Vector2(650,350)]])
	SynergyCatalog.apply(m,t.guild)
	var pool: float=m.units[0].max_hp+m.units[1].max_hp
	SynergyCatalog.on_damage_taken(m,m.units[0],pool*.13)
	verify(m.synergy_bombs.size()==1 and int(m.combat_event_counts.get(&"bomb_drop",0))==1,"12%% of the side's HP lost: a bomb falls")
	SynergyCatalog.tick(m,2.0)
	verify(m.synergy_bombs.is_empty() and int(m.combat_event_counts.get(&"bomb_blast",0))==1,"…and blasts")
	m.free()


## 금단의 기술 (0.99.36): steps 2 / 4 / 7, damage per missing player HP, 금단의 장비.
func forbidden_gear(tree: SceneTree) -> void:
	verify(SynergyCatalog.steps(SynergyCatalog.FORBIDDEN)==[2,4,7] and SynergyCatalog.step_text(SynergyCatalog.FORBIDDEN,1)=="금단의 기술 공격력 +30% · 잃은 플레이어 HP 1당 피해 +0.4% · 금단의 장비 1개","금단의 기술 steps and text")
	verify(ItemCatalog.SPECIAL.all(func(k):return ItemCatalog.grade_of(k)==&"special" and ItemCatalog.sell_price(k)==0 and not ItemCatalog.POOLS.values().any(func(pool):return k in pool)),"특수 items: never rewarded, not sold")
	verify(ItemCatalog.get_item(&"verdantSerum").description=="최대 HP +60% · 피해량 -30%" and ItemCatalog.cost_text(&"voidBow").begins_with("대가:"),"특수 item texts")
	var t:=TowerController.new();t.new_run(19,73);var run: RunState=t.guild.state
	var order: Array=SynergyCatalog.forbidden_order(run)
	verify(order.size()==4 and ItemCatalog.SPECIAL.all(func(k):return k in order) and order==SynergyCatalog.forbidden_order(run),"the run's 금단의 장비 order is fixed")
	var specials:=func() -> Array:return run.inventory.filter(func(i):return i.kind in ItemCatalog.SPECIAL)
	var first: Dictionary=SynergyCatalog.sync_forbidden(run,1)
	verify(first.changed and specials.call().size()==1 and specials.call()[0].kind==order[0] and first.first==[order[0]],"step 1: one 금단의 장비")
	var member: GuildMemberState=t.guild.all_members()[0];specials.call()[0].equipped_to_member_id=member.member_id
	verify(not SynergyCatalog.sync_forbidden(run,1).changed,"same step: nothing changes")
	SynergyCatalog.sync_forbidden(run,0)
	verify(specials.call().is_empty(),"synergy off: the gear is gone")
	var back: Dictionary=SynergyCatalog.sync_forbidden(run,1)
	verify(specials.call().size()==1 and specials.call()[0].equipped_to_member_id==member.member_id and back.first.is_empty(),"…and comes back to the unit that wore it")
	SynergyCatalog.sync_forbidden(run,3)
	verify(specials.call().size()==4,"step 3: four")
	SynergyCatalog.sync_forbidden(run,2)
	verify(specials.call().map(func(i):return i.kind)==order.slice(0,3),"step 2: the first two")
	# A full unit: the returning gear goes to the inventory.
	specials.call()[1].equipped_to_member_id=member.member_id;SynergyCatalog.sync_forbidden(run,1)
	for i in range(GuildMemberCombatStats.equipment_limit(member)):t.content.inventory.give(&"woodSword").equipped_to_member_id=member.member_id
	SynergyCatalog.sync_forbidden(run,2)
	verify(specials.call()[1].equipped_to_member_id.is_empty() and t.content.inventory.valid(),"…unless its slots are full (inventory)")
	# Damage per missing player HP.
	var b: BattleManager=duel(tree,[[25,0,Vector2(150,300)],[45,0,Vector2(150,500)],[0,1,Vector2(650,400)]])
	for u in b.units.filter(func(v):return v.team==0):u.source_member_id=t.guild.create_member(u.data.type_id).member_id
	run.player_hp=run.player_max_hp-40;SynergyCatalog.apply(b,t.guild)
	verify(is_equal_approx(float(b.synergy_attack[0]),1.16),"step 1 at 40 missing HP: damage +8%")
	b.free();run.player_hp=run.player_max_hp
	# The gear's own rules.
	var g: BattleManager=duel(tree,[[2,0,Vector2(150,300)],[0,0,Vector2(150,500)],[1,0,Vector2(150,650)],[0,1,Vector2(650,400)]])
	var mage: BattleUnit=g.units[0];var sword: BattleUnit=g.units[1];var archer: BattleUnit=g.units[2]
	mage.combat_stats.apply_item(ItemCatalog.get_item(&"redGrimoire"));sword.combat_stats.apply_item(ItemCatalog.get_item(&"cursedBlade"));archer.combat_stats.apply_item(ItemCatalog.get_item(&"voidBow"))
	verify(mage.ultimate.gain(mage,50)==0,"붉은 마법서: no ultimate charge")
	verify(ItemEffects.card_immune(sword) and not ItemEffects.card_immune(mage),"저주받은 검: strategy cards pass it by")
	g.damage_resolver.resolve(g.units[3],archer,archer.current_hp-archer.max_hp*.15,{"fixed":true,"status":&"frost_storm"})
	verify(not archer.alive,"공허의 활: at 20% HP or less the bearer dies")
	g.free()

## 행운 · 집중 · 인내 (0.99.37).
func luck_focus_endure(tree: SceneTree) -> void:
	verify(SynergyCatalog.of(8).has(SynergyCatalog.LUCK) and SynergyCatalog.of(44).has(SynergyCatalog.LUCK) and SynergyCatalog.of(0).has(SynergyCatalog.MIGHT) and SynergyCatalog.of(59).has(SynergyCatalog.SWIFT) and SynergyCatalog.of(10).has(SynergyCatalog.ENDURE) and CharacterCatalog.playable().all(func(t):return SynergyCatalog.of(t).filter(func(k):return SynergyCatalog.is_main(k)).size()<=3),"new synergies on their units")
	var t:=TowerController.new();t.new_run(19,73)
	var make:=func(rows: Array) -> BattleManager:
		var b: BattleManager=duel(tree,rows)
		for u in b.units.filter(func(v):return v.team==0):u.source_member_id=t.guild.create_member(u.data.type_id).member_id
		SynergyCatalog.apply(b,t.guild);return b
	# 행운 2단계 (3 units): +100 G a kill; a win with 7,000 G pays 2 tokens.
	var l: BattleManager=make.call([[8,0,Vector2(150,250)],[44,0,Vector2(150,400)],[42,0,Vector2(150,550)],[1,1,Vector2(650,400)]])
	verify(SynergyCatalog.kill_gold(l)==100,"행운 (3): +100 G a kill")
	verify(l.units.filter(func(v):return v.team==0).all(func(v):return is_equal_approx(v.combat_stats.luck,UnitStatTable.BASE_LUCK*1.18)) and is_equal_approx(SynergyCatalog.battle_luck(l),UnitStatTable.BASE_LUCK*1.18*3),"행운 (3): its units' luck +12%, summed for the reward")
	var stats:=UnitCombatStats.new();stats.luck=100;stats.evasion=12
	verify(is_equal_approx(UnitStatTable.evasion(stats),20) and is_equal_approx(UnitStatTable.ignore_chance(stats),20.0/120) and UnitStatTable.ignore_chance(UnitCombatStats.new())<.01,"회피 = own + 8% of luck; ignore chance 회피/(회피+100)")
	var odds: Dictionary=ItemRewards.lucky({&"common":60.0,&"rare":30.0,&"epic":10.0},100)
	verify(is_equal_approx(odds[&"common"],50) and is_equal_approx(odds[&"rare"],37.5) and is_equal_approx(odds[&"epic"],12.5),"행운 100: 10%p from 일반 to the grades above")
	odds=ItemRewards.lucky({&"common":5.0,&"rare":45.0,&"epic":50.0},100)
	verify(is_equal_approx(odds[&"common"],0) and is_equal_approx(odds[&"rare"],45+5*45.0/95-5) and is_equal_approx(odds[&"common"]+odds[&"rare"]+odds[&"epic"],100),"행운: 일반 used up, the rest moves from 희귀")
	t.guild.state.gold=7000;var tokens: int=t.guild.state.tokens
	var paid: Dictionary=SynergyCatalog.settle_luck(t.guild,l,true)
	var foe=l.units.filter(func(v):return v.team==1)[0];var hitter=l.units.filter(func(v):return v.team==0)[0]
	ItemEffects._own(foe).evasion=1e9;var hp: float=foe.current_hp
	var dodged: DamageOutcome=l.damage_resolver.resolve(hitter,foe,50,{"dmg":&"basic"})
	var burned: DamageOutcome=l.damage_resolver.resolve(hitter,foe,5,{"status":&"burn"})
	verify(dodged.ignored and dodged.avoided and dodged.hp_damage==0 and not burned.ignored and foe.current_hp<hp,"무시: 회피 ignores an attack, never damage over time")
	verify(paid.get("tokens",0)==2 and t.guild.state.tokens==tokens+2 and SynergyCatalog.settle_luck(t.guild,l,false).is_empty(),"행운: a win pays a token per 2,500 G held")
	l.free()
	# 집중 1단계: ultimate charge +10% / its own +15%.
	var f: BattleManager=make.call([[17,0,Vector2(150,250)],[36,0,Vector2(150,400)],[5,0,Vector2(150,550)],[1,1,Vector2(650,400)]])
	verify(is_equal_approx(SynergyCatalog.ult_charge(f.units[0]),.22) and is_equal_approx(SynergyCatalog.ult_charge(f.units[2]),.15),"집중 (2): charge +15% own / +10% ally")
	f.free()
	# 인내 1단계: defense +15 own / +10 ally.
	var e: BattleManager=make.call([[10,0,Vector2(150,250)],[29,0,Vector2(150,400)],[5,0,Vector2(150,550)],[1,1,Vector2(650,400)]])
	verify(is_equal_approx(e.units[0].additional_defense,35) and is_equal_approx(e.units[2].additional_defense,25) and is_equal_approx(e.units[3].additional_defense,0),"인내 (2): defense +15 own / +10 ally, enemies none")
	e.free()
	# 신속 1단계: attack speed +20% own / +15% ally.
	var q: BattleManager=make.call([[59,0,Vector2(150,250)],[43,0,Vector2(150,400)],[5,0,Vector2(150,550)],[1,1,Vector2(650,400)]])
	verify(is_equal_approx(SynergyCatalog.attack_speed(q.units[0]),1.28) and is_equal_approx(SynergyCatalog.attack_speed(q.units[2]),1.2) and is_equal_approx(SynergyCatalog.attack_speed(q.units[3]),1.0),"신속 (2): attack speed +20% own / +15% ally")
	verify(EquipmentCombatEffects.attack_speed(q.units[2])>EquipmentCombatEffects.attack_speed(q.units[3])*1.1,"신속: in the unit's attack speed")
	q.free()
	# 붉은 힘 1단계: bleed hits +15% own / +10% ally.
	var r: BattleManager=make.call([[54,0,Vector2(150,250)],[19,0,Vector2(150,400)],[5,0,Vector2(150,550)],[1,1,Vector2(650,400)]])
	verify(is_equal_approx(SynergyCatalog.flat_points(r.units[0],{"tags":[&"bleed"]}).x,22) and is_equal_approx(SynergyCatalog.flat_points(r.units[2],{"tags":[&"bleed"]}).x,15) and is_equal_approx(SynergyCatalog.flat_points(r.units[2],{"tags":[&"dark"]}).x,0),"붉은 힘 (2): bleed +15% own / +10% ally")
	verify(SynergyCatalog.of(12).has(SynergyCatalog.MIGHT) and not SynergyCatalog.of(12).has(SynergyCatalog.RED) and not SynergyCatalog.of(12).has(SynergyCatalog.FOCUS) and SynergyCatalog.of(19).has(SynergyCatalog.RED) and SynergyCatalog.of(43).has(SynergyCatalog.SWIFT) and not SynergyCatalog.of(43).has(SynergyCatalog.ENDURE) and SynergyCatalog.of(29).has(SynergyCatalog.ENDURE),"synergy members moved")
	verify(UnitStatTable.spec(19,&"basic").tags.has(&"bleed") and not UnitStatTable.spec(19,&"basic").tags.has(&"dark") and CharacterCatalog.element(19)==&"bleed","광신도: 출혈")
	r.free()

## 0.99.40: a fourth chapter (20 floors), chapter 1 bosses softer, later chapters stronger.
func chapter_four() -> void:
	var c:=TowerController.new();c.new_run(31,9);var map: TowerMapState=c.guild.state.tower.map
	verify(map.floors.size()==20 and map.rooms.size()==177 and map.floors[19].chapter_index==4 and SaveValidator.new()!=null,"four chapters: 20 floors, 177 rooms")
	var boss:=func(floor: int, rank: StringName) -> EnemySpawnEntry:
		var e:=EnemySpawnEntry.new();e.unit_type_id=0;e.set_rank(rank);e.level=10;e.enemy_id="%d:0/enemy_000"%floor;return e
	var data: UnitData=CharacterCatalog.all()[0]
	var ch1: UnitCombatStats=TowerEnemyStatsAssembler.assemble(data,boss.call(4,&"boss"));var ch2: UnitCombatStats=TowerEnemyStatsAssembler.assemble(data,boss.call(9,&"boss"))
	var low:=EnemySpawnEntry.new();low.unit_type_id=0;low.level=0;low.enemy_id="4:0/enemy_000"
	verify(is_equal_approx(TowerEnemyStatsAssembler.assemble(data,boss.call(4,&"normal")).max_hp-TowerEnemyStatsAssembler.assemble(data,low).max_hp,floorf((20+16)*10*.8*TowerEnemyStatsAssembler.early_ease(low)+.5)) or absf(TowerEnemyStatsAssembler.assemble(data,boss.call(4,&"normal")).max_hp-TowerEnemyStatsAssembler.assemble(data,low).max_hp-(20+16)*10*.8*TowerEnemyStatsAssembler.early_ease(low))<=1,"enemies: max HP +36 per level (guild units +20), x0.8")
	var plain: UnitCombatStats=TowerEnemyStatsAssembler.assemble(data,boss.call(4,&"normal"));var later: UnitCombatStats=TowerEnemyStatsAssembler.assemble(data,boss.call(19,&"normal"))
	# 0.116.196: floors before 13 are eased (early_ease); the chapter factors are measured without it.
	var ease:=func(floor: int) -> float:return TowerEnemyStatsAssembler.early_ease(boss.call(floor,&"normal"))
	var base_attack: float=plain.attack/ease.call(4)
	verify(ch1.max_hp<ch2.max_hp and ch1.attack<ch2.attack and is_equal_approx(later.attack,base_attack*1.65) and is_equal_approx(TowerEnemyStatsAssembler.assemble(data,boss.call(5,&"normal")).attack,base_attack*1.2*ease.call(5)) and is_equal_approx(TowerEnemyStatsAssembler.assemble(data,boss.call(10,&"normal")).attack,base_attack*1.45*ease.call(10)) and absf(later.max_hp-plain.max_hp/ease.call(4)*2.2)<=2 and is_equal_approx(ease.call(0),.88) and is_equal_approx(ease.call(12),1.0) and is_equal_approx(ease.call(19),1.0) and TowerEnemyStatsAssembler.chapter_of(boss.call(19,&"boss"))==4,"chapter 1 bosses softer; damage floor 6 +20%, floor 11 +45%, chapter 4 +65%; chapter 4 HP +120%")
	var lowstats: UnitCombatStats=TowerEnemyStatsAssembler.assemble(data,low)
	verify(absf(plain.physical_damage-lowstats.physical_damage-(3+3)*10*.8)<=1 and TowerEnemyStatsAssembler.assemble(data,boss.call(1,&"normal")).defense_pen==0.0 and is_equal_approx(plain.defense_pen,.05) and is_equal_approx(TowerEnemyStatsAssembler.assemble(data,boss.call(10,&"normal")).defense_pen,.2) and is_equal_approx(later.defense_pen,.425),"enemies: damage +3 per level extra; 방어력 관통 +2.5% a floor from floor 4 (floor 5 5%, 11 20%, 20 42.5%)")
	var piercer: BattleUnit=BattleUnit.new();piercer.combat_stats=later
	verify(is_equal_approx(ItemEffects.defense_pen(piercer,false),.425),"enemy 방어력 관통 reaches the damage resolver");piercer.free()
	verify(TowerMapGenerator.average_level(19)>TowerMapGenerator.average_level(14)+8 and ItemRewards.odds(19)[&"legendary"]==20.0,"floors 16-20: higher levels, better items")

## 0.99.41: strategy card rarity, 특성 cards, 추방 refund.
func card_rarity(tree: SceneTree) -> void:
	verify(StrategyCardCatalog.DEFINITIONS.keys().all(func(k):return StrategyCardCatalog.RARITY.has(k)) and StrategyCardCatalog.TRAITS.keys().all(func(k):return StrategyCardCatalog.rarity_of(k)==&"trait" and StrategyCardCatalog.get_card(k).passive()),"every card has a rarity; 특성 cards are passives")
	var rng:=RandomNumberGenerator.new();rng.seed=4;var tally: Dictionary={}
	for i in range(4000):var r: StringName=StrategyCardCatalog.rarity_of(StrategyCardCatalog.roll(rng));tally[r]=int(tally.get(r,0))+1
	verify(int(tally.get(&"common",0))>int(tally.get(&"rare",0)) and int(tally.get(&"rare",0))>int(tally.get(&"epic",0)) and int(tally.get(&"epic",0))>int(tally.get(&"legendary",0)) and int(tally.get(&"legendary",0))>int(tally.get(&"trait",0)) and int(tally.get(&"trait",0))>0,"card rolls follow the rarity odds")
	var many: Array=StrategyCardCatalog.roll_many(rng,5)
	verify(many.size()==5 and many.duplicate().filter(func(k):return many.count(k)==1).size()==5,"roll_many gives different cards")
	# 에이스 오브 소드 in the loadout: 검투사 +1 and melee +20% for the player's side.
	var t:=TowerController.new();t.new_run(19,73);var run: RunState=t.guild.state
	run.card_loadout.assign([run.give_strategy_card(&"ace_swords").card_id])
	verify(SynergyCatalog.trait_counts(run)=={SynergyCatalog.GLADIATOR:1},"특성: its synergy counts one more")
	var b: BattleManager=duel(tree,[[0,0,Vector2(150,300)],[1,0,Vector2(150,500)],[1,1,Vector2(650,400)]])
	for u in b.units.filter(func(v):return v.team==0):u.source_member_id=t.guild.create_member(u.data.type_id).member_id
	SynergyCatalog.apply(b,t.guild)
	verify(int(b.synergy_tiers[0].get(SynergyCatalog.GLADIATOR,0))==1,"…one 검투사 unit and the card light 검투사 (2)")
	b.set_meta("passives",[&"ace_swords"])
	verify(is_equal_approx(SynergyCatalog.trait_points(b.units[1],[&"melee"]),0),"…a main synergy's card adds no stat")
	b.set_meta("passives",[&"page_swords"])
	verify(is_equal_approx(SynergyCatalog.trait_points(b.units[1],[&"melee"]),20) and is_equal_approx(SynergyCatalog.trait_points(b.units[1],[&"projectile"]),0) and is_equal_approx(SynergyCatalog.trait_points(b.units[2],[&"melee"]),0),"…a sub synergy's card (페이지 오브 소드): melee +20 for allies only")
	# 0.116.268: every main synergy has its 특성 card (one more, no stat); 특성 cards are the rarest,
	# and one the run holds never comes again.
	var tr_mains: Array=SynergyCatalog.DEFS.keys().filter(func(k):return SynergyCatalog.DEFS[k].get("kind",&"")==&"main")
	var tr_keys: Array=StrategyCardCatalog.TRAITS.values().map(func(v):return v[0])
	verify(tr_mains.all(func(k):return k in tr_keys) and StrategyCardCatalog.TRAITS.keys().all(func(c):return (StrategyCardCatalog.TRAITS[c][1]==&"" and StrategyCardCatalog.get_card(c).amount==0)==(StrategyCardCatalog.TRAITS[c][0] in tr_mains)),"특성: a card for every main synergy, and main ones carry no stat")
	verify(StrategyCardCatalog.TRAITS.keys().all(func(c):return StrategyCardCatalog.get_card(c).description.contains(SynergyCatalog.DEFS[StrategyCardCatalog.TRAITS[c][0]].name+" 시너지가 1 오른다")),"…each names its synergy as it is now")
	# "<이름> 시너지" is marked with the synergy's colour and emblem.
	var syn_ok: bool=StrategyCardCatalog.TRAITS.keys().all(func(c):
		var key: StringName=StrategyCardCatalog.TRAITS[c][0]
		var hit: Array=Keywords.spans(StrategyCardCatalog.get_card(c).description).filter(func(p):return p.term>=0 and Keywords.entry(p.term)[1]=="synergy/"+String(key))
		return hit.size()==1 and hit[0].text==SynergyCatalog.DEFS[key].name and Keywords.color(hit[0].term)==SynergyCatalog.DEFS[key].color and Keywords.icon(hit[0].term)!=null)
	verify(syn_ok,"특성 카드: the synergy name is marked in its colour with its icon")
	# A unit's own status shows that unit's icon; shared ones keep their own art.
	verify(StatusCatalog.entry(&"split")[2]=="unit/35" and StatusCatalog.entry(&"curse")[2]=="unit/11" and StatusCatalog.entry(&"rot")[2]=="unit/101" and ArenaIcon.texture("unit/35")==UnitIcon.texture(35) and StatusCatalog.entry(&"stun")[2]=="status/stun","unit statuses: the unit's icon")
	verify(StatusCatalog.ENTRIES.values().all(func(e):return ArenaIcon.texture(str(e[2]))!=null),"every status icon loads")
	verify(ArenaIcon.texture("flag")==ArenaIcon.texture("give_up") and not ResourceLoader.exists("res://assets/ui/symbols/flag.svg"),"깃발: the white flag art, the old flag removed")
	var art_button: ArenaCard=ArtifactWindow.button(func():return null)
	verify(art_button.kind=="artifact" and ArenaIcon.painted("artifact"),"아티팩트 button: the user's art");art_button.free()
	verify(["astrologer","room_innerMirror","room_redContract","room_cathedral","room_furnace"].all(func(k):return ArenaIcon.painted(k)),"event room icons: the user's art")
	verify(CodexScreen.EVENTS.all(func(r):return ArenaIcon.texture(String(r[1])).resource_path.get_file().begins_with("room_") if String(r[0]) in ["shop","rest","hotSpring","supply","blacksmith","mangoSapling","gambler","abandonedShop","mushroom","witchHut","altar","astrologer","recruit"] else true),"도감: each room shows its room art")
	verify(Keywords.spans("환상적인 빛").all(func(p):return p.term<Keywords.TERMS.size()),"a synergy name without \" 시너지\" is not marked")
	verify(StrategyCardCatalog.ODDS[&"trait"]<StrategyCardCatalog.ODDS[&"legendary"]*.5,"…the rarest grade")
	var tr_ban: Array=StrategyCardCatalog.banned(run)
	verify(&"ace_swords" in tr_ban and not &"the_sun" in tr_ban,"…one the run holds is left out of shops and rewards")
	var tr_rng:=RandomNumberGenerator.new();tr_rng.seed=9;var tr_seen: bool=false
	for i in range(3000):
		if StrategyCardCatalog.roll(tr_rng,tr_ban)==&"ace_swords":tr_seen=true
	verify(not tr_seen and DEFINITIONS_ICONS(),"…it never rolls; every card has its icon")
	b.free()
	verify(TowerContentService.DISMISS_COST==200 and TowerContentService.dismiss_refund(0)==1 and [1,2,3,5,9].all(func(n):return n in TowerContentService.DISMISS_REFUND),"추방 200 G, tokens back 1 / 2 / 3 / 5 / 9")

## 0.99.43: 약점 and 크람푸스.
func krampus(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.KRAMPUS;var data: UnitData=CharacterCatalog.all()[k]
	verify(data.display_name=="크람푸스" and UnitRarity.tier(k)==4 and k in CharacterCatalog.playable() and not UnitLore.story(k).is_empty() and not UnitLore.ultimate(k).is_empty() and UnitLore.TRAITS.has("기회주의"),"크람푸스: 영웅, recruitable, with its lore")
	verify(CharacterCatalog.weakness(k)==[&"fire",.5] and CharacterCatalog.weakness(0).is_empty(),"약점: 크람푸스 화염")
	# Fire hurts it 50% more than the same hit without fire.
	var b: BattleManager=duel(tree,[[k,0,Vector2(200,400)],[32,1,Vector2(600,400)],[0,1,Vector2(600,600)]])
	var kr: BattleUnit=b.units[0]
	verify(is_equal_approx(CharacterCatalog.weakness_factor(kr,[&"fire"]),1.5) and is_equal_approx(CharacterCatalog.weakness_factor(kr,[&"ice"]),1.0),"…fire ×1.5, other hits unchanged")
	# 나쁜아이: an enemy at 20% HP is dragged in and stunned, once.
	var foe: BattleUnit=b.units[2];foe.current_hp=foe.max_hp*.15;var far: float=foe.position.distance_to(kr.position)
	step(b,.3)
	verify(foe.position.distance_to(kr.position)>far*.8 and kr.character_specific_state.get("krampusPulls",[]).size()==1,"나쁜아이: the chain flies out first (any distance)")
	step(b,3.0)
	verify(foe.position.distance_to(kr.position)<far*.5 and foe.stun_remaining>1 and foe.battle_id in kr.character_specific_state.get("chained",[]),"…then drags it slowly to 크람푸스 and stuns it")
	b.free()
	# 붉은 포대: the farthest enemies go into the sack; a hit on 크람푸스 lets them out.
	var s: BattleManager=duel(tree,[[k,0,Vector2(150,400)],[0,1,Vector2(400,400)],[1,1,Vector2(700,200)],[2,1,Vector2(700,650)]])
	var ks: BattleUnit=s.units[0];StatusController.stun(s.units[1],30)
	ks.ability.release_ultimate(ks,{},0);step(s,3.5)
	var bagged: Array=s.units.filter(func(v):return v.state_value("krampusSack")>0)
	verify(bagged.size()==2 and not s.units[1] in bagged,"붉은 포대: the two farthest enemies in the sack")
	var hp: float=bagged[0].current_hp;step(s,1.1)
	verify(bagged[0].current_hp<hp and bagged[0].stun_remaining>0,"…they cannot act and lose HP every second")
	s.damage_resolver.resolve(s.units[1],ks,5,{"fixed":true,"status":&"test"})
	verify(bagged.all(func(v):return v.state_value("krampusSack")<=0 and v.stun_remaining<=0),"…크람푸스 hit: they get out")
	s.free()

## 0.99.46: 스키 마스터.
func ski_master(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.SKI_MASTER
	verify(CharacterCatalog.all()[k].display_name=="스키 마스터" and UnitRarity.tier(k)==2 and k in CharacterCatalog.playable() and not UnitLore.attack(k).is_empty(),"스키 마스터: 고급, recruitable")
	var b: BattleManager=duel(tree,[[k,0,Vector2(200,400)],[0,1,Vector2(450,400)],[1,1,Vector2(600,620)]])
	var s: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1];var hp: float=foe.current_hp
	step(b,.2)
	verify(s.character_specific_state.has("ski") and s.state_value("skiCd")==0,"it plans a run")
	var hit: bool=false
	for i in range(60):
		step(b,.1)
		if foe.current_hp<hp:hit=true;break
	verify(hit and (foe.state_value("frostStacks")>0 or foe.state_value("frozenTime")>0),"…runs across and hits (damage, frost)")
	for i in range(40):
		step(b,.1)
		if not s.character_specific_state.has("ski"):break
	verify(not s.character_specific_state.has("ski") and s.state_value("skiCd")>0,"…then waits its long attack interval")
	s.ability.release_ultimate(s,{},0)
	verify(s.state_value("skiCd")==0 and s.state_value("skiClub")>0,"스키 클럽!: the next run now, with the club")
	b.free()

## 0.99.48: finished rooms stay shut (the blacksmith reopens), early floors gentler, 스키 마스터 synergies.
func round_0998b() -> void:
	verify(SynergyCatalog.of(CharacterCatalog.SKI_MASTER)==[SynergyCatalog.CITY,SynergyCatalog.FROST],"스키 마스터: 도시 · 서리")
	var t:=TowerController.new();t.new_run(31,9);var map: TowerMapState=t.guild.state.tower.map
	var early_ok: bool=true
	for room in map.rooms.values():
		if room.floor_index<TowerMapGenerator.EARLY_DEPTH and room.room_type==RoomType.BATTLE:
			for e in room.encounter.enemies:
				if UnitRarity.tier(e.unit_type_id)>=4:early_ok=false
	verify(early_ok,"chapter 1 battles: no 영웅 or 전설 enemies")
	var battle: RoomState=map.rooms.values().filter(func(r):return r.floor_index==0 and r.room_type==RoomType.BATTLE)[0]
	battle.cleared=true
	verify(TowerNavigationPolicy.check(t.guild.state,battle.room_id)==TowerNavigationPolicy.Code.COMPLETED,"a finished battle room stays shut")
	var shop: RoomState=map.rooms.values().filter(func(r):return r.floor_index==0 and r.room_type==RoomType.SHOP)[0]
	shop.cleared=true
	verify(TowerNavigationPolicy.check(t.guild.state,shop.room_id)==TowerNavigationPolicy.Code.OK,"…a shop reopens")
	var forge:=RoomState.new("x");forge.room_type=RoomType.EVENT;forge.event_type=TowerController.BLACKSMITH
	verify(TowerNavigationPolicy.reenterable(forge),"…and so does the blacksmith")
	var g:=TowerMapGenerator.new()
	verify(g.tier_odds(2)[3]==0.0 and g.tier_odds(2)[4]==0.0 and g.tier_odds(10)[3]>0,"tier odds: none above 희귀 before floor 6")
	# 0.99.53: no star → Lv.25 at most; ★1 lifts the cap.
	var lv: GuildMemberState=t.guild.all_members()[0];t.guild.state.gold=1000000;lv.level=24
	verify(t.content_action(&"level_up",{"member_id":lv.member_id}).ok and lv.level==25 and GrowthRules.at_cap(lv),"Lv.25 reached")
	var spent: int=t.guild.state.gold
	verify(not t.content.buy_exp(lv.member_id,5).ok and t.guild.state.gold==spent and lv.level==25,"no star: capped at Lv.25")
	lv.add_exp(5000);verify(lv.level==25,"no star: other exp stops at the cap too")
	lv.stars=1;lv.add_exp(5000);verify(lv.level>25,"★1: the cap is lifted")

## 0.99.49: 거인 척결자 and 치유불가.
func giant_slayer(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.GIANT_SLAYER
	verify(CharacterCatalog.all()[k].display_name=="거인 척결자" and UnitRarity.tier(k)==4 and SynergyCatalog.of(k)==[SynergyCatalog.RUIN,SynergyCatalog.PRECISION,SynergyCatalog.MIST],"거인 척결자: 영웅, 파멸자 · 정밀 · 녹빛 안개")
	var b: BattleManager=duel(tree,[[k,0,Vector2(200,400)],[5,1,Vector2(300,400)],[5,1,Vector2(360,400)]])
	var g: BattleUnit=b.units[0];var a: BattleUnit=b.units[1];var c: BattleUnit=b.units[2]
	var ha: float=a.current_hp;var hc: float=c.current_hp
	for i in range(10):
		step(b,.5)
		if a.current_hp<ha and c.current_hp<hc:break
	verify(a.current_hp<ha and c.current_hp<hc,"독창술: the thrust runs through both enemies in line")
	# 치유불가: no healing at all while it lasts.
	a.set_state("noHealUntil",b.clock.elapsed+5);a.current_hp=a.max_hp*.5
	verify(CharacterAbility.restore_hp(a,50)==0 and StrategyEffects.heal(a,50)==0,"치유불가: no healing of any kind")
	a.set_state("noHealUntil",0.0)
	verify(CharacterAbility.restore_hp(a,50)>0,"…and healing works again after it")
	b.free()
	var u: BattleManager=duel(tree,[[k,0,Vector2(200,400)],[0,1,Vector2(450,400)]])
	var s: BattleUnit=u.units[0];var t: BattleUnit=u.units[1];var x: float=t.position.x
	s.ability.release_ultimate(s,{},0);step(u,.5)
	verify(t.position.x>x+60 and t.stun_remaining>1 and t.state_value("noHealUntil")>u.clock.elapsed+6,"적혈독: knocked far back, stunned, then 치유불가")
	u.free()

## 0.99.54: 출혈 stacks, new tags and 홀리우드.
func hollywood(tree: SceneTree) -> void:
	verify(&"bleed" in UnitStatTable.ELEMENTS and &"vortex" in UnitStatTable.DAMAGE_TAGS and &"targeting" in UnitStatTable.DAMAGE_TAGS,"tags: 출혈 (element), 소용돌이, 타겟팅")
	verify(UnitStatTable.spec(3,&"basic").tags.has(&"bleed"),"암살자 basic: 출혈")
	verify(UnitStatTable.spec(30,&"ult").tags.has(&"targeting") and UnitStatTable.spec(44,&"ult").tags.has(&"targeting"),"자석 · 바운티 헌터 궁극기: 타겟팅")
	for pair in [[43,&"basic"],[43,&"ult"],[14,&"basic_3"],[33,&"basic"],[22,&"ult"],[31,&"ult"],[40,&"ult"],[2,&"ult"]]:verify(UnitStatTable.spec(pair[0],pair[1]).tags.has(&"vortex"),"소용돌이: %d %s"%[pair[0],pair[1]])
	verify(StatusCatalog.ENTRIES[&"bleed"][0]=="상처" and not UnitStatTable.spec(14,&"basic").tags.has(&"vortex"),"출혈의 칼날 효과: 상처")
	# 출혈: a bleed hit adds 2; the next damage costs one stack for 3 per stack.
	var b: BattleManager=duel(tree,[[3,0,Vector2(200,400)],[18,1,Vector2(600,400)]])
	var a: BattleUnit=b.units[0];var v: BattleUnit=b.units[1]
	b.damage_resolver.resolve(a,v,10,{"dmg":&"basic","critical":false})
	verify(int(v.state_value("bleedStacks"))==2,"출혈 hit: 2 stacks (%d)"%int(v.state_value("bleedStacks")))
	var hp: float=v.current_hp
	b.damage_resolver.resolve(a,v,5,{"dmg":&"system","status":&"probe","critical":false,"fixed":true})
	verify(int(v.state_value("bleedStacks"))==1 and hp-v.current_hp>5.5,"damage with 2 stacks: extra damage, one stack left (%.1f)"%(hp-v.current_hp))
	b.queue_free()
	# 홀리우드 with an ally: latches onto the strongest enemy at once.
	var k: int=CharacterCatalog.HOLLYWOOD
	verify(CharacterCatalog.all()[k].display_name=="홀리우드" and UnitRarity.tier(k)==3 and SynergyCatalog.of(k)[0]==SynergyCatalog.FORBIDDEN and SynergyCatalog.of(k).size()==3 and SynergyCatalog.of(k).has(SynergyCatalog.RED) and SynergyCatalog.of(k).has(SynergyCatalog.CHRISTMAS),"홀리우드: 희귀, 금단의 기술 · 붉은 힘 · 크리스마스")
	b=duel(tree,[[k,0,Vector2(150,400)],[4,0,Vector2(150,600)],[18,1,Vector2(700,300)],[1,1,Vector2(700,600)]])
	var h: BattleUnit=b.units[0];var ally: BattleUnit=b.units[1];var tank: BattleUnit=b.units[2];var archer: BattleUnit=b.units[3]
	verify(is_equal_approx(CharacterCatalog.weakness_factor(h,[&"light"]),1.5),"약점: 빛 +50%")
	step(b,.1)
	var host: BattleUnit=load("res://scripts/abilities/hollywood_ability.gd")._host(h)
	verify(h.state_value("parasiteOn")>0 and host!=null and host.state_value("parasitized")>0 and h.unavailable(),"기생: attached and untargetable")
	verify(not AttackVisuals.body_visible(h),"기생: 홀리우드 itself is hidden")
	verify(host==(tank if tank.max_hp*UnitStatTable.damage_stat(tank,&"physical")>=archer.max_hp*UnitStatTable.damage_stat(archer,&"physical") else archer),"…to the strongest enemy")
	host.current_hp=host.max_hp*.5;var before: float=host.current_hp
	CharacterAbility.restore_hp(host,100)
	verify(absf(host.current_hp-before-100*host.healing_received*.15)<.6,"host heals 85% less")
	step(b,6.0)
	verify(int(host.state_value("bleedStacks"))>0 or host.current_hp<host.max_hp*.5,"vines hit while attached")
	# No ally left: it lets go and is stunned.
	ally.current_hp=0;ally.alive=false
	step(b,.1)
	verify(h.state_value("parasiteOn")<=0 and not h.unavailable() and h.stun_remaining>3,"alone: released and stunned 4 s")
	verify(AttackVisuals.body_visible(h) and not h.unavailable(),"released: shown and targetable at once")
	verify(host.state_value("parasitized")<=0,"host is free")
	# 뒤얽힌 선물.
	var e: BattleUnit=archer if archer.alive else tank
	var stacks: int=int(e.state_value("bleedStacks"))
	h.ability._gift(h,e)
	verify(int(e.state_value("bleedStacks"))>=stacks+3 and ElementEffects.heal_blocked(e),"뒤얽힌 선물: +3 bleed and 치유불가")
	b.queue_free()

## 0.99.59: 붉은 사냥꾼.
func red_hunter(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.RED_HUNTER
	verify(CharacterCatalog.all()[k].display_name=="붉은 사냥꾼" and UnitRarity.tier(k)==3 and SynergyCatalog.of(k)==[SynergyCatalog.MARKSMAN,SynergyCatalog.RED] and CharacterCatalog.element(k)==&"bleed","붉은 사냥꾼: 희귀, 사냥꾼 · 붉은 힘, 출혈")
	verify(UnitStatTable.spec(k,&"basic").tags.has(&"projectile") and UnitStatTable.spec(k,&"basic").tags.has(&"bleed") and UnitStatTable.spec(k,&"ult").tags.has(&"bleed"),"붉은 매그넘 · 사냥: 물리 · 투사체 · 출혈")
	var b: BattleManager=duel(tree,[[k,0,Vector2(200,400)],[18,1,Vector2(560,400)]])
	var h: BattleUnit=b.units[0];var v: BattleUnit=b.units[1];var ab=h.ability
	verify(int(h.state_value("rounds"))==6,"six rounds loaded")
	for i in range(6):ab.release_basic(h)
	verify(int(h.state_value("rounds"))==0 and is_equal_approx(h.state_value("reloadRemaining"),3.0) and not ab.can_attack(h,v) and is_equal_approx(ab.movement_rate(h),.5),"after six: 3 s reload, slowed")
	ab.tick(h,1.0);var slow: float=h.state_value("reloadRemaining")
	h.combat_stats.attack_speed*=2;ab.tick(h,1.0)
	verify(is_equal_approx(slow,2.0) and h.state_value("reloadRemaining")<slow-1.5,"reload speeds up with attack speed")
	ab.tick(h,5.0);verify(int(h.state_value("rounds"))==6 and ab.can_attack(h,v),"reloaded")
	# A critical basic hit adds 2 more bleed stacks.
	var before: int=int(v.state_value("bleedStacks"))
	ab.dealt_damage(h,v,10,{"dmg":&"basic","critical_hit":true})
	verify(int(v.state_value("bleedStacks"))==before+2,"critical: +2 bleed")
	ab.dealt_damage(h,v,10,{"dmg":&"basic"})
	verify(int(v.state_value("bleedStacks"))==before+2,"no critical: no extra")
	# 사냥: 2 rounds plus one per 10% critical chance.
	var base: int=ab.hunt_rounds(h)
	h.combat_stats.crit+=.2
	verify(ab.hunt_rounds(h)==base+2 and base>=2,"사냥: +1 round per 10% crit (%d → %d)"%[base,ab.hunt_rounds(h)])
	var cast: Dictionary={};var shots: int=b.projectiles.size();var done: bool=false
	for i in range(40):
		done=ab.release_ultimate(h,cast,.05)
		if done:break
	verify(done and b.projectiles.size()-shots==ab.hunt_rounds(h),"사냥 fires every round")
	b.free()

## 0.99.63: 승려; 타겟팅 attacks home in and cannot be dodged.
func monk(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.MONK
	verify(CharacterCatalog.all()[k].display_name=="승려" and UnitRarity.tier(k)==2 and SynergyCatalog.of(k)==[SynergyCatalog.JET,SynergyCatalog.BLAZE,SynergyCatalog.GUARD] and TacticalMind.guards(CharacterCatalog.all()[k]),"승려: 고급, 신도 · 타오르는 힘 · 수호, 엄호형")
	var tags: Array=UnitStatTable.spec(k,&"basic").tags
	verify(tags.has(&"projectile") and tags.has(&"fire") and tags.has(&"targeting") and UnitStatTable.spec(k,&"basic").kind==&"physical" and UnitStatTable.spec(k,&"ult").tags.has(&"area"),"불의 구: 물리 · 투사체 · 화염 · 타겟팅; 업화의 가호 범위")
	# 타겟팅: no dodge, even with an evade window open.
	var b: BattleManager=duel(tree,[[k,0,Vector2(200,400)],[1,0,Vector2(160,460)],[18,1,Vector2(330,400)],[1,1,Vector2(700,700)]])
	var m: BattleUnit=b.units[0];var ally: BattleUnit=b.units[1];var foe: BattleUnit=b.units[2];var far: BattleUnit=b.units[3]
	foe.facing=(m.position-foe.position).angle();foe.evade_remaining=1.0
	verify(CombatPerception.can_see_attack(foe,m,m.position),"the foe sees the monk")
	var out: DamageOutcome=b.damage_resolver.resolve(m,foe,20,{"dmg":&"basic","critical":false})
	verify(not out.avoided and out.hp_damage>0,"타겟팅 hit lands through an evade window")
	foe.evade_remaining=1.0;var plain: DamageOutcome=b.damage_resolver.resolve(m,foe,20,{"dmg":&"ult","critical":false})
	verify(plain.avoided,"its untargeted hit is still dodged")
	foe.evade_remaining=0
	# 불의 구 homes in on a moving target.
	m.target=far;m.ability.release_basic(m)
	var orb: BattleProjectile=b.projectiles.back()
	far.position=Vector2(200,750);var start: Vector2=orb.position
	for i in range(3):ProjectileRules.prepare(orb,.05);orb.position+=orb.velocity*.05
	verify(orb.metadata.get("lock","")==far.actor_id() and absf(wrapf(orb.velocity.angle()-(far.position-orb.position).angle(),-PI,PI))<.05,"불의 구 follows its target")
	# A basic hit adds one more burn stack.
	var burn: float=foe.state_value("burnStacks")
	m.ability.dealt_damage(m,foe,10,{"dmg":&"basic"})
	verify(foe.state_value("burnStacks")==burn+1,"불의 구: +1 화상")
	# 업화의 가호: enemies pushed and hurt, allies in range shielded 55 + 8% max HP for 6 s.
	foe.position=Vector2(300,400);var hp: float=foe.current_hp
	m.ability.release_ultimate(m,{},.016)
	var shield: float=55+m.max_hp*.08
	verify(foe.current_hp<hp and foe.knockback_velocity.length()>0,"업화의 가호: hurts and pushes")
	verify(is_equal_approx(m.shield_hp,shield) and is_equal_approx(ally.shield_hp,shield) and is_equal_approx(ally.shield_remaining,6.0) and far.shield_hp==0,"업화의 가호: allies in range shielded (%.1f)"%shield)
	b.free()

## 0.99.88: 금간 거울 반사 covers allies; 팽이 hits harder when faster; 광신도 heals its saint and its
## saint's basic attacks bleed; 폭탄 장비, 챌런 서리; new unit 천둥 방패.
func units_0988(tree: SceneTree) -> void:
	verify(SynergyCatalog.BOOM in SynergyCatalog.of(13) and SynergyCatalog.FROST in SynergyCatalog.of(11),"폭탄 폭발! · 챌런 서리")
	# 금간 거울: allies in range reflect for 7 s; one out of range does not.
	var b: BattleManager=duel(tree,[[21,0,Vector2(200,400)],[0,0,Vector2(260,400)],[0,0,Vector2(700,100)],[1,1,Vector2(500,400)]])
	var m: BattleUnit=b.units[0];var near: BattleUnit=b.units[1];var far: BattleUnit=b.units[2];var foe: BattleUnit=b.units[3];b.started=true
	m.ability.release_ultimate(m,{},.016)
	verify(m.state_value("mirrorReflectTime")==7 and near.state_value("mirrorReflectTime")==7 and far.state_value("mirrorReflectTime")==0,"반사: itself and allies in range, 7 s")
	# 저 너머의 모습: 25% of the damage it takes shields its nearest ally (6 s), however far.
	var hold: float=near.shield_hp;m.ability.after_damage(m,foe,40,{})
	verify(is_equal_approx(near.shield_hp-hold,10) and is_equal_approx(near.shield_remaining,6.0) and far.shield_hp==0,"저 너머의 모습: 보호막 25% on the nearest ally")
	near.shield_hp=0;var gone: Vector2=near.position;near.position=Vector2(1500,1500);far.shield_hp=0;m.ability.after_damage(m,foe,40,{})
	verify(far.shield_hp>0 or near.shield_hp>0,"…at any distance");near.position=gone;near.shield_hp=0;far.shield_hp=0
	var hp: float=near.current_hp;var shots: int=b.projectiles.size()
	var out: DamageOutcome=b.damage_resolver.resolve(foe,near,20,{"dmg":&"basic","critical":false})
	verify(near.current_hp==hp and out.reflected_damage>0 and b.projectiles.size()==shots+1 and b.projectiles.back().position.distance_to(near.position)<60,"an ally under 반사 turns the hit back from where it stands")
	b.free()
	# 팽이: faster means harder hits.
	b=duel(tree,[[43,0,Vector2(200,400)],[1,1,Vector2(600,400)]])
	var top: BattleUnit=b.units[0];var base: float=top.ability.attack_factor(top)
	top.set_state("topBoost",5)
	verify(is_equal_approx(top.ability.attack_factor(top),base*top.ability.BOOST_SPEED),"팽이: attack follows move speed")
	b.free()
	# 광신도: the ultimate heals the saint; the saint's basic hits bleed.
	b=duel(tree,[[19,0,Vector2(200,400)],[0,0,Vector2(270,400)],[1,1,Vector2(600,400)]])
	var f: BattleUnit=b.units[0];var saint: BattleUnit=b.units[1];var target: BattleUnit=b.units[2];b.started=true
	verify(f.saint_actor==saint.actor_id(),"the warrior is the saint")
	saint.current_hp=saint.max_hp*.5;f.ability.release_ultimate(f,{"target":saint.actor_id()},.016)
	verify(is_equal_approx(saint.current_hp,saint.max_hp*.65),"광신도: heals its saint 15%")
	verify(&"bleed" in CharacterCombat.saint_spec(saint,UnitStatTable.spec(0,&"basic")).tags and not &"bleed" in CharacterCombat.saint_spec(target,UnitStatTable.spec(1,&"basic")).tags,"성자's basic attacks carry 출혈")
	b.free()
	# 천둥 방패.
	var k: int=CharacterCatalog.THUNDER_SHIELD
	verify(CharacterCatalog.all()[k].display_name=="천둥 방패" and UnitRarity.label(k)=="희귀" and SynergyCatalog.of(k).has(SynergyCatalog.GLADIATOR) and SynergyCatalog.of(k).has(SynergyCatalog.SPARK),"천둥 방패: 희귀 · 용병단 · 짜릿한 힘")
	verify(UnitStatTable.spec(k,&"basic").tags==[&"lightning",&"melee"] and UnitStatTable.spec(k,&"slam").tags.has(&"area") and UnitStatTable.spec(k,&"ult").kind==&"magic","방패검 · 내려치기 · 짜릿한 힘! tags")
	b=duel(tree,[[k,0,Vector2(200,400)],[0,0,Vector2(200,480)],[1,1,Vector2(270,400)],[1,1,Vector2(140,380)],[1,1,Vector2(700,700)]])
	var t: BattleUnit=b.units[0];var ally: BattleUnit=b.units[1];var e1: BattleUnit=b.units[2];var e2: BattleUnit=b.units[3];var e3: BattleUnit=b.units[4];b.started=true
	for i in range(3):t.ability.release_basic(t)
	var h1: float=e1.current_hp;var h2: float=e2.current_hp
	t.ability.release_basic(t)
	verify(e1.current_hp<h1 and e2.current_hp<h2 and e3.current_hp==e3.max_hp and e1.state_value("shockStacks")>=2,"4th attack slams everyone around with one more shock")
	var cast: Dictionary={}
	verify(not t.ability.release_ultimate(t,cast,1.0),"짜릿한 힘! charges first")
	var hp_e: float=e1.current_hp
	verify(t.ability.release_ultimate(t,cast,2.1) and e1.current_hp<hp_e,"bursts after 3 s")
	verify(ally.state_value("quickenTime")==5 and t.state_value("quickenTime")==5 and e3.state_value("quickenTime")==0,"촉진 on allies in range")
	var speed: float=EquipmentCombatEffects.attack_speed(ally);var g: float=ally.ultimate_gauge
	ally.ultimate.advance_charge(ally,1.0)
	verify(ally.ultimate_gauge-g>=UltimateController.QUICKEN_CHARGE,"촉진: ultimate charge every second")
	ally.set_state("quickenTime",0)
	verify(is_equal_approx(speed,EquipmentCombatEffects.attack_speed(ally)*EquipmentCombatEffects.QUICKEN_SPEED),"촉진: attack speed +50%")
	b.free()

## 0.99.89: 소환수 (no player HP on death, stats from the summoner's 소환수 피해 · 소환수 HP) and 마나 가디언.
func summons_0989(tree: SceneTree) -> void:
	var g: int=CharacterCatalog.MANA_GUARDIAN;var r: int=CharacterCatalog.MANA_ROAR
	verify(UnitRarity.label(g)=="전설" and SynergyCatalog.of(g)==[SynergyCatalog.MAGIC,SynergyCatalog.ARCANE,SynergyCatalog.RESOLVE] and TacticalMind.trait_names(CharacterCatalog.all()[g])==["근접형","엄호형"],"마나 가디언: 전설 · 학회 · 강인한 결의 · 비전 · 근접 · 엄호")
	verify(r in CharacterCatalog.SUMMON_TYPES and not r in CharacterCatalog.playable() and CharacterCatalog.all()[r].ultimate_windup<0 and UnitStatTable.spec(r,&"basic").tags==[&"summon"],"마나로어: 소환수, no ultimate, 소환수 damage")
	verify(UnitStatTable.spec(g,&"basic").tags.has(&"targeting") and UnitStatTable.spec(g,&"basic").kind==&"physical","솟아나는 마나: 타겟팅 · 물리")
	var b: BattleManager=duel(tree,[[g,0,Vector2(200,400)],[1,1,Vector2(300,400)],[1,1,Vector2(260,480)],[1,1,Vector2(330,320)],[1,1,Vector2(800,800)]])
	var m: BattleUnit=b.units[0];b.started=true
	var hp: Array=b.units.slice(1).map(func(e):return e.current_hp)
	m.ability.release_basic(m)
	var hit: int=0
	for i in range(1,5):
		if b.units[i].current_hp<hp[i-1]:hit+=1
	verify(hit==2 and b.units[4].current_hp==hp[3],"솟아나는 마나 hits the 2 nearest enemies")
	# 마나로어: 1 + one per 1000 max HP; HP and damage from the guardian's 소환수 stats.
	m.combat_stats.summon_hp=2.0;m.combat_stats.summon_damage=1.5;m.combat_stats.max_hp=2100
	var count: int=b.units.size()
	m.ability.release_ultimate(m,{},.016);b._flush_spawns()
	var roars: Array=b.units.slice(count)
	verify(roars.size()==3 and roars.all(func(v):return v.data.type_id==r and v.team==0),"2100 max HP: 3 마나로어")
	verify(is_equal_approx(roars[0].max_hp,roundf(2100*m.ability.ROAR_HP_SHARE*2.0)) and is_equal_approx(roars[0].combat_stats.physical_damage,m.combat_stats.physical_damage*1.5),"소환수 HP · 소환수 피해 scale the summon")
	b.free()
	# 소환수 deaths cost no player HP; 마나 압축 grows the guardian with every 마법 토큰 spent.
	var t:=TowerController.new();t.new_run(5,9)
	var member: GuildMemberState=t.guild.create_member(g);var before: float=t.guild.member_max_hp(member)
	t.guild.state.synergy_state["magic_tokens"]=10;SynergyCatalog.spend_magic_tokens(t.guild,4)
	verify(SynergyCatalog.magic_tokens(t.guild.state)==6 and is_equal_approx(t.guild.member_max_hp(member),before+4*SynergyCatalog.MANA_HP_PER_TOKEN),"마나 압축: +HP per 마법 토큰 spent")
	var settle:=BattleSettlement.new();var fake:=BattleUnit.new();fake.data=CharacterCatalog.all()[r];fake.source_member_id=member.member_id;fake.alive=false;fake.current_hp=0
	verify(settle.record_member_death(fake,t.guild,RoomState.new())==0.0,"a 소환수 death costs no player HP")
	fake.free()

## 0.99.89: 돌파병 — goes for ranged units; 연막 blinds (no basic attacks for 5 s).
func breacher(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.BREACHER
	verify(UnitRarity.label(k)=="일반" and SynergyCatalog.of(k).has(SynergyCatalog.SQUAD) and SynergyCatalog.of(k).has(SynergyCatalog.SWIFT),"돌파병: 일반 · 특수부대 · 신속")
	var b: BattleManager=duel(tree,[[k,0,Vector2(200,400)],[0,1,Vector2(280,400)],[6,1,Vector2(330,470)],[0,1,Vector2(800,800)]])
	var u: BattleUnit=b.units[0];var near: BattleUnit=b.units[1];var sniper: BattleUnit=b.units[2];var far: BattleUnit=b.units[3];b.started=true
	verify(u.ability.choose_target(u,[near,sniper,far])==sniper,"a ranged enemy comes first")
	u.target=sniper;var hp: float=sniper.current_hp
	u.ability.release_ultimate(u,{},.016)
	verify(sniper.current_hp<hp and sniper.state_value("blindTime")==5 and near.state_value("blindTime")==5 and far.state_value("blindTime")==0,"연막: area damage and 5 s 실명")
	near.combat.cooldown=0;near.combat_state=CombatController.State.IDLE
	verify(not near.combat.can_start(near,u),"실명: no basic attacks")
	near.set_state("blindTime",0)
	b.free()

## 0.99.90: 엑시온 칼리버 — 빛의 투지 from every ally melee attack; 여명 spends it to heal and dash-spin.
func axion_calibur(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.AXION_CALIBUR
	var syn: Array=SynergyCatalog.of(k)
	verify(UnitRarity.label(k)=="전설" and syn==[SynergyCatalog.LIGHT,SynergyCatalog.BLADE,SynergyCatalog.GEAR],"엑시온 칼리버: 전설 · 환상 · 검술 · 장비")
	verify(UnitStatTable.spec(k,&"ult").tags==[&"vortex",&"melee",&"light"] and UnitStatTable.spec(k,&"ult").kind==&"physical","여명: 소용돌이 · 근접공격 · 물리 · 빛")
	var b: BattleManager=duel(tree,[[k,0,Vector2(200,400)],[0,0,Vector2(200,500)],[1,0,Vector2(120,300)],[18,1,Vector2(420,400)],[18,1,Vector2(480,520)]])
	var x: BattleUnit=b.units[0];var warrior: BattleUnit=b.units[1];var archer: BattleUnit=b.units[2];var foe: BattleUnit=b.units[3];var foe2: BattleUnit=b.units[4];b.started=true
	b.damage_resolver.resolve(warrior,foe,5,{"dmg":&"basic","critical":false,"attack_token":77})
	b.damage_resolver.resolve(warrior,foe2,5,{"dmg":&"basic","critical":false,"attack_token":77})
	verify(x.state_value("lightSpirit")==1,"an ally's melee attack gives one stack, however many it hits")
	b.damage_resolver.resolve(archer,foe,5,{"dmg":&"basic","critical":false,"attack_token":78})
	verify(x.state_value("lightSpirit")==1,"a ranged attack gives none")
	b.damage_resolver.resolve(x,foe,5,{"dmg":&"basic","critical":false,"attack_token":79})
	verify(x.state_value("lightSpirit")==2,"its own melee attack counts too")
	# 여명 with 41 stacks: heals 41 × (20 + 30% magic damage), then 5 dash-spins (one more per 10).
	x.set_state("lightSpirit",41);x.current_hp=1
	var heal: float=41*(20+.3*x.combat_stats.magic_damage)
	var cast: Dictionary={};var spins: int=b.combat_event_counts.get(&"dawn_spin",0);var done: bool=false
	for i in range(300):
		if x.ability.release_ultimate(x,cast,1.0/60):done=true;break
	verify(done and int(cast.rounds)==5 and int(b.combat_event_counts.get(&"dawn_spin",0))-spins==5,"41 stacks: 5 dash-spins")
	verify(x.current_hp>=minf(x.max_hp,1+heal)-1,"여명 heals per stack spent (%.0f)"%heal)
	verify(foe.current_hp<foe.max_hp and x.position.distance_to(Vector2(200,400))>50,"it dashed and cut")
	b.free()

## 0.99.93: 파멸자 — 타겟팅 damage, attack for its units, 파멸의 손 every 5 s (+1 per 60 physical damage).
func ruin_synergy(tree: SceneTree) -> void:
	verify(SynergyCatalog.of(3).has(SynergyCatalog.RUIN) and not SynergyCatalog.of(3).has(SynergyCatalog.GLADIATOR) and SynergyCatalog.of(52).has(SynergyCatalog.RUIN),"암살자 검투사 → 파멸자; 거인 척결자 파멸자")
	var b: BattleManager=duel(tree,[[3,0,Vector2(200,300)],[52,0,Vector2(200,500)],[26,0,Vector2(120,400)],[18,1,Vector2(500,400)]])
	SynergyCatalog.apply(b)
	var a: BattleUnit=b.units[0];var w: BattleUnit=b.units[2];var foe: BattleUnit=b.units[3]
	verify(SynergyCatalog.step_of(a,SynergyCatalog.RUIN)==1,"two 파멸자 units: step 1")
	verify(is_equal_approx(SynergyCatalog.flat_points(w,{"tags":[&"targeting"]}).x,30) and is_equal_approx(SynergyCatalog.flat_points(a,{"tags":[&"targeting"]}).x,22),"정밀 (말뚝 + 거인 척결자): 타겟팅 피해 +15% own / +10% ally")
	verify(is_equal_approx(a.synergy_attack,1.3) and is_equal_approx(w.synergy_attack,1.0),"파멸자 공격력 +10%")
	a.combat_stats.physical_damage=130
	verify(SynergyCatalog.ruin_hands(a)==3,"physical damage 130: 3 hands")
	b.started=true;var hp: float=foe.current_hp;var before: int=int(b.combat_event_counts.get(&"ruin_hand",0))
	for i in range(int(5.8/ (1.0/60))):SynergyCatalog.tick(b,1.0/60)
	verify(int(b.combat_event_counts.get(&"ruin_hand",0))-before==3+SynergyCatalog.ruin_hands(b.units[1]) and foe.current_hp<hp,"파멸의 손 after 5 s, one per hand")
	verify(UnitStatTable.spec(3,&"ruin_hand").tags==[&"targeting"] and UnitStatTable.spec(3,&"ruin_hand").kind==&"physical","파멸의 손: 타겟팅 · 물리")
	b.free()

## 0.99.94: 특이점 — 소용돌이 damage, attack for its units, a wandering black hole that executes.
func singularity_synergy(tree: SceneTree) -> void:
	verify(SynergyCatalog.of(22)==[SynergyCatalog.SINGULARITY,SynergyCatalog.TEMPEST,SynergyCatalog.PRESSURE] and SynergyCatalog.of(2)==[SynergyCatalog.MAGIC,SynergyCatalog.TEMPEST],"은하 특이점 · 폭풍 · 압박; 마법사 학회 · 폭풍")
	var b: BattleManager=duel(tree,[[22,0,Vector2(120,200)],[2,0,Vector2(120,600)],[0,0,Vector2(120,400)],[18,1,Vector2(700,400)],[18,1,Vector2(700,700)],[15,0,Vector2(260,750)]])
	SynergyCatalog.apply(b)
	var g: BattleUnit=b.units[0];var w: BattleUnit=b.units[2];var foe: BattleUnit=b.units[3];var low: BattleUnit=b.units[4]
	verify(is_equal_approx(SynergyCatalog.flat_points(g,{"tags":[&"vortex"]}).x,30) and is_equal_approx(SynergyCatalog.flat_points(w,{"tags":[&"vortex"]}).x,22) and is_equal_approx(g.synergy_attack,1.15),"폭풍: 소용돌이 +15% own / +10% ally; 특이점 공격력 +15%")
	verify(b.black_holes.size()==1 and UnitStatTable.spec(22,&"black_hole").tags==[&"area",&"dot",&"vortex",&"dark"] and UnitStatTable.spec(22,&"black_hole").kind==&"magic" and is_equal_approx(float(b.black_holes[0].share),.15),"one black hole; 범위 · 마법 · 지속 · 소용돌이 · 어둠, 스탯 15%")
	var hole: Dictionary=b.black_holes[0];b.started=true
	hole.point=foe.position;hole.dir=Vector2.ZERO;hole.turn=99.0
	var hp: float=foe.current_hp
	for i in range(40):SynergyCatalog.tick(b,1.0/60)
	verify(foe.current_hp<hp,"black hole hurts enemies inside it")
	low.current_hp=low.max_hp*.04;hole.point=low.position
	for i in range(40):SynergyCatalog.tick(b,1.0/60)
	verify(not low.alive and int(hole.record.kills)==1 and SynergyCatalog.hole_radius(1)>SynergyCatalog.hole_radius(0),"HP 8% or less executed; the execution grows the hole")
	# An enemy it hurt that falls (to anything) within 3 s grows it too.
	hole.point=Vector2(-999,-999);hole.marks[foe.battle_id]=b.clock.elapsed
	b.damage_resolver.resolve(g,foe,foe.current_hp+foe.shield_hp+999,{"fixed":true,"critical":false,"impulse":0});SynergyCatalog.tick(b,1.0/60)
	verify(not foe.alive and int(hole.record.kills)==2,"…an enemy it hurt falling within 3 s grows it")
	verify(SynergyCatalog.DEFS[SynergyCatalog.SINGULARITY].steps==[2,4,7,10] and SynergyCatalog.DEFS[SynergyCatalog.SINGULARITY].attack==[.15,.35,.80,1.55] and SynergyCatalog.DEFS[SynergyCatalog.SINGULARITY].hole==[.15,.18,.28,.50],"특이점 steps 2/4/7/10: 공격력 15/35/80/155%, 블랙홀 15/18/28/50%")
	hole.dir=Vector2.RIGHT;hole.turn=99.0;var at: Vector2=hole.point
	for i in range(30):SynergyCatalog.tick(b,1.0/60)
	verify(hole.point!=at,"the black hole wanders")
	b.free()

## 0.99.96: 파멸의 군주 — 군주의 침식 on dark hits; 군단강림 absorbs it into 파멸의 군단 (10 s summons).
func doom_lord(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.DOOM_LORD;var syn: Array=SynergyCatalog.of(k)
	verify(UnitRarity.label(k)=="전설" and syn==[SynergyCatalog.RUIN,SynergyCatalog.DARKNESS,SynergyCatalog.COMMANDER] and CharacterCatalog.all()[k].tags.has("대치형"),"파멸의 군주: 전설 · 파멸자 · 암흑 · 지휘자 · 대치형")
	verify(UnitStatTable.spec(k,&"basic").tags==[&"targeting",&"dark"] and UnitStatTable.spec(k,&"ult").tags==[&"dark",&"area",&"explosion"] and UnitStatTable.spec(k,&"ult").kind==&"magic","손아귀: 타겟팅 · 어둠 · 마법; 군단강림: 어둠 · 범위 · 폭발 · 마법")
	verify(CharacterCatalog.DOOM_LEGION in CharacterCatalog.SUMMON_TYPES and not CharacterCatalog.DOOM_LEGION in CharacterCatalog.playable(),"파멸의 군단 is a summon")
	var b: BattleManager=duel(tree,[[k,0,Vector2(200,400)],[22,0,Vector2(120,250)],[18,1,Vector2(330,400)],[18,1,Vector2(330,520)],[18,1,Vector2(330,280)],[18,1,Vector2(700,700)]])
	var lord: BattleUnit=b.units[0];var galaxy: BattleUnit=b.units[1];var foe: BattleUnit=b.units[2];b.started=true
	lord.ability.release_basic(lord)
	verify(b.units.slice(2,5).all(func(e):return e.current_hp<e.max_hp and e.state_value("lordErosion")==1) and b.units[5].current_hp==b.units[5].max_hp,"손아귀 hits the 3 nearest; each dark hit leaves a stack")
	b.damage_resolver.resolve(galaxy,foe,5,{"dmg":&"basic","critical":false})
	b.damage_resolver.resolve(galaxy,foe,5,{"dmg":&"ult","critical":false})
	verify(foe.state_value("lordErosion")==3,"an ally's dark attack counts too")
	foe.set_state("lordErosion",50)
	verify(DoomLordAbilityProbe.count(0)==1 and DoomLordAbilityProbe.count(49)==2 and DoomLordAbilityProbe.count(50)==3,"1 군단 + 1 per 25 absorbed")
	var cast: Dictionary={};var done: bool=false
	for i in range(120):
		if lord.ability.release_ultimate(lord,cast,1.0/60):done=true;break
	b._flush_spawns()
	var legion: Array=b.units.filter(func(v):return v.alive and v.data.type_id==CharacterCatalog.DOOM_LEGION)
	verify(done and foe.state_value("lordErosion")==0 and legion.size()==3,"군단강림 absorbs 52 stacks: 3 파멸의 군단 (%d)"%legion.size())
	for i in range(int(10.2*60)):legion[0].ability.tick(legion[0],1.0/60)
	verify(not legion[0].alive,"파멸의 군단 fades after 10 s")
	b.free()
class DoomLordAbilityProbe:
	static func count(n: int) -> int:return load("res://scripts/abilities/doom_lord_ability.gd").legion_count(n)

## 태그 아이템 희귀 10: named effects, 행운 → 치명타, 구사일생, 추적 표식, 파편 반사, 무리의 결속.
func tag_rares(tree: SceneTree) -> void:
	# 설명 규칙: one stat per line, every effect named, effect sentences end in -다, a cooldown last.
	var desc_ok:=true
	for k in ItemCatalog.current()+ItemCatalog.SPECIAL:
		var d: ItemData=ItemCatalog.get_item(k);var parts: Dictionary=ItemCatalog.sections(d)
		if d.description.contains("주는 · 받는") or d.description.contains("물리·마법 피해"):desc_ok=false;push_error("two stats on a line: "+String(k))
		for e in parts.effects:
			var t: String=e[1];var cool: RegExMatch=RegEx.create_from_string(Keywords.COOLDOWN).search(t)
			if not (e[0].length()>2 and (t.ends_with("다.") or t.ends_with(")"))) or (cool!=null and cool.get_end()!=t.length()):desc_ok=false;push_error("effect text: "+String(k))
	verify(desc_ok,"설명 규칙: one stat per line, named effects, -다 sentences, cooldown last")
	verify(ItemCatalog.get_item(&"trackArrow").description.contains("타겟팅 +25 · [추적 표식]\n타겟팅 공격에 맞은 적은 4초간 받는 피해가 12% 증가한다. (쿨타임 6초)"),"rare: stat line, then [effect name] and its text")
	var b: BattleManager=duel(tree,[[57,0,Vector2(200,400)],[0,1,Vector2(260,400)],[0,1,Vector2(300,420)]])
	var me: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1]
	var gear:=func(u,kinds: Array):
		var st: UnitCombatStats=ItemEffects._own(u)
		for k in kinds:st.apply_item(ItemCatalog.get_item(k))
	gear.call(me,[&"luckyHorseshoe",&"luckyCharm",&"trackArrow",&"shardMirror",&"packLeash"])
	verify(is_equal_approx(TagItems.crit(me),floorf(me.combat_stats.luck/10)*.02) and me.combat_stats.luck>=40,"행운의 일격: 행운 10당 치명타 확률 +2%p")
	me.current_hp=10;b.damage_resolver.resolve(foe,me,9999,{"dmg":&"basic"})
	verify(me.alive and is_equal_approx(me.current_hp,1) and me.invincible_remaining>0,"구사일생: a lethal hit leaves HP 1")
	me.invincible_remaining=0;me.current_hp=me.max_hp
	TagItems.struck(me,foe,{"tags":[&"targeting"]},true)
	verify(is_equal_approx(TagItems.incoming(foe),1.12),"추적 표식: the target takes +12%")
	foe.set_state("trackMarkUntil",0.0);TagItems.struck(me,foe,{"tags":[&"targeting"]},true)
	verify(is_equal_approx(TagItems.incoming(foe),1.0),"추적 표식: 6 s cooldown")
	var hp: float=foe.current_hp;me.shield_hp=5;me.shield_remaining=5;b.damage_resolver.resolve(foe,me,50,{"dmg":&"basic"})
	verify(me.shield_hp<=0 and foe.current_hp<hp,"파편 반사: a broken shield hurts the enemies around")
	var leash: UnitCombatStats=ItemEffects._own(me);var roar: UnitData=CharacterCatalog.all()[CharacterCatalog.MANA_ROAR]
	b.queue_spawn(me,me.position,CharacterCombat.summon_stats(me,roar,.35),{"summoner":me.actor_id()},Vector2.ZERO,roar);b._flush_spawns()
	var summon: BattleUnit=b.units[b.units.size()-1]
	verify(is_equal_approx(leash.summon_damage,1.2) and summon.shield_hp>=summon.max_hp*.3-.01,"무리의 결속: a summon comes out shielded")
	b.free()
	# 영웅
	b=duel(tree,[[0,0,Vector2(200,400)],[0,1,Vector2(600,300)],[18,1,Vector2(600,600)]])
	me=b.units[0];foe=b.units[1];var big: BattleUnit=b.units[2]
	gear.call(me,[&"hawkEye",&"goldenHorseshoe",&"berserkerChain",&"pitchCloak",&"crystalShield"])
	var melee: Dictionary={"skill":&"basic","tags":[&"melee"]}
	verify(is_equal_approx(TagItems.outgoing(me,big if big.max_hp>=foe.max_hp else foe,melee,true),1.2) and is_equal_approx(TagItems.outgoing(me,foe if big.max_hp>=foe.max_hp else big,melee,true),1.0),"매의 공격: +20% on the enemy highest on max HP")
	var base_speed: float=TagItems.attack_speed(me)
	verify(is_equal_approx(base_speed,1+floorf(me.combat_stats.luck/10)*.03),"행운의 리듬: 행운 10당 공격속도 +3%")
	for i in 12:TagItems.struck(me,foe,melee,true);me.set_state("chainHitAt",-1.0)
	verify(is_equal_approx(me.state_value("chainStacks"),8),"끓는 피: up to 8 stacks")
	me.current_hp=me.max_hp*.4;me.shield_hp=0;TagItems.was_struck(me,DamageOutcome.new())
	verify(TagItems.ignore_chance(me)>.6 and TagItems.outgoing(me,foe,{"tags":[]},true)>1.29,"어둠 속으로: 회피 +200 and +30% damage under half HP")
	me.shield_hp=10;verify(is_equal_approx(TagItems.incoming(me),.8),"수정 결계: -20% taken with a shield")
	b.free()
	# 전설
	b=duel(tree,[[0,0,Vector2(200,400)],[0,1,Vector2(600,300)],[0,1,Vector2(600,600)]])
	me=b.units[0];foe=b.units[1]
	gear.call(me,[&"sevenClover",&"immortalBulwark",&"duplicator",&"executionerScope"])
	verify(is_equal_approx(TagItems.lucky(me,.5),.75) and is_equal_approx(TagItems.lucky(foe,.5),.5),"행운의 여신: a 50% chance rolled twice is 75%")
	me.shield_hp=0;TagItems.advance(me,me.combat_stats,6.01)
	verify(is_equal_approx(me.shield_hp,me.max_hp*.12) and me.shield_remaining>6,"불멸: a lasting shield every 6 s")
	for i in 5:me.set_state("bulwarkClock",6.0);TagItems.advance(me,me.combat_stats,.01)
	verify(me.shield_hp<=me.max_hp*.36+.01,"불멸: up to 36% of max HP")
	StatusController.stun(me,2);verify(me.stun_remaining<=0,"불멸: no stun with a shield")
	foe.current_hp=foe.max_hp*.19;var hit:=DamageOutcome.new();hit.hp_damage=5;hit.attempted_damage=20
	TagItems.struck(me,foe,{"tags":[&"targeting"],"key":&"basic"},true,hit)
	verify(foe.alive,"처형 선고: not above 10% HP")
	foe.current_hp=foe.max_hp*.09;TagItems.struck(me,foe,{"tags":[&"targeting"],"key":&"basic"},true,hit)
	verify(not foe.alive,"처형 선고: a targeting hit finishes a normal enemy at 10% HP")
	var other: BattleUnit=b.units[2];var before: float=other.current_hp
	TagItems.struck(me,other,{"tags":[&"projectile"],"skill":&"basic","key":&"basic"},true,hit,{"dmg":&"basic","fire_stacks":1})
	var shot: Dictionary=me.character_specific_state.duplicateShots[0]
	verify(shot.options.get("dmg")==&"basic" and shot.options.get("fire_stacks")==1 and shot.options.get("duplicate",false) and is_equal_approx(shot.amount,10),"복제 탄: the same attack's options (effects · tags · debuffs) at 50%")
	TagItems.advance(me,me.combat_stats,.2)
	verify(other.current_hp<before,"복제 탄: the same target is hit again")
	me.set_state("warGodReady",0.0);gear.call(me,[&"warGodArmor"]);me.current_hp=me.max_hp*.5;var at: float=me.current_hp
	TagItems.struck(me,other,{"tags":[&"melee"],"key":&"basic"},true,hit);var healed: float=me.current_hp
	TagItems.struck(me,other,{"tags":[&"melee"],"key":&"basic"},true,hit)
	verify(healed>at and is_equal_approx(me.current_hp,healed),"투신: heals, then a 2 s cooldown")
	b.free()
	# A whole battle with every new item worn by units that use it.
	b=gear_duel(tree,[[43,0,Vector2(200,250),[&"stormCore",&"bladeTop",&"spinBlade"]],[72,0,Vector2(200,450),[&"summonScepter",&"packLeash"]],[44,0,Vector2(200,650),[&"hawkEye",&"trackArrow",&"trackerBrand"]],
		[32,1,Vector2(800,250),[&"gasolineCan",&"shieldCapacitor",&"crystalShield"]],[14,1,Vector2(800,450),[&"berserkerChain",&"brawlerGauntlet",&"pitchCloak"]],[0,1,Vector2(800,650),[&"goldenHorseshoe",&"shadowStep",&"luckyCharm",&"guardCharm",&"shardMirror"]],
		[13,0,Vector2(350,350),[&"chainBomb",&"starCandle",&"executionerScope"]],[57,0,Vector2(350,550),[&"soulBondRing",&"tidalTrident"]],[1,1,Vector2(650,350),[&"duplicator",&"ghostCloak",&"sevenClover"]],[18,1,Vector2(650,550),[&"immortalBulwark",&"warGodArmor"]]])
	step(b,40)
	verify(b.clock.elapsed>5 and b.units.any(func(u):return u.character_specific_state.has("stormReady")),"tag items run through a whole battle (폭풍의 잔해 used)")
	b.free()

## 태그 아이템 고대 10.
func tag_ancients(tree: SceneTree) -> void:
	var b: BattleManager=duel(tree,[[0,0,Vector2(200,400)],[18,1,Vector2(600,300)],[18,1,Vector2(600,600)],[57,0,Vector2(150,250)]])
	b.started=true
	var me: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1];var mana: BattleUnit=b.units[3]
	var gear:=func(u,kinds: Array):
		var st: UnitCombatStats=ItemEffects._own(u)
		for k in kinds:st.apply_item(ItemCatalog.get_item(k))
	gear.call(me,[&"cursedTarget",&"voidCore",&"shadowTwin",&"fateCoin",&"crystalHeart",&"bareOath",&"fusionStone",&"shieldConverter",&"infiniteMag"])
	verify(ItemCatalog.get_item(&"shieldConverter").description.contains("방어력 +20 · [변환]") and ItemCatalog.cost_text(&"shieldConverter")=="대가: 최대 HP -25%","변환: stat line, effect, 대가 line")
	var st: UnitCombatStats=me.combat_stats
	verify(TagItems.extra_points(me,{"tags":[&"melee"]})>=70 and TagItems.extra_points(me,{"tags":[&"targeting"]})==0 and is_equal_approx(TagItems.outgoing(me,foe,{"tags":[&"area"]},false),.7),"저주의 과녁: targeting points on every attack, area -30%")
	verify(is_equal_approx(UnitStatTable.evasion(st),st.evasion+st.luck*.08*3),"운명 역전: luck ×3 for 회피")
	st.flat[&"fire"]=30.0;TagItems.on_battle_start(me,st)
	verify(UnitStatTable.ELEMENTS.all(func(e):return float(me.combat_stats.flat.get(e,0))>=30),"융합: the highest element on all")
	var melee: Dictionary={"skill":&"basic","tags":[&"melee"],"key":&"basic"}
	for i in 5:TagItems.struck(me,foe,melee,true);me.set_state("crushHitAt",-1.0)
	verify(is_equal_approx(TagItems.crush(foe),5) and is_equal_approx(TagItems.incoming(foe,melee),1.4) and TagItems.outgoing(me,foe,melee,true)>=2,"분쇄: 5 stacks, +8% each, then ×2")
	TagItems.struck(me,foe,melee,true);verify(TagItems.crush(foe)==0,"분쇄: the ×2 hit spends the stacks")
	me.current_hp=me.max_hp*.5;var hp: float=me.current_hp;me.shield_hp=0;me.shield_remaining=0;me.set_state("convertShield",0.0)
	CharacterAbility.restore_hp(me,40,me)
	verify(is_equal_approx(me.current_hp,hp) and me.shield_hp>=59 and me.shield_remaining>100,"수정화: the heal becomes a lasting shield +50%")
	var sh: float=me.shield_hp;TagItems.advance(me,me.combat_stats,.01)
	verify(is_equal_approx(me.shield_hp,sh*2),"변환: shields gained count twice")
	TagItems.on_evaded(me,foe);var ready: float=me.state_value("twinReady");TagItems.on_evaded(me,foe)
	verify(ready>b.clock.elapsed and is_equal_approx(me.state_value("twinReady"),ready),"그림자 반격: counters, 1 s cooldown")
	for i in 4:TagItems.on_kill(me,b.units[2])
	verify(me.character_specific_state.voidStorms.size()==3,"공허 폭풍: up to 3 storms")
	var hit:=DamageOutcome.new();hit.hp_damage=5;hit.attempted_damage=20
	TagItems.struck(me,b.units[2],melee,true,hit,{"dmg":&"basic"});verify(not me.character_specific_state.has("duplicateShots"),"과부하 사격: only after an ultimate")
	TagItems.after_ultimate(me);me.set_state("overloadShotAt",-1.0);TagItems.struck(me,b.units[2],melee,true,hit,{"dmg":&"basic"})
	verify(me.character_specific_state.duplicateShots.size()==1 and is_equal_approx(me.character_specific_state.duplicateShots[0].amount,14),"과부하 사격: basic attacks once more at 70%")
	gear.call(mana,[&"summonGate"]);var n: int=b.units.size();var roar: UnitData=CharacterCatalog.all()[CharacterCatalog.MANA_ROAR]
	b.queue_spawn(mana,mana.position,CharacterCombat.summon_stats(mana,roar,.35),{"summoner":mana.actor_id()},Vector2.ZERO,roar);b._flush_spawns()
	verify(b.units.size()==n+2 and is_equal_approx(b.units[n+1].max_hp,b.units[n].max_hp*.6),"두 번째 문: one more summon at 60%")
	b.free()
	b=gear_duel(tree,[[44,0,Vector2(200,250),[&"cursedTarget",&"infiniteMag"]],[72,0,Vector2(200,450),[&"summonGate"]],[43,0,Vector2(200,650),[&"voidCore",&"fusionStone"]],
		[0,1,Vector2(800,250),[&"shadowTwin",&"fateCoin",&"bareOath"]],[18,1,Vector2(800,450),[&"crystalHeart",&"shieldConverter"]],[5,1,Vector2(800,650),[&"crystalHeart"]]])
	step(b,40)
	verify(b.clock.elapsed>5,"고대 태그 아이템: a whole battle runs")
	b.free()

## 0.99.97: 지휘자 — 소환수 damage and HP for every ally's summons, more for 지휘자 units.
func commander_synergy(tree: SceneTree) -> void:
	verify(SynergyCatalog.of(CharacterCatalog.DOOM_LORD).has(SynergyCatalog.COMMANDER),"파멸의 군주: 지휘자")
	var b: BattleManager=duel(tree,[[61,0,Vector2(200,300)],[61,0,Vector2(200,500)],[CharacterCatalog.HOUND_LORD,0,Vector2(120,400)],[18,1,Vector2(650,400)]])
	b.synergy_tiers[0]={SynergyCatalog.COMMANDER:1}
	var lord: BattleUnit=b.units[0];var mana: BattleUnit=b.units[2]
	verify(SynergyCatalog.step_of(lord,SynergyCatalog.COMMANDER)==1 and is_equal_approx(SynergyCatalog.summon_factor(lord),1.35) and is_equal_approx(SynergyCatalog.summon_factor(mana),1.35),"지휘자 step 1: 지휘자 units +12%")
	var roar: UnitData=CharacterCatalog.all()[CharacterCatalog.HOUND]
	var s: UnitCombatStats=CharacterCombat.summon_stats(mana,roar,.35)
	verify(is_equal_approx(s.physical_damage,mana.combat_stats.physical_damage*mana.combat_stats.summon_damage*1.35) and is_equal_approx(s.max_hp,roundf(mana.max_hp*.35*mana.combat_stats.summon_hp*1.35)),"하운드 로드 (지휘자)'s 사냥개: damage and HP +12%")
	mana.combat_stats.flat[&"summon"]=12.0;mana.combat_stats.flat[&"melee"]=7.0;s=CharacterCombat.summon_stats(mana,roar,.35)
	verify(is_equal_approx(float(s.flat.get(&"summon",0)),12) and not s.flat.has(&"melee"),"summons carry only the summoner's 소환수 points")
	verify(SynergyCatalog.step_text(SynergyCatalog.COMMANDER,3)=="소환수 피해 · HP +140% / 지휘자 +200%","step 3 text")
	b.free()

## 0.99.98: 망령 — 영혼 구체 (targeting · dark), 어두운 폭풍 flies ahead hurting and blinding.
func wraith(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.WRAITH;var syn: Array=SynergyCatalog.of(k)
	verify(UnitRarity.label(k)=="고급" and syn==[SynergyCatalog.RUIN,SynergyCatalog.TEMPEST],"망령: 고급 · 파멸자 · 폭풍")
	verify(UnitStatTable.spec(k,&"basic").tags==[&"targeting",&"dark"] and UnitStatTable.spec(k,&"ult").tags==[&"dot",&"vortex",&"dark"] and UnitStatTable.spec(k,&"ult").kind==&"magic","영혼 구체: 타겟팅 · 어둠; 어두운 폭풍: 지속 · 소용돌이 · 어둠 · 마법")
	var b: BattleManager=duel(tree,[[k,0,Vector2(200,400)],[18,1,Vector2(420,400)],[18,1,Vector2(700,700)]])
	var w: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1];var far: BattleUnit=b.units[2];b.started=true
	verify(w.ability.release_ultimate(w,{},1.0/60) and w.has_meta("darkStorms"),"어두운 폭풍 flies off")
	var hits: int=0
	for i in range(120):
		var before: float=foe.current_hp
		w.ability.tick(w,1.0/60)
		if foe.current_hp<before:hits+=1
	verify(hits>=2 and foe.state_value("blindTime")>0 and far.current_hp==far.max_hp,"the storm hits more than once on its way and blinds (%d hits)"%hits)
	verify(not w.has_meta("darkStorms"),"the storm ends")
	b.free()

## 0.99.99: 암흑기사 — a two-hit combo; 저지 leaps, stabs and knocks the weapon away (놓침).
func dark_knight(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.DARK_KNIGHT;var syn: Array=SynergyCatalog.of(k)
	verify(UnitRarity.label(k)=="희귀" and syn==[SynergyCatalog.RUIN,SynergyCatalog.ECHO,SynergyCatalog.BLADE],"암흑기사: 희귀 · 파멸자 · 메아리 · 검술")
	verify(UnitStatTable.spec(k,&"basic").tags==[&"melee"] and UnitStatTable.spec(k,&"basic_2").tags==[&"melee"] and UnitStatTable.spec(k,&"ult").tags==[&"targeting",&"melee"] and UnitStatTable.spec(k,&"ult").kind==&"physical","암흑검술: 물리 · 근접; 저지: 타겟팅 · 물리 · 근접")
	var b: BattleManager=duel(tree,[[k,0,Vector2(200,400)],[0,1,Vector2(480,400)]])
	var d: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1];b.started=true
	d.combat.attack_metadata={};d.ability.after_recovery(d)
	verify(int(d.combat.attack_metadata.combo)==1 and d.combat_state==CombatController.State.WINDUP,"after the first hit comes the big swing")
	d.combat_state=CombatController.State.IDLE;d.ability.after_recovery(d)
	verify(d.combat_state==CombatController.State.IDLE,"two hits only")
	var cast: Dictionary={};var done: bool=false
	for i in range(120):
		if d.ability.release_ultimate(d,cast,1.0/60):done=true;break
	verify(done and d.position.distance_to(foe.position)<90 and foe.current_hp<foe.max_hp and WeaponDrop.lost(foe),"저지: leaps in, stabs, the weapon flies (놓침)")
	b.free()

## 0.100.0: 화염 정령 — no basic attack; 3 orbs circle it, each hitting an enemy once a turn;
## 뜨거운 힘 widens and grows them and adds a burn stack.
func fire_spirit(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.FIRE_SPIRIT;var syn: Array=SynergyCatalog.of(k)
	verify(UnitRarity.label(k)=="일반" and syn==[SynergyCatalog.RESONANCE,SynergyCatalog.BLAZE],"화염 정령: 일반 · 원소공명 · 타오르는 힘")
	verify(UnitStatTable.spec(k,&"orb").tags==[&"vortex",&"fire"] and UnitStatTable.spec(k,&"orb").kind==&"magic","화염 구체: 소용돌이 · 화염 · 마법")
	var b: BattleManager=duel(tree,[[k,0,Vector2(200,400)],[18,1,Vector2(270,400)]])
	var f: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1];b.started=true
	verify(not f.ability.can_attack(f,foe),"no basic attack")
	var hp: float=foe.current_hp;var hits: int=int(b.combat_event_counts.get(&"orb_hit",0))
	for i in range(int(1.6*60)-2):f.ability.tick(f,1.0/60)
	var one_turn: int=int(b.combat_event_counts.get(&"orb_hit",0))-hits
	verify(foe.current_hp<hp and one_turn==3,"one turn: each of the 3 orbs hits once (%d)"%one_turn)
	f.combat_stats.attack_speed=2.0;f.set_state("orbAngle",0.0);var a0: float=f.state_value("orbTurns")
	for i in range(30):f.ability.tick(f,1.0/60)
	verify(is_equal_approx(f.state_value("orbTurns")-a0,.5/1.6*2.0),"attack speed ×2: twice as fast")
	verify(f.ability.release_ultimate(f,{},0) and f.ability.orbit(f).x>f.ability.RADIUS*f.combat_scale(),"뜨거운 힘: a wider orbit")
	foe.set_state("burnStacks",0);var before: float=foe.state_value("burnStacks")
	for i in range(60):f.ability.tick(f,1.0/60)
	verify(foe.state_value("burnStacks")>=before+2,"hot orbs: burn plus one more")
	b.free()
	# In a real fight it walks into the enemy and the orbs do the work.
	var c: BattleManager=duel(tree,[[k,0,Vector2(150,400)],[0,1,Vector2(600,400)]])
	var foe2: BattleUnit=c.units[1];var hp2: float=foe2.current_hp
	step(c,6.0)
	verify(foe2.current_hp<hp2,"it closes in and the orbs hurt")
	c.free()

## 0.102.0: 태초의 고래 — no basic attack; a huge body taking two sortie places; 끝없는 심연 hurts
## the enemies around it; 태초의 폭발 grows the vortex, eats enemy projectiles, then blasts.
func primal_whale(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.PRIMAL_WHALE;var syn: Array=SynergyCatalog.of(k)
	verify(UnitRarity.label(k)=="전설" and syn==[SynergyCatalog.WILD,SynergyCatalog.RULER,SynergyCatalog.TEMPEST],"태초의 고래: 전설 · 야생 · 지배자 · 폭풍")
	verify(UnitStatTable.spec(k,&"abyss").tags==[&"area",&"vortex",&"dot",&"dark"] and UnitStatTable.spec(k,&"abyss").kind==&"magic" and UnitStatTable.spec(k,&"ult").tags==[&"explosion",&"dark"],"심연: 범위 · 소용돌이 · 지속 · 어둠 · 마법; 폭발: 폭발 · 어둠")
	var t:=TowerController.new();t.new_run(19,73)
	var whale: GuildMemberState=t.guild.create_member(k);var other: GuildMemberState=t.guild.create_member(0)
	var entry:=DeploymentEntry.new();entry.member_id=other.member_id;entry.team=0
	verify(DeploymentRules.places(t.guild,whale)==2 and DeploymentRules.places(t.guild,other)==1 and DeploymentRules.counted(t.guild,[entry])==1,"태초의 신수: two sortie places")
	var b: BattleManager=duel(tree,[[k,0,Vector2(300,400)],[1,1,Vector2(380,400)]])
	var w: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1];b.started=true
	verify(not w.ability.can_attack(w,foe) and w.combat_scale()>=1.5,"no basic attack, a very large body")
	var hp: float=foe.current_hp
	for i in range(40):w.ability.tick(w,1.0/60)
	verify(foe.current_hp<hp,"끝없는 심연 hurts the enemy inside")
	var r0: float=w.ability.abyss_radius(w)
	w.ability.release_ultimate(w,{},0)
	for i in range(60):w.ability.tick(w,1.0/60)
	var p: BattleProjectile=CharacterAbility.shoot(foe,PI,10,{"dmg":&"basic"});p.position=w.position+Vector2(30,0)
	w.ability.tick(w,1.0/60)
	verify(not p.live and w.state_value("primeStacks")>=2 and w.ability.abyss_radius(w)>r0,"태초의 폭발: the vortex grows, eats the projectile, an enemy inside adds a stack a second")
	var blasts: int=int(b.combat_event_counts.get(&"primal_blast",0))
	for i in range(5*60):w.ability.tick(w,1.0/60)
	verify(int(b.combat_event_counts.get(&"primal_blast",0))==blasts+1 and w.state_value("primeStacks")==0 and is_equal_approx(w.ability.abyss_radius(w),r0),"after 5 s every stack goes into one blast")
	b.free()

## 0.103.0: 저주받은 자 — allies heal it half; healing from its side (itself too) hurts the enemies
## around it by that much; 저주받은 힘 heals it every second for 6 s.
## 스텟 개편: flat points per tag add 1% of the skill's Lv.1 damage each (a multiplier on the hit).
## 설명 규칙 (docs/rules/DESCRIPTION_RULES.md): every description uses the listed term names, and the
## terms come out coloured with their icons.
const BANNED_WORDS = ["공격 속도", "이동 속도", "물리피해", "마법피해", "실드", "쉴드", "체력", "데미지", "근접 공격"]
func description_rules() -> void:
	# LoL-style tag shares: 지속 x.5, many hits x.7, 범위 x.8 on top.
	verify(is_equal_approx(UnitStatTable.coef_scale(UnitStatTable.spec(0,&"basic")),1) and is_equal_approx(UnitStatTable.coef_scale(UnitStatTable.spec(2,&"ult")),.4) and is_equal_approx(UnitStatTable.coef_scale(UnitStatTable.spec(6,&"ult")),.7) and is_equal_approx(UnitStatTable.coef_scale(UnitStatTable.spec(0,&"ult_slash")),.8) and is_equal_approx(UnitStatTable.coef_scale(UnitStatTable.spec(1,&"basic")),.7) and is_equal_approx(UnitStatTable.coef_scale(UnitStatTable.spec(3,&"basic")),1),"tag shares: 블랙홀 (지속 · 범위) .4, 연속 저격 .7, 넓게 베기 (범위) .8, 화살 (튕김) .7, 단검 1")
	var texts: Dictionary = {}
	for kind in ItemCatalog.all():texts["item "+String(kind)]=ItemCatalog.all()[kind].description
	for kind in StrategyCardCatalog.DEFINITIONS:texts["card "+String(kind)]=StrategyCardCatalog.get_card(kind).description
	for t in CharacterCatalog.playable():
		texts["unit %d"%t]="\n".join([UnitLore.attack(t),UnitLore.passive(t),UnitLore.ultimate(t)]+UnitLore.EFFECTS.get(t,[]).map(func(e):return e[3]))
	for key in StatusCatalog.ENTRIES:texts["status "+String(key)]=StatusCatalog.ENTRIES[key][3]
	var bad: Array=[]
	for k in texts:
		for w in BANNED_WORDS:
			if w in str(texts[k]):bad.append("%s: %s"%[k,w])
	verify(bad.is_empty(),"설명 규칙: no banned words (%s)"%", ".join(bad.slice(0,6)))
	var parts: Array=Keywords.spans("사용 시 보호막 20을 얻고 물리 피해 +5, 빛깔 고운 기절 1.5초")
	verify(parts.map(func(p):return p.text)==["사용 시 ","보호막 20","을 얻고 ","물리 피해 +5",", 빛깔 고운 ","기절 1.5초"] and Keywords.icon(parts[1].term)!=null and Keywords.icon(parts[3].term)!=null,"terms take the value right after them and an icon; 빛깔 is no term")
	var marked:=func(t:String)->Array:return Keywords.spans(t).filter(func(p):return int(p.term)>=0).map(func(p):return p.text)
	var icon_of:=func(t:String)->Array:return Keywords.spans(t).filter(func(p):return int(p.term)>=0).map(func(p):return Keywords.entry(p.term)[1])
	verify(marked.call("터닝포인트마다 출정한 유닛이 부활하고 HP 10%를 회복한다. 보스 · 미니보스 · 엘리트")==["터닝포인트","출정","부활","HP 10%","회복","보스","미니보스","엘리트"] and icon_of.call("보스 · 미니보스 · 화상 · 기류 · HP · 플레이어 HP")==["room_boss","room_miniboss","stat/fire","stat/wind","stat/hp","player_hp"] and icon_of.call("터닝포인트 · 전략카드 · 엘리트 · 상처")==["term_turning","term_card","term_elite","term_wound"] and icon_of.call("받는 보호막 및 회복량 -40% · 치유 감소 · 광란 · 출혈 · 맹독 · 매혹")==["stat/heal_in","term_heal_cut","term_frenzy","term_bleed","stat/poison","status/charm"],"터닝포인트 · 출정 · 부활 · HP · 보스 · 미니보스 · 엘리트 are terms")
	verify(marked.call("3초간 상처를 입고 기류 2스택을 얻는다. 재장전 · 분열")==["상처","기류 2스택","재장전","분열"] and marked.call("전선을 버틴다. 현상금 · 법진 · 과부하 · 영혼")==[],"statuses shared with the same effect are terms; ones only sharing a name are not")
	verify(marked.call("이기면 500 G를 얻는다.")==["500 G"] and icon_of.call("이기면 500 G를 얻는다.")==["gold"],"a gold sum \"500 G\" is marked as 골드 (gold icon and colour)")
	verify(icon_of.call("기본공격 · 무적 2초 · 패링 · 은신 3초 · 동상")==["term_basic","term_invincible","term_parry","term_stealth","status/frostbite"] and ["term_basic","term_invincible","term_parry","term_stealth"].all(func(k):return ArenaIcon.painted(k)),"기본공격 · 무적 · 패링 · 은신 use the painted term icons; 동상 its status icon")
	verify(marked.call("별빛: 별빛 투사체를 쏜다")==["투사체"] and marked.call("[행운의 일격] 화염방사기 폭발석")==[] and marked.call("적을 기절시킨다. 빛의 투지")==["기절"],"terms inside other words and names are not marked")
	verify(Keywords.TERMS.all(func(t):return Keywords.icon(Keywords.TERMS.find(t))!=null),"every term has an icon")
	verify(Keywords.bbcode("보호막 20").contains("[img") and Keywords.bbcode("보호막 20").replace("\u2060","").replace("\u00a0"," ").contains("보호막 20[/color]"),"unit sheet text: icon image, then the coloured term")
func flat_stats(tree: SceneTree) -> void:
	var b: BattleManager=duel(tree,[[0,0,Vector2(300,400)],[1,1,Vector2(600,400)]])
	var w: BattleUnit=b.units[0];var st: UnitCombatStats=w.combat_stats;var sp: Dictionary=UnitStatTable.spec(0,&"basic")
	var now: float=sp.base+st.physical_damage*sp.ratio;var lv1: float=sp.base+UnitStatTable.lv1_damage(0,sp.kind)*sp.ratio
	verify(is_equal_approx(UnitStatTable.flat_factor(st,0,sp,0),1.0),"no points: no change")
	st.flat={&"melee":15.0,&"fire":40.0,&"ultimate":30.0}
	verify(is_equal_approx(UnitStatTable.flat_points(st,sp),15) and is_equal_approx(UnitStatTable.flat_factor(st,0,sp,15),1+15*UnitStatTable.coef(0,sp)/now) and is_equal_approx(UnitStatTable.coef(0,sp),.25) and lv1>22,"근접 +15 adds 15 x 25% (전사 Lv.1 23 rounded) (no fire tag, not an ultimate)")
	var ult: Dictionary=UnitStatTable.spec(0,&"ult_slash")
	verify(is_equal_approx(UnitStatTable.flat_points(st,ult),45),"an ultimate with 범위 · 근접 gets 근접 and 궁극기 points")
	st.physical_damage*=2
	verify(UnitStatTable.flat_factor(st,0,sp,15)<1.15 and is_equal_approx(UnitStatTable.flat_factor(st,0,sp,15)-1,15*UnitStatTable.coef(0,sp)/(sp.base+st.physical_damage*sp.ratio)),"higher damage stats: the same points are a smaller share")
	var arrow: Dictionary=UnitStatTable.spec(1,&"basic");st.flat={&"wind":5.0,&"element":10.0,&"projectile":3.0}
	verify(is_equal_approx(UnitStatTable.flat_points(st,arrow),18),"모든 속성 counts once on an elemental hit")
	st.flat={&"melee":15.0}
	verify(is_equal_approx(UnitStatTable.estimate(sp,st,st.physical_damage,st.magic_damage,0),(sp.base+st.physical_damage*sp.ratio)*st.attack*UnitStatTable.flat_factor(st,0,sp,15)),"the info sheet estimate counts the points")
	b.queue_free()
	# Items: a former "+15% 근접" is 근접 +15, "+18% 물리" is 물리 +9.
	var item: ItemData=ItemCatalog.get_item(&"steelKnuckle")
	var s2:=UnitCombatStats.from_table(CharacterCatalog.all()[0]);var phys: float=s2.physical_damage
	s2.apply_item(item);s2.finish_items()
	verify(is_equal_approx(float(s2.flat.get(&"melee",0)),roundf(item.tag_bonuses[&"melee"]*100)) and is_equal_approx(s2.physical_damage,phys),"강철 너클: 근접 points, damage stat untouched")
	var s3:=UnitCombatStats.from_table(CharacterCatalog.all()[0]);var blade:=ItemData.new();blade.physical_bonus=.18
	s3.apply_item(blade);s3.finish_items()
	verify(is_equal_approx(s3.physical_damage,phys+9),"물리 피해 +18%% → 물리 +9 (got %.2f)"%(s3.physical_damage-phys))
	verify(ItemCatalog.describe(item).begins_with("근접공격 +"),"item text shows points: %s"%ItemCatalog.describe(item).left(20))

func cursed_one(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.CURSED_ONE;var syn: Array=SynergyCatalog.of(k)
	verify(UnitRarity.label(k)=="고급" and syn==[SynergyCatalog.FORBIDDEN,SynergyCatalog.VITALITY],"저주받은 자: 고급 · 금단의 기술 · 활력")
	verify(UnitStatTable.spec(k,&"basic").tags==[&"melee"] and UnitStatTable.spec(k,&"basic").kind==&"physical" and UnitStatTable.spec(k,&"curse").tags==[&"targeting"] and UnitStatTable.spec(k,&"curse").kind==&"magic","후려치기: 물리 · 근접; 저주: 타겟팅 · 마법")
	var b: BattleManager=duel(tree,[[k,0,Vector2(300,400)],[5,0,Vector2(200,400)],[1,1,Vector2(400,400)],[1,1,Vector2(750,150)]])
	var c: BattleUnit=b.units[0];var ally: BattleUnit=b.units[1];var near: BattleUnit=b.units[2];var far: BattleUnit=b.units[3];b.started=true
	c.current_hp=c.max_hp-300;var hp: float=c.current_hp;var near_hp: float=near.current_hp;var far_hp: float=far.current_hp
	var got: float=CharacterAbility.restore_hp(c,100,ally)
	verify(is_equal_approx(got,70*ally.healing_power) and near.current_hp<near_hp and far.current_hp<far_hp,"저주: an ally's healing is cut by 30% and hurts every enemy, however far")
	near_hp=near.current_hp
	verify(is_equal_approx(CharacterAbility.restore_hp(c,40,c),40*c.healing_power) and near.current_hp<near_hp,"its own healing is whole and hurts the enemies nearby too")
	hp=c.current_hp;var regen: int=int(b.combat_event_counts.get(&"cursed_regen",0))
	c.ability.release_ultimate(c,{},0)
	verify(StatusCatalog.collect(c).any(func(r):return r.key==&"cursed_power"),"저주받은 힘 shows in 상태이상")
	for i in range(61):c.ability.tick(c,1.0/60)
	var want: float=(15+.08*c.combat_stats.magic_damage)*c.healing_power
	verify(int(b.combat_event_counts.get(&"cursed_regen",0))==regen+1 and is_equal_approx(c.current_hp-hp,want),"저주받은 힘: HP 15 + 8% of magic damage a second")
	for i in range(6*60):c.ability.tick(c,1.0/60)
	verify(c.state_value("cursedPowerTime")==0 and int(b.combat_event_counts.get(&"cursed_regen",0))==regen+6,"it lasts 6 s")
	b.free()
## 별바라기 (0.104.0): 별빛 is a starlight shot; 혜성 drops a comet on every ally's spot that lands as
## an area blast and breaks into 6 shards.
func stargazer(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.STARGAZER;var syn: Array=SynergyCatalog.of(k)
	verify(UnitRarity.label(k)=="고급" and syn==[SynergyCatalog.SINGULARITY,SynergyCatalog.BOOM] and "후열" in CharacterCatalog.all()[k].tags,"별바라기: 고급 · 특이점 · 폭발! · 후열")
	verify(UnitStatTable.spec(k,&"basic").tags==[&"explosion",&"projectile",&"light"] and UnitStatTable.spec(k,&"ult").tags==[&"area",&"explosion",&"light"] and UnitStatTable.spec(k,&"shard").tags==[&"projectile",&"light"] and UnitStatTable.spec(k,&"ult").kind==&"magic","별빛 · 혜성 · 조각: 마법, 태그대로")
	var b: BattleManager=duel(tree,[[k,0,Vector2(300,400)],[0,0,Vector2(200,650)],[1,1,Vector2(370,430)],[1,1,Vector2(265,690)],[1,1,Vector2(750,150)]])
	var c: BattleUnit=b.units[0];var near: BattleUnit=b.units[2];var near2: BattleUnit=b.units[3];var far: BattleUnit=b.units[4];b.started=true
	for e in [near,near2,far]:e.combat_stats.luck=0
	var shots: int=b.projectiles.size();c.combat.aim_angle=0;c.ability.release_basic(c)
	verify(b.projectiles.size()==shots+1 and b.projectiles[-1].kind=="starlight","별빛 fires one starlight shot")
	shots=b.projectiles.size();var hp: Array=[near.current_hp,near2.current_hp,far.current_hp]
	c.ability.release_ultimate(c,{},0)
	verify(int(b.combat_event_counts.get(&"comet_fall",0))==2 and near.current_hp==hp[0],"혜성: one comet per ally (itself too), nothing lands at once")
	for i in range(50):c.ability.tick(c,1.0/60)
	verify(int(b.combat_event_counts.get(&"comet_impact",0))==2 and near.current_hp<hp[0] and near2.current_hp<hp[1] and is_equal_approx(far.current_hp,hp[2]),"the comets land on the allies' spots and hurt the enemies there, not the far one")
	verify(b.projectiles.size()-shots==12 and b.projectiles.slice(shots).all(func(p):return p.kind=="starlight"),"each comet breaks into 6 shards")
	b.free()
## 피뢰침 골렘 (0.105.0): 전선 wires the 3 nearest enemies (held until the next basic or death, hurting
## every second); 충격전파 splits 30% of the damage it takes among them; 과부하 blows them up and stuns.
func lightning_rod(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.LIGHTNING_ROD;var syn: Array=SynergyCatalog.of(k)
	verify(UnitRarity.label(k)=="희귀" and syn.has(SynergyCatalog.BOOM) and syn.has(SynergyCatalog.SPARK),"피뢰침 골렘: 희귀 · 폭발! · 짜릿한 힘")
	verify(UnitStatTable.spec(k,&"basic").tags==[&"targeting",&"lightning"] and UnitStatTable.spec(k,&"basic").kind==&"physical" and UnitStatTable.spec(k,&"wire").tags==[&"dot",&"lightning"] and UnitStatTable.spec(k,&"shock").tags==[&"lightning"] and UnitStatTable.spec(k,&"ult").tags==[&"lightning",&"explosion"] and UnitStatTable.spec(k,&"ult").kind==&"magic","전선 · 충격전파 · 과부하: 태그대로")
	var b: BattleManager=duel(tree,[[k,0,Vector2(300,400)],[1,1,Vector2(380,400)],[1,1,Vector2(300,490)],[1,1,Vector2(215,400)],[1,1,Vector2(460,520)]])
	var g: BattleUnit=b.units[0];var es: Array=b.units.slice(1,4);var fourth: BattleUnit=b.units[4];b.started=true
	for e in b.units.slice(1):e.combat_stats.luck=0
	verify(not g.ability.can_ultimate(g,es[0]),"과부하 needs a wired enemy")
	var hp: Array=b.units.map(func(v):return v.current_hp)
	g.ability.release_basic(g)
	var held: Array=g.ability.wired(g)
	verify(held.size()==3 and es.all(func(e):return e in held and e.current_hp<hp[1]) and not fourth in held,"전선 wires and hits the 3 nearest enemies only")
	verify(es.all(func(e):return StatusCatalog.collect(e).any(func(r):return r.key==&"wired")) and not StatusCatalog.collect(fourth).any(func(r):return r.key==&"wired"),"전선 shows in 상태이상")
	var before: Array=es.map(func(e):return e.current_hp)
	for i in range(61):g.ability.tick(g,1.0/60)
	verify(int(b.combat_event_counts.get(&"wire_zap",0))==3 and range(3).all(func(i):return es[i].current_hp<before[i]),"wired enemies take damage every second")
	before=es.map(func(e):return e.current_hp)
	g.ability.after_damage(g,fourth,300,{})
	verify(int(b.combat_event_counts.get(&"wire_shock",0))==3 and range(3).all(func(i):return es[i].current_hp<before[i]),"충격전파: the damage it takes runs down the wires")
	verify(g.ability.can_ultimate(g,es[0]),"과부하 is ready with wired enemies")
	g.ability.release_ultimate(g,{},0)
	verify(int(b.combat_event_counts.get(&"overload_blast",0))==3 and es.all(func(e):return not e.alive or e.stun_remaining>0),"과부하 blows up and stuns every wired enemy")
	es[0].current_hp=0;es[0].alive=false
	verify(not es[0] in g.ability.wired(g) and g.ability.wired(g).size()==es.filter(func(e):return e.alive).size(),"a fallen enemy drops its wire")
	b.free()
## 폭풍의 기사 (0.106.0): 거센 바람 slows the enemies, speeds it by wind damage % and adds damage by how
## much faster it is; 잔혹한 바람 storms the thickest cluster, pulls and stuns, then flies a frozen crescent.
func storm_knight(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.STORM_KNIGHT;var syn: Array=SynergyCatalog.of(k)
	verify(UnitRarity.label(k)=="전설" and syn==[SynergyCatalog.GLADIATOR,SynergyCatalog.STORM,SynergyCatalog.FOCUS],"폭풍의 기사: 전설 · 용병단 · 기류 · 집중")
	verify(UnitStatTable.spec(k,&"basic").tags==[&"melee",&"wind"] and UnitStatTable.spec(k,&"basic").kind==&"physical" and UnitStatTable.spec(k,&"ult").tags==[&"vortex",&"wind",&"ice",&"area"] and UnitStatTable.spec(k,&"ult").kind==&"magic" and UnitStatTable.spec(k,&"slash").tags==[&"ice",&"wind",&"area"] and UnitStatTable.spec(k,&"slash").kind==&"physical","북풍의 검 · 폭풍 · 검기: 태그대로")
	var b: BattleManager=duel(tree,[[k,0,Vector2(150,400)],[2,1,Vector2(500,380)],[2,1,Vector2(560,470)],[2,1,Vector2(450,480)],[2,1,Vector2(700,120)],[1,0,Vector2(150,600)]])
	var s: BattleUnit=b.units[0];var es: Array=b.units.slice(1,4);var lone: BattleUnit=b.units[4];var ally: BattleUnit=b.units[5];b.started=true
	for e in b.units.slice(1,5):e.combat_stats.luck=0;e.combat_stats.max_hp=3000;e.current_hp=3000
	verify(is_equal_approx(es[0].move_speed,es[0].base_move_speed*.85) and is_equal_approx(ally.move_speed,ally.base_move_speed) and StatusCatalog.collect(es[0]).any(func(r):return r.key==&"gale"),"거센 바람 slows the enemies, not its own side")
	s.combat_stats.flat[&"wind"]=30.0
	verify(is_equal_approx(s.ability.movement_rate(s),1.3),"바람 +30 speeds it up by 30%")
	var want: float=clampf(s.ability.speed_of(s)/s.ability.speed_of(es[0])-1,0,1)
	verify(want>0 and is_equal_approx(s.ability.outgoing_factor(s,es[0],{}),1+want),"its hits grow by how much faster it is")
	var hp: Array=b.units.map(func(v):return v.current_hp)
	var cast: Dictionary={}
	verify(not s.ability.release_ultimate(s,cast,0) and cast.has("storm"),"잔혹한 바람 opens with the storm")
	var c: Vector2=CharacterPersistence.vector(cast.storm)
	verify(c.distance_to(Vector2(500,400))<120 and int(b.combat_event_counts.get(&"cruel_storm",0))==1,"the storm lands on the thickest cluster")
	verify(es.all(func(e):return e.current_hp<hp[e.battle_id-1] and e.stun_remaining>0) and is_equal_approx(lone.current_hp,hp[4]) and lone.stun_remaining==0,"it hurts and stuns the cluster, not the lone enemy")
	verify(es.all(func(e):return e.position.distance_to(c)<60),"it pulls them to the centre")
	var shots: int=b.projectiles.size()
	verify(not s.ability.release_ultimate(s,cast,.3),"the crescent waits a moment")
	verify(s.ability.release_ultimate(s,cast,.4) and b.projectiles.size()==shots+1 and b.projectiles[-1].kind=="frostCrescent" and b.projectiles[-1].piercing,"then the frozen crescent flies")
	b.free()
## 죄수 사냥꾼 (0.109.0): the blade boomerang flies out and back; 칼날상처 bursts at 4; 죄수 표식.
func prison_hunter(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.PRISON_HUNTER;var syn: Array=SynergyCatalog.of(k)
	verify(UnitRarity.label(k)=="영웅" and syn.size()==3 and SynergyCatalog.LIGHT in syn and SynergyCatalog.EXECUTOR in syn and SynergyCatalog.ARCHER in syn and k in WeaponDrop.HOLDERS,"죄수 사냥꾼: 영웅 · 환상 · 집행자 · 사수 · holds a weapon")
	verify(UnitStatTable.spec(k,&"basic").tags==[&"vortex",&"area",&"projectile",&"bleed"] and UnitStatTable.spec(k,&"wound").tags==[&"bleed"],"basic: physical · 소용돌이 · 범위 · 투사체 · 출혈")
	var b: BattleManager=duel(tree,[[k,0,Vector2(150,400)],[2,1,Vector2(700,380)]])
	var s: BattleUnit=b.units[0];var e: BattleUnit=b.units[1];b.started=true
	e.combat_stats.luck=0;e.combat_stats.max_hp=5000;e.current_hp=5000;s.combat.cooldown=999;e.combat.cooldown=999
	s.combat.aim_angle=PI*.5;s.ability.release_basic(s)
	var p: BattleProjectile=b.projectiles[-1]
	verify(p.kind=="bladeBoomerang" and p.piercing and p.metadata.phase=="out","the boomerang flies out, piercing")
	step(b,.75)
	verify(p.live and p.metadata.phase=="back" and p.velocity.dot(s.position-p.position)>0,"after its range it turns back to the thrower")
	step(b,1.5)
	verify(not b.projectiles.has(p),"and is caught on the way back")
	var hp: float=e.current_hp
	for i in range(3):s.ability.wound(s,e,1)
	verify(int(e.state_value("bladeWounds"))==3 and is_equal_approx(e.current_hp,hp),"칼날상처 stacks")
	s.ability.wound(s,e,2)
	verify(int(e.state_value("bladeWounds"))==1 and e.current_hp<hp and int(e.state_value("bleedStacks"))>=4 and int(b.combat_event_counts.get(&"blade_wound_burst",0))==1,"at 4 they burst: extra hit and bleed 4; the rest stays")
	verify(s.ability.release_ultimate(s,{},0) and e.state_value("prisonMarkUntil")>b.clock.elapsed+7 and StatusCatalog.collect(e).any(func(r):return r.key==&"prison_mark"),"죄수 표식 on the enemies in the wave")
	hp=e.current_hp;s.ability.wound(s,e,1)
	verify(e.current_hp<hp and int(b.combat_event_counts.get(&"prison_mark_hit",0))==1,"a marked enemy takes an extra hit for each 칼날상처")
	b.free()
## 하운드 로드 (0.109.1): two 사냥개 join; 사냥시간 calls them back, heals, revives and hunts.
func hound_lord(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.HOUND_LORD;var syn: Array=SynergyCatalog.of(k)
	verify(UnitRarity.label(k)=="전설" and syn.size()==3 and SynergyCatalog.MARKSMAN in syn and SynergyCatalog.COMMANDER in syn and SynergyCatalog.EXECUTOR in syn and not CharacterCatalog.HOUND in CharacterCatalog.playable(),"하운드 로드: 전설 · 사냥꾼 · 지휘자 · 집행자; 사냥개 is a summon")
	var b: BattleManager=duel(tree,[[k,0,Vector2(150,400)],[2,1,Vector2(700,300)],[2,1,Vector2(700,500)]])
	b.started=true;var lord: BattleUnit=b.units[0]
	step(b,.1)
	var hounds: Array=b.units.filter(func(v):return v.data.type_id==CharacterCatalog.HOUND)
	verify(hounds.size()==2 and hounds.all(func(h):return h.team==0 and h.stance==CombatStance.RUSH),"two 저돌적 사냥개 join")
	b.units[2].current_hp=b.units[2].max_hp*.3
	verify(hounds[0].ability.choose_target(hounds[0],[b.units[1],b.units[2]])==b.units[2],"they go for the enemy with the least HP")
	hounds[0].receive_damage(99999,null);hounds[1].current_hp=10
	lord.combat_stats.crit_damage=2.2
	verify(lord.ability.release_ultimate(lord,{},0),"사냥시간")
	step(b,.05)
	var now: Array=b.units.filter(func(v):return v.data.type_id==CharacterCatalog.HOUND and v.alive)
	verify(now.size()==2 and now.all(func(h):return h.state_value("huntUntil")>b.clock.elapsed+9),"the fallen 사냥개 is back; both hunt for 10 s")
	verify(hounds[1].ability.movement_rate(hounds[1])>1 and is_equal_approx(hounds[1].combat_stats.crit_damage,2.2),"faster, with the lord's critical damage")
	step(b,1.6)
	verify(hounds[1].current_hp==hounds[1].max_hp,"called back, it is healed in full")
	b.free()
## 게임 종료 단계: from its start every unit loses 1% max HP a second, growing, through shields and 무적.
func endgame_phase(tree: SceneTree) -> void:
	var b: BattleManager=duel(tree,[[4,0,Vector2(150,400)],[4,1,Vector2(700,400)]])
	b.started=true;var a: BattleUnit=b.units[0];var c: BattleUnit=b.units[1]
	for u in b.units:u.stun_remaining=999
	b.endgame_at=b.clock.elapsed+.5
	a.shield_hp=500;a.shield_remaining=99;a.invincible_remaining=99
	var hp_a: float=a.current_hp;var hp_c: float=c.current_hp
	step(b,.4)
	verify(a.current_hp==hp_a and c.current_hp==hp_c,"nothing before 게임 종료 단계")
	step(b,.2)
	verify(is_equal_approx(hp_a-a.current_hp,ceilf(a.max_hp*.01)) and is_equal_approx(hp_c-c.current_hp,ceilf(c.max_hp*.01)) and a.shield_hp==500,"1% of max HP, past shields and 무적")
	var hp2: float=c.current_hp
	step(b,1.0)
	verify(is_equal_approx(hp2-c.current_hp,ceilf(c.max_hp*.0115)) and b.endgame_ticks==2,"it grows every second")
	step(b,40)
	verify(not a.alive and not c.alive,"in time everyone falls")
	b.free()
	var cs:=CustomBattleScreen.new();tree.root.add_child(cs)
	cs.setup.add(4,1,Vector2(200,400));cs.setup.add(4,2,Vector2(600,400))
	cs.start_battle();cs.battle.set_physics_process(false)
	cs._force_endgame();cs.battle.simulate(1.0/60);cs._process(0)
	verify(EndgamePhase.active(cs.battle) and cs.battle.endgame_ticks==1 and cs.endgame_button.disabled,"커스텀 전투: the 종료 단계 button starts it at once")
	cs.queue_free()
## 소서러: 응축 마나 brings two 마나 소환수 that shoot at its attack speed, then dive and burst.
func sorcerer(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.SORCERER;var syn: Array=SynergyCatalog.of(k)
	verify(UnitRarity.label(k)=="영웅" and syn.size()==3 and SynergyCatalog.ECHO in syn and SynergyCatalog.COMMANDER in syn and SynergyCatalog.DESTROY in syn and not CharacterCatalog.MANA_FAMILIAR in CharacterCatalog.playable(),"소서러: 영웅 · 메아리 · 지휘자 · 파괴; 마나 소환수 is a summon")
	verify(UnitStatTable.spec(k,&"basic").tags.has(&"light") and UnitStatTable.spec(k,&"basic").tags.has(&"projectile") and CharacterCatalog.damage_kind(k)==&"magic","마나탄: magic · projectile · light")
	var b: BattleManager=duel(tree,[[k,0,Vector2(150,400)],[0,1,Vector2(500,400)],[0,1,Vector2(900,100)]])
	b.started=true;var s: BattleUnit=b.units[0];var near: BattleUnit=b.units[1]
	for e in [b.units[1],b.units[2]]:e.stun_remaining=999
	s.combat_stats.flat[&"area"]=100.0
	verify(s.ability.release_ultimate(s,{},0),"응축 마나")
	step(b,.05)
	var fam: Array=b.units.filter(func(v):return v.data.type_id==CharacterCatalog.MANA_FAMILIAR and v.alive)
	verify(fam.size()==2 and fam.all(func(f):return f.team==0 and is_equal_approx(float(f.combat_stats.flat.get(&"area",0)),60)),"two 마나 소환수 with 60% of its 범위 피해")
	var f: BattleUnit=fam[0]
	verify(absf(f.max_hp-roundf(s.max_hp*1.05))<=1,"마나 소환수 HP: 105% of the sorcerer's (%d / %d)"%[f.max_hp,s.max_hp])
	verify(is_equal_approx(f.ability.attack_rate(f)*EquipmentCombatEffects.attack_speed(f),s.ability.attack_rate(s)*EquipmentCombatEffects.attack_speed(s)),"its attack speed is the sorcerer's")
	for i in range(5):f.ability.release_basic(f)
	verify(f.state_value("manaDive")>0,"after five shots it dives")
	var hp: float=near.current_hp
	step(b,1.0)
	verify(not f.alive and near.current_hp<hp,"it bursts on the nearest enemy and is gone")
	b.free()
## 보이드 노바: 소실점 on the nearest enemy, +5% damage taken, waves on its own side, passed on at death; 확산 marks and stuns two.
func void_nova(tree: SceneTree) -> void:
	var k: int=CharacterCatalog.VOID_NOVA;var syn: Array=SynergyCatalog.of(k)
	verify(UnitRarity.label(k)=="전설" and syn.size()==3 and SynergyCatalog.SINGULARITY in syn and SynergyCatalog.MIST in syn and SynergyCatalog.ARCANE in syn,"보이드 노바: 전설 · 특이점 · 녹빛 안개 · 비전")
	var b: BattleManager=duel(tree,[[k,0,Vector2(150,400)],[0,1,Vector2(500,400)],[0,1,Vector2(560,420)],[0,1,Vector2(900,100)]])
	b.started=true;var nova: BattleUnit=b.units[0];var a: BattleUnit=b.units[1];var c: BattleUnit=b.units[2];var far: BattleUnit=b.units[3]
	nova.ability.passive_tick(nova,.01)
	verify(a.state_value("voidStacks")==1 and c.state_value("voidStacks")==0,"소실점 goes to the nearest enemy")
	var base: float=CombatRules.taken(c)
	verify(is_equal_approx(CombatRules.taken(a),base*1.05),"a holder takes 5% more damage")
	var hp_a: float=a.current_hp;var hp_c: float=c.current_hp;var hp_n: float=nova.current_hp
	a.set_state("voidPulse",.01);nova.ability.passive_tick(nova,.02)
	verify(c.current_hp<hp_c and a.current_hp<hp_a and hp_c-c.current_hp>hp_a-a.current_hp and nova.current_hp==hp_n and c.state_value("poisonStacks")>=1,"치명적인 파동 hits the holder's side (the holder at half) and poisons")
	a.receive_damage(99999,null);nova.ability.passive_tick(nova,.01)
	verify(c.state_value("voidStacks")==1 and a.state_value("voidStacks")==0,"소실점 passes to the enemy nearest the fallen holder")
	verify(nova.ability.release_ultimate(nova,{},0),"확산")
	verify(far.state_value("voidStacks")==1 and c.state_value("voidStacks")==2 and far.stun_remaining>=2.9,"확산 picks enemies without 소실점 first and stuns them")
	b.free()
## 멀티 대전 (단계 1, 봇): rooms → 전투 준비 → battle → the loser's HP, the winner's reward → next round.
func multi_match(tree: SceneTree) -> void:
	multi_view_team(tree)
	var m:=MultiMatch.new(11);m.bot=MultiBot.new()
	var p0: RunState=m.players[0].guild.state;var p1: RunState=m.players[1].guild.state
	var cheap: bool=m.players.all(func(c):return c.guild.all_members().size()==2 and c.guild.all_members().all(func(x):return CharacterCatalog.all()[x.unit_type_id].recruit_tokens==1))
	verify(cheap and p0.gold==1200 and p0.tokens==5 and p0.player_hp==100 and m.round_no==1,"멀티: tower start resources, two random 1-token units")
	var events: Array=m.players.map(func(c):return c.guild.state.tower.map.get_room("0:2").event_type)
	verify(m.players[0].guild.state.tower.map.floors[0].room_ids.size()==5 and events[0]==events[1] and m.players[0].guild.state.tower.map.get_room("0:4").event_type==&"tokenShop","five rooms; both players get the same event")
	verify(m.players[0].select_room("0:0")==TowerNavigationPolicy.Code.OK and m.players[0].return_map(),"the rooms can be used")
	var cs: TowerContentService=m.players[0].content;m.players[0].select_room("0:3")
	verify(not m.players[0].content_action(&"rest",{"choice":&"player"}).ok and cs.rest_revive_limit()==5 and cs.rest_revive_hp()==.5 and cs.rest_heal()==.6 and cs.token_offer(&"heal").tokens==3 and cs.token_heal()==.4 and cs.token_offer(&"revive").tokens==2 and cs.token_revive_hp()==.6,"멀티: no player-HP rest; revive 5 at 50%, heal 60%; token shop heal 3 / 40%, revive 2 / 60%")
	m.players[0].return_map()
	m.bot.act(m);verify(m.ready[1] and m.phase==MultiMatch.Phase.ROOMS,"the bot is ready; the rooms wait for the player")
	var shop_event: EventState=m.players[1].guild.state.tower.map.get_room("0:4").event
	var random_event: EventState=m.players[1].guild.state.tower.map.get_room("0:2").event
	verify(shop_event!=null and shop_event.resolved and (events[1] in [&"prediction",&"arena"] or random_event.resolved) and p1.gold<GrowthRules.pack_cost(m.players[1].guild.all_members().map(func(x):return x.level).min())+MultiBot.GOLD_RESERVE,"the bot takes its events and spends its gold on levels")
	var rich:=MultiMatch.new(12);var rp: RunState=rich.players[1].guild.state;rp.gold=9000
	for i in range(3):rich.players[1].guild.create_member(0)
	MultiBot.new().act(rich);verify(rp.sortie_level==1 and rich.players[1].guild.living_members().any(func(x):return x.level>1),"a bot with more units than slots raises its sortie and levels its units")
	m.rooms_ready(0);verify(m.phase==MultiMatch.Phase.PREP and m.ready[1] and not m.formations[1].is_empty(),"both ready: 전투 준비, the bot has deployed")
	m.submit(0,[]);verify(m.phase==MultiMatch.Phase.BATTLE and m.formations[0].size()==m.players[0].guild.living_members().size(),"확정 with nothing placed deploys every unit")
	var b:=BattleManager.new();b.auto_start=false;tree.root.add_child(b);b.set_physics_process(false)
	verify(m.launch(b,99) and b.units.filter(func(u):return u.team==1).all(func(u):return u.position.x>400),"the battle starts; the opponent stands mirrored on the right")
	verify(b.endgame_at==70.0,"멀티 battles reach 게임 종료 단계 at 1:10")
	verify(p0.last_formation.entries.size()==m.formations[0].size() and p1.last_formation.entries[0].position==m.formations[1][0].position,"the deployment is kept for the next round")
	step(b,180)
	verify(b.finished and m.phase in [MultiMatch.Phase.RESULT,MultiMatch.Phase.OVER],"the battle settles the round")
	var paid: float=1.7 if m.hp_lost[0]>0 else 1.0
	verify(m.phase==MultiMatch.Phase.OVER or m.round_pay[0]==Vector2i(roundi(MultiMatch.ROUND_GOLD*paid),roundi(5*paid)),"the result pays the next round's 800 G and 5 tokens at once (x1.7 after a loss)")
	var loser: int=1-m.last_winner if m.last_winner>=0 else 0
	var left: int=b.units.filter(func(u):return u.alive and u.team!=loser and not u.source_member_id.is_empty()).size() if m.last_winner>=0 else 0
	var kept: bool=b.units.filter(func(u):return not u.source_member_id.is_empty()).all(func(u):return is_equal_approx(m.players[u.team].guild.get_member(u.source_member_id).current_hp,clampf(u.current_hp,0,u.max_hp)))
	var cut: float=MultiMatch.BOT_LOSS if m.last_winner>=0 and m.is_bot(m.last_winner) else 1.0
	verify(is_equal_approx(m.players[loser].guild.state.player_hp,100-roundf((15+left)*cut)) and m.hp_lost[loser]==roundi((15+left)*cut) and kept,"the loser loses 15 HP and 1 per enemy unit alive (half to a bot); units keep their battle HP")
	verify(m.last_winner<0 or m.rewards[m.last_winner].is_empty(),"the winner gets no reward")
	var lp: RunState=m.players[loser].guild.state
	verify(m.rewards[loser].size()==4 and not m.rewards[loser].any(func(r):return String(r).begins_with("heal:")),"the loser picks from 4 rewards, none of player HP")
	var gold: int=lp.gold
	verify(m.reroll_reward(loser) and lp.gold==gold-100 and m.reroll_cost(loser)==250,"reward reroll 100 G, then 250 G")
	verify(not m.pick_reward(loser,m.rewards[loser][0]).is_empty() and m.rewards[loser].is_empty(),"reward taken")
	var purse: Array=[p0.gold,p0.tokens,p0.roster_level,p0.odds_level*100000+p0.odds_progress]
	verify(m.round_no==1 and p0.odds_level==0 and p0.odds_progress==200,"round 1 fills the 모집 강화 gauge with 200 G")
	m.next_ready(0);verify(p0.gold==purse[0]+MultiMatch.interest(purse[0]) and p0.tokens==purse[1] and p0.roster_level==purse[2] and m.round_no==2 and p0.odds_level==1 and p0.odds_progress==200,"a new round pays only 이자; roster stays, the gauge gets 400 G (Lv.2, 200 over)")
	var early: Dictionary=ItemRewards.run_odds(p0,0);var late: Dictionary=ItemRewards.run_odds(p0,12)
	verify(is_equal_approx(float(early.ancient),1) and is_equal_approx(float(ItemRewards.run_odds(p0,2).ancient),3) and is_equal_approx(float(late.ancient),12) and not ItemRewards.run_odds(RunState.new(),12).has(&"ancient"),"멀티: its own table, 고대 1% at round 1, 3% at 3, 12% from 9; not in the tower")
	verify(ItemTuning.MULTI_ODDS.all(func(r):return is_equal_approx(r.values().reduce(func(a,v):return a+float(v),0.0),100)),"멀티 odds rows add up to 100%")
	var rolled:=RandomNumberGenerator.new();rolled.seed=3
	verify(ItemRewards.roll(rolled,{&"ancient":100.0},1)[0] in ItemCatalog.ANCIENT and ClearRewards.roll(rolled,p0,{&"ancient":100.0},8).all(func(r):return ClearRewards.valid(r)),"고대 rolls as items; amount rewards fall back to 전설")
	verify(m.phase==MultiMatch.Phase.ROOMS and m.round_no==2 and m.players[0].guild.state.tower.map.floors.size()==2,"round 2: new rooms")
	b.free()
	for x in p0.guild_members.values():x.current_hp=0
	m.players[0].select_room("1:3");m.players[0].content_action(&"rest",{"choice":&"revive","members":p0.guild_members.keys().slice(0,5)});m.players[0].return_map()
	verify(not m.players[0].guild.living_members().is_empty() and m.players[0].guild.living_members().all(func(x):return is_equal_approx(x.current_hp,m.players[0].guild.member_max_hp(x)*.5)),"everyone dead: the rest still revives them at 50%")
	m.advance(151);verify(m.phase==MultiMatch.Phase.PREP,"2:30 in the rooms: 전투 준비 by itself")
	m.advance(121);verify(m.phase==MultiMatch.Phase.BATTLE and not m.formations[0].is_empty(),"2:00 in 전투 준비: the battle starts with units placed")
	p0.player_hp=5;var r:=BattleResult.new();r.end_reason=BattleEndReason.Value.DEFEAT;r.winner_team=1;m.settle(r)
	verify(m.phase==MultiMatch.Phase.OVER and m.winner==1,"0 HP: the match is lost")
	var n:=MultiMatch.new(12);n.players[1].guild.state.guild_members.clear();n.rooms_ready(0);n.rooms_ready(1)
	verify(n.phase==MultiMatch.Phase.PREP and not n.out[1],"no unit to deploy: still in the match (전투 준비)")
	n.submit(0,[]);n.submit(1,[])
	var nb:=BattleManager.new();nb.auto_start=false;tree.root.add_child(nb);nb.set_physics_process(false)
	verify(n.phase==MultiMatch.Phase.BATTLE and n.formations[1].is_empty() and n.launch(nb,n.battle_seed),"…the battle starts with nobody on its side")
	var hp_before: float=n.players[1].guild.state.player_hp
	step(nb,BattleManager.EMPTY_SIDE_HOLD*.5);verify(not nb.finished,"…it is shown for a moment")
	step(nb,BattleManager.EMPTY_SIDE_HOLD+.2)
	verify(nb.finished and nb.result.winner_team==0 and n.players[1].guild.state.player_hp<hp_before,"…then it is lost: 패배 and HP lost")
	nb.free()
	# Over the network: the host runs the phases, the guest follows them.
	var host:=MultiMatch.new(21);host.remote=1;var guest:=MultiMatch.new(21);guest.follower=true;guest.local=1
	var out: Array=[];guest.sent.connect(func(msg):out.append(msg))
	verify(host.snapshot(1).hash()==guest.snapshot(1).hash() and host.players[0].guild.state.tower.map.get_room("0:2").event_type==guest.players[0].guild.state.tower.map.get_room("0:2").event_type,"멀티 네트워크: one seed, the same start and event on both phones")
	guest.rooms_ready(1);verify(guest.phase==MultiMatch.Phase.ROOMS and out[-1].t=="rooms_ready","the guest's 전투 준비 goes to the host")
	verify(host.load_state(1,JSON.parse_string(JSON.stringify(guest.snapshot(1),"",false,true))),"the guest's run loads on the host")
	host.rooms_ready(1);host.rooms_ready(0);guest.follow({"t":"prep","time":120.0})
	verify(host.phase==MultiMatch.Phase.PREP and guest.phase==MultiMatch.Phase.PREP,"both phones in 전투 준비")
	host.submit(0,[]);host.advance(121);verify(host.phase==MultiMatch.Phase.PREP,"the host waits past 2:00 for the other phone")
	guest.advance(121);verify(out[-1].t=="submit" and not out[-1].formation.is_empty(),"the guest's deployment goes in at its own 2:00")
	host.submit(1,MultiNet.decode(MultiNet.encode(out[-1].formation)));verify(host.phase==MultiMatch.Phase.BATTLE,"both deployed: the host's battle")
	guest.follow({"t":"battle","seed":host.battle_seed,"formations":host.formations});verify(guest.phase==MultiMatch.Phase.BATTLE and guest.battle_seed==host.battle_seed,"the guest replays it from the host's seed")
	var won:=BattleResult.new();won.end_reason=BattleEndReason.Value.VICTORY;won.winner_team=0;guest.settle(won)
	verify(guest.phase==MultiMatch.Phase.BATTLE,"the guest's own replay does not settle the round")
	var hurt: GuildMemberState=guest.players[1].guild.living_members()[0]
	guest.follow({"t":"result","results":JSON.parse_string(JSON.stringify([{"winner":1,"units":[{},{hurt.member_id:{"member_id":hurt.member_id,"unit_type_id":hurt.unit_type_id,"current_hp":7.0,"ultimate_gauge":0.0,"transcendence_gauge":0.0,"character_specific_state":{}}}]}]))})
	verify(guest.phase==MultiMatch.Phase.RESULT and guest.players[0].guild.state.player_hp==84 and hurt.current_hp==7.0 and guest.rewards[1].is_empty() and not guest.rewards[0].is_empty(),"the host's result settles it: the host lost (15 + 1 unit left) and picks a reward, the guest (the winner) none, the units' HP comes along")
## 멀티 대전 turning points (0.114.46): both players' hands, 30 s, no special strategies; the bot
## plays its cards; over the network the host's log of both players' plays is what the guest repeats.
## Each side's synergies come from its own guild and pay after the battle.
func multi_turning(tree: SceneTree) -> void:
	# Different game versions do not play together (each phone runs the battle itself).
	var net:=MultiNet.new();var why: Array=[]
	net.ended.connect(func(r):why.append(r))
	net.seat=1
	net._received({"t":"roster","roster":[{"seat":0,"name":"a","icon":-1}],"v":MultiNet.version()})
	net._received({"t":"roster","roster":[],"v":"0.0.1"})
	net._received({"t":"roster","roster":[]})
	verify(why.size()==2 and why[0].contains("버전"),"멀티: a room from another (or an older) version is left")
	net.free()
	var host_net:=MultiNet.new();host_net.seat=0;host_net.roster=[MultiNet.me_entry(0)]
	host_net._received({"t":"hello","s":1,"name":"b","icon":-1,"v":"0.0.1"})
	host_net._received({"t":"hello","s":2,"name":"c","icon":-1,"v":MultiNet.version()})
	verify(host_net.roster.size()==2 and int(host_net.roster[1].seat)==2,"멀티: the host lets in only phones on its version")
	verify(host_net.add_bot() and host_net.add_bot() and not host_net.add_bot() and host_net.roster.size()==4,"멀티: 봇 추가 up to four players")
	host_net.remove_bot(3);verify(host_net.roster.size()==3 and host_net.bots()==1,"멀티: a bot can be taken out")
	host_net.free()
	var m:=MultiMatch.new(31);m.bot=MultiBot.new()
	var p0: RunState=m.players[0].guild.state;var p1: RunState=m.players[1].guild.state
	verify(not p0.strategy_cards.any(func(c):return c.kind==&"disrupt") and StrategyCardCatalog.banned(p0).size()==10 and StrategyCardCatalog.banned(RunState.new())==[&"counter",&"mimic"],"멀티: no plan-removal card (start cards, and none can be rolled)")
	var rolled: Array=[];var r:=RandomNumberGenerator.new();r.seed=3
	for i in range(300):rolled.append(StrategyCardCatalog.roll(r,StrategyCardCatalog.banned(p0)))
	verify(not rolled.any(func(k):return k in [&"disrupt",&"block",&"seal"]),"멀티: rolls never give 특수전략 제거 cards")
	# Player 1: a 크리스마스 guild.
	p1.guild_members.clear()
	var santa: Array=SynergyCatalog.units_of(SynergyCatalog.CHRISTMAS)
	for i in range(int(SynergyCatalog.steps(SynergyCatalog.CHRISTMAS)[0])):m.players[1].guild.create_member(santa[i%santa.size()])
	m.rooms_ready(0);m.bot.act(m)
	var shield: StrategyCardInstance=p0.give_strategy_card(&"shield")
	m.submit(0,[]);p0.card_loadout.assign([shield.card_id])
	var b:=BattleManager.new();b.auto_start=false;tree.root.add_child(b);b.set_physics_process(false)
	verify(m.launch(b,7) and b.turning!=null and b.turning.pvp and b.turning.team==0 and b.turning.rival.team==1 and not p1.card_loadout.is_empty(),"turning points for both players; the bot takes its cards in")
	for u in b.units:
		if u.team==0:u.combat_stats.max_hp*=5;u.current_hp*=5 # sturdy, so the battle lasts until the turning point
	verify(b.synergy_tiers.get(1,{}).has(SynergyCatalog.CHRISTMAS),"the other player's synergies are on")
	var frames: int=0
	while not b.turning.is_paused() and frames<60*40 and not b.finished:b.simulate(1.0/60);frames+=1
	var t: TurningPointManager=b.turning
	verify(t.is_paused() and t.rival.is_paused() and t.current.remaining_real_time<=30.0 and t.current.remaining_real_time>27 and t.current.enemy_plans.is_empty(),"a turning point: both hands, 30 s, no special strategies")
	verify(t.log.any(func(e):return int(e.team)==1),"the bot played its cards")
	var mine=b.units.filter(func(u):return u.alive and u.team==0)[0];var theirs=b.units.filter(func(u):return u.alive and u.team==1)[0]
	verify(t.play(shield.card_id,theirs.actor_id()).code==StrategyCardExecutor.Code.INVALID_TARGET and t.play(shield.card_id,mine.actor_id()).code==StrategyCardExecutor.Code.OK and mine.shield_hp>0,"a card on the player's own unit, not the other player's")
	verify(t.press_resume() and not b.clock.is_turning_paused(),"전투 재개: the bot is ready, the battle goes on")
	# The guest's view: its own side (team 1) in blue, the picture mirrored.
	var blue: Color=mine.team_color();b.view_team=1
	var cam:=ArenaCameraController.new();cam.mirror=true
	verify(theirs.team_color()==blue and mine.team_color()!=blue and is_equal_approx((cam.transform()*Vector2(100,0)).x,cam.view-100),"멀티 guest: own side blue, mirrored on the left")
	b.view_team=0
	step(b,200)
	verify(b.finished and m.synergy_notes[1].size()>=1,"after the battle the other player's 크리스마스 gift comes too")
	b.free()
	# Over the network: both phones play the same battle and the same turning point.
	var host:=MultiMatch.new(42);host.remote=1;var guest:=MultiMatch.new(42);guest.follower=true;guest.local=1
	var to_guest: Array=[];var to_host: Array=[]
	host.turning_sent.connect(func(msg):to_guest.append(JSON.parse_string(JSON.stringify(msg,"",false,true))))
	guest.turning_sent.connect(func(msg):to_host.append(JSON.parse_string(JSON.stringify(msg,"",false,true))))
	host.rooms_ready(0);host.rooms_ready(1);guest.follow({"t":"prep","time":120.0})
	var f1: Array=guest.auto_formation(1);host.submit(0,[]);host.submit(1,f1)
	guest.follow({"t":"battle","seed":host.battle_seed,"formations":host.formations})
	var cards: Array=[]
	for g in [host,guest]:
		var row: Array=[]
		for i in range(2):var card: StrategyCardInstance=g.players[i].guild.state.give_strategy_card(&"shield");g.players[i].guild.state.card_loadout.assign([card.card_id]);row.append(card.card_id)
		cards.append(row)
	var hb:=BattleManager.new();hb.auto_start=false;tree.root.add_child(hb);hb.set_physics_process(false)
	var gb:=BattleManager.new();gb.auto_start=false;tree.root.add_child(gb);gb.set_physics_process(false)
	verify(host.launch(hb,host.battle_seed) and guest.launch(gb,guest.battle_seed) and hb.turning.team==0 and gb.turning.team==1 and gb.turning.follower and hb.turning.remote,"each phone drives its own player's hand")
	# Sturdy units on both phones alike, so the battle lasts to the turning point.
	for tb in [hb,gb]:
		for tu in tb.units:tu.max_hp=5000;tu.current_hp=5000
	var both: Callable=func(frames_left: int, until: Callable):
		while frames_left>0 and not until.call():
			hb.simulate(1.0/60);gb.simulate(1.0/60);frames_left-=1
			for msg in to_host:host.turning_message(msg)
			to_host.clear()
			for msg in to_guest:guest.turning_message(msg)
			to_guest.clear()
	# The guest's replay keeps step with the host's clock: whole extra steps when behind, none when ahead.
	var paced: Array=[]
	for ahead in [1.0,-1.0,0.0]:guest.host_clock=[guest.round_no,gb.clock.elapsed+ahead,false,Time.get_ticks_usec()];paced.append(guest.pace_steps())
	guest.host_clock=[]
	verify(paced==[4,0,1] and gb.pacer.is_valid() and not hb.pacer.is_valid(),"the guest catches up (4 steps) / waits (0) / runs on (1)")
	both.call(60*40,func():return hb.turning.is_paused() and gb.turning.is_paused())
	verify(hb.turning.is_paused() and gb.turning.is_paused() and hb.clock.elapsed==gb.clock.elapsed,"both phones stop at the same moment")
	var g_unit=gb.units.filter(func(u):return u.alive and u.team==1)[0];var h_unit=hb.units.filter(func(u):return u.alive and u.team==0)[0]
	verify(gb.turning.play(cards[1][1],g_unit.actor_id()).code==StrategyCardExecutor.Code.OK and g_unit.shield_hp<=0 and gb.turning.sent_cards.has(cards[1][1]),"the guest's card goes to the host (it takes effect on resume)")
	verify(hb.turning.play(cards[0][0],h_unit.actor_id()).code==StrategyCardExecutor.Code.OK,"the host plays its card")
	both.call(2,func():return false)
	verify(hb.find_actor(g_unit.actor_id()).shield_hp>0 and hb.turning.log.size()==2,"the host applies the guest's card")
	verify(gb.turning.is_paused() and g_unit.shield_hp>0 and gb.find_actor(h_unit.actor_id()).shield_hp>0 and gb.turning.relayed==2,"…and the guest sees both cards at once, before the resume")
	# A guest stance waits for the host's word (a change the host never got must not happen here).
	var was: StringName=g_unit.stance;var rush: StringName=CombatStance.RUSH if was!=CombatStance.RUSH else CombatStance.CAUTIOUS
	verify(gb.turning.change_stance(g_unit.source_member_id,rush) and g_unit.stance==was and gb.turning.shown_stance(g_unit)==rush,"the guest's stance goes to the host first (shown at once)")
	both.call(2,func():return false)
	verify(g_unit.stance==rush and hb.find_actor(g_unit.actor_id()).stance==rush,"…and changes on both phones once the host has it")
	gb.turning.press_resume();both.call(2,func():return false)
	verify(hb.turning.is_paused() and hb.turning.ready_sides.has(1),"the host waits for its own 전투 재개")
	hb.turning.press_resume();both.call(3,func():return false)
	verify(not hb.clock.is_turning_paused() and not gb.clock.is_turning_paused() and g_unit.shield_hp>0 and gb.find_actor(h_unit.actor_id()).shield_hp>0,"both resume with both cards applied")
	# The guest resumed a frame later (the host's log came after that frame): each runs to its end.
	step(hb,120);step(gb,120)
	# A long fight (two 무 tanks) reaches the next turning point: both resume it and run on.
	for k in range(4):
		if hb.finished and gb.finished:break
		both.call(60*60,func():return hb.turning.is_paused() and gb.turning.is_paused())
		gb.turning.press_resume();hb.turning.press_resume();both.call(3,func():return false)
		both.call(60*120,func():return (hb.finished and gb.finished) or (hb.turning.is_paused() and gb.turning.is_paused()))
	var same: bool=hb.finished and gb.finished and hb.units.size()==gb.units.size()
	for i in range(mini(hb.units.size(),gb.units.size())):same=same and is_equal_approx(hb.units[i].current_hp,gb.units[i].current_hp)
	verify(same and hb.clock.elapsed==gb.clock.elapsed,"the two phones' battles stay the same")
	hb.free();gb.free()
## 무력 (0.107.0): every ally's physical damage grows; 무력 units grow more.
func might(tree: SceneTree) -> void:
	var d: Dictionary=SynergyCatalog.DEFS[SynergyCatalog.MIGHT]
	verify(d.steps==[2,4,6] and d.ally==[.22,.45,1.3] and d.own==[.30,.70,2.1] and SynergyCatalog.of(14)==[SynergyCatalog.GLADIATOR,SynergyCatalog.ECHO,SynergyCatalog.BLADE],"무력: 2/4/6 · 10/25/80% · 무력 15/40/140%")
	var b: BattleManager=duel(tree,[[0,0,Vector2(150,300)],[7,0,Vector2(150,500)],[2,0,Vector2(150,650)],[1,1,Vector2(650,400)]])
	b.synergy_tiers[0]={SynergyCatalog.MIGHT:1}
	var phys: Dictionary={"kind":&"physical","tags":[&"melee"]};var mag: Dictionary={"kind":&"magic","tags":[]}
	verify(is_equal_approx(SynergyCatalog.flat_points(b.units[0],phys).y,15) and is_equal_approx(SynergyCatalog.flat_points(b.units[2],phys).y,11) and is_equal_approx(SynergyCatalog.flat_points(b.units[0],mag).y,0),"무력 (2): physical +10%, 무력 units +15%, magic untouched")
	b.free()
## 가위바위보 마스터: 행운 x 60% more round-win chance (enough 행운 wins every round).
func rps_luck(tree: SceneTree) -> void:
	var b:=duel(tree,[[8,0,Vector2(300,600)],[0,1,Vector2(300,200)]])
	var m: BattleUnit=b.units[0];var t: BattleUnit=b.units[1]
	verify(is_equal_approx(CharacterLifecycle.duel_luck(m),m.combat_stats.luck*.006),"rps luck bonus is 60% of 행운")
	m.combat_stats.luck=200;var wins:=0
	for i in range(6):
		t.current_hp=t.max_hp;m.stun_remaining=0;t.stun_remaining=0
		if not CharacterLifecycle.begin_duel(m,t):continue
		var d: Dictionary=m.duel;CharacterLifecycle.advance_duel(m,1.8)
		if (int(d.ms)-int(d.ts)+3)%3==1:wins+=1
		CharacterLifecycle.cancel_duel(m)
	verify(wins==6,"rps master with high 행운 wins every round (%d/6)"%wins)
	b.queue_free()
## The map squeezed to a tiny size while its floor builds (rooms still see-through) must not
## leave any room or the stairs invisible or untappable once it is back to its real size.
func map_resize_build(tree: SceneTree) -> void:
	var ui:=TowerScreen.new();tree.root.add_child(ui);ui.controller.new_run(23,73);ui.show_map()
	for i in range(5):await tree.process_frame
	var m: DungeonMap=ui.map_scroll;var real: Vector2=m.size
	m.set_stairs(true);m._start_build()
	for i in range(3):await tree.process_frame
	for h in [m.HEADER+90,m.HEADER+140,m.HEADER+200]:
		m.size=Vector2(real.x,h);m._place()
		m._finish_build()
		m.size=real;m._place()
		var cards: Array=m.floor_ids.map(func(id):return m.room_cards[id])
		verify(m.floor_ids.all(func(id):return m.layout_rects.has(id)) and m.layout_rects.has("stairs"),"every room laid out again at its real size (squeezed to %d)"%h)
		verify(cards.all(func(c):return c.visible and c.modulate.a==1 and c.mouse_filter==Control.MOUSE_FILTER_PASS) and m.stairs.visible and m.stairs.modulate.a==1,"every room and the stairs shown and tappable after a squeezed build (%d)"%h)
		m._start_build();for i in range(3):await tree.process_frame
	m._finish_build();ui.queue_free()

## 빈 빌드 채우기 아이템 1~10: 연속 명중, 연쇄 점화, 파문, 갈고리, 마력 흡수, 피의 폭발, 성향 숙련, 응축, 미끄러운 손, 올가미.
func gap_items_1(tree: SceneTree) -> void:
	verify(ItemCatalog.get_item(&"bullseyeTip").description.begins_with("투사체 +25 · [연속 명중]\n") and ItemCatalog.get_item(&"redHuntKnife").description.contains("출혈 +40") and ItemCatalog.get_item(&"condenseCore").description.contains("궁극기 +40"),"gap items: grade stats, then [effect]")
	for k in [&"bullseyeTip",&"shortFuse",&"rippleBell",&"bloodHook",&"runeCloak"]:verify(k in ItemCatalog.RARE and ItemCatalog.grade_of(k)==&"rare" and ArenaIcon.texture(String(k))!=null,"rare gap item %s"%k)
	for k in [&"redHuntKnife",&"stanceEpaulet",&"condenseCore",&"oilyGlove",&"snareChain"]:verify(k in ItemCatalog.EPIC and ItemCatalog.grade_of(k)==&"epic" and ArenaIcon.texture(String(k))!=null,"epic gap item %s"%k)
	var b: BattleManager=duel(tree,[[0,0,Vector2(200,200)],[0,0,Vector2(200,300)],[0,0,Vector2(200,400)],[0,0,Vector2(200,500)],[0,0,Vector2(200,600)],[0,1,Vector2(600,400)],[0,1,Vector2(650,450)]])
	var u: Array=b.units;var foe: BattleUnit=u[5]
	var gear:=func(who,kinds: Array):
		var st: UnitCombatStats=ItemEffects._own(who)
		for k in kinds:st.apply_item(ItemCatalog.get_item(k))
	gear.call(u[0],[&"bullseyeTip"]);gear.call(u[1],[&"shortFuse"]);gear.call(u[2],[&"rippleBell"]);gear.call(u[3],[&"bloodHook",&"redHuntKnife"]);gear.call(u[4],[&"runeCloak",&"stanceEpaulet",&"condenseCore"])
	gear.call(u[0],[&"oilyGlove",&"snareChain"])
	var shot: Dictionary={"tags":[&"projectile"]}
	for i in range(3):GapItems.struck(u[0],foe,shot,true)
	verify(is_equal_approx(GapItems.outgoing(u[0],foe,{},true),1.0),"연속 명중: not on the hit that arms it")
	b.clock.elapsed+=.5
	verify(is_equal_approx(GapItems.outgoing(u[0],foe,{},true),1.3) and is_equal_approx(GapItems.outgoing(u[0],u[6],{},true),1.0),"연속 명중: the next attack on that enemy +30%")
	b.clock.elapsed+=.5
	verify(is_equal_approx(GapItems.outgoing(u[0],foe,{},true),1.0),"연속 명중: spent")
	u[1].ultimate_gauge=0
	for i in range(2):GapItems.struck(u[1],foe,{"tags":[&"explosion"]},true)
	verify(u[1].ultimate_gauge==0,"연쇄 점화: not under 3 enemies")
	GapItems.struck(u[1],u[6],{"tags":[&"explosion"]},true)
	verify(is_equal_approx(u[1].ultimate_gauge,8),"연쇄 점화: 3 enemies in one explosion +8%")
	for i in range(3):GapItems.struck(u[1],foe,{"tags":[&"explosion"]},true)
	verify(is_equal_approx(u[1].ultimate_gauge,8),"연쇄 점화: cooldown")
	for i in range(7):GapItems.struck(u[2],foe,{"tags":[&"area"]},true)
	b.clock.elapsed+=.5
	verify(is_equal_approx(GapItems.outgoing(u[2],foe,{},true),1.15) and is_equal_approx(GapItems.outgoing(u[2],u[6],{},true),1.15),"파문: +3% per enemy, max +15%, every hit of the next attack")
	b.clock.elapsed+=.5
	verify(is_equal_approx(GapItems.outgoing(u[2],foe,{},true),1.0),"파문: spent")
	foe.set_state("bleedStacks",5.0)
	verify(is_equal_approx(GapItems.outgoing(u[3],foe,{},false),1.1),"갈고리: bleed 5+ takes +10%")
	foe.set_state("bleedStacks",10.0);var hp: float=foe.current_hp
	GapItems.struck(u[3],foe,{"tags":[]},true)
	verify(foe.state_value("bleedStacks")==0 and foe.current_hp<hp,"피의 폭발: 10 bleed burst")
	foe.current_hp=foe.max_hp;foe.set_state("bleedStacks",10.0);GapItems.struck(u[3],foe,{"tags":[]},true)
	verify(foe.state_value("bleedStacks")==10,"피의 폭발: cooldown per enemy")
	foe.set_state("bleedStacks",0.0)
	var magic: Dictionary={"kind":&"magic"};var out:=DamageOutcome.new();out.hp_damage=100
	u[4].shield_hp=0;GapItems.was_struck(u[4],out,magic)
	verify(is_equal_approx(u[4].shield_hp,20),"마력 흡수: 20% of a magic hit as a shield")
	GapItems.was_struck(u[4],out,magic);verify(is_equal_approx(u[4].shield_hp,20),"마력 흡수: cooldown")
	u[4].stance=CombatStance.RUSH;verify(is_equal_approx(GapItems.attack_speed(u[4]),1.12),"성향 숙련: 저돌적 attack speed +12%")
	u[4].stance=CombatStance.CAUTIOUS;verify(is_equal_approx(GapItems.incoming(u[4]),.88),"성향 숙련: 신중함 takes -12%")
	u[4].stance=CombatStance.COVER;u[4].cover_actor_id=u[3].actor_id()
	verify(is_equal_approx(GapItems.incoming(u[3]),.9) and is_equal_approx(GapItems.incoming(u[2]),1.0),"성향 숙련: the covered ally takes -10%")
	u[4].stance=CombatStance.NORMAL
	u[4].set_state("ultReadyAge",7.0);GapItems.on_cast(u[4])
	verify(is_equal_approx(GapItems.outgoing(u[4],foe,{"skill":&"ultimate"},true),1.2) and is_equal_approx(GapItems.outgoing(u[4],foe,{"skill":&"basic"},true),1.0),"응축: 7 s full gauge, ultimate +20%")
	u[4].set_state("ultReadyAge",30.0);GapItems.on_cast(u[4]);verify(is_equal_approx(u[4].state_value("condenseBonus"),.3),"응축: max +30%")
	b.rng.seed=1;var dropped: bool=false
	for i in range(200):
		GapItems.struck(u[0],u[6],{"skill":&"basic","tags":[]},true)
		if WeaponDrop.lost(u[6]):dropped=true;break
	verify(dropped and u[6].state_value("oilyReady")>b.clock.elapsed,"미끄러운 손: a basic hit can knock the weapon away")
	u[6].lost_sword.clear()
	GapItems.struck(u[0],u[6],{"tags":[&"targeting"]},true)
	verify(u[6].state_value("rootedUntil")>b.clock.elapsed+1.4,"올가미: a targeting hit roots 1.5 s")
	u[6].set_state("rootedUntil",0.0);GapItems.struck(u[0],u[6],{"tags":[&"targeting"]},true)
	verify(u[6].state_value("rootedUntil")==0,"올가미: cooldown per enemy")
	b.free()

## 빈 빌드 채우기 11~16 + 성장형 1~4: 일출, 갑옷 파괴, 작전 개시, 마력 장벽, 카드 공명, 피의 왕, 무거운 걸음, 칼날 다듬기, 잔상, 덩치.
func gap_items_2(tree: SceneTree) -> void:
	for k in [&"sunriseGrail",&"armorCrusher",&"battleMap",&"manaFortress"]:verify(k in ItemCatalog.LEGENDARY and ArenaIcon.texture(String(k))!=null,"legendary gap item %s"%k)
	for k in [&"cardCollector",&"bloodThrone"]:verify(k in ItemCatalog.ANCIENT and ItemCatalog.cost_text(k)!="" and ArenaIcon.texture(String(k))!=null,"ancient gap item %s with a cost"%k)
	for k in [&"ironBoots",&"parryHone",&"shadowPrints",&"bulkBelt"]:verify(k in ItemCatalog.RARE and ArenaIcon.texture(String(k))!=null,"growth rare %s"%k)
	verify(ItemCatalog.get_item(&"armorCrusher").description.contains("방어력 관통 +15%") and ItemCatalog.get_item(&"bloodThrone").description.contains("출혈 +65"),"방어력 관통 stat line; ancient tag scale")
	var b: BattleManager=duel(tree,[[0,0,Vector2(200,200)],[0,0,Vector2(200,300)],[0,0,Vector2(200,400)],[0,0,Vector2(200,500)],[0,0,Vector2(230,560)],[0,1,Vector2(600,400)],[0,1,Vector2(300,250)]])
	var u: Array=b.units;var foe: BattleUnit=u[5]
	var gear:=func(who,kinds: Array):
		var st: UnitCombatStats=ItemEffects._own(who)
		for k in kinds:st.apply_item(ItemCatalog.get_item(k))
	gear.call(u[0],[&"sunriseGrail",&"armorCrusher"]);gear.call(u[1],[&"battleMap",&"cardCollector"]);gear.call(u[2],[&"manaFortress",&"bloodThrone"]);gear.call(u[3],[&"ironBoots",&"parryHone",&"shadowPrints",&"bulkBelt"])
	verify(is_equal_approx(u[0].combat_stats.defense_pen,.15),"방어력 관통 +15%")
	u[1].current_hp=u[1].max_hp*.5
	for i in range(10):
		GapItems.struck(u[0],foe,{"tags":[&"light"]},true);b.clock.elapsed+=.1
	verify(u[0].state_value("sunStacks")==0 and u[6].state_value("blindTime")>=2 and u[1].current_hp>u[1].max_hp*.5,"일출: 10 light hits heal allies, blind enemies")
	GapItems.struck(u[0],foe,{"tags":[&"light"]},true);GapItems.struck(u[0],foe,{"tags":[&"light"]},true)
	verify(u[0].state_value("sunStacks")==1,"일출: one stack per attack")
	var before: float=CombatRules.defense_sum(foe)
	for i in range(7):GapItems.struck(u[0],foe,{"skill":&"basic","tags":[]},true)
	verify(is_equal_approx(before-CombatRules.defense_sum(foe),25),"갑옷 파괴: -5 a hit, max -25")
	b.clock.elapsed+=9;verify(is_equal_approx(CombatRules.defense_sum(foe),before+0) or GapItems.armor_break(foe)==0,"갑옷 파괴: 8 s")
	var base: float=GapItems.attack_factor(u[1])
	GapItems.after_turning(b,0,1);verify(is_equal_approx(GapItems.attack_factor(u[1]),1.25) and u[1].state_value("mapUntil")-b.clock.elapsed<=5.01,"작전 개시: +25% for 5 s")
	GapItems.after_turning(b,0,2);verify(u[1].state_value("mapUntil")-b.clock.elapsed>9.9,"작전 개시: 10 s after 2 cards")
	u[1].set_state("mapUntil",0.0)
	for i in range(12):GapItems.on_card(b,0)
	verify(is_equal_approx(GapItems.attack_factor(u[1]),1.4) and is_equal_approx(GapItems.attack_speed(u[1]),1.4),"카드 공명: +4% a card, max +40%")
	u[0].source_member_id="m0";u[1].source_member_id="m1";b.set_meta(BattlePassives.key("passives",0),[&"high_risk"])
	verify(BattlePassives.taken(u[1])==1.0 and BattlePassives.taken(u[0])>1.0 and not u[1] in BattlePassives.allies(b,0),"카드 공명 대가: passive cards skip the bearer")
	b.set_meta(BattlePassives.key("passives",0),[])
	GapItems.advance(u[2],u[2].combat_stats,.1)
	verify(is_equal_approx(GapItems.incoming(u[3],{"kind":&"magic"}),.7) and is_equal_approx(GapItems.incoming(u[3],{"kind":&"physical"}),1.0),"마력 장벽: nearby allies take -30% magic")
	verify(GapItems.bleed_factor(u[0])==2 and GapItems.bleed_factor(foe)==1,"피의 왕: the bearer's side stacks bleed twice")
	u[2].current_hp=10;CharacterAbility.restore_hp(u[2],100);verify(u[2].current_hp==10,"피의 왕좌 대가: no healing")
	verify(is_equal_approx(GapItems.move_speed(u[3]),1+minf(.2,floorf(CombatRules.armor(u[3])/10)*.02)) and GapItems.move_speed(u[3])>1,"무거운 걸음: defense into move speed")
	for i in range(12):GapItems.on_defended(u[3],true)
	GapItems.on_defended(u[3],false)
	verify(u[3].state_value("honeStacks")==10,"칼날 다듬기: +1 a parry, max 10")
	var hp: float=u[6].current_hp
	for i in range(4):GapItems.on_evaded(u[3])
	verify(u[3].character_specific_state["afterimages"].size()==3,"잔상: max 3")
	u[3].position=Vector2(300,240);u[3].character_specific_state.erase("afterimages")
	for i in range(3):GapItems.on_evaded(u[3])
	for i in range(30):GapItems.advance(u[3],u[3].combat_stats,.05)
	verify(u[6].current_hp<hp,"잔상: an afterimage slashes the nearest enemy")
	var big: BattleUnit=u[4];ItemEffects._own(big).max_hp=2600;big.max_hp=2600;var sc: float=big.combat_stats.scale
	gear.call(big,[&"bulkBelt"]);GapItems.on_battle_start(big,big.combat_stats)
	verify(is_equal_approx(big.combat_stats.scale,sc*1.2) and is_equal_approx(GapItems.push_factor(big),1/1.2),"덩치: HP 2600 → +20% body, pushed less")
	b.free()

## 성장형 5~14: 회전 가속, 수정 탄막, 회전 칼날, 충격 흡수, 돌격 준비, 멀리서 한 방, 누적 기폭, 피의 값, 철벽 공세, 성운.
func growth_items_1(tree: SceneTree) -> void:
	for k in [&"pinwheel",&"resonanceCrystal",&"bladeOrbit",&"recoilShield",&"chargeSpur",&"longScope",&"chainDetonator",&"bloodContract",&"shieldLord",&"nebulaCrown"]:
		verify(ItemCatalog.get_item(k)!=null and ItemCatalog.get_item(k).description.contains("[") and ArenaIcon.texture(String(k))!=null,"growth item %s"%k)
	var b: BattleManager=duel(tree,[[0,0,Vector2(200,200)],[0,0,Vector2(200,400)],[0,0,Vector2(200,600)],[0,1,Vector2(600,200)],[0,1,Vector2(600,420)],[0,1,Vector2(700,600)]])
	var u: Array=b.units.duplicate();u[3].position=Vector2(250,200);u[4].position=Vector2(260,420)
	var gear:=func(who,kinds: Array):
		var st: UnitCombatStats=ItemEffects._own(who)
		for k in kinds:st.apply_item(ItemCatalog.get_item(k))
	gear.call(u[0],[&"pinwheel",&"resonanceCrystal",&"nebulaCrown"]);gear.call(u[1],[&"bladeOrbit",&"recoilShield",&"chargeSpur"]);gear.call(u[2],[&"longScope",&"chainDetonator",&"bloodContract",&"shieldLord"])
	verify(Growth.wind_cap(u[0])==13 and Growth.wind_cap(u[1])==10,"회전 가속: gust cap +3")
	var own: UnitCombatStats=ItemEffects._own(u[0]);own.magic_damage=420
	verify(Growth.crystals(u[0])==8 and Growth.stars(u[0])==12,"수정 탄막 / 성운: count from magic damage, capped")
	own.magic_damage=100;verify(Growth.crystals(u[0])==2 and Growth.stars(u[0])==3,"수정 탄막: weak build, few")
	var hp: float=u[3].current_hp
	Growth.advance(u[0],u[0].combat_stats,.01)
	verify(u[3].current_hp<hp,"수정 탄막: the crystals hit the nearest enemy")
	u[0].ultimate_gauge=100;GapItems.on_cast(u[0])
	verify(u[0].character_specific_state.get("stars",[]).size()==3,"성운: an ultimate queues its stars")
	hp=u[3].current_hp
	for i in range(40):Growth.advance(u[0],u[0].combat_stats,.05)
	verify(not u[0].character_specific_state.has("stars") and u[3].current_hp<hp,"성운: the stars land")
	ItemEffects._own(u[1]).physical_damage=250
	verify(Growth.blades(u[1])==6,"회전 칼날: 6 blades at 240+ physical damage")
	var foe: BattleUnit=u[4];foe.position=u[1].position+Vector2.from_angle(Growth.blade_angle(u[1],0,6))*Growth.blade_radius(u[1])
	hp=foe.current_hp;Growth.advance(u[1],u[1].combat_stats,.01)
	verify(foe.current_hp<hp,"회전 칼날: a blade cuts the enemy it touches")
	hp=foe.current_hp;Growth.advance(u[1],u[1].combat_stats,.01);verify(foe.current_hp==hp,"회전 칼날: once every 0.5 s per enemy")
	for i in range(5):Growth.on_parry(u[1])
	verify(u[1].state_value("recoilCharge")==5,"충격 흡수: 5 charges")
	foe.current_hp=foe.max_hp;foe.position=u[1].position+Vector2(60,0);Growth.on_parry(u[1])
	verify(u[1].state_value("recoilCharge")==0 and foe.current_hp<foe.max_hp,"충격 흡수: the sixth parry sends the shockwave")
	u[1].velocity=Vector2(100,0)
	for i in range(40):Growth.advance(u[1],u[1].combat_stats,.1)
	verify(u[1].state_value("spurReady")>0,"돌격 준비: armed after 3 s moving")
	var k: float=Growth.outgoing(u[1],{"skill":&"basic"},true)
	verify(is_equal_approx(k,1+Growth.spur_bonus(u[1])) and u[1].state_value("spurReady")==0,"돌격 준비: the next basic attack +1% per speed over 80")
	u[2].data=u[2].data.duplicate();u[2].data.attack_range=380;verify(is_equal_approx(Growth.crit_damage(u[2]),.3),"멀리서 한 방: range 380 → crit damage +30%")
	u[2].data.attack_range=900;verify(is_equal_approx(Growth.crit_damage(u[2]),.5),"멀리서 한 방: max +50%")
	for i in range(12):
		GapItems.struck(u[2],u[5],{"tags":[&"explosion"]},true);b.clock.elapsed+=.1
	verify(is_equal_approx(Growth.outgoing(u[2],{"tags":[&"explosion"]},true),1.5),"누적 기폭: +5% an explosion, max +50%")
	GapItems.after_turning(b,0,0);verify(u[2].state_value("detonateStacks")==0,"누적 기폭: reset by a turning point")
	u[2].current_hp=u[2].max_hp*.35
	verify(is_equal_approx(Growth.outgoing(u[2],{"tags":[&"bleed"]},true),1.36),"피의 값: 65% HP lost → bleed +36%")
	var phys: float=u[2].combat_stats.physical_damage;Growth.on_battle_start(u[2],u[2].combat_stats)
	verify(is_equal_approx(u[2].combat_stats.physical_damage-phys,floorf(CombatRules.armor(u[2])/2)) and CombatRules.armor(u[2])>=25,"철벽 공세: 2 defense → 1 physical damage")
	b.free()

## 성장형 15~21: 검의 경지, 바람 걸음, 체중 실은 주먹, 군단, 탄막, 끝없는 성장, 불가침.
func growth_items_2(tree: SceneTree) -> void:
	for k in [&"swordSaint",&"windGod",&"giantFist",&"legionStaff"]:verify(k in ItemCatalog.LEGENDARY and ArenaIcon.texture(String(k))!=null,"growth legendary %s"%k)
	for k in [&"barrageHeart",&"growthCrystal",&"tyrantArmor"]:verify(k in ItemCatalog.ANCIENT and ArenaIcon.texture(String(k))!=null,"growth ancient %s"%k)
	verify(ItemCatalog.cost_text(&"barrageHeart").contains("사거리 -20%") and ItemCatalog.cost_text(&"tyrantArmor").contains("받는 보호막 및 회복량 -50%"),"대가 lines")
	var b: BattleManager=duel(tree,[[0,0,Vector2(200,200)],[1,0,Vector2(200,400)],[0,0,Vector2(200,600)],[0,1,Vector2(600,200)],[0,1,Vector2(600,420)]])
	var u: Array=b.units.duplicate();var foe: BattleUnit=u[3];foe.position=Vector2(260,200)
	var gear:=func(who,kinds: Array):
		var st: UnitCombatStats=ItemEffects._own(who)
		for k in kinds:st.apply_item(ItemCatalog.get_item(k))
	gear.call(u[0],[&"swordSaint",&"windGod",&"giantFist"]);gear.call(u[1],[&"barrageHeart",&"legionStaff"]);gear.call(u[2],[&"tyrantArmor"])
	for i in range(4):Growth.on_parry(u[0])
	verify(Growth.saint_tier(u[0])==0 and is_equal_approx(Growth.parry_cooldown(u[0]),1.0),"검의 경지: 4 parries, no stage yet")
	Growth.on_parry(u[0]);verify(Growth.saint_tier(u[0])==1 and is_equal_approx(Growth.parry_cooldown(u[0]),.8),"검의 경지 1: parry cooldown -20%")
	for i in range(5):Growth.on_parry(u[0])
	verify(Growth.counter_factor(u[0])==2,"검의 경지 2: counter x2")
	var hp: float=foe.current_hp
	for i in range(5):Growth.on_parry(u[0])
	verify(Growth.saint_tier(u[0])==3 and foe.current_hp<hp,"검의 경지 3: a parry fires a sword wave")
	for i in range(9):Growth.on_parry(u[0])
	verify(Growth.saint_tier(u[0])==4 and u[0].state_value("saintStacks")==20 and is_equal_approx(Growth.parry_bonus(u[0]),.2),"검의 경지 4: parry success +20%, max 20")
	u[0].parry_remaining=.6;verify(ParryController.perfect(u[0]) and not ParryController.perfect(u[2]) or u[2].parry_remaining<=0,"검의 경지 4: 0.6 s left still perfect")
	u[0].parry_remaining=0
	verify(is_equal_approx(Growth.evasion(u[0]),minf(40,floorf(maxf(0,u[0].move_speed-80)/10)*4)),"바람 걸음: evasion from speed over 80")
	var speed: float=u[0].move_speed;for i in range(7):Growth.on_evaded(u[0])
	verify(u[0].state_value("windSteps")==5 and u[0].move_speed>speed,"바람 걸음: evades speed up, max 5")
	foe.current_hp=foe.max_hp;hp=foe.current_hp
	Growth.struck(u[0],foe,{"skill":&"basic","tags":[]});Growth.struck(u[0],foe,{"skill":&"basic","tags":[]})
	verify(foe.current_hp<hp and hp-foe.current_hp<=u[0].max_hp*.03+1,"체중 실은 주먹: 3% of max HP, once an attack")
	verify(is_equal_approx(Growth.attack_factor(u[1]),1.0),"군단: no summons")
	var shots: int=b.projectiles.size();ItemEffects._own(u[1]).attack_speed=1.32
	CharacterAbility.shoot(u[1],0,10,{"dmg":&"basic"})
	verify(b.projectiles.size()-shots==4,"탄막: attack speed +32% → 3 more shots (%d)"%(b.projectiles.size()-shots))
	verify(is_equal_approx(b.projectiles[-1].damage,3),"탄막: extra shots at 30%")
	verify(is_equal_approx(u[1].combat_stats.range_multiplier,.8),"탄막 대가: range -20%")
	var st:=UnitCombatStats.new();st.apply_item(ItemCatalog.get_item(&"growthCrystal"));Growth.grow_crystal(st,12)
	verify(is_equal_approx(st.all_stats,.2),"끝없는 성장: Lv.12 → +12% on top of +8%")
	st=UnitCombatStats.new();st.apply_item(ItemCatalog.get_item(&"growthCrystal"));Growth.grow_crystal(st,50);verify(is_equal_approx(st.all_stats,.23),"끝없는 성장: max +15%")
	var cut: float=minf(30,floorf(CombatRules.armor(u[2])/10))
	verify(cut>=4 and is_equal_approx(Growth.inviolable(u[2],100),100-cut) and Growth.inviolable(u[2],3)==1,"불가침: -1 per 10 defense, never below 1")
	verify(u[2].combat_stats.healing_received<1,"폭군의 갑옷 대가: less healing")
	b.free()

func artillery(tree: SceneTree) -> void:
	var t: int=CharacterCatalog.ARTILLERY;var d: UnitData=CharacterCatalog.all()[t]
	verify(d.display_name=="포병" and d.recruit_tokens==3 and t in SynergyCatalog.units_of(SynergyCatalog.GLADIATOR) and t in SynergyCatalog.units_of(SynergyCatalog.BOOM),"포병: 희귀 · 용병단 · 폭발!")
	verify(UnitStatTable.spec(t,&"basic").tags==[&"explosion",&"projectile"] and UnitStatTable.spec(t,&"basic").kind==&"physical","포격: physical · explosion · projectile")
	var b: BattleManager=duel(tree,[[t,0,Vector2(200,400)],[0,1,Vector2(600,300)],[0,1,Vector2(600,500)]])
	var u: BattleUnit=b.units[0];var e1: BattleUnit=b.units[1];var e2: BattleUnit=b.units[2];e1.position=Vector2(560,400);e2.position=Vector2(600,430)
	var ab=u.ability
	verify(ab.extra_shells(u)==0,"포격: no extra shells without 폭격")
	ab.fire(u,e1.position);var p: BattleProjectile=b.projectiles.back()
	p.metadata.crit=false;p.metadata.blast_radius=ab.BLAST_RADIUS*u.combat_scale()
	var h1: float=e1.current_hp;var h2: float=e2.current_hp
	p.position=e1.position;ab.burst(u,p)
	verify(e1.current_hp<h1 and e2.current_hp<h2 and not p.live,"포격: the shell bursts and hits both enemies in the blast")
	ab.fire(u,e1.position);p=b.projectiles.back();p.metadata.crit=true;p.metadata.blast_radius=ab.BLAST_RADIUS*ab.CRIT_RADIUS*u.combat_scale()
	var crits: Array=[];var on_hit:=func(_s,_t,_a,c):crits.append(c)
	b.damage_resolver.damage_applied.connect(on_hit)
	p.position=e1.position;ab.burst(u,p)
	b.damage_resolver.damage_applied.disconnect(on_hit)
	verify(crits.size()>=2 and not false in crits,"대구경 포탄: every enemy in a critical blast takes a critical hit")
	verify(is_equal_approx(p.metadata.blast_radius,ab.BLAST_RADIUS*ab.CRIT_RADIUS*u.combat_scale()),"대구경 포탄: a wider blast")
	ab.release_ultimate(u,{},0)
	verify(u.state_value("bombardTime")==15 and is_equal_approx(ab.critical_bonus(u,null),.5) and is_equal_approx(ab.attack_rate(u),1.3),"폭격: 15 s · 치명타 확률 +50% · 공격속도 +30%")
	var base: float=ab.crit_chance(u)
	u.combat_stats.crit=1.25-ab.critical_bonus(u,null)-SynergyCatalog.crit_chance(u)
	verify(ab.extra_shells(u)==2,"폭격: 125% crit → 2 extra shells")
	var before: int=b.projectiles.size();u.target=e1;ab.release_basic(u)
	verify(b.projectiles.size()-before==3,"폭격: a basic attack fires 1 + 2 shells")
	u.combat_stats.crit=5.0;verify(ab.extra_shells(u)==ab.EXTRA_MAX,"폭격: at most 10 extra shells")
	ab.tick(u,15.1);verify(u.state_value("bombardTime")==0 and ab.extra_shells(u)==0 and base>0,"폭격 ends")
	b.queue_free()

## A save whose enemy stats were rebuilt larger (an update): rooms nobody has fought start full,
## a fought room keeps its enemies' wounds.
func enemy_reload_hp() -> void:
	var t:=TowerController.new();t.new_run(19,73)
	var map: TowerMapState=t.guild.state.tower.map
	var fresh: RoomState=map.get_room(map.floors[16].room_ids[0]);var fought: RoomState=map.get_room(map.floors[16].room_ids[1])
	for e in fresh.enemy_state.values():e.current_hp=e.combat_stats.max_hp*.4
	fought.battle_attempt_count=1
	for e in fought.enemy_state.values():e.current_hp=e.combat_stats.max_hp*.4
	var back: SaveLoadResult=SaveSnapshotLoader.restore(JSON.parse_string(JSON.stringify(SaveSnapshotBuilder.capture(t,"hp",1).document)))
	var bm: TowerMapState=back.run.tower.map
	verify(bm.get_room(fresh.room_id).enemy_state.values().all(func(e):return is_equal_approx(e.current_hp,e.combat_stats.max_hp)),"reload: an unfought room's enemies start at full HP")
	verify(bm.get_room(fought.room_id).enemy_state.values().all(func(e):return e.current_hp<e.combat_stats.max_hp*.5),"reload: a fought room keeps its enemies' HP")

func watch_towers(tree: SceneTree) -> void:
	var W: StringName=SynergyCatalog.WATCHER;var T: int=CharacterCatalog.WATCH_TOWER
	var tg:=GuildManager.new(RunState.new());var tw: GuildMemberState=tg.create_member(T);var mate: GuildMemberState=tg.create_member(0)
	tw.current_hp=0;mate.current_hp=0;tg.revive_towers()
	verify(tw.current_hp==tg.member_max_hp(tw) and mate.current_hp==0,"감시탑: a fallen tower revives at full HP after the battle (others stay down)")
	verify(SynergyCatalog.is_main(W) and W in SynergyCatalog.of(17) and W in SynergyCatalog.of(38) and SynergyCatalog.of(T).is_empty(),"감시자: main synergy of 히어로 · 역병; 감시탑 has none")
	verify([1,2,3].map(func(s):return SynergyCatalog.tower_count(s))==[1,2,5] and SynergyCatalog.tower_count(0)==0,"백색 눈: 1 / 2 / 5 감시탑")
	verify(not T in CharacterCatalog.playable(),"감시탑: never recruited or an enemy")
	var g:=GuildManager.new()
	var hero: GuildMemberState=g.create_member(17);var plague: GuildMemberState=g.create_member(38)
	var before: int=g.roster_count()
	verify(SynergyCatalog.sync_watch(g,1).size()==1 and SynergyCatalog.sync_watch(g,1).is_empty() and SynergyCatalog.sync_watch(g,2).size()==1,"백색 눈: 감시탑 are given up to the step, once")
	var towers: Array=g.all_members().filter(func(m):return m.unit_type_id==T)
	verify(towers.size()==2 and g.roster_count()==before,"감시탑 take no guild place")
	verify(not TowerContentService.new(g,RandomNumberGenerator.new()).promotion_eligible(towers[0]),"감시탑 cannot promote")
	var plan:=DeploymentPlan.new(g)
	verify(plan.place(towers[0].member_id,Vector2(300,300))==DeploymentRules.Code.TOWER_LOCKED,"감시탑: locked without 감시자")
	plan.place(hero.member_id,Vector2(100,200));plan.place(plague.member_id,Vector2(100,400))
	verify(plan.place(towers[0].member_id,Vector2(300,300))==DeploymentRules.Code.OK and DeploymentRules.counted(g,plan.entries())==2,"감시탑: placed with 감시자 (2), no sortie place")
	verify(plan.place(towers[1].member_id,Vector2(100,600))==DeploymentRules.Code.TOWER_LOCKED,"감시자 2: one 감시탑 only")
	verify(DeploymentRules.validate_all(g,plan.entries(),[])==DeploymentRules.Code.OK,"validate_all: 감시탑 after the 감시자 units")
	plan.remove(plague.member_id)
	verify(plan.trim_towers()==[towers[0].member_id] and plan.get_entry(towers[0].member_id)==null,"감시자 off: the placed 감시탑 is taken off")
	# Battle: a front-row tower (right half) beams, a back-row one shells.
	var b: BattleManager=duel(tree,[[T,0,Vector2(320,300)],[T,0,Vector2(120,500)],[0,1,Vector2(600,300)],[0,1,Vector2(700,600)]])
	var fr: BattleUnit=b.units[0];var bk: BattleUnit=b.units[1];var near: BattleUnit=b.units[2];var far: BattleUnit=b.units[3]
	verify(fr.state_value("towerFront")==1 and bk.state_value("towerFront")==0,"앞열 / 후열 from where it stands")
	verify(fr.max_hp>=fr.data.max_hp*1.4 and ItemEffects.immovable(fr) and ItemEffects.immovable(bk),"앞열: max HP +50%; both immovable")
	var def0: float=CombatRules.defense_sum(near);var hp0: float=near.current_hp
	for i in range(6):fr.ability.tick(fr,.1)
	verify(near.current_hp<hp0 and CombatRules.defense_sum(near)<def0*.7 and fr.character_specific_state.get("beamTarget","")==near.actor_id(),"앞열: beam on the nearest enemy, defense -40%")
	var shots: int=b.projectiles.size()
	bk.ability.tick(bk,3.1)
	var shell=b.projectiles.back()
	verify(b.projectiles.size()==shots+1 and shell.kind=="towerShell" and shell.metadata.get("lock","")==far.actor_id(),"후열: a shell at the farthest enemy")
	var sp: float=ElementEffects.attack_speed(far)
	bk.ability.dealt_damage(bk,far,10,{"dmg":&"basic"})
	verify(far.state_value("towerSlowTime")==5 and is_equal_approx(ElementEffects.attack_speed(far),sp*.6),"후열: the hit enemy attacks 40% slower for 5 s")
	b.queue_free()

## 패링: automatic on any hit but damage over time, 10 s cooldown, 30% at defense = power,
## the counter only reaches an attacker in range.
func parry_rules(tree: SceneTree) -> void:
	var b: BattleManager=duel(tree,[[0,0,Vector2(300,400)],[1,1,Vector2(600,300)],[1,1,Vector2(600,500)]])
	var w: BattleUnit=b.units[0];var near: BattleUnit=b.units[1];var far: BattleUnit=b.units[2]
	near.position=Vector2(340,400);far.position=Vector2(760,400)
	verify(is_equal_approx(ParryController.success_chance(w,CombatRules.defense(w)),.3),"패링: 30% when defense = power")
	w.parry_cooldown=0
	b.damage_resolver.resolve(near,w,20,{"status":&"burn"})
	verify(w.parry_cooldown==0,"패링: never against damage over time")
	# Fails and successes until both were seen: a failure starts the cooldown at half.
	var seen: Dictionary={}
	for i in range(60):
		w.parry_cooldown=0;w.current_hp=w.max_hp;near.current_hp=near.max_hp;near.stun_remaining=0
		var out=b.damage_resolver.resolve(near,w,20,{"attack_token":"p%d"%i})
		seen[out.parried]=w.parry_cooldown
	verify(is_equal_approx(float(seen.get(true,0)),10) and is_equal_approx(float(seen.get(false,0)),5),"패링: used on the next hit; cooldown 10 s, a failed one starts at 5 s")
	var hp_far: float=far.current_hp;w.parry.counter_targets.clear()
	w.parry.reprisal(w,far,40)
	verify(far.current_hp==hp_far and far.stun_remaining<=0,"패링: an attacker out of range takes no counter, stun or push")
	var hp_near: float=near.current_hp;w.parry.counter_targets.clear()
	w.parry.reprisal(w,near,40)
	verify(near.current_hp<hp_near and near.stun_remaining>1,"패링: an attacker in range is countered and stunned")
	# 완벽 패링: the attacker is reached farther out and hit twice as hard.
	far.position=Vector2(300+ParryController.RANGE*1.3,400);var hp1: float=far.current_hp;w.parry.counter_targets.clear()
	w.parry.reprisal(w,far,40,ParryController.PERFECT_DAMAGE,true)
	verify(far.current_hp<hp1 and far.stun_remaining>1,"완벽 패링: a wider reach (x1.5)")
	far.position=Vector2(330,400);far.stun_remaining=0;var hp2: float=far.current_hp;w.parry.counter_targets.clear()
	w.parry.reprisal(w,far,40)
	var normal: float=hp2-far.current_hp;far.stun_remaining=0;hp2=far.current_hp;w.parry.counter_targets.clear()
	w.parry.reprisal(w,far,40,ParryController.PERFECT_DAMAGE,true)
	verify(normal>0 and hp2-far.current_hp>=normal*1.8,"완벽 패링: counter damage x2 (%d / %d)"%[normal,hp2-far.current_hp])
	b.queue_free()

## 메아리: 검객 · 속삭이는 자 · 암흑기사; the ultimate goes again at once, each extra cast -20%.
func echo_synergy(tree: SceneTree) -> void:
	var E: StringName=SynergyCatalog.ECHO
	verify(SynergyCatalog.is_main(E) and [14,37,64].all(func(t):return E in SynergyCatalog.of(t)),"메아리: main synergy of 검객 · 속삭이는 자 · 암흑기사")
	verify(SynergyCatalog.DEFS[E].echoes==[1,2,3,5] and SynergyCatalog.DEFS[E].steps==[2,4,7,10] and SynergyCatalog.DEFS[E].attack==[.15,.35,.80,1.55],"메아리: 2 / 4 / 7 / 10 -> 공격력 15 / 35 / 80 / 155%, 1 / 2 / 3 / 5 extra casts")
	var b: BattleManager=duel(tree,[[37,0,Vector2(200,400)],[0,1,Vector2(600,300)],[0,1,Vector2(600,500)]]);b.started=true
	var u: BattleUnit=b.units[0]
	b.synergy_tiers[0]={E:3}
	verify(SynergyCatalog.echo_casts(u)==3 and SynergyCatalog.echo_casts(b.units[1])==0,"메아리 7: 3 extra casts, only for its own units")
	var plain: float=UnitStatTable.raw(u,&"ult")
	u.ultimate_gauge=100;u.ultimate.request(u,b.units[1])
	var hearts: int=0;var echoes: Array=[]
	for i in range(240):
		b.simulate(1.0/60)
		if u.ultimate.cast.get("echo",false) and echoes.is_empty():echoes.append(UnitStatTable.raw(u,&"ult"))
		hearts=maxi(hearts,b.projectiles.filter(func(p):return p.kind=="heart").size())
	verify(hearts==4,"메아리 7: one heart and 3 more at once (%d)"%hearts)
	verify(not echoes.is_empty() and is_equal_approx(echoes[0],plain*.8),"메아리: an extra cast deals 20% less")
	verify(u.ultimate.cast.is_empty() and u.ultimate_gauge<100,"메아리: one gauge for all the casts")
	verify(is_equal_approx(UltimateController.ECHO_GAP,.2),"메아리: each extra cast a moment (0.2 s) after the last")
	# An extra cast's ultimate damage does not charge the gauge; the next ultimate clears that.
	var eg0: float=u.ultimate_gauge;b.damage_resolver.resolve(u,b.units[1],40,{"dmg":&"ult","critical":false,"impulse":0})
	verify(is_equal_approx(u.ultimate_gauge,eg0),"메아리: an extra cast's ultimate damage does not charge the gauge")
	b.damage_resolver.resolve(u,b.units[1],40,{"dmg":&"basic","critical":false,"impulse":0})
	verify(u.ultimate_gauge>eg0,"…other damage still charges it")
	u.ultimate_gauge=100;u.ultimate.cast.clear();u.ultimate.request(u,b.units[2])
	verify(u.state_value("echoNoCharge")<=0,"…a new ultimate starts charging normally again")
	b.queue_free()

## 산화 (화려한 퇴장!): 폭탄 · 광신도 · 홀리우드; a fallen one blows up 1.5 s later and charges allies.
func flare_synergy(tree: SceneTree) -> void:
	var F: StringName=SynergyCatalog.FLARE
	verify(SynergyCatalog.MIST in SynergyCatalog.of(35) and not SynergyCatalog.VITALITY in SynergyCatalog.of(35),"슬라임: 녹빛 안개 (no longer 활력)")
	verify([13,19,28].all(func(t):return F in SynergyCatalog.of(t)) and not F in SynergyCatalog.of(53) and not SynergyCatalog.is_main(F) and SynergyCatalog.steps(F)==[2,3],"산화: sub synergy of 폭탄 · 광신도 (2 / 3 / 6)")
	verify(SynergyCatalog.of(53).has(SynergyCatalog.RED) and SynergyCatalog.of(53).has(SynergyCatalog.FORBIDDEN) and SynergyCatalog.of(53).has(SynergyCatalog.CHRISTMAS),"홀리우드: 금단의 기술 · 크리스마스 · 붉은 힘")
	var b: BattleManager=duel(tree,[[19,0,Vector2(300,400)],[0,0,Vector2(120,400)],[0,1,Vector2(600,300)],[0,1,Vector2(600,500)]]);b.started=true
	var u: BattleUnit=b.units[0];var ally: BattleUnit=b.units[1];var foe: BattleUnit=b.units[2];var far: BattleUnit=b.units[3]
	foe.position=Vector2(360,400);far.position=Vector2(1000,400)
	b.synergy_tiers[0]={F:2}
	verify(SynergyCatalog.DEFS[F].radius==[190,260],"산화: blast radius 190 / 260")
	var lone: BattleManager=duel(tree,[[19,0,Vector2(200,400)],[0,1,Vector2(320,400)],[0,1,Vector2(500,700)],[0,1,Vector2(540,720)],[0,1,Vector2(520,760)]])
	lone.synergy_tiers[0]={F:1}
	var land: Vector2=SynergyCatalog.flare_point(lone.units[0],190)
	verify(land.distance_to(Vector2(500,700))<5 or land.distance_to(lone.units[0].position)>=SynergyCatalog.FLARE_LEAP*lone.units[0].combat_scale()-1 and (land-lone.units[0].position).angle_to(Vector2(500,700)-lone.units[0].position)<.05,"화려한 퇴장!: it leaps toward the crowd, not the nearest lone enemy (%s)"%land)
	lone.queue_free()
	verify(is_equal_approx(SynergyCatalog.flat_points(u,{"tags":[],"kind":&"physical"}).y,15) and is_equal_approx(SynergyCatalog.flat_points(ally,{"tags":[],"kind":&"physical"}).y,0),"산화 3: its own units physical · magic +15")
	verify(is_equal_approx(SynergyCatalog.death_share(u),.2) and is_equal_approx(SynergyCatalog.death_share(ally),1.0),"화려한 퇴장!: its fall costs 80% less player HP")
	var st: UnitCombatStats=u.combat_stats
	var expect: float=roundf((40+st.physical_damage*.5+st.magic_damage*.45)*1.1)
	ally.ultimate_gauge=0;var hp0: float=foe.current_hp;var hp_far: float=far.current_hp
	u.receive_damage(99999,foe)
	step(b,1.4)
	verify(foe.current_hp==hp0,"…the energy gathers first")
	step(b,.2)
	var extra: float=foe.max_hp*SynergyCatalog.FLARE_MAX_HP*CombatRules.mitigation(foe,&"physical")
	verify(absf(hp0-foe.current_hp-expect-extra)<=1.01 and far.current_hp==hp_far,"화려한 퇴장!: fixed 40 + physical 50% + magic 45% (x1.1), plus physical 15% of the enemy's max HP (%d)"%(hp0-foe.current_hp))
	verify(is_equal_approx(SynergyCatalog.FLARE_MAX_HP,.15) and UnitStatTable.spec(-1,&"flare_hp").kind==&"physical","…that extra hit is physical damage")
	verify(ally.ultimate_gauge>=10,"…and every ally gets 궁극기 게이지 10")
	b.queue_free()

## 지배자 (이끌린 영혼): 인형술사 · 태초의 고래; fallen enemies rise as 신자 for a while, a few a battle.
func ruler_synergy(tree: SceneTree) -> void:
	var R: StringName=SynergyCatalog.RULER
	# 0.116.155: 지배자 is now 꿈의 파편; 동료 joins (effect to come); 히유 (전설 · 꿈의 파편 · 동료 · 정밀).
	var h: int=CharacterCatalog.HIYU
	verify(SynergyCatalog.DEFS[SynergyCatalog.RULER].name=="꿈의 파편" and SynergyCatalog.DEFS[SynergyCatalog.COMPANION].name=="동료","지배자 is 꿈의 파편 and 동료 exists")
	verify(UnitRarity.label(h)=="전설" and SynergyCatalog.of(h)==[SynergyCatalog.RULER,SynergyCatalog.COMPANION,SynergyCatalog.PRECISION],"히유: 전설 · 꿈의 파편 · 동료 · 정밀")
	verify(CharacterCatalog.NAMES[h]=="hiyu" and h in CharacterCatalog.playable(),"히유 is playable")
	# 암흑기사: an armed enemy in reach comes before a nearer unarmed one.
	var dk: BattleManager=duel(tree,[[64,0,Vector2(200,400)],[13,1,Vector2(600,300)],[0,1,Vector2(600,500)]])
	dk.units[1].position=Vector2(260,400);dk.units[2].position=Vector2(400,400)
	verify(not WeaponDrop.holds_weapon(dk.units[1]) and dk.units[0].ability.ultimate_target(dk.units[0])==dk.units[2],"암흑기사 저지: an armed enemy in reach first")
	dk.queue_free()
	verify(SynergyCatalog.is_main(R) and [25,66].all(func(t):return R in SynergyCatalog.of(t)) and SynergyCatalog.DEFS[R].souls==[2,4,6] and SynergyCatalog.DEFS[R].soul_time==[10,15,25],"지배자: main synergy of 인형술사 · 태초의 고래; 2 / 4 / 6 souls for 10 / 15 / 25 s")
	var b: BattleManager=duel(tree,[[25,0,Vector2(200,400)],[0,1,Vector2(600,250)],[0,1,Vector2(600,400)],[0,1,Vector2(600,550)],[0,1,Vector2(700,400)]]);b.started=true
	b.synergy_tiers[0]={R:1}
	var foes: Array=b.units.slice(1)
	var hp_max: float=foes[0].max_hp;var items: int=foes[0].combat_stats.items.size() if foes[0].combat_stats!=null and "items" in foes[0].combat_stats else 0
	foes[0].receive_damage(99999,b.units[0])
	verify(not foes[0].alive,"…it falls first")
	step(b,.6)
	verify(foes[0].alive and foes[0].team==0 and is_equal_approx(foes[0].current_hp,hp_max) and foes[0].state_value("believerTime")>9.5,"이끌린 영혼: it rises as a 신자 of this side at full HP for 10 s")
	foes[1].receive_damage(99999,b.units[0]);foes[2].receive_damage(99999,b.units[0])
	step(b,.6)
	verify(foes[1].alive and foes[1].team==0 and not foes[2].alive,"지배자 2: two souls a battle, the third stays down")
	step(b,9.5)
	verify(not foes[0].alive and foes[0].state_value("believerTime")<=0,"신자: gone when its time is up")
	b.queue_free()

## 아이콘 규칙 (docs/rules/ICON_RULES.md): every unit icon's rim is its grade colour (UnitRarity.COLORS).
func unit_icon_rims() -> void:
	var wrong: Array=[]
	for t in CharacterCatalog.all().keys():
		if not ResourceLoader.exists("res://assets/ui/unit-icons/%02d.png"%t):continue
		var img: Image=UnitIcon.texture(t).get_image()
		if img.is_compressed():img.decompress()
		var hues: Array=[];var sats: Array=[]
		for a in range(36):
			var c: Color=img.get_pixel(int(48+45*cos(a*TAU/36)),int(48+45*sin(a*TAU/36)))
			if c.a>.8:hues.append(c.h);sats.append(c.s)
		if hues.is_empty():wrong.append(t);continue
		hues.sort();sats.sort()
		var want: Color=UnitRarity.color(t);var h: float=hues[hues.size()/2];var s: float=sats[sats.size()/2]
		var dh: float=absf(h-want.h);dh=minf(dh,1-dh)
		var ok: bool=s<.3 if UnitRarity.tier(t)==1 and UnitRarity.grade(t)<=5 or UnitRarity.grade(t)==UnitRarity.GRADE_SUMMON else (s>=.3 and dh<.06)
		if not ok:wrong.append(t)
	verify(wrong.is_empty(),"아이콘 규칙: every unit icon rim is its grade colour (wrong: %s)"%[wrong])

## The tutorial's gold and tokens cover every purchase it asks for: the sortie upgrade, then the
## warrior's level-ups to its goal (prices change with balance, so they are worked out here).
func tutorial_affordable() -> void:
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/tutorial/chapter0.json"))
	var world: Dictionary=data.world;var gold: int=int(world.gold)-GrowthRules.SORTIE_COSTS[0]
	var goal: Dictionary=data.steps.filter(func(s):return s.get("goal_id","")=="warrior_lv3" and s.type=="goal")[0]
	var e: int=GrowthRules.exp_for_level(int(goal.start))
	while GrowthRules.level_for_exp(e)<int(goal.goal):
		var packs: int=GrowthRules.packs_to_level(e);gold-=packs*GrowthRules.pack_cost(GrowthRules.level_for_exp(e));e+=packs*GrowthRules.EXP_PACK
	verify(gold>=0,"튜토리얼: gold covers the sortie upgrade and the warrior's level-ups (left %d)"%gold)
	var tokens: int=int(world.tokens)
	for r in world.floors[1].rooms[0].recruits:
		if int(r.get("type",-1)) in [0,3]:tokens-=int(r.get("price",UnitRarity.price(int(r.type))))
	verify(tokens>=0,"튜토리얼: tokens cover the warrior and assassin recruits (left %d)"%tokens)

## 튜토리얼 after the recent changes: its recruit room fills every slot, its rest room shows the
## heal option at once (no story box over the pointer), and its battles have no 게임 종료 단계.
func tutorial_rooms(tree: SceneTree) -> void:
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/tutorial/chapter0.json"))
	verify(data.world.floors[1].rooms[0].recruits.size()==TowerContentService.RECRUIT_SLOTS,"튜토리얼: the recruit room fills all %d slots"%TowerContentService.RECRUIT_SLOTS)
	var c: TowerController=TutorialWorld.build(data.world)
	# The fifth candidate: a random 영웅 unit the tutorial's tokens cannot buy.
	var fifth: RecruitOffer=c.guild.state.tower.map.get_room("1:0").recruit.offers[4]
	verify(UnitRarity.tier(fifth.unit_type_id)==4 and fifth.token_price>int(data.world.tokens) and not fifth.unit_type_id in [0,3,24,11],"튜토리얼 모집: 5th is a random 영웅 unit, too dear to recruit")
	c.guild.state.tower.selected_room_id="0:1";c.guild.state.tower.phase=&"rest"
	var s:=TowerContentScreen.new();s.controller=c;tree.root.add_child(s);await tree.process_frame
	verify(s.find_child("EventStory",true,false)==null and is_instance_valid(TutorialTargets.node("rest_heal_option")),"튜토리얼 휴식소: no story box, the heal option is there at once")
	s.queue_free()
	var room: RoomState=c.guild.state.tower.map.get_room("0:0");c.guild.state.tower.selected_room_id="0:0";c.guild.state.tower.phase=&"deploy"
	var plan:=DeploymentPlan.new(c.guild);plan.place(c.guild.all_members()[0].member_id,Vector2(120,400))
	var b:=BattleManager.new();b.auto_start=false;tree.root.add_child(b);b.set_physics_process(false)
	var ok: bool=c.start_battle(plan,b)
	verify(ok and b.endgame_at<0,"튜토리얼 전투: no 게임 종료 단계")
	b.queue_free()
## Recruit rooms roll their candidates on first entry, so the odds upgrade bought before it (and a
## 모집 잠금 from the last room) shape the list.
## 아티팩트: granted once each, kept in saves (older saves start with none); 작은 금 목걸이 pays on
## each floor entered, 사파이어 원석 and 저울 lift the side's attack; the window lists them.
func artifacts(tree: SceneTree) -> void:
	var A:=ArtifactCatalog;var t:=TowerController.new();t.new_run(19,73);var run: RunState=t.guild.state
	verify(A.DEFS.size()==15 and A.DEFS.values().filter(func(d):return d.get("shop",false)).size()==6 and A.DEFS.values().all(func(d):return d.grade in A.GRADES and not String(d.flavor).is_empty() and not String(d.text).is_empty()),"아티팩트: 13 (6 from the 마법 토큰 상점), each with a grade, effect and story")
	verify(A.grant(run,A.NECKLACE) and not A.grant(run,A.NECKLACE) and not A.grant(run,&"nope") and run.artifacts==[String(A.NECKLACE)],"아티팩트: granted once; unknown ids refused")
	var doc: Dictionary=JSON.parse_string(JSON.stringify(SaveSnapshotBuilder.capture(t,"art",1).document))
	var back: SaveLoadResult=SaveSnapshotLoader.restore(doc.duplicate(true))
	verify(back.ok() and back.run.artifacts==[String(A.NECKLACE)],"아티팩트: kept in the save")
	var old: Dictionary=doc.duplicate(true);old.schema_version=19;old.run.erase("artifacts")
	back=SaveSnapshotLoader.restore(old);verify(back.ok() and back.run.artifacts.is_empty(),"a v19 save loads with no 아티팩트")
	var bad: Dictionary=doc.duplicate(true);bad.run.artifacts=["nope"];verify(not SaveSnapshotLoader.restore(bad).ok(),"a save naming an unknown 아티팩트 is rejected")
	run.tower.phase=&"route";run.tower.unlocked_floor=1;var gold: int=run.gold
	verify(t.ascend() and run.gold==gold+150 and A.round_gold(run)==300,"작은 금 목걸이: +150 G on entering a floor (대전: 300 a round)")
	# 사파이어 원석: +0.5% per token. 저울: 2 out, 2 living waiting.
	var g:=GuildManager.new(RunState.new());for k in range(4):g.create_member(0)
	var b:=duel(tree,[[0,0,Vector2(120,300)],[0,0,Vector2(120,500)],[0,1,Vector2(650,400)]]);var mine: Array=b.units.filter(func(u):return u.team==0)
	g.state.tokens=10;A.grant(g.state,A.SAPPHIRE)
	verify(is_equal_approx(A.attack_factor(g,mine),1.05),"사파이어 원석: 10 tokens, attack +5%")
	A.grant(g.state,A.SCALES)
	verify(is_equal_approx(A.attack_factor(g,mine),1.05*1.085),"저울: 2 out and 2 waiting, attack +8.5%")
	verify(is_equal_approx(A.attack_factor(g,mine.slice(0,1)),1.05),"저울: 1 out and 3 waiting, no bonus")
	b.free()
	var w:=ArtifactWindow.open(tree,run);await tree.process_frame
	var cells: Array=w.grid.get_children()
	verify(cells.size()>=ArtifactWindow.MIN_CELLS and cells[0].id==String(A.NECKLACE) and cells[0].picked and cells.slice(1).all(func(x):return x.id.is_empty()),"아티팩트 창: owned first, then empty cells; the first is shown")
	w.closed.emit();await tree.process_frame
## 도감: scrolling while a tab's cards grow in cuts the entrance short; every card lands at full size.
func codex_grow_cut(tree: SceneTree) -> void:
	var was: bool=UiMotion.enabled;UiMotion.enabled=true
	var c:=CodexScreen.new();tree.root.add_child(c);await tree.process_frame
	c.show_tab("synergy");for i in range(4):await tree.process_frame
	var cards: Array=c.grid.get_children()
	var cut: int=0
	for card in cards:
		if card.has_meta("motion_grow"):cut+=1;UiMotion._stop(card)
	verify(cut>0 and cards.all(func(k):return k.scale==Vector2.ONE),"도감: a grow-in cut short lands at full size (%d cut)"%cut)
	c.queue_free();UiMotion.enabled=was;await tree.process_frame
## 도감 상태이상 tab lists only the statuses every unit shares, not one unit's or item's own.
func codex_common_status(tree: SceneTree) -> void:
	var c:=CodexScreen.new();tree.root.add_child(c);await tree.process_frame
	c.show_tab("status");await tree.process_frame
	var count: int=c.grid.get_child_count()
	verify(count==StatusCatalog.COMMON.size() and StatusCatalog.COMMON.all(func(k):return StatusCatalog.ENTRIES.has(k)),"도감: 상태이상 tab shows only the %d shared statuses (%d)"%[StatusCatalog.COMMON.size(),count])
	# A shared status that is a term shows the term's icon (맹독 · 화상 · 기류 · 무적 · 은신 …).
	var off: Array=[]
	for k in StatusCatalog.COMMON:
		var e: Array=StatusCatalog.ENTRIES[k];var word: String=String(e[0]).trim_suffix(" 스택")
		for t in Keywords.TERMS:
			if t[0]==word:
				if t[1]!=e[2]:off.append("%s %s≠%s"%[word,e[2],t[1]])
				break
	verify(off.is_empty(),"도감: shared statuses use their term icons %s"%[off])
	# One unit's own stacks get no icon or colour; heal cuts read 치유 감소 with its icon.
	var own: Array=["울림","격류","울려퍼지는 메아리","요동치는 격류","응시","징조","별의 잔향","파수꾼의 보호"]
	verify(not Keywords.TERMS.any(func(t):return t[0] in own),"one unit's own stacks are not terms (no borrowed icons)")
	var bella: String=UnitLore.passive(CharacterCatalog.BELLATRIX)
	verify("치유 감소 40%" in bella and not "받는 치유" in bella and "term_heal_cut" in Keywords.bbcode(bella),"벨라트릭스: 요동치는 격류 gives 치유 감소 40% (치유 감소 icon)")
	verify(not (&"reload" in StatusCatalog.COMMON) and [&"burn",&"bleed",&"surge_cut",&"drug_frenzy",&"charm"].all(func(k):return k in StatusCatalog.COMMON),"도감: unit-only statuses are left out; 화상 · 상처 · 치유 감소 · 광란 · 매혹 stay")
	c.queue_free();await tree.process_frame
## 신앙 재물 in a real tower battle: the 사도 wins after every member fell and the room still settles;
## the offered unit leaves the guild at no player HP; 대전 settles each guild's offered unit.
func jet_settles(tree: SceneTree) -> void:
	var c:=TowerController.new();c.new_run(19,73);var g:=c.guild
	for m in g.all_members():g.state.guild_members.erase(m.member_id)
	var ids:=[]
	for t in [50,16,19]:ids.append(g.create_member(t).member_id)
	var room: RoomState=g.state.tower.map.rooms.values().filter(func(r):return r.room_type==RoomType.BATTLE and r.floor_index==0)[0]
	g.state.tower.selected_room_id=room.room_id;g.state.tower.phase=&"deploy"
	var plan:=DeploymentPlan.new(g);plan.place(ids[0],SynergyCatalog.OFFERING_POINT);plan.place(ids[1],Vector2(120,250));plan.place(ids[2],Vector2(120,600))
	var b:=BattleManager.new();b.auto_start=false;tree.root.add_child(b);b.set_physics_process(false)
	var status:=[];c.start_battle(plan,b);c.session.settled.connect(func(_r,st):status.append(st))
	var t:=0.0
	while not b.finished and t<120:b.simulate(1.0/30);t+=1.0/30
	var paid: float=0.0;var stl:=BattleSettlement.new()
	for id in ids.slice(1):
		if b.result.dead_member_ids.has(id):paid+=stl.death_loss(g,g.get_member(id))
	verify(status==[BattleSettlement.Status.APPLIED] and room.cleared,"신앙: the battle settles even when the 사도 wins alone (%s)"%[status])
	verify(g.get_member(ids[0])==null and int(g.state.synergy_state.get("offerings",0))==UnitRarity.tier(50),"신앙 재물: the offered unit leaves the guild and adds its 재물")
	verify(is_equal_approx(100-g.state.player_hp,paid),"신앙 재물: its fall costs no player HP (lost %.1f, others %.1f)"%[100-g.state.player_hp,paid])
	b.queue_free()
	# 대전: one battle, two guilds; each settle takes only its own offered unit.
	var g1:=GuildManager.new(RunState.new());var g2:=GuildManager.new(RunState.new());var a1: String=g1.create_member(50).member_id;var a2: String=g2.create_member(50).member_id
	var on:=Node.new();on.set_meta("jet_gone",[a1,a2])
	SynergyCatalog.settle_jet(g1,on);SynergyCatalog.settle_jet(g2,on)
	verify(g1.get_member(a1)==null and g2.get_member(a2)==null and not on.has_meta("jet_gone"),"대전 신앙 재물: both players' offered units leave their guilds")
	on.free()
## 길드 계획: hidden scroll bars; a drag over a unit card is not a tap; a synergy tap opens its sheet
## over the window's own layer.
func plan_scroll_taps(tree: SceneTree) -> void:
	var c:=TowerController.new();c.new_run(19,73);c.guild.state.guild_plan.assign([0,1])
	var w:=GuildPlanWindow.open(tree,c.guild);await tree.process_frame;await tree.process_frame
	var list: ScrollContainer=w.find_child("UnitList",true,false);var row: ScrollContainer=w.find_child("PlanSynergies",true,false)
	verify(list.vertical_scroll_mode==ScrollContainer.SCROLL_MODE_SHOW_NEVER and row.horizontal_scroll_mode==ScrollContainer.SCROLL_MODE_SHOW_NEVER,"길드 계획: list and synergy row scroll without bars")
	var card=list.find_children("*","",true,false).filter(func(n):return n is GuildPlanWindow.UnitCard)[0];var taps:=[0];card.tapped.connect(func():taps[0]+=1)
	var ev:=func(at: Vector2,down: bool) -> InputEventMouseButton:
		var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;e.position=Vector2(20,20);e.global_position=at;return e
	card._gui_input(ev.call(Vector2(100,500),true));card._gui_input(ev.call(Vector2(100,440),false))
	verify(taps[0]==0,"길드 계획: a scroll drag over a unit card does not pick it")
	card._gui_input(ev.call(Vector2(100,500),true));card._gui_input(ev.call(Vector2(102,503),false))
	verify(taps[0]==1,"길드 계획: a tap on a unit card picks it")
	var entry=row.find_children("*","",true,false).filter(func(n):return n is SynergyView.Entry)[0]
	var t:=InputEventMouseButton.new();t.button_index=MOUSE_BUTTON_LEFT;t.pressed=true;t.position=Vector2(10,10);entry._gui_input(t)
	var u:=t.duplicate();u.pressed=false;entry._gui_input(u);await tree.process_frame
	var sheet: Node=w.get_parent().get_node_or_null("SynergyDetail")
	verify(sheet!=null,"길드 계획: a synergy tap opens its sheet on the window's layer")
	w.get_parent().queue_free();await tree.process_frame
## 길드 확장 level ups (출정 · 인원 한도 · 모집 강화) open the level-up show; a tap skips it.
func growth_level_show(tree: SceneTree) -> void:
	var c:=TowerController.new();c.new_run(19,73);c.guild.state.gold=99999
	var room=c.guild.state.tower.map.rooms.values().filter(func(r):return r.room_type==RoomType.SHOP)[0];c.guild.state.tower.selected_room_id=room.room_id;c.guild.state.tower.phase=&"shop"
	var p:=GuildManagementPanel.new();p.controller=c;tree.root.add_child(p);p.show_tab("upgrade");await tree.process_frame
	var shows: Callable=func():return tree.root.get_children().filter(func(n):return n is GrowthLevelUp)
	if not c.content.can_manage():verify(false,"growth show: the shop allows guild growth");p.queue_free();return
	p._expand(&"odds_upgrade");await tree.process_frame
	verify(shows.call().is_empty() and c.guild.state.odds_progress==GrowthRules.ODDS_STEP,"a 모집 강화 buy without a new level: no show")
	while c.guild.state.odds_level==0:p._expand(&"odds_upgrade")
	await tree.process_frame
	var up: Array=shows.call()
	verify(up.size()==1 and up[0].title=="모집 강화" and "Lv.1 → Lv.2" in up[0].detail,"모집 강화 level up: the show, Lv.1 → Lv.2")
	var click:=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_LEFT;click.pressed=false;up[0]._input_on_view(click)
	for i in range(20):await tree.process_frame
	verify(shows.call().is_empty(),"a tap skips the level-up show")
	p._expand(&"sortie_upgrade");await tree.process_frame;up=shows.call()
	verify(up.size()==1 and up[0].title=="출정 가능 수","출정 가능 수 level up: the show")
	p._expand(&"roster_upgrade");await tree.process_frame;up=shows.call()
	verify(up.size()==1 and up[0].title=="길드 인원 한도","길드 인원 한도 level up: one show at a time")
	for n in up:n.queue_free()
	p.queue_free()
## A card still gliding back when the loadout closes is not left on the overlay (it stayed on the
## deployment screen).
func loadout_drag_cleared(tree: SceneTree) -> void:
	var t:=TowerController.new();t.new_run(19,73)
	var panel:=CardLoadoutPanel.new();tree.root.add_child(panel);panel.open(t.guild);await tree.process_frame
	var thumb=panel.slots.get_child(0);panel.flights.hold(thumb,&"shield",Vector2(100,100),Vector2(60,90),.1,1.0,Color(0,0,0,0))
	verify(panel.flights.held.size()==1,"a dragged card is drawn on the overlay")
	panel.hide();await tree.process_frame;await tree.process_frame
	verify(panel.flights.held.is_empty(),"the loadout closed: the dragged card leaves the overlay")
	verify(ResultLines.style("유닛 손실 3명")[0]=="dead_unit" and ArenaIcon.texture("result_flag")!=null and ArenaIcon.texture("result_flag").resource_path.ends_with(".png"),"defeat: 유닛 손실 skull, 결과 확인 flag art")
	panel.queue_free()
	# The shop's 강화 tab fits a 360x740 phone without scrolling.
	var root: Window=tree.root;var old: Vector2i=root.size;root.size=Vector2i(360,740)
	var s=load("res://scenes/tower.tscn").instantiate();root.add_child(s);s.controller.new_run(19,73);s.show_map();await tree.process_frame
	var room=s.controller.guild.state.tower.map.rooms.values().filter(func(r):return r.room_type==RoomType.SHOP)[0]
	s.controller.select_room(room.room_id);s._show_selected_room();s.content_screen.content_tab="upgrade";s.content_screen.render()
	for i in range(6):await tree.process_frame
	var sc: ScrollContainer=s.content_screen.scroll
	verify(sc.get_v_scroll_bar().max_value<=sc.size.y+1,"shop 강화 tab: no scroll at 360x740 (%d/%d)"%[sc.get_v_scroll_bar().max_value,sc.size.y])
	s.queue_free();root.size=old
## 아이템 가이드: an item's stat lines judged for a unit, shown on the cards while it is dragged.
func item_fit(tree: SceneTree) -> void:
	var it: Callable=func(k):return ItemCatalog.get_item(k)
	var no_area: Array=CharacterCatalog.playable().filter(func(t):return not ItemFit.profile(t).tags.has(&"area"))
	verify(ItemFit.profile(66).tags.has(&"area") and ItemFit.judge(it.call(&"broadBlade"),66)==ItemFit.GOOD and not no_area.is_empty() and ItemFit.judge(it.call(&"broadBlade"),no_area[0])==ItemFit.POOR,"범위 item: good for 태초의 고래, bad without area")
	verify(ItemFit.judge(it.call(&"leatherArmor"),4)==ItemFit.GOOD and ItemFit.judge(it.call(&"leatherArmor"),1)==ItemFit.OKAY,"defence: good for a tank, okay for others")
	verify(ItemFit.judge(it.call(&"tyrantArmor"),4)==ItemFit.GREAT,"two tank lines on a tank: very good")
	verify(ItemFit.judge(it.call(&"staff"),0)==ItemFit.POOR and ItemFit.judge(it.call(&"woodSword"),0)==ItemFit.GOOD,"magic on a physical unit: bad; physical: good")
	verify(ItemFit.judge(it.call(&"warmNecklace"),5)==ItemFit.GOOD and ItemFit.judge(it.call(&"warmNecklace"),0)==ItemFit.OKAY,"healing: good for a support")
	verify([43,51,70].all(func(t):return ItemFit.judge(it.call(&"hawkFeather"),t)>=ItemFit.GOOD) and ItemFit.judge(it.call(&"hawkFeather"),4)==ItemFit.OKAY,"move speed: good for 팽이 / 스키 마스터 / 폭풍의 기사")
	verify(ItemFit.judge(it.call(&"redThorn"),0)==ItemFit.OKAY,"crit on anyone: okay")
	var luck: Array=ItemCatalog.current().map(func(k):return ItemCatalog.get_item(k)).filter(func(i):return i.luck_bonus>0 and ItemFit.lines(i,0).size()==1)
	verify(not luck.is_empty() and [8,44].all(func(t):return ItemFit.judge(luck[0],t)==ItemFit.GOOD) and ItemFit.judge(luck[0],0)==ItemFit.OKAY,"luck: good for 가위바위보 마스터 and 바운티 헌터")
	verify(ItemFit.judge(it.call(&"warmNecklace"),67)==ItemFit.GOOD,"healing taken: good for 저주받은 자")
	verify(ItemFit.SUMMONERS.keys().all(func(t):return ItemFit.judge(it.call(&"summonBell"),t)==ItemFit.GREAT and ItemFit.judge(it.call(&"tamerWhistle"),t)==ItemFit.GOOD) and ItemFit.judge(it.call(&"tamerWhistle"),0)==ItemFit.POOR and ItemFit.judge(it.call(&"tamerWhistle"),11)==ItemFit.OKAY,"소환수 items: very good on summoners (마나 가디언 etc.), okay on 야생 units (신수), bad on others")
	verify(ItemFit.judge(it.call(&"lifeChalice"),16)==ItemFit.GOOD and ItemFit.judge(it.call(&"lifeChalice"),60)==ItemFit.OKAY and ItemFit.judge(it.call(&"lifeChalice"),0)==ItemFit.POOR,"주는 치유량: good for 성기사, okay for units that heal on the side, bad for others")
	var element_unit: int=CharacterCatalog.playable().filter(func(t):return UnitStatTable.ELEMENTS.any(func(e):return ItemFit.profile(t).tags.has(e)))[0]
	verify(ItemFit.judge(it.call(&"ether"),element_unit)==ItemFit.GOOD,"all elements: good for an element user")
	# The panel: badges while an item is held, gone after the drop.
	var c:=TowerController.new();c.new_run(19,73);var item: ItemInstance=c.content.inventory.give(&"leatherArmor")
	var p:=GuildManagementPanel.new();p.controller=c;tree.root.add_child(p);p.show_tab("inventory");await tree.process_frame
	p._show_fit(&"leatherArmor")
	var badges: Array=p.roster.get_children().map(func(card):return card.get_node_or_null("ItemFit"))
	verify(badges.size()>0 and badges.all(func(b):return b!=null) and range(badges.size()).all(func(i):return badges[i].verdict==ItemFit.judge(ItemCatalog.get_item(&"leatherArmor"),c.guild.get_member(String(p.roster.get_child(i).name)).unit_type_id)),"아이템 가이드: every unit card shows its verdict")
	p.selected_member_id=String(p.roster.get_child(0).name);p._inspect(item.item_id);await tree.process_frame
	var tag: Node=p.card_detail.action.get_node_or_null("FitTag");var want: int=ItemFit.judge(ItemCatalog.get_item(&"leatherArmor"),c.guild.get_member(p.selected_member_id).unit_type_id)
	verify(p.card_detail.action.text=="장착" and p.card_detail.action.has_node("UnitIcon") and tag!=null and tag.get_child(0).text==ItemFit.NAMES[want],"detail button: unit icon, 장착, verdict")
	p.card_detail.hide()
	p._clear_fit();verify(p.roster.get_children().all(func(card):return card.get_node_or_null("ItemFit")==null),"the verdicts go when the item is let go")
	p.queue_free()
## 길드 계획: the window adds and removes planned units (up to 10), shows their synergies, the
## filter keeps units of the lit synergies, and planned recruit candidates glow.
func guild_plan(tree: SceneTree) -> void:
	var c:=TowerController.new();c.new_run(19,73)
	var w: GuildPlanWindow=GuildPlanWindow.open(tree,c.guild);await tree.process_frame
	var cells: Array=w.unit_grid.get_children()
	verify(cells.size()==CharacterCatalog.playable().size() and cells.map(func(x):return x.type)==UnitRarity.sorted(CharacterCatalog.playable()),"길드 계획: every unit, by grade")
	verify((w.unit_grid.columns==4 or tree.root.get_visible_rect().size.x>=500) and cells.all(func(x):return x is GuildPlanWindow.UnitCard),"the list: recruit-style cards with synergies, four a row on a phone")
	for x in cells.slice(0,12):x.tapped.emit()
	verify(c.guild.state.guild_plan.size()==GuildPlanWindow.SLOTS and w.count_label.text=="10/10","the plan holds 10")
	var first: int=c.guild.state.guild_plan[0]
	var rows: Array=SynergyCatalog.summary(c.guild.state.guild_plan)
	verify(w.unit_grid.get_children().filter(func(x):return x.type==first)[0].planned and w.synergy_flow.get_child_count()==rows.size() and range(rows.size()).all(func(i):return (w.synergy_flow.get_child(i).material!=null)==(rows[i].tier==0)),"planned units marked; their synergies in one row, the ones not on grey")
	w.slots_grid.get_child(0).tapped.emit();verify(not first in c.guild.state.guild_plan and c.guild.state.guild_plan.size()==9,"a tap on a slot takes it out")
	var key: StringName=SynergyCatalog.ORDER[0];w.filters.append(key);w.refresh()
	verify(w.unit_grid.get_children().all(func(x):return key in SynergyCatalog.of(x.type)) and w.filter_button.text=="필터 1","필터 keeps the synergy's units; its count by the button")
	w._open_filter();await tree.process_frame;var chips: Array=w.filter_layer.find_children("*","",true,false).filter(func(n):return n is GuildPlanWindow.FilterChip)
	verify(chips.size()==SynergyCatalog.ORDER.size() and chips[0].lit and not chips[1].lit,"the filter lists every synergy, the chosen one lit")
	# A phone tap comes as a touch and an emulated click: it must count once.
	var touch:=InputEventScreenTouch.new();touch.pressed=false;var click:=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_LEFT;click.pressed=false
	chips[1]._gui_input(touch);chips[1]._gui_input(click);verify(w.filters.size()==2 and w.filter_button.text=="필터 2" and chips[1].lit,"a second synergy: one phone tap turns it on once")
	var sub: Array=chips.filter(func(x):return not x.lit and not SynergyCatalog.is_main(x.key));var main: Array=chips.filter(func(x):return not x.lit and SynergyCatalog.is_main(x.key))
	verify(sub.all(func(x):return x.material!=null) and main.all(func(x):return x.material==null) and chips[1].material==null,"the filter: sub synergies that are off are grey")
	chips[0].tapped.emit();chips[1].tapped.emit();verify(w.filters.is_empty() and w.filter_button.text=="필터","a tap again turns it off")
	w.closed.emit();await tree.process_frame
	var saved: Dictionary=JSON.parse_string(JSON.stringify(SaveSnapshotBuilder.capture(c,"plan",1).document))
	var back: SaveLoadResult=SaveSnapshotLoader.restore(saved.duplicate(true));verify(back.ok() and back.run.guild_plan==c.guild.state.guild_plan,"the plan is saved with the run")
	saved.run.guild_plan=[0,0];verify(not SaveSnapshotLoader.restore(saved).ok(),"a plan with a unit twice rejects")
	# The recruit room: planned candidates glow.
	var room: RoomState=c.guild.state.tower.map.rooms.values().filter(func(r):return r.room_type==RoomType.RECRUIT)[0];c.content.apply_recruit_lock(room)
	c.guild.state.guild_plan.clear();c.guild.state.guild_plan.append(room.recruit.offers[1].unit_type_id)
	c.guild.state.tower.selected_room_id=room.room_id;c.guild.state.tower.phase=&"recruit"
	var s:=TowerContentScreen.new();s.controller=c;tree.root.add_child(s);await tree.process_frame;await tree.process_frame
	var grid: Node=s.find_child("Candidates",true,false)
	var glows: Array=grid.get_children().map(func(cell):var g=cell.get_child(0).get_node_or_null("PlanGlow");return g.col if g!=null else Color(0,0,0,0))
	var owned: Array=c.guild.all_members().map(func(m):return m.unit_type_id)
	verify(glows[1]==UnitRarity.color(room.recruit.offers[1].unit_type_id) and range(5).all(func(i):return i==1 or (glows[i]==UnitRarity.color(room.recruit.offers[i].unit_type_id))==(room.recruit.offers[i].unit_type_id in owned)) and s.find_child("GuildPlan",true,false)!=null,"recruit room: planned and owned candidates glow in their grade colour; 길드 계획 is there")
	s.queue_free()
func recruit_rolls_on_entry() -> void:
	var c:=TowerController.new();c.new_run(19,73)
	var rooms: Array=c.guild.state.tower.map.rooms.values().filter(func(r):return r.room_type==RoomType.RECRUIT)
	verify(not rooms.is_empty() and rooms.all(func(r):return r.recruit==null),"recruit rooms are not rolled when the run starts")
	c.guild.state.odds_level=GrowthRules.ODDS_COSTS.size();var top: Dictionary=GrowthRules.recruit_odds(c.guild.state)
	c.content.apply_recruit_lock(rooms[0])
	verify(rooms[0].recruit!=null and rooms[0].recruit.offers.size()==TowerContentService.RECRUIT_SLOTS and rooms[0].recruit.offers.all(func(o):return int(top.get(c.guild.definition(o.unit_type_id).recruit_tokens,0))>0),"a recruit room rolls on entry with the guild's current odds")

## 멀티: recruit rooms roll on entry too, so a 모집 잠금 comes back in the next round's recruit room.
func multi_recruit_lock() -> void:
	var m:=MultiMatch.new(41);var c: TowerController=m.players[0]
	var find:=func() -> RoomState:
		var map: TowerMapState=c.guild.state.tower.map
		for id in map.floors[map.floors.size()-1].room_ids:
			if map.get_room(id).room_type==RoomType.RECRUIT:return map.get_room(id)
		return null
	var first: RoomState=find.call()
	verify(first!=null and first.recruit==null,"멀티: recruit room not rolled before entry")
	c.select_room(first.room_id);var kept: Array=first.recruit.offers.map(func(o):return o.unit_type_id)
	verify(c.content_action(&"lock_recruit").ok and c.content.recruit_locked(),"멀티: lock the recruit list");c.return_map()
	m._open_round();var next: RoomState=find.call();c.select_room(next.room_id)
	verify(next!=first and next.recruit.offers.map(func(o):return o.unit_type_id)==kept and c.guild.state.recruit_lock.is_empty(),"멀티: locked list comes back in the next round's recruit room")

## 멀티: a phone whose socket died without a close lost what was relayed to it; when it comes back
## the host sends the last result, its phase and the last turning point log again, and a result
## of an older round settles nothing.
func multi_resend() -> void:
	var net:=MultiNet.new();net.seat=0;net.roster=[{"seat":0},{"seat":1}];net.game=MultiMatch.new(51);net.game.remote=1;net.rejoin_left=1 # sends wait in `pending`
	net.last_result={"t":"result","round":0,"winner":0,"units":[{},{}]};net.last_tp={"t":"tp_resolve","serial":3,"log":[]}
	net._received({"t":"back"})
	var kinds: Array=net.pending.map(func(m):return String(m.t))
	verify(kinds.size()>=3 and kinds[0]=="result" and "round" in kinds and kinds[-1]=="tp_resolve","멀티: the host sends the last result, its phase and the last turning point log again when the guest is back")
	net.free()
	var guest:=MultiMatch.new(52);guest.follower=true;guest.local=1;guest.phase=MultiMatch.Phase.BATTLE;guest.round_no=3
	guest.follow({"t":"result","round":2,"results":[{"winner":0,"units":[{},{}]}]})
	verify(guest.phase==MultiMatch.Phase.BATTLE,"멀티: a result sent again from an older round settles nothing")
	var g:=MultiNet.new();g.seat=1;g.roster=[{"seat":0},{"seat":1}];g.game=guest;g.rejoin_left=1;guest.ready=[true,true];g.last_guest={"phase":guest.phase,"message":{"t":"submit"}}
	g._received({"t":"back"})
	verify(g.pending.size()==1 and g.pending[0].t=="submit","멀티: the guest sends its last phase message again when the host is back")
	g.free()
	# A player who left reads 0 HP on every phone (the host sets it; the others on "gone").
	var follow:=MultiMatch.new(5,3);follow.follower=true;follow.local=2
	var gn:=MultiNet.new();gn.seat=2;gn.roster=[{"seat":0},{"seat":1},{"seat":2}];gn.game=follow
	gn._received({"t":"gone","seat":0})
	verify(follow.players[0].guild.state.player_hp==0 and follow.players[1].guild.state.player_hp>0,"멀티: a player who has left has 0 HP on the other phones too")
	gn.free()

## 멀티 대전 for 3-4 players (0.116.110): random pairs each round, the odd one out fights another
## player's 분신 (that player is not touched), bot-only battles run unseen on the host, players at
## 0 HP are out with their place, the last one in wins.
## 대전 신앙: an offering gives 3 times its 재물. 이자: 700 G per 1000 G held, up to 10000 G.
func multi_jet(tree: SceneTree) -> void:
	verify(MultiMatch.interest(999)==0 and MultiMatch.interest(2500)==1300 and MultiMatch.interest(10000)==6500 and MultiMatch.interest(25000)==6500,"이자: 650 G per 1000 G, at most 6500 G")
	WalletBar.show_interest=true;var bar:=WalletBar.new();bar.guild=GuildManager.new(RunState.new());bar.guild.state.gold=3970;tree.root.add_child(bar);bar.size=Vector2(360,70)
	var tap:=InputEventMouseButton.new();tap.button_index=MOUSE_BUTTON_LEFT;tap.pressed=true;tap.position=Vector2(40,40);bar._gui_input(tap)
	verify(bar.mouse_filter==Control.MOUSE_FILTER_STOP and is_instance_valid(bar.gold_popup),"대전 재화창: tapping the gold opens its 이자 popup")
	if is_instance_valid(bar.gold_popup):bar.gold_popup.queue_free()
	bar.free();WalletBar.show_interest=false
	var m:=MultiMatch.new(71,2);m.bots.assign([MultiBot.new(1)]);m.stage=tree.root
	var g:GuildManager=m.players[0].guild;g.state.guild_members.clear()
	for t in [16,19,37,0]:g.create_member(t)
	g.state.sortie_level+=1;m._bots_act();m.rooms_ready(0)
	var form: Array=m.auto_formation(0)
	for f in form:
		if g.get_member(f.member_id).unit_type_id==0:f.position=SynergyCatalog.OFFERING_POINT
	m.submit(0,form)
	var b:=BattleManager.new();b.auto_start=false;tree.root.add_child(b);b.set_physics_process(false)
	verify(m.launch(b,m.battle_seed) and int(g.state.synergy_state.get("offerings",0))==UnitRarity.tier(0)*SynergyCatalog.OFFERING_PVP,"대전 신앙: a 일반 offering gives 재물 3")
	b.free()
## 봇: marked as one, its units deal 20% less damage, a loss to it costs half the HP.
func multi_bots(tree: SceneTree) -> void:
	var m:=MultiMatch.new(71,3);m.bots.assign([MultiBot.new(1),MultiBot.new(2)]);m.stage=tree.root
	m.set_profile(1,0,"봇 1");m.set_profile(2,0,"도우미")
	verify(m.name_of(1)=="봇 1" and m.name_of(2)=="도우미 (봇)" and m.name_of(0)==String(m.profiles[0].name),"봇: its name says so")
	m._bots_act();m.rooms_ready(0);m.submit(0,[])
	var b:=BattleManager.new();b.auto_start=false;tree.root.add_child(b);b.set_physics_process(false)
	var p: int=m.pair_of(0);var side: int=0 if int(m.pairs[p].a)==0 else 1
	verify(m.launch(b,m.battle_seed) and not b.team_damage.has(side) and is_equal_approx(float(b.team_damage.get(1-side,0)),MultiMatch.BOT_DAMAGE),"봇: its side deals 80% damage")
	var d:=duel(tree,[[0,0,Vector2(300,400)],[0,1,Vector2(400,400)]])
	var full: float=d.damage_resolver.resolve(d.units[0],d.units[1],100,{"dmg":&"basic","critical":false,"impulse":0}).resolved_damage
	d.team_damage={0:MultiMatch.BOT_DAMAGE}
	var less: float=d.damage_resolver.resolve(d.units[0],d.units[1],100,{"dmg":&"basic","critical":false,"impulse":0}).resolved_damage
	verify(full>0 and absf(less-full*MultiMatch.BOT_DAMAGE)<=1,"봇: a hit deals 80%% (%.1f of %.1f)"%[less,full])
	d.free()
	# The round: player 0 loses to the bot.
	var foe: int=m.opponent(0);var hp: float=m.players[0].guild.state.player_hp
	m.results={};for q in range(m.pairs.size()):m.results[q]={"winner":foe if q==p else int(m.pairs[q].a),"units":[{},{}]}
	m._settle_all(m.results)
	verify(m.is_bot(foe) and is_equal_approx(hp-m.players[0].guild.state.player_hp,roundf(MultiMatch.LOSS_HP*MultiMatch.BOT_LOSS)),"봇: a loss to it costs half the HP, whole (%.1f)"%(hp-m.players[0].guild.state.player_hp))
	b.free()
func multi_players(tree: SceneTree) -> void:
	var m:=MultiMatch.new(71,3);m.bots.assign([MultiBot.new(1),MultiBot.new(2)]);m.stage=tree.root
	verify(m.count==3 and m.pairs.size()==2 and m.pairs.filter(func(p):return p.ghost).size()==1 and m.pairs.all(func(p):return p.a!=p.b),"3 players: one battle and one 분신 battle a round")
	var ghost_pair: Dictionary=m.pairs.filter(func(p):return p.ghost)[0]
	var copied: int=int(ghost_pair.b);var copied_hp: float=m.players[copied].guild.state.player_hp
	m._bots_act();m.rooms_ready(0)
	verify(m.phase==MultiMatch.Phase.PREP and m.ready[1] and m.ready[2],"everyone ready: 전투 준비, the bots have deployed")
	m.submit(0,[])
	verify(m.phase==MultiMatch.Phase.BATTLE and m.battles.size()==range(m.pairs.size()).filter(func(p):return not 0 in m.fighters(p)).size(),"the host's battle with no person in it starts unseen")
	var b:=BattleManager.new();b.auto_start=false;tree.root.add_child(b);b.set_physics_process(false)
	verify(m.launch(b,m.battle_seed) and m.battle==b,"the local player's battle")
	# 관전: the other pair's battle replayed here comes out as the real one.
	var other: int=range(m.pairs.size()).filter(func(p):return not 0 in m.fighters(p))[0]
	# It is watched late: the replay runs unseen up to the real battle's time, then live with it.
	for i in range(6*60):m.advance(1.0/60)
	var w:=BattleManager.new();w.auto_start=false;tree.root.add_child(w);w.set_physics_process(false)
	verify(not m.can_watch(m.pair_of(0)) and m.watch(w,other) and m.watch_pair==other,"멀티: another pair's battle can be watched (not one's own)")
	var live_at: float=-1;var real_at: float=-1
	for i in range(240*60):
		if m.phase!=MultiMatch.Phase.BATTLE and w.finished:break
		if not b.finished:b.simulate(1.0/60)
		if not w.finished:w._physics_process(1.0/60)
		if live_at<0 and m.watch_live:live_at=w.clock.elapsed;real_at=m.battles[other].clock.elapsed if is_instance_valid(m.battles.get(other)) and not m.results.has(other) else -1.0
		if m.phase==MultiMatch.Phase.BATTLE:m.advance(1.0/60)
	verify(live_at>5 and (real_at<0 or absf(real_at-live_at)<.5),"관전 opens where the battle is now (%.1f s, the real one at %.1f s), not from its start; once it is over, it plays on from where it is"%[live_at,real_at])
	var real: Dictionary=m.results.get(other,{})
	var seen: Array=[[],[]]
	for u in w.units:
		if not u.source_member_id.is_empty() and u.alive:seen[u.team].append(u.source_member_id)
	var kept: Array=[[],[]]
	for side in range(2):
		for id in real.get("units",[{},{}])[side]:
			if float(real.units[side][id].current_hp)>0:kept[side].append(id)
	verify(w.finished and not real.is_empty() and seen.map(func(x):x.sort();return x)==kept.map(func(x):x.sort();return x),"멀티: the watched replay ends as the real battle (the same units left)")
	w.free()
	verify(m.phase in [MultiMatch.Phase.RESULT,MultiMatch.Phase.OVER] and m.results.size()==2,"the round settles once both battles are done")
	var hit: bool=int(ghost_pair.a)!=copied and m.hp_lost[copied]>0 and m.pair_of(copied)<0
	verify(not hit,"the 분신's player loses nothing for its copy's battle")
	b.queue_free()
	var four:=MultiMatch.new(72,4)
	verify(four.pairs.size()==2 and not four.pairs.any(func(p):return p.ghost) and range(4).all(func(i):return four.opponent(i)>=0),"4 players: two battles, everyone has an opponent")
	four.player_left(3);verify(four.out[3] and four.places[3]==4 and four.alive().size()==3,"a player who leaves is out in last place")
	four.players[2].guild.state.player_hp=0;four._eliminate([2]);verify(four.places[2]==3,"the next one out takes the next place")
	four.player_left(1);verify(four.phase==MultiMatch.Phase.OVER and four.winner==0 and four.places[0]==1 and four.places[1]==2,"the last one in wins (1위)")
	var later:=MultiMatch.new(73,3);later.round_no=1;later.last_foe.assign([1,0,-1]);later._pair_up()
	verify(later.pairs.size()==2,"pairs again each round")

## 멀티 대전 (0.116.50): after a battle the 마법 토큰 상점 opens with 학회 on, and 현상금 · 탐욕 gold, the
## 현상금 card's gold and the items that pay after a battle (황금 거위) come as in the tower.
## 대전 team 1 (on the right) sees itself as 아군 in the stats, listed first.
func multi_view_team(tree: SceneTree) -> void:
	var b:=BattleManager.new();b.auto_start=false;b.view_team=1;tree.root.add_child(b)
	var entries: Array[Dictionary]=[]
	for team in range(2):entries.append({"data":CharacterCatalog.all()[5],"team":team,"position":Vector2(200+team*400,400)})
	b.start_battle(entries,3);b.simulate(.5);b.finish_with_reason(BattleEndReason.Value.DEFEAT,1)
	for i in range(400):
		if b.result!=null:break
		b.simulate(1.0/60)
	var rows: Array=b.result.stats
	verify(rows.size()==2 and int(rows[0].team)==1 and rows[0].group=="아군" and rows[1].group=="적","대전 stats: team 1's own units are 아군, first")
	b.free()
func multi_after_battle() -> void:
	var m:=MultiMatch.new(61);var g: GuildManager=m.players[0].guild
	var b:=BattleManager.new();b.synergy_tiers={0:{SynergyCatalog.MAGIC:1}};m.battle=b;m.last_winner=0
	var ids: Array=g.all_members().map(func(x):return x.member_id)
	var goose:=InventoryService.new(g.state).give(&"goldenGoose");goose.equipped_to_member_id=ids[0]
	var gold: int=g.state.gold
	m._settle_synergies(0,[{ids[0]:{"current_hp":10.0,"bounty":30,"greed":20},ids[1]:{"current_hp":0.0}},{"x":{"current_hp":0.0,"card_bounty":40}}])
	verify(SynergyCatalog.magic_shop(g.state).get("open",false) and not SynergyCatalog.magic_shop(g.state).offers.is_empty(),"멀티: 학회 opens the 마법 토큰 상점 after a battle")
	verify(g.state.gold-gold==90+ItemTuning.GOOSE_GOLD,"멀티: 현상금, 탐욕, the 현상금 card and 황금 거위 pay their gold")
	b.free()

## 커스텀 전투 터닝포인트 (0.116.51): opened by hand, every active card, no time limit, each card
## playable again, ally and enemy cards on any unit.
func custom_turning(tree: SceneTree) -> void:
	var cs:=CustomBattleScreen.new();tree.root.add_child(cs)
	cs.setup.add(0,1,Vector2(200,400));cs.setup.add(1,1,Vector2(220,480));cs.setup.add(0,2,Vector2(600,400))
	cs.start_battle();var b: BattleManager=cs.battle;b.set_physics_process(false)
	verify(b.endgame_at<0 and is_instance_valid(cs.endgame_button),"커스텀 전투: no 게임 종료 단계 until its button")
	cs.open_turning_point()
	for i in 200:
		b.simulate(1.0/60)
		if b.turning.is_paused():break
	var tp: TurningPointManager=b.turning
	verify(tp.is_paused() and tp.sandbox and tp.no_time_limit and tp.current.enemy_plans.is_empty(),"커스텀: 터닝포인트 opens by hand, no time limit")
	b.simulate(100);tp.advance(100)
	verify(tp.is_paused(),"…and waits however long it takes")
	var ids: Dictionary={}
	for id in tp.hand:ids[tp.guild.state.get_strategy_card(id).kind]=id
	verify(ids.has(&"windstorm") and ids.has(&"meteor") and not ids.has(&"disrupt"),"every active card is in hand")
	var a: BattleUnit=b.units[0];var e: BattleUnit=b.units[2]
	a.current_hp=a.max_hp*.5;e.current_hp=e.max_hp*.5
	verify(tp.play(ids.mango,e.actor_id()).code==StrategyCardExecutor.Code.OK and e.current_hp>e.max_hp*.5,"an ally card on a unit of any team")
	verify(tp.play(ids.mango,a.actor_id()).code==StrategyCardExecutor.Code.OK and a.current_hp>a.max_hp*.5,"…played again: every card stays in hand")
	verify(tp.play(ids.bounty,b.units[1].actor_id()).code==StrategyCardExecutor.Code.OK and b.units[1].state_value("cardBountyTime")>0,"an enemy card on a unit of any team")
	tp.current.selected_actor_id=a.actor_id()
	var ehp: float=e.current_hp;var bhp: float=b.units[1].current_hp
	verify(tp.play(ids.windstorm).code==StrategyCardExecutor.Code.OK,"instant cards play for the chosen unit's side")
	verify(tp.play(ids.evade,a.actor_id()).code==StrategyCardExecutor.Code.OK,"전투 회피 on a custom unit")
	verify(tp.press_resume() and not b.clock.is_turning_paused(),"전투 재개")
	b.simulate(1.0/60)
	verify(e.current_hp<ehp and is_equal_approx(b.units[1].current_hp,bhp) and a.invincible_remaining>0,"강풍 hits the other side only; 전투 회피 dashes")
	cs.queue_free()
	# Bosses use their own strategy at a custom turning point (왕실 전사: 도약 then 축복).
	cs=CustomBattleScreen.new();tree.root.add_child(cs)
	cs.setup.add(CharacterCatalog.ROYAL_WARRIOR,1,Vector2(200,400));cs.setup.add(0,2,Vector2(600,400))
	cs.start_battle();b=cs.battle;b.set_physics_process(false);cs.open_turning_point()
	for i in 200:
		b.simulate(1.0/60)
		if b.turning.is_paused():break
	tp=b.turning;var boss: BattleUnit=b.units[0]
	var plan: EnemyTurningPlan=tp.current.enemy_plans[0] if tp.current.enemy_plans.size()==1 else null
	verify(plan!=null and plan.plan_type==EnemyTurningPlan.LEAP and EnemyPlanExecutor.find_enemy(b,plan.source_enemy_id)==boss and EnemyStrategyView.plan_for(b,boss.actor_id())==plan,"커스텀: a boss shows its own strategy (도약)")
	tp.press_resume();b.simulate(1.0/60)
	verify(plan.executed and String(boss.strategy_cast.get("kind",""))==String(EnemyTurningPlan.LEAP),"…and uses it on resume")
	cs.queue_free()
	# 환상 in a custom battle (team 1): the forced turning point's end brings its comet.
	cs=CustomBattleScreen.new();tree.root.add_child(cs)
	cs.setup.add(5,1,Vector2(200,330));cs.setup.add(28,1,Vector2(200,470));cs.setup.add(0,2,Vector2(600,400))
	cs.start_battle();b=cs.battle;b.set_physics_process(false);cs.open_turning_point()
	for i in 200:
		b.simulate(1.0/60)
		if b.turning.is_paused():break
	var lit: bool=int(b.synergy_tiers.get(b.units[0].team,{}).get(SynergyCatalog.LIGHT,0))>0
	b.turning.press_resume()
	verify(lit and b.synergy_bombs.filter(func(x):return x.get("comet",false) and int(x.team)==b.units[0].team).size()==1,"커스텀: 환상's comet falls after a forced turning point")
	cs.queue_free()

## 거대 슬라임 (0.116.57): bursts and splits 4 times with a spray, split slimes deal 10% less per
## split, and every slime of the family uses 물컹한 박치기 at once.
func giant_slime(tree: SceneTree) -> void:
	var GS=load("res://scripts/abilities/giant_slime_ability.gd")
	var cs:=CustomBattleScreen.new();tree.root.add_child(cs)
	# The foe stands inside the burst but out of the spray's first step (shots hit on touching the icon).
	cs.setup.add(CharacterCatalog.GIANT_SLIME,1,Vector2(400,400));cs.setup.add(0,2,Vector2(505,400))
	cs.start_battle();var b: BattleManager=cs.battle;b.set_physics_process(false)
	b.simulate(1.0/60)
	var giant: BattleUnit=b.units[0];var foe: BattleUnit=b.units[1]
	var big: float=giant.combat_scale();var dmg0: float=giant.combat_stats.physical_damage;var hp0: float=giant.max_hp
	var foe_hp: float=foe.current_hp
	for u in [giant,foe]:u.defense_cooldown=99;u.stance=CombatStance.NORMAL;u.parry_cooldown=99
	b.damage_resolver.resolve(foe,giant,giant.current_hp*10,{"fixed":true})
	var shots: int=b.projectiles.filter(func(p):return p.kind=="slimeBlob").size()
	b.simulate(1.0/60)
	var slimes: Array=b.units.filter(func(u):return u.alive and u.data.type_id==CharacterCatalog.GIANT_SLIME)
	shots=b.projectiles.filter(func(p):return p.kind=="slimeBlob").size()
	verify(slimes.size()==2 and giant.alive and int(giant.state_value("slimeSplits"))==1 and shots==GS.SPRAY_COUNT and foe.current_hp<foe_hp and b.burst_queue.is_empty(),"거대 슬라임: it bursts, splits in two and sprays 8 shots")
	verify(is_equal_approx(giant.combat_stats.physical_damage,dmg0*.9) and is_equal_approx(slimes[1].combat_stats.physical_damage,dmg0*.9) and absf(giant.max_hp-hp0*GS.GIANT_SPLIT_HP)<1 and giant.combat_scale()<big and big>1.4,"…split slimes: damage -10%, HP 45%, smaller")
	# 물컹한 박치기 for every slime of the family at a custom turning point.
	cs.open_turning_point()
	for i in 200:
		b.simulate(1.0/60)
		if b.turning.is_paused():break
	var plans: Array=b.turning.current.enemy_plans
	verify(plans.size()==2 and plans.all(func(p):return p.plan_type==EnemyTurningPlan.BUMP and EnemyPlanExecutor.find_enemy(b,p.source_enemy_id)!=null),"…every slime of the family plans 물컹한 박치기")
	cs.queue_free()
	# The dash itself: one slime, one foe that holds still.
	cs=CustomBattleScreen.new();tree.root.add_child(cs)
	cs.setup.add(CharacterCatalog.GIANT_SLIME,1,Vector2(200,400));cs.setup.add(0,2,Vector2(460,400))
	cs.start_battle();b=cs.battle;b.set_physics_process(false);b.simulate(1.0/60)
	giant=b.units[0];foe=b.units[1]
	for u in [giant,foe]:u.defense_cooldown=99;u.stance=CombatStance.NORMAL;u.parry_cooldown=99;u.position=Vector2(200,400) if u==giant else Vector2(460,400)
	foe.stun_remaining=5;foe_hp=foe.current_hp
	var bump: EnemyTurningPlan=EnemyStrategyPlanner.exclusive(giant,0)
	verify(bump.plan_type==EnemyTurningPlan.BUMP and is_equal_approx(float(bump.metadata.damage),roundf(UnitStatTable.raw(giant,&"bump"))),"…물컹한 박치기 at the nearest foe")
	EnemyPlanExecutor.run(bump,giant,b)
	var bounced: bool=false;var pushed: float=0
	for i in 150:
		b.simulate(1.0/60)
		if giant.knockback_velocity.x<0:bounced=true
		pushed=maxf(pushed,foe.knockback_velocity.x)
		if giant.strategy_cast.is_empty() and i>70:break
	verify(foe.current_hp<foe_hp and bounced and pushed>100 and giant.position.x<460,"…the slime dashes, hits, bounces back; the foe is knocked back")
	cs.queue_free()
	# 4 splits at most: 16 slimes, the last only burst.
	cs=CustomBattleScreen.new();tree.root.add_child(cs)
	cs.setup.add(CharacterCatalog.GIANT_SLIME,1,Vector2(400,400));cs.setup.add(0,2,Vector2(700,700))
	cs.start_battle();b=cs.battle;b.set_physics_process(false);b.simulate(1.0/60)
	var most: int=0;var killer: BattleUnit=b.units[1];killer.invincible_remaining=999;killer.stun_remaining=999
	for round in 14:
		for u in b.units.filter(func(u):return u.alive and u.data.type_id==CharacterCatalog.GIANT_SLIME):
			u.invincible_remaining=0;u.defense_cooldown=99;u.parry_cooldown=99;b.damage_resolver.resolve(killer,u,u.current_hp*10+999,{"attack_token":"gs%d:%s"%[round,u.actor_id()],"fixed":true})
		for i in 3:b.simulate(1.0/60)
		most=maxi(most,b.units.filter(func(u):return u.alive and u.data.type_id==CharacterCatalog.GIANT_SLIME).size())
	verify(most==16 and b.units.filter(func(u):return u.alive and u.data.type_id==CharacterCatalog.GIANT_SLIME).is_empty(),"…splits 4 times (16 slimes), then the last ones die")
	verify(GS.damage_share(4)==.6 and TowerMapGenerator.CHAPTER_MINIBOSS[2]==CharacterCatalog.GIANT_SLIME and CharacterCatalog.GIANT_SLIME in CharacterCatalog.BOSS_TYPES,"…chapter 2 미니보스, never recruited")
	cs.queue_free()

## 검은 사냥꾼 (78): mark, revolver then dagger, 압도, 연막 · 단검 세례, 사냥꾼의 안개.
func black_hunter(tree: SceneTree) -> void:
	var cs:=CustomBattleScreen.new();tree.root.add_child(cs)
	cs.setup.add(CharacterCatalog.BLACK_HUNTER,1,Vector2(300,400));cs.setup.add(0,2,Vector2(560,400));cs.setup.add(1,2,Vector2(560,520))
	cs.start_battle();var b: BattleManager=cs.battle;b.set_physics_process(false);b.simulate(1.0/60)
	var h: BattleUnit=b.units[0];var tough: BattleUnit=b.units[1];var weak: BattleUnit=b.units[1]
	for u in b.units:u.defense_cooldown=99;u.stance=CombatStance.NORMAL;u.parry_cooldown=99
	for u in b.units.slice(1):if u.max_hp<weak.max_hp:weak=u
	for u in b.units.slice(1):if u!=weak:tough=u
	b.simulate(1.0/60)
	verify(&"hunter_fog" in b.trials and h.ability.marked(h)==weak and h.ability.choose_target(h,[tough,weak])==weak and weak.state_value("huntedTime")>0,"검은 사냥꾼 marks the lowest max-HP foe and its 사냥꾼의 안개 comes with it")
	verify(is_equal_approx(h.ability.incoming_factor(h,tough,{}),.7) and is_equal_approx(h.ability.incoming_factor(h,weak,{}),1.0),"…damage from unmarked foes -30%")
	tough.current_hp=1;var healed: float=CharacterAbility.restore_hp(tough,100)
	verify(is_equal_approx(healed,100*.2*tough.healing_received),"…사냥꾼의 안개: its foes heal 80%% less (%s)"%healed)
	var shots: int=b.projectiles.size();h.set_state("ammo",1);h.ability.release_basic(h)
	var bullet: BattleProjectile=b.projectiles[-1] if b.projectiles.size()>shots else null
	verify(bullet!=null and bullet.kind=="revolver" and bullet.piercing and bullet.velocity.length()>=1500 and bullet.hit_radius>=24*h.combat_scale()-.01,"…검은 리볼버: a big, fast round that pierces")
	verify(h.ability.reloading(h) and h.ability.profile(h).kind==AttackData.Kind.MELEE and is_equal_approx(h.state_value("reloadRemaining"),8.0),"…the 6th shot starts an 8 s reload, the dagger meanwhile")
	weak.position=h.position+Vector2(600,0);tough.position=h.position+Vector2(40,0)
	verify(h.ability.choose_target(h,h.enemies())==weak,"…always the mark, however far, even while reloading")
	weak.set_state("parasiteOn",1.0);h.set_state("markClock",0);h.ability.tick(h,0.0)
	verify(h.ability.marked(h)==tough and h.ability.choose_target(h,h.enemies())==tough,"…a unit in 기생 (홀리우드) never carries the mark")
	weak.set_state("parasiteOn",0.0);h.set_state("markClock",0);h.ability.tick(h,0.0)
	verify(h.ability.marked(h)==weak,"…the mark comes back once 기생 ends")
	h.ability.release_ultimate(h,{},0)
	verify(is_equal_approx(h.ability.incoming_factor(h,tough,{}),.4) and is_equal_approx(h.ability.outgoing_factor(h,weak,{}),1.2) and is_equal_approx(h.ability.outgoing_factor(h,tough,{}),1.0),"…압도: +20% to the mark, -60% from the others")
	for u in b.units.slice(1):u.stun_remaining=5;u.position=Vector2(560,400) if u==weak else Vector2(580,450)
	for u in b.units.slice(1):u.max_hp=5000;u.current_hp=5000
	var smoke: EnemyTurningPlan=EnemyStrategyPlanner.exclusive(h,0);var daggers: EnemyTurningPlan=EnemyStrategyPlanner.exclusive(h,0)
	verify(smoke.plan_type==EnemyTurningPlan.SMOKE and daggers.plan_type==EnemyTurningPlan.DAGGERS,"…연막 and 단검 세례 by turns")
	EnemyPlanExecutor.run(smoke,h,b)
	for i in 90:b.simulate(1.0/60)
	verify(b.units.slice(1).all(func(u):return u.state_value("blindTime")>6 and u.state_value("slowTime")>6),"…연막: 둔화 and 실명 on the foes in it")
	for u in b.units.slice(1):u.stun_remaining=5;u.invincible_remaining=0
	var hp: Array=b.units.slice(1).map(func(u):return u.current_hp)
	daggers=EnemyStrategyPlanner.exclusive(h,0);EnemyPlanExecutor.run(EnemyStrategyPlanner.exclusive(h,0) if daggers.plan_type!=EnemyTurningPlan.DAGGERS else daggers,h,b)
	for i in 120:b.simulate(1.0/60)
	var foes: Array=b.units.slice(1)
	verify(foes.all(func(u):return u.state_value("bleedStacks")>=EnemyTurningPlan.DAGGERS_BLEED-6) and foes[0].current_hp<hp[0],"…단검 세례: damage and 출혈 12 (once per volley)")
	verify(TowerMapGenerator.CHAPTER_BOSS[2]==CharacterCatalog.BLACK_HUNTER and not &"hunter_fog" in TrialCatalog.of_kind(TrialCatalog.ENVIRONMENT),"…the chapter 2 boss; its trial is never rolled")
	cs.queue_free()
	black_moon(tree)
	steel_order(tree)
## 강철 기사단 (3챕터 보스): 갑주, 행동불능, 검던지기, the merge into the 단장, its 균열갑주,
## 강철기사단 and phase 3.
func steel_order(tree: SceneTree) -> void:
	var K: int=CharacterCatalog.STEEL_KNIGHT
	verify(TowerMapGenerator.CHAPTER_BOSS[3]==K and TowerMapGenerator.CHAPTER_BOSS_COUNT[K]==5 and K in CharacterCatalog.BOSS_TYPES and CharacterCatalog.STEEL_COMMANDER in CharacterCatalog.BOSS_TYPES,"강철 기사단: the chapter 3 boss, five knights")
	var rows: Array=[[2,0,Vector2(150,300)],[0,0,Vector2(150,500)]]
	for i in range(5):rows.append([K,1,Vector2(560+i*20,260+i*70)])
	var b: BattleManager=duel(tree,rows);b.started=true
	var mage: BattleUnit=b.units[0];var war: BattleUnit=b.units[1];var ks: Array=b.units.slice(2)
	for u in b.units:u.defense_cooldown=99;u.parry_cooldown=99;u.stance=CombatStance.NORMAL
	verify(is_equal_approx(ks[0].ability.incoming_factor(ks[0],mage,{"dmg":&"basic"}),.8) and is_equal_approx(ks[0].ability.incoming_factor(ks[0],war,{"dmg":&"basic"}),1.0),"갑주: projectile damage -20%")
	b.damage_resolver.resolve(war,ks[0],99999,{"dmg":&"basic","critical":false,"fixed":true})
	verify(ks[0].alive and ks[0].state_value("steelDown")>0 and ks[0].unavailable() and ks[0].current_hp==0,"…at 0 HP it is 행동불능, not dead")
	ks[0].current_hp=0;CharacterAbility.restore_hp(ks[0],100);ks[0].receive_damage(50,war)
	verify(ks[0].current_hp==0 and ks[0].alive,"…no healing, no more damage")
	# 검던지기
	for u in [mage,war]:u.combat_stats.max_hp=9000;u.current_hp=9000
	var k: BattleUnit=ks[1];k.position=Vector2(400,500);war.position=Vector2(250,500);k.target=war
	var shots: int=b.projectiles.size();k.ability.release_ultimate(k,{},0)
	verify(b.projectiles.size()>shots and b.projectiles[-1].kind=="steelSword","검던지기: the sword flies")
	for u in b.units:if u!=k:u.stun_remaining=99
	var hp: float=war.current_hp
	for i in 150:
		b.simulate(1.0/60)
		if war.state_value("noHealUntil")>b.clock.elapsed:break
	verify(war.current_hp<hp and war.state_value("noHealUntil")>b.clock.elapsed+3,"…hits, and pulled out it leaves 치유불가 5 s")
	# The merge.
	for u in [mage,war]:u.stun_remaining=0
	for kn in ks.slice(1):b.damage_resolver.resolve(mage,kn,99999,{"dmg":&"basic","critical":false,"fixed":true})
	verify(b.has_meta("steel_merge") and mage.stun_remaining>=4.9 and war.stun_remaining>=4.9,"2페이즈: all down, a wave stuns every foe 5 s")
	for i in 240:
		b.simulate(1.0/60)
		if b.units.any(func(v):return v.alive and v.data.type_id==CharacterCatalog.STEEL_COMMANDER) and not ks.any(func(v):return v.alive):break
	var boss: BattleUnit=null
	for v in b.units:if v.alive and v.data.type_id==CharacterCatalog.STEEL_COMMANDER:boss=v
	verify(boss!=null and not ks.any(func(v):return v.alive) and not b.finished and boss.max_hp>=ks[0].max_hp*2.5,"…they gather and merge into the 강철기사단장")
	verify(is_equal_approx(boss.ability.incoming_factor(boss,mage,{"dmg":&"basic"}),.7),"균열갑주: projectile damage -30%")
	boss.knockback_velocity=Vector2.ZERO;KnockbackController.apply(boss,Vector2(500,0),war)
	verify(is_equal_approx(boss.knockback_velocity.x,200),"…넉백 저항 60%")
	boss.knockback_velocity=Vector2.ZERO
	war.current_hp=8000;war.set_state("noHealUntil",0.0)
	boss.current_hp=boss.max_hp*.5;boss.ability.tick(boss,0.0);var before: float=boss.current_hp
	CharacterAbility.restore_hp(war,500);boss.ability.tick(boss,0.0)
	verify(boss.current_hp>before,"…it heals off its foes' healing")
	# 강철기사단
	for u in [mage,war]:u.stun_remaining=99;u.combat_stats.max_hp=9000;u.current_hp=9000
	hp=war.current_hp;boss.ability.release_ultimate(boss,{},0)
	verify(boss.unavailable() and boss.state_value("steelHidden")>0,"강철기사단: it is gone while the knights charge")
	for i in 150:
		b.simulate(1.0/60)
		if boss.state_value("steelHidden")<=0:break
	verify(not boss.unavailable() and war.current_hp<hp,"…they strike, and it comes back")
	# Phase 3
	boss.current_hp=boss.max_hp*.15;boss.ability.tick(boss,0.0);b._flush_spawns()
	var fresh: Array=b.units.filter(func(v):return v.alive and v.data.type_id==K)
	verify(fresh.size()==2 and fresh.all(func(v):return v.state_value("steelMortal")>0) and war.state_value("noHealUntil")>b.clock.elapsed,"3페이즈: two knights and 치유불가 on every foe")
	fresh[0].invincible_remaining=0;b.damage_resolver.resolve(war,fresh[0],99999,{"dmg":&"basic","critical":false,"fixed":true})
	verify(not fresh[0].alive,"…those knights die as usual")
	b.free()
	# Placed by itself (커스텀 전투) the 단장 starts as its five knights.
	var c2: BattleManager=duel(tree,[[CharacterCatalog.STEEL_COMMANDER,1,Vector2(560,400)],[0,0,Vector2(150,400)]]);c2.started=true
	for i in 3:c2.simulate(1.0/60)
	var five: Array=c2.units.filter(func(v):return v.alive and v.data.type_id==K)
	verify(five.size()==5 and not c2.units.any(func(v):return v.alive and v.data.type_id==CharacterCatalog.STEEL_COMMANDER) and not c2.finished,"a placed 강철기사단장 splits into five 강철기사 at the start")
	c2.free()
## 검은 사냥꾼 2페이즈 검은달: at 20% HP (a killing hit leaves 1 HP first) the wave, the heal, bigger
## rounds, the 처형 run and the black spikes.
func black_moon(tree: SceneTree) -> void:
	var b: BattleManager=duel(tree,[[CharacterCatalog.BLACK_HUNTER,0,Vector2(300,400)],[0,1,Vector2(420,400)],[4,1,Vector2(440,520)]])
	b.started=true;var h: BattleUnit=b.units[0]
	for u in b.units:u.defense_cooldown=99;u.parry_cooldown=99;u.stance=CombatStance.NORMAL
	h.ability.tick(h,0.0)
	var foes: Array=b.units.slice(1);var at: Array=foes.map(func(u):return u.position)
	b.damage_resolver.resolve(foes[0],h,h.current_hp*10,{"dmg":&"basic","critical":false})
	verify(h.alive and h.state_value("blackMoon")>0 and is_equal_approx(h.current_hp,1+h.max_hp*.3),"검은달: a killing hit leaves 1 HP, then it heals 30%")
	verify(foes.all(func(u):return u.stun_remaining>=.99) and foes.all(func(u):return u.knockback_velocity.length()>0 or u.position!=at[foes.find(u)]),"…the black wave stuns and pushes every foe")
	for u in foes:u.stun_remaining=0
	var shots: int=b.projectiles.size();h.combat.active_profile=null;h.set_state("ammo",3);h.ability.release_basic(h)
	var p: BattleProjectile=b.projectiles[-1] if b.projectiles.size()>shots else null
	verify(p!=null and p.kind=="moonRevolver" and p.hit_radius>=38*h.combat_scale()-.01 and p.piercing,"…bigger rounds")
	for u in foes:u.stun_remaining=99;u.max_hp=5000;u.current_hp=5000
	var hp: Array=foes.map(func(u):return u.current_hp)
	for i in 90:b.simulate(1.0/60)
	verify(foes.all(func(u):return u.current_hp<hp[foes.find(u)]),"…black spikes rise under the nearest foes")
	var m: BattleUnit=h.ability.marked(h)
	m.current_hp=m.max_hp*.15;h.combat.cancel(h)
	for i in 120:
		b.simulate(1.0/60)
		if not m.alive:break
	verify(not m.alive,"…a marked foe at 17% HP or less is run down and executed")
	b.free()
