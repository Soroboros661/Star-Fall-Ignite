extends Node2D
## Pose changes share a ground plane. Each polygon cuts through transparent
## gutters in the painted atlas, preserving the neighbour's blade or bow.
const Astral = preload("res://scripts/astral_ui.gd")
const Company = preload("res://scripts/company.gd")
const Stance = preload("res://scripts/stance.gd")
const SHEETS := {
	"kaia":preload("res://art/company/kaia_poses.png"),
	"liora":preload("res://art/company/liora_poses.png"),
	"selene":preload("res://art/company/selene_poses.png")
}
const GEOMETRY := {
	"kaia":[[Vector2(254,996),Vector2(812,996),Vector2(1345,996)],
		[Vector2(273,330),Vector2(783,389),Vector2(1366,343)],
		[460,0,460,580,415,710,415,875,475,1024],[1123,0,1123,800,1112,1024]],
	"liora":[[Vector2(242,1002),Vector2(723,1002),Vector2(1312,1002)],
		[Vector2(273,325),Vector2(716,323),Vector2(1334,414)],
		[488,0,488,535,442,700,442,1024],[1090,0,1090,464,968,685,968,1024]],
	"selene":[[Vector2(226,979),Vector2(736,970),Vector2(1296,966)],
		[Vector2(268,303),Vector2(752,339),Vector2(1336,346)],
		[437,0,437,1024],[1101,0,1101,386,1001,610,1001,1024]]
}
var id := ""
var pose := -1
var guarded := false
var art := Polygon2D.new()
var sequence: Tween
var time := 0.0
var airborne := 0.0
var speed := 0.0
var bounce := 0.0
var strength := 1.0
var hair := 1.0
var cloth := 1.0

func setup(hero: String) -> void:
	id = hero
	art.texture = SHEETS[id]
	art.material = ShaderMaterial.new()
	art.material.shader = preload("res://art/stance.gdshader")
	art.scale = Vector2.ONE*(0.311*Company.STATURE[hero])
	add_child(art)
	var config := ConfigFile.new()
	if config.load("user://nysera_motion.cfg") == OK:
		strength = Stance.intensity(config,"torso")
		hair = Stance.intensity(config,"hair")
		cloth = Stance.intensity(config,"cloth")
	set_pose(0)

func set_pose(frame: int, impulse := 0.0) -> void:
	if pose == frame: return
	pose = frame
	speed = impulse
	var geom: Array = GEOMETRY[id]
	art.offset = -geom[0][frame]
	art.material.set_shader_parameter("center",geom[1][frame])
	var left: Array = geom[frame+1] if frame > 0 else [0,0,0,1024]
	var right: Array = geom[frame+2] if frame < 2 else [1536,0,1536,1024]
	var points := PackedVector2Array()
	for i in range(left.size()-2,-1,-2): points.append(Vector2(left[i],left[i+1]))
	for i in range(0,right.size(),2): points.append(Vector2(right[i],right[i+1]))
	art.uv = points
	art.polygon = points

func guard(on: bool) -> void:
	if guarded == on: return
	guarded = on
	if not Astral.reduced_motion: set_pose(2 if on else 0,485.0)

func act(action: String, kind := "") -> void:
	if sequence: sequence.kill()
	if Astral.reduced_motion: return
	art.rotation = 0
	if action == "Guard":
		set_pose(2,560)
		return
	sequence = create_tween()
	if kind in ["mend","spring","fortify"]:
		set_pose(2,315.0)
		sequence.tween_interval(0.34)
		sequence.tween_callback(set_pose.bind(0,310.0))
		return
	var recoil := -0.065 if id == "kaia" else -0.032
	if kind in ["void","rain","execute"]: recoil *= 1.47
	if id == "kaia":
		set_pose(2,430)
	sequence.tween_property(art,"rotation",recoil,0.088).set_trans(Tween.TRANS_SINE)
	sequence.tween_callback(set_pose.bind(1,-660.0))
	sequence.tween_property(art,"rotation",-recoil*0.55,0.125).set_trans(Tween.TRANS_QUAD)
	sequence.tween_property(art,"rotation",0.0,0.148).set_trans(Tween.TRANS_SINE)
	sequence.tween_callback(set_pose.bind(0,530.0))

func _process(delta: float) -> void:
	if Astral.reduced_motion:
		time = 0
		speed = 0
		bounce = 0
		art.position.y = 0
	else:
		time += delta*{"kaia":1.16,"selene":0.78,"liora":1.0}[id]
		art.position.y = -airborne
		var remain := minf(delta,0.1)
		while remain > 0.000001:
			var step := minf(1.0/120.0,remain)
			speed -= (380.0*bounce+10.0*speed)*step
			bounce = clampf(bounce+speed*step,-23,23)
			remain -= step
	art.material.set_shader_parameter("bounce",(bounce+3.1*sin(time*4))*strength)
	art.material.set_shader_parameter("breath",sin(time*2.6)*8.0)
	art.material.set_shader_parameter("hair",sin(time*3.4)*6*hair)
	art.material.set_shader_parameter("drift",sin(time*2.1)*7*cloth)
