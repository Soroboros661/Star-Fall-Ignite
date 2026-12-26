extends Node2D
## Rigid equipment is a separate sprite. The weapon pivots around the grip
## of each painted key pose, which is independent of the ankle anchor.
const Astral = preload("res://scripts/astral_ui.gd")
const Art = preload("res://scripts/relic_art.gd")
const Gear = preload("res://scripts/armory.gd")
const Company = preload("res://scripts/company.gd")
const Stance = preload("res://scripts/stance.gd")
const ORIGINAL := {
	"traveler":preload("res://art/company/traveler_plain.png"),
	"nysera":preload("res://art/nysera_stances.png"),
	"kaia":preload("res://art/company/kaia_plain.png"),
	"liora":preload("res://art/company/liora_plain.png"),
	"selene":preload("res://art/company/selene_plain.png")
}
const ATLAS := {
	"traveler":preload("res://art/company/traveler_combat.png"),
	"nysera":preload("res://art/company/nysera_combat.png"),
	"kaia":preload("res://art/company/kaia_combat.png"),
	"liora":preload("res://art/company/liora_combat.png"),
	"selene":preload("res://art/company/selene_combat.png")
}
# Normal and costume frames have different hand anchors and gutters.
const GRIPS := {
	"traveler":[Vector2(346,208),Vector2(1030,205),Vector2(1389,168)],
	"nysera":[Vector2(364,244),Vector2(1018,235),Vector2(1400,221)],
	"kaia":[Vector2(359,228),Vector2(1048,218),Vector2(1398,190)],
	"selene":[Vector2(362,215),Vector2(1019,226),Vector2(1384,186)],
	"liora":[Vector2(345,209),Vector2(1035,201),Vector2(1385,174)]
}
const SUPPORT := {
	"traveler":[Vector2(192,288),Vector2(644,290),Vector2(1337,248)],
	"nysera":[Vector2(192,306),Vector2(649,311),Vector2(1334,287)],
	"kaia":[Vector2(201,284),Vector2(654,290),Vector2(1347,265)],
	"selene":[Vector2(191,296),Vector2(633,309),Vector2(1315,254)],
	"liora":[Vector2(193,283),Vector2(640,281),Vector2(1336,242)]
}
# Last solid sole pixel, measured independently per pose and outfit.
const SOLES := {
	"traveler":[987,986,987,491,490,489,991,991,991,1526,1527,1526],
	"nysera":[984,987,986,497,496,498,998,996,994,1520,1519,1519],
	"kaia":[986,985,987,494,493,494,1001,999,1001,1527,1527,1527],
	"selene":[978,978,978,498,497,498,998,996,996,1518,1518,1518],
	"liora":[990,990,990,498,499,499,991,994,995,1527,1527,1528]
}
const GUTTERS := {
	"traveler":[[404,0,404,435,432,610,432,806,491,893,491,1024],[1071,0,1071,233,975,351,994,773,1086,972,1086,1024]],
	"nysera":[[470,0,470,1024],[1070,0,1070,1024]],
	"kaia":[[459,0,459,805,504,935,504,1024],[1090,0,1090,259,1013,502,1013,777,1084,946,1084,1024]],
	"liora":[[413,0,413,747,488,941,488,1024],[1095,0,1095,272,964,499,993,767,1085,931,1085,1024]],
	"selene":[[432,0,432,825,486,952,486,1024],[1064,0,1064,270,978,507,978,778,1038,962,1038,1024]]
}
const ANCHORS := [Vector2(235,985),Vector2(760,985),Vector2(1285,985)]
const DRESSED := [Vector2(155,493),Vector2(506,493),Vector2(862,493)]
const HEIGHTS := {"traveler":291.0,"nysera":278.0,"kaia":293.0,"selene":282.0,"liora":273.0}
const LENGTH := {"bow":178.0,"staff":199.0,"spear":232.0,"axe":136.0,"dagger":73.0,"sword":139.0,"greatsword":168.0,"fists":38.0}
const POISE := {"bow":0.07,"staff":0.05,"spear":0.41,"axe":0.43,"dagger":0.69,"sword":0.38,"greatsword":0.32,"fists":0.72}
const IMPACT := {"bow":0.03,"staff":0.63,"spear":1.51,"axe":2.12,"dagger":1.54,"sword":1.93,"greatsword":2.05,"fists":1.58}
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
var motion := Vector3.ONE

