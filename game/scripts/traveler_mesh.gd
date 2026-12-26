extends RefCounted
## A single indexed mesh per rigid bone. Profiles use meters in local bone space.
## Cache geometry across the field and the Wardrobe, but keep dye uniforms local.
const FABRIC := Color.WHITE
const LINING := Color(0.68,0.68,0.76,1)
const GOLD := Color("#e2a55100")
const TRIM := Color("#ffe6a600")
const IVORY := Color("#efe3ca00")
const TEAL := Color("#13576a00")
const NAVY := Color("#18243b00")
const BLACK := Color("#16121c00")
const BOOT := Color("#50333500")
const LEATHER := Color("#85482b00")
const SKIN := Color("#ffbb8f00")
const GEM := Color("#58faff00")
const BRONZE := Color("#b06a3c00")
const HAIR := Color("#3f242400")
const SUN := Color("#ffaf2d00")
const shader = preload("res://art/traveler.gdshader")
static var cache := {}
var verts := PackedVector3Array()
var colors := PackedColorArray()
var normals := PackedVector3Array()
var triangles := PackedInt32Array()

static func part(parent: Node3D, kind: String, tint := Color.WHITE, side := 1) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = kind.capitalize()
	node.set_meta("base_dye",tint)
	node.mesh = shape(kind,side)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("dye",tint)
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

static func shape(kind: String, side := 1) -> ArrayMesh:
	var key := kind+str(side)
	if not cache.has(key):
		var builder := new()
		builder.call(kind,side)
		cache[key] = builder.mesh()
	return cache[key]

func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = triangles
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

func ring(center: Vector3, u: Vector3, v: Vector3, color: Color, count: int, first: bool, slope := Vector3.ZERO) -> void:
	var start := verts.size()
	var axis_u := u.normalized()
	var axis_v := v.normalized()
	for i in range(count):
		var angle := TAU*i/count
		var delta := Vector2.from_angle(angle)
		verts.append(center+u*delta.x+v*delta.y)
		normals.append((axis_u*delta.x+axis_v*delta.y+slope).normalized())
		colors.append(color)
		if first: continue
		var a := start+i
		var b := start+(i+1)%count
		triangles.append_array(PackedInt32Array([a-count,a,b,b,b-count,a-count]))

# Each row gives height, half-width, half-depth and optional center Z/X offsets.
func profile(rows: Array, color: Color, sides := 14) -> void:
	for i in range(rows.size()):
		var r: Array = rows[i]
		var center := Vector3(r[4] if r.size()>4 else 0.0,r[0],r[3] if r.size()>3 else 0.0)
		var p: Array = rows[maxi(0,i-1)]
		var q: Array = rows[mini(rows.size()-1,i+1)]
		var slope: Vector3 = Vector3.UP*(p[1]-q[1])/maxf(0.001,q[0]-p[0])
		ring(center,Vector3.RIGHT*r[1],Vector3.BACK*r[2],color,sides,i==0,slope)

func stem(a: Vector3, b: Vector3, base: float, tip: float, color: Color, count := 6) -> void:
	var dir := (b-a).normalized()
	var u := dir.cross(Vector3.UP if absf(dir.y)<0.96 else Vector3.RIGHT).normalized()
	var v := u.cross(dir)
	var slope := dir*(base-tip)/maxf(0.001,a.distance_to(b))
	ring(a,u*base,v*base,color,count,true,slope)
	ring(b,u*tip,v*tip,color,count,false,slope)

func bead(p: Vector3, radius: Vector3, color: Color, count := 8) -> void:
	for i in range(7):
		var angle := PI*(i/6.0-0.5)
		var r := maxf(cos(angle),0.0001)
		ring(p+Vector3.UP*radius.y*sin(angle),Vector3.RIGHT*radius.x*r,Vector3.BACK*radius.z*r,color,count,i==0,Vector3.UP*clampf(tan(angle),-12,12))

