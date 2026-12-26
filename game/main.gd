extends Node3D
signal title_requested
signal art_changed
const Pad = preload("res://scripts/controller.gd")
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
const Ferry = preload("res://scripts/ferry.gd")
const Wake = Progress.Wake
var ferry: Ferry
const Camp = preload("res://scripts/camp.gd")
var camp: Camp
const Story = preload("res://scripts/camp_story.gd")
var story: Story
const ChoirMap = preload("res://scripts/choir_map.gd")
const Depths = preload("res://scripts/depths.gd")
var dungeon: ChoirMap
var in_camp := false
const Inspection = preload("res://scripts/inspection.gd")

const SPEED := 4.25
const REACH := 1.65
var field := Map.new()
var hud := Hud.new()
var hero := CharacterBody3D.new()
var visual := Visual.new()
var progress := Progress.new()
var portrait := NyseraPortrait.new()
var courier := preload("res://scripts/hero_view.gd").new()
var status: Label
var ui_root := Control.new()
const Pack = preload("res://scripts/pack.gd")
var inventory_panel: Pack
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
	hud.descent.connect(open_dungeon)
	hud.dress.connect(open_inspection)
	hud.options.connect(open_journal)
	status = hud.status
	portrait.position = Vector2(960,137)
	portrait.size = Vector2(300,400)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(portrait)
	portrait.hide()
	ui_root.add_child(courier)
	courier.position = Vector2(903,101)
	courier.size = Vector2(365,467)
	courier.hide()
	apply_motion_settings()
	shade.color = Color("#040b1aab")
	ui_root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.hide()
	progress.load_game()
	activated = progress.state.beacon
	rescued = progress.state.rescued
	Astral.reduced_motion = progress.state.reduced_motion
	apply_loadout()
	if progress.state.village:
		enter_village()
	else:
		place(Map.SPAWN[Map.Zone.IMPACT])
		status.text = "Your ship fell out of orbit. Tap the beacon to follow the signal, or drag the compass to walk."
		if rescued: status.text = "Nysera is ready to guide you to Emberfall."
		elif activated: status.text = "The beacon picked up a voice beyond the wreck."
	update_objective()

func blocked() -> bool:
	return is_instance_valid(ferry) or is_instance_valid(dungeon) or is_instance_valid(battle) or is_instance_valid(camp) or is_instance_valid(inventory_panel) or is_instance_valid(village_panel) or is_instance_valid(inspection) or is_instance_valid(journal)

func place(at: Vector2) -> void:
	stop_walk()
	hero.position = field.limit(field.ground(at))
	hero.velocity = Vector3.ZERO
	visual.animate_motion(Vector3.ZERO,0.0)
	field.follow(hero.position)
	previous_motion_speed = 0.0
	portrait.hide()
	courier.hide()
	update_objective()

func update_objective() -> void:
	var stage := Chapter.stage(progress.state)
	var step: Array = Chapter.STEPS[stage]
	hud.active_points.clear()
	hud.dungeon.visible = field.zone==Map.Zone.VILLAGE and progress.state.commission
	hud.dungeon.text = "Hollow Choir" if progress.state.depths.run.is_empty() else "Resume dungeon"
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
	if stage==6 and field.zone==Map.Zone.VILLAGE:
		label = "Night Ferry at Camp   ·   %d / 13 rescued" % progress.state.wake.passengers.size()
		if progress.state.wake.vow>=0: label = "Night Ferry   ·   Best rank %d" % progress.state.wake.best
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
			courier.show()
			if courier.id=="": courier.show_hero("courier")
			if Chapter.report(progress):
				Score.fx("award")
				status.text = "Chapter I complete. Find the missing villagers aboard the Night Ferry at Camp. +50 XP, +30 credits, Royal Starblade."
			elif progress.state.case_closed:
				match Progress.Tales.verdict(progress.state):
					0: status.text = "Courier   “Every bell in the capital just shouted the Queen’s business. I’m going to need a new job.”"
					1: status.text = "Courier   “Thirteen families paid my fare out of town. I won’t ask where you got that key.”"
					_: status.text = "Courier   “The Queen has the recorder. What you do with your copy is your own damn business.”"
			else:
				progress.state.commission = true
				progress.save_game()
				status.text = "Courier: Someone cut your engines. Liora’s at Camp. The Hollow Choir is open. Guard when the relay goes red."
			courier.speak(status.text)
			field.speak("courier",status.text)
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
				portrait.performance.speak(status.text)
				field.speak("nysera",status.text)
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

func update_art() -> void:
	art_changed.emit()
	portrait.refresh_mode()
	if courier.id!="": courier.show_hero("courier")
	field.refresh_art()
	visual.refresh_art()

