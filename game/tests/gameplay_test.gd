extends SceneTree
const Progress = preload("res://scripts/progress.gd")
const Portrait = preload("res://scripts/nysera_portrait.gd")
const Battle = preload("res://scripts/battle.gd")
const Rig = preload("res://scripts/nysera_segment_rig.gd")
const Combo = preload("res://scripts/nysera_combo.gd")
var failures := 0
func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("TEST FAILED: "+description)
func _initialize() -> void:
	var p = Progress.new()
	p.save_path = "user://ci_test_progress.json"
	p.recruit_nysera()
	p.recruit_nysera()
	check(p.state["credits"] == 40,"Recruitment reward only once")
	p.state["village"] = true
	check(p.buy_farm(),"Buy farmhouse")
	check(not p.buy_farm(),"Prevent repeat purchase")
	check(p.trade(true,"moonroot"),"Buy Moonroot seed")
	p.tend_plot(0,"moonroot")
	p.rest()
	check(p.state["plots"][0]["growth"] == 0,"Unwatered crop does not grow")
	for i in range(3):
		p.tend_plot(0)
		p.rest()
	p.tend_plot(0)
	check(p.state["inventory"].get("moonroot",0) == 2,"Correct crop harvest")
	p.gift_nysera("moonroot")
	p.gift_nysera("moonroot")
	check(p.state["affection"] == 8,"Daily gift limit")
	check(p.set_dye("boots",3),"Valid dye")
	check(not p.set_dye("boots",99),"Reject invalid dye")
	var q = Progress.new()
	q.save_path = p.save_path
	check(q.load_game(),"Load saved state")
	check(q.state["credits"] == p.state["credits"],"Restore numeric currency")
	check(q.state["dyes"].get("boots") == 3,"Restore dye")
	check(q.state.xp == 25 and q.party_level() == 1,"Recruitment XP awarded once")
	q.patrol_reward()
	check(p.load_game() and p.party_level() == 2 and p.state.credits == q.state.credits,"Patrol level and credits persist")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.save_path))
	test_portrait()
	test_rig()
	test_inertia()
	test_secondary_reversal()
	test_combo()
	test_combat_reactions()
	call_deferred("finish_timed_tests")

func finish_timed_tests() -> void:
	await test_combat_events()
	await test_focus()
	test_traveler_gait()
	test_stance_motion()
	await test_timed_combo()
	await test_target_switch()
	await test_combat_art()
	await test_patrol()
	await test_chapter()
	await test_field_and_flask()
	await test_wardrobe_and_input()
	await test_journeys()
	await test_company()
	await test_class_actions()
	await preload("res://tests/signal_test.gd").new().run(self)
	test_equipment()
	await test_pack()
	await test_gem_battle()
	await test_armed_poses()
	await preload("res://tests/dungeon_test.gd").new().run(self)
	await preload("res://tests/tales_test.gd").new().run(self)
	await preload("res://tests/controls_test.gd").new().run(self)
	await preload("res://tests/staging_test.gd").new().run(self)
	await preload("res://tests/wake_test.gd").new().run(self)
	await preload("res://tests/company_expansion_test.gd").new().run(self)
	await preload("res://tests/illustration_test.gd").new().run(self)
	await preload("res://tests/moves_test.gd").new().run(self)
	print("GAMEPLAY TEST FAILURES: ",failures)
	quit(1 if failures else 0)

func test_portrait() -> void:
	var portrait := Portrait.new()
	portrait.set_outfit(1)
	portrait.set_outfit(99)
	check(portrait.outfit_index == 1,"Reject invalid portrait outfit")
	portrait.set_expression("smile")
	portrait.set_expression("unknown")
	check(portrait.expression == "smile","Reject invalid expression")
	portrait.elapsed = 1.0
	for i in range(240):
		portrait.advance_springs(1.0/120.0)
	check(is_finite(portrait.swing),"Finite hair spring")
	check(absf(portrait.body_offset) <= 0.008,"Bounded torso spring")
	check(absf(portrait.cloth_offset) <= 0.006,"Bounded clothing spring")
	portrait.hair_motion = 0.0
	portrait.body_motion = 0.0
	portrait.clothing_motion = 0.0
	portrait.advance_springs(1.0/120.0)
	check(is_zero_approx(portrait.swing) and is_zero_approx(portrait.speed),"Disabled hair resets spring")
	check(is_zero_approx(portrait.body_offset) and is_zero_approx(portrait.body_velocity),"Disabled torso resets spring")
	check(is_zero_approx(portrait.cloth_offset) and is_zero_approx(portrait.cloth_velocity),"Disabled clothing resets spring")
	check(portrait.production_texture(0,"neutral") != null,"Production master texture loads")
	check(portrait.production_texture(1,"neutral") != null,"Production travel texture loads")
	var travel_path := "res://art/nysera/1_neutral.png"
	check(FileAccess.get_sha256(travel_path) == "720ae47e5243acd224a7d967a489fe3bd056b3784ca46a1c17f801d68f34643b","Production travel PNG integrity")
	portrait.free()

