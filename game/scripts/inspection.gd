extends PanelContainer
const Astral = preload("res://scripts/astral_ui.gd")
const Visual = preload("res://scripts/character_visual.gd")
const Progress = preload("res://scripts/progress.gd")
const Stage = preload("res://scripts/wardrobe_stage.gd")
const NyseraPortrait = preload("res://scripts/nysera_portrait.gd")
const Armed = preload("res://scripts/armed_actor.gd")
const Stance = preload("res://scripts/stance.gd")
const MOTION_CONFIG := "user://nysera_motion.cfg"
const SHADES := ["Midnight","Garnet","Jade","Gold","Pearl"]
var progress: Progress
var avatar: Visual
var live_avatar: Visual
var slot := "torso"
var stage := Stage.new()
var preview := SubViewportContainer.new()
var viewport := SubViewport.new()
var portrait: NyseraPortrait
var pose: Node2D
var tabs: Array[Button] = []
var traveler := VBoxContainer.new()
var nysera := VBoxContainer.new()
var pan: ScrollContainer
var zoom := 1.0
var slots: Dictionary = {}
var palette: Array[Button] = []
var fit_buttons: Array[Button] = []
var swatch := Astral.label("",22,Astral.GOLD)
var run_button: Button
var facing := 0.35
var run := false
var sliders := {}
var views: Array[Button] = []
var motion_config := ConfigFile.new()
var motion_path := MOTION_CONFIG
var motion_dirty := false
var motion_save_delay := 0.0
var notice: Label
var portrait_controls: HBoxContainer
var stance_controls: HBoxContainer

func begin(data: Progress, live: Visual) -> void:
	progress = data
	live_avatar = live
	position = Vector2(76,40)
	custom_minimum_size = Vector2(1128,640)
	var layout := VBoxContainer.new()
	add_child(layout)
	var header := Astral.heading_row(layout,"Wardrobe",queue_free)
	for i in range(2):
		var tab := Astral.action(header,["Traveler","Nysera"][i],show_member.bind(i),173,58)
		header.move_child(tab,-2)
		tabs.append(tab)
	tabs[1].disabled = not progress.state.rescued
	if tabs[1].disabled: tabs[1].tooltip_text = "Rescue Nysera to unlock"
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation",28)
	layout.add_child(columns)
	columns.add_child(stage)
	for page in [traveler,nysera]:
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.alignment = BoxContainer.ALIGNMENT_CENTER
		columns.add_child(page)
	create_traveler()
	if progress.state.rescued: create_companion()
	show_member(0)
	tabs[0].grab_focus()

func show_member(index: int) -> void:
	if index == 1 and not progress.state.rescued: return
	var hero := index == 0
	traveler.visible = hero
	nysera.visible = not hero
	preview.visible = hero
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if hero else SubViewport.UPDATE_DISABLED
	if portrait:
		pan.visible = not hero and portrait_controls.visible
		pose.visible = not hero and stance_controls.visible
		pose.set_process(pose.visible)
	for i in range(tabs.size()):
		Astral.accent(tabs[i],Astral.GOLD if i == index else Astral.MINT)
	Astral.stagger(traveler if hero else nysera)

func create_traveler() -> void:
	stage.add_child(preview)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview.stretch = true
	preview.mouse_filter = MOUSE_FILTER_IGNORE
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	preview.add_child(viewport)
	avatar = Visual.new()
	viewport.add_child(avatar)
	var cam := Camera3D.new()
	viewport.add_child(cam)
	cam.position = Vector3(0,1.55,4)
	cam.look_at(Vector3(0,0.98,0))
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.32
	cam.current = true
	traveler.add_child(Astral.heading("Field equipment"))
	var weapon: Dictionary = progress.primary("traveler")
	traveler.add_child(Astral.label("%s    /    +%d attack    ·    Party Lv %d" % [weapon.name,weapon.attack,progress.party_level()],21,Astral.MINT))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",10)
	traveler.add_child(grid)
	for id in progress.SLOTS:
		var button := Astral.action(grid,id.capitalize(),select_slot.bind(id),191,59)
		slots[id] = button
	var shape := HBoxContainer.new()
	traveler.add_child(shape)
	for i in range(2):
		fit_buttons.append(Astral.action(shape,["Standard fit","Reinforced fit"][i],change_piece.bind(i),295,57))
	traveler.add_child(swatch)
	var colors := HBoxContainer.new()
	traveler.add_child(colors)
	for i in range(progress.DYES.size()):
		var b := Astral.action(colors,"",dye.bind(i),86,56)
		b.tooltip_text = SHADES[i]
		palette.append(b)
	Astral.action(colors,"Original",dye.bind(-1),130,56)
	var turn := HBoxContainer.new()
	traveler.add_child(turn)
	Astral.action(turn,"Turn left",rotate_model.bind(-1),191)
	run_button = Astral.action(turn,"Walk",toggle_run,198)
	run_button.disabled = Astral.reduced_motion
	Astral.action(turn,"Turn right",rotate_model.bind(1),191)
	select_slot("torso")

