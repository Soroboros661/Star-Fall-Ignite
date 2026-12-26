extends Node2D
## Rigid equipment is a separate sprite. The weapon pivots around the grip
## of each painted key pose, which is independent of the ankle anchor.
const Astral = preload("res://scripts/astral_ui.gd")
const Art = preload("res://scripts/relic_art.gd")
const Gear = preload("res://scripts/armory.gd")
const Company = preload("res://scripts/company.gd")
const Motion = preload("res://scripts/combat_motion.gd")
const Stance = preload("res://scripts/stance.gd")
const ORIGINAL := {
	"branna":preload("res://art/company/branna_plain.png"),
	"pip":preload("res://art/company/pip_plain.png"),
	"rue":preload("res://art/company/rue_plain.png"),
	"veyra":preload("res://art/company/veyra_plain.png"),
	"oriel":preload("res://art/company/oriel_plain.png"),
	"traveler":preload("res://art/company/traveler_plain.png"),
	"nysera":preload("res://art/nysera_stances.png"),
	"kaia":preload("res://art/company/kaia_plain.png"),
	"liora":preload("res://art/company/liora_plain.png"),
	"selene":preload("res://art/company/selene_plain.png")
}
const ATLAS := {
	"branna":preload("res://art/company/branna_combat.png"),
	"pip":preload("res://art/company/pip_combat.png"),
	"rue":preload("res://art/company/rue_combat.png"),
	"veyra":preload("res://art/company/veyra_combat.png"),
	"oriel":preload("res://art/company/oriel_combat.png"),
	"traveler":preload("res://art/company/traveler_combat.png"),
	"nysera":preload("res://art/company/nysera_combat.png"),
	"kaia":preload("res://art/company/kaia_combat.png"),
	"liora":preload("res://art/company/liora_combat.png"),
	"selene":preload("res://art/company/selene_combat.png")
}
# Normal and costume frames have different hand anchors and gutters.
const GRIPS := {
	"branna":[Vector2(332,197),Vector2(1017,204),Vector2(1403,180)],
	"pip":[Vector2(321,225),Vector2(1035,206),Vector2(1396,195)],
	"rue":[Vector2(317,203),Vector2(1055,192),Vector2(1401,169)],
	"veyra":[Vector2(340,217),Vector2(1014,205),Vector2(1384,179)],
	"oriel":[Vector2(341,198),Vector2(1006,208),Vector2(1372,171)],
	"traveler":[Vector2(346,208),Vector2(1030,205),Vector2(1389,168)],
	"nysera":[Vector2(364,244),Vector2(1018,235),Vector2(1400,221)],
	"kaia":[Vector2(359,228),Vector2(1048,218),Vector2(1398,190)],
	"selene":[Vector2(362,215),Vector2(1019,226),Vector2(1384,186)],
	"liora":[Vector2(345,209),Vector2(1035,201),Vector2(1385,174)]
}
const SUPPORT := {
	"branna":[Vector2(218,252),Vector2(662,274),Vector2(1311,211)],
	"pip":[Vector2(205,240),Vector2(656,292),Vector2(1279,234)],
	"rue":[Vector2(212,242),Vector2(666,280),Vector2(1306,196)],
	"veyra":[Vector2(210,269),Vector2(644,289),Vector2(1280,210)],
	"oriel":[Vector2(224,245),Vector2(638,305),Vector2(1267,206)],
	"traveler":[Vector2(192,288),Vector2(644,290),Vector2(1337,248)],
	"nysera":[Vector2(192,306),Vector2(649,311),Vector2(1334,287)],
	"kaia":[Vector2(201,284),Vector2(654,290),Vector2(1347,265)],
	"selene":[Vector2(191,296),Vector2(633,309),Vector2(1315,254)],
	"liora":[Vector2(193,283),Vector2(640,281),Vector2(1336,242)]
}
# Last solid sole pixel, measured independently per pose and outfit.
const SOLES := {
	"branna":[986,987,987,500,500,501,997,996,996,1522,1523,1522],
	"pip":[1010,1010,1010,504,504,504,1019,1019,1019,1532,1532,1533],
	"rue":[1006,1005,1007,504,504,504,1017,1017,1017,1530,1531,1530],
	"veyra":[987,987,988,500,499,500,999,996,996,1518,1518,1519],
	"oriel":[966,967,968,497,496,496,996,995,995,1519,1520,1520],
	"traveler":[987,986,987,491,490,489,991,991,991,1526,1527,1526],
	"nysera":[984,987,986,497,496,498,998,996,994,1520,1519,1519],
	"kaia":[986,985,987,494,493,494,1001,999,1001,1527,1527,1527],
	"selene":[978,978,978,498,497,498,998,996,996,1518,1518,1518],
	"liora":[990,990,990,498,499,499,991,994,995,1527,1527,1528]
}
const GUTTERS := {
	"branna":[[435,0,435,1024],[1055,0,1055,1024]],
	"pip":[[443,0,443,1024],[1076,0,1076,1024]],
	"rue":[[460,0,460,718,407,895,407,1024],[1091,0,1091,286,1032,581,1032,1024]],
	"veyra":[[470,0,470,1024],[1045,0,1045,1024]],
	"oriel":[[425,0,425,395,431,726,464,906,464,1024],[1050,0,1050,272,986,440,1001,772,1045,954,1045,1024]],
	"traveler":[[404,0,404,435,432,610,432,806,491,893,491,1024],[1071,0,1071,233,975,351,994,773,1086,972,1086,1024]],
	"nysera":[[470,0,470,1024],[1070,0,1070,1024]],
	"kaia":[[459,0,459,805,504,935,504,1024],[1090,0,1090,259,1013,502,1013,777,1084,946,1084,1024]],
	"liora":[[413,0,413,747,488,941,488,1024],[1095,0,1095,272,964,499,993,767,1085,931,1085,1024]],
	"selene":[[432,0,432,825,486,952,486,1024],[1064,0,1064,270,978,507,978,778,1038,962,1038,1024]]
}
# Costume poses have their own main and secondary grips, in atlas pixels.
const COSTUME_HANDS := {
	"branna":[Vector4(230,126,155,160),Vector4(654,128,477,176),Vector4(904,116,877,124),
		Vector4(231,609,156,646),Vector4(658,609,473,663),Vector4(923,595,907,617),
		Vector4(229,1122,162,1153),Vector4(662,1116,460,1171),Vector4(922,1108,905,1137)],
	"pip":[Vector4(221,110,151,136),Vector4(645,114,455,157),Vector4(908,108,887,125),
		Vector4(224,603,155,635),Vector4(657,610,459,656),Vector4(918,602,892,626),
		Vector4(221,1133,148,1166),Vector4(652,1131,447,1188),Vector4(925,1125,900,1145)],
	"rue":[Vector4(217,119,138,145),Vector4(646,124,455,160),Vector4(902,116,879,146),
		Vector4(215,598,140,621),Vector4(644,605,455,641),Vector4(904,588,884,609),
		Vector4(219,1141,134,1152),Vector4(645,1126,439,1185),Vector4(916,1127,886,1143)]
}
const ANCHORS := [Vector2(235,985),Vector2(760,985),Vector2(1285,985)]
const DRESSED := [Vector2(155,493),Vector2(506,493),Vector2(862,493)]
const LENGTH := {"bow":178.0,"staff":199.0,"spear":232.0,"axe":136.0,"dagger":73.0,"sword":139.0,"greatsword":168.0,"fists":38.0}
const POISE := {"bow":0.07,"staff":0.05,"spear":0.41,"axe":0.43,"dagger":0.69,"sword":0.38,"greatsword":0.32,"fists":0.72}
var id := ""
var weapon := ""
var worn := {}
var look := -1
var pose := -1
var guarded := false
var airborne := 0.0
var speed := 0.0
var time := 0.0
var offset_y := 0.0
var art := Polygon2D.new()
var grip := Sprite2D.new()
var side := Sprite2D.new()
var glove := Sprite2D.new()
var sequence: Tween
var form := ""
var nock := 0.0
var string := Node2D.new()
var motion := Vector3.ONE

