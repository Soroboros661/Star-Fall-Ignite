extends Node2D
## Rigid equipment is a separate sprite. The weapon pivots around the grip
## of each painted key pose, which is independent of the ankle anchor.
const Astral = preload("res://scripts/astral_ui.gd")
const Art = preload("res://scripts/relic_art.gd")
const Gear = preload("res://scripts/armory.gd")
const Company = preload("res://scripts/company.gd")
const Motion = preload("res://scripts/combat_motion.gd")
const Cel = preload("res://scripts/cel_poses.gd")
const Style = preload("res://scripts/illustration.gd")
var performance := preload("res://scripts/expression.gd").new()
var cel := false
const Stance = preload("res://scripts/stance.gd")
const ORIGINAL := {
	"luma":preload("res://art/company/luma_plain.png"),
	"kesh":preload("res://art/company/kesh_plain.png"),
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
	"luma":preload("res://art/company/luma_combat.png"),
	"kesh":preload("res://art/company/kesh_combat.png"),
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
	"luma":[Vector2(355,205),Vector2(1042,199),Vector2(1398,194)],
	"kesh":[Vector2(376,205),Vector2(1019,206),Vector2(1376,191)],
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
	"luma":[Vector2(191,396),Vector2(592,393),Vector2(1337,209)],
	"kesh":[Vector2(208,413),Vector2(591,389),Vector2(1316,211)],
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
	"luma":[995,994,993,502,502,502,997,997,998,1515,1517,1517],
	"kesh":[1007,1008,1008,503,502,502,999,999,1001,1520,1521,1520],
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
	"luma":[[460,0,460,1024],[1098,0,1098,303,1016,597,1016,1024]],
	"kesh":[[459,0,459,1024],[1097,0,1097,488,1019,710,1019,1024]],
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
	"luma":[Vector4(215,137,137,206),Vector4(657,132,435,207),Vector4(920,134,898,137),
		Vector4(224,618,145,665),Vector4(661,618,457,676),Vector4(923,608,912,616),
		Vector4(228,1123,153,1192),Vector4(663,1128,453,1199),Vector4(926,1124,903,1132)],
	"kesh":[Vector4(228,149,155,190),Vector4(646,141,441,214),Vector4(915,138,894,148),
		Vector4(234,620,168,659),Vector4(647,618,469,666),Vector4(916,606,906,614),
		Vector4(229,1139,165,1187),Vector4(657,1138,459,1186),Vector4(920,1129,895,1144)],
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
var bow_tips := PackedVector2Array()
var string := Node2D.new()
var motion := Vector3.ONE

const Pose = Motion.Pose
const Painted = preload("res://scripts/painted_faces.gd")
var base_sheet: Texture2D
var action_sheet: Texture2D
var atlas := ""
var stance_angle := 0.0
var item_offset := 0.0
var spec: Array
var steps: Array
var alternate := false
var basic_count := 0
var style: Array
var kind := ""
var armed_scale := 1.0
var action_scale := 1.0
var base_matte := 0.48
var streak := Node2D.new()
var sweeping := false
var swing := 0.0

static func needed(unit: Dictionary) -> bool:
	return Company.HEROES.has(unit.get("id",""))

func setup(member: Dictionary) -> void:
	id = member.id
	weapon = member.get("weapon",Company.HEROES[id].weapon)
	worn = member.get("worn",{})
	look = Art.look(worn)
	add_child(art)
	add_child(side)
	add_child(glove)
	add_child(grip)
	add_child(string)
	string.draw.connect(draw_bowstring)
	add_child(streak)
	streak.draw.connect(draw_trail)
	style = Motion.STYLE[id]
	stance_angle = float(POISE[weapon])+float(style[0])*(0.34 if weapon=="bow" else 1.0)
	cel = Style.cel
	atlas = Pose.key(id,cel)
	action_scale = 294.*Company.STATURE[id]/470.
	if cel:
		base_sheet = load("res://art/cel/ink_%s_battle.png"%id)
		if id=="nysera": base_matte = 0.938
	else:
		base_sheet = ORIGINAL[id] if look<0 else ATLAS[id]
		if look>=0 and id in ["traveler","kaia","kesh"]: base_matte = 0.942
	# Keep the selected art loaded through the fight. Loading it on impact
	# would interrupt the first swing on a mobile device.
	if look<0 and not Astral.reduced_motion: action_sheet = load("res://art/cel/%s_action.png"%atlas)
	art.material = ShaderMaterial.new()
	art.material.shader = preload("res://art/company/breath.gdshader")
	performance.attach(art.material,id,landmarks(0),Company.TEMPO[id])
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
	if weapon=="bow":
		# Horizontal mirroring puts the curved riser on the right.
		var bow: String = worn.get("main_hand","")
		item_offset = Art.bow_center(bow)-0.5
		# Coordinates along each limb of the mirrored bow sprite.
		var tips: Vector4 = {
			"w50":Vector4(.646,.01,.641,.99),"w51":Vector4(.641,.019,.617,.948),
			"w52":Vector4(.633,.01,.652,.927),"w53":Vector4(.583,.019,.604,.949),
			"f5":Vector4(.697,.002,.696,.97)
		}.get(bow,Vector4(.567,.018,.566,.964))
		var dims := grip.texture.get_size()*grip.scale
		bow_tips.append(Vector2(.5+item_offset-tips.x,tips.y-anchor)*dims)
		bow_tips.append(Vector2(.5+item_offset-tips.z,tips.w-anchor)*dims)
	grip.offset = Vector2(item_offset,0.5-anchor)*grip.texture.get_size()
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

func landmarks(index: int) -> Array:
	if index>=Pose.CRANE: return [0,0,0,0,0,0,0,0,0,0]
	return Cel.landmarks(id,look+1,index) if cel else Painted.landmarks(id,look,index)

func costume_pose(index: int) -> int:
	# Special outfits use their own illustrations throughout an action.
	if look<0 or index<Pose.CRANE: return index
	if index in [Pose.KICK,Pose.CAST,Pose.DRAW,Pose.SWEEP]: return Pose.STRIKE
	return Pose.GUARD if index in [Pose.CRANE,Pose.KNEEL] else Pose.READY

func set_pose(request: int, impulse := 0.0) -> void:
	var next := costume_pose(request)
	pose = next
	speed = impulse
	var points := PackedVector2Array()
	var anchor: Vector2
	var palm: Vector2
	var other: Vector2
	var span: Rect2
	var height: float = 294.0*Company.STATURE[id]
	var special := next>=Pose.CRANE
	if special and not action_sheet: action_sheet = load("res://art/cel/%s_action.png"%atlas)
	art.texture = action_sheet if special else base_sheet
	art.material.set_shader_parameter("matte",Pose.matte(atlas) if special else base_matte)
	performance.rebind(landmarks(next))
	if special:
		var marks: Array = Pose.MARKS[atlas][next-Pose.CRANE]
		anchor = Vector2(marks[0],marks[1])
		palm = Vector2(marks[2],marks[3])
		other = Vector2(marks[4],marks[5])
		span = Pose.bounds(next)
		points = Pose.polygon(atlas,next)
		art.scale = Vector2.ONE*action_scale
	elif cel:
		var row := look+1
		var slot := row*3+next
		span = Cel.rectangle(id,row,next)
		points = Cel.polygon(id,row,next)
		anchor = Vector2(Cel.FEET[id][slot],Cel.SOLES[id][slot])
		var pair: Array = Cel.GRIPS[id][slot]
		palm = Vector2(pair[0],384*row+pair[1])
		other = Vector2(pair[2],384*row+pair[3])
		art.scale = Vector2.ONE*height/371.0
	elif look < 0:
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
		if id in ["kesh","luma"]:
			x = [0,308,695,1024]
			y = [0,508,1011,1536]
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
			if id in ["pip","rue","luma","kesh"]: art.scale = Vector2.ONE*height/490.0
	if not special: armed_scale = art.scale.x
	if not cel and not special: anchor.y = SOLES[id][(look+1)*3+next]
	art.uv = points
	art.polygon = points
	art.offset = -anchor
	var uv := span.position/art.texture.get_size()
	var corner := span.end/art.texture.get_size()
	art.material.set_shader_parameter("bounds",Vector4(uv.x,uv.y,corner.x,corner.y))
	art.material.set_shader_parameter("center",Vector2(0.59,0.315))
	grip.position = (palm-anchor)*art.scale
	glove.position = (other-anchor)*art.scale
	glove.rotation = 0.57 if special else [0.49,0.67,-0.19][next]
	# Palms open to channel magic. Gauntlets remain on both hands.
	var channel := request in [Pose.KICK,Pose.INVOKE,Pose.KNEEL,Pose.CAST] or unarmed_move()
	grip.visible = worn.has("main_hand") if weapon=="fists" else not channel
	if weapon=="bow" and form not in ["","bow"]: grip.visible = false
	if request==Pose.SWEEP and weapon in ["staff","spear","bow"]: grip.visible = false
	side.position = glove.position
	if side.visible:
		var stowed: bool = Gear.library()[worn.off_hand].type=="quiver" or glove.visible or channel or request in [Pose.DRAW,Pose.OVERHEAD]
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
	elif not Astral.reduced_motion: set_pose(Pose.GUARD,-0.14)

func rest() -> void:
	nock = 0
	string.hide()
	form = ""
	kind = ""
	sweeping = false
	streak.queue_redraw()
	var buckler: bool = side.visible and Gear.library()[worn.off_hand].type=="shield"
	var stance: int = style[1]
	if weapon in ["bow","staff","spear"]: stance = Pose.READY
	if weapon in ["dagger","greatsword"]: stance = Pose.GUARD
	if buckler: stance = Pose.READY
	set_pose(Pose.GUARD if guarded else stance,0.23)
	grip.rotation = stance_angle
	airborne = 0.0

func unarmed_move() -> bool:
	return form in ["rush","uppercut","bite","rake","pounce"] or (weapon=="bow" and form not in ["","bow"])

func edge_length() -> float:
	if unarmed_move(): return 9.0
	var fraction := 0.70
	if weapon=="spear": fraction = 0.45
	if weapon=="fists": fraction = 0.26
	return float(LENGTH[weapon])*fraction

func kick_tip() -> Vector2:
	var marks: Array = Pose.MARKS[atlas][Pose.KICK-Pose.CRANE]
	return (Pose.TOE[atlas]-Vector2(marks[0],marks[1]))*action_scale

func reach() -> float:
	# Calculated before the windup, even if the windup uses a larger sheet.
	if form!="" and costume_pose(steps[1])==Pose.KICK: return kick_tip().x+12.
	var strike_x: float = (GRIPS[id][1].x-ANCHORS[1].x) if look<0 else 655-DRESSED[1].x
	if look>=0 and id in COSTUME_HANDS: strike_x = COSTUME_HANDS[id][look*3+1].x-DRESSED[1].x
	if cel: strike_x = Cel.strike_reach(id,look+1)
	var angle: float = spec[4] if form!="" else Motion.FORMS[weapon][4]
	return 12.0+strike_x*armed_scale+edge_length()*sin(angle)

func contact_tip() -> Vector2:
	if pose==Pose.KICK: return kick_tip()
	return grip.position+Vector2.UP.rotated(grip.rotation)*edge_length()

func release_point() -> Vector2:
	if form=="staff": return contact_tip()
	return grip.position

func draw_bowstring() -> void:
	if nock<=0: return
	var start := glove.position
	for limb in bow_tips:
		var end := grip.position+limb.rotated(grip.rotation)
		string.draw_line(start,end,Color("#ffe3bb"),1.5,true)
	var head := grip.position+Vector2(46-17*nock,0)
	string.draw_line(start,head,Color("#fff0bc"),2.5,true)
	string.draw_colored_polygon(PackedVector2Array([head,head-Vector2(15,5),head-Vector2(15,-5)]),Color("#9effd6"))

func draw_trail() -> void:
	if not sweeping or Astral.reduced_motion: return
	var hue := Company.tint(id)
	var start: float = spec[3]
	var arc := grip.rotation-start
	if absf(arc)<0.12 or edge_length()<30.0 or pose==Pose.KICK:
		var tip := contact_tip()
		for j in [-1,0,1]:
			var d := Vector2(-80.-48.*swing,12.*j)
			streak.draw_line(tip+Vector2(-12,j*9),tip+d,Color(hue,0.53),4,true)
		return
	var radius := edge_length()
	var path := PackedVector2Array()
	for i in 14:
		var u := 1.0-i/13.0
		var point := grip.position+Vector2.UP.rotated(start+arc*u)*radius
		path.append(point)
		if i>0:
			streak.draw_line(path[i-1],point,Color(hue,0.56*u),12*u+0.7,true)
			streak.draw_line(path[i-1],point,Color(hue.lightened(.67),0.94*u),4*u+0.5,true)

func wind(t: float) -> void:
	swing = t
	sweeping = not Motion.ranged(form) and t>0.02 and t<0.995
	var sharp := form in ["spear","dagger","prism","snare"]
	var u := pow(t,3.0) if sharp else smoothstep(0.,1.,t)
	grip.rotation = lerpf(spec[3],spec[4],u)
	streak.queue_redraw()

func recover_pose() -> void:
	set_pose(steps[2],0.19)
	if steps[2]==Pose.SWEEP: grip.rotation = 1.43
	if steps[2]==Pose.OVERHEAD: grip.rotation = -0.79

func jab_pair() -> void:
	# The two individual hit times are also used by battle.gd.
	const Combo = preload("res://scripts/nysera_combo.gd")
	set_pose(Pose.GUARD,-0.22)
	sequence.tween_interval(0.15)
	sequence.tween_callback(set_pose.bind(Pose.CRANE,-0.27))
	sequence.tween_method(func(t: float): airborne = sin(PI*t)*44.0,0.0,1.0,0.30)
	sequence.tween_callback(set_pose.bind(Pose.STRIKE,0.31))
	sequence.tween_callback(grip.set.bind("rotation",spec[4]))
	sequence.tween_interval(Combo.RIGHT_HIT-0.45+0.048)
	sequence.tween_callback(set_pose.bind(Pose.GUARD,-0.26))
	sequence.tween_interval(Combo.LEFT_HIT-Combo.RIGHT_HIT-0.105)
	sequence.tween_callback(set_pose.bind(Pose.STRIKE,0.3))
	sequence.tween_interval(0.145)
	sequence.tween_callback(set_pose.bind(Pose.CRANE,0.22))
	sequence.tween_interval(0.15)
	sequence.tween_callback(rest)

func act(action: String, technique := "") -> void:
	if sequence: sequence.kill()
	rest()
	if Astral.reduced_motion: return
	if action=="Guard":
		set_pose(Pose.GUARD,0.33)
		grip.rotation = -0.25
		return
	kind = technique
	if action=="Skill":
		if kind=="": kind = Company.SPELLS[id][0][2]
		performance.speak("Ha!")
	alternate = action=="Attack" and kind=="" and basic_count%2==1
	if action=="Attack" and kind=="": basic_count += 1
	form = Motion.form(weapon,kind,id)
	spec = Motion.timing(id,form,alternate)
	steps = Motion.frames(id,weapon,kind,alternate)
	sequence = create_tween()
	if id=="nysera" and action=="Attack" and weapon=="fists" and kind=="":
		steps = [Pose.CRANE,Pose.STRIKE,Pose.GUARD]
		jab_pair()
		return
	var anticipation: float = spec[0]
	var hold: float = spec[5]
	set_pose(steps[0],-0.24)
	if steps[0]==Pose.OVERHEAD: grip.rotation = -0.98
	if steps[0]==Pose.SWEEP: grip.rotation = 1.49
	sequence.tween_property(grip,"rotation",spec[3],anticipation).set_trans(Tween.TRANS_SINE)
	if form=="bow":
		nock = 0.01
		string.show()
		sequence.parallel().tween_property(self,"nock",1.0,anticipation)
		sequence.tween_callback(string.hide)
	sequence.tween_callback(set_pose.bind(steps[1],-0.29))
	sequence.tween_method(wind,0.,1.,Motion.CONTACT-anticipation)
	if form=="rush":
		for follow in [Pose.KICK,Pose.STRIKE]:
			sequence.tween_interval(0.042)
			sequence.tween_callback(set_pose.bind(Pose.CRANE if follow==Pose.KICK else Pose.GUARD,0.21))
			sequence.tween_interval(Motion.REPEAT-0.064)
			sequence.tween_callback(set_pose.bind(follow,-0.26))
			sequence.tween_interval(0.022)
	if kind=="orbit":
		sequence.tween_interval(0.018)
		sequence.tween_callback(set_pose.bind(Pose.CAST,0.23))
		sequence.tween_interval(Motion.REPEAT-0.018)
	sequence.tween_interval(hold)
	sequence.tween_callback(recover_pose)
	sequence.tween_property(grip,"rotation",stance_angle,Motion.RECOVER-hold-0.012).set_trans(Tween.TRANS_SINE)
	sequence.tween_callback(rest)

func _process(delta: float) -> void:
	performance.advance(delta)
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
	if form=="" and not guarded and pose<3:
		grip.rotation = stance_angle+sin(time*2.53)*0.041
	grip.offset.x = (item_offset+lift*0.55)*grip.texture.get_width()
	art.material.set_shader_parameter("lift",lift)
	art.material.set_shader_parameter("bounce",0.0 if id=="traveler" else (offset_y+0.003*sin(time*3.9))*motion.y)
	art.material.set_shader_parameter("sway",sin(time*2.76)*0.009*motion.x)
	art.material.set_shader_parameter("drift",sin(time*1.81)*0.015*motion.z)
