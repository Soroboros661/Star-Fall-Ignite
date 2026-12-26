extends Sprite2D
const Astral = preload("res://scripts/astral_ui.gd")
const Combo = preload("res://scripts/nysera_combo.gd")
const IDLE = preload("res://art/nysera_stances.png")
const ACTIONS = preload("res://art/nysera_action.png")
enum Pose { READY, PUNCH, GUARD, COIL, LEAP, UPPERCUT }
const REGIONS := [
	Rect2(0,0,470,1024),Rect2(470,0,600,1024),Rect2(1070,0,466,1024),
	Rect2(0,0,474,1024),Rect2(474,0,560,1024),Rect2(1034,0,502,1024)
]
const CENTERS := [
	Vector2(275,315),Vector2(737,310),Vector2(1318,334),
	Vector2(289,443),Vector2(876,392),Vector2(1309,315)
]
const ANCHORS := [
	Vector2(235,987),Vector2(275,987),Vector2(225,987),
	Vector2(249,949),Vector2(297,915),Vector2(242,951)
]
var pose := -1
var elapsed := 0.0
var bounce := 0.0
var speed := 0.0
var strength := 1.0
var hair := 1.0
var cloth := 1.0
var sequence: Tween
var guarding := false
var airborne := 0.0:
	set(height):
		airborne = height
		if pose >= 0: offset.y = -ANCHORS[pose].y-airborne/scale.y

func _ready() -> void:
	texture = IDLE
	region_enabled = true
	region_filter_clip_enabled = true
	centered = false
	scale = Vector2.ONE*0.303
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
	texture = ACTIONS if pose >= Pose.COIL else IDLE
	region_rect = REGIONS[pose]
	offset = -ANCHORS[pose]-Vector2(0,airborne/scale.y)
	material.set_shader_parameter("center",CENTERS[pose])
	if impulse != 0.0: speed = clampf(impulse,-820,820)

func guard(enabled: bool) -> void:
	if guarding == enabled: return
	guarding = enabled
	if not enabled and pose == Pose.GUARD: set_pose(Pose.READY,420.0)

func finish() -> void:
	airborne = 0.0
	if not guarding: set_pose(Pose.READY,570.0)

func act(action: String, kind := "") -> void:
	if sequence: sequence.kill()
	airborne = 0.0
	set_pose(Pose.READY)
	if Astral.reduced_motion: return
	sequence = create_tween()
	if action == "Guard":
		set_pose(Pose.GUARD,610.0)
		sequence.tween_interval(0.82)
	elif kind in ["charge","chain"]:
		set_pose(Pose.GUARD,430.0)
		sequence.tween_interval(0.12)
		sequence.tween_callback(set_pose.bind(Pose.PUNCH if kind=="chain" else Pose.READY,-360.0))
		sequence.tween_interval(0.30)
	elif kind=="flurry":
		for i in 3:
			set_flurry_pose(sequence,0.23 if i==0 else 0.115)
		sequence.tween_interval(0.158)
	elif action == "Attack":
		set_pose(Pose.GUARD,430.0)
		sequence.tween_interval(0.06)
		sequence.tween_callback(set_pose.bind(Pose.COIL,640.0))
		sequence.tween_interval(0.09)
		sequence.tween_callback(set_pose.bind(Pose.LEAP,-690.0))
		sequence.tween_method(func(t: float): airborne = -Combo.root_motion(t).y*233.0,0.15,0.45,0.30)
		sequence.tween_callback(set_pose.bind(Pose.COIL,785.0))
		sequence.tween_interval(Combo.RIGHT_HIT-0.50)
		sequence.tween_callback(set_pose.bind(Pose.PUNCH,-790.0))
		sequence.tween_interval(0.13)
		sequence.tween_callback(set_pose.bind(Pose.GUARD,520.0))
		sequence.tween_interval(0.08)
		sequence.tween_callback(set_pose.bind(Pose.PUNCH,-810.0))
		sequence.tween_interval(0.13)
		sequence.tween_callback(set_pose.bind(Pose.GUARD,580.0))
		sequence.tween_method(func(t: float): airborne = sin(PI*t)*33.0,0.0,1.0,0.30)
		sequence.tween_callback(set_pose.bind(Pose.COIL,680.0))
		sequence.tween_interval(0.06)
	else:
		set_pose(Pose.COIL,650.0)
		sequence.tween_interval(0.09)
		sequence.tween_callback(set_pose.bind(Pose.LEAP,-640.0))
		sequence.tween_method(func(t: float): airborne = sin(PI*t)*24.0,0.0,1.0,0.095)
		sequence.tween_callback(set_pose.bind(Pose.UPPERCUT,-820.0))
		sequence.tween_interval(0.15)
		sequence.tween_callback(set_pose.bind(Pose.GUARD,600.0))
		sequence.tween_interval(0.10)
	sequence.tween_callback(finish)

func set_flurry_pose(track: Tween, beat: float) -> void:
	track.tween_callback(set_pose.bind(Pose.GUARD,440.0))
	track.tween_interval(beat-0.054)
	track.tween_callback(set_pose.bind(Pose.PUNCH,-640.0))
	track.tween_interval(0.054)

func _process(delta: float) -> void:
	if Astral.reduced_motion:
		if sequence: sequence.kill()
		airborne = 0.0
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
