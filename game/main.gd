extends Node3D
const Chapter = preload("res://scripts/chapter.gd")
const Site = preload("res://scripts/landing_site.gd")
var objective: Label
var marker: MeshInstance3D
var guardian: Node3D
var hero: CharacterBody3D
var camera: Camera3D
var status: Label
var touch := Vector2.ZERO
var beacon: MeshInstance3D
var activated := false
var outfit := 0
const Visual = preload("res://scripts/character_visual.gd")
var visual: Node3D
var nysera: Sprite3D
var portrait: NyseraPortrait
var previous_motion_speed := 0.0
const NyseraPortrait = preload("res://scripts/nysera_portrait.gd")
var met_nysera := false
var interaction_held := false
const Battle = preload("res://scripts/battle.gd")
var battle: Control
var rescued := false
var ui_layer: CanvasLayer
const Progress = preload("res://scripts/progress.gd")
var progress = Progress.new()
var inventory_panel: PanelContainer
var inventory_text: Label
const Astral = preload("res://scripts/astral_ui.gd")
var ui_root: Control
const Emberfall = preload("res://scripts/emberfall.gd")
var village_panel: PanelContainer
var village_root: Node3D
var crop_root: Node3D
var interior: Node3D
var crop_signature := ""
const Inspection = preload("res://scripts/inspection.gd")
var inspection: PanelContainer

