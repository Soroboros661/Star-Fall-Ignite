extends Node3D
## Artwork coordinates are shared by the camera, walkable boundaries, touch targets
## and the NPCs. The Traveler moves on the XZ plane, one world unit per meter.
const Astral = preload("res://scripts/astral_ui.gd")
enum Zone { IMPACT, VILLAGE, HOME }
const BACKDROPS := [
	preload("res://art/fields/impact.png"),
	preload("res://art/fields/emberfall.png"),
	preload("res://art/fields/hearth.png")
]
const Art = preload("res://scripts/illustration.gd")
const ExpressionTrack = preload("res://scripts/expression.gd")
var locals := {}
var voices := {}
const RESIDENTS = preload("res://art/fields/residents.png")
const NYSERA = preload("res://art/nysera/0_neutral_full.png")
const ENEMIES = preload("res://art/sentinels.png")
const VIEW := Vector2(1280,720)
const CENTER := Vector2(793,496)
const RIGHT := Vector3(0.70710678,0,-0.70710678)
const FORWARD := Vector3(0.70710678,0,0.70710678)
const DEPTH := 0.64
const NAMES := ["Starfall Pass", "Emberfall", "Hearth Cottage"]
# Convex paths make any two accessible points reachable with a straight walk.
const LIMITS := [
	[84,556, 390,452, 856,324, 1140,277, 1435,380, 1466,504, 1306,612,
	 840,792, 601,838, 355,795, 137,673],
	[128,414, 310,347, 810,332, 1192,337, 1462,414, 1353,603, 1129,745,
	 851,797, 478,767, 215,637],
	[208,544, 495,386, 999,372, 1269,451, 1240,634, 981,854, 580,849, 268,661]
]
const POINTS := {
	"beacon": Vector2(798,517), "stranger": Vector2(1250,396), "engine": Vector2(444,456),
	"courier": Vector2(579,420), "gate": Vector2(271,378), "market": Vector2(1295,421),
	"cottage": Vector2(890,355), "companion": Vector2(968,621), "garden": Vector2(426,636),
	"bed": Vector2(353,515), "hearth": Vector2(1116,452), "door": Vector2(785,827)
}
const SPAWN := [Vector2(299,612), Vector2(753,571), Vector2(777,665)]
const SCALE := [76.0,76.0,122.0]
const HEIGHT := [610.0,705.0,770.0]

var zone := Zone.IMPACT
var camera := Camera3D.new()
var plate := Sprite3D.new()
var actors := Node3D.new()
var nysera: Sprite3D
var guardian: Sprite3D
var bounds: PackedVector2Array
var pan := CENTER
var meters: float
var ratio: float
var age := 0.0
var shadow_texture: GradientTexture2D
var garden := Node3D.new()
var last_plots: Array = []

func _ready() -> void:
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	camera.position = FORWARD * sqrt(1.0 - DEPTH*DEPTH) + Vector3.UP * DEPTH
	camera.look_at(Vector3.ZERO)
	add_child(plate)
	plate.basis = camera.basis
	plate.position = -camera.basis.z * 24.0
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.transparent = false
	plate.shaded = false
	plate.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	add_child(actors)
	add_child(garden)
	shadow_texture = GradientTexture2D.new()
	shadow_texture.fill = GradientTexture2D.FILL_RADIAL
	shadow_texture.fill_from = Vector2(0.5,0.5)
	shadow_texture.fill_to = Vector2(1.0,0.5)
	shadow_texture.gradient = Gradient.new()
	shadow_texture.gradient.colors = PackedColorArray([Color("#090619e0"),Color("#09061900")])
	set_zone(Zone.IMPACT)

func ground(p: Vector2) -> Vector3:
	var offset := (p - CENTER)/meters
	return RIGHT * offset.x + FORWARD * offset.y/DEPTH

func point(id: String) -> Vector3:
	return ground(POINTS[id])

func pixels(pos: Vector3) -> Vector2:
	return CENTER + Vector2(pos.dot(RIGHT),pos.dot(FORWARD)*DEPTH)*meters

func screen(p: Vector2) -> Vector2:
	return (p-pan)*ratio + VIEW*0.5

func from_screen(pos: Vector2) -> Vector3:
	return limit(ground((pos - VIEW*0.5)/ratio + pan))

