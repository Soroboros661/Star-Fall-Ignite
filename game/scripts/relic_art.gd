extends RefCounted
const Art = preload("res://scripts/illustration.gd")
const Astral = preload("res://scripts/astral_ui.gd")
const Gear = preload("res://scripts/armory.gd")
const BLADES = preload("res://art/company/weapons.png")
const RADIANT = preload("res://art/company/radiant.png")
const VERDANT = preload("res://art/company/verdant.png")
const HEIRLOOMS = preload("res://art/company/heirlooms.png")
const IMPLEMENTS = preload("res://art/company/implements.png")
const RELICS = preload("res://art/company/relics.png")
const LOOKS := {
	"luma":preload("res://art/company/luma_looks.png"),
	"kesh":preload("res://art/company/kesh_looks.png"),
	"branna":preload("res://art/company/branna_looks.png"),
	"pip":preload("res://art/company/pip_looks.png"),
	"rue":preload("res://art/company/rue_looks.png"),
	"veyra":preload("res://art/company/veyra_looks.png"),
	"oriel":preload("res://art/company/oriel_looks.png"),
	"nysera":preload("res://art/company/nysera_looks.png"),
	"traveler":preload("res://art/company/traveler_looks.png"),
	"kaia":preload("res://art/company/kaia_looks.png"),
	"selene":preload("res://art/company/selene_looks.png"),
	"liora":preload("res://art/company/liora_looks.png")
}
# Palm centers in source pixels, ordered as signature, hare, plate and jester.
# Costume coordinates are local to their 512x1024 column.
const GRIPS := {
	"luma":[Vector4(242,756,814,757),Vector4(127,531,480,532),Vector4(108,533,465,533),Vector4(97,533,441,531)],
	"kesh":[Vector4(254,779,803,780),Vector4(120,530,452,530),Vector4(122,529,441,528),Vector4(90,526,426,526)],
	"branna":[Vector4(324,746,739,745),Vector4(172,522,450,522),Vector4(145,519,418,517),Vector4(131,523,394,524)],
	"pip":[Vector4(165,786,856,799),Vector4(83,522,467,531),Vector4(50,518,465,524),Vector4(69,525,450,526)],
	"rue":[Vector4(317,812,822,812),Vector4(122,559,436,560),Vector4(124,552,419,554),Vector4(106,561,407,562)],
	"veyra":[Vector4(320,754,769,753),Vector4(160,517,432,512),Vector4(148,515,423,514),Vector4(124,518,413,519)],
	"oriel":[Vector4(346,728,730,722),Vector4(159,510,416,511),Vector4(171,514,422,511),Vector4(133,511,413,511)],
	"traveler":[Vector4(340,744,765,737),Vector4(175,508,444,511),Vector4(120,512,409,510),Vector4(102,505,367,505)],
	"nysera":[Vector4(338,741,748,733),Vector4(157,516,420,514),Vector4(133,515,404,515),Vector4(115,516,388,516)],
	"kaia":[Vector4(322,750,769,748),Vector4(170,522,454,520),Vector4(143,520,435,520),Vector4(109,518,411,519)],
	"selene":[Vector4(309,748,744,749),Vector4(172,518,427,517),Vector4(141,516,424,517),Vector4(112,517,386,517)],
	"liora":[Vector4(308,750,745,739),Vector4(170,516,434,515),Vector4(123,510,412,511),Vector4(98,510,379,510)]
}

static func palm(id: String, outfit: int, main: bool) -> Vector2:
	var pair: Vector4 = GRIPS[id][outfit+1]
	if Art.use_ink(id,outfit): pair = Art.SIGNATURE[id][2] if outfit<0 else Art.COSTUMES[id][outfit][2]
	return Vector2(pair.x,pair.y) if main else Vector2(pair.z,pair.w)

static func cell(sheet: Texture2D, i: int) -> AtlasTexture:
	var grid := Vector2(4,2 if sheet in [BLADES,HEIRLOOMS] else 4)
	var unit := sheet.get_size()/grid
	if sheet in [RADIANT,VERDANT,IMPLEMENTS]:
		var ys := [0,314,625,939,1254]
		if sheet==VERDANT: ys = [0,312,611,938,1254]
		var xs := [0,331,629,941,1254] if sheet==IMPLEMENTS else [0,313,627,940,1254]
		var row := i/4
		var col := i%4
		return Astral.region(sheet,Rect2(xs[col]+1,ys[row]+1,xs[col+1]-xs[col]-2,ys[row+1]-ys[row]-2))
	return Astral.region(sheet,Rect2(Vector2(i%4,i/4)*unit,unit).grow(-2))