func armor(_side: int) -> void:
	profile([[-0.31,0.21,0.138],[-0.21,0.188,0.118],[-0.11,0.143,0.105],[0.06,0.186,0.137],[0.185,0.225,0.12],[0.225,0.1,0.075]],LINING)
	profile([[-0.128,0.162,0.115],[-0.025,0.176,0.146],[0.085,0.23,0.167],[0.15,0.246,0.145],[0.209,0.147,0.109]],FABRIC)
	for y in [-0.12,-0.065,-0.01]:
		var w: float = 0.166+(y+0.12)*0.23
		profile([[y,w,0.126+(y+0.12)*0.28],[y+0.011,w,0.128+(y+0.12)*0.28]],GOLD)
	for side in [-1,1]:
		stem(Vector3(0.194*side,0.153,0.094),Vector3(0.0,0.008,0.16),0.019,0.01,GOLD)
		stem(Vector3(0.169*side,0.151,0.111),Vector3(0.0,0.033,0.168),0.021,0.008,IVORY)
		bead(Vector3(side*0.164,-0.226,0.047),Vector3(0.067,0.087,0.083),BOOT)
		stem(Vector3(side*0.124,-0.217,0.121),Vector3(side*0.195,-0.217,0.101),0.011,0.012,GOLD)
	profile([[-0.22,0.191,0.14],[-0.151,0.18,0.129]],BOOT)
	profile([[-0.173,0.184,0.139],[-0.164,0.18,0.136]],BRONZE)
	bead(Vector3(0,-0.181,0.136),Vector3(0.055,0.048,0.026),TRIM,4)
	bead(Vector3(0,-0.181,0.155),Vector3(0.032,0.032,0.016),TEAL,4)
	bead(Vector3(0,0.096,0.169),Vector3(0.045,0.069,0.023),TRIM,4)
	bead(Vector3(0,0.096,0.18),Vector3(0.029,0.046,0.021),GEM,4)
	for s in [-1,1]:
		stem(Vector3(s*0.148,-0.168,0.091),Vector3(0,-0.31,0.137),0.014,0.008,GOLD)
		stem(Vector3(s*0.139,0.168,0.121),Vector3(s*0.20,0.089,0.074),0.022,0.012,LEATHER)
		stem(Vector3(0,0.052,0.17),Vector3(s*0.14,0.082,0.123),0.009,0.003,BRONZE)
		stem(Vector3(0,0.078,0.17),Vector3(s*0.115,0.106,0.134),0.009,0.003,BRONZE)
		bead(Vector3(0.096*s,-0.18,0.125),Vector3(0.012,0.019,0.014),GOLD)
	profile([[0.16,0.088,0.09],[0.31,0.08,0.08]],SKIN)
	profile([[0.136,0.14,0.149],[0.176,0.209,0.176],[0.22,0.182,0.15],[0.25,0.137,0.14]],SUN)
	profile([[0.21,0.167,0.151],[0.232,0.174,0.14],[0.254,0.14,0.125]],TRIM)

func face(_side: int) -> void:
	profile([[-0.172,0.021,0.02,0.085],[-0.135,0.099,0.084,0.045],[-0.067,0.151,0.135,0.02],[0.035,0.155,0.148,0.01],[0.112,0.128,0.122],[0.151,0.01,0.01]],SKIN,20)
	for s in [-1,1]:
		bead(Vector3(0.147*s,-0.034,0.004),Vector3(0.031,0.05,0.025),SKIN)
		bead(Vector3(0.163*s,-0.081,0.01),Vector3(0.01,0.02,0.012),GOLD)
		var eye := Vector3(s*0.066,-0.036,0.143)
		bead(eye,Vector3(0.04,0.024,0.012),IVORY)
		bead(eye+Vector3.BACK*0.008,Vector3(0.02,0.025,0.011),TEAL)
		bead(eye+Vector3.BACK*0.013,Vector3(0.012,0.019,0.009),BLACK)
		bead(eye+Vector3(0.006,0.01,0.022),Vector3.ONE*0.005,IVORY)
		stem(Vector3(s*0.025,-0.023,0.162),Vector3(s*0.111,-0.008,0.127),0.005,0.008,BLACK)
		stem(Vector3(s*0.025,-0.001,0.162),Vector3(s*0.102,0.017,0.131),0.009,0.005,HAIR)
	bead(Vector3(0,-0.069,0.155),Vector3(0.013,0.019,0.015),SKIN)
	stem(Vector3(-0.031,-0.114,0.14),Vector3(0.031,-0.114,0.14),0.004,0.003,BOOT)