func test_rig() -> void:
	var rig := Rig.new()
	check(not rig.configure({}, {}, {}),"Reject incomplete rig")
	var pivots := {}
	var textures := {}
	var offsets := {}
	var texture := ImageTexture.create_from_image(Image.create(2,2,false,Image.FORMAT_RGBA8))
	for key in Rig.HIERARCHY:
		pivots[key] = Vector2(10,20)
		textures[key] = texture
		offsets[key] = Vector2.ZERO
	for side in ["l","r"]:
		pivots["shin_"+side] = Vector2(10,220)
		pivots["foot_"+side] = Vector2(10,400)
	check(rig.configure(pivots,textures,offsets),"Configure complete rig")
	check(rig.joints.size() == 17,"All articulated joints created")
	if rig.joints.has("forearm_l") and rig.joints.has("upper_arm_l"):
		check(rig.joints["forearm_l"].get_parent() == rig.joints["upper_arm_l"],"Elbow follows upper arm")
		rig.pose_joint("upper_arm_l",0.5)
		check(is_equal_approx(rig.joints["upper_arm_l"].rotation,0.5),"Joint pose applied")
		rig.reset_pose()
		check(is_zero_approx(rig.joints["upper_arm_l"].rotation),"Joint pose reset")
	var alternate := ImageTexture.create_from_image(Image.create(2,2,false,Image.FORMAT_RGBA8))
	rig.set_head_variants({"neutral":texture,"smile":alternate})
	rig.pose_joint("torso",0.2)
	check(rig.set_head_expression("smile"),"Independent head expression accepted")
	check(rig.joints["head"].get_child(0).texture == alternate,"Head texture replaced")
	check(is_equal_approx(rig.joints["torso"].rotation,0.2),"Expression preserves torso pose")
	check(not rig.set_head_expression("missing"),"Missing expression rejected")
	check(rig.set_head_expression("neutral"),"Neutral head restored")
	for i in range(64):
		var phase := TAU*i/64.0
		rig.apply_walk_pose(phase,1.0)
		for side in ["l","r"]:
			var shin: Node2D = rig.joints["shin_"+side]
			var foot: Node2D = rig.joints["foot_"+side]
			check(is_equal_approx(shin.position.length(),200.0) and is_equal_approx(foot.position.length(),180.0),"Fixed leg lengths")
			if sin(phase)*(1 if side == "l" else -1) <= 0.0:
				check(foot.global_position.distance_to(pivots["foot_"+side]) < 0.01,"Stance anchor")
			else:
				check(foot.global_position.y < 400.01,"Swing clears ground")
			check(absf(foot.global_rotation) < 0.001,"Level sole")
	rig.pose_legs(0.0,0.0,1.0)
	check(rig.joints.foot_l.global_position.distance_to(pivots.foot_l) < 0.01,"Landing absorbs pelvis drop")
	for target in [Vector2.ZERO,Vector2(900,0)]:
		rig.solve_leg("l",target)
		var reach: float = rig.joints.foot_l.global_position.distance_to(rig.joints.thigh_l.global_position)
		check(absf(reach-(20.0 if target == Vector2.ZERO else 380.0)) < 0.01,"Clamp unreachable ankle")
	rig.apply_walk_pose(PI/2.0,0.0)
	check(is_zero_approx(rig.joints["thigh_l"].rotation),"Zero walk blend resets legs")
	check(Rig.attack_arc(0.125) < 0.0,"Attack anticipates opposite strike direction")
	check(is_equal_approx(Rig.attack_arc(0.45),1.0),"Attack peaks at impact")
	check(Rig.attack_arc(0.75) < Rig.attack_arc(0.45),"Attack recovers after impact")
	rig.apply_attack_pose(0.5)
	check(rig.joints["upper_arm_r"].rotation < -0.5,"Attack reaches articulated peak")
	rig.apply_attack_pose(1.0)
	check(is_zero_approx(rig.joints["upper_arm_r"].rotation),"Attack returns to neutral")
	var original_root: Node2D = rig.joints["pelvis"]
	pivots["head"] = Vector2(NAN,20)
	check(not rig.configure(pivots,textures,offsets),"Reject nonfinite pivot")
	check(rig.joints["pelvis"] == original_root,"Invalid pivot preserves existing rig")
	pivots["head"] = Vector2(10,20)
	offsets["head"] = Vector2(INF,0)
	check(not rig.configure(pivots,textures,offsets),"Reject nonfinite offset")
	offsets["head"] = "invalid"
	check(not rig.configure(pivots,textures,offsets),"Reject malformed offset")
	offsets["head"] = Vector2.ZERO
	check(rig.configure(pivots,textures,offsets,{"hair":-3,"head":4}),"Reconfigure valid rig with depths")
	var hair_sprite := rig.joints["hair"].get_child(0) as Sprite2D
	var head_sprite := rig.joints["head"].get_child(0) as Sprite2D
	check(hair_sprite.z_index == -3 and head_sprite.z_index == 4,"Apply independent sprite depths")
	check(not hair_sprite.z_as_relative,"Depth does not inherit parent order")
	check(not rig.configure(pivots,textures,offsets,{"head":"bad"}),"Reject malformed depth")
	check(not rig.configure(pivots,textures,offsets,{"head":101}),"Reject excessive depth")
	check(rig.get_child_count() == 1 and original_root.get_parent() == null,"Old hierarchy detached immediately")
	check(rig.joints.size() == 17,"Reconfigured rig retains all joints")
	rig.free()
	var portrait := Portrait.new()
	var master := portrait.production_texture(0,"neutral")
	check(master != null and master.get_height() == 1536 and master.get_width() == 1024,"Full body master selected")
	check(FileAccess.get_sha256("res://art/nysera/0_neutral_full.png") == "101c722c1bb3dd6c6b98cbd1a28839c549a0ffc34d31e116dbc117533d47879c","Full body PNG integrity")
	if master != null:
		var pixels := master.get_image()
		if pixels.is_compressed(): pixels.decompress()
		check(pixels.detect_alpha() != Image.ALPHA_NONE,"Production full body contains nonopaque pixels")
	portrait.dialogue_crop = true
	check(portrait.framed_texture(master) is AtlasTexture,"Dialogue reuses master atlas")
	portrait.free()

func test_inertia() -> void:
	var portrait := Portrait.new()
	portrait.set_movement_acceleration(100.0)
	check(is_equal_approx(portrait.movement_acceleration,1.0),"Acceleration clamped")
	portrait.set_movement_acceleration(NAN)
	check(is_zero_approx(portrait.movement_acceleration),"Reject nonfinite acceleration")
	portrait.body_motion = 1.0
	portrait.set_movement_acceleration(1.0)
	for i in range(240): portrait.advance_springs(1.0/120.0)
	var armored := portrait.body_offset
	portrait.set_outfit(1)
	for i in range(240): portrait.advance_springs(1.0/120.0)
	check(portrait.body_offset > armored,"Travel outfit permits greater torso response")
	check(absf(portrait.body_offset) <= 0.008,"Inertial torso displacement bounded")
	portrait.body_motion = 0.0
	portrait.advance_springs(1.0/120.0)
	check(is_zero_approx(portrait.body_offset),"Zero intensity resets inertial motion")
	portrait.free()

func test_secondary_reversal() -> void:
	var portrait := Portrait.new()
	portrait.body_motion = 1.0
	portrait.set_movement_acceleration(1.0)
	for i in range(600): portrait.advance_springs(1.0/120.0)
	check(portrait.swing < 0.0 and portrait.cloth_offset < 0.0 and portrait.body_offset > 0.0,"Acceleration drives independent springs")
	portrait.set_movement_acceleration(-1.0)
	for i in range(600): portrait.advance_springs(1.0/120.0)
	check(portrait.swing > 0.0 and portrait.cloth_offset > 0.0 and portrait.body_offset < 0.0,"Reversal changes spring direction")
	portrait.set_movement_acceleration(0.0)
	for i in range(600): portrait.advance_springs(1.0/120.0)
	check(absf(portrait.swing) < 0.001 and absf(portrait.cloth_offset) < 0.001,"Hair and clothing settle after acceleration")
	portrait.motion_strength = 0.0
	portrait.set_movement_acceleration(1.0)
	portrait.advance_springs(1.0/120.0)
	check(portrait.swing == 0.0 and portrait.body_offset == 0.0 and portrait.cloth_offset == 0.0,"Global motion disable clears displacement")
	check(portrait.speed == 0.0 and portrait.body_velocity == 0.0 and portrait.cloth_velocity == 0.0,"Global motion disable clears velocity")
	portrait.free()

func test_combat_events() -> void:
	var battle := Battle.new()
	root.add_child(battle)
	var events: Array = []
	battle.combat_event.connect(func(actor: String, action: String, target: String, damage: int): events.append([actor,action,target,damage]))
	var members: Array[Dictionary] = [{"name":"Nysera","hp":20,"max_hp":20,"attack":8}]
	var opponents: Array[Dictionary] = [{"name":"Hunter","hp":10,"max_hp":10,"attack":6}]
	battle.begin(members,opponents)
	await battle.take_turn("Guard")
	check(events.size() == 2,"Guard and retaliation emit events")
	if events.size() == 2:
		check(events[0] == ["Nysera","Guard","Nysera",0],"Guard event targets actor")
		check(events[1] == ["Hunter","Attack","Nysera",3],"Retaliation reports mitigated damage")
	await battle.take_turn("Skill")
	check(events.size() == 3,"Lethal skill emits one event without retaliation")
	if events.size() == 3:
		check(events[2] == ["Nysera","Skill","Hunter",10],"Overkill reports actual HP lost")
	battle.queue_free()

func test_combat_reactions() -> void:
	var portrait := Portrait.new()
	portrait.play_reaction("guard")
	check(portrait.reaction_kind == "guard" and portrait.reaction_progress == 0.0,"Guard reaction starts")
	portrait.reaction_progress = 0.5
	check(is_equal_approx(portrait.reaction_weight(),portrait.motion_strength),"Reaction peaks at midpoint")
	portrait.play_reaction("hit")
	check(portrait.reaction_kind == "guard" and portrait.reaction_queue.size() == 1,"Hit waits for guard reaction")
	portrait.advance_reactions(0.35)
	check(portrait.reaction_kind == "hit" and is_equal_approx(portrait.reaction_progress,0.5),"Queued hit receives remaining frame time")
	portrait.play_reaction("invalid")
	check(portrait.reaction_kind == "hit","Unknown reaction ignored")
	portrait.reaction_progress = 1.0
	check(is_zero_approx(portrait.reaction_weight()),"Reaction settles at endpoint")
	portrait.motion_strength = 0.0
	portrait.reaction_progress = 0.5
	check(is_zero_approx(portrait.reaction_weight()),"Disabled motion suppresses reaction")
	portrait.play_reaction("guard")
	portrait.clear_combat_motion()
	check(portrait.reaction_queue.is_empty() and portrait.reaction_progress == 1.0,"Combat reset clears pending reactions")
	portrait.free()