static func needed(unit: Dictionary) -> bool:
	if not unit.has("id") or not Company.HEROES.has(unit.id): return false
	if unit.id in ["veyra","oriel","branna","pip","rue"]: return true
	var worn_: Dictionary = unit.get("worn",{})
	if not worn_.is_empty() and (Art.look(worn_)>=0 or worn_.has("off_hand") or worn_.has("leggings") or worn_.has("feet") or worn_.has("chest")): return true
	if worn_.has("main_hand") and worn_.main_hand not in ["survival_blade","hunter_blade","starblade"]: return true
	return unit.get("weapon","") != Company.HEROES[unit.id].weapon

func setup(member: Dictionary) -> void:
	id = member.id
	weapon = member.weapon
	worn = member.get("worn",{})
	look = Art.look(worn)
	add_child(art)
	add_child(side)
	add_child(glove)
	add_child(grip)
	add_child(string)
	string.draw.connect(draw_bowstring)
	art.texture = ORIGINAL[id] if look<0 else ATLAS[id]
	art.material = ShaderMaterial.new()
	art.material.shader = preload("res://art/company/breath.gdshader")
	if look>=0 and id in ["traveler","kaia"]:
		art.material.set_shader_parameter("matte",0.917)
	Art.surface(art.material,worn,true)
	var cfg := ConfigFile.new()
	if cfg.load("user://nysera_motion.cfg") == OK:
		motion = Vector3(Stance.intensity(cfg,"hair"),Stance.intensity(cfg,"torso"),Stance.intensity(cfg,"cloth"))
	grip.texture = Art.glyph("main_hand",worn.main_hand) if worn.has("main_hand") else Art.cell(Art.BLADES,Gear.WEAPONS.find(weapon))
	grip.scale = Vector2.ONE*LENGTH[weapon]/grip.texture.get_height()
	if worn.get("main_hand","")=="f6": grip.scale.x *= 0.58
	var anchor := 0.81
	if weapon in ["staff","bow","spear"]: anchor = 0.51
	if weapon=="fists": anchor = 0.32
	grip.offset = Vector2(0,(0.5-anchor)*grip.texture.get_height())
	grip.flip_h = weapon=="bow"
	grip.visible = weapon!="fists" or worn.has("main_hand")
	if worn.has("main_hand"): grip.modulate = Color.WHITE.lerp(Art.shade(worn.main_hand),0.34)
	grip.rotation = POISE[weapon]
	glove.visible = grip.visible and weapon=="fists"
	if glove.visible:
		glove.texture = grip.texture
		glove.scale = grip.scale
		glove.modulate = grip.modulate
		glove.offset = grip.offset
		glove.flip_h = true
	side.visible = worn.has("off_hand")
	if side.visible:
		side.texture = Art.glyph("off_hand",worn.off_hand)
		side.scale = Vector2.ONE*(77.0 if Gear.library()[worn.off_hand].type=="shield" else 46.0)/side.texture.get_height()
		side.modulate = Color.WHITE.lerp(Art.shade(worn.off_hand),0.26)
	rest()

