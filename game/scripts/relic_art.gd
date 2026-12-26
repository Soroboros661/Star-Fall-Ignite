extends RefCounted
const Astral = preload("res://scripts/astral_ui.gd")
const Gear = preload("res://scripts/armory.gd")
const BLADES = preload("res://art/company/weapons.png")
const RELICS = preload("res://art/company/relics.png")
const LOOKS := {
	"nysera":preload("res://art/company/nysera_looks.png"),
	"traveler":preload("res://art/company/traveler_looks.png"),
	"kaia":preload("res://art/company/kaia_looks.png"),
	"selene":preload("res://art/company/selene_looks.png"),
	"liora":preload("res://art/company/liora_looks.png")
}
const GRIPS := {
	"traveler":[Vector2(0.334,0.485),Vector2(0.75,0.478)],
	"nysera":[Vector2(0.345,0.49),Vector2(0.699,0.49)],
	"kaia":[Vector2(0.312,0.496),Vector2(0.752,0.49)],
	"selene":[Vector2(0.341,0.50),Vector2(0.694,0.503)],
	"liora":[Vector2(0.308,0.503),Vector2(0.71,0.493)]
}

static func cell(sheet: Texture2D, i: int) -> AtlasTexture:
	var grid := Vector2(4,2 if sheet == BLADES else 4)
	var unit := sheet.get_size()/grid
	return Astral.region(sheet,Rect2(Vector2(i%4,i/4)*unit,unit).grow(-2))

static func glyph(slot: String, key := "") -> AtlasTexture:
	var spec: Dictionary = Gear.library().get(key,{})
	match slot:
		"main_hand": return cell(BLADES,maxi(0,Gear.WEAPONS.find(spec.get("type","sword"))))
		"off_hand": return cell(RELICS,maxi(0,Gear.SIDE.find(spec.get("type","shield"))))
		"cosmetic": return cell(RELICS,8+maxi(0,Gear.COSTUMES.find(key)))
	return cell(RELICS,2+Gear.SLOTS.find(slot))

static func gem(id: String) -> AtlasTexture:
	return cell(RELICS,Gear.GEMS[id][3])

static func look(worn: Dictionary) -> int:
	if worn.has("cosmetic"): return {"moon_hare":0,"solar_guard":1,"harlequin":2}[worn.cosmetic]
	if worn.has("chest") and worn.chest != "field_coat": return 1
	return -1

static func shade(key: String) -> Color:
	if key == "": return Color.TRANSPARENT
	var spec: Dictionary = Gear.library()[key]
	if spec.set!="": return Color(Gear.SETS[spec.set][1])
	if key == "field_coat": return Color("#639d99")
	if key in Gear.COSTUMES: return [Color("#86a0fe"),Color("#e46e88"),Color("#ffbd5b")][Gear.COSTUMES.find(key)]
	return Color(Gear.COLORS[spec.tier])

static func surface(material: ShaderMaterial, worn: Dictionary, detailed := false) -> void:
	for slot in ["chest","leggings","feet"]:
		var color := Color.TRANSPARENT
		if worn.has("cosmetic"):
			if not detailed: color = shade(worn.cosmetic)
		elif worn.has(slot):
			color = shade(worn[slot])
		material.set_shader_parameter(slot,color)

static func position_hand(node: Sprite2D, key: String, id: String, size: Vector2, outfit: int, main: bool) -> void:
	node.visible = key!=""
	if not node.visible: return
	var item: Dictionary = Gear.library()[key]
	var kind: String = item.type
	var grip: Vector2 = GRIPS[id][0 if main else 1]
	if outfit >= 0:
		grip = Vector2(0.257 if main else 0.811,0.502)
		if id=="kaia": grip.x += 0.045 if main else 0.04
		if id=="traveler": grip.x += 0.079 if main else 0.03
	var at := size*(grip-Vector2(0.5,1.0))
	node.texture = glyph(item.slot,key)
	node.position = at
	node.rotation = 0
	node.offset = Vector2.ZERO
	var length := 0.222
	if main:
		length = {"sword":0.47,"greatsword":0.54,"axe":0.45,"dagger":0.29,"staff":0.76,"bow":0.53,"spear":0.78,"fists":0.141}[kind]
		var anchor := 0.835
		if kind in ["sword","greatsword","dagger","axe"]:
			node.rotation = -2.73
		if kind in ["staff","spear","bow"]:
			node.rotation = -0.14
			anchor = 0.53
		if kind == "fists":
			node.rotation = -2.97
			anchor = 0.39
		node.offset.y = (0.5-anchor)*node.texture.get_height()
	else:
		match kind:
			"shield": length = 0.282
			"orb":
				length = 0.152
				node.position += size*Vector2(0.075,-0.085)
			"tome":
				length = 0.168
				node.rotation = -0.18
			"quiver":
				length = 0.278
				node.position += size*Vector2(0.0,0.06)
	node.scale = Vector2.ONE*size.y*length/node.texture.get_height()
	node.modulate = Color.WHITE.lerp(shade(key),0.35)
