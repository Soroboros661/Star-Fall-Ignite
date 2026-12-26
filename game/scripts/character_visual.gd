extends Node3D
const Spring = preload("res://scripts/secondary_motion.gd")
var torso: MeshInstance3D
var weapon: MeshInstance3D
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
	var head := pivot(upper,Vector3(0,0.437,0.016))
	Model.part(head,"face")
	hair = Spring.new()
	head.add_child(hair)
	Model.part(hair,"hair")
	slots = {"torso":[torso],"legs":[],"boots":[],"gloves":[]}
	var gaiters: Array[MeshInstance3D] = []
	for side in [-1,1]:
		var hip := pivot(self,Vector3(side*0.121,HIP_HEIGHT,0))
		var knee := pivot(hip,Vector3.DOWN*BONE)
		var ankle := pivot(knee,Vector3.DOWN*BONE)
		legs.append(hip)
		knees.append(knee)
		ankles.append(ankle)
		slots.legs.append(Model.part(hip,"trouser",Color("#234255"),side))
		slots.boots.append(Model.part(ankle,"shoe",Color("#59372c")))
		gaiters.append(Model.part(knee,"shin",Color("#513539")))
		var arm := pivot(upper,Vector3(side*0.262,0.152,0))
		arms.append(arm)
		slots.torso.append(Model.part(arm,"sleeve",Color("#254b56"),side))
		var elbow := pivot(arm,Vector3(0,-0.284,0))
		elbows.append(elbow)
		slots.gloves.append(Model.part(elbow,"bracer",Color("#285163"),side))
	slots.boots.append_array(gaiters)
	coat = Spring.new()
	upper.add_child(coat)
	coat.position = Vector3(0,0.208,-0.101)
	slots.cloak = [Model.part(coat,"mantle",Color("#efa227"))]
	weapon = Model.part(upper,"sword",Color("#54dcf1"))
	weapon.position = Vector3(-0.244,-0.204,-0.047)
	weapon.quaternion = Quaternion(Vector3.UP,Vector3(-0.235,-0.54,-0.81).normalized())
	slots.weapon = [weapon]
	equip(0)
	animate_motion(Vector3.ZERO,0.0)

func equip(index: int) -> void:
	torso.material_override.set_shader_parameter("dye",Color("#3f8da0") if index == 1 else Color("#ede3ce"))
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
		arms[i].rotation.x = cos(phase+i*PI)*0.52 if moving else 0.075+0.04*sin(breath)
		arms[i].rotation.z = (-1 if i == 0 else 1)*(0.14+0.013*sin(breath))
		elbows[i].rotation.x = -0.82 if moving else -0.29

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
				mesh.scale = Vector3(1.2,1.0,1.15) if int(variants[slot]) == 1 else Vector3.ONE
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
	weapon.quaternion = Quaternion(Vector3.UP,Vector3(-0.24,0.89,-0.35).normalized()) if kind in ["staff","bow","spear"] else Quaternion(Vector3.UP,Vector3(-0.235,-0.54,-0.81).normalized())
	equip(1 if key not in ["","survival_blade"] else 0)
	apply_cosmetics(variants,dyes,palette)
	var parts := {"chest":"torso","leggings":"legs","feet":"boots","main_hand":"weapon"}
	for slot in parts:
		var dye: String = worn.get(slot,"")
		if worn.has("cosmetic") and slot!="main_hand": dye = worn.cosmetic
		if dye=="" or dyes.has(parts[slot]): continue
		for part in slots[parts[slot]]:
			part.material_override.set_shader_parameter("dye",art.shade(dye))
