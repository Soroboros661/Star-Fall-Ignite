extends Node2D
## A painted pose has a common anchor at the plane of the soles. The mesh follows
## the atlas gutters so the nearby weapon and cape tips never enter another pose.
const Astral = preload("res://scripts/astral_ui.gd")
const BASE = preload("res://art/sentinels.png")
const SWORD = preload("res://art/traveler_action.png")
const FOES = preload("res://art/foe_action.png")
const CHOIR = preload("res://art/company/choir.png")
const FERRY = preload("res://art/company/ferrymen.png")
const FRAMES := {
	"lighter":[FERRY,Vector2(225,873),0.455,[0,217,443,217,443,891,0,891]],
	"diver":[FERRY,Vector2(724,870),0.476,[445,120,991,120,991,886,445,886]],
	"admiral":[FERRY,Vector2(1268,873),0.508,[993,91,1536,91,1536,890,993,890]],
	"hound":[CHOIR,Vector2(283,808),0.43,[0,383,470,383,556,574,561,887,0,887]],
	"cantor":[CHOIR,Vector2(749,822),0.432,[463,58,970,58,970,891,561,891,556,574,473,380]],
	"keeper":[CHOIR,Vector2(1242,803),0.498,[972,5,1536,5,1536,890,972,890]],
	"ready":[BASE,Vector2(248,971),0.306,[0,0, 560,0, 560,312, 456,432, 456,600, 476,780, 476,1024, 0,1024]],
	"windup":[SWORD,Vector2(218,912),0.386,[0,0, 459,0, 459,580, 453,790, 432,936, 0,936]],
	"slash":[SWORD,Vector2(749,901),0.386,[460,103, 1058,103, 1068,940, 439,940, 454,790, 460,580]],
	"block":[SWORD,Vector2(1296,909),0.386,[1059,152, 1536,152, 1536,952, 1069,952]],
	"hunter":[BASE,Vector2(732,963),0.32,[560,0, 924,0, 948,440, 1026,620, 1026,1024, 476,1024, 476,780, 456,600, 456,432, 560,312]],
	"rush":[FOES,Vector2(331,788),0.42,[0,212, 561,212, 561,499, 644,535, 620,859, 0,859]],
	"scout":[FOES,Vector2(769,796),0.48,[562,172, 959,172, 959,875, 620,875, 645,535, 562,498]],
	"hook":[FOES,Vector2(1261,790),0.48,[960,188, 1536,188, 1536,858, 960,858]],
	"guardian":[BASE,Vector2(1240,904),0.39,[924,0, 1536,0, 1536,1024, 1026,1024, 1026,620, 948,440]]
}
const IDLE := {"Lamplighter":"lighter","Diver":"diver","Admiral":"admiral","Bone Hound":"hound","Cantor":"cantor","Bell Keeper":"keeper","Hunter":"hunter","Scout":"scout","Relay Guardian":"guardian"}
var id := ""
var frame := ""
var art := Polygon2D.new()
var guarded := false
var charged := false
var airborne := 0.0
var time := 0.0
var sequence: Tween

func setup(actor_name: String) -> void:
	id = actor_name
	art.material = ShaderMaterial.new()
	art.material.shader = preload("res://art/fighter.gdshader")
	add_child(art)
	set_frame(IDLE.get(id,"ready"))

func set_frame(next: String) -> void:
	if frame == next: return
	frame = next
	var data: Array = FRAMES[frame]
	art.texture = data[0]
	art.offset = -data[1]
	art.scale = Vector2.ONE*data[2]
	art.material.set_shader_parameter("cutout",1.0 if art.texture == SWORD else 0.0)
	var points := PackedVector2Array()
	for i in range(0,data[3].size(),2):
		points.append(Vector2(data[3][i],data[3][i+1]))
	art.polygon = points
	art.uv = points

func rest() -> void:
	airborne = 0.0
	set_frame("block" if guarded else IDLE.get(id,"ready"))

func guard(value: bool) -> void:
	if guarded == value: return
	guarded = value
	rest()

func act(action: String, kind := "") -> void:
	if sequence: sequence.kill()
	if Astral.reduced_motion or id in ["Relay Guardian","Bell Keeper","Bone Hound","Cantor"]: return
	if action == "Guard":
		set_frame("block")
		return
	if id not in ["Hunter","Scout","Traveler"]: return
	sequence = create_tween()
	if kind=="aegis":
		set_frame("block")
		sequence.tween_interval(0.39)
	elif id == "Traveler":
		set_frame("windup")
		sequence.tween_interval(0.157)
		sequence.tween_callback(set_frame.bind("slash"))
	elif id == "Hunter" or id == "Scout":
		sequence.tween_interval(0.08)
		sequence.tween_callback(set_frame.bind("rush" if id == "Hunter" else "hook"))
		sequence.tween_interval(0.077)
	sequence.tween_interval(0.186)
	sequence.tween_callback(rest)

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	if Astral.reduced_motion:
		art.position.y = 0
		art.modulate = Color.WHITE
		return
	time += delta
	art.position.y = -airborne
	if art.texture==FERRY or id in ["Relay Guardian","Cantor","Bell Keeper"]:
		art.modulate = Color.WHITE.lerp(Color(1.6,0.49,0.39),0.55+0.35*sin(time*9.0)) if charged else Color.WHITE
