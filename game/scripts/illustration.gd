extends RefCounted
## The picture choice is a device preference. Save slots, outfits and stats
## contain character IDs only and remain portable between both art sets.
static var cel := false
const RESIDENTS := {"mira":Rect2(638,0,616,1254),"courier":Rect2(0,0,584,1254)}
const SIGNATURE := {
	# Sole, upper-body center in pixels, main and support hand centers.
	"traveler":[1515,Vector2(556,375),Vector4(335,747,779,749)],
	"nysera":[1533,Vector2(598,373),Vector4(263,755,819,752)],
	"kaia":[1530,Vector2(617,392),Vector4(304,772,800,766)],
	"selene":[1514,Vector2(590,366),Vector4(172,727,835,724)],
	"liora":[1527,Vector2(590,374),Vector4(269,759,803,746)],
	"veyra":[1529,Vector2(615,372),Vector4(293,766,804,764)],
	"oriel":[1532,Vector2(613,351),Vector4(277,750,811,734)],
	"branna":[1531,Vector2(615,361),Vector4(297,735,808,726)],
	"pip":[1529,Vector2(569,412),Vector4(166,786,853,791)],
	"rue":[1532,Vector2(565,363),Vector4(281,817,825,812)]
}
const COSTUMES := {
	"traveler":[[1007,Vector2(315,268),Vector4(184,517,448,517)],[1007,Vector2(266,268),Vector4(133,516,422,517)],[1007,Vector2(225,268),Vector4(110,516,374,516)]],
	"nysera":[[1005,Vector2(330,276),Vector4(155,518,445,517)],[1005,Vector2(290,277),Vector4(126,518,404,518)],[1006,Vector2(267,278),Vector4(126,518,411,518)]],
	"kaia":[[1008,Vector2(349,282),Vector4(167,523,451,521)],[1008,Vector2(326,275),Vector4(164,524,446,521)],[1007,Vector2(296,280),Vector4(137,521,431,521)]],
	"selene":[[1008,Vector2(331,278),Vector4(135,517,457,517)],[1009,Vector2(294,276),Vector4(135,517,439,515)],[1007,Vector2(272,282),Vector4(103,515,405,516)]],
	"liora":[[1010,Vector2(307,267),Vector4(136,511,425,509)],[1009,Vector2(291,267),Vector4(125,512,424,511)],[1009,Vector2(251,265),Vector4(100,510,400,511)]],
	"veyra":[[1007,Vector2(333,282),Vector4(174,516,452,516)],[1005,Vector2(324,279),Vector4(190,517,452,517)],[1003,Vector2(287,282),Vector4(157,518,449,516)]],
	"oriel":[[1011,Vector2(366,262),Vector4(190,516,462,513)],[1011,Vector2(316,261),Vector4(171,515,439,513)],[1009,Vector2(309,263),Vector4(121,515,415,515)]],
	"branna":[[1010,Vector2(337,270),Vector4(176,528,450,526)],[1011,Vector2(305,268),Vector4(177,528,436,526)],[1010,Vector2(268,282),Vector4(141,528,413,527)]],
	"pip":[[1011,Vector2(335,300),Vector4(83,524,467,528)],[1011,Vector2(297,298),Vector4(56,525,462,527)],[1012,Vector2(274,296),Vector4(65,526,441,528)]],
	"rue":[[1015,Vector2(300,288),Vector4(129,546,444,545)],[1016,Vector2(278,284),Vector4(102,545,413,546)],[1013,Vector2(266,286),Vector4(94,545,404,546)]]
}
# Eye and lip centers in absolute texture pixels, eye half-widths, half-height
# and mouth half-width. The angle is shared across all three landmarks.
const INK := {
	"traveler":[509,136,560,131,541,175,15,12,6,23],
	"nysera":[507,117,565,123,545,164,22,16,11,21],
	"kaia":[516,162,567,157,555,199,20,14,10,22],
	"selene":[492,117,545,134,518,166,19,12,9,23],
	"liora":[494,129,546,128,525,173,21,13,10,22],
	"veyra":[495,160,555,147,535,197,21,15,10,22],
	"oriel":[511,118,560,108,556,154,18,12,10,19],
	"branna":[520,145,573,137,559,181,19,13,9,18],
	"pip":[483,176,555,145,546,208,25,19,13,33],
	"rue":[539,104,586,126,553,154,18,12,7,22],
	"courier":[316,102,357,111,339,141,16,10,7,15],
	"mira":[896,120,939,101,924,145,12,17,8,19]
}
const OIL := {
	"traveler":[511,136,558,130,543,174,13,12,6,18],
	"nysera":[471,124,526,115,504,166,16,15,8,19],
	"kaia":[484,158,538,143,523,196,16,15,8,22],
	"selene":[480,141,530,130,512,184,16,15,7,20],
	"liora":[465,122,518,111,504,163,15,14,8,20],
	"veyra":[490,151,543,139,527,190,16,14,8,20],
	"oriel":[506,108,554,100,542,145,17,11,6,16],
	"branna":[499,140,551,129,532,177,15,11,7,17],
	"pip":[476,167,539,139,534,210,20,15,11,34],
	"rue":[549,88,597,110,561,137,15,11,7,20],
	"courier":[251,96,287,113,267,137,13,8,6,14],
	"mira":[990,122,1026,105,1020,148,11,13,6,15]
}
const TRAVEL_FACE := [532,237,644,223,605,331,32,31,15,42]
const OIL_LOOKS := {
	"traveler":[[289,137,316,132,304,158],[749,133,775,130,764,157],[1226,134,1254,130,1243,157]],
	"nysera":[[258,150,290,145,279,176],[744,149,779,145,764,174],[1242,150,1278,145,1264,175]],
	"kaia":[[280,143,316,134,304,167],[757,141,794,131,782,165],[1244,141,1281,132,1269,165]],
	"selene":[[272,148,306,141,294,175],[758,145,791,138,778,172],[1241,148,1274,141,1260,176]],
	"liora":[[268,138,302,131,288,163],[746,136,779,129,765,161],[1228,138,1263,130,1252,162]],
	"veyra":[[262,142,291,136,281,167],[744,136,781,130,771,162],[1243,142,1275,135,1263,167]],
	"oriel":[[267,114,296,108,291,139],[781,110,811,104,807,135],[1267,113,1297,107,1292,138]],
	"branna":[[283,138,318,129,310,162],[751,107,788,101,777,132],[1238,138,1272,130,1262,162]],
	"pip":[[264,139,307,119,303,164],[747,131,793,111,786,157],[1257,131,1300,113,1295,157]],
	"rue":[[267,117,298,131,275,146],[777,115,809,126,788,143],[1275,117,1306,129,1285,145]]
}
const INK_LOOKS := {
	"traveler":[[289,130,321,125,308,153],[760,126,792,121,778,149],[1230,130,1264,125,1252,152]],
	"nysera":[[284,134,321,137,305,161],[759,132,796,135,782,159],[1269,134,1306,137,1291,161]],
	"kaia":[[296,140,331,135,320,162],[793,140,827,135,816,162],[1281,140,1316,135,1306,163]],
	"selene":[[286,132,319,142,304,163],[780,129,812,139,797,159],[1261,130,1292,139,1277,160]],
	"liora":[[268,115,302,114,290,142],[755,112,790,111,777,139],[1243,115,1277,114,1265,142]],
	"veyra":[[282,146,317,137,306,168],[779,144,814,135,803,166],[1283,145,1318,137,1306,168]],
	"oriel":[[294,113,327,106,323,134],[785,111,818,104,814,133],[1253,112,1285,105,1281,134]],
	"branna":[[284,138,318,132,310,164],[777,130,813,124,802,156],[1255,141,1288,135,1278,167]],
	"pip":[[264,132,310,113,303,155],[747,132,793,113,786,155],[1245,132,1291,113,1283,155]],
	"rue":[[278,117,310,131,290,149],[763,117,795,131,776,149],[1271,117,1303,131,1284,149]]
}

