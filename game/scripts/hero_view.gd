extends Control
## Full-height portrait with the feet fixed at the bottom of the stage. The
## original Nysera illustration is sampled intact, at its native aspect ratio.
const Art = preload("res://scripts/illustration.gd")
const ExpressionTrack = preload("res://scripts/expression.gd")
var performance := ExpressionTrack.new()
const Astral = preload("res://scripts/astral_ui.gd")
const Stance = preload("res://scripts/stance.gd")
const Company = preload("res://scripts/company.gd")
const Relic = preload("res://scripts/relic_art.gd")
var right := Sprite2D.new()
var left := Sprite2D.new()
var glove := Sprite2D.new()
var fingers := Sprite2D.new()
var palms: Array[Sprite2D] = []
var look := -1
var gear := {}
const RESIDENTS = preload("res://art/fields/residents.png")
const TOWNSFOLK := {"mira":Rect2(737,0,517,1254),"courier":Rect2(0,0,502,1254)}
var shared_stage := false
const ART := {
	"luma":preload("res://art/company/luma.png"),
	"kesh":preload("res://art/company/kesh.png"),
	"branna":preload("res://art/company/branna.png"),
	"pip":preload("res://art/company/pip.png"),
	"rue":preload("res://art/company/rue.png"),
	"veyra":preload("res://art/company/veyra.png"),
	"oriel":preload("res://art/company/oriel.png"),
	"nysera":preload("res://art/nysera/0_neutral_full.png"),
	"traveler":preload("res://art/company/traveler.png"),
	"kaia":preload("res://art/company/kaia.png"),
	"liora":preload("res://art/company/liora.png"),
	"selene":preload("res://art/company/selene.png")
}
const FACES := {
	"luma":Rect2(366,0,331,331),"kesh":Rect2(359,2,366,366),
	"branna":Rect2(398,2,318,318),"pip":Rect2(287,0,350,350),"rue":Rect2(373,0,302,302),
	"veyra":Rect2(349,7,326,326),"oriel":Rect2(339,0,323,323),
	"traveler":Rect2(375,6,293,293),"nysera":Rect2(345,16,315,315),
	"kaia":Rect2(360,0,300,300),"selene":Rect2(347,6,310,310),"liora":Rect2(356,4,306,306)
}
# Two local centers per drawing. The same spring drives both.
const CENTERS := {
	"luma":[Vector2(0.578,0.244),Vector2(0.656,0.285),Vector2(0.627,0.285),Vector2(0.587,0.288)],
	"kesh":[Vector2(0.580,0.266),Vector2(0.650,0.287),Vector2(0.615,0.284),Vector2(0.556,0.289)],
	"branna":[Vector2(0.57,0.237),Vector2(0.683,0.273),Vector2(0.6,0.252),Vector2(0.562,0.279)],
	"pip":[Vector2(0.544,0.268),Vector2(0.649,0.298),Vector2(0.599,0.292),Vector2(0.584,0.293)],
	"rue":[Vector2(0.557,0.243),Vector2(0.566,0.27),Vector2(0.553,0.268),Vector2(0.541,0.28)],
	"veyra":[Vector2(0.582,0.236),Vector2(0.643,0.274),Vector2(0.585,0.272),Vector2(0.56,0.277)],
	"oriel":[Vector2(0.566,0.213),Vector2(0.637,0.264),Vector2(0.587,0.26),Vector2(0.572,0.269)],
	"kaia":[Vector2(0.57,0.249),Vector2(0.646,0.271),Vector2(0.59,0.285),Vector2(0.477,0.276)],
	"nysera":[Vector2(0.55,0.235),Vector2(0.58,0.273),Vector2(0.532,0.285),Vector2(0.524,0.285)],
	"liora":[Vector2(0.528,0.233),Vector2(0.615,0.269),Vector2(0.555,0.28),Vector2(0.485,0.277)],
	"selene":[Vector2(0.543,0.244),Vector2(0.617,0.269),Vector2(0.57,0.277),Vector2(0.52,0.28)]
}
# Feet measured on each source image, including the transparent bottom margin.
const SOLES := {
	"luma":[1530,1011,1013,1011],"kesh":[1518,1003,1003,1003],
	"branna":[1522,1010,1012,1010],"pip":[1527,1009,1010,1010],"rue":[1531,1016,1015,1012],
	"traveler":[1512,985,984,983],"nysera":[1526,1002,1002,1000],
	"kaia":[1525,1005,1004,1003],"liora":[1524,1003,1002,1000],
	"selene":[1526,993,993,992],"veyra":[1525,1005,1002,1001],
	"oriel":[1473,1002,1002,1001]
}
var id := ""
var figure := Sprite2D.new()
var shadow := Node2D.new()
var elapsed := 0.0
var motion := Vector3.ONE
var impulse := 0.0
var bounce := 0.0
var entry: Tween
var ground := Vector2.ZERO
var factor := 1.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shadow)
	shadow.draw.connect(func():
		shadow.draw_set_transform(Vector2.ZERO,0,Vector2(1.0,0.165))
		for i in range(6): shadow.draw_circle(Vector2.ZERO,125-i*11,Color("#04071326")))
	add_child(figure)
	figure.add_child(right)
	figure.add_child(left)
	figure.add_child(glove)
	figure.add_child(fingers)
	fingers.material = ShaderMaterial.new()
	fingers.material.shader = preload("res://art/company/fingers.gdshader")
	figure.centered = false
	figure.material = ShaderMaterial.new()
	figure.material.shader = preload("res://art/company/breath.gdshader")
	var cfg := ConfigFile.new()
	if cfg.load("user://nysera_motion.cfg") == OK:
		motion = Vector3(Stance.intensity(cfg,"hair"),Stance.intensity(cfg,"torso"),Stance.intensity(cfg,"cloth"))
	resized.connect(place)