static func glyph(slot: String, key := "") -> AtlasTexture:
	var spec: Dictionary = Gear.library().get(key,{})
	match slot:
		"main_hand":
			var kind := maxi(0,Gear.WEAPONS.find(spec.get("type","sword")))
			if key in Gear.HEIRLOOMS: return cell(HEIRLOOMS,kind)
			if key=="" or key in Gear.LEGACY: return cell(BLADES,kind)
			var tier: int = spec.tier
			return cell(VERDANT if tier in [1,3] else RADIANT,kind+(8 if tier>=3 else 0))
		"off_hand":
			if key=="": return cell(RELICS,0)
			return cell(IMPLEMENTS,Gear.SIDE.find(spec.type)+4*(spec.tier-1))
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

# Only the plate drawings have a matching metal mask. Never dye the
# signature/action sheets, or override a deliberately chosen costume.
static func surface(material: ShaderMaterial, worn: Dictionary, detailed := false) -> void:
	var plate := not worn.has("cosmetic") and look(worn)==1
	for slot in ["chest","leggings","feet"]:
		var color := Color.TRANSPARENT
		if worn.has("cosmetic"):
			if not detailed: color = shade(worn.cosmetic)
		elif plate and worn.has(slot):
			color = shade(worn[slot])
		material.set_shader_parameter(slot,color)

static func bow_center(key: String) -> float:
	if key in Gear.HEIRLOOMS: return 0.323
	return {"w50":0.36,"w51":0.446,"w52":0.418,"w53":0.434}.get(key,0.418)

static func position_hand(node: Sprite2D, key: String, id: String, size: Vector2, outfit: int, main: bool, stow := false) -> void:
	node.visible = key!=""
	if not node.visible: return
	var item: Dictionary = Gear.library()[key]
	var kind: String = item.type
	var grip := palm(id,outfit,main)
	node.texture = glyph(item.slot,key)
	node.position = grip-size*Vector2(0.5,1.0)
	node.rotation = 0
	node.offset = Vector2.ZERO
	node.flip_h = false
	node.show_behind_parent = false
	var length := 0.19
	var pivot := Vector2(0.5,0.5)
	if kind=="fists":
		# The knuckles face down and the cuff covers the end of the sleeve.
		length = 0.113
		node.flip_h = not main
		node.rotation = PI+(0.10 if main else -0.10)
		pivot.y = 0.32
	elif main:
		length = {"sword":0.49,"greatsword":0.54,"axe":0.43,"dagger":0.289,"staff":0.79,"bow":0.55,"spear":0.88}[kind]
		pivot.y = 0.81
		node.rotation = -2.74
		if kind in ["staff","spear","bow"]:
			node.rotation = -0.29 if kind!="bow" else -0.08
			pivot.y = 0.51
			if kind=="bow":
				pivot.x = bow_center(key)
		elif kind=="axe": pivot.y = 0.77
		elif kind=="dagger": node.rotation = -2.6
		if item.tier==1 and kind=="sword": pivot.x = 0.55
		if key in Gear.HEIRLOOMS and kind=="sword": pivot.x = 0.535
		if key=="f6":
			length = 0.73
			pivot.y = 0.54
	else:
		match kind:
			"shield":
				length = 0.222
				pivot.y = 0.54
			"orb":
				length = 0.135
				pivot.y = 0.85
			"tome":
				length = 0.153
				node.rotation = -0.22
				pivot = Vector2(0.26,0.22)
			"quiver":
				length = 0.242
				node.rotation = -0.26
				pivot = Vector2(0.4,0.42)
		if stow:
			# Both gloves are worn. Carry the free-hand item on the belt.
			node.position = Vector2(size.x*0.095,-size.y*0.599)
			pivot = Vector2(0.5,0.26)
			length *= 0.73
			if kind=="shield" or kind=="quiver":
				node.show_behind_parent = true
				node.position = Vector2(size.x*0.20,-size.y*0.72)
				node.rotation = 0.31
				length = 0.28
	node.offset = (Vector2(0.5,0.5)-pivot)*node.texture.get_size()
	node.scale = Vector2.ONE*size.y*length/node.texture.get_height()
	if key=="f6": node.scale.x *= 0.57
	node.modulate = Color.WHITE
