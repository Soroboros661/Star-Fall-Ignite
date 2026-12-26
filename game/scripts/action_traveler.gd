extends Node2D
## A transparent 3D stage lets the Traveler turn freely on an illustrated floor.
const Model = preload("res://scripts/character_visual.gd")
const Astral = preload("res://scripts/astral_ui.gd")
const Sim = preload("res://scripts/skirmish.gd")
var model := Model.new()
var stage := SubViewport.new()
var surface := Sprite2D.new()
var previous := Vector2.ZERO

func _ready() -> void:
	stage.size = Vector2i(300,280)
	stage.transparent_bg = true
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_2X
	add_child(stage)
	stage.add_child(model)
	model.equip(1)
	model.weapon.reparent(model.elbows[1],false)
	model.weapon.position = Vector3(0,-0.28,0.01)
	model.weapon.scale = Vector3(1.28,1.38,1.28)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.8
	camera.position = Vector3(0,4.2,5)
	camera.look_at(Vector3(0,0.91,0))
	camera.current = true
	surface.texture = stage.get_texture()
	surface.position.y = -56
	add_child(surface)

func pose(sim: Sim, delta: float) -> void:
	position = Sim.project(sim.hero)
	var velocity := (sim.hero-previous)/maxf(delta,0.00001)/74.0
	previous = sim.hero
	var t := sim.age-sim.last_swing
	var attacking := t<0.38 and sim.dash<=0
	var dir := sim.strike_dir if attacking else sim.face
	model.animate_motion(Vector3(velocity.x,0,velocity.y),delta)
	model.rotation.y = atan2(dir.x,dir.y)
	var arm := model.arms[1]
	var elbow := model.elbows[1]
	var blade := Vector3(0.44,0.45,1.0).normalized()
	if attacking and not Astral.reduced_motion:
		var swing := smoothstep(0.02,0.23,t)
		var side := -1.0 if sim.chain == 2 else 1.0
		var angle := side*lerpf(1.22,-1.43,swing)
		var strength := 1.0-smoothstep(0.23,0.38,t)
		model.upper.rotation.y = angle*0.65*strength
		arm.rotation = Vector3(-1.18,0,angle*0.44)
		elbow.rotation.x = -0.47
		blade = blade.lerp(Vector3(sin(angle),0.75-1.14*swing,cos(angle)).normalized(),strength)
		if sim.chain == 3: model.upper.rotation.y += TAU*smoothstep(0.12,0.38,t)
	elif sim.dash > 0.0 and not Astral.reduced_motion:
		model.upper.rotation.x = 0.65
		model.upper.position.y -= 0.11
		arm.rotation.x = 0.65
		blade = Vector3(0.42,-0.3,-1.0).normalized()
	else:
		arm.rotation.x = -0.49
		arm.rotation.z = 0.26
		elbow.rotation.x = -0.55
	model.weapon.quaternion = Quaternion(Vector3.UP,(elbow.global_basis.inverse()*model.basis*blade).normalized())
	surface.modulate = Color("#87efffaf") if sim.invulnerable>0 else Color.WHITE