static func needed(unit: Dictionary) -> bool:
	if not unit.has("id") or not Company.HEROES.has(unit.id): return false
	var worn_: Dictionary = unit.get("worn",{})
	if not worn_.is_empty() and (Art.look(worn_)>=0 or worn_.has("off_hand") or worn_.has("leggings") or worn_.has("feet") or worn_.has("chest")): return true
	if worn_.has("main_hand") and worn_.main_hand not in ["survival_blade","hunter_blade","starblade"]: return true
	return unit.get("weapon","") != Company.HEROES[unit.id].weapon

func setup(member: Dictionary) -> void:
	id = member.id
	weapon = member.weapon
	worn = member.worn
	look = Art.look(worn)
	add_child(art)
	add_child(side)
	add_child(glove)
	add_child(grip)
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
	set_pose(0)

func set_pose(next: int, impulse := 0.0) -> void:
	pose = next
	speed = impulse
	var points := PackedVector2Array()
	var anchor: Vector2
	var palm: Vector2
	var other: Vector2
	var span: Rect2
	var height: float = HEIGHTS[id]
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
		var top := Vector2(x[next],y[look])
		var end := Vector2(x[next+1],y[look+1])
		span = Rect2(top,end-top)
		points = PackedVector2Array([top,Vector2(end.x,top.y),end,Vector2(top.x,end.y)])
		anchor = DRESSED[next]+Vector2(0,[0,504,1028][look])
		palm = Vector2([227,655,927][next],[[128,124,115],[609,609,599],[1122,1120,1110]][look][next])
		other = Vector2([142,463,896][next],[170,174,155][next]+[0,484,1001][look])
		art.scale = Vector2.ONE*height/(459.0 if look == 0 else 476.0)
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
	side.rotation = -0.18 if next!=2 else 0.1

func guard(value: bool) -> void:
	if guarded == value: return
	guarded = value
	if not value: rest()
	elif not Astral.reduced_motion: set_pose(2,-0.14)

func rest() -> void:
	set_pose(2 if guarded else 0,0.23)
	grip.rotation = POISE[weapon]
	airborne = 0.0

func act(action: String) -> void:
	if sequence: sequence.kill()
	rest()
	if Astral.reduced_motion: return
	if action=="Guard":
		set_pose(2,0.33)
		grip.rotation = -0.25
		return
	sequence = create_tween()
	set_pose(2,-0.24)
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
	var high := weapon in ["staff","bow"]
	var prep := -0.12 if high else -0.53
	sequence.tween_property(grip,"rotation",prep,0.10)
	sequence.tween_callback(set_pose.bind(1,-0.29))
	sequence.tween_property(grip,"rotation",float(IMPACT[weapon]),0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	sequence.tween_interval(0.069)
	sequence.tween_property(grip,"rotation",POISE[weapon],0.131).set_trans(Tween.TRANS_SINE)
	sequence.tween_callback(rest)

func _process(delta: float) -> void:
	position.y = -airborne
	if Astral.reduced_motion:
		time = 0.0
		speed = 0.0
		offset_y = 0.0
	else:
		time += delta*[1.07,1.0,1.15,0.78,1.04][Company.ORDER.find(id)]
		var remain := minf(delta,0.1)
		while remain > 0.000001:
			var step := minf(1.0/120.0,remain)
			speed -= (370.0*offset_y+10.0*speed)*step
			offset_y = clampf(offset_y+speed*step,-0.018,0.018)
			remain -= step
	var lift := 0.004*sin(time*2.53)
	grip.offset.x = lift*grip.texture.get_width()*0.55
	art.material.set_shader_parameter("lift",lift)
	art.material.set_shader_parameter("bounce",0.0 if id=="traveler" else (offset_y+0.003*sin(time*3.9))*motion.y)
	art.material.set_shader_parameter("sway",sin(time*2.76)*0.009*motion.x)
	art.material.set_shader_parameter("drift",sin(time*1.81)*0.015*motion.z)