func set_pose(next: int, impulse := 0.0) -> void:
	pose = next
	speed = impulse
	var points := PackedVector2Array()
	var anchor: Vector2
	var palm: Vector2
	var other: Vector2
	var span: Rect2
	var height: float = 294.0*Company.STATURE[id]
	if look < 0:
		var left: Array = [0,0,0,1024] if next==0 else GUTTERS[id][next-1]
		var right: Array = [1536,0,1536,1024] if next==2 else GUTTERS[id][next]
		for i in range(left.size()-2,-1,-2): points.append(Vector2(left[i],left[i+1]))
		for i in range(0,right.size(),2): points.append(Vector2(right[i],right[i+1]))
		anchor = ANCHORS[next]
		palm = GRIPS[id][next]
		other = SUPPORT[id][next]
		span = Rect2(Vector2(anchor.x-255,0),Vector2(510,1024))
		art.scale = Vector2.ONE*height/933.0
	else:
		var x := [0,286,694,1024]
		var y := [0,506,1006,1536]
		if id=="liora": x[2] = 698
		if id in ["pip","rue"]: y = [0,511,1023,1536]
		if id=="branna": x[1] = 310
		var top := Vector2(x[next],y[look])
		var end := Vector2(x[next+1],y[look+1])
		span = Rect2(top,end-top)
		points = PackedVector2Array([top,Vector2(end.x,top.y),end,Vector2(top.x,end.y)])
		anchor = DRESSED[next]+Vector2(0,[0,504,1028][look])
		palm = Vector2([227,655,927][next],[[128,124,115],[609,609,599],[1122,1120,1110]][look][next])
		other = Vector2([142,463,896][next],[170,174,155][next]+[0,484,1001][look])
		art.scale = Vector2.ONE*height/(459.0 if look == 0 else 476.0)
		if id in COSTUME_HANDS:
			var pair: Vector4 = COSTUME_HANDS[id][look*3+next]
			palm = Vector2(pair.x,pair.y)
			other = Vector2(pair.z,pair.w)
			if id in ["pip","rue"]: art.scale = Vector2.ONE*height/490.0
	anchor.y = SOLES[id][(look+1)*3+next]
	art.uv = points
	art.polygon = points
	art.offset = -anchor
	var uv := span.position/art.texture.get_size()
	var corner := span.end/art.texture.get_size()
	art.material.set_shader_parameter("bounds",Vector4(uv.x,uv.y,corner.x,corner.y))
	art.material.set_shader_parameter("center",Vector2(0.59,0.315))
	grip.position = (palm-anchor)*art.scale
	glove.position = (other-anchor)*art.scale
	glove.rotation = [0.49,0.67,-0.19][next]
	side.position = glove.position
	if side.visible:
		var stowed: bool = Gear.library()[worn.off_hand].type=="quiver" or glove.visible
		side.show_behind_parent = stowed
		if stowed: side.position = Vector2(-49,-height*0.668)
		# The buckler is strapped below the knuckles; a guard brings the
		# forearm across the chest, leaving the eyes and weapon hand clear.
		side.offset = Vector2.ZERO
		if not stowed and Gear.library()[worn.off_hand].type=="shield":
			side.offset = Vector2(-0.06,0.42 if next==2 else 0.22)*side.texture.get_size()
	side.rotation = -0.18 if next!=2 else 0.1

