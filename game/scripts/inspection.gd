extends PanelContainer
const Astral = preload("res://scripts/astral_ui.gd")
const Visual = preload("res://scripts/character_visual.gd")
var progress
var avatar: Node3D
var live_avatar: Node3D
var slot := "torso"
var info: Label
const MOTION_CONFIG := "user://nysera_motion.cfg"
var motion_config := ConfigFile.new()
var motion_dirty := false
var motion_save_delay := 0.0
const NyseraPortrait = preload("res://scripts/nysera_portrait.gd")
func begin(data, live: Node3D) -> void:
	progress = data
	live_avatar = live
	var layout := HBoxContainer.new()
	add_child(layout)
	var preview := SubViewportContainer.new()
	preview.custom_minimum_size = Vector2(300,400)
	layout.add_child(preview)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(300,400)
	viewport.own_world_3d = true
	preview.add_child(viewport)
	avatar = Visual.new()
	viewport.add_child(avatar)
	var light := DirectionalLight3D.new()
	viewport.add_child(light)
	light.rotation_degrees = Vector3(-45,-30,0)
	var cam := Camera3D.new()
	viewport.add_child(cam)
	cam.position = Vector3(2,1.7,3)
	cam.look_at(Vector3(0,0.9,0))
	cam.current = true
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(320,400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(right)
	right.add_child(Astral.heading("TRAVELER / WARDROBE"))
	info = Label.new()
	right.add_child(info)
	if progress.state["rescued"]:
		motion_config.load(MOTION_CONFIG)
		var portrait := NyseraPortrait.new()
		portrait.hair_motion = read_motion("hair",1.0)
		portrait.body_motion = read_motion("torso",1.0)
		portrait.clothing_motion = read_motion("cloth",1.0)
		portrait.custom_minimum_size = Vector2(180,216)
		var portrait_view := ScrollContainer.new()
		portrait_view.custom_minimum_size = Vector2(0,360)
		portrait_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		portrait_view.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		portrait_view.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		right.add_child(portrait_view)
		portrait_view.add_child(portrait)
		var framing := CheckButton.new()
		framing.text = "Close-up framing"
		right.add_child(framing)
		framing.toggled.connect(portrait.set_dialogue_crop)
		var zoom := HSlider.new()
		zoom.min_value = 1.0
		zoom.max_value = 2.0
		zoom.step = 0.1
		zoom.value = 1.0
		zoom.custom_minimum_size = Vector2(0,36)
		var zoom_label := Label.new()
		zoom_label.text = "Preview size: 100%"
		right.add_child(zoom_label)
		right.add_child(zoom)
		zoom.value_changed.connect(func(value: float):
			portrait.custom_minimum_size = Vector2(300,360)*value
			zoom_label.text = "Preview size: %d%%" % roundi(value*100.0))
		var center_preview := Button.new()
		center_preview.text = "Reset zoom and pan"
		right.add_child(center_preview)
		center_preview.pressed.connect(func():
			zoom.value = 1.0
			portrait_view.scroll_horizontal = 0
			portrait_view.scroll_vertical = 0)
		var outfit := Button.new()
		outfit.text = "Nysera / travel outfit"
		right.add_child(outfit)
		outfit.toggle_mode = true
		outfit.toggled.connect(func(on): portrait.set_outfit(1 if on else 0))
		var expression := Button.new()
		expression.text = "Nysera / smile"
		expression.toggle_mode = true
		right.add_child(expression)
		expression.toggled.connect(func(on): portrait.set_expression("smile" if on else "neutral"))
		right.add_child(Astral.heading("NYSERA / MOTION"))
		var hair := motion_slider(right, "Hair", portrait.hair_motion)
		hair.value_changed.connect(func(value: float): portrait.hair_motion = value; store_motion("hair",value))
		var torso := motion_slider(right, "Torso / battle bounce", portrait.body_motion)
		torso.value_changed.connect(func(value: float): portrait.body_motion = value; store_motion("torso",value))
		var cloth := motion_slider(right, "Clothing", portrait.clothing_motion)
		cloth.value_changed.connect(func(value: float): portrait.clothing_motion = value; store_motion("cloth",value))
		var reset := Button.new()
		reset.text = "Reset motion"
		right.add_child(reset)
		reset.pressed.connect(func(): hair.value = 1.0; torso.value = 1.0; cloth.value = 1.0)
	var options := OptionButton.new()
	right.add_child(options)
	for s in progress.SLOTS: options.add_item(s.capitalize())
	options.item_selected.connect(func(i): slot = progress.SLOTS[i]; refresh())
	var variant := Button.new()
	variant.text = "Change piece"
	right.add_child(variant)
	variant.pressed.connect(func(): progress.set_cosmetic(slot,1-int(progress.state["wardrobe"].get(slot,0))); refresh())
	var colors := HBoxContainer.new()
	right.add_child(colors)
	for i in range(progress.DYES.size()):
		var b := Button.new()
		b.text = str(i+1)
		b.add_theme_stylebox_override("normal",Astral.frame(Color(progress.DYES[i]),Color("#d7bb85")))
		colors.add_child(b)
		b.pressed.connect(dye.bind(i))
	var close := Button.new()
	close.text = "Return"
	right.add_child(close)
	close.pressed.connect(queue_free)
	close.grab_focus()
	refresh()
func read_motion(key: String, fallback: float) -> float:
	var value: Variant = motion_config.get_value("motion",key,fallback)
	if not (value is float or value is int): return fallback
	return clampf(float(value),0.0,1.0) if is_finite(float(value)) else fallback

func store_motion(key: String, value: float) -> void:
	motion_config.set_value("motion",key,value)
	motion_dirty = true
	motion_save_delay = 0.5

func _exit_tree() -> void:
	flush_motion()

func flush_motion() -> void:
	if not motion_dirty: return
	var error := motion_config.save(MOTION_CONFIG)
	if error == OK:
		motion_dirty = false
	else:
		motion_save_delay = 5.0
		push_warning("Unable to save Nysera motion preferences")

func motion_slider(parent: VBoxContainer, caption: String, initial: float) -> HSlider:
	var label := Label.new()
	parent.add_child(label)
	label.text = "%s: %d%%" % [caption, roundi(initial*100.0)]
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = initial
	slider.custom_minimum_size = Vector2(0,36)
	parent.add_child(slider)
	slider.value_changed.connect(func(value: float): label.text = "%s: %d%%" % [caption, roundi(value*100.0)])
	return slider

func dye(index: int) -> void:
	progress.set_dye(slot,index)
	refresh()
func refresh() -> void:
	info.text = "Attack bonus: %d\nSlot: %s\nNysera: %s" % [progress.attack_bonus(),slot,progress.relationship_stage()]
	for model in [avatar,live_avatar]:
		model.equip(1 if progress.state["weapon"] == "hunter_blade" else 0)
		model.apply_cosmetics(progress.state["wardrobe"],progress.state["dyes"],progress.DYES)
func _process(delta: float) -> void:
	if motion_dirty:
		motion_save_delay -= delta
		if motion_save_delay <= 0.0: flush_motion()
	if is_instance_valid(avatar) and not Astral.reduced_motion:
		avatar.rotation.y += delta*0.35
