extends Control
const Motion = preload("res://scripts/combat_motion.gd")
const Company = preload("res://scripts/company.gd")
const Companion = preload("res://scripts/companion_actor.gd")
const Techniques = preload("res://scripts/techniques.gd")
const Astral = preload("res://scripts/astral_ui.gd")
const Stance = preload("res://scripts/stance.gd")
const Armed = preload("res://scripts/armed_actor.gd")
const Actor = preload("res://scripts/battle_actor.gd")
const Effect = preload("res://scripts/battle_effect.gd")
const MERIDIAN = preload("res://art/company/meridian.png")
const HOLLOW = preload("res://art/company/hollow.png")
const RELAY = preload("res://art/relay_sky.png")
const PASS = preload("res://art/ember_sky.png")
signal enemy_selected(index: int)
var sky := TextureRect.new()
var nysera: Stance
var fighters := {}
var drawings := {}
var captions := {}
var conditions := {}
var formation_size := 2
var falls := {}
var styles := {}
var last_forms := {}
var strike_targets := {}
var positions := {}
var shadows := {}
var effects := {}
var fallen := {}
var opponents: Array[String] = []
var target := ""
var reticle := Node2D.new()
var elapsed := 0.0
var underlay := Node2D.new()
var flares: Array[Vector3] = []

func _ready() -> void:
	size = Vector2(1280,720)
	sky.texture = PASS
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# Keep the braziers outside the walking strip on all three backdrops.
	sky.size = Vector2(1510,765)
	sky.position = Vector2(-115,-45)
	sky.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(sky)
	add_child(underlay)
	underlay.draw.connect(draw_motes)
	add_child(reticle)
	reticle.draw.connect(draw_target)
	var random := RandomNumberGenerator.new()
	random.seed = 6229
	for i in range(42):
		flares.append(Vector3(random.randf_range(0,1280),random.randf_range(70,560),random.randf_range(0.0,TAU)))

func _process(delta: float) -> void:
	if not Astral.reduced_motion:
		elapsed += delta
		underlay.queue_redraw()
		if reticle.visible: reticle.queue_redraw()
	for id in drawings:
		var t := clampf(drawings[id].airborne/60.0,0,1)
		shadows[id].scale.x = 1-t*0.3
		shadows[id].modulate.a = 1-t*0.5

func draw_motes() -> void:
	var tint := Color("#f88566") if sky.texture == RELAY else Color("#ffd88a")
	for pt in flares:
		var wave := 0.5+0.5*sin(elapsed*1.6+pt.z)
		var height := fposmod(pt.y-elapsed*12,490.0)
		var pos := Vector2(pt.x+sin(pt.z+elapsed*0.83)*21.0,height+62)
		var alpha := clampf(sin(height/490*PI)*wave,0.0,1.0)
		underlay.draw_circle(pos,4,Color(tint,alpha*0.27))
		underlay.draw_circle(pos,1.9,Color(tint,alpha))

func draw_target() -> void:
	for i in range(3):
		var extent := 91.0+i*5
		var points := PackedVector2Array()
		for j in range(65): points.append(Vector2.from_angle(j*TAU/64.0)*Vector2(extent,extent*0.17))
		reticle.draw_polyline(points,Color(Astral.GOLD,0.8 if i == 1 else 0.34),1.7,true)
	for i in range(2):
		var rad := (elapsed*2.3+i*PI)
		reticle.draw_circle(Vector2(cos(rad)*96,sin(rad)*16),4,Astral.GOLD)

func select(id: String) -> void:
	target = id
	reticle.visible = id != ""
	if reticle.visible: reticle.position = positions[id]

func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT: return
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		for i in opponents.size():
			var id := opponents[i]
			if fallen.has(id): continue
			var at: Vector2 = positions[id]
			if Rect2(at-Vector2(99,290),Vector2(198,330)).has_point(event.position):
				enemy_selected.emit(i)
				accept_event()
				return