func rotate_model(side: int) -> void:
	facing += side*PI/4
	if Astral.reduced_motion: avatar.rotation.y = facing

func toggle_run() -> void:
	run = not run
	run_button.text = "Stand" if run else "Walk"

func select_slot(id: String) -> void:
	slot = id
	# Display the drawn blade in its own preview even before upgrading it.
	for key in slots: Astral.accent(slots[key],Astral.GOLD if key == id else Astral.MINT)
	refresh()

func change_piece(index: int) -> void:
	progress.set_cosmetic(slot,index)
	refresh()

func dye(index: int) -> void:
	if index == -1:
		progress.state.dyes.erase(slot)
		progress.save_game()
	else:
		progress.set_dye(slot,index)
	refresh()

func refresh() -> void:
	var variant := int(progress.state.wardrobe.get(slot,0))
	var chosen := int(progress.state.dyes.get(slot,-1))
	for i in range(fit_buttons.size()):
		Astral.accent(fit_buttons[i],Astral.GOLD if i == variant else Astral.MINT)
	var shade: String = SHADES[chosen] if chosen >= 0 and chosen < SHADES.size() else "Original"
	swatch.text = "%s dye    /    %s" % [slot.capitalize(),shade]
	for i in range(palette.size()):
		var color := Color(progress.DYES[i])
		for state in ["normal","hover","focus","pressed"]:
			var bright: bool = i == chosen or state != "normal"
			palette[i].add_theme_stylebox_override(state,Astral.frame(color,Astral.GOLD if bright else Color("#798a98"),4 if bright else 1))
		palette[i].text = "◆" if i == chosen else ""
		palette[i].add_theme_color_override("font_color",Astral.INK if i >= 3 else Color.WHITE)
	for model in [avatar,live_avatar]:
		model.equipment(progress.Armory.loadout(progress.state,"traveler"),progress.state.wardrobe,progress.state.dyes,progress.DYES)
	if slot == "weapon": avatar.weapon.visible = true

func create_companion() -> void:
	pan = ScrollContainer.new()
	notice = Astral.label("",20,Astral.MINT)
	portrait_controls = HBoxContainer.new()
	stance_controls = HBoxContainer.new()
	motion_config.load(motion_path)
	stage.add_child(pan)
	pan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portrait = NyseraPortrait.new()
	pan.add_child(portrait)
	pan.resized.connect(fit_portrait)
	pose = Armed.new() if Armed.Style.cel else Stance.new()
	stage.add_child(pose)
	pose.position = Vector2(218,483)
	if pose is Armed:
		pose.setup(progress.combatant("nysera"))
		pose.scale = Vector2.ONE*1.59
	else: pose.scale = Vector2.ONE*0.477
	nysera.add_child(Astral.heading("Nysera    /    "+progress.relationship_stage()))
	var view := HBoxContainer.new()
	nysera.add_child(view)
	for i in range(3):
		views.append(Astral.action(view,["Portrait","Travel armor","Combat"][i],select_view.bind(i),193))
	nysera.add_child(portrait_controls)
	nysera.add_child(stance_controls)
	Astral.action(portrait_controls,"Zoom out",zoom_by.bind(-0.25),190)
	Astral.action(portrait_controls,"Recenter",zoom_by.bind(0.0),199)
	Astral.action(portrait_controls,"Zoom in",zoom_by.bind(0.25),190)
	for action in ["Attack","Skill","Guard"]:
		var button := Astral.action(stance_controls,action,preview_move.bind(action),193)
		button.disabled = Astral.reduced_motion
	nysera.add_child(notice)
	for setting in [["hair","Hair"],["torso","Torso bounce"],["cloth","Cape"]]:
		motion_slider(setting[0],setting[1])
	var footer := HBoxContainer.new()
	nysera.add_child(footer)
	Astral.action(footer,"Reset motion",reset_motion,204)
	var hint := Astral.label("Changes save automatically",19)
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(hint)
	select_view(0)