func test_combo() -> void:
	check(Combo.root_motion(0.0) == Vector2.ZERO,"Combo starts at origin")
	check(Combo.root_motion(0.30).y < 0.0,"Lunge is airborne")
	check(Combo.root_motion(0.45).is_equal_approx(Vector2.RIGHT),"Lunge lands forward")
	check(Combo.root_motion(1.2).is_equal_approx(Vector2.RIGHT),"Timeline retains landing")
	check(is_equal_approx(Combo.jab(Combo.RIGHT_HIT,Combo.RIGHT_HIT),1.0),"Right impact peak")
	check(is_zero_approx(Combo.jab(Combo.RIGHT_HIT,Combo.LEFT_HIT)),"Left jab not active at right impact")
	check(Combo.crossed_hits(0.0,1.2) == ["right","left"],"Large frame crosses both impacts in order")
	check(Combo.crossed_hits(0.55,0.74).is_empty(),"No repeated right impact")
	check(Combo.crossed_hits(0.74,0.75) == ["left"],"Left impact emitted once")
	check(Combo.split_damage(9) == Vector2i(5,4),"Odd damage conserved")
	check(Combo.split_damage(-1) == Vector2i.ZERO,"Negative damage rejected")
	var battle := Battle.new()
	battle.enemies = [{"name":"Hunter","hp":6}]
	var events: Array = []
	battle.combat_event.connect(func(actor: String, action: String, target: String, damage: int): events.append([actor,action,target,damage]))
	battle.apply_jab({"name":"Nysera"},0,"Right Jab",5)
	battle.apply_jab({"name":"Nysera"},0,"Left Jab",4)
	check(events == [["Nysera","Right Jab","Hunter",5],["Nysera","Left Jab","Hunter",1]],"Independent jab events cap damage at remaining HP")
	check(battle.enemies[0]["hp"] == 0,"Combo cannot reduce HP below zero")
	battle.free()

func test_timed_combo() -> void:
	var astral = preload("res://scripts/astral_ui.gd")
	var previous: bool = astral.reduced_motion
	astral.reduced_motion = false
	var battle := Battle.new()
	root.add_child(battle)
	var events: Array = []
	battle.combat_event.connect(func(actor: String, action: String, target: String, damage: int): events.append([actor,action,target,damage]))
	var members: Array[Dictionary] = [{"name":"Nysera","hp":20,"max_hp":20,"attack":9}]
	var opponents: Array[Dictionary] = [{"name":"Hunter","hp":20,"max_hp":20,"attack":2}]
	battle.begin(members,opponents)
	battle.take_turn("Attack")
	check(battle.combo_busy and events.is_empty(),"Timed combo locks before first impact")
	battle.take_turn("Attack")
	await create_timer(0.65).timeout
	check(events.size() == 1 and battle.enemies[0]["hp"] == 15,"Right jab resolves independently")
	await create_timer(0.25).timeout
	check(events.size() == 2 and battle.enemies[0]["hp"] == 11,"Left jab resolves independently")
	await create_timer(1.0).timeout
	check(not battle.combo_busy and events.size() == 3,"Recovery unlocks turn after retaliation")
	battle.queue_free()
	astral.reduced_motion = previous

func test_focus() -> void:
	var battle := Battle.new()
	root.add_child(battle)
	var members: Array[Dictionary] = [{"name":"Traveler","hp":30,"max_hp":30,"attack":5}]
	var enemies: Array[Dictionary] = [{"name":"Hunter","hp":40,"max_hp":40,"attack":4}]
	battle.begin(members,enemies)
	await battle.take_turn("Skill")
	await battle.take_turn("Skill")
	check(battle.enemies[0].hp == 30 and battle.party[0].hp == 26,"Empty focus blocks skill and retaliation")
	await battle.take_turn("Guard")
	check(battle.party[0].focus == 1 and battle.party[0].hp == 24,"Guard restores focus and halves damage")
	battle.queue_free()

func test_patrol() -> void:
	var astral = preload("res://scripts/astral_ui.gd")
	var previous: bool = astral.reduced_motion
	astral.reduced_motion = true
	var world = preload("res://main.gd").new()
	world.progress.save_path = "user://ci_patrol.json"
	world.progress.state.reduced_motion = true
	world.progress.state.village = true
	world.progress.state.beacon = true
	world.progress.recruit_nysera()
	root.add_child(world)
	world.open_homestead()
	world.village_panel.start_patrol()
	await process_frame
	var fight: Battle = world.battle
	for turn in range(12):
		if not fight.active: break
		fight.take_turn("Attack")
	check(not fight.active and fight.living(fight.enemies) == -1,"Patrol can be won")
	if not fight.active:
		fight.actions.get_child(-1).pressed.emit()
		check(world.progress.party_level() == 2 and world.rescued,"Patrol rewards preserve rescue")
	world.start_encounter(true)
	check(world.battle.party[1].attack == 13 and world.battle.enemies[0].hp == 42,"Level scales party and patrol")
	world.battle.end_battle(false)
	world.battle.actions.get_child(-1).pressed.emit()
	check(world.rescued and world.progress.state.xp == 50,"Patrol loss preserves party without XP")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(world.progress.save_path))
	world.queue_free()
	await process_frame
	astral.reduced_motion = previous

func test_traveler_gait() -> void:
	var visual := preload("res://scripts/character_visual.gd").new()
	root.add_child(visual)
	var astral = preload("res://scripts/astral_ui.gd")
	var previous: bool = astral.reduced_motion
	astral.reduced_motion = false
	for fps in [30,60,120]:
		visual.animate_motion(Vector3.ZERO,0.0)
		var velocity := Vector3(1,0,-1).normalized()*3.7
		var anchors := {}
		var swings := 0
		for frame in range(fps):
			visual.position += velocity/fps
			visual.animate_motion(velocity,1.0/fps)
			for i in range(2):
				var hip: Vector3 = visual.legs[i].global_position
				var knee: Vector3 = visual.knees[i].global_position
				var boot: Node3D = visual.ankles[i]
				var foot := boot.global_position
				check(absf(hip.distance_to(knee)-visual.BONE) < 0.0001 and absf(knee.distance_to(foot)-visual.BONE) < 0.0001,"Traveler bone lengths")
				check(boot.global_basis.y.is_equal_approx(Vector3.UP),"Level Traveler boots")
				if fposmod(visual.phase/PI+i,2.0) < 1.0:
					check(absf(foot.y-visual.SOLE) < 0.0001,"Sole touches ground")
					if anchors.has(i):
						check(foot.distance_to(anchors[i]) < 0.0001,"Stance stays fixed in world space")
					anchors[i] = foot
				else:
					anchors.erase(i)
					check(foot.y >= visual.SOLE-0.0001,"Swing avoids floor penetration")
					if foot.y > visual.SOLE+0.08: swings += 1
		check(swings > 0,"Traveler lifts swinging boot")
	var before: Vector3 = visual.ankles[0].global_position
	visual.animate_motion(Vector3.ZERO,0.016)
	check(before.distance_to(visual.ankles[0].global_position) < 0.05,"Bounded stop transition")
	for frame in range(12): visual.animate_motion(Vector3.ZERO,0.016)
	for boot in visual.ankles:
		check(absf(boot.global_position.y-visual.SOLE) < 0.0001,"Both feet grounded at rest")
	astral.reduced_motion = true
	visual.animate_motion(Vector3.RIGHT,0.1)
	check(is_equal_approx(visual.phase,PI/2.0),"Reduced motion suppresses stepping")
	astral.reduced_motion = previous
	visual.free()