func hair(_side: int) -> void:
	bead(Vector3(0,0.081,-0.035),Vector3(0.184,0.154,0.192),HAIR,16)
	bead(Vector3(0,-0.005,-0.094),Vector3(0.155,0.156,0.113),HAIR,14)
	var strand_colors := [Color("#42282900"),Color("#603a2d00"),Color("#30212b00"),Color("#53302b00")]
	for i in range(26):
		var angle := TAU*i/26.0
		var radial := Vector3(cos(angle),0,sin(angle))
		var sweep := Vector3(-sin(angle),0,cos(angle))
		var front := smoothstep(0.38,0.87,radial.z)
		var base := Vector3(0,0.135,-0.01)+radial*0.089
		var mid := radial*(0.152+0.016*cos(2.4*i))+Vector3.UP*(0.062+0.028*sin(4.0*i))
		var end := radial*(0.211+0.034*sin(2.1*i)-0.05*front)+sweep*0.076
		end.y = -0.107+0.133*front+0.042*sin(i*2.7)
		stem(base,mid,0.076,0.056,strand_colors[i%4])
		stem(mid,end,0.056,0.001,strand_colors[i%4])
	for i in range(11):
		var base := Vector3(0.06*cos(i*1.93),0.173,0.062*sin(i*2.3))
		var end := base+Vector3(-0.152+0.041*sin(i*3.7),0.058+0.043*cos(i*4.2),-0.074+0.064*sin(i*2.4))
		stem(base,end,0.074,0.001,strand_colors[i%4])

func sleeve(side: int) -> void:
	profile([[-0.33,0.07,0.07],[-0.19,0.083,0.084],[0.012,0.095,0.11]],LINING)
	profile([[-0.158,0.108,0.125],[-0.084,0.134,0.159,0,side*0.01],[0.011,0.119,0.125],[0.075,0.056,0.081],[0.085,0.001,0.001]],IVORY)
	profile([[-0.144,0.119,0.142],[-0.119,0.132,0.155]],GOLD)
	profile([[-0.093,0.136,0.161,0,side*0.009],[-0.081,0.139,0.163,0,side*0.009]],TEAL)
	bead(Vector3(0.128*side,-0.053,0.003),Vector3(0.022,0.051,0.052),GOLD,6)
	bead(Vector3(0.145*side,-0.053,0.003),Vector3(0.018,0.031,0.032),GEM,6)
	profile([[-0.255,0.084,0.09],[-0.235,0.087,0.09]],LEATHER)

func bracer(side: int) -> void:
	bead(Vector3(0,0,0),Vector3(0.08,0.084,0.08),NAVY)
	profile([[-0.237,0.063,0.062],[-0.075,0.085,0.09],[-0.02,0.089,0.09]],FABRIC)
	profile([[-0.23,0.066,0.066],[-0.202,0.071,0.07]],GOLD)
	profile([[-0.083,0.09,0.096],[-0.048,0.094,0.1]],GOLD)
	stem(Vector3(0.084*side,-0.047,0),Vector3(0.066*side,-0.221,0),0.031,0.018,IVORY)
	bead(Vector3(0,-0.282,0.01),Vector3(0.067,0.092,0.071),BOOT)
	bead(Vector3(-side*0.047,-0.267,0.055),Vector3(0.029,0.041,0.036),LEATHER)

func trouser(side: int) -> void:
	profile([[-0.406,0.081,0.082],[-0.298,0.094,0.095],[-0.087,0.115,0.129],[0.052,0.102,0.094]],FABRIC)
	profile([[-0.22,0.108,0.12],[-0.192,0.11,0.124]],BOOT)
	bead(Vector3(0.097*side,-0.206,0.04),Vector3(0.021,0.019,0.023),GOLD)
	bead(Vector3(0,-0.37,0.056),Vector3(0.091,0.109,0.08),IVORY,6)
	bead(Vector3(0,-0.375,0.113),Vector3(0.056,0.077,0.032),GOLD,4)