static func thumbnail(hero: String) -> AtlasTexture:
	var region: Rect2 = FACES[hero]
	if Art.cel:
		var points: Array = Art.INK[hero]
		region = Rect2(Vector2((points[0]+points[2])/2.-154,maxf(0.,points[1]-162)),Vector2(313,313))
	return Astral.region(Art.picture(hero,ART[hero]),region)

func show_hero(hero: String, worn := {}) -> void:
	id = hero
	gear = worn.duplicate()
	look = Relic.look(worn)
	var resident := TOWNSFOLK.has(hero)
	figure.texture = Art.picture(hero,RESIDENTS if resident else (ART[id] if look < 0 else Relic.LOOKS[id]),look)
	performance.attach(figure.material,id,Art.landmarks(id,look),Company.TEMPO.get(id,1.0))
	figure.region_enabled = resident or look >= 0
	figure.region_filter_clip_enabled = true
	var bounds := Vector4(0,0,1,1)
	var center: Vector2 = CENTERS[id][look+1] if CENTERS.has(id) else Vector2(0.52,0.27)
	if resident:
		figure.region_rect = Art.RESIDENTS[id] if Art.cel else TOWNSFOLK[id]
		bounds = Vector4(figure.region_rect.position.x/1254.,0,figure.region_rect.end.x/1254.,1)
		center = Vector2(0.649,0.262) if id=="mira" else Vector2(0.592,0.26)
		if Art.cel: center = Vector2(0.58,0.233) if id=="mira" else Vector2(0.651,0.234)
	elif look >= 0:
		var cuts := [0,512,1024,1536]
		figure.region_rect = Rect2(cuts[look],0,cuts[look+1]-cuts[look],1024)
		bounds = Vector4(cuts[look]/1536.,0,cuts[look+1]/1536.,1)
	if not resident and Art.use_ink(id,look):
		center = Art.SIGNATURE[id][1]/figure.texture.get_size() if look<0 else Art.COSTUMES[id][look][1]/Vector2(512,1024)
	figure.material.set_shader_parameter("lobes",Vector3(0.106,0.141,0.065) if look>=0 else Vector3(0.078,0.109,0.065))
	if resident: figure.material.set_shader_parameter("lobes",Vector3(0.09,0.128,0.063))
	figure.material.set_shader_parameter("bounds",bounds)
	figure.material.set_shader_parameter("center",center)
	Relic.surface(figure.material,worn,true)
	place()
	if entry: entry.kill()
	figure.modulate.a = 1.0
	if not Astral.reduced_motion:
		impulse = 0.16
		entry = create_tween()
		entry.tween_property(figure,"modulate:a",1.0,0.24).from(0.12)
		# Containers may finish sizing during the reveal. Follow the current floor.
		entry.parallel().tween_method(func(dx: float): figure.position.x = ground.x+dx,-19.0,0.0,0.31).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func place() -> void:
	if id == "": return
	var source := figure.region_rect.size if figure.region_enabled else figure.texture.get_size()
	factor = minf(size.x/source.x,(size.y-10)/source.y)
	var sole: float = SOLES[id][look+1] if SOLES.has(id) else source.y
	if Art.use_ink(id,look) and Art.SIGNATURE.has(id):
		sole = Art.SIGNATURE[id][0] if look<0 else Art.COSTUMES[id][look][0]
	if shared_stage:
		# Account for different headroom and heel padding in signature and
		# costume art. Keep the tallest horns inside the dialogue viewport.
		# Keep one height scale for every costume, regardless of atlas aspect.
		var stage_height := minf(size.x*1.43,size.y-18.0)
		factor = stage_height*Company.STATURE.get(id,1.0)/(Company.TALLEST*sole)
	ground = Vector2(size.x/2.0,size.y-12.0)
	shadow.position = ground
	ground.y += (source.y-sole)*factor
	shadow.scale = Vector2.ONE*(size.y/570.0)
	figure.position = ground
	figure.offset = -source*Vector2(0.5,1.0)
	figure.scale = Vector2.ONE*factor
	if TOWNSFOLK.has(id):
		palms.clear()
		for part in [right,left,glove,fingers]: part.hide()
		return
	var weapon: String = gear.get("main_hand","")
	var kind: String = Relic.Gear.library().get(weapon,{}).get("type","")
	var paired := kind=="fists"
	Relic.position_hand(right,weapon,id,source,look,true)
	Relic.position_hand(left,gear.get("off_hand",""),id,source,look,false,paired)
	Relic.position_hand(glove,weapon if paired else "",id,source,look,false)
	if shared_stage and kind in ["spear","staff","bow"]:
		# Keep long weapons at the speaker’s side, clear of both faces.
		right.rotation = -0.56
	fingers.visible = weapon!="" and not paired
	if fingers.visible:
		var patch := Vector2(35,43) if look<0 else Vector2(21,26)
		var grip := Relic.palm(id,look,true)
		var region := Rect2(grip+Vector2(maxi(0,look)*512,0)-patch*0.5,patch)
		fingers.texture = Astral.region(figure.texture,region)
		fingers.position = right.position
		fingers.material.set_shader_parameter("extent",patch)
	palms.clear()
	for piece in [right,glove,left,fingers]:
		if piece.visible:
			piece.set_meta("anchor",piece.position)
			palms.append(piece)

