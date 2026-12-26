extends Control
const Sim = preload("res://scripts/skirmish.gd")
const Astral = preload("res://scripts/astral_ui.gd")
const Score = preload("res://scripts/score.gd")
const Hud = preload("res://scripts/action_hud.gd")
const Hero = preload("res://scripts/action_traveler.gd")
const Actor = preload("res://scripts/battle_actor.gd")
const Stance = preload("res://scripts/stance.gd")
const Effect = preload("res://scripts/battle_effect.gd")
const Progress = preload("res://scripts/progress.gd")
signal finished(victory: bool)
signal pause_requested
var sim := Sim.new()
var hero := Hero.new()
var ally := Stance.new()
var ground := Node2D.new()
var actors := Node2D.new()
var effects := Node2D.new()
var foes: Array[Actor] = []
var hud := Hud.new()
var paused := false
var defeat_wait := 0.0
var started := false
var bursts: Array[Dictionary] = []
var show_keys := false
var pad := -1

func begin(data: Progress, boss: bool, patrol := false) -> void:
	size = Vector2(1280,720)
	sim.setup(data,boss,patrol)
	sim.cue.connect(on_cue)
	var field := TextureRect.new()
	field.texture = preload("res://art/relay_floor.png")
	field.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	field.size = size
	add_child(field)
	add_child(ground)
	ground.draw.connect(draw_floor)
	actors.y_sort_enabled = true
	add_child(actors)
	actors.add_child(hero)
	hero.previous = sim.hero
	hero.model.apply_cosmetics(data.state.wardrobe,data.state.dyes,data.DYES)
	actors.add_child(ally)
	for foe in sim.foes:
		var actor := Actor.new()
		actors.add_child(actor)
		actor.setup(foe.id)
		actor.scale = Vector2.ONE*(0.39 if boss else 0.47)
		foes.append(actor)
	add_child(effects)
	hud.sim = sim
	add_child(hud)
	sync(0.0)
	started = true

func suspend(value: bool) -> void:
	paused = value
	hud.reset()
	for node in [actors,ground,hud,effects]:
		node.process_mode = PROCESS_MODE_DISABLED if value else PROCESS_MODE_INHERIT

func _notification(what: int) -> void:
	if started and what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED] and not paused and not sim.over:
		hud.reset()
		pause_requested.emit()

func _unhandled_input(event) -> void:
	if not started or paused or sim.over: return
	if event is InputEventKey and event.pressed and not event.echo:
		hud.keyboard = true
		match event.keycode:
			KEY_J: hud.trigger("strike")
			KEY_K: hud.trigger("nova")
			KEY_SPACE: hud.trigger("dash")
			KEY_F: hud.trigger("flask")
			KEY_P: pause_requested.emit()
			_: return
		accept_event()
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_X: hud.trigger("strike")
			JOY_BUTTON_Y: hud.trigger("nova")
			JOY_BUTTON_A: hud.trigger("dash")
			JOY_BUTTON_RIGHT_SHOULDER: hud.trigger("flask")
			JOY_BUTTON_START: pause_requested.emit()
			_: return
		accept_event()

func _physics_process(delta: float) -> void:
	if not started or paused: return
	if sim.over:
		defeat_wait += delta
		if defeat_wait >= (0.12 if Astral.reduced_motion else 0.6):
			started = false
			finished.emit(sim.winner)
		return
	var dir := Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	if not dir.is_zero_approx(): hud.keyboard = true
	var held := hud.attack_id >= 0 or Input.is_key_pressed(KEY_J)
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		pad = pads[0]
		dir += Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y))
		held = held or Input.is_joy_button_pressed(pad,JOY_BUTTON_X)
	hud.move_keys = dir
	sim.advance(delta,hud.input_dir(),held)
	sync(delta)

func sync(delta: float) -> void:
	hero.pose(sim,delta)
	ally.position = Sim.project(sim.friend)
	ally.scale = Vector2(-0.137 if sim.friend_face.x < 0 else 0.137,0.137)
	ally.visible = sim.hp_friend > 0
	for i in foes.size():
		var model := foes[i]
		var foe: Dictionary = sim.foes[i]
		model.position = Sim.project(foe.pos)
		model.scale.x = model.scale.y*(-1.0 if foe.face.x>0 else 1.0)
		model.modulate = Color(1.8,0.61,0.61) if foe.flash>0 else Color.WHITE
		if sim.boss: model.charged = sim.pulse_clock < 0.8 or sim.pulse_clock > 2.8
		elif not Astral.reduced_motion:
			if foe.swing > 0: model.set_frame("rush" if foe.id == "Hunter" else "hook")
			elif foe.wind > 0 and foe.wind < 0.20: model.set_frame("rush" if foe.id == "Hunter" else "hook")
			else: model.set_frame("hunter" if foe.id == "Hunter" else "scout")
		model.airborne = absf(sin(sim.age*10.0+i))*12 if foe.moving else 0.0
	for i in range(bursts.size()-1,-1,-1):
		bursts[i].time += delta
		if bursts[i].time > 0.35: bursts.remove_at(i)
	ground.queue_redraw()
	hud.queue_redraw()

