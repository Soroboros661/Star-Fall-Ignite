extends Node3D
var hero: CharacterBody3D
var camera: Camera3D
var status: Label
var touch := Vector2.ZERO
var beacon: MeshInstance3D
var activated := false

func box(parent: Node3D, pos: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = dimensions
	mesh.mesh = shape
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material_override = mat
	parent.add_child(mesh)
	mesh.position = pos
	return mesh

func _ready():
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#263b50")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.65
	add_child(env)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-55, -35, 0)
	box(self, Vector3(0,-0.25,0), Vector3(30,0.5,30), Color("#536b4c"))
	hero = CharacterBody3D.new()
	add_child(hero)
	box(hero, Vector3(0,0.9,0), Vector3(0.6,1.8,0.5), Color("#d6ad65"))
	beacon = box(self, Vector3(3,0.7,2), Vector3(0.7,1.4,0.7), Color.CYAN)
	box(self, Vector3(-5,1,-4), Vector3(6,2,3), Color("#727e90"))
	camera = Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 12
	camera.current = true
	var ui := CanvasLayer.new()
	add_child(ui)
	status = Label.new()
	ui.add_child(status)
	status.position = Vector2(24,24)
	status.text = "STAR FALL: IGNITE | Approach the cyan distress beacon"
	var controls := HBoxContainer.new()
	ui.add_child(controls)
	controls.position = Vector2(24,600)
	for pair in [["Left",Vector2(-1,0)],["Up",Vector2(0,-1)],["Down",Vector2(0,1)],["Right",Vector2(1,0)]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(100,80)
		controls.add_child(b)
		var direction: Vector2 = pair[1]
		b.button_down.connect(func(): touch = direction)
		b.button_up.connect(func(): touch = Vector2.ZERO)
	var interact := Button.new()
	interact.text = "Interact"
	interact.custom_minimum_size = Vector2(130,80)
	controls.add_child(interact)
	interact.pressed.connect(interaction)

func interaction():
	if hero.position.distance_to(Vector3(3,0,2)) < 2.0:
		activated = true
		status.text = "Beacon recovered. An unfamiliar signal leads toward Emberfall."

func _physics_process(delta):
	var d := touch
	d.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	d.y += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	if Input.get_connected_joypads().size() > 0:
		var pad := Input.get_connected_joypads()[0]
		d += Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X),Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		if Input.is_joy_button_pressed(pad, JOY_BUTTON_A): interaction()
	if Input.is_physical_key_pressed(KEY_SPACE): interaction()
	if d.length() > 0.18:
		d = d.limit_length()
		hero.position += Vector3(d.x+d.y,0,d.y-d.x) * delta * 3.0
	hero.position.x = clampf(hero.position.x,-14,14)
	hero.position.z = clampf(hero.position.z,-14,14)
	camera.position = hero.position + Vector3(8,10,8)
	camera.look_at(hero.position)
