extends Node3D
var face: MeshInstance3D
var performance := preload("res://scripts/expression.gd").new()
const Spring = preload("res://scripts/secondary_motion.gd")
var torso: MeshInstance3D
var weapon: MeshInstance3D
var other_glove: MeshInstance3D
var support: MeshInstance3D
var hands: Array[Node3D] = []
var tails: Array[Node3D] = []
var held := ""
var offhand := ""
var coat: Node3D
var legs: Array[Node3D] = []
const Astral = preload("res://scripts/astral_ui.gd")
const BONE := 0.38
const HIP_HEIGHT := 0.873
const SOLE := 0.12
const STEP := 0.52
var knees: Array[Node3D] = []
var ankles: Array[Node3D] = []
var phase := PI/2.0
var travel := 0.0
var foot_targets: Array[Vector2] = [Vector2.ZERO,Vector2.ZERO]
var slots: Dictionary = {}
var arms: Array[Node3D] = []
var hair: Node3D
const Model = preload("res://scripts/traveler_mesh.gd")
var upper := Node3D.new()
var elbows: Array[Node3D] = []
var breath := 0.0

func pivot(parent: Node3D, at: Vector3) -> Node3D:
	var joint := Node3D.new()
	parent.add_child(joint)
	joint.position = at
	return joint

func _ready() -> void:
	add_child(upper)
	upper.position = Vector3.UP*1.15
	torso = Model.part(upper,"armor",Color("#ede3ce"))
	var head := pivot(upper,Vector3(0,0.401,0.016))
	head.scale = Vector3(0.72,0.74,0.75)
	face = Model.part(head,"face")
	performance.attach(face.material_override,"traveler",Model.Art.landmarks("traveler"))
	hair = Spring.new()
	head.add_child(hair)
	Model.part(hair,"hair")
	slots = {"torso":[torso],"legs":[],"boots":[],"gloves":[]}
	var gaiters: Array[MeshInstance3D] = []
	torso.scale = Vector3(0.96,1,0.94)
	for side in [-1,1]:
		var panel := pivot(upper,Vector3(0,-0.208,-0.01))
		tails.append(panel)
		slots.torso.append(Model.part(panel,"tabard",Color("#154758"),side))
		var hip := pivot(self,Vector3(side*0.111,HIP_HEIGHT,0))
		var knee := pivot(hip,Vector3.DOWN*BONE)
		var ankle := pivot(knee,Vector3.DOWN*BONE)
		legs.append(hip)
		knees.append(knee)
		ankles.append(ankle)
		slots.legs.append(Model.part(hip,"trouser",Color("#2e2730"),side))
		slots.boots.append(Model.part(ankle,"shoe",Color("#36242b")))
		gaiters.append(Model.part(knee,"shin",Color("#513539")))
		var arm := pivot(upper,Vector3(side*0.235,0.135,0))
		arms.append(arm)
		var sleeve := Model.part(arm,"sleeve",Color("#164050"),side)
		sleeve.scale = Vector3(0.86,1,0.87)
		slots.torso.append(sleeve)
		var elbow := pivot(arm,Vector3(0,-0.284,0))
		elbows.append(elbow)
		slots.gloves.append(Model.part(elbow,"bracer",Color("#e9d7be"),side))
		hands.append(pivot(elbow,Vector3(0,-0.291,0.017)))
	slots.boots.append_array(gaiters)
	coat = Spring.new()
	upper.add_child(coat)
	coat.position = Vector3(0,0.208,-0.101)
	slots.cloak = [Model.part(coat,"mantle",Color("#efa227"))]
	weapon = Model.part(hands[0],"sword",Color("#54dcf1"))
	other_glove = Model.part(hands[1],"fists",Color("#54dcf1"))
	other_glove.hide()
	support = Model.part(hands[1],"shield")
	support.hide()
	slots.weapon = [weapon,other_glove]
	equip(0)
	animate_motion(Vector3.ZERO,0.0)

func refresh_art() -> void:
	var texture := Model.Art.picture("traveler",Model.PAINTED)
	for mesh in find_children("*","MeshInstance3D",true,false):
		var mat := mesh.material_override as ShaderMaterial
		if mat and mat.shader==Model.shader: mat.set_shader_parameter("painting",texture)
	performance.attach(face.material_override,"traveler",Model.Art.landmarks("traveler"))

func _process(delta: float) -> void:
	if is_visible_in_tree(): performance.advance(delta)

func equip(index: int) -> void:
	torso.material_override.set_shader_parameter("dye",Color("#ede3ce"))
	weapon.visible = index == 1
	coat.visible = true

