extends RefCounted
const Progress = preload("res://scripts/progress.gd")
const Title = preload("res://scripts/title.gd")
const Loadout = preload("res://scripts/loadout.gd")
const Pad = preload("res://scripts/controller.gd")
const Astral = preload("res://scripts/astral_ui.gd")
const Battle = preload("res://scripts/battle.gd")
const Art = preload("res://scripts/relic_art.gd")
var suite: SceneTree

func check(value: bool, caption: String) -> void:
	suite.check(value,caption)

func button(code: JoyButton, device := 3) -> void:
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.device = device
		event.button_index = code
		event.pressed = down
		suite.root.push_input(event,true)

func run(tree: SceneTree) -> void:
	suite = tree
	var old: bool = Astral.reduced_motion
	equipment()
	anchors()
	await controller()
	await autobattle()
	Astral.reduced_motion = old

func equipment() -> void:
	var p := Progress.new()
	p.temporary = true
	p.state.party = Progress.Company.ORDER.duplicate()
	Progress.Armory.practice(p.state)
	p.wear("kaia","main_hand","w43")
	p.wear("kaia","feet","night_feet")
	p.wear("selene","cosmetic","harlequin")
	var other := Progress.Armory.loadout(p.state,"kaia").duplicate()
	check(p.socket("w42",0,"amethyst"),"Auto-equip includes socket stats")
	for id in p.state.party:
		if id=="kaia": continue
		var previous := Progress.Armory.loadout(p.state,id).duplicate()
		var score := Loadout.score(p.state,id,previous)
		check(p.commit_change(Loadout.equip_best,[id]),"Class auto-equip "+id)
		var worn := Progress.Armory.loadout(p.state,id)
		check(Loadout.score(p.state,id,worn)>=score and Loadout.best(p.state,id)==worn,"Optimizer is stable and never downgrades")
		check(Progress.Armory.loadout(p.state,"kaia")==other,"Never borrow gear from other characters")
		check(Progress.Armory.valid(p.state),"Optimized gear remains unique")
	check(p.state.gear.worn.selene.cosmetic=="harlequin","Keep cosmetic on Auto-equip")
	var skins := {}
	for key in Progress.Armory.library():
		var item: Dictionary = Progress.Armory.catalog[key]
		if item.slot not in ["main_hand","off_hand"] or key in Progress.Armory.LEGACY: continue
		var icon := Art.glyph(item.slot,key)
		skins[[icon.atlas.resource_path,icon.region]] = true
		check(Loadout.best_for(item.type).length()>10,"Weapon advises a class")
	check(skins.size()>=48,"Distinct weapon and off-hand art")
	var q := Progress.new()
	q.state.party = Progress.Company.ORDER.duplicate()
	Progress.Armory.practice(q.state)
	var best := Loadout.best(q.state,"nysera")
	check(Progress.Armory.catalog[best.main_hand].type in Loadout.FAVOR.nysera,"Monk favors a suitable weapon")
	check(Progress.Armory.catalog[Loadout.best(q.state,"selene").main_hand].type=="staff","Astromancer values staves and magic")
	q.save_path = "user://no_storage_%d/no_save" % Time.get_ticks_usec()
	var original := q.state.duplicate(true)
	check(not q.commit_change(Loadout.equip_best,["nysera"]) and original==q.state,"Auto-equip is atomic on storage failure")

func anchors() -> void:
	const View = preload("res://scripts/hero_view.gd")
	const Armed = preload("res://scripts/armed_actor.gd")
	for id in Progress.Company.ORDER:
		var view := View.new()
		view.size = Vector2(410,540)
		suite.root.add_child(view)
		for outfit in ["","moon_hare","solar_guard","harlequin"]:
			var gear := {"main_hand":"w73","off_hand":"o03"}
			if outfit!="": gear.cosmetic = outfit
			view.show_hero(id,gear)
			var template := view.figure.region_rect.size if view.figure.region_enabled else view.figure.texture.get_size()
			for main in [true,false]:
				var glove := view.right if main else view.glove
				check(glove.visible and glove.flip_h!=main,"Gloves are worn as a pair")
				check((glove.position+template*Vector2(0.5,1.0)).distance_to(Art.palm(id,view.look,main))<0.01,"Each glove covers its own painted palm")
			check(view.left.show_behind_parent,"Shield stowed while wearing gauntlets")
			var actor := Armed.new()
			suite.root.add_child(actor)
			actor.setup({"id":id,"weapon":"fists","worn":gear})
			for pose in 3:
				actor.set_pose(pose)
				check(actor.glove.visible and actor.grip.visible and actor.grip.position.distance_to(actor.glove.position)>5,"Two combat knuckles have separate anchors")
				check(actor.art.offset.y==-Armed.SOLES[id][(view.look+1)*3+pose],"Combat soles on the baseline")
			actor.free()
		view.free()

