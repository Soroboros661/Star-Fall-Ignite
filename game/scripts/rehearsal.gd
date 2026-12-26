extends Control
## Slow-motion, non-destructive move inspection in Camp. Only a combatant
## snapshot enters this view. No battle, inventory or save actions run here.
const Actor = preload("res://scripts/armed_actor.gd")
const Effect = preload("res://scripts/battle_effect.gd")
const Company = Actor.Company
const Astral = Actor.Astral
const Motion = Actor.Motion
const Pose = Actor.Pose
var actor: Actor
var floor_shadow := Node2D.new()
var layer := Node2D.new()
var nameplate := Astral.label("",18,Astral.GOLD)
var sample := -1
var playback := 0.36
var beat: Tween
var options: Array[Button] = []
var offset := 0.0
var basic_count := 0
var guard := false
var member: Dictionary

func _ready() -> void:
	position = Vector2(217,82)
	size = Vector2(454,556)
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	var court := TextureRect.new()
	court.texture = preload("res://art/company/dueling_court.png")
	court.mouse_filter = MOUSE_FILTER_IGNORE
	court.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	court.size = size
	add_child(court)
	add_child(floor_shadow)
	floor_shadow.position = Vector2(203,469)
	floor_shadow.draw.connect(draw_floor)
	add_child(layer)
	nameplate.size = Vector2(454,32)
	nameplate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nameplate.add_theme_constant_override("outline_size",6)
	nameplate.add_theme_color_override("font_outline_color",Color("#071022"))
	add_child(nameplate)
	for i in 3:
		var button := Astral.action(self,["Attack","Guard","Slow  ×0.36"][i],[attack,block,toggle_speed][i],141 if i<2 else 152,52)
		button.position = Vector2(3+i*148,502)
		button.add_theme_font_size_override("font_size",18)
		Astral.accent(button,Astral.GOLD if i==2 else Astral.MINT)
		options.append(button)
	if Astral.reduced_motion:
		options[2].text = "Still pose"
		options[2].disabled = true
	hide()

func draw_floor() -> void:
	for i in 7:
		floor_shadow.draw_set_transform(Vector2.ZERO,0,Vector2(1,0.14))
		floor_shadow.draw_circle(Vector2.ZERO,130.-11.*i,Color(0.025,0.04,0.13,0.15))
	floor_shadow.draw_set_transform(Vector2.ZERO)

func clear_fx() -> void:
	if beat:
		beat.kill()
		beat = null
	for child in layer.get_children():
		if child is Effect: child.free()
	offset = 0.

func stop() -> void:
	clear_fx()
	if actor:
		actor.queue_free()
		actor.hide()
		actor = null
	hide()

func start(snapshot: Dictionary, replay := false) -> void:
	stop()
	if not replay:
		sample = -1
		guard = false
		basic_count = 0
	member = snapshot
	actor = Actor.new()
	layer.add_child(actor)
	actor.setup(member)
	layer.position = floor_shadow.position
	# Leave space for a high back-swing, the long tip of a spear, and the
	# height variation between the shortest and tallest members.
	layer.scale = Vector2.ONE*(1.08 if member.weapon in ["greatsword","spear","staff"] else 1.21)
	options[2].disabled = Astral.reduced_motion
	options[2].text = "Still pose" if Astral.reduced_motion else ("Speed  ×1" if playback==1.0 else "Slow  ×0.36")
	nameplate.text = "%s   ·   Choose a move" % member.weapon.capitalize()
	show()
	if guard: block()
	elif sample>=0: play(sample)
	elif basic_count>0:
		actor.basic_count = basic_count-1
		attack()

func toggle_speed() -> void:
	playback = 1.0 if playback<1.0 else 0.36
	options[2].text = "Speed  ×1" if playback==1.0 else "Slow  ×0.36"
	if actor.sequence and actor.sequence.is_valid(): actor.sequence.set_speed_scale(playback)
	if beat and beat.is_valid(): beat.set_speed_scale(playback)
	for child in layer.get_children():
		if child is Effect: child.playback = playback

func attack() -> void:
	play(-1)