func test_chapter() -> void:
	var astral = preload("res://scripts/astral_ui.gd")
	var previous: bool = astral.reduced_motion
	astral.reduced_motion = true
	var world = preload("res://main.gd").new()
	world.progress.save_path = "user://chapter_%d.json" % Time.get_ticks_usec()
	world.progress.state.reduced_motion = true
	root.add_child(world)
	var p = world.progress
	world.hero.position = world.field.point("beacon")
	world.interaction()
	check(p.state.beacon and world.field.nysera.visible,"Beacon reveals Nysera")
	world.hero.position = world.field.point("stranger")
	world.interaction()
	world.interaction()
	for turn in range(12):
		if not world.battle.active: break
		world.battle.take_turn("Attack")
	world.battle.actions.get_child(-1).pressed.emit()
	await process_frame
	world.interaction()
	check(p.state.village and p.state.rescued,"Rescue unlocks Emberfall")
	world.hero.position = world.field.point("courier")
	world.interaction()
	check(world.Chapter.stage(p.state) == 4,"Courier unlocks relay")
	world.hero.position = world.field.point("gate")
	world.interaction()
	for turn in range(16):
		if not world.battle.active: break
		world.battle.take_turn("Attack")
	check(world.battle.living(world.battle.party) == -1,"Ignoring pulses can lose the fight")
	world.battle.actions.get_child(-1).pressed.emit()
	await process_frame
	check(not p.state.recorder and p.state.rescued,"Defeat keeps rescue and allows retry")
	world.interaction()
	var fight: Battle = world.battle
	for turn in range(20):
		if not fight.active: break
		fight.take_turn("Guard" if fight.pulse_due() else "Skill")
		if turn == 3:
			check(fight.party[0].hp == 42 and fight.party[1].hp == 41,"Guard mitigates both pulse hits")
	check(fight.living(fight.enemies) == -1,"Guard and skill rotation wins")
	fight.actions.get_child(-1).pressed.emit()
	await process_frame
	var loaded := Progress.new()
	loaded.save_path = p.save_path
	check(loaded.load_game() and world.Chapter.stage(loaded.state) == 5,"Recorder survives reload")
	world.hero.position = world.field.point("courier")
	world.interaction()
	world.interaction()
	check(loaded.load_game() and world.Chapter.stage(loaded.state) == 6,"Chapter completion persists")
	check(loaded.state.xp == 75 and loaded.state.credits == 70,"One-time courier rewards")
	check(loaded.equip_weapon("starblade") and loaded.attack_bonus() == 9,"Equip chapter reward")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.save_path))
	world.queue_free()
	await process_frame
	astral.reduced_motion = previous

func test_stance_motion() -> void:
	var astral = preload("res://scripts/astral_ui.gd")
	var previous: bool = astral.reduced_motion
	astral.reduced_motion = false
	var stance := preload("res://scripts/stance.gd").new()
	root.add_child(stance)
	stance.act("Guard")
	check(stance.pose == stance.Pose.GUARD,"Guard raises arms")
	stance.set_pose(stance.Pose.PUNCH,-810.0)
	var peak := 0.0
	for frame in range(240):
		stance._process(1.0/120.0)
		peak = maxf(peak,absf(stance.bounce))
	check(peak > 15.0 and peak <= 26.0,"Strong bounded spring response")
	check(absf(stance.bounce) < 0.02,"Secondary motion settles")
	stance.strength = 0.0
	stance.act("Attack")
	stance._process(0.05)
	check(is_zero_approx(stance.material.get_shader_parameter("bounce")),"Torso slider mutes bounce")
	astral.reduced_motion = true
	stance._process(0.016)
	check(stance.pose == stance.Pose.READY and stance.speed == 0 and stance.bounce == 0,"Motion off cancels stance and spring")
	stance.free()
	astral.reduced_motion = previous

func test_target_switch() -> void:
	var astral = preload("res://scripts/astral_ui.gd")
	var previous: bool = astral.reduced_motion
	astral.reduced_motion = false
	var battle := Battle.new()
	root.add_child(battle)
	var members: Array[Dictionary] = [{"name":"Nysera","hp":20,"max_hp":20,"attack":10}]
	var foes: Array[Dictionary] = [{"name":"Hunter","hp":15,"max_hp":15,"attack":2},{"name":"Scout","hp":4,"max_hp":4,"attack":3}]
	battle.begin(members,foes)
	battle.targets.get_child(1).pressed.emit()
	check(battle.selected == 1,"Select Scout via target menu")
	battle.choose_target(0)
	touch(Vector2(1109,299),true)
	touch(Vector2(1109,299),false)
	check(battle.selected == 1 and battle.arena.target == "Scout","Tap a combat sprite to aim at it")
	var contacts: Array = []
	battle.combat_event.connect(func(actor, _move, target, _amount):
		if actor == "Nysera":
			var location: Vector2 = battle.arena.fighters.Nysera.position
			contacts.append(location.distance_to(battle.arena.contact(actor,target)) < 2.0)
			var stance = battle.arena.nysera
			check(stance.pose == stance.Pose.PUNCH and is_zero_approx(stance.airborne),"Both jab frames land with feet on the floor")
			# Measure the painted knuckles against the flash, including a retarget.
			var fist := location+Vector2(288,-752)*float(stance.scale.x)
			var spark: Vector2 = battle.arena.positions[target]+battle.arena.impact_offset(actor,_move)
			check(fist.distance_to(spark)<6,"Jab flash follows knuckles"))
	battle.take_turn("Attack")
	battle.choose_target(0)
	check(battle.selected == 1,"Cannot redirect an attack during windup")
	await create_timer(1.32).timeout
	battle.take_turn("Skill")
	check(battle.combo_busy and battle.party[0].focus == 2,"Counterattack locks player commands")
	await create_timer(0.65).timeout
	check(contacts == [true,true],"Both jabs reach their actual targets")
	check(battle.enemies[1].hp == 0 and battle.enemies[0].hp == 10,"Second jab transfers to surviving foe")
	check(battle.party[0].hp == 18 and not battle.combo_busy,"Only surviving enemy retaliates")
	battle.choose_target(1)
	check(battle.selected == 0,"Defeated enemy cannot be selected")
	for id in battle.arena.fighters:
		check(battle.arena.fighters[id].position == battle.arena.positions[id],"Fighters return home")
	battle.queue_free()
	astral.reduced_motion = previous

func test_field_and_flask() -> void:
	var astral = preload("res://scripts/astral_ui.gd")
	var previous: bool = astral.reduced_motion
	var world = preload("res://main.gd").new()
	var p = world.progress
	p.save_path = "user://field_%d.json" % Time.get_ticks_usec()
	p.state.reduced_motion = true
	root.add_child(world)
	for id in ["engine","beacon","stranger"]:
		var point: Vector3 = world.field.point(id)
		check(world.field.limit(point).distance_to(point)<0.001,"Accessible "+id)
		var tap: Vector2 = world.field.screen(world.Map.POINTS[id])
		check(world.field.from_screen(tap).distance_to(point)<0.001,"Map projection "+id)
	world.visit("engine")
	for frame in range(120): world._physics_process(1.0/60.0)
	check(p.state.salvaged and p.state.inventory.flask == 2 and not p.salvage(),"Tap to salvage once")
	world.start_encounter(false)
	var fight: Battle = world.battle
	fight.take_turn("Flask")
	check(fight.cursor == 0 and p.state.inventory.flask == 2,"Do not consume at full HP")
	fight.party[0].hp = 48
	fight.take_turn("Flask")
	check(fight.cursor == 1 and fight.party[0].hp == 55 and fight.party[0].focus == 1,"Healing uses turn, caps HP, preserves focus")
	check(p.load_game() and p.state.inventory.flask == 1,"Persist flask consumption")
	p.state.farm_owned = true
	p.state.inventory.sungrain = 2
	p.cook()
	p.cook()
	check(p.state.inventory.flask == 2 and p.state.inventory.sungrain == 0,"Two Sungrain per flask")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.save_path))
	world.queue_free()
	await process_frame
	astral.reduced_motion = previous