func controller() -> void:
	var boot := Title.new()
	var prefix := "user://pad_%d" % Time.get_ticks_usec()
	boot.paths.assign([prefix+"1",prefix+"2",prefix+"3"])
	boot.preferences = prefix+".cfg"
	boot.score.path = prefix+".audio"
	suite.root.add_child(boot)
	Astral.reduced_motion = true
	await suite.process_frame
	boot.show_settings()
	boot.show_pad()
	var panel := boot.pad_options
	panel.rows.accept.pressed.emit()
	button(JOY_BUTTON_B,5)
	check(boot.pad.mapping.accept=="j1" and boot.pad.mapping.back=="j0","Remap and swap occupied action without double activating")
	var saved := ConfigFile.new()
	var copy := Pad.new()
	check(saved.load(boot.preferences)==OK and copy.restore(saved.get_value("controller","mapping")) and copy.mapping==boot.pad.mapping,"Pad bindings persist")
	check(not Pad.new().restore({"accept":"j1"}),"Reject incomplete binding preferences")
	panel.reset()
	button(JOY_BUTTON_B)
	check(not is_instance_valid(boot.pad_options) and boot.panel.visible,"Back closes one modal")
	button(JOY_BUTTON_B)
	await suite.process_frame
	check(boot.play.has_focus(),"Focus restored to title after two backs")
	button(JOY_BUTTON_DPAD_DOWN)
	check(boot.entries.get_child(3).has_focus(),"D-pad reaches Practice")
	button(JOY_BUTTON_A,6)
	await suite.process_frame
	var world := boot.world
	if not world:
		check(false,"A selects Practice")
		boot.queue_free()
		return
	check(world.progress.temporary and world.camp.visible,"One press enters practice using a second controller")
	button(JOY_BUTTON_Y)
	await suite.process_frame
	var pack := world.inventory_panel
	check(is_instance_valid(pack) and not world.camp.visible,"Y opens the selected character’s gear")
	pack.optimize.grab_focus()
	button(JOY_BUTTON_A)
	check(world.progress.state.gear.worn.has("kaia"),"A activates the focused auto-equip action")
	button(JOY_BUTTON_B)
	await suite.process_frame
	check(world.camp.visible and not is_instance_valid(world.inventory_panel),"B restores the roster")
	world.camp.spar.emit()
	await suite.process_frame
	var fight: Battle = world.battle
	button(JOY_BUTTON_Y)
	check(is_instance_valid(fight.book),"Face button opens spell list")
	button(JOY_BUTTON_B)
	check(not is_instance_valid(fight.book) and fight.cursor==0,"Back cancels spell selection")
	button(JOY_BUTTON_START)
	check(fight.auto,"Start enables auto")
	button(JOY_BUTTON_START)
	check(not fight.auto,"Start also interrupts auto")
	button(JOY_BUTTON_X)
	if fight.combo_busy: await suite.create_timer(0.4).timeout
	check(fight.cursor==1 and fight.party[0].guard,"X guards exactly once")
	fight.end_battle(false)
	button(JOY_BUTTON_A)
	await suite.process_frame
	check(is_instance_valid(world.camp),"A closes conclusion")
	button(JOY_BUTTON_B)
	await suite.process_frame
	button(JOY_BUTTON_A)
	await suite.process_frame
	world = boot.world
	check(world!=null and not world.progress.temporary,"A starts a real journey from the title")
	world.hero.position = world.field.point("beacon")
	button(JOY_BUTTON_A)
	check(world.activated,"A interacts in the field without polling a fixed device")
	button(JOY_BUTTON_X)
	check(world.camp.visible,"X opens Camp from the field")
	button(JOY_BUTTON_B)
	button(JOY_BUTTON_START)
	check(is_instance_valid(world.journal),"Start opens the journal")
	for file in boot.paths+[boot.preferences,boot.score.path]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	boot.queue_free()
	await suite.process_frame

func autobattle() -> void:
	Astral.reduced_motion = true
	var p := Progress.new()
	p.temporary = true
	p.state.party = ["traveler","nysera","liora"]
	p.state.inventory.flask = 3
	var fight := Battle.new()
	suite.root.add_child(fight)
	var foes: Array[Dictionary] = [{"name":"Bell Keeper","hp":180,"max_hp":180,"attack":8,"guardian":true,"pulse":24,"choir":true,"bell":true}]
	fight.begin(p.team(),foes,p)
	for member in fight.party+fight.enemies:
		var pos: Vector2 = fight.arena.positions[member.name]
		check(pos.y>=490 and pos.y<=515 and pos.x>=92 and pos.x<=1120,"All feet land inside the floor, clear of braziers")
		check(fight.arena.shadows[member.name].global_position==pos,"Shadow stays under the feet at rest")
	fight.auto_button.pressed.emit()
	var guards := 0
	for step in 60:
		if not fight.active: break
		var index := fight.cursor
		var pulse := fight.pulse_due()
		fight._process(1.0)
		if pulse:
			check(fight.current_action.ends_with("Guard"),"Auto guards every pulse")
			guards += 1
		if step==0:
			fight.toggle_auto()
			fight._process(1.0)
			check(fight.cursor==index+1 and not fight.auto,"Stop auto without losing the next turn")
			fight.toggle_auto()
	check(not fight.active and not fight.auto and fight.enemies[0].hp==0 and guards>=3,"Auto resolves the boss and stops before rewards")
	check(p.state.inventory.flask==3,"No supplies spent by auto")
	fight.queue_free()
	await suite.process_frame
