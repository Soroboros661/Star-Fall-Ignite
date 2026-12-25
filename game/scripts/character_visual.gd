extends Node3D
const Spring = preload("res://scripts/secondary_motion.gd")
var torso: MeshInstance3D
var weapon: MeshInstance3D
var coat: Node3D
var legs: Array[Node3D] = []
const Astral = preload("res://scripts/astral_ui.gd")
const BONE := 0.38
const HIP_HEIGHT := 0.82
const SOLE := 0.12
const STEP := 0.52
var knees: Array[Node3D] = []
var ankles: Array[Node3D] = []
var phase := PI/2.0
var travel := 0.0
var foot_targets := [Vector2.ZERO,Vector2.ZERO]
var slots: Dictionary = {}
var arms: Array[Node3D] = []
var hair: Node3D
func piece(parent: Node3D, pos: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	m.material_override = mat
	parent.add_child(m)
	m.position = pos
	return m
func _ready() -> void:
	torso = piece(self, Vector3(0,1.1,0), Vector3(0.48,0.55,0.28), Color("#394963"))
	piece(self, Vector3(0,1.55,0), Vector3(0.32,0.36,0.3), Color("#e5bda2"))
	hair = Spring.new()
	add_child(hair)
	hair.position = Vector3(0,1.73,0)
	piece(hair,Vector3.ZERO,Vector3(0.34,0.12,0.32),Color("#483a35"))
	slots = {"torso":[torso],"legs":[],"boots":[],"gloves":[]}
	for side in [-1,1]:
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.position = Vector3(side*0.13,HIP_HEIGHT,0)
		var knee := Node3D.new()
		pivot.add_child(knee)
		knee.position.y = -BONE
		knees.append(knee)
		var ankle := Node3D.new()
		knee.add_child(ankle)
		ankle.position.y = -BONE
		ankles.append(ankle)
		for bone in [pivot,knee]:
			slots["legs"].append(piece(bone,Vector3.DOWN*BONE*0.5,Vector3(0.2,BONE+0.02,0.23),Color("#293249")))
		slots["boots"].append(piece(ankle,Vector3.ZERO,Vector3(0.22,SOLE*2.0,0.32),Color("#202737")))
		legs.append(pivot)
		var arm := Node3D.new()
		add_child(arm)
		arm.position = Vector3(side*0.32,1.35,0)
		arms.append(arm)
		piece(arm,Vector3(0,-0.18,0),Vector3(0.16,0.36,0.2),Color("#647c91"))
		slots["gloves"].append(piece(arm,Vector3(0,-0.43,0),Vector3(0.17,0.18,0.2),Color("#293249")))
	coat = Spring.new()
	add_child(coat)
	coat.position = Vector3(0,1.3,0.18)
	slots["cloak"] = [piece(coat,Vector3(0,-0.35,0),Vector3(0.45,0.7,0.07),Color("#455c87"))]
	weapon = piece(self,Vector3(0.48,0.9,0),Vector3(0.09,1.25,0.1),Color("#a5e8ff"))
	slots["weapon"] = [weapon]
	equip(0)
	animate_motion(Vector3.ZERO,0.0)
func equip(index: int) -> void:
	var mat := torso.material_override as StandardMaterial3D
	mat.albedo_color = Color("#485e9b") if index == 1 else Color("#394963")
	weapon.visible = index == 1
	coat.visible = index == 0
func animate_motion(velocity: Vector3, delta: float) -> void:
	var distance := velocity.length()*delta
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
		solve_leg(i,target.x,target.y)
	coat.drive(cos(phase) * 0.18 if moving else 0.0)
	hair.drive(cos(phase) * 0.08 if moving else 0.0)
	for i in range(arms.size()):
		arms[i].rotation.x = cos(phase+i*PI)*0.3 if moving else 0.0

func solve_leg(index: int, forward: float, lift: float) -> void:
	var down := HIP_HEIGHT-SOLE-lift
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
				mesh.material_override.albedo_color = Color(palette[index])