func on_cue(action: String, at: Vector2, amount: int, unit: int) -> void:
	var pos := Sim.project(at)
	match action:
		"slash":
			Score.fx("sword",1.14 if amount < 3 else 0.88)
			if not Astral.reduced_motion:
				var swing := effect(Effect.Kind.CUT,pos+sim.strike_dir*58-Vector2(0,54),Color("#77f5ff"),amount == 3)
				swing.scale = Vector2(0.62,0.41)
				swing.rotation = sim.strike_dir.angle()
		"dash":
			Score.fx("sword",1.35)
		"nova":
			Score.fx("pulse",1.23)
			bursts.append({"time":0.0,"pos":pos,"radius":Sim.NOVA,"color":Color("#d09dff")})
		"ally":
			ally.act("Skill")
			Score.fx("jab",1.27)
		"hit","hurt","heal","evade":
			var tint := Astral.GOLD
			var text := str(amount)
			if action == "hurt":
				tint = Color("#ff9686")
				text = "−"+text
				Score.fx("jab",0.83)
			if action == "heal":
				tint = Astral.MINT
				text = "+"+text
				Score.fx("award",1.4)
			if action == "evade":
				tint = Astral.MINT
				text = "Evade"
			number(pos+Vector2(0,-92),text,tint)
			if action=="hit" and not Astral.reduced_motion:
				effect(Effect.Kind.JAB,pos-Vector2(0,58),Color("#effdfe")).scale = Vector2.ONE*0.54
		"warning":
			if amount == 19: hud.announce("Red Pulse    ·    Dodge!")
		"bolt","claw","pulse":
			if action == "pulse": Score.fx("pulse")
			if action == "bolt" and not Astral.reduced_motion:
				var origin := Sim.project(sim.foes[unit].pos)-Vector2(0,64)
				effect(Effect.Kind.PULSE,origin,Color("#ffa98f")).endpoint = pos-origin
			bursts.append({"time":0.0,"pos":pos,"radius":164 if action=="pulse" else 94,"color":Color("#ff6748")})
		"fall":
			var model := foes[unit]
			if Astral.reduced_motion: model.hide()
			else:
				var tween := model.create_tween()
				tween.tween_property(model.art,"self_modulate:a",0.0,0.29)
				tween.tween_callback(model.hide)
		"shard":
			hud.announce("Star shard collected")
			Score.fx("select",1.28)
		"victory": Score.fx("award")

func effect(style: Effect.Kind, pos: Vector2, color: Color, strong := false) -> Effect:
	var node := Effect.new()
	effects.add_child(node)
	node.start(style,pos,color,strong)
	return node

func number(pos: Vector2, text: String, tint: Color) -> void:
	var node := Astral.label(text,25,tint)
	node.position = pos-Vector2(20,0)
	node.add_theme_constant_override("outline_size",6)
	node.add_theme_color_override("font_outline_color",Color("#141023"))
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.z_index = 3
	effects.add_child(node)
	var tween := node.create_tween()
	if Astral.reduced_motion: tween.tween_interval(0.35)
	else: tween.tween_property(node,"position:y",pos.y-52,0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(node,"modulate:a",0,0.18)
	tween.tween_callback(node.queue_free)

func ellipse(at: Vector2, radius: float, color: Color, fill := false, arc := 1.0) -> void:
	ground.draw_set_transform(at,0,Vector2(1,Sim.DEPTH))
	if fill: ground.draw_circle(Vector2.ZERO,radius,color)
	else: ground.draw_arc(Vector2.ZERO,radius,-PI/2,TAU*arc-PI/2,64,color,3,true)
	ground.draw_set_transform(Vector2.ZERO)

func draw_floor() -> void:
	for h in sim.hazards:
		var pos := Sim.project(h.pos)
		var t := clampf(1-h.time/h.duration,0,1)
		ellipse(pos,h.radius,Color("#ce181e69"),true)
		ellipse(pos,h.radius,Color("#ff9079"))
		ellipse(pos,h.radius*t,Color(1,0.39,0.17,0.52),true)
		ellipse(pos,h.radius+6,Color("#fff3b2"),false,t)
	for burst in bursts:
		var color: Color = burst.color
		var t := clampf(burst.time/0.35,0.0,1.0)
		var size_now: float = burst.radius*(1.0-pow(1.0-t,3)) if not Astral.reduced_motion else burst.radius
		ellipse(burst.pos,size_now,Color(color,0.48*(1.0-t)),true)
		ellipse(burst.pos,size_now,Color(color,1.0-t))
		ellipse(burst.pos,size_now*0.92,Color(Color.WHITE,1.0-t))
	for point in sim.drops:
		var pos := Sim.project(point)
		ground.draw_line(pos,pos-Vector2(0,74),Color("#ffbd52a9"),5,true)
		ground.draw_circle(pos,9,Astral.GOLD)
	for i in sim.foes.size():
		if not sim.alive(i): continue
		var pos := Sim.project(sim.foes[i].pos)
		ellipse(pos,48 if sim.boss else 37,Color("#09071b99"),true)
		if i == sim.target: ellipse(pos,54 if sim.boss else 41,Astral.GOLD)
	if sim.hp_friend>0: ellipse(Sim.project(sim.friend),31,Color("#0a102792"),true)
	ellipse(Sim.project(sim.hero),34,Color("#061421ae"),true)
	ellipse(Sim.project(sim.hero),39,Astral.MINT)
	if sim.walking: ellipse(Sim.project(sim.destination),20,Astral.MINT)
