extends Node
const Astral = preload("res://scripts/astral_ui.gd")
const Pad = preload("res://scripts/controller.gd")
const PadSettings = preload("res://scripts/pad_settings.gd")
var pad := Pad.new()
var pad_options: PadSettings
const Art = preload("res://scripts/illustration.gd")
const World = preload("res://main.gd")
const Progress = preload("res://scripts/progress.gd")
const Records = preload("res://scripts/records.gd")
const Score = preload("res://scripts/score.gd")
var paths: Array[String] = [Progress.PATH,"user://journey_2.json","user://journey_3.json"]
var preferences := "user://title.cfg"
var score := Score.new()
var world: World
var slot := 0
var selected: Progress
var menu := Control.new()
var mark := Control.new()
var stars := Control.new()
var entries := VBoxContainer.new()
var play: Button
var chapter := Astral.label("",21,Astral.MINT)
var slot_label := Astral.label("",20)
var shade := ColorRect.new()
var panel: PanelContainer
var points: Array[Vector3] = []
var age := 0.0
var new_motion := false

func _ready() -> void:
	add_child(score)
	var settings := ConfigFile.new()
	Art.cel = false
	if settings.load(preferences) == OK:
		Art.cel = settings.get_value("title","cel",false)==true
		pad.restore(settings.get_value("controller","mapping",{}))
		var index: Variant = settings.get_value("title","slot",0)
		if index is int: slot = clampi(index,0,paths.size()-1)
		new_motion = settings.get_value("title","reduced",false) == true
	add_child(menu)
	menu.theme = Astral.make_theme()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := TextureRect.new()
	background.texture = preload("res://art/ignite_cover.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	menu.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var veil := GradientTexture2D.new()
	veil.gradient = Gradient.new()
	veil.gradient.colors = PackedColorArray([Color("#020818a8"),Color("#030d2200")])
	veil.fill_to = Vector2(0.52,0)
	var vignette := TextureRect.new()
	vignette.texture = veil
	menu.add_child(vignette)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var random := RandomNumberGenerator.new()
	random.seed = 126
	for i in range(97):
		points.append(Vector3(random.randf_range(0,1280),random.randf_range(0,720),random.randf_range(0,TAU)))
	menu.add_child(stars)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars.draw.connect(draw_sparks)
	menu.add_child(mark)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.draw.connect(draw_logo)
	lettering("STAR FALL",81,126,Color("#fff2d8"))
	lettering("I G N I T E",46,235,Astral.GOLD)
	menu.add_child(entries)
	entries.position = Vector2(89,337)
	entries.size.x = 404
	entries.add_theme_constant_override("separation",13)
	for label in [chapter,slot_label]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_constant_override("outline_size",6)
		label.add_theme_color_override("font_outline_color",Color("#071121bc"))
		entries.add_child(label)
	play = Astral.action(entries,"Begin Chapter I",play_current,404,73)
	play.add_theme_font_size_override("font_size",26)
	Astral.accent(play,Astral.GOLD)
	var hall := Astral.action(entries,"Practice    /    All characters",practice,404,66)
	Astral.accent(hall,Astral.MINT)
	var row := HBoxContainer.new()
	entries.add_child(row)
	Astral.action(row,"Save slots",show_records,198,63)
	Astral.action(row,"Settings",show_settings,198,63)
	var build := Astral.label("Development build    /    "+str(ProjectSettings.get_setting("application/config/version")),18,Color("#d6d9d9"))
	build.position = Vector2(38,661)
	build.add_theme_constant_override("outline_size",6)
	build.add_theme_color_override("font_outline_color",Color("#071121bc"))
	menu.add_child(build)
	shade.color = Color("#010819a9")
	menu.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.hide()
	refresh()
	if not Astral.reduced_motion:
		mark.modulate.a = 0.0
		mark.create_tween().tween_property(mark,"modulate:a",1.0,0.58)

func lettering(caption: String, font_size: int, y: float, color: Color) -> void:
	var label := Astral.heading(caption)
	label.position = Vector2(0,y)
	label.size.x = 584
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color",color)
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_shadow_color",Color("#010820e5"))
	label.add_theme_constant_override("shadow_offset_y",4)
	label.add_theme_constant_override("shadow_outline_size",6)
	mark.add_child(label)

func draw_logo() -> void:
	var center := Vector2(292,105)
	var gold := Color("#ffdc93")
	mark.draw_arc(center,21,0,TAU,48,Astral.LINE,1.0,true)
	mark.draw_arc(center,26,0,TAU,48,Color(Astral.LINE,0.4),1.0,true)
	for side in [-1,1]:
		for y in [105,267]:
			var gap := 42 if y == 105 else 167
			var start := Vector2(292+gap*side,y)
			mark.draw_line(start,Vector2(292+215*side,y),Astral.LINE,1.0,true)
			mark.draw_circle(start,2,gold)
	var star := PackedVector2Array()
	for i in range(16):
		var r := 35 if i%4 == 0 else (16 if i%2 == 0 else 6)
		star.append(center+Vector2.from_angle(i*PI/8)*r)
	mark.draw_colored_polygon(star,gold)
	mark.draw_circle(center,5.5,Astral.INK)
	mark.draw_circle(center,3,Color.WHITE)

func draw_sparks() -> void:
	for pt in points:
		var p := Vector2(pt.x+14*sin(age*0.42+pt.z),fposmod(pt.y-age*(6+pt.z*1.5),720))
		var alpha := 0.48+0.35*sin(age*1.8+pt.z)
		stars.draw_circle(p,3.5,Color(Astral.GOLD,alpha*0.19))
		stars.draw_circle(p,1.5,Color(Astral.GOLD,alpha))
	if Astral.reduced_motion: return
	var phase := fmod(age+0.2,6.2)
	if phase < 1.25:
		var p := Vector2(790,60)+Vector2(-248,182)*phase
		var alpha := maxf(0,sin(phase/1.25*PI))
		stars.draw_line(p,p+Vector2(56,-41),Color(Astral.GOLD,alpha*0.67),1.4,true)
		stars.draw_circle(p,3,Color(Color.WHITE,alpha))

func _process(delta: float) -> void:
	if not menu.visible or Astral.reduced_motion: return
	age += delta
	stars.queue_redraw()

func refresh() -> void:
	selected = Progress.new()
	selected.save_path = paths[slot]
	var ok := selected.load_game()
	Astral.reduced_motion = selected.state.reduced_motion if ok else new_motion
	play.text = "Continue" if ok else "Begin Chapter I"
	play.disabled = false
	chapter.text = "CHAPTER  I      /      BROKEN HORIZON"
	if ok:
		slot_label.text = "Slot %02d    ·    Lv %d    ·    Day %d" % [slot+1,selected.party_level(),selected.state.day]
	elif FileAccess.file_exists(paths[slot]):
		play.text = "Choose another slot"
		slot_label.text = "Unreadable save    ·    Slot %02d" % (slot+1)
	else:
		slot_label.text = "Slot %02d    ·    Starfall Pass" % (slot+1)
	play.grab_focus()
	Astral.stagger(entries)

func save_preferences() -> void:
	var config := ConfigFile.new()
	config.set_value("controller","mapping",pad.mapping)
	config.set_value("title","slot",slot)
	config.set_value("title","reduced",new_motion)
	config.set_value("title","cel",Art.cel)
	if config.save(preferences) != OK: push_warning("Could not save title preferences")

func practice() -> void:
	if is_instance_valid(world) or is_instance_valid(panel): return
	var progress := Progress.new()
	progress.temporary = true
	progress.state.reduced_motion = Astral.reduced_motion
	progress.state.party = Progress.Company.ORDER.duplicate()
	progress.state.lineup = ["kaia","selene","liora"]
	progress.state.xp = 100
	progress.state.inventory.sungrain = 4
	progress.state.inventory.moonroot = 4
	progress.state.inventory.flask = 3
	Progress.Armory.practice(progress.state)
	progress.state.wake.shards = 60
	progress.state.beacon = true
	progress.state.rescued = true
	progress.state.village = true
	progress.state.commission = true
	progress.state.recorder = true
	world = World.new()
	world.progress = progress
	world.art_changed.connect(save_preferences)
	world.title_requested.connect(return_to_title,CONNECT_ONE_SHOT)
	menu.hide()
	add_child(world)
	world.open_camp()

func play_current() -> void:
	begin(slot)

func begin(index: int) -> void:
	if is_instance_valid(world) or index < 0 or index >= paths.size(): return
	var progress := Progress.new()
	progress.save_path = paths[index]
	if FileAccess.file_exists(progress.save_path):
		if not progress.load_game():
			show_records()
			return
	else:
		progress.state.reduced_motion = new_motion
		if not progress.save_game():
			slot_label.text = "Unable to save. Check available storage."
			return
	slot = index
	save_preferences()
	if is_instance_valid(panel): panel.queue_free()
	shade.hide()
	menu.hide()
	world = World.new()
	world.progress = progress
	world.art_changed.connect(save_preferences)
	world.title_requested.connect(return_to_title,CONNECT_ONE_SHOT)
	add_child(world)

func return_to_title() -> void:
	if is_instance_valid(world): world.queue_free()
	world = null
	Score.combat(false)
	Score.dungeon(false)
	menu.show()
	refresh()

func close_panel() -> void:
	if is_instance_valid(panel): panel.queue_free()
	panel = null
	shade.hide()
	score.save()
	save_preferences()
	refresh()

func show_records() -> void:
	if is_instance_valid(panel): return
	shade.show()
	var book := Records.new()
	panel = book
	menu.add_child(book)
	book.closed.connect(close_panel)
	book.chosen.connect(begin)
	book.begin(paths,slot)
	Astral.reveal(book)

func show_settings() -> void:
	if is_instance_valid(panel): return
	shade.show()
	panel = PanelContainer.new()
	menu.add_child(panel)
	panel.position = Vector2(282,54)
	panel.custom_minimum_size = Vector2(716,438)
	var body := VBoxContainer.new()
	panel.add_child(body)
	var heading := Astral.heading_row(body,"Settings",close_panel)
	heading.get_child(-1).grab_focus()
	for key in ["music","effects"]:
		var line := HBoxContainer.new()
		body.add_child(line)
		var text := Astral.label(str(key).capitalize(),22,Astral.GOLD)
		text.custom_minimum_size.x = 135
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(text)
		var slider := HSlider.new()
		slider.custom_minimum_size = Vector2(416,74)
		slider.add_theme_stylebox_override("slider",Astral.frame(Color("#182942"),Color("#516781")))
		slider.add_theme_stylebox_override("grabber_area",Astral.frame(Color("#275668"),Astral.MINT))
		slider.step = 0.01
		slider.max_value = 1.0
		slider.value = score.get(key)
		line.add_child(slider)
		var amount := Astral.label("%d%%" % roundi(slider.value*100),22,Astral.MINT)
		amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(amount)
		slider.value_changed.connect(func(value: float):
			score.set(key,value)
			amount.text = "%d%%" % roundi(value*100)
			score.apply_volume())
		if key == "effects": slider.drag_ended.connect(func(_changed): Score.fx("select"))
	var style := CheckButton.new()
	style.name = "CelArt"
	style.custom_minimum_size.y = 58
	style.text = "Cel-shaded characters"
	style.button_pressed = Art.cel
	style.toggled.connect(func(on: bool):
		Art.cel = on
		save_preferences())
	body.add_child(style)
	var reduce := CheckButton.new()
	reduce.custom_minimum_size.y = 66
	reduce.text = "Reduced motion"
	reduce.button_pressed = Astral.reduced_motion
	reduce.toggled.connect(func(on: bool):
		Astral.reduced_motion = on
		new_motion = on
		if selected.load_game():
			selected.state.reduced_motion = on
			selected.save_game())
	body.add_child(reduce)
	var help := Astral.label("Pause facial motion and skip combat and menu animations for this save. Change the art anytime at Camp.",20)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(help)
	var keys := Astral.action(body,"Controller    /    Test and remap",show_pad,480,59)
	Astral.accent(keys,Astral.MINT)
	Astral.reveal(panel)

func show_pad() -> void:
	if is_instance_valid(pad_options) or not is_instance_valid(panel): return
	panel.hide()
	pad_options = PadSettings.new()
	menu.add_child(pad_options)
	pad_options.changed.connect(save_preferences)
	pad_options.closed.connect(hide_pad)
	pad_options.begin(pad)
	Astral.reveal(pad_options)

func hide_pad() -> void:
	pad_options.hide()
	pad_options.queue_free()
	pad_options = null
	panel.show()
	panel.get_child(0).get_child(-1).grab_focus()

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventJoypadButton): return
	var code := Pad.token(event)
	if is_instance_valid(pad_options) and pad_options.capture(event,code):
		get_viewport().set_input_as_handled()
		return
	var active := is_instance_valid(world)
	var top: Control = world.controller_scope() if active else (pad_options if is_instance_valid(pad_options) else (panel if is_instance_valid(panel) else menu))
	if top and Pad.move(top,event):
		get_viewport().set_input_as_handled()
		return
	var key := pad.action(code)
	if key=="": return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is TextEdit and focus.editable and event is InputEventKey and key!="back": return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo(): return
	if key=="back":
		if active:
			if not world.dismiss(): world.open_journal()
		elif is_instance_valid(pad_options): pad_options.leave()
		elif is_instance_valid(panel): close_panel()
		return
	if active and world.controller_action(key): return
	if key=="accept" and top: Pad.confirm(top)

func _unhandled_input(event) -> void:
	if is_instance_valid(world) or not event.is_action_pressed("ui_cancel"): return
	if is_instance_valid(panel):
		close_panel()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or not is_inside_tree() or is_instance_valid(world): return
	if is_instance_valid(pad_options): pad_options.leave()
	elif is_instance_valid(panel): close_panel()
	else: get_tree().quit()