func block() -> void:
	clear_fx()
	guard = true
	sample = -1
	actor.act("Guard")
	actor.guard(true)
	if Astral.reduced_motion: actor.set_pose(Pose.GUARD)
	nameplate.text = "Guard   ·   "+actor.weapon.capitalize()

func play(index: int) -> void:
	clear_fx()
	guard = false
	actor.guard(false)
	sample = index
	var basic := index<0
	var spell: Array = [] if basic else Company.SPELLS[actor.id][index]
	var move: String = "" if basic else spell[2]
	var label: String = "Attack" if basic else spell[0]
	nameplate.text = "%s   ·   %s" % [label,actor.weapon.capitalize()]
	actor.act("Attack" if basic else "Skill",move)
	if Astral.reduced_motion:
		var keys := Motion.frames(actor.id,actor.weapon,move,basic_count%2==1)
		actor.set_pose(keys[1])
		actor.grip.rotation = Motion.FORMS[Motion.form(actor.weapon,move,actor.id)][4]
		if basic: basic_count += 1
		return
	basic_count = actor.basic_count
	actor.sequence.set_speed_scale(playback)
	beat = create_tween().set_speed_scale(playback)
	var jab := basic and actor.id=="nysera" and actor.weapon=="fists"
	if not basic: effect(Effect.Kind.SEAL,Vector2.ZERO,move)
	if jab:
		beat.tween_property(self,"offset",32.,0.43).set_trans(Tween.TRANS_SINE)
		beat.tween_interval(0.12)
		beat.tween_callback(hit)
		beat.tween_interval(0.2)
		beat.tween_callback(hit)
		beat.tween_property(self,"offset",0.,0.3)
	elif move in Motion.SUPPORT:
		beat.tween_interval(Motion.CONTACT)
		beat.tween_callback(effect.bind(Effect.Kind.BARRIER if move in ["aegis","dome","fortify","bluff","intercept"] else Effect.Kind.HEAL,Vector2(15,-132),move))
	elif Motion.ranged(actor.form):
		beat.tween_interval(Motion.CONTACT-Motion.FLIGHT)
		beat.tween_callback(bolt.bind(move))
		if move=="orbit":
			beat.tween_interval(Motion.REPEAT)
			beat.tween_callback(bolt.bind("orbit_return"))
	else:
		var prep: float = actor.spec[0]
		beat.tween_property(self,"offset",-minf(22.,actor.spec[1]),prep)
		beat.tween_property(self,"offset",minf(21.,(size.x-238.)/layer.scale.x-actor.reach()),Motion.CONTACT-prep).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		beat.parallel().tween_method(lift,0.,1.,Motion.CONTACT-prep)
		beat.tween_callback(hit)
		if move=="flurry":
			for i in 2:
				beat.tween_interval(Motion.REPEAT)
				beat.tween_callback(hit)
		beat.tween_interval(actor.spec[5])
		beat.tween_property(self,"offset",0.,Motion.RECOVER-actor.spec[5]-0.01).set_trans(Tween.TRANS_SINE)

func lift(t: float) -> void:
	actor.airborne = minf(actor.spec[2],46.)*sin(PI*t)

func effect(type: Effect.Kind, at: Vector2, move: String) -> Effect:
	var fx := Effect.new()
	layer.add_child(fx)
	fx.start(type,at,Company.tint(actor.id),sample>=0)
	fx.playback = playback
	fx.variation = move
	return fx

func hit() -> void:
	var type := Effect.Kind.CUT
	if actor.form in ["dagger","spear","snare","prism"]: type = Effect.Kind.THRUST
	elif actor.form in ["rush","fists"]: type = Effect.Kind.JAB
	elif actor.form=="uppercut": type = Effect.Kind.UPPERCUT
	effect(type,actor.contact_tip(),actor.kind)

func bolt(move: String) -> void:
	var source := actor.release_point()
	if actor.form=="meteor": source = Vector2(89,-345)
	var fx := effect(Effect.Kind.BOLT,source,"Liora" if actor.form=="bow" and move=="" else move)
	fx.endpoint = Vector2(223,-144)-source

func _process(_delta: float) -> void:
	if not actor: return
	floor_shadow.position.x = 203.+offset
	layer.position.x = floor_shadow.position.x
	floor_shadow.scale = Vector2.ONE*(1.0-actor.airborne/179.)
