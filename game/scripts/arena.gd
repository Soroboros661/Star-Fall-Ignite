extends Control

const Astral = preload("res://scripts/astral_ui.gd")
const SHEET = preload("res://art/sentinels.png")
const Stance = preload("res://scripts/stance.gd")
var nysera: Stance
# Trace the gutters between the sword, hunter's cloak and floating armor.
const CUTS = [
	[0,0, 280,0, 280,156, 228,216, 228,300, 238,390, 238,512, 0,512],
	[280,0, 462,0, 474,220, 513,310, 513,512, 238,512, 238,390, 228,300, 228,216, 280,156],
	[462,0, 768,0, 768,512, 513,512, 513,310, 474,220]
]
var fighters := {}
var captions := {}
var positions := {}

var effects := {}

func _ready() -> void:
	var sky := TextureRect.new()
	sky.texture = preload("res://art/ember_sky.png")
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.size = Vector2(1280,720)
	add_child(sky)

func add_unit(unit: Dictionary, ally: bool, slot: int, bar: ProgressBar) -> void:
	var id: String = unit.name
	var boss := bool(unit.get("guardian",false))
	var at := Vector2(360-205*slot if ally else 905+204*slot,514-48*slot)
	if boss: at = Vector2(933,500)
	var body := Node2D.new()
	add_child(body)
	body.position = at
	fighters[id] = body
	positions[id] = at
	var shadow := Polygon2D.new()
	var oval := PackedVector2Array()
	for i in range(32):
		oval.append(Vector2.from_angle(TAU*i/32)*Vector2(86,13))
	shadow.polygon = oval
	shadow.color = Color(0.02,0.03,0.09,0.6)
	body.add_child(shadow)
	if id == "Nysera":
		nysera = Stance.new()
		body.add_child(nysera)
	else:
		var index := 2 if boss else (0 if ally else 1)
		var sprite := Polygon2D.new()
		sprite.texture = SHEET
		var points := PackedVector2Array()
		for i in range(0,CUTS[index].size(),2):
			points.append(Vector2(CUTS[index][i],CUTS[index][i+1])*2)
		sprite.polygon = points
		sprite.uv = points
		sprite.offset = Vector2(-[124,366,620][index]*2,-976)
		sprite.scale = Vector2.ONE*(0.39 if boss else (0.265 if slot else 0.32))
		if slot: sprite.modulate = Color("#9cd5ef")
		body.add_child(sprite)
	var label := Label.new()
	label.position = at+Vector2(-98,5)
	label.size.x = 196
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",18)
	label.add_theme_constant_override("outline_size",6)
	label.add_theme_color_override("font_outline_color",Color("#101328"))
	add_child(label)
	captions[id] = label
	bar.position = at+Vector2(-86,32)
	bar.custom_minimum_size = Vector2(172,9)
	add_child(bar)


func sync(unit: Dictionary, selected: bool) -> void:
	var id: String = unit.name
	captions[id].text = ("◆ " if selected else "")+id+"  "+str(unit.hp)
	captions[id].modulate = Color("#ffe39d") if selected else Color.WHITE
	fighters[id].visible = unit.hp > 0

func impact(_actor: String, action: String, target: String, damage: int) -> void:
	if not fighters.has(target): return
	if target == "Nysera" and damage > 0 and not Astral.reduced_motion: nysera.speed = 760.0
	var guarded := action == "Guard"
	var label := Astral.heading("GUARD" if guarded else "−%d" % damage)
	label.add_theme_constant_override("outline_size",7)
	label.add_theme_color_override("font_outline_color",Color("#131b30"))
	label.modulate = Color("#83fff6" if guarded else "#ffcf92")
	label.position = positions[target]+Vector2(-32,-235 if action != "Left Jab" else -175)
	label.z_index = 3
	add_child(label)
	var fade := label.create_tween()
	if Astral.reduced_motion:
		fade.tween_interval(0.55)
	else:
		fade.tween_property(label,"position:y",label.position.y-62,0.47).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		var body: Node2D = fighters[target]
		burst(body.position+Vector2(0,-140),label.modulate,guarded)
		if effects.has(target) and effects[target].is_valid(): effects[target].kill()
		var recoil := body.create_tween()
		effects[target] = recoil
		body.modulate = label.modulate
		body.position = positions[target]+Vector2(0,-6) if guarded else positions[target]+Vector2(16 if positions[target].x > 640 else -16,0)
		recoil.tween_property(body,"position",positions[target],0.2)
		recoil.parallel().tween_property(body,"modulate",Color.WHITE,0.24)
	fade.tween_property(label,"modulate:a",0.0,0.18)
	fade.tween_callback(label.queue_free)