func touch(at: Vector2, pressed: bool, index := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = at
	root.push_input(event,true)

func test_wardrobe_and_input() -> void:
	var world = preload("res://main.gd").new()
	var p: Progress = world.progress
	var path := "user://wardrobe_%d" % Time.get_ticks_usec()
	p.save_path = path+".json"
	root.add_child(world)
	await process_frame
	touch(world.hud.CENTER + Vector2(42,0),true)
	check(world.hud.stick.x > 0.5,"Touch joystick follows a partial press")
	touch(world.hud.CENTER,false,1)
	check(world.hud.stick.x > 0.5,"A second finger cannot release the joystick")
	touch(world.hud.CENTER,false)
	check(world.hud.stick == Vector2.ZERO,"First finger releases joystick")
	world.place(Vector2(138,622))
	world.activated = true
	p.state.beacon = true
	world.update_objective()
	var pin: Vector2 = world.hud.pin_at("stranger")
	check(world.field.screen(world.Map.POINTS.stranger).x > 1280,"Survivor is offscreen in this test")
	touch(pin-Vector2(0,35),true)
	touch(pin-Vector2(0,35),false)
	check(world.walking and world.destination_id == "stranger","Tap an offscreen destination label")
	world.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not world.walking,"Back cancels auto-walk")
	world.open_inspection()
	check(world.inspection.tabs[1].disabled,"Rescue gates the Nysera tab")
	world.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	check(not world.blocked(),"Android Back closes wardrobe without leaving the game")
	p.recruit_nysera()
	p.state.inventory.starblade = 1
	p.equip_weapon("starblade")
	var panel := preload("res://scripts/inspection.gd").new()
	panel.motion_path = path+".cfg"
	world.ui_root.add_child(panel)
	panel.begin(p,world.visual)
	await process_frame
	check(panel.get_global_rect().end.x <= 1280 and panel.get_global_rect().end.y <= 720,"Wardrobe fits the screen")
	check(panel.avatar.weapon.visible and world.visual.weapon.visible,"Preview retains the Royal Starblade")
	panel.slots.boots.pressed.emit()
	var boot: MeshInstance3D = panel.avatar.slots.boots[0]
	var base_color: Color = boot.material_override.get_shader_parameter("dye")
	panel.palette[2].pressed.emit()
	panel.fit_buttons[1].pressed.emit()
	check(p.load_game() and p.state.dyes.boots == 2 and p.state.wardrobe.boots == 1,"Dye and fit survive reload")
	check(boot.material_override.get_shader_parameter("dye") != base_color,"Preview updates the selected cloth")
	panel.dye(-1)
	check(boot.material_override.get_shader_parameter("dye") == base_color,"Original restores unique piece color")
	panel.show_member(1)
	check(panel.pan.visible and not panel.preview.visible and panel.portrait.raster.visible,"Companion tab keeps the production portrait")
	panel.select_view(1)
	check(panel.portrait.raster.texture == preload("res://art/nysera/1_neutral.png"),"Approved travel armor is selectable")
	panel.select_view(2)
	panel.sliders.torso.value = 0.55
	panel.sliders.hair.value = 0.25
	panel.preview_move("Guard")
	check(panel.pose.visible and panel.pose.pose == panel.pose.Pose.GUARD,"Preview uses real combat stances")
	check(is_equal_approx(panel.pose.strength,0.55) and is_equal_approx(panel.portrait.hair_motion,0.25),"Motion sliders drive both views")
	panel.queue_free()
	await process_frame
	var saved := ConfigFile.new()
	check(saved.load(path+".cfg") == OK and is_equal_approx(saved.get_value("motion","torso"),0.55),"Immediate close saves pending motion preferences")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".cfg"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.save_path))
	world.queue_free()
	await process_frame

func test_combat_art() -> void:
	var astral = preload("res://scripts/astral_ui.gd")
	var previous: bool = astral.reduced_motion
	astral.reduced_motion = false
	var battle := Battle.new()
	root.add_child(battle)
	var allies: Array[Dictionary] = [{"name":"Traveler","hp":55,"max_hp":55,"attack":9},{"name":"Nysera","hp":45,"max_hp":45,"attack":12}]
	var boss: Array[Dictionary] = [{"name":"Relay Guardian","hp":124,"max_hp":124,"attack":9,"guardian":true}]
	battle.begin(allies,boss)
	var stage := battle.arena
	check(stage.sky.texture == stage.RELAY,"Boss uses the relay battlements")
	var poses: Array = []
	battle.combat_event.connect(func(actor,action,_target,_damage):
		if action == "Skill":
			poses.append(stage.nysera.pose if actor == "Nysera" else stage.drawings.Traveler.frame))
	battle.take_turn("Skill")
	check(stage.drawings.Traveler.frame == "windup","Sword attack has an anticipation frame")
	await create_timer(0.54).timeout
	await battle.take_turn("Skill")
	check(poses == ["slash",stage.nysera.Pose.UPPERCUT],"Each skill lands on its own contact frame")
	check(stage.drawings["Relay Guardian"].charged and battle.pulse_due(),"Pulse tell lasts for the full decision window")
	await battle.take_turn("Guard")
	check(stage.drawings.Traveler.frame == "block","Guard is held across party turns")
	await battle.take_turn("Guard")
	check(not stage.drawings["Relay Guardian"].charged and stage.drawings.Traveler.frame == "ready","Guard and telegraph clear after pulse")
	check(stage.nysera.pose == stage.nysera.Pose.READY,"Nysera releases her guard after the enemy move")
	battle.queue_free()
	astral.reduced_motion = previous

