extends Sprite2D
const Astral = preload("res://scripts/astral_ui.gd")
const REGIONS := [Rect2(0,0,470,1024),Rect2(470,0,600,1024),Rect2(1070,0,466,1024)]
const CENTERS := [Vector2(275,315),Vector2(737,310),Vector2(1318,334)]
enum Pose { READY, PUNCH, GUARD }
var pose := -1
var elapsed := 0.0
var bounce := 0.0
var speed := 0.0
var strength := 1.0
var hair := 1.0
var cloth := 1.0
var sequence: Tween

func _ready() -> void:
	texture = preload("res://art/nysera_stances.png")
	region_enabled = true
	region_filter_clip_enabled = true
	centered = false
	scale = Vector2.ONE*0.325
	material = ShaderMaterial.new()
	material.shader = preload("res://art/stance.gdshader")
	var config := ConfigFile.new()
	if config.load("user://nysera_motion.cfg") == OK:
		strength = intensity(config,"torso")
		hair = intensity(config,"hair")
		cloth = intensity(config,"cloth")
	set_pose(Pose.READY)

static func intensity(config: ConfigFile, key: String) -> float:
	var value: Variant = config.get_value("motion",key,1.0)
	if (value is int or value is float) and is_finite(value): return clampf(value,0,1)
	return 1.0

func set_pose(next: int, impulse := 0.0) -> void:
	pose = next
	region_rect = REGIONS[pose]
	offset = Vector2(-[235,275,225][pose],-987)
	material.set_shader_parameter("center",CENTERS[pose])
	if impulse != 0.0: speed = clampf(impulse,-820,820)

func act(action: String) -> void:
	if sequence: sequence.kill()
	set_pose(Pose.READY)
	if Astral.reduced_motion: return
	sequence = create_tween()
	if action == "Guard":
		set_pose(Pose.GUARD,610.0)
		sequence.tween_interval(0.82)
	elif action == "Attack":
		set_pose(Pose.GUARD,430.0)
		sequence.tween_interval(0.48)
		sequence.tween_callback(set_pose.bind(Pose.PUNCH,-790.0))
		sequence.tween_interval(0.13)
		sequence.tween_callback(set_pose.bind(Pose.READY,520.0))
		sequence.tween_interval(0.08)
		sequence.tween_callback(set_pose.bind(Pose.PUNCH,-810.0))
		sequence.tween_interval(0.17)
	else:
		sequence.tween_interval(0.17)
		sequence.tween_callback(set_pose.bind(Pose.PUNCH,-800.0))
		sequence.tween_interval(0.2)
	sequence.tween_callback(set_pose.bind(Pose.READY,700.0))

func _process(delta: float) -> void:
	if Astral.reduced_motion:
		if sequence: sequence.kill()
		if pose != Pose.READY: set_pose(Pose.READY)
		speed = 0.0
		bounce = 0.0
		elapsed = 0.0
	else:
		elapsed += delta
		var remaining := minf(delta,0.1)
		while remaining > 0.000001:
			var dt := minf(remaining,1.0/120.0)
			speed -= (410.0*bounce+9.5*speed)*dt
			bounce = clampf(bounce+speed*dt,-26.0,26.0)
			remaining -= dt
	material.set_shader_parameter("bounce",strength*(bounce+4.0*sin(4.2*elapsed)))
	material.set_shader_parameter("breath",8.0*sin(3.0*elapsed))
	material.set_shader_parameter("hair",hair*5.0*sin(3.1*elapsed))
	material.set_shader_parameter("drift",6.0*cloth*sin(2.3*elapsed))