func open_camp(first := "", from_map := false) -> void:
	if blocked() and not from_map: return
	if from_map: dungeon.hide()
	camp = Camp.new()
	ui_root.add_child(camp)
	camp.closed.connect(close_camp)
	camp.art_changed.connect(update_art)
	camp.gear_requested.connect(open_pack)
	camp.spar.connect(spar)
	camp.talk_requested.connect(open_story)
	camp.descent.connect(open_dungeon)
	camp.passage.connect(open_ferry)
	camp.begin(progress,first,from_map)
	Astral.reveal(camp)

func open_ferry() -> void:
	if is_instance_valid(ferry) or not is_instance_valid(camp) or not camp.visible or is_instance_valid(dungeon): return
	camp.hide()
	ferry = Ferry.new()
	ui_root.add_child(ferry)
	ferry.closed.connect(close_ferry)
	ferry.encounter.connect(ferry_battle)
	ferry.begin(progress,camp.selected)
	Astral.reveal(ferry)

func close_ferry() -> void:
	if is_instance_valid(battle) or not is_instance_valid(ferry): return
	ferry.queue_free()
	ferry = null
	camp.show()
	camp.update_team()
	camp.ferry_button.grab_focus()

func ferry_battle(port: String) -> void:
	if is_instance_valid(battle) or not is_instance_valid(ferry): return
	var opponent := Wake.enemy(progress.state,port)
	var team := Wake.team(progress)
	if opponent.is_empty() or not team.any(func(unit): return unit.hp>0): return
	ferry.hide()
	Score.combat(true)
	battle = Battle.new()
	ui_root.add_child(battle)
	battle.encounter = "Night Ferry   ·   R%d" % progress.state.wake.voyage.rank
	battle.finished.connect(ferry_result.bind(port),CONNECT_ONE_SHOT)
	var opponents: Array[Dictionary] = [opponent]
	battle.begin(team,opponents,progress)
	Astral.reveal(battle)

func ferry_result(won: bool, port: String) -> void:
	Score.combat(false)
	var report := {}
	if not progress.commit_change(Wake.resolve,[port,won,battle.party,report]): report.clear()
	battle = null
	ferry.show()
	ferry.landed(report,won and port=="throne")

func open_story(id: String) -> void:
	if is_instance_valid(story) or not is_instance_valid(camp) or id not in progress.state.party: return
	camp.hide()
	story = Story.new()
	ui_root.add_child(story)
	story.closed.connect(close_story)
	story.begin(progress,id)
	Astral.reveal(story)

func close_story() -> void:
	story.queue_free()
	story = null
	camp.show()
	camp.update_team()
	camp.talk.grab_focus()

func close_camp() -> void:
	if is_instance_valid(dungeon):
		camp.queue_free()
		camp = null
		dungeon.returned()
	elif progress.temporary:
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

func open_dungeon() -> void:
	if is_instance_valid(dungeon) or not progress.state.commission: return
	if is_instance_valid(battle) or is_instance_valid(inventory_panel) or is_instance_valid(journal): return
	in_camp = is_instance_valid(camp)
	if in_camp:
		camp.queue_free()
		camp = null
	dungeon = ChoirMap.new()
	ui_root.add_child(dungeon)
	dungeon.closed.connect(close_dungeon)
	dungeon.arrange.connect(open_camp.bind("",true))
	dungeon.pack_requested.connect(open_pack)
	dungeon.encounter.connect(dungeon_battle)
	dungeon.begin(progress)
	Astral.reveal(dungeon)
	Score.dungeon(true)

func close_dungeon() -> void:
	if not is_instance_valid(dungeon) or is_instance_valid(battle): return
	dungeon.queue_free()
	dungeon = null
	Score.dungeon(false)
	update_objective()
	if in_camp or progress.temporary: open_camp()
	else:
		status.text = "Your route is saved. Tap Resume dungeon to go back." if not progress.state.depths.run.is_empty() else "The bell has gone quiet. The passage is still open."

func dungeon_battle(cell: int) -> void:
	if is_instance_valid(battle) or not is_instance_valid(dungeon): return
	var run: Dictionary = progress.state.depths.run
	if not Depths.valid_destination(run,cell) or cell in run.cleared: return
	var opponents := Depths.enemies(progress,cell)
	if opponents.is_empty(): return
	var team := Depths.team(progress)
	if not team.any(func(unit): return unit.hp>0): return
	dungeon.hide()
	Score.combat(true)
	battle = Battle.new()
	ui_root.add_child(battle)
	battle.encounter = Depths.FLOOR_NAMES[run.floor]
	battle.finished.connect(dungeon_result.bind(cell),CONNECT_ONE_SHOT)
	battle.begin(team,opponents,progress)
	Astral.reveal(battle)

