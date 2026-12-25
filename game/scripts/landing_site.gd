extends Node3D

# Faceted silhouettes and a short trail of illuminated salvage.
func shape(at: Vector3, bottom: float, top: float, height: float, color: String, sides := 7) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.radial_segments = sides
	mesh.rings = 1
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color)
	mesh.material = material
	node.mesh = mesh
	add_child(node)
	node.position = at
	return node

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 703
	for i in range(46):
		var angle := TAU*i/46
		var at := Vector3(cos(angle),0,sin(angle))*rng.randf_range(11,15)
		if at.x > 5 and at.z < 1: continue
		var h := rng.randf_range(1.3,3.6)
		shape(at+Vector3.UP*h*0.22,0.15,0.1,h*0.44,"543e38")
		for j in range(3):
			shape(at+Vector3.UP*h*(0.46+j*0.21),h*(0.33-j*0.06),0.03,h*0.56,["183c42","235653","347067"][j])
	for i in range(36):
		var at := Vector3(rng.randf_range(-9,9),0.05,rng.randf_range(-9,9))
		var rock := shape(at,0.38,0.21,rng.randf_range(0.13,0.45),"556568",5)
		rock.rotation.z = rng.randf_range(-0.4,0.4)
	for i in range(19):
		var t := float(i)/18
		var p := Vector3(7*t,0.012,5*t+0.17*sin(i*2.0))
		var stone := shape(p,0.34,0.32,0.024,"92856b",6)
		stone.scale.z = 0.72
	for x in [-7,-5,-3]:
		var engine := shape(Vector3(x,1,4.65),0.77,0.6,0.95,"313749",10)
		engine.rotation.x = PI/2
		shape(Vector3(x,1,5.14),0.45,0.38,0.08,"f49550",10).rotation.x = PI/2
	for i in range(5):
		var plate := shape(Vector3(-7+i,2.05,3),0.8,0.72,0.25,"56667b",6)
		plate.rotation.z = -0.14