func add_unit(unit: Dictionary, ally: bool, slot: int, bar: ProgressBar) -> void:
	var id: String = unit.name
	var boss := bool(unit.get("guardian",false))
	var compact := ally and formation_size>=4
	var at := Vector2(887+191*slot,514-14*slot)
	if ally:
		if compact: at = Vector2(640-132*slot,514-6*slot)
		elif formation_size==3: at = Vector2(569-183*slot,514-9*slot)
		else: at = Vector2(415-199*slot,514-14*slot)
	if boss:
		at = Vector2(943,510)
		sky.texture = RELAY
	if unit.get("choir",false): sky.texture = HOLLOW
	if unit.get("tide",false): sky.texture = MERIDIAN
	if not ally: opponents.append(id)
	var body := Node2D.new()
	add_child(body)
	body.position = at
	if compact: body.scale = Vector2.ONE*0.805
	fighters[id] = body
	positions[id] = at
	var shadow := Polygon2D.new()
	var oval := PackedVector2Array()
	for i in range(32):
		oval.append(Vector2.from_angle(TAU*i/32)*Vector2(86,13))
	shadow.polygon = oval
	shadow.color = Color(0.02,0.03,0.09,0.6)
	body.add_child(shadow)
	shadows[id] = shadow
	if ally and Armed.needed(unit):
		var armed := Armed.new()
		body.add_child(armed)
		armed.setup(unit)
		drawings[id] = armed
	elif unit.get("id","") in Companion.SHEETS:
		var companion := Companion.new()
		body.add_child(companion)
		companion.setup(unit.id)
		drawings[id] = companion
	elif id == "Nysera":
		nysera = Stance.new()
		body.add_child(nysera)
		nysera.scale = Vector2.ONE*0.296
		drawings[id] = nysera
	else:
		var actor := Actor.new()
		body.add_child(actor)
		actor.setup(id)
		drawings[id] = actor
	if ally:
		var spec: Dictionary = Company.HEROES.get(id.to_lower(),{})
		styles[id] = unit.get("weapon",spec.get("weapon",""))
	var label := Label.new()
	var width := 128 if compact else 181
	label.position = at+Vector2(-width*0.5,5)
	label.size.x = width
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",15 if compact else 18)
	label.add_theme_constant_override("outline_size",6)
	label.add_theme_color_override("font_outline_color",Color("#101328"))
	label.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(label)
	captions[id] = label
	var status := label.duplicate() as Label
	status.position = at+Vector2(-width*0.5,42)
	status.add_theme_font_size_override("font_size",15)
	status.modulate = Astral.MINT if ally else Color("#ffc28d")
	conditions[id] = status
	add_child(status)
	var length := width-8
	bar.position = at+Vector2(-length*0.5,32)
	bar.custom_minimum_size = Vector2(length,9)
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bar)

func sync(unit: Dictionary, selected: bool) -> void:
	var id: String = unit.name
	var guard: bool = unit.get("guard",false)
	captions[id].text = ("◆ " if selected else "")+id+"  "+str(unit.hp)
	captions[id].modulate = Astral.MINT if guard else (Astral.GOLD if selected else Color.WHITE)
	drawings[id].guard(guard)
	conditions[id].text = Techniques.condition(unit)
	if unit.hp > 0 and fallen.has(id):
		if falls.has(id) and falls[id].is_valid(): falls[id].kill()
		fallen.erase(id)
		fighters[id].show()
		drawings[id].modulate.a = 1.0
		shadows[id].self_modulate.a = 1.0
	if unit.hp <= 0 and not fallen.has(id):
		fallen[id] = true
		var body: Node2D = fighters[id]
		if Astral.reduced_motion:
			body.hide()
		else:
			var fall := body.create_tween()
			falls[id] = fall
			fall.tween_interval(0.08)
			fall.tween_property(drawings[id],"modulate:a",0.0,0.27)
			fall.parallel().tween_property(shadows[id],"self_modulate:a",0.0,0.27)
			fall.tween_callback(body.hide)