func speak(text := "") -> void:
	performance.speak(text)
	if not Astral.reduced_motion: impulse = 0.23

func _process(delta: float) -> void:
	if id == "" or not is_visible_in_tree(): return
	performance.advance(delta)
	if Astral.reduced_motion:
		elapsed = 0.0
		bounce = 0.0
		impulse = 0.0
	else:
		elapsed += delta*Company.TEMPO.get(id,1.0)
		var remain := minf(delta,0.1)
		while remain > 0.000001:
			var dt := minf(remain,1./120.)
			impulse -= (320.0*bounce+9.0*impulse)*dt
			bounce = clampf(bounce+impulse*dt,-0.017,0.017)
			remain -= dt
	var mat := figure.material as ShaderMaterial
	var lift := 0.0038*sin(2.35*elapsed)
	mat.set_shader_parameter("lift",lift)
	var h := figure.region_rect.size.y if figure.region_enabled else float(figure.texture.get_height())
	for item in palms:
		var anchor: Vector2 = item.get_meta("anchor")
		item.position = anchor+Vector2(0.34,1.0)*lift*h*(1.0-smoothstep(0.18,0.72,1.0+anchor.y/h))
	mat.set_shader_parameter("bounce",0.0 if id=="traveler" else motion.y*(bounce+0.0018*sin(3.7*elapsed)))
	mat.set_shader_parameter("sway",0.0055*motion.x*sin(2.1*elapsed))
	mat.set_shader_parameter("drift",motion.z*(0.006*sin(1.55*elapsed)+0.003*sin(2.7*elapsed)))