static func use_ink(id: String, outfit := -1) -> bool:
	return cel and (outfit<0 or COSTUMES.has(id))

static func picture(id: String, painted: Texture2D, outfit := -1) -> Texture2D:
	if not use_ink(id,outfit): return painted
	var key := "residents" if RESIDENTS.has(id) else id
	return load("res://art/cel/%s%s.png" % [key,"_looks" if outfit>=0 else ""]) as Texture2D

static func title() -> String:
	return "Cel" if cel else "Painted"

static func landmarks(id: String, look := -1) -> Array:
	var alt := use_ink(id,look)
	var base: Array = INK[id] if alt else OIL[id]
	if look<0: return base
	var face: Array = (INK_LOOKS if alt else OIL_LOOKS)[id][look]
	var ratio := Vector2(face[0]-face[2],face[1]-face[3]).length()/Vector2(base[0]-base[2],base[1]-base[3]).length()
	return face+[base[6]*ratio,base[7]*ratio,base[8]*ratio,base[9]*ratio]

static func bind_face(mat: ShaderMaterial, points: Array) -> void:
	mat.set_shader_parameter("eye_l",Vector4(points[0],points[1],points[6],points[8]))
	mat.set_shader_parameter("eye_r",Vector4(points[2],points[3],points[7],points[8]))
	mat.set_shader_parameter("lips",Vector3(points[4],points[5],points[9]))
	mat.set_shader_parameter("tilt",Vector2(points[2]-points[0],points[3]-points[1]).normalized())
	mat.set_shader_parameter("blink",0.0)
	mat.set_shader_parameter("talk",0.0)
