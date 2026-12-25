extends Node3D
const Spring = preload("res://scripts/secondary_motion.gd")
var torso: MeshInstance3D
var weapon: MeshInstance3D
var coat: Node3D
var legs: Array[Node3D] = []
var phase := 0.0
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
	piece(self, Vector3(0,1.73,0), Vector3(0.34,0.12,0.32), Color("#483a35"))
	for side in [-1,1]:
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.position = Vector3(side*0.13,0.82,0)
		piece(pivot,Vector3(0,-0.36,0),Vector3(0.2,0.72,0.23),Color("#293249"))
		legs.append(pivot)
		piece(self,Vector3(side*0.32,1.08,0),Vector3(0.16,0.55,0.2),Color("#647c91"))
	coat = Spring.new()
	add_child(coat)
	coat.position = Vector3(0,1.3,0.18)
	piece(coat,Vector3(0,-0.35,0),Vector3(0.45,0.7,0.07),Color("#455c87"))
	weapon = piece(self,Vector3(0.48,0.9,0),Vector3(0.09,1.25,0.1),Color("#a5e8ff"))
	equip(0)
func equip(index: int) -> void:
	var mat := torso.material_override as StandardMaterial3D
	mat.albedo_color = Color("#485e9b") if index == 1 else Color("#394963")
	weapon.visible = index == 1
	coat.visible = index == 0
func animate_motion(velocity: Vector3, delta: float) -> void:
	var moving := velocity.length() > 0.1
	phase += delta * 10.0 if moving else 0.0
	for i in range(legs.size()):
		legs[i].rotation.x = sin(phase + i * PI) * 0.4 if moving else 0.0
	coat.drive(sin(phase) * 0.18 if moving else 0.0)
	if moving:
		rotation.y = atan2(velocity.x,velocity.z)