func guard(value: bool) -> void:
	if guarded == value: return
	guarded = value
	if not value: rest()
	elif not Astral.reduced_motion: set_pose(2,-0.14)

func rest() -> void:
	nock = 0
	string.hide()
	form = ""
	var buckler: bool = side.visible and Gear.library()[worn.off_hand].type=="shield"
	var stance := 2 if guarded or (not buckler and weapon in ["dagger","greatsword"]) else 0
	set_pose(stance,0.23)
	grip.rotation = POISE[weapon]
	airborne = 0.0

func edge_length() -> float:
	var fraction := 0.70
	if weapon=="spear": fraction = 0.45
	if weapon=="fists": fraction = 0.26
	return float(LENGTH[weapon])*fraction

func reach() -> float:
	var strike_x: float = (GRIPS[id][1].x-ANCHORS[1].x) if look<0 else 655-DRESSED[1].x
	if look>=0 and id in COSTUME_HANDS: strike_x = COSTUME_HANDS[id][look*3+1].x-DRESSED[1].x
	var angle: float = Motion.FORMS.get(form,Motion.FORMS[weapon])[4]
	return 12.0+strike_x*art.scale.x+edge_length()*sin(angle)

func contact_tip() -> Vector2:
	return grip.position+Vector2.UP.rotated(grip.rotation)*edge_length()