func test_journeys() -> void:
	var boot := preload("res://scripts/title.gd").new()
	var key := "user://journey_test_%d" % Time.get_ticks_usec()
	boot.paths.assign([key+"1",key+"2",key+"3"])
	boot.preferences = key+".cfg"
	boot.score.path = key+".audio"
	root.add_child(boot)
	await process_frame
	check(boot.menu.visible and boot.play.text == "Begin Chapter I","New playthrough offers Chapter I")
	boot.show_settings()
	boot.score.music = 0.25
	boot.score.effects = 0.0
	boot.close_panel()
	await process_frame
	var config := ConfigFile.new()
	check(config.load(boot.score.path) == OK and config.get_value("volume","music") == 0.25,"Separate audio settings persist")
	boot.play.pressed.emit()
	var p := boot.world.progress
	check(FileAccess.file_exists(boot.paths[0]) and not boot.menu.visible,"Starting a journey commits the first checkpoint")
	p.state.beacon = true
	p.recruit_nysera()
	p.state.village = true
	p.salvage()
	p.buy_farm()
	p.tend_plot(0)
	p.tend_plot(0)
	p.rest()
	p.set_dye("boots",2)
	boot.world.save_and_title()
	await process_frame
	check(boot.play.text == "Continue" and boot.menu.visible,"Journal resumes at updated title")
	boot.show_records()
	await process_frame
	var book = boot.panel
	var code: String = book.code.text
	check(Progress.read_code(code).plots[0].growth == 1,"Restore an in-progress crop")
	check(Progress.read_code(code.left(code.length()-1)).is_empty(),"Reject truncated save transfer")
	check(not p.import_empty(code),"Never overwrite a journey")
	var bad := Progress.new()
	bad.state.plots = [{"crop":"unknown","growth":0,"watered":true},{},{},{}]
	check(Progress.read_code(bad.transfer_code()).is_empty(),"Reject unknown crop IDs")
	bad.state.plots = [{},{},{},{}]
	bad.state.inventory.flask = -1
	check(Progress.read_code(bad.transfer_code()).is_empty(),"Reject invalid inventory")
	bad.state.inventory.flask = 2
	bad.state.wardrobe.boots = 2
	check(Progress.read_code(bad.transfer_code()).is_empty(),"Reject unsupported cosmetic")
	book.slots[1].pressed.emit()
	book.code.text = code
	book.validate()
	check(book.valid and not book.restore.disabled,"Valid transfer enables import")
	book.restore.pressed.emit()
	check(book.records[1].state == p.state,"Restore a whole journey in an empty slot")
	check(book.get_global_rect().end.x <= 1280 and book.get_global_rect().end.y <= 720,"Record menu fits the viewport")
	book.start.pressed.emit()
	await process_frame
	check(boot.world.progress.save_path == boot.paths[1] and boot.world.progress.state.inventory.flask == 2,"Continue the imported journey")
	boot.world.progress.spend_flask()
	var donor := Progress.new()
	donor.save_path = boot.paths[0]
	check(donor.load_game() and donor.state.inventory.flask == 2,"Journeys do not alias")
	boot.world.start_encounter(false)
	boot.score._process(0.5)
	check(boot.score.mix == 1.0,"Battle selects the combat score")
	boot.world.battle.end_battle(false)
	boot.world.battle.actions.get_child(-1).pressed.emit()
	boot.score._process(0.5)
	check(boot.score.mix == 0.0,"Exploration score returns")
	await process_frame
	boot.world.save_and_title()
	await process_frame
	var broken := FileAccess.open(boot.paths[2],FileAccess.WRITE)
	broken.store_string("damaged")
	broken.close()
	boot.begin(2)
	check(not is_instance_valid(boot.world) and boot.panel.start.disabled == false,"Damaged file opens the slot picker with current save selected")
	boot.panel.select(2)
	check(boot.panel.start.disabled and FileAccess.get_file_as_string(boot.paths[2]) == "damaged","Damaged slot cannot be overwritten")
	boot.close_panel()
	var legacy := Progress.normalize({"version":1,"rescued":true,"village":true})
	check(legacy.beacon and legacy.credits == 0 and legacy.party.size() == 2,"Older save unlocks rescue without repeating rewards")
	for file in boot.paths+[boot.preferences,boot.score.path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	boot.queue_free()
	await process_frame

func test_company() -> void:
	var p := Progress.new()
	p.temporary = true
	check(not p.enlist("kaia") and not p.enlist("stranger"),"Contracts require their story gates")
	p.recruit_nysera()
	p.state.beacon = true
	p.state.village = true
	check(p.enlist("kaia") and not p.enlist("kaia"),"Recruit Kaia once in Emberfall")
	p.state.commission = true
	check(p.enlist("liora") and not p.enlist("selene"),"Liora joins at commission")
	p.state.recorder = true
	check(p.enlist("selene") and p.state.party.size() == 5,"Five distinct recruits")
	check(p.switch("selene",true) and p.team()[0].id == "selene","Promote reserve to front")
	check(p.team().size()==3 and p.switch("nysera") and p.switch("traveler") and not p.switch("selene"),"Keep at least one active fighter")
	check(Progress.read_code(p.transfer_code()) == p.state,"Save the roster and formation")
	p.state.lineup = ["nysera","nysera"]
	check(Progress.read_code(p.transfer_code()).is_empty(),"Reject duplicate deployed members")
	p.state.lineup = []
	p.state.village = false
	p.state.commission = false
	p.state.recorder = false
	check(Progress.read_code(p.transfer_code()).is_empty(),"Reject unearned contract")
	var old := Progress.DEFAULTS.duplicate(true)
	old.erase("lineup")
	old.erase("gear")
	check(not Progress.normalize(old,true).is_empty(),"Pre-company transfers remain readable")

	var boot = preload("res://scripts/title.gd").new()
	var prefix := "user://practice_%d" % Time.get_ticks_usec()
	boot.paths.assign([prefix+"1",prefix+"2",prefix+"3"])
	boot.preferences = prefix+".cfg"
	boot.score.path = prefix+".audio"
	root.add_child(boot)
	boot.practice()
	await process_frame
	var w = boot.world
	var camp = w.camp
	check(w.progress.temporary and camp.selected == "kaia","Practice opens the live company with a disposable save")
	camp.faces.nysera.pressed.emit()
	camp.lead.pressed.emit()
	check(w.progress.team()[0].id == "nysera" and camp.portrait.figure.texture == preload("res://art/nysera/0_neutral_full.png"),"Camp preserves Nysera’s approved art")
	check(camp.faces[Progress.Company.ORDER.back()].get_global_rect().end.y <= camp.squad.global_position.y,"All Camp portraits fit")
	camp.spar.emit()
	await process_frame
	var fight: Battle = w.battle
	check(fight.party.size()==3 and fight.party[0].name=="Nysera" and not is_instance_valid(w.camp),"Selected team enters practice")
	fight.actions.get_child(1).pressed.emit()
	await process_frame
	check(is_instance_valid(fight.book) and fight.book.choices[3].disabled,"Two-Focus spell requires charging")
	w.dismiss()
	check(not is_instance_valid(fight.book) and fight.active and fight.cursor==0,"Back dismisses spells without spending a turn")
	fight.end_battle(false)
	w.dismiss()
	await process_frame
	check(is_instance_valid(w.camp) and w.camp.selected == "nysera","Practice returns to the same character")
	w.dismiss()
	await process_frame
	check(boot.menu.visible and not is_instance_valid(boot.world) and not FileAccess.file_exists(boot.paths[0]),"Practice cannot overwrite the campaign")
	boot.queue_free()
	await process_frame

func test_class_actions() -> void:
	var astral = preload("res://scripts/astral_ui.gd")
	var company = Progress.Company
	var previous: bool = astral.reduced_motion
	astral.reduced_motion = true
	var techniques = {}
	for id in company.ORDER:
		for index in 4:
			var battle := Battle.new()
			root.add_child(battle)
			var party: Array[Dictionary] = [company.member(id,1),company.member("nysera" if id != "nysera" else "traveler",1)]
			var opponents: Array[Dictionary] = [{"name":"Hunter","hp":150,"max_hp":150,"attack":12},{"name":"Scout","hp":65,"max_hp":65,"attack":4}]
			battle.begin(party,opponents)
			var spell: Array = company.SPELLS[id][index]
			var kind: String = spell[2]
			var actor := battle.party[0]
			var ally := battle.party[1]
			var foe := battle.enemies[0]
			actor.focus = 2
			actor.hp -= 10
			ally.hp -= 24
			if kind=="spring":
				ally.hp = 0
				battle.sync_health()
			if kind in ["execute","kiln"]: foe.burn = 2
			if kind=="scrap": foe.charge = true
			if kind in ["broadcast","pounce","howl"]: foe.echo = 2
			if kind in ["gale","howl"]: foe.bleed = 2
			if kind=="jump": ally.focus = 0
			if kind in ["flurry","orbit"]: foe.hp = 1
			if kind=="foxfire": foe.expose = 1
			if kind=="nova": actor.barrier = 8
			battle.open_book()
			battle.book.choices[index].pressed.emit()
			check(battle.cursor == 1 and actor.focus == 2-spell[1] and not is_instance_valid(battle.book),spell[0]+" spends its cost once")
			techniques[kind] = true
			match kind:
				"ping": check(foe.hp==149-actor.attack and foe.echo==3 and actor.hp==actor.max_hp-10,"Call sign marks after damage")
				"band": check(foe.echo==2 and battle.enemies[1].echo==2 and foe.hp==150-ceili(actor.attack*0.75),"Wide band reaches all enemies")
				"tune": check(ally.hp==ally.max_hp-10 and ally.barrier==10 and actor.barrier==0,"Night shift protects the lowest health ratio")
				"broadcast": check(not foe.has("echo") and foe.hp==138-2*actor.attack and actor.hp==actor.max_hp-10,"Dead air exchanges all echoes for damage")
				"rake": check(foe.hp==148-actor.attack and foe.bleed==2,"Rake inflicts two bleed ticks")
				"gale": check(foe.hp==144-actor.attack and battle.enemies[1].hp==65-actor.attack,"Sirocco bonuses are checked per target")
				"howl": check(actor.barrier==9 and ally.barrier==9 and foe.echo==2,"Pack howl counts marked foes once")
				"pounce": check(foe.hp==150-ceili(2.5*actor.attack) and foe.echo==1 and actor.hp==actor.max_hp-5,"Leap benefits from and spends one Echo")
				"spark": check(foe.hp==149-actor.attack and foe.burn==2 and foe.heat==5,"Spark ignites")
				"kiln": check(foe.hp==142-actor.attack and battle.enemies[1].hp==65-actor.attack,"Kiln deals bonus damage to burning foes")
				"intercept": check(actor.guard and actor.intercept,"Cut in prepares a counter")
				"crescendo": check(foe.hp==145-actor.attack*2,"Last dance scales with missing HP")
				"rivet": check(foe.hp==148-actor.attack and foe.charge,"Bolt primes one enemy")
				"jam": check(foe.charge and foe.weak==4 and battle.enemies[1].charge and battle.enemies[1].weak==4,"Gear jam primes and weakens all enemies")
				"jump": check(ally.hp==ally.max_hp-12 and ally.focus==1 and actor.hp==actor.max_hp-10,"Jump leads select the lowest health ratio")
				"scrap": check(not foe.has("charge") and foe.hp==145-actor.attack*2 and battle.enemies[1].hp==60-actor.attack,"Only charged enemies take extra bomb damage")
				"fang": check(foe.hp==148-actor.attack and actor.hp==actor.max_hp-3,"Sound bite drains half of the damage")
				"feedback": check(foe.expose==1 and battle.enemies[1].expose==1,"Feedback marks both foes")
				"refrain": check(actor.chorus==6 and ally.chorus==6 and ally.hp==ally.max_hp-18,"Chorus boosts each teammate")
				"encore": check(foe.hp==150-actor.attack*2 and ally.hp==ally.max_hp-20,"Encore heals based on damage")
				"hook": check(foe.hp==150-actor.attack-3 and foe.expose==2,"Hook exposes after damage")
				"coins": check(foe.hp<150 and battle.enemies[1].hp<65 and actor.hp==actor.max_hp-2,"Coins drain both targets")
				"bluff": check(actor.guard and foe.weak==8 and battle.enemies[1].weak==8,"Bluff guards and weakens all")
				"foxfire": check(foe.hp==150-actor.attack*2-20 and foe.burn==2 and foe.expose==0,"Foxfire consumes a mark and burns")
				"lance": check(foe.hp==150-actor.attack-2 and actor.barrier==9,"Prism lance shields on hit")
				"dome": check(ally.barrier==10 and actor.barrier==10 and ally.hp==ally.max_hp-19,"Dome protects and heals")
				"orbit": check(foe.hp==0 and battle.enemies[1].hp==65-ceili(0.75*actor.attack),"Second comet finds a living target")
				"nova": check(foe.hp==150-actor.attack-14 and battle.enemies[1].hp==65-actor.attack-14 and actor.barrier==8,"Nova channels barrier")
				"cut": check(foe.hp==150-actor.attack-5,"Signature strike power")
				"sweep","chain","rain": check(battle.enemies[1].hp < 65,"Area spell hits second target")
				"aegis": check(ally.barrier==7 and actor.barrier==7,"Barrier covers the whole team")
				"crash": check(foe.hp==150-actor.attack*2-6,"Orbital strike doubles ATK")
				"charge": check(ally.focus==2 and actor.hp==actor.max_hp,"Share Focus and recover")
				"flurry": check(foe.hp==0 and battle.enemies[1].hp==47,"Tempest transfers remaining hits")
				"burn": check(foe.burn==2 and foe.heat==4,"Two ticks of strong burn")
				"firestorm": check(foe.burn==2 and battle.enemies[1].heat==3,"Mass burn")
				"fortify": check(actor.barrier==14 and actor.guard,"Fortify holds guard and barrier")
				"execute": check(foe.hp==150-actor.attack*2-12,"Exploit a burning target")
				"chill": check(foe.weak==6,"Winter moon applies weakness")
				"expose": check(foe.expose==3,"Parallax enables follow-up strikes")
				"void": check(foe.weak==4 and battle.enemies[1].weak==4,"Eclipse affects both foes")
				"venom": check(foe.venom==3,"Nightshade applies poison")
				"leaves": check(ally.hp==ally.max_hp-20 and battle.enemies[1].hp<65,"Volley heals as it strikes")
				"mend": check(ally.hp==ally.max_hp-2,"Mend selects most wounded")
				"spring": check(ally.hp==16 and not battle.arena.fallen.has(ally.name) and battle.arena.fighters[ally.name].visible,"Revived actor visibly returns")
			var hp: int = actor.hp
			if kind in ["burn","venom","rake"]: foe.hp = 1
			battle.take_turn("Guard")
			if kind in ["burn","venom","rake"]: check(foe.hp==0 and actor.hp==hp-4,"Delayed damage prevents retaliation from a fallen enemy")
			if kind=="intercept": check(foe.hp==150-actor.attack and actor.hp==hp-8 and not actor.has("intercept"),"One counter per guarded round")
			if kind=="chill": check(actor.hp==hp-10 and foe.weak==0,"Weakness expires after the reduced blow")
			if kind=="aegis": check(actor.hp==hp-9 and actor.barrier==0,"Barrier absorbs only its capacity")
			if kind=="fortify": check(actor.hp==hp and actor.barrier==6,"Guard reduces harm before barrier")
			battle.queue_free()
			await process_frame
	check(techniques.size()==company.ORDER.size()*4-1,"Only Starcut and Skybreaker share a damage pattern")
	astral.reduced_motion = previous

func test_equipment() -> void:
	var g = Progress.Armory
	var p := Progress.new()
	p.temporary = true
	p.state.beacon = true
	p.recruit_nysera()
	check(g.library().size()==95 and g.GEMS.size()==11,"Complete item and gemstone libraries")
	check(p.attack_bonus()==3 and p.combatant("nysera").attack==12,"A legacy start has the original stats")
	check(not p.wear("traveler","feet","w50") and not p.wear("kaia","main_hand","w50"),"Reject incompatible gear or unrecruited wearer")
	check(not p.wear("traveler","main_hand","starblade") and not p.wear("traveler","main_hand","ghost"),"Unknown and unearned relics cannot be equipped")
	check(p.wear("nysera","main_hand","w50") and not p.wear("traveler","main_hand","w50"),"Reserve a single item for its wearer")
	check(p.wear("traveler","main_hand","w50",true) and g.holder(p.state,"w50")=="traveler" and not g.loadout(p.state,"nysera").has("main_hand"),"Explicit transfer moves the sole copy")
	check(not p.socket("w50",-1,"ruby") and not p.socket("w50",1,"ruby") and not p.socket("w50",0,"pearl"),"Socket bounds and valid gem IDs")
	var attack := p.attack_bonus()
	check(p.socket("w50",0,"ruby") and p.attack_bonus()==attack+2,"Ruby modifies the equipped weapon")
	check(not p.socket("w50",0,"ruby") and not p.socket("w20",0,"ruby"),"No duplicated gem or replacement payment")
	check(p.socket("w50",0,"emerald") and p.state.gear.gems.ruby==1 and p.attack_bonus()==attack,"Swap refunds the first gem")
	check(p.socket("w50",0,"") and p.state.gear.gems.emerald==1 and not p.socket("w50",0,""),"Removal refunds once")
	var legacy := p.state.duplicate(true)
	legacy.erase("gear")
	legacy.weapon = "hunter_blade"
	check(Progress.normalize(legacy,true).gear.worn.traveler.main_hand=="hunter_blade","Migrate already equipped weapon")
	var copy := p.state.duplicate(true)
	for i in 93:
		var first: Dictionary = g.award(copy,100+i,i%4+1)
		var second: Dictionary = g.award(p.state,100+i,i%4+1)
		check(first == second,"Seeded loot reproducibility")
	check(p.state.gear.found.size()==80 and copy==p.state,"No duplicate drops and finite pool pays credits")
	g.practice(p.state)
	for key in g.catalog:
		var item: Dictionary = g.catalog[key]
		check(p.wear("nysera",item.slot,key,true),"Equip "+key+" independent of class")
		check(g.stones(p.state,key).size()==item.holes,"Socket count from schema")
		for i in range(item.holes):
			p.state.gear.gems.ruby += 1
			check(p.socket(key,i,"ruby"),"Populate each socket")
	for key in g.SETS:
		for slot in ["chest","leggings","feet","accessory"]:
			check(p.wear("nysera",slot,key+"_"+slot),"Set member available")
		var worn: Dictionary = g.loadout(p.state,"nysera")
		var bonus: Dictionary = g.bonuses(p.state,worn)
		var spec: Array = g.SETS[key]
		var sum := 0
		for gear in worn.values(): sum += int(g.attributes(p.state,gear).get(spec[2],0))
		check(bonus[spec[2]]==sum+spec[3],"Activate "+spec[0]+" at four pieces")
		p.wear("nysera","feet","")
		check(g.pieces(worn,key)==3 and g.bonuses(p.state,worn).get(spec[2],0)==sum-g.attributes(p.state,key+"_feet").get(spec[2],0),"Remove bonus on breaking a set")
	var code := p.transfer_code()
	check(code.length()>5000 and code.length()<=Progress.LIMIT and Progress.read_code(code)==p.state,"Round trip fully socketed collection")
	var valid := p.state.duplicate(true)
	p.state.gear.sockets.w50 = ["stone"]
	check(Progress.read_code(p.transfer_code()).is_empty(),"Reject malformed socket gem")
	p.state = valid.duplicate(true)
	p.state.gear.worn.traveler.main_hand = p.state.gear.worn.nysera.main_hand
	check(Progress.read_code(p.transfer_code()).is_empty(),"Reject one item on two people")
	p.state = valid.duplicate(true)
	p.state.gear.found.w20 = -5
	check(Progress.read_code(p.transfer_code()).is_empty(),"Reject negative equipment roll")
	p.state = valid
	p.state.gear.gems.ruby = 0.25
	check(Progress.read_code(p.transfer_code()).is_empty(),"Reject fractional gem counts")

func test_pack() -> void:
	var astral = preload("res://scripts/astral_ui.gd")
	var previous: bool = astral.reduced_motion
	var world = preload("res://main.gd").new()
	var p: Progress = world.progress
	p.save_path = "user://gear_%d.json" % Time.get_ticks_usec()
	p.state.reduced_motion = true
	p.state.beacon = true
	p.recruit_nysera()
	root.add_child(world)
	world.hud.bag.emit()
	await process_frame
	var pack = world.inventory_panel
	check(pack.get_global_rect().end.x<=1280 and pack.get_global_rect().end.y<=720,"Armory fits landscape")
	pack.selector.nysera.pressed.emit()
	pack.slots.cosmetic.pressed.emit()
	check(pack.buy.visible and not pack.equip.visible,"Outfits preview before spending")
	var funds := int(p.state.credits)
	var price := int(pack.price())
	pack.buy.pressed.emit()
	pack.purchase()
	check(p.state.credits==funds-price and pack.equip.visible,"Purchase exactly once")
	pack.equip.pressed.emit()
	check(p.combatant("nysera").worn.cosmetic==pack.item and pack.view.figure.region_enabled,"Equip alternate painted outfit")
	pack.slots.main_hand.pressed.emit()
	var expected: String = pack.item
	pack.equip.pressed.emit()
	pack.sockets.pressed.emit()
	await process_frame
	check(pack.modal.visible and pack.gem_options.size()==11,"Open all gemstone choices")
	pack.gem_options.ruby.pressed.emit()
	check(p.load_game() and p.state.gear.sockets[expected][0]=="ruby","Persist gem choice through UI")
	pack.show_stats()
	world.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(is_instance_valid(pack) and not is_instance_valid(pack.modal),"Back closes stats without losing the pack")
	pack.show_supplies()
	world.dismiss()
	world.dismiss()
	await process_frame
	world.open_camp("nysera")
	world.camp.gear_requested.emit("nysera")
	check(world.inventory_panel.hero=="nysera" and not world.camp.visible,"Open gear in current camp context")
	world.close_pack()
	check(world.camp.selected=="nysera" and world.camp.visible,"Return to character")
	world.close_camp()
	Progress.Armory.practice(p.state)
	var meshes := []
	for i in 8:
		p.wear("traveler","main_hand","w%d3"%i,true)
		world.apply_loadout()
		var mesh = world.visual.weapon.mesh
		check(world.visual.weapon.visible and mesh.get_surface_count()==1 and mesh not in meshes,"Distinct 3D weapon "+str(i))
		meshes.append(mesh)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.save_path))
	world.queue_free()
	await process_frame
	astral.reduced_motion = previous