func select_view(index: int) -> void:
	portrait_controls.visible = index != 2
	stance_controls.visible = index == 2
	for i in range(views.size()):
		Astral.accent(views[i],Astral.GOLD if i == index else Astral.MINT)
	pan.visible = nysera.visible and index != 2
	pose.visible = nysera.visible and index == 2
	pose.set_process(pose.visible)
	if index != 2:
		portrait.set_outfit(index)
		zoom_by(0.0)
	notice.text = "Try a stance to preview movement." if index == 2 else "Zoom in and drag to inspect the portrait."
	if Astral.reduced_motion: notice.text = "Reduced motion is enabled in the Journal."

func preview_move(action: String) -> void:
	if pose is Armed and action=="Skill": pose.act(action,"cut")
	else: pose.act(action)

func fit_portrait() -> void:
	portrait.custom_minimum_size = pan.size*zoom

func zoom_by(amount: float) -> void:
	zoom = 1.0 if amount == 0.0 else clampf(zoom+amount,1.0,2.0)
	fit_portrait()
	pan.set_deferred("scroll_horizontal",roundi(pan.size.x*(zoom-1.0)*0.5))
	pan.set_deferred("scroll_vertical",0)

func motion_slider(key: String, caption: String) -> void:
	var row := HBoxContainer.new()
	nysera.add_child(row)
	var label := Astral.label(caption,21,Astral.GOLD)
	label.custom_minimum_size.x = 147
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = Stance.intensity(motion_config,key)
	slider.custom_minimum_size = Vector2(350,57)
	slider.editable = not Astral.reduced_motion
	slider.add_theme_stylebox_override("slider",Astral.frame(Color("#182942"),Color("#516781")))
	slider.add_theme_stylebox_override("grabber_area",Astral.frame(Color("#275668"),Color("#92d9cd")))
	row.add_child(slider)
	var amount := Astral.label("",20,Astral.MINT)
	amount.custom_minimum_size.x = 78
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(amount)
	sliders[key] = slider
	update_motion(slider.value,key,amount)
	slider.value_changed.connect(func(value: float):
		update_motion(value,key,amount)
		motion_config.set_value("motion",key,value)
		motion_dirty = true
		motion_save_delay = 0.5)

func update_motion(value: float,key: String,amount: Label) -> void:
	amount.text = "%d%%" % roundi(value*100.0)
	match key:
		"hair":
			if pose is Armed: pose.motion.x = value
			else: pose.hair = value
			portrait.hair_motion = value
		"torso":
			if pose is Armed: pose.motion.y = value
			else: pose.strength = value
			portrait.body_motion = value
		"cloth":
			if pose is Armed: pose.motion.z = value
			else: pose.cloth = value
			portrait.clothing_motion = value

func reset_motion() -> void:
	for slider in sliders.values(): slider.value = 1.0

func _exit_tree() -> void:
	flush_motion()

func flush_motion() -> void:
	if not motion_dirty: return
	if motion_config.save(motion_path) == OK: motion_dirty = false
	else:
		motion_save_delay = 5.0
		push_warning("Unable to save Nysera motion preferences")

func _process(delta: float) -> void:
	if motion_dirty:
		motion_save_delay -= delta
		if motion_save_delay <= 0.0: flush_motion()
	if not traveler.visible or not is_instance_valid(avatar): return
	var yaw := lerp_angle(avatar.rotation.y,facing,1.0-exp(-delta*10.0))
	avatar.animate_motion(Vector3.BACK*1.5 if run else Vector3.ZERO,delta)
	avatar.rotation.y = facing if Astral.reduced_motion else yaw
