extends PanelContainer
const Astral = preload("res://scripts/astral_ui.gd")
const Visual = preload("res://scripts/character_visual.gd")
var progress
var avatar: Node3D
var live_avatar: Node3D
var slot := "torso"
var info: Label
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
	var right := VBoxContainer.new()
	layout.add_child(right)
	right.add_child(Astral.heading("TRAVELER / WARDROBE"))
	info = Label.new()
	right.add_child(info)
	if progress.state["rescued"]:
		var portrait := NyseraPortrait.new()
		portrait.custom_minimum_size = Vector2(180,216)
		right.add_child(portrait)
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
func dye(index: int) -> void:
	progress.set_dye(slot,index)
	refresh()
func refresh() -> void:
	info.text = "Attack bonus: %d\nSlot: %s\nNysera: %s" % [progress.attack_bonus(),slot,progress.relationship_stage()]
	for model in [avatar,live_avatar]:
		model.equip(1 if progress.state["weapon"] == "hunter_blade" else 0)
		model.apply_cosmetics(progress.state["wardrobe"],progress.state["dyes"],progress.DYES)
func _process(delta: float) -> void:
	if is_instance_valid(avatar) and not Astral.reduced_motion:
		avatar.rotation.y += delta*0.35