func dungeon_result(victory: bool, cell: int) -> void:
	Score.combat(false)
	var result := Depths.finish(progress,cell,victory,battle.party)
	battle = null
	dungeon.show()
	dungeon.resolve(result)

func open_journal() -> void:
	if blocked(): return
	journal = PanelContainer.new()
	ui_root.add_child(journal)
	journal.position = Vector2(119,79)
	journal.custom_minimum_size.x = 1042
	var body := VBoxContainer.new()
	journal.add_child(body)
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation",32)
	body.add_child(spread)
	var route := VBoxContainer.new()
	route.custom_minimum_size.x = 455
	route.add_theme_constant_override("separation",9)
	spread.add_child(route)
	route.add_child(Astral.heading("I   /   Broken Horizon"))
	var chapter := Chapter.stage(progress.state)
	for i in range(6):
		var line := Astral.label("%02d     %s" % [i+1,Chapter.STEPS[i][0] if i<=chapter else "—"],21)
		line.modulate = Astral.GOLD if i==chapter else (Astral.MINT if i<chapter else Color("#8d97a8"))
		route.add_child(line)
	var company := VBoxContainer.new()
	company.custom_minimum_size.x = 493
	spread.add_child(company)
	company.add_child(Astral.heading("Camp    /    Field notes"))
	var s := progress.state
	var names := PackedStringArray()
	for id in s.party:
		if Progress.Tales.gate(s,id,Progress.Tales.count(s,id))=="":
			names.append(Progress.Company.HEROES[id].name if id!="traveler" else "Council")
	var hints := ["New scenes    /    "+", ".join(names) if not names.is_empty() else ("Visit Camp to replay past conversations." if rescued else "Follow the signal to meet your first ally.")]
	if s.commission:
		hints.append("Hollow Choir    /    Floor record %d    ·    %d clear%s" % [s.depths.best,s.depths.clears,"" if s.depths.clears==1 else "s"])
		if not s.depths.run.is_empty(): hints.append("Saved route    /    "+str(Depths.FLOOR_NAMES[s.depths.run.floor]))
		if Progress.Tales.verdict(s)>=0:
			hints.append("Council    /    "+("Broadcast to the village" if Progress.Tales.verdict(s)==0 else "Told the families in secret"))
		elif not names.has("Council"): hints.append("Council    /    "+Progress.Tales.gate(s,"traveler",0))
	else:
		hints.append("The courier in Emberfall can open the ruins.")
	if s.case_closed:
		hints.append("Ferry    /    Rank %d    ·    %d rescued    ·    %d shards" % [s.wake.best,s.wake.passengers.size(),s.wake.shards])
	if s.village: hints.append("Day %d    /    %d credits     ·     Party Lv %d" % [s.day,s.credits,progress.party_level()])
	for hint in hints:
		var line := Astral.label(hint,20,Astral.MINT)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = 489
		company.add_child(line)
	body.add_child(Astral.label("Walk to a location",19,Astral.GOLD))
	var row := HBoxContainer.new()
	body.add_child(row)
	for id in hud.active_points:
		var b := Button.new()
		b.text = Hud.TAGS[id]
		b.custom_minimum_size = Vector2(134,62)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Astral.accent(b,Astral.GOLD if id==hud.goal else Astral.MINT)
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
	Astral.wire_button(close)
	Astral.accent(close,Astral.GOLD)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(journal.queue_free)
	footer.add_child(close)
	close.grab_focus()
	journal.position.y = maxf(24,(720-journal.get_combined_minimum_size().y)*0.5)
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
	if is_instance_valid(inventory_panel):
		close_pack()
	elif not blocked(): open_pack()

func open_pack(first := "") -> void:
	if is_instance_valid(inventory_panel): return
	if is_instance_valid(camp): camp.hide()
	if is_instance_valid(dungeon): dungeon.hide()
	inventory_panel = Pack.new()
	ui_root.add_child(inventory_panel)
	inventory_panel.closed.connect(close_pack)
	inventory_panel.changed.connect(apply_loadout)
	inventory_panel.begin(progress,first)
	Astral.reveal(inventory_panel)

func apply_loadout() -> void:
	var equipped := Progress.Armory.loadout(progress.state,"traveler")
	outfit = 1 if equipped.get("main_hand","") not in ["","survival_blade"] else 0
	visual.equipment(equipped,progress.state.wardrobe,progress.state.dyes,progress.DYES)

func close_pack() -> void:
	var selected := inventory_panel.hero
	inventory_panel.queue_free()
	inventory_panel = null
	if is_instance_valid(camp):
		camp.show()
		camp.selected = ""
		camp.select(selected)
		camp.faces[selected].grab_focus()
	elif is_instance_valid(dungeon): dungeon.returned()