func limit(pos: Vector3) -> Vector3:
	var p := pixels(pos)
	if Geometry2D.is_point_in_polygon(p,bounds): return pos
	var nearest := bounds[0]
	for i in range(bounds.size()):
		var candidate := Geometry2D.get_closest_point_to_segment(p,bounds[i-1],bounds[i])
		if candidate.distance_squared_to(p) < nearest.distance_squared_to(p):
			nearest = candidate
	return ground(nearest)

func follow(pos: Vector3) -> void:
	var half := VIEW * 0.5 / ratio
	var edge := CENTER*2.0 - half - Vector2(2,2)
	pan = (pixels(pos) - Vector2(0,95 if zone == Zone.VILLAGE else 55)).clamp(half+Vector2(2,2),edge)
	camera.position = ground(pan) + camera.basis.z*26.0

func shadow(parent: Node3D, width: float) -> Sprite3D:
	var ellipse := Sprite3D.new()
	ellipse.texture = shadow_texture
	ellipse.pixel_size = width/float(shadow_texture.get_width())
	ellipse.rotation.x = -PI/2
	ellipse.position.y = 0.005
	ellipse.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ellipse)
	return ellipse

func character(at: String, texture: Texture2D, rect: Rect2, height: float) -> Sprite3D:
	var actor := Sprite3D.new()
	actor.texture = texture
	actor.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	actor.region_enabled = true
	actor.region_rect = rect
	actor.pixel_size = height/rect.size.y
	actor.offset.y = rect.size.y * 0.48
	actor.position = point(at)
	actor.basis = camera.basis
	actor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.render_priority = 2
	actors.add_child(actor)
	var shade := shadow(actor,height*0.78)
	shade.basis = actor.basis.inverse()*Basis(Vector3.RIGHT,-PI/2)
	return actor

func refresh_art() -> void:
	for id in locals:
		var actor: Sprite3D = locals[id]
		actor.texture = Art.picture(id,NYSERA if id=="nysera" else RESIDENTS)
		if id!="nysera":
			actor.region_rect = Art.RESIDENTS[id] if Art.cel else (Rect2(737,0,517,1254) if id=="mira" else Rect2(0,0,502,1254))
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://art/field_actor.gdshader")
		mat.set_shader_parameter("painting",actor.texture)
		mat.set_shader_parameter("unit",Vector2.ONE/actor.texture.get_size())
		mat.render_priority = 2
		actor.material_override = mat
		voices[id] = ExpressionTrack.new()
		voices[id].attach(mat,id,Art.landmarks(id))

func speak(id: String, text: String) -> void:
	if voices.has(id): voices[id].speak(text)

func set_zone(next: Zone) -> void:
	zone = next
	meters = SCALE[zone]
	ratio = VIEW.y/HEIGHT[zone]
	camera.size = HEIGHT[zone]/meters
	plate.texture = BACKDROPS[zone]
	plate.pixel_size = 1.0/meters
	var outline := PackedVector2Array()
	for i in range(0,LIMITS[zone].size(),2):
		outline.append(Vector2(LIMITS[zone][i],LIMITS[zone][i+1]))
	bounds = Geometry2D.convex_hull(outline)
	bounds.remove_at(bounds.size()-1)
	for child in actors.get_children():
		child.hide()
		child.queue_free()
	locals.clear()
	voices.clear()
	nysera = null
	guardian = null
	garden.visible = zone == Zone.VILLAGE
	if zone != Zone.HOME:
		nysera = character("companion" if zone == Zone.VILLAGE else "stranger",NYSERA,Rect2(0,0,1024,1536),1.52)
		locals.nysera = nysera
	if zone == Zone.VILLAGE:
		locals.courier = character("courier",RESIDENTS,Rect2(0,0,502,1254),1.52)
		locals.mira = character("market",RESIDENTS,Rect2(737,0,517,1254),1.49)
		guardian = character("gate",ENEMIES,Rect2(1026,0,510,936),1.84)
		guardian.offset.y = 560
	refresh_art()
	follow(ground(SPAWN[zone]))

func _process(delta: float) -> void:
	for id in voices:
		if locals[id].visible: voices[id].advance(delta)
	if guardian and guardian.visible:
		age += delta
		guardian.offset.y = 560 if Astral.reduced_motion else 560+sin(age*2.4)*22.0
