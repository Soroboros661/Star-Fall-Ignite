extends Node3D
signal title_requested
const Score = preload("res://scripts/score.gd")

const Chapter = preload("res://scripts/chapter.gd")
const Map = preload("res://scripts/field_map.gd")
const Hud = preload("res://scripts/field_hud.gd")
const Visual = preload("res://scripts/character_visual.gd")
const NyseraPortrait = preload("res://scripts/nysera_portrait.gd")
const Battle = preload("res://scripts/battle.gd")
const Progress = preload("res://scripts/progress.gd")
const Astral = preload("res://scripts/astral_ui.gd")
const Emberfall = preload("res://scripts/emberfall.gd")
const Camp = preload("res://scripts/camp.gd")
var camp: Camp
const Inspection = preload("res://scripts/inspection.gd")

const SPEED := 4.25
const REACH := 1.65
var field := Map.new()
var hud := Hud.new()
var hero := CharacterBody3D.new()
var visual := Visual.new()
var progress := Progress.new()
var portrait := NyseraPortrait.new()
var status: Label
var ui_root := Control.new()
var inventory_panel: PanelContainer
var inventory_text: Label
var village_panel: PanelContainer
var inspection: PanelContainer
var journal: PanelContainer
var shade := ColorRect.new()
var battle: Control
var activated := false
var rescued := false
var met_nysera := false
var outfit := 0
var previous_motion_speed := 0.0
var interaction_held := false
var destination := Vector3.ZERO
var destination_id := ""
var walking := false

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#111729")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#c1d2ff")
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.light_color = Color("#ffdfbf")
	sun.light_energy = 1.0
	sun.rotation_degrees = Vector3(-45,20,0)
	add_child(field)
	add_child(hero)
	hero.add_child(visual)
	field.shadow(hero,1.15)
	var ui := CanvasLayer.new()
	add_child(ui)
	ui.add_child(ui_root)
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = Astral.make_theme()
	hud.field = field
	ui_root.add_child(hud)
	hud.tapped.connect(on_field_tap)
	hud.requested.connect(interaction)
	hud.guide.connect(follow_goal)
	hud.bag.connect(toggle_inventory)
	hud.camp.connect(open_camp)
	hud.dress.connect(open_inspection)
	hud.options.connect(open_journal)
	status = hud.status
	portrait.position = Vector2(960,137)
	portrait.size = Vector2(300,400)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(portrait)
	portrait.hide()
	apply_motion_settings()
	shade.color = Color("#040b1aab")
	ui_root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.hide()
	progress.load_game()
	activated = progress.state.beacon
	rescued = progress.state.rescued
	Astral.reduced_motion = progress.state.reduced_motion
	outfit = 1 if progress.state.weapon in ["hunter_blade","starblade"] else 0
	visual.equip(outfit)
	visual.apply_cosmetics(progress.state.wardrobe,progress.state.dyes,progress.DYES)
	if progress.state.village:
		enter_village()
	else:
		place(Map.SPAWN[Map.Zone.IMPACT])
		status.text = "Your ship fell out of orbit. Tap the beacon to follow the signal, or drag the compass to walk."
		if rescued: status.text = "Nysera is ready to guide you to Emberfall."
		elif activated: status.text = "The beacon picked up a voice beyond the wreck."
	update_objective()

func blocked() -> bool:
	return is_instance_valid(battle) or is_instance_valid(camp) or is_instance_valid(inventory_panel) or is_instance_valid(village_panel) or is_instance_valid(inspection) or is_instance_valid(journal)

func place(at: Vector2) -> void:
	stop_walk()
	hero.position = field.limit(field.ground(at))
	hero.velocity = Vector3.ZERO
	visual.animate_motion(Vector3.ZERO,0.0)
	field.follow(hero.position)
	previous_motion_speed = 0.0
	portrait.hide()
	update_objective()

func update_objective() -> void:
	var stage := Chapter.stage(progress.state)
	var step: Array = Chapter.STEPS[stage]
	hud.active_points.clear()
	hud.goal = step[1]
	match field.zone:
		Map.Zone.IMPACT:
			field.nysera.visible = activated
			hud.active_points.append("stranger" if activated else "beacon")
			if not progress.state.salvaged: hud.active_points.append("engine")
		Map.Zone.VILLAGE:
			hud.active_points.append_array(["courier","cottage","market","companion","garden"])
			field.guardian.visible = stage == 4
			if field.guardian.visible: hud.active_points.append("gate")
		Map.Zone.HOME:
			hud.active_points.append_array(["door","bed","hearth"])
			hud.goal = "door"
	hud.area.text = Map.NAMES[field.zone]
	hud.player = field.pixels(hero.position)
	var label: String = "Return to Emberfall" if field.zone == Map.Zone.HOME else step[0]
	if hud.goal != "":
		var dist := hero.position.distance_to(field.point(hud.goal))
		label += "   ·   %d m" % ceili(dist) if dist > REACH else "   ·   Here"
	hud.objective.text = label
	var nearby := closest()
	if walking:
		hud.use.text = "Stop walking"
	elif nearby != "":
		hud.use.text = verb(nearby)
	else:
		hud.use.text = "Follow trail" if hud.goal != "" else "Journal"