func test_gem_battle() -> void:
	var astral = preload("res://scripts/astral_ui.gd")
	var previous: bool = astral.reduced_motion
	astral.reduced_motion = true
	var battle := Battle.new()
	root.add_child(battle)
	var member := Progress.Company.member("traveler",1,{"focus":1,"ward":6,"leech":2,"armor":20,"thorns":3,"regen":1,"spell":4})
	var party: Array[Dictionary] = [member]
	var foes: Array[Dictionary] = [{"name":"Hunter","hp":50,"max_hp":50,"attack":15}]
	battle.begin(party,foes)
	check(battle.party[0].focus==2 and battle.party[0].barrier==6,"Focus and barrier bonuses at battle start")
	battle.party[0].hp = 40
	battle.take_turn("Skill")
	check(battle.party[0].hp==37 and battle.enemies[0].hp==32,"Spell damage, armor, barrier, drain, thorns and regen resolve in order")
	battle.queue_free()
	await process_frame
	astral.reduced_motion = previous

func test_armed_poses() -> void:
	var astral = preload("res://scripts/astral_ui.gd")
	var armed = preload("res://scripts/armed_actor.gd")
	var previous: bool = astral.reduced_motion
	astral.reduced_motion = true
	var p := Progress.new()
	p.temporary = true
	p.state.party = Progress.Company.ORDER.duplicate()
	Progress.Armory.practice(p.state)
	for id in p.state.party:
		for i in 8:
			var weapon := "w%d3"%i
			p.wear(id,"main_hand",weapon,true)
			var costumes := ["","","","","moon_hare","harlequin","solar_guard",""]
			p.wear(id,"cosmetic",costumes[i],true)
			var user := p.combatant(id)
			check(armed.needed(user) and user.weapon == Progress.Armory.WEAPONS[i],"Visible gear matches main hand")
			var figure = armed.new()
			root.add_child(figure)
			figure.setup(user)
			for frame in 3:
				figure.set_pose(frame)
				check(figure.grip.visible and figure.art.polygon.size()>=4 and figure.grip.position.is_finite(),"Ready, strike and block grip data")
				var poly: PackedVector2Array = figure.art.polygon
				check(not Geometry2D.triangulate_polygon(poly).is_empty(),"Pose can be triangulated")
			figure.queue_free()
		await process_frame
	p.wear("nysera","main_hand","w53",true)
	p.wear("nysera","cosmetic","moon_hare",true)
	var battle := Battle.new()
	root.add_child(battle)
	var party: Array[Dictionary] = [p.combatant("nysera")]
	var foe: Array[Dictionary] = [{"name":"Hunter","hp":90,"max_hp":90,"attack":4}]
	battle.begin(party,foe)
	var moves := []
	battle.combat_event.connect(func(user,move,_target,_damage):
		if user=="Nysera" and move!="Thorns": moves.append(move))
	battle.take_turn("Attack")
	check(moves==["Attack"] and battle.arena.drawings.Nysera.look==0,"A bow replaces bare-hand jabs without losing the costume")
	battle.queue_free()
	await process_frame
	astral.reduced_motion = previous