func animate_motion(velocity: Vector3, delta: float) -> void:
	var distance := velocity.length()*delta
	breath = 0.0 if Astral.reduced_motion else fposmod(breath+delta*2.9,TAU)
	if distance > 0.00001:
		rotation.y = atan2(velocity.x,velocity.z)
	var moving := distance > 0.00001 and not Astral.reduced_motion
	if moving:
		travel = minf(STEP*0.5,travel+distance)
		phase = fposmod(phase + PI*distance/STEP,TAU)
	else:
		travel = 0.0
		phase = PI/2.0
	for i in range(legs.size()):
		var cycle := fposmod(phase/PI+i,2.0)
		var forward := 0.0
		var lift := 0.0
		if moving and cycle < 1.0:
			# Cancel root translation exactly during stance.
			forward = STEP*(0.5-cycle)
		elif moving:
			var t := cycle-1.0
			forward = STEP*(smoothstep(0.0,1.0,t)-0.5)
			lift = 0.12*pow(sin(PI*t),2)*smoothstep(0.0,STEP*0.25,travel)
		var target := Vector2(forward,lift)
		if not moving and not Astral.reduced_motion and delta > 0.0:
			# Finish the step over a few frames instead of snapping to idle.
			var last: Vector2 = foot_targets[i]
			target = last.move_toward(Vector2.ZERO,delta*2.0)
			if last.y == 0.0 and absf(last.x) > delta*2.0:
				target.y = 0.025
		foot_targets[i] = target
	# Lower the pelvis only as far as needed to reach the planted ankles.
	var height := HIP_HEIGHT
	for target in foot_targets:
		var reach := sqrt(pow(BONE*2.0-0.007,2.0) - target.x*target.x)
		height = minf(height,SOLE+target.y+reach)
	for i in range(legs.size()):
		legs[i].position.y = height
		solve_leg(i,foot_targets[i].x,foot_targets[i].y)
	var swing := cos(phase) if moving else 0.0
	upper.position.y = height+0.33+0.008*sin(breath)
	upper.rotation = Vector3(0.10 if moving else 0.0,-0.105*swing,0.035*swing)
	coat.rotation.x = lerpf(coat.rotation.x,0.35 if moving else 0.02,1.0-exp(-delta*10.0))
	if Astral.reduced_motion:
		hair.reset_motion()
		coat.reset_motion()
		coat.rotation.x = 0.0
	coat.drive(swing*0.12)
	hair.drive(cos(phase) * 0.08 if moving else 0.0)
	for i in range(arms.size()):
		var side := -1 if i==0 else 1
		var carrying := (i==0 and weapon.visible) or (i==1 and support.visible)
		var gait := 0.24 if carrying else 0.52
		arms[i].rotation.x = cos(phase+i*PI)*gait if moving else 0.075+0.04*sin(breath)
		arms[i].rotation.z = side*(0.171+0.013*sin(breath))
		elbows[i].rotation.x = -0.82 if moving else (-0.39 if carrying else -0.29)
		tails[i].rotation.x = (0.17+0.18*side*swing) if moving else 0.035+0.014*sin(breath)
		tails[i].rotation.z = side*(0.091+0.058*swing)
	# The pivot follows the palm, while the arm counter-rotates a heavy item.
	if weapon.visible and held!="fists":
		var upright := held in ["staff","bow","spear"]
		var direction := Vector3(-0.25,0.968,-0.11) if upright else Vector3(-0.482,-0.412,-0.772)
		var arm := upper.transform.basis*arms[0].transform.basis*elbows[0].transform.basis
		weapon.quaternion = arm.get_rotation_quaternion().inverse()*Quaternion(Vector3.UP,direction.normalized())*Quaternion(Vector3.UP,0.0 if upright else -0.42)
	if support.visible and support.get_parent()==hands[1]:
		support.rotation = Vector3(-elbows[1].rotation.x-0.16,0.87,-0.17)

func solve_leg(index: int, forward: float, lift: float) -> void:
	var down: float = legs[index].position.y-SOLE-lift
	var reach := Vector2(down,forward).length()
	var bend := acos(clampf(reach/(2.0*BONE),0.0,1.0))
	legs[index].rotation.x = -atan2(forward,down)-bend
	knees[index].rotation.x = 2.0*bend
	ankles[index].rotation.x = -legs[index].rotation.x-knees[index].rotation.x

func apply_cosmetics(variants: Dictionary, dyes: Dictionary, palette: Array) -> void:
	for slot in slots:
		for mesh in slots[slot]:
			if variants.has(slot):
				if not mesh.has_meta("base_fit"): mesh.set_meta("base_fit",mesh.scale)
				var base: Vector3 = mesh.get_meta("base_fit")
				mesh.scale = base*Vector3(1.2,1.0,1.15) if int(variants[slot]) == 1 else base
			if dyes.has(slot):
				var index := clampi(int(dyes[slot]),0,palette.size()-1)
				mesh.material_override.set_shader_parameter("dye",Color(palette[index]))
			elif mesh != torso:
				mesh.material_override.set_shader_parameter("dye",mesh.get_meta("base_dye"))

func equipment(worn: Dictionary, variants: Dictionary, dyes: Dictionary, palette: Array) -> void:
	var gear = preload("res://scripts/armory.gd")
	var art = preload("res://scripts/relic_art.gd")
	var key: String = worn.get("main_hand","")
	var kind: String = gear.weapon(worn,"traveler")
	weapon.mesh = Model.shape(kind)
	held = kind
	weapon.rotation = Vector3(PI,0,-0.08)
	other_glove.rotation = Vector3(PI,0,0.08)
	other_glove.visible = held=="fists" and key!=""
	equip(1 if key!="" else 0)
	offhand = gear.library()[worn.off_hand].type if worn.has("off_hand") else ""
	support.visible = offhand!=""
	if support.visible:
		var carrier := upper if held=="fists" or offhand=="quiver" else hands[1]
		if support.get_parent()!=carrier: support.reparent(carrier,false)
		support.mesh = Model.shape(offhand)
		support.position = Vector3(0.192,0.02,-0.198) if carrier==upper else Vector3(0.02,0,0.055)
		support.rotation = Vector3(0.4,PI,-0.43) if carrier==upper else Vector3(0.24,0.85,-0.19)
		support.material_override.set_shader_parameter("dye",art.shade(worn.off_hand))
	apply_cosmetics(variants,dyes,palette)
	var parts := {"chest":"torso","leggings":"legs","feet":"boots","main_hand":"weapon"}
	for slot in parts:
		var dye: String = worn.get(slot,"")
		if worn.has("cosmetic") and slot!="main_hand": dye = worn.cosmetic
		if dye=="" or dyes.has(parts[slot]) or dye=="survival_blade": continue
		for part in slots[parts[slot]]:
			part.material_override.set_shader_parameter("dye",art.shade(dye))