func box(parent: Node3D, pos: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = dimensions
	mesh.mesh = shape
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material_override = mat
	parent.add_child(mesh)
	mesh.position = pos
	return mesh

func _ready():
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#263b50")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#aabbe9")
	env.environment.ambient_light_energy = 0.65
	add_child(env)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.shadow_enabled = true
	sun.light_color = Color("#ffdeb7")
	sun.light_energy = 0.78
	sun.rotation_degrees = Vector3(-55, -35, 0)
	box(self, Vector3(0,-0.25,0), Vector3(30,0.5,30), Color("#394d46"))
	var site := Site.new()
	add_child(site)
	marker = site.shape(Vector3.ZERO,0.0,0.28,0.52,"ffd887",4)
	marker.material_override = StandardMaterial3D.new()
	marker.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override.albedo_color = Color("#ffd887")
	hero = CharacterBody3D.new()
	add_child(hero)
	visual = Visual.new()
	hero.add_child(visual)
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.8
	collider.shape = capsule
	hero.add_child(collider)
	collider.position.y = 0.9
	beacon = box(self, Vector3(3,0.7,2), Vector3(0.7,1.4,0.7), Color.CYAN)
	var wreck := StaticBody3D.new()
	add_child(wreck)
	wreck.position = Vector3(-5,1,3)
	box(wreck, Vector3.ZERO, Vector3(6,2,3), Color("#727e90"))
	var wreck_collision := CollisionShape3D.new()
	var wreck_shape := BoxShape3D.new()
	wreck_shape.size = Vector3(6,2,3)
	wreck_collision.shape = wreck_shape
	wreck.add_child(wreck_collision)
	nysera = Sprite3D.new()
	var production_art := load("res://art/nysera/0_neutral_full.png") as Texture2D
	nysera.texture = production_art if production_art != null else preload("res://art/nysera_concept.svg")
	nysera.pixel_size = 1.8 / float(nysera.texture.get_height())
	nysera.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(nysera)
	nysera.position = Vector3(7,1,5)
	nysera.visible = false
	camera = Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 12
	camera.current = true
	var ui := CanvasLayer.new()
	ui_layer = ui
	add_child(ui)
	ui_root = Control.new()
	ui.add_child(ui_root)
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = Astral.make_theme()
	var hud := PanelContainer.new()
	ui_root.add_child(hud)
	hud.position = Vector2(24,20)
	var hud_layout := VBoxContainer.new()
	hud.add_child(hud_layout)
	objective = Astral.heading("I   /   BROKEN HORIZON")
	hud_layout.add_child(objective)
	status = Label.new()
	status.custom_minimum_size.x = 780
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_layout.add_child(status)
	portrait = NyseraPortrait.new()
	portrait.position = Vector2(950,100)
	portrait.size = Vector2(310,400)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(portrait)
	portrait.hide()
	status.text = "Your ship fell out of orbit. A distress signal pulses beyond the wreck."
	progress.load_game()
	activated = progress.state["beacon"]
	rescued = progress.state["rescued"]
	nysera.visible = activated
	visual.equip(1 if progress.state["weapon"] in ["hunter_blade","starblade"] else 0)
	if rescued: status.text = "Nysera has joined. Progress restored."
	elif activated: status.text = "Beacon recovered. Find Nysera."
	var controls := HBoxContainer.new()
	ui_root.add_child(controls)
	controls.position = Vector2(24,600)
	for pair in [["Left",Vector2(-1,0)],["Up",Vector2(0,-1)],["Down",Vector2(0,1)],["Right",Vector2(1,0)]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(100,80)
		controls.add_child(b)
		var direction: Vector2 = pair[1]
		b.button_down.connect(func(): touch = direction)
		b.button_up.connect(func(): touch = Vector2.ZERO)
	var interact := Button.new()
	interact.text = "Interact"
	interact.custom_minimum_size = Vector2(130,80)
	controls.add_child(interact)
	interact.pressed.connect(interaction)
	var wardrobe := Button.new()
	wardrobe.text = "Outfit"
	wardrobe.custom_minimum_size = Vector2(120,80)
	controls.add_child(wardrobe)
	wardrobe.pressed.connect(open_inspection)
	var bag := Button.new()
	bag.text = "Inventory"
	bag.custom_minimum_size = Vector2(130,80)
	controls.add_child(bag)
	bag.pressed.connect(toggle_inventory)
	Astral.accent(interact,Color("#f8cd83"))
	for child in controls.get_children():
		Astral.wire_button(child)
	var motion := Button.new()
	motion.text = "Motion: On"
	controls.add_child(motion)
	motion.pressed.connect(func():
		Astral.reduced_motion = not Astral.reduced_motion
		motion.text = "Motion: Off" if Astral.reduced_motion else "Motion: On")
	Astral.wire_button(motion)
	Astral.stagger(controls)
	visual.apply_cosmetics(progress.state["wardrobe"],progress.state["dyes"],progress.DYES)
	if progress.state["village"]: enter_village()
	update_objective()

func update_objective() -> void:
	var stage := Chapter.stage(progress.state)
	var step: Array = Chapter.STEPS[stage]
	marker.visible = stage < 6 and not is_instance_valid(interior) and not is_instance_valid(battle)
	marker.position = step[1]+Vector3.UP*2.55
	var offset: Vector3 = step[1]-hero.position
	var angle := atan2(offset.z+offset.x,offset.x-offset.z)
	var arrow: String = ["→","↘","↓","↙","←","↖","↑","↗"][posmod(roundi(angle*4/PI),8)]
	var hint := "Interact" if offset.length() < 1.8 else "%s  %d m" % [arrow,ceili(offset.length())]
	if stage == 6: hint = "Free roam"
	if is_instance_valid(interior): hint = "Exit south"
	objective.text = "I   /   BROKEN HORIZON     •     %s    %s" % [step[0],hint]
	beacon.visible = not activated
	if is_instance_valid(guardian): guardian.visible = not progress.state.recorder

func open_inspection() -> void:
	if is_instance_valid(inspection) or is_instance_valid(battle) or is_instance_valid(village_panel) or is_instance_valid(inventory_panel): return
	inspection = Inspection.new()
	ui_root.add_child(inspection)
	inspection.position = Vector2(250,120)
	inspection.begin(progress,visual)
	Astral.reveal(inspection)

func enter_village() -> void:
	if is_instance_valid(village_root): return
	progress.state["village"] = true
	progress.save_game()
	village_root = Node3D.new()
	add_child(village_root)
	for i in range(3):
		var x := 9.0 + i * 3.0
		box(village_root,Vector3(x,1,-8),Vector3(2.5,2,3),Color("#c9a87a"))
		var roof := box(village_root,Vector3(x,2.2,-8),Vector3(2.8,0.4,3.3),Color("#824c3d"))
		roof.rotation.z = 0.08
	for i in range(4):
		box(village_root,Vector3(8+i%2*2,0.08,-3-i/2*2),Vector3(1.6,0.16,1.6),Color("#69442c"))
	box(village_root,Vector3(12,0.65,-3),Vector3(1.6,1.3,0.8),Color("#c99d55"))
	var merchant := Visual.new()
	village_root.add_child(merchant)
	merchant.position = Vector3(12,0,-4)
	var courier := Visual.new()
	village_root.add_child(courier)
	courier.position = Chapter.COURIER
	courier.apply_cosmetics({},{"cloak":3,"torso":1},progress.DYES)
	guardian = Node3D.new()
	village_root.add_child(guardian)
	guardian.position = Chapter.RELAY
	box(guardian,Vector3.UP,Vector3(1.2,1.2,1.2),Color("#343451")).rotation.z = PI/4
	box(guardian,Vector3(0,1,0.62),Vector3(0.9,0.16,0.12),Color("#ff6848"))
	for side in [-1,1]:
		box(guardian,Vector3(side,1,0),Vector3(0.25,1.8,0.4),Color("#d2a662"))
	crop_root = Node3D.new()
	village_root.add_child(crop_root)
	nysera.position = Vector3(10,1,-1)
	hero.position = Vector3(8,0,-1)
	status.text = "EMBERFALL | Approach the gold merchant stall and interact."

func refresh_crops() -> void:
	if not is_instance_valid(crop_root): return
	var signature := JSON.stringify(progress.state["plots"])
	if signature == crop_signature: return
	crop_signature = signature
	for child in crop_root.get_children(): child.queue_free()
	for i in range(4):
		var p: Dictionary = progress.state["plots"][i]
		if p.is_empty(): continue
		var pos := Vector3(8+i%2*2,0.2,-3-i/2*2)
		var h := 0.25 + int(p["growth"])*0.25
		for j in range(3):
			box(crop_root,pos+Vector3(j*0.35-0.35,h/2,0),Vector3(0.13,h,0.13),Color("#80b66e"))
			if p.get("crop","sungrain") == "moonroot":
				var plant := Sprite3D.new()
				plant.texture = preload("res://art/moonroot.svg")
				plant.pixel_size = h/128.0
				plant.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				crop_root.add_child(plant)
				plant.position = pos+Vector3(j*0.35-0.35,h,0)
			else: box(crop_root,pos+Vector3(j*0.35-0.35,h,0),Vector3(0.2,0.25,0.2),Color("#e5c46b"))

func enter_home() -> void:
	if not progress.state["farm_owned"]:
		status.text = "Purchase the farmhouse from Mira first."
		return
	interior = Node3D.new()
	add_child(interior)
	village_root.hide()
	nysera.hide()
	box(interior,Vector3(0,0.02,0),Vector3(8,0.1,7),Color("#a27b59"))
	box(interior,Vector3(0,1.2,-3.5),Vector3(8,2.4,0.2),Color("#e1c7a1"))
	box(interior,Vector3(-4,1.2,0),Vector3(0.2,2.4,7),Color("#e1c7a1"))
	box(interior,Vector3(-2,0.4,-2),Vector3(1.5,0.8,2.3),Color("#566e91"))
	box(interior,Vector3(2,0.65,-2),Vector3(1.4,1.3,0.8),Color("#805438"))
	hero.position = Vector3(0,0,2)
	status.text = "FARMHOUSE | Interact near bed to rest; near entrance to leave."

func open_homestead() -> void:
	village_panel = Emberfall.new()
	ui_root.add_child(village_panel)
	village_panel.position = Vector2(310,70)
	village_panel.patrol_requested.connect(start_encounter.bind(true))
	village_panel.begin(progress)
	Astral.reveal(village_panel)

func toggle_inventory() -> void:
	if is_instance_valid(battle) or is_instance_valid(inspection) or is_instance_valid(village_panel): return
	if is_instance_valid(inventory_panel):
		inventory_panel.queue_free()
		inventory_panel = null
		return
	inventory_panel = PanelContainer.new()
	ui_root.add_child(inventory_panel)
	inventory_panel.position = Vector2(138,150)
	var columns := HBoxContainer.new()
	columns.name = "Columns"
	columns.add_theme_constant_override("separation",32)
	inventory_panel.add_child(columns)
	var layout := VBoxContainer.new()
	columns.add_child(layout)
	layout.add_child(Astral.heading("01    /    FIELD PACK"))
	var summary := ScrollContainer.new()
	summary.custom_minimum_size = Vector2(462,310)
	layout.add_child(summary)
	inventory_text = Label.new()
	inventory_text.add_theme_font_size_override("font_size",19)
	inventory_text.add_theme_constant_override("line_spacing",6)
	summary.add_child(inventory_text)
	inventory_text.text = progress.summary()
	var weapons := VBoxContainer.new()
	weapons.name = "Weapons"
	columns.add_child(weapons)
	weapons.add_child(Astral.heading("02    /    ARMORY"))
	for id in ["survival_blade","hunter_blade","starblade"]:
		var b := Button.new()
		b.name = id
		b.custom_minimum_size = Vector2(450,68)
		b.disabled = not progress.state.inventory.has(id)
		Astral.wire_button(b)
		weapons.add_child(b)
		b.pressed.connect(equip_item.bind(id))
	var close := Button.new()
	close.text = "Return to field"
	weapons.add_child(close)
	Astral.wire_button(close)
	close.pressed.connect(toggle_inventory)
	close.grab_focus()
	refresh_weapons(weapons)
	Astral.reveal(inventory_panel)
	Astral.stagger(weapons)

func refresh_weapons(row: VBoxContainer) -> void:
	for id in ["survival_blade","hunter_blade","starblade"]:
		var b := row.get_node(id) as Button
		var selected: bool = progress.state.weapon == id
		var tag := "Locked" if b.disabled else ("Equipped" if selected else "Equip")
		b.text = "%s    +%d     •     %s" % [progress.ITEMS[id].name,progress.ITEMS[id].attack,tag]
		Astral.accent(b,Color("#f8cd83" if selected else "#92ded9"))

func equip_item(id: String) -> void:
	if progress.equip_weapon(id):
		inventory_text.text = progress.summary()
		refresh_weapons(inventory_panel.get_node("Columns/Weapons"))
		visual.equip(1 if id in ["hunter_blade","starblade"] else 0)
		visual.apply_cosmetics(progress.state["wardrobe"],progress.state["dyes"],progress.DYES)

func change_outfit():
	outfit = (outfit + 1) % 2
	visual.equip(outfit)

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		change_outfit()
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X:
		change_outfit()

func interaction():
	if is_instance_valid(battle) or is_instance_valid(inventory_panel) or is_instance_valid(village_panel) or is_instance_valid(inspection): return
	if is_instance_valid(interior):
		if hero.position.distance_to(Vector3(-2,0,-2)) < 1.8:
			progress.rest()
			status.text = "Rested. Day %d." % progress.state["day"]
		elif hero.position.z > 1.5:
			interior.queue_free()
			interior = null
			village_root.show()
			nysera.show()
			hero.position = Vector3(9,0,-6)
			status.text = "EMBERFALL | Welcome home."
		return
	if progress.state.village and hero.position.distance_to(Chapter.COURIER) < 1.8:
		if Chapter.report(progress):
			status.text = "CHAPTER I COMPLETE • The missing villagers boarded your ship before launch. The Queen summons you. +50 XP, +30 credits, Royal Starblade."
		elif progress.state.case_closed:
			status.text = "Courier: The Queen has your evidence. Equip the Royal Starblade in Inventory."
		else:
			progress.state.commission = true
			progress.save_game()
			status.text = "Courier: Your engines were sabotaged. The relay holds your flight recorder. Guard when its core glows red."
		return
	if Chapter.stage(progress.state) == 4 and hero.position.distance_to(Chapter.RELAY) < 1.8:
		start_encounter(false,true)
		return
	if progress.state["village"] and hero.position.distance_to(Vector3(9,0,-7)) < 2.0:
		enter_home()
		return
	if progress.state["village"] and hero.position.distance_to(Vector3(10,0,-1)) < 1.5:
		status.text = "Nysera: I never expected to find peace here. Thank you."
		open_homestead()
		return
	if progress.state["village"] and hero.position.distance_to(Vector3(12,0,-3)) < 2.5:
		open_homestead()
		return
	if activated and not progress.state.village and hero.position.distance_to(Vector3(7,0,5)) < 2.0:
		if rescued:
			enter_village()
			status.text = "EMBERFALL | Approach the gold merchant stall and interact."
			return
		if met_nysera:
			start_encounter(false)
			return
		met_nysera = true
		portrait.show()
		Astral.reveal(portrait)
		status.text = "Nysera: The hunters are close. Help me fight them. Interact again to begin."
	elif not activated and hero.position.distance_to(Vector3(3,0,2)) < 2.0:
		activated = true
		progress.state["beacon"] = true
		progress.save_game()
		nysera.visible = true
		status.text = "Beacon recovered. Investigate the silver-haired stranger to the southeast."

func start_encounter(patrol: bool, boss := false) -> void:
	portrait.hide()
	battle = Battle.new()
	ui_root.add_child(battle)
	battle.position = Vector2.ZERO
	var bonus: int = progress.party_level()-1
	var members: Array[Dictionary] = [{"name":"Traveler","hp":55,"max_hp":55,"attack":6 + progress.attack_bonus() + bonus},{"name":"Nysera","hp":45,"max_hp":45,"attack":12 + bonus}]
	var opponents: Array[Dictionary] = [{"name":"Hunter","hp":38,"max_hp":38,"attack":8},{"name":"Scout","hp":26,"max_hp":26,"attack":6}]
	if patrol:
		for enemy in opponents:
			enemy.hp += 4*bonus
			enemy.max_hp = enemy.hp
			enemy.attack += bonus/3
	if boss:
		opponents = [{"name":"Relay Guardian","hp":124,"max_hp":124,"attack":9,"guardian":true}]
	battle.finished.connect(encounter_result.bind(patrol,boss))
	battle.combat_event.connect(_on_combat_event)
	battle.action_performed.connect(_on_combat_action)
	portrait.clear_combat_motion()
	battle.begin(members,opponents)
	Astral.reveal(battle)
func _on_combat_action(actor_name: String, action: String) -> void:
	if actor_name == "Nysera" and action in ["Attack","Skill"]:
		portrait.play_attack(1.0 if action == "Skill" else 0.75)

func _on_combat_event(actor_name: String, action: String, target_name: String, damage: int) -> void:
	if actor_name == "Nysera" and action == "Guard":
		portrait.play_reaction("guard")
	if target_name == "Nysera" and damage > 0:
		portrait.play_reaction("hit")

func encounter_result(victory: bool, patrol: bool, boss := false) -> void:
	portrait.clear_combat_motion()
	portrait.hide()
	battle = null
	interaction_held = true
	if boss:
		if victory:
			progress.state.recorder = true
			progress.save_game()
		status.text = "Nysera: That is my brother’s name on the passenger list. Take this to the courier." if victory else "Regroup. Guard the red pulse and use Skills between pulses."
		return
	if patrol:
		if victory: progress.patrol_reward()
		status.text = "Patrol won! +25 XP, +5 credits. Party Lv %d" % progress.party_level() if victory else "Patrol lost. Regroup in Emberfall."
		return
	rescued = victory
	if victory: progress.recruit_nysera()
	status.text = "Nysera joins! +25 XP. Next destination: Emberfall." if victory else "The hunters remain. Interact with Nysera to retry."
func _physics_process(delta):
	refresh_crops()
	update_objective()
	if is_instance_valid(battle) or is_instance_valid(inventory_panel) or is_instance_valid(village_panel) or is_instance_valid(inspection):
		hero.velocity = Vector3.ZERO
		visual.animate_motion(Vector3.ZERO,delta)
		update_portrait_motion(delta)
		return
	var d := touch
	d.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	d.y += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	var pressed := Input.is_physical_key_pressed(KEY_SPACE)
	if Input.get_connected_joypads().size() > 0:
		var pad := Input.get_connected_joypads()[0]
		d += Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X),Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		pressed = pressed or Input.is_joy_button_pressed(pad, JOY_BUTTON_A)
	if pressed and not interaction_held: interaction()
	interaction_held = pressed
	var start := hero.position
	if d.length() > 0.18:
		d = d.limit_length()
		hero.velocity = Vector3(d.x+d.y,0,d.y-d.x) * 3.0
		hero.move_and_slide()
		
	else:
		hero.velocity = Vector3.ZERO
	if is_instance_valid(interior):
		hero.position.x = clampf(hero.position.x,-3.7,3.7)
		hero.position.z = clampf(hero.position.z,-3.2,3.2)
	hero.position.x = clampf(hero.position.x,-14,14)
	hero.position.z = clampf(hero.position.z,-14,14)
	hero.velocity = (hero.position-start)/delta
	visual.animate_motion(hero.velocity,delta)
	update_portrait_motion(delta)
	camera.position = hero.position + Vector3(8,10,8)
	camera.look_at(hero.position)

func update_portrait_motion(delta: float) -> void:
	var current_speed := hero.velocity.length()
	var acceleration := (current_speed-previous_motion_speed)/maxf(delta,0.001)
	previous_motion_speed = current_speed
	if is_instance_valid(portrait):
		portrait.set_movement_acceleration(clampf(acceleration/20.0,-1.0,1.0))
		portrait.set_locomotion(current_speed/4.25)
