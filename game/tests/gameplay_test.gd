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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.save_path))
	test_portrait()
	test_rig()
	test_inertia()
	test_secondary_reversal()
	test_combo()
	test_combat_events()
	test_combat_reactions()
	call_deferred("finish_timed_tests")

func finish_timed_tests() -> void:
	await test_timed_combo()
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
	rig.apply_walk_pose(PI/2.0,1.0)
	check(rig.joints["thigh_l"].rotation > 0.0 and rig.joints["thigh_r"].rotation < 0.0,"Opposing walk strides")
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
	battle.take_turn("Guard")
	check(events.size() == 2,"Guard and retaliation emit events")
	if events.size() == 2:
		check(events[0] == ["Nysera","Guard","Nysera",0],"Guard event targets actor")
		check(events[1] == ["Hunter","Attack","Nysera",3],"Retaliation reports mitigated damage")
	battle.take_turn("Skill")
	check(events.size() == 3,"Lethal skill emits one event without retaliation")
	if events.size() == 3:
		check(events[2] == ["Nysera","Skill","Hunter",10],"Overkill reports actual HP lost")
	battle.free()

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
	await create_timer(0.5).timeout
	check(not battle.combo_busy and events.size() == 3,"Recovery unlocks turn after retaliation")
	battle.free()
	astral.reduced_motion = previous