func verb(id: String) -> String:
	match id:
		"stranger":
			if rescued: return "To Emberfall"
			return "Fight hunters" if met_nysera else "Talk"
		"beacon": return "Recover"
		"gate": return "Challenge"
		"cottage": return "Enter home" if progress.state.farm_owned else "Buy home"
		"bed": return "Rest"
		"door": return "Leave"
		"engine": return "Salvage"
		"hearth": return "Cook"
		"market": return "Trade"
		"garden": return "Tend plots"
		_: return "Talk"

func closest() -> String:
	var radius := REACH
	var found := ""
	for id in hud.active_points:
		var distance := hero.position.distance_to(field.point(id))
		if distance <= radius:
			found = id
			radius = distance
	return found

func stop_walk() -> void:
	walking = false
	hud.travel_to = Vector2.ZERO
	destination_id = ""

func walk_to(where: Vector3, id := "") -> void:
	if blocked(): return
	destination = field.limit(where)
	destination_id = id
	walking = true
	hud.travel_to = field.pixels(destination)

func on_field_tap(pos: Vector2) -> void:
	if blocked(): return
	var id := hud.target_at(pos)
	if id == "":
		walk_to(field.from_screen(pos))
	else:
		visit(id)

func visit(id: String) -> void:
	if blocked() or not hud.active_points.has(id): return
	stop_walk()
	if hero.position.distance_to(field.point(id)) <= REACH:
		use_point(id)
	else:
		walk_to(field.point(id),id)

func follow_goal() -> void:
	if blocked(): return
	if hud.goal == "": open_journal()
	else: visit(hud.goal)

func interaction() -> void:
	if blocked(): return
	if walking:
		stop_walk()
		return
	var id := closest()
	if id == "": follow_goal()
	else: use_point(id)

func use_point(id: String) -> void:
	match id:
		"bed":
			progress.rest()
			status.text = "Rested until day %d. Watered crops have grown." % progress.state.day
		"hearth":
			status.text = progress.cook()
		"door":
			field.set_zone(Map.Zone.VILLAGE)
			place(Map.POINTS.cottage+Vector2(0,64))
			status.text = "Back in Emberfall. Tap the top left panel to find your next objective."
		"courier":
			if Chapter.report(progress):
				Score.fx("award")
				status.text = "Chapter I complete. The missing villagers boarded your ship before launch. +50 XP, +30 credits, Royal Starblade."
			elif progress.state.case_closed:
				status.text = "Courier: The Queen has your evidence. Equip the Royal Starblade in your pack."
			else:
				progress.state.commission = true
				progress.save_game()
				status.text = "Courier: Someone cut your engines. Liora can help. Find her at Camp. Guard when the relay goes red."
		"gate": start_encounter(false,true)
		"cottage":
			if progress.state.farm_owned: enter_home()
			else: open_homestead()
		"companion": open_homestead(Emberfall.Page.COMPANION)
		"market": open_homestead(Emberfall.Page.MARKET)
		"garden": open_homestead()
		"stranger":
			if rescued: enter_village()
			elif met_nysera: start_encounter(false)
			else:
				met_nysera = true
				portrait.show()
				Astral.reveal(portrait)
				status.text = "Nysera: Those hunters are after me. Please, draw their fire. I’ll take the scout."
		"beacon":
			activated = true
			Score.fx("award")
			progress.state.beacon = true
			progress.save_game()
			status.text = "A woman’s voice breaks through the static. She’s on the eastern trail."
		"engine":
			if progress.salvage(): status.text = "You pry two healing flasks from the flight kit. Use them in battle to restore 20 HP."
	update_objective()

func enter_village() -> void:
	if not progress.state.village:
		progress.state.village = true
		progress.save_game()
	field.set_zone(Map.Zone.VILLAGE)
	place(Map.SPAWN[Map.Zone.VILLAGE])
	status.text = "Kaia is recruiting at Camp. The Queen’s courier wants to talk about your crash."
	if progress.state.case_closed: status.text = "Emberfall is safe. The patrol board, market and homestead are open."
	elif progress.state.recorder: status.text = "The flight recorder is intact. Deliver it to the courier."
	elif progress.state.commission: status.text = "The guardian waits by the north gate. Guard the party during Red Pulse."

func enter_home() -> void:
	if not progress.state.farm_owned: return
	field.set_zone(Map.Zone.HOME)
	place(Map.SPAWN[Map.Zone.HOME])
	status.text = "Rest at the bed or brew a flask at the hearth with two Sungrain."