func contact(id: String, target: String) -> Vector2:
	var direction := signf(positions[target].x-positions[id].x)
	var reach := 104.0 if id == "Nysera" else 137.0
	return positions[target]-Vector2(direction*reach,0)

func strike(id: String, action: String, target: String) -> void:
	if id == "Nysera": nysera.act(action)
	if Astral.reduced_motion or action == "Guard": return
	var body: Node2D = fighters[id]
	if effects.has(id) and effects[id].is_valid(): effects[id].kill()
	body.modulate = Color.WHITE
	var origin: Vector2 = positions[id]
	var lunge := body.create_tween()
	effects[id] = lunge
	var jab := id == "Nysera" and action == "Attack"
	var direction := signf(positions[target].x-origin.x)
	body.z_index = 1
	lunge.tween_property(body,"position",origin-Vector2(18*direction,4),0.1 if jab else 0.06)
	lunge.tween_property(body,"position",contact(id,target),0.35 if jab else 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if not jab:
		lunge.tween_interval(0.04)
		lunge.tween_property(body,"position",origin,0.19).set_trans(Tween.TRANS_SINE)
		lunge.tween_callback(body.set.bind("z_index",0))

func follow_up(target: String) -> void:
	if Astral.reduced_motion: return
	var body: Node2D = fighters.Nysera
	var next := body.create_tween()
	effects.Nysera = next
	next.tween_property(body,"position",contact("Nysera",target),0.16).set_trans(Tween.TRANS_SINE)
	next.tween_interval(0.1)
	next.tween_property(body,"position",positions.Nysera,0.32).set_trans(Tween.TRANS_SINE)
	next.tween_callback(body.set.bind("z_index",0))

func pulse(id: String) -> void:
	if Astral.reduced_motion: return
	var origin: Vector2 = positions[id]+Vector2(0,-236)
	for target in fighters:
		if positions[target].x > 640 or not fighters[target].visible: continue
		var beam := Line2D.new()
		beam.default_color = Color("#ff795c")
		beam.width = 8
		beam.points = PackedVector2Array([origin,positions[target]+Vector2(0,-140)])
		add_child(beam)
		var fade := beam.create_tween()
		fade.tween_property(beam,"width",1.0,0.25)
		fade.tween_callback(beam.queue_free)

func burst(at: Vector2, tint: Color, shield: bool) -> void:
	var effect := Node2D.new()
	effect.z_index = 2
	effect.position = at
	add_child(effect)
	for i in range(12):
		var angle := TAU*i/12
		var line := Line2D.new()
		line.width = 4.0
		line.default_color = tint
		var axis := Vector2.from_angle(angle)
		if shield:
			line.points = PackedVector2Array([axis*90,Vector2.from_angle(angle+TAU/12)*90])
		else:
			line.points = PackedVector2Array([axis*26,axis*(78 if i%2 else 114)])
		effect.add_child(line)
	effect.scale = Vector2.ONE*0.35
	var tween := effect.create_tween()
	tween.tween_property(effect,"scale",Vector2.ONE,0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(effect,"modulate:a",0.0,0.32)
	tween.tween_callback(effect.queue_free)

func recover(id: String, amount: int) -> void:
	var label := Astral.heading("+%d HP" % amount)
	label.add_theme_color_override("font_color",Astral.MINT)
	label.add_theme_constant_override("outline_size",6)
	label.position = positions[id]+Vector2(-48,-248)
	label.z_index = 3
	add_child(label)
	var tween := label.create_tween()
	if not Astral.reduced_motion:
		burst(positions[id]+Vector2(0,-125),Astral.MINT,true)
		tween.tween_property(label,"position:y",label.position.y-48,0.5)
	else:
		tween.tween_interval(0.55)
	tween.tween_callback(label.queue_free)