func change_outfit():
	outfit = (outfit + 1) % 2
	visual.equip(outfit)
	visual.apply_cosmetics(progress.state.wardrobe,progress.state.dyes,progress.DYES)

func dismiss() -> bool:
	if is_instance_valid(story):
		story.back()
		return true
	if is_instance_valid(inventory_panel):
		if is_instance_valid(inventory_panel.modal): inventory_panel.close_overlay()
		else: close_pack()
		return true
	if is_instance_valid(ferry) and ferry.visible:
		close_ferry()
		return true
	if is_instance_valid(camp) and camp.visible:
		if is_instance_valid(camp.lineup): camp.close_review()
		elif camp.rehearsal.visible: camp.close_moves()
		else: close_camp()
		return true
	for panel in [journal,inspection,village_panel]:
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
	if is_instance_valid(dungeon):
		dungeon.leave()
		return true
	return false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		if not dismiss(): get_tree().quit()

func controller_scope() -> Control:
	if is_instance_valid(story): return story
	if is_instance_valid(inventory_panel):
		return inventory_panel.modal if is_instance_valid(inventory_panel.modal) else inventory_panel
	if is_instance_valid(battle): return battle.book if is_instance_valid(battle.book) else battle
	if is_instance_valid(camp) and is_instance_valid(camp.lineup): return camp.lineup
	for node in [ferry,camp,village_panel,inspection,journal,dungeon]:
		if is_instance_valid(node) and node.visible: return node
	return null

func controller_action(key: String) -> bool:
	if not blocked():
		match key:
			"accept": interaction()
			"camp": open_camp()
			"pack": open_pack()
			"wardrobe": open_inspection()
			"journal": open_journal()
			"guide": follow_goal()
			"dungeon": open_dungeon()
		return true
	if key=="accept": return false
	if is_instance_valid(battle) and key=="journal" and not is_instance_valid(battle.book):
		battle.toggle_auto()
	elif is_instance_valid(battle) and battle.active and not battle.combo_busy and not is_instance_valid(battle.book):
		match key:
			"guide","wardrobe":
				var step := 1 if key=="guide" else -1
				battle.choose_target(posmod(battle.selected+step,battle.enemies.size()))
			"camp": battle.take_turn("Guard")
			"pack": battle.open_book()
	elif is_instance_valid(inventory_panel) and not is_instance_valid(inventory_panel.modal):
		var i: int = progress.state.party.find(inventory_panel.hero)
		if key in ["guide","wardrobe"]: inventory_panel.select_hero(progress.state.party[posmod(i+(1 if key=="guide" else -1),progress.state.party.size())])
	elif is_instance_valid(ferry) and ferry.visible:
		if key in ["guide","wardrobe"]:
			ferry.show_tab(posmod(ferry.tab+(1 if key=="guide" else -1),Ferry.TABS.size()))
	elif is_instance_valid(camp) and camp.visible and not is_instance_valid(story):
		if is_instance_valid(camp.lineup): return true
		if key=="journal": camp.review()
		if key=="pack" and camp.selected in progress.state.party: open_pack(camp.selected)
		if key=="dungeon" and not is_instance_valid(dungeon): open_dungeon()
	elif is_instance_valid(dungeon) and dungeon.visible and not dungeon.walking:
		if key=="pack": dungeon.ask_pack()
		elif key=="camp": dungeon.ask_party()
	return true

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		if not dismiss(): open_journal()
		get_viewport().set_input_as_handled()
		return
	if blocked(): return
	if event.is_action_pressed("ui_accept") and event is InputEventKey and event.keycode in [KEY_ENTER,KEY_SPACE] and not event.echo:
		interaction()
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_J: open_journal()
			KEY_P: open_camp()
			KEY_H: open_dungeon()
			KEY_I: toggle_inventory()
			KEY_C: open_inspection()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		change_outfit()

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
		var health := 124
		# An additional combatant adds one more spell per round.
		health += maxi(0,members.size()-2)*76
		opponents = [{"name":"Relay Guardian","hp":health,"max_hp":health,"attack":9,"guardian":true}]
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
	if progress.temporary: return
	if boss:
		if victory:
			progress.state.recorder = true
			progress.save_game()
		status.text = "Nysera: That’s my brother on the list. Selene’s at Camp. I need a word with the courier." if victory else "Regroup. Guard the red pulse and use Skills between pulses."
		return
	if patrol:
		if victory: progress.patrol_reward()
		status.text = "Patrol won! +25 XP, +5 credits.  %s." % progress.last_loot if victory else "Patrol lost. Regroup in Emberfall."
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
		return
	var d := hud.stick
	d.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	d.y += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	d += Pad.movement()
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
	if courier.visible and closest() != "courier": courier.hide()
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