func show_number(value: String, at: Vector2, tint: Color) -> void:
	var label := Astral.heading(value)
	label.add_theme_constant_override("outline_size",7)
	label.add_theme_color_override("font_outline_color",Color("#131b30"))
	label.add_theme_color_override("font_color",tint)
	label.position = at
	label.z_index = 3
	label.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(label)
	var fade := label.create_tween()
	if Astral.reduced_motion:
		fade.tween_interval(0.55)
	else:
		fade.tween_property(label,"position:y",at.y-62,0.47).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fade.tween_property(label,"modulate:a",0.0,0.18)
	fade.tween_callback(label.queue_free)

func effect(kind: Effect.Kind, at: Vector2, tint: Color, power := false) -> Effect:
	var node := Effect.new()
	add_child(node)
	node.start(kind,at,tint,power)
	return node

func impact(actor: String, action: String, victim: String, damage: int) -> void:
	if not fighters.has(victim): return
	var guarded := action == "Guard"
	match action:
		"Guard": Astral.Score.fx("shield")
		"Right Jab","Left Jab": Astral.Score.fx("jab",1.09 if action == "Right Jab" else 0.89)
		"Attack","Skill": Astral.Score.fx("jab" if actor == "Nysera" else "sword",0.86 if action == "Skill" else 1.0)
	var at: Vector2 = positions[victim]
	var offset := Vector2(-32,-175 if action == "Left Jab" else -235)
	if actor == "Nysera" and not guarded: offset.y -= 58.0
	var tint := Astral.MINT if guarded else Astral.GOLD
	show_number("GUARD" if guarded else "−%d" % damage,at+offset,tint)
	if Astral.reduced_motion: return
	if victim == "Nysera" and damage > 0 and is_instance_valid(nysera): nysera.speed = 760.0
	var body: Node2D = fighters[victim]
	var power := action == "Skill"
	var hit := Effect.Kind.CUT
	if guarded: hit = Effect.Kind.BARRIER
	elif action.ends_with("Jab") or action == "Red Pulse": hit = Effect.Kind.JAB
	elif last_forms.get(actor) in ["spear","dagger","snare","prism"]: hit = Effect.Kind.THRUST
	elif last_forms.get(actor) in ["fists","rush"]: hit = Effect.Kind.JAB
	elif actor == "Nysera": hit = Effect.Kind.UPPERCUT
	var shade := Color("#ff845f") if victim not in opponents else Color("#73e7ff")
	if Company.HEROES.has(actor.to_lower()): shade = Company.tint(actor.to_lower())
	if action == "Bleed": shade = Color("#ff395b")
	if action == "Burn": shade = Color("#ff723b")
	if action == "Venom": shade = Color("#96eb66")
	if guarded: shade = Astral.MINT
	var flash := effect(hit,at+impact_offset(actor,action),shade,power)
	if action=="Skill": flash.variation = last_forms.get(actor,"")
	if victim not in opponents: flash.scale.x = -1
	if effects.has(victim) and effects[victim].is_valid(): effects[victim].kill()
	var recoil := body.create_tween()
	effects[victim] = recoil
	body.modulate = tint
	var direction := 1 if victim in opponents else -1
	body.position = at if guarded else at+Vector2(direction*(22 if power else 14),0)
	recoil.tween_property(body,"position",at,0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	recoil.parallel().tween_property(body,"modulate",Color.WHITE,0.22)

func impact_offset(actor: String, action: String) -> Vector2:
	if actor in styles and not Motion.ranged(last_forms.get(actor,"")) and action in ["Attack","Skill","Right Jab","Left Jab"]:
		var scale_: Vector2 = fighters[actor].scale
		if drawings[actor] is Armed:
			var frame: Armed = drawings[actor]
			# Flash at the cutting edge. Shafts and fists strike at different heights.
			var tip := frame.contact_tip()*scale_
			# A kick in the flurry extends further than the opening jab.
			var target_id: String = strike_targets.get(actor,"")
			if target_id in positions:
				return fighters[actor].position+tip-positions[target_id]
			return Vector2(tip.x-reach_for(actor,action),tip.y)
		if action.ends_with("Jab"): return Vector2(-15,-223)*scale_
	if actor == "Nysera":
		if action == "Skill": return Vector2(-21,-249)
	if actor == "Hunter": return Vector2(10,-95)
	if actor == "Scout": return Vector2(10,-83)
	return Vector2(0,-139)

func reach_for(id: String, action: String) -> float:
	var reach := 104.0 if id == "Nysera" else 131.0
	if id == "Nysera" and action == "Skill": reach = 62.0
	if drawings[id] is Armed:
		var actor: Armed = drawings[id]
		reach = actor.reach()
	return reach*fighters[id].scale.x

func contact(id: String, enemy: String, action := "Attack") -> Vector2:
	var direction := signf(positions[enemy].x-positions[id].x)
	return positions[enemy]-Vector2(direction*reach_for(id,action),0)

func strike(id: String, action: String, enemy: String, kind := "") -> void:
	var move := Motion.form(styles.get(id,""),kind,id.to_lower())
	last_forms[id] = move
	strike_targets[id] = enemy
	drawings[id].act(action,kind)
	if Astral.reduced_motion or action == "Guard": return
	var body: Node2D = fighters[id]
	if effects.has(id) and effects[id].is_valid(): effects[id].kill()
	body.modulate = Color.WHITE
	var origin: Vector2 = positions[id]
	var color := Company.tint(id.to_lower()) if Company.HEROES.has(id.to_lower()) else Color("#ff8c62")
	if action=="Skill":
		var ring := effect(Effect.Kind.SEAL,origin+Vector2(0,-4),color,true)
		ring.variation = kind
		ring.scale = body.scale
	if kind in Techniques.SUPPORT:
		effect(Effect.Kind.BARRIER if kind in ["fortify","aegis","bluff","dome","intercept","howl"] else Effect.Kind.HEAL,origin+Vector2(0,-165),color)
		return
	var lunge := body.create_tween()
	effects[id] = lunge
	if id in ["Cantor","Lamplighter","Admiral"]:
		lunge.tween_interval(0.10)
		lunge.tween_callback(projectile.bind(origin+Vector2(-102,-212),positions[enemy]+Vector2(0,-124),Color("#fe708a" if id=="Admiral" else "#77e2ff"),"void",id))
		return
	if Motion.ranged(move):
		for foe in opponents:
			if fallen.has(foe) or (foe!=enemy and kind not in Techniques.AREA): continue
			var finish: Vector2 = positions[foe]+Vector2(-7,-145)
			lunge.parallel().tween_callback(launch.bind(id,finish,color,kind,move)).set_delay(Motion.CONTACT-Motion.FLIGHT)
		return
	var jab: bool = id == "Nysera" and action == "Attack" and styles.get(id,"") in ["","fists"]
	var direction := signf(positions[enemy].x-origin.x)
	body.z_index = 1
	var spec: Array = drawings[id].spec if drawings[id] is Armed else Motion.FORMS[move]
	var prep: float = 0.15 if jab else spec[0]
	var sprint := 0.30 if jab else Motion.CONTACT-prep
	lunge.tween_property(body,"position",origin-Vector2(spec[1]*direction,0),prep)
	lunge.tween_property(body,"position",contact(id,enemy,action),sprint).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not jab:
		var height: float = spec[2]
		if drawings[id] is Stance: height = 0.0
		if height>0:
			lunge.parallel().tween_method(func(t: float): drawings[id].airborne = height*sin(PI*t),0.0,1.0,sprint)
		if move=="rush" and drawings[id] is Armed:
			# Retarget each hit after the damage calculation in battle.gd.
			return
		if move=="rush":
			for i in 2:
				lunge.tween_property(body,"position:x",contact(id,enemy).x-direction*44,0.059)
				lunge.tween_property(body,"position",contact(id,enemy),0.056)
		var retreat: float = Motion.RECOVER-spec[5]-0.012
		lunge.tween_interval(spec[5])
		lunge.tween_property(body,"position",origin,retreat).set_trans(Tween.TRANS_SINE)
		if height>0:
			lunge.parallel().tween_method(func(t: float): drawings[id].airborne = minf(20,height)*sin(PI*t),0.0,1.0,retreat)
		lunge.tween_callback(body.set.bind("z_index",0))

func launch(id: String, finish: Vector2, hue: Color, kind: String, move: String) -> void:
	var start: Vector2 = positions[id]+Vector2(75,-217)*fighters[id].scale
	if move=="meteor": start = finish+Vector2(-105,-385)
	elif drawings[id] is Armed:
		var actor: Armed = drawings[id]
		start = fighters[id].position+(actor.position+actor.release_point())*fighters[id].scale
	projectile(start,finish,hue,kind,"Liora" if move=="bow" else id)

func orbit_follow(id: String, foe: String) -> void:
	launch(id,positions[foe]+Vector2(0,-145),Color("#82dcff"),"orbit_return","cast")

func flurry_follow(id: String, foe: String, index: int) -> void:
	if Astral.reduced_motion or not drawings[id] is Armed: return
	var actor: Armed = drawings[id]
	var body: Node2D = fighters[id]
	strike_targets[id] = foe
	var at := contact(id,foe)
	if index==1 and actor.look<0: at.x = positions[foe].x-(actor.kick_tip().x+12.)*body.scale.x
	var follow := body.create_tween()
	effects[id] = follow
	follow.tween_property(body,"position:x",body.position.x-35.,0.041)
	follow.tween_property(body,"position",at,Motion.REPEAT-0.058).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func flurry_recover(id: String) -> void:
	if Astral.reduced_motion or not drawings[id] is Armed: return
	var body: Node2D = fighters[id]
	var retreat := body.create_tween()
	effects[id] = retreat
	retreat.tween_interval(0.041)
	retreat.tween_property(body,"position",positions[id],Motion.RECOVER-0.06).set_trans(Tween.TRANS_SINE)
	retreat.tween_callback(body.set.bind("z_index",0))

func follow_up(enemy: String) -> void:
	if Astral.reduced_motion: return
	strike_targets.Nysera = enemy
	var body: Node2D = fighters.Nysera
	var next := body.create_tween()
	effects.Nysera = next
	next.tween_property(body,"position",contact("Nysera",enemy),0.16).set_trans(Tween.TRANS_SINE)
	next.tween_interval(0.12)
	next.tween_property(body,"position",positions.Nysera,0.30).set_trans(Tween.TRANS_SINE)
	next.tween_callback(body.set.bind("z_index",0))

func pulse(id: String) -> void:
	Astral.Score.fx("bell" if id=="Bell Keeper" else "pulse")
	if Astral.reduced_motion: return
	var origin: Vector2 = positions[id]+Vector2(0,-236)
	for victim in fighters:
		if victim in opponents or fallen.has(victim): continue
		var beam := effect(Effect.Kind.PULSE,origin,Color("#ff6244"))
		beam.endpoint = positions[victim]+Vector2(0,-140)-origin

func recover(id: String, amount: int) -> void:
	Astral.Score.fx("award",1.26)
	show_number("+%d HP" % amount,positions[id]+Vector2(-48,-248),Astral.MINT)
	if not Astral.reduced_motion: effect(Effect.Kind.HEAL,positions[id]+Vector2(0,-125),Astral.MINT)

func projectile(start: Vector2, finish: Vector2, hue: Color, kind: String, id: String) -> void:
	var bolt := effect(Effect.Kind.BOLT,start,hue,true)
	bolt.endpoint = finish-start
	bolt.variation = kind if kind != "" else id
	Astral.Score.fx("pulse",1.62 if id == "Liora" else 1.24)

func protect(id: String, points: int) -> void:
	show_number("+%d Barrier" % points,positions[id]+Vector2(-62,-260),Astral.MINT)
	if not Astral.reduced_motion: effect(Effect.Kind.BARRIER,positions[id]+Vector2(0,-136),Astral.MINT)

func bless(id: String) -> void:
	show_number("+1 Focus",positions[id]+Vector2(-52,-210),Astral.GOLD)