func shin(_side: int) -> void:
	profile([[-0.39,0.065,0.068],[-0.285,0.078,0.075],[-0.16,0.098,0.105,-0.016],[-0.034,0.091,0.085],[0.02,0.08,0.079]],FABRIC)
	profile([[-0.131,0.103,0.104,-0.011],[-0.09,0.105,0.108,-0.006]],BOOT)
	profile([[-0.105,0.106,0.111,-0.01],[-0.09,0.108,0.111,-0.006]],GOLD)
	stem(Vector3(0,-0.1,0.104),Vector3(0,-0.31,0.079),0.021,0.013,TRIM)

func shoe(_side: int) -> void:
	profile([[-0.12,0.001,0.001],[-0.12,0.099,0.171,0.047],[-0.089,0.10,0.175,0.05]],BLACK)
	profile([[-0.089,0.10,0.175,0.05],[-0.047,0.098,0.171,0.05],[0.029,0.075,0.091], [0.063,0.08,0.081]],FABRIC)
	profile([[0.033,0.083,0.095],[0.064,0.083,0.095]],GOLD)
	bead(Vector3(0,-0.057,0.157),Vector3(0.086,0.043,0.079),BRONZE)

func sword(_side: int) -> void:
	stem(Vector3(0,-0.15,0),Vector3(0,0.14,0),0.029,0.029,BOOT)
	bead(Vector3(0,-0.161,0),Vector3(0.048,0.055,0.047),GOLD)
	stem(Vector3(-0.162,0.128,0),Vector3(0.162,0.128,0),0.019,0.019,GOLD)
	bead(Vector3(0,0.14,0),Vector3(0.09,0.104,0.046),TRIM,4)
	profile([[0.147,0.062,0.021],[0.79,0.049,0.013],[1.06,0.001,0.001]],FABRIC,4)
	stem(Vector3(0,0.22,0.021),Vector3(0,0.91,0.012),0.014,0.001,IVORY)
	bead(Vector3(0,0.147,0.037),Vector3(0.034,0.055,0.019),GEM,4)

func mantle(_side: int) -> void:
	# Triangulated cloth panels hang from a common spring pivot.
	var width := 11
	for j in range(10):
		var t := j/9.0
		for i in range(width):
			var u := i/5.0-1.0
			var p := Vector3(u*(0.191+0.157*t),-t*(0.96-0.14*absf(u)), -0.05-0.23*t-0.07*t*t)
			p.z += 0.09*u*u+0.026*t*cos(u*4.0*PI)
			verts.append(p)
			normals.append(Vector3(0.32*sin(u*PI*4.0),0.2,-1).normalized())
			colors.append(TRIM if (i==0 or i==10 or j==9) else FABRIC)
			if i>0 and j>0:
				var k := verts.size()-1
				triangles.append_array(PackedInt32Array([k-width-1,k-width,k,k,k-1,k-width-1]))
	for s in [-1,1]:
		stem(Vector3(0,-0.15,-0.13),Vector3(s*0.12,-0.32,-0.205),0.008,0.008,BRONZE)
		stem(Vector3(s*0.12,-0.32,-0.205),Vector3(0,-0.53,-0.26),0.008,0.008,BRONZE)
		stem(Vector3(0,-0.53,-0.26),Vector3(s*0.25,-0.78,-0.29),0.01,0.006,BRONZE)
	stem(Vector3(0,-0.14,-0.133),Vector3(0,-0.56,-0.261),0.011,0.001,TRIM)
	for s in [-1,1]:
		stem(Vector3(0,-0.317,-0.212),Vector3(s*0.133,-0.32,-0.209),0.02,0.001,TRIM)
	bead(Vector3(0,-0.317,-0.206),Vector3(0.046,0.107,0.028),TEAL,4)