func open_camp(first := "") -> void:
	if blocked(): return
	camp = Camp.new()
	ui_root.add_child(camp)
	camp.closed.connect(close_camp)
	camp.spar.connect(spar)
	camp.begin(progress,first)
	Astral.reveal(camp)

func close_camp() -> void:
	if progress.temporary:
		title_requested.emit()
	else:
		camp.queue_free()
		camp = null
		update_objective()

func spar() -> void:
	if not progress.temporary or is_instance_valid(battle): return
	var first := camp.selected
	camp.queue_free()
	camp = null
	progress.state.inventory.flask = 2
	start_encounter(true)
	battle.finished.connect(func(_won): open_camp(first),CONNECT_ONE_SHOT)

func open_journal() -> void:
	if blocked(): return
	journal = PanelContainer.new()
	ui_root.add_child(journal)
	journal.position = Vector2(165,88)
	var body := VBoxContainer.new()
	journal.add_child(body)
	body.add_child(Astral.heading("I   /   Broken Horizon"))
	var chapter := Chapter.stage(progress.state)
	for i in range(6):
		var line := Label.new()
		line.text = "%02d     %s" % [i+1,Chapter.STEPS[i][0] if i <= chapter else "—"]
		line.modulate = Astral.GOLD if i == chapter else (Astral.MINT if i < chapter else Color("#8d97a8"))
		body.add_child(line)
	var row := HBoxContainer.new()
	body.add_child(row)
	for id in hud.active_points:
		var b := Button.new()
		b.text = Hud.TAGS[id]
		b.custom_minimum_size = Vector2(139,62)
		row.add_child(b)
		b.pressed.connect(func():
			journal.queue_free()
			journal = null
			visit(id))
		Astral.wire_button(b)
	var footer := HBoxContainer.new()
	body.add_child(footer)
	var motion := CheckButton.new()
	motion.text = "Reduced motion"
	motion.button_pressed = Astral.reduced_motion
	motion.toggled.connect(func(enabled):
		Astral.reduced_motion = enabled
		progress.state.reduced_motion = enabled
		progress.save_game())
	footer.add_child(motion)
	Astral.action(footer,"Save and title",save_and_title,188,58)
	var close := Button.new()
	close.text = "Return to field"
	close.pressed.connect(journal.queue_free)
	footer.add_child(close)
	close.grab_focus()
	Astral.reveal(journal)

func save_and_title() -> void:
	if progress.save_game():
		title_requested.emit()
	else:
		status.text = "Could not save. Free some storage before leaving."
		dismiss()

func apply_motion_settings() -> void:
	var config := ConfigFile.new()
	if config.load(Inspection.MOTION_CONFIG) != OK: return
	portrait.hair_motion = preload("res://scripts/stance.gd").intensity(config,"hair")
	portrait.body_motion = preload("res://scripts/stance.gd").intensity(config,"torso")
	portrait.clothing_motion = preload("res://scripts/stance.gd").intensity(config,"cloth")

func open_inspection() -> void:
	if blocked(): return
	inspection = Inspection.new()
	ui_root.add_child(inspection)
	inspection.begin(progress,visual)
	inspection.tree_exited.connect(apply_motion_settings,CONNECT_ONE_SHOT)
	Astral.reveal(inspection)

func open_homestead(page := Emberfall.Page.GARDEN) -> void:
	if blocked(): return
	village_panel = Emberfall.new()
	ui_root.add_child(village_panel)
	village_panel.patrol_requested.connect(start_encounter.bind(true))
	village_panel.begin(progress,page)
	Astral.reveal(village_panel)

func toggle_inventory() -> void:
	if blocked() and not is_instance_valid(inventory_panel): return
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
		outfit = 1 if id in ["hunter_blade","starblade"] else 0
		visual.equip(outfit)
		visual.apply_cosmetics(progress.state["wardrobe"],progress.state["dyes"],progress.DYES)

func change_outfit():
	outfit = (outfit + 1) % 2
	visual.equip(outfit)
	visual.apply_cosmetics(progress.state.wardrobe,progress.state.dyes,progress.DYES)

func dismiss() -> bool:
	if is_instance_valid(camp):
		close_camp()
		return true
	for panel in [journal,inventory_panel,inspection,village_panel]:
		if is_instance_valid(panel):
			panel.queue_free()
			return true
	if walking:
		stop_walk()
		return true
	if is_instance_valid(battle):
		# Back must never discard an active fight or bypass the result screen.
		if is_instance_valid(battle.book): battle.close_book()
		elif not battle.active: battle.actions.get_child(-1).pressed.emit()
		return true
	return false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		if not dismiss(): get_tree().quit()

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		if not dismiss(): open_journal()
		get_viewport().set_input_as_handled()
		return
	if blocked(): return
	if event.is_action_pressed("ui_accept") and event is InputEventKey and event.keycode == KEY_ENTER:
		interaction()
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_J: open_journal()
			KEY_P: open_camp()
			KEY_I: toggle_inventory()
			KEY_C: open_inspection()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		change_outfit()
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_X: change_outfit()
			JOY_BUTTON_Y: toggle_inventory()
			JOY_BUTTON_START: open_journal()
			JOY_BUTTON_LEFT_SHOULDER: open_inspection()
			JOY_BUTTON_RIGHT_SHOULDER: follow_goal()