func draw_bowstring() -> void:
	if nock<=0: return
	var start := grip.position+Vector2(-18-55*nock,0)
	for s in [-1,1]:
		var end := grip.position+Vector2(-12,s*77).rotated(grip.rotation)
		string.draw_line(start,end,Color("#ffe3bb"),1.5,true)
	var head := start+Vector2(121,0)
	string.draw_line(start,head,Color("#fff0bc"),2.5,true)
	string.draw_colored_polygon(PackedVector2Array([head,head-Vector2(15,5),head-Vector2(15,-5)]),Color("#9effd6"))

func act(action: String, kind := "") -> void:
	if sequence: sequence.kill()
	rest()
	if Astral.reduced_motion: return
	if action=="Guard":
		set_pose(2,0.33)
		grip.rotation = -0.25
		return
	form = Motion.form(weapon,kind)
	sequence = create_tween()
	set_pose(0 if form in ["staff","ritual","meteor","greatsword","dagger"] else 2,-0.24)
	if id=="nysera" and action=="Attack" and weapon=="fists":
		sequence.tween_interval(0.16)
		sequence.tween_method(func(t: float): airborne = sin(PI*t)*44.0,0.0,1.0,0.278)
		sequence.tween_callback(set_pose.bind(1,0.31))
		sequence.tween_callback(grip.set.bind("rotation",1.55))
		sequence.tween_interval(0.156)
		sequence.tween_callback(set_pose.bind(2,-0.26))
		sequence.tween_interval(0.088)
		sequence.tween_callback(set_pose.bind(1,0.3))
		sequence.tween_interval(0.175)
		sequence.tween_callback(rest)
		return
	var spec: Array = Motion.FORMS[form]
	var anticipation: float = spec[0]
	var hold: float = spec[5]
	var hit: float = spec[4]
	sequence.tween_property(grip,"rotation",spec[3],anticipation).set_trans(Tween.TRANS_SINE)
	if form=="bow":
		string.show()
		sequence.parallel().tween_property(self,"nock",1.0,anticipation)
		sequence.tween_callback(string.hide)
	sequence.tween_callback(set_pose.bind(2 if form=="ritual" else 1,-0.29))
	if form=="spear" or form=="dagger":
		sequence.tween_property(grip,"rotation",hit,Motion.CONTACT-anticipation).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN)
	else:
		sequence.tween_property(grip,"rotation",hit,Motion.CONTACT-anticipation).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if form=="rush":
		for i in 2:
			sequence.tween_interval(0.054)
			sequence.tween_callback(set_pose.bind(2,0.21))
			sequence.tween_interval(0.061)
			sequence.tween_callback(set_pose.bind(1,-0.26))
	sequence.tween_interval(hold)
	sequence.tween_property(grip,"rotation",POISE[weapon],Motion.RECOVER-hold-0.012).set_trans(Tween.TRANS_SINE)
	sequence.tween_callback(rest)

func _process(delta: float) -> void:
	position.y = -airborne
	if Astral.reduced_motion:
		time = 0.0
		speed = 0.0
		offset_y = 0.0
	else:
		time += delta*Company.TEMPO[id]
		var remain := minf(delta,0.1)
		while remain > 0.000001:
			var step := minf(1.0/120.0,remain)
			speed -= (370.0*offset_y+10.0*speed)*step
			offset_y = clampf(offset_y+speed*step,-0.018,0.018)
			remain -= step
	var lift := 0.004*sin(time*2.53)
	if string.visible: string.queue_redraw()
	if form=="" and not guarded:
		grip.rotation = POISE[weapon]+sin(time*2.53)*0.041
	grip.offset.x = lift*grip.texture.get_width()*0.55
	art.material.set_shader_parameter("lift",lift)
	art.material.set_shader_parameter("bounce",0.0 if id=="traveler" else (offset_y+0.003*sin(time*3.9))*motion.y)
	art.material.set_shader_parameter("sway",sin(time*2.76)*0.009*motion.x)
	art.material.set_shader_parameter("drift",sin(time*1.81)*0.015*motion.z)