func dagger(_side: int) -> void:
	stem(Vector3(0,-0.12,0),Vector3(0,0.14,0),0.026,0.026,LEATHER)
	bead(Vector3(0,0.1,0),Vector3(0.11,0.039,0.034),GOLD)
	profile([[0.11,0.058,0.018],[0.32,0.036,0.015,0,0.04],[0.49,0.001,0.001]],FABRIC,4)
	bead(Vector3(0,-0.134,0),Vector3.ONE*0.04,GEM)

func greatsword(_side: int) -> void:
	sword(1)
	profile([[0.18,0.128,0.035],[0.27,0.102,0.031],[0.36,0.111,0.026],[0.94,0.071,0.025],[1.21,0.001,0.001]],FABRIC,4)
	stem(Vector3(0,0.18,0.037),Vector3(0,1.13,0.015),0.029,0.001,GOLD)
	for s in [-1,1]: stem(Vector3(0,0.135,0),Vector3(0.18*s,0.26,0),0.036,0.009,TRIM)

func axe(_side: int) -> void:
	stem(Vector3(0,-0.18,0),Vector3(0,0.79,0),0.034,0.039,BOOT)
	for side in [-1,1]:
		profile([[0.45,0.003,0.009,0,side*0.24],[0.58,0.083,0.024,0,side*0.18],[0.69,0.13,0.029,0,side*0.116],[0.8,0.09,0.026,0,side*0.147],[0.88,0.003,0.012,0,side*0.19]],FABRIC,6)
		stem(Vector3(0,0.69,0),Vector3(side*0.182,0.69,0),0.055,0.018,GOLD)
	bead(Vector3(0,0.69,0),Vector3(0.068,0.14,0.072),GEM,4)

func spear(_side: int) -> void:
	stem(Vector3(0,-0.77,0),Vector3(0,0.76,0),0.027,0.025,TEAL)
	for end in [-1,1]: bead(Vector3(0,0.73*end,0),Vector3(0.052,0.059,0.05),GOLD)
	profile([[0.76,0.045,0.018],[0.835,0.097,0.034],[1.226,0.001,0.001]],FABRIC,4)
	stem(Vector3(0,0.78,0.02),Vector3(0,1.12,0.012),0.02,0.001,IVORY)

func staff(_side: int) -> void:
	stem(Vector3(0,-0.75,0),Vector3(0,0.74,0),0.026,0.041,BRONZE)
	bead(Vector3(0,-0.76,0),Vector3(0.037,0.059,0.037),TRIM)
	bead(Vector3(0,0.893,0),Vector3.ONE*0.101,FABRIC)
	for i in 16:
		var start := i*TAU/16
		var finish := (i+1)*TAU/16
		stem(Vector3(0.181*cos(start),0.893+0.181*sin(start),0),Vector3(0.181*cos(finish),0.893+0.181*sin(finish),0),0.022,0.022,GOLD)
		stem(Vector3(0.204*cos(start),0.893+0.066*cos(start),0.141*sin(start)),Vector3(0.204*cos(finish),0.893+0.066*cos(finish),0.141*sin(finish)),0.014,0.014,TRIM)

func bow(_side: int) -> void:
	for s in [-1,1]:
		for i in range(8):
			var a := i*0.125
			var b := (i+1)*0.125
			stem(Vector3(-0.26*a*a,s*0.63*a,0),Vector3(-0.26*b*b,s*0.63*b,0),0.037-0.02*a,0.037-0.02*b,FABRIC if i%4 else GOLD)
		bead(Vector3(-0.26,0.64*s,0),Vector3(0.029,0.055,0.023),TRIM)
	stem(Vector3(-0.26,-0.63,0),Vector3(-0.26,0.63,0),0.004,0.004,IVORY)

func fists(_side: int) -> void:
	bead(Vector3.ZERO,Vector3(0.104,0.137,0.118),FABRIC)
	for n in range(4):
		bead(Vector3(0.064-n*0.041,0.115,0.045),Vector3(0.029,0.046,0.039),GOLD)
	bead(Vector3(0,0,0.099),Vector3(0.059,0.086,0.029),GEM,4)