func start_encounter(patrol: bool, boss := false) -> void:
	portrait.hide()
	Score.combat(true)
	battle = Battle.new()
	ui_root.add_child(battle)
	battle.position = Vector2.ZERO
	var bonus: int = progress.party_level()-1
	var members := progress.team(not patrol and not boss and not progress.state.rescued)
	var opponents: Array[Dictionary] = [{"name":"Hunter","hp":38,"max_hp":38,"attack":8},{"name":"Scout","hp":26,"max_hp":26,"attack":6}]
	if patrol:
		for enemy in opponents:
			enemy.hp += 4*bonus
			enemy.max_hp = enemy.hp
			enemy.attack += bonus/3
	if progress.temporary:
		battle.encounter = "Practice"
		for enemy in opponents:
			enemy.hp += 56
			enemy.max_hp = enemy.hp
			enemy.attack += 3
	if boss:
		opponents = [{"name":"Relay Guardian","hp":124,"max_hp":124,"attack":9,"guardian":true}]
	battle.finished.connect(encounter_result.bind(patrol,boss))
	battle.combat_event.connect(_on_combat_event)
	battle.action_performed.connect(_on_combat_action)
	portrait.clear_combat_motion()
	battle.begin(members,opponents,progress)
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
	Score.combat(false)
	portrait.hide()
	battle = null
	interaction_held = true
	if progress.temporary: return
	if boss:
		if victory:
			progress.state.recorder = true
			progress.save_game()
		status.text = "Nysera: That’s my brother on the list. Selene’s at Camp. I need a word with the courier." if victory else "Regroup. Guard the red pulse and use Skills between pulses."
		return
	if patrol:
		if victory: progress.patrol_reward()
		status.text = "Patrol won! +25 XP, +5 credits. Party Lv %d" % progress.party_level() if victory else "Patrol lost. Regroup in Emberfall."
		return
	rescued = victory
	if victory: progress.recruit_nysera()
	status.text = "Nysera joins! +25 XP. Next destination: Emberfall." if victory else "The hunters remain. Interact with Nysera to retry."

func _physics_process(delta: float) -> void:
	hud.visible = not blocked()
	shade.visible = not hud.visible and not is_instance_valid(battle)
	if not hud.visible:
		stop_walk()
		hero.velocity = Vector3.ZERO
		visual.animate_motion(Vector3.ZERO,delta)
		interaction_held = true
		return
	var d := hud.stick
	d.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	d.y += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	var pressed := Input.is_physical_key_pressed(KEY_SPACE)
	if Input.get_connected_joypads().size() > 0:
		var pad := Input.get_connected_joypads()[0]
		d += Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y))
		pressed = pressed or Input.is_joy_button_pressed(pad,JOY_BUTTON_A)
	if pressed and not interaction_held: interaction()
	interaction_held = pressed
	if blocked(): return
	var start := hero.position
	var finish_id := ""
	if d.length() > 0.18:
		stop_walk()
		var dir := (Map.RIGHT*d.x+Map.FORWARD*d.y/Map.DEPTH).normalized()
		hero.position = field.limit(start+dir*minf(1.0,d.length())*SPEED*delta)
	elif walking:
		var stop_at := 1.04 if destination_id != "" else 0.0
		var distance := maxf(0.0,start.distance_to(destination)-stop_at)
		hero.position = start.move_toward(destination,minf(distance,SPEED*delta))
		if distance <= SPEED*delta:
			finish_id = destination_id
			stop_walk()
	hero.velocity = (hero.position-start)/maxf(delta,0.00001)
	visual.animate_motion(hero.velocity,delta)
	field.follow(hero.position)
	if portrait.visible and closest() != "stranger": portrait.hide()
	update_portrait_motion(delta)
	if finish_id != "": use_point(finish_id)
	update_objective()

func update_portrait_motion(delta: float) -> void:
	var current_speed := hero.velocity.length()
	var acceleration := (current_speed-previous_motion_speed)/maxf(delta,0.001)
	previous_motion_speed = current_speed
	if is_instance_valid(portrait):
		portrait.set_movement_acceleration(clampf(acceleration/20.0,-1.0,1.0))
		portrait.set_locomotion(current_speed/4.25)
