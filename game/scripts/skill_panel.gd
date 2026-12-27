extends PanelContainer
const Astral = preload("res://scripts/astral_ui.gd")
const Company = preload("res://scripts/company.gd")
const SIGNAL = preload("res://art/company/signal_glyphs.png")
const ENCORE = preload("res://art/company/encore_glyphs.png")
const CINDER = preload("res://art/company/cinder_glyphs.png")
const TIDE = preload("res://art/company/tide_glyphs.png")
const SHEET = preload("res://art/company/glyphs.png")
signal selected(index: int)
signal cancelled
var choices: Array[Button] = []

static func icon(id: String, index: int) -> AtlasTexture:
	if id in ["luma","kesh"]:
		var size_ := SIGNAL.get_size()/Vector2(4,2)
		return Astral.region(SIGNAL,Rect2(Vector2(index,0 if id=="luma" else 1)*size_,size_))
	if id in ["pip","rue"]:
		var frame := ENCORE.get_size()/Vector2(4,2)
		return Astral.region(ENCORE,Rect2(Vector2(index,0 if id=="pip" else 1)*frame,frame))
	if id=="branna":
		var glyph_size := CINDER.get_size()/Vector2(4,2)
		return Astral.region(CINDER,Rect2(Vector2(index,0)*glyph_size,glyph_size))
	if id in ["veyra","oriel"]:
		var tile := TIDE.get_size()/Vector2(4,2)
		return Astral.region(TIDE,Rect2(Vector2(index,0 if id=="veyra" else 1)*tile,tile))
	var unit := SHEET.get_size()/Vector2(4,5)
	return Astral.region(SHEET,Rect2(Vector2(index,maxi(0,Company.ORDER.find(id)))*unit,unit))

static func row(parent: Control, id: String, index: int, callable: Callable, width: int, cost: bool, focus := 2) -> Button:
	var data: Array = Company.SPELLS[id][index]
	var button := Astral.action(parent,"",callable,width,84)
	button.disabled = focus < data[1]
	var hue := Company.tint(id) if not button.disabled else Color("#949fae")
	Astral.accent(button,hue)
	var glyph := TextureRect.new()
	glyph.texture = icon(id,index)
	glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.size = Vector2(64,64)
	glyph.position = Vector2(15,10)
	button.add_child(glyph)
	var label := Astral.label(data[0],22,hue)
	label.position = Vector2(94,10)
	button.add_child(label)
	var detail := Astral.label(data[3],17,Color("#dbdfe5"))
	detail.position = Vector2(94,45)
	button.add_child(detail)
	if cost:
		var badge := Astral.label("◆".repeat(data[1]),20,Astral.GOLD if not button.disabled else Color("#788794"))
		badge.position = Vector2(width-67,13)
		button.add_child(badge)
	for item in button.get_children():
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if button.disabled: item.modulate.a = 0.68
	return button

func begin(id: String, focus: int) -> void:
	position = Vector2(72,98)
	var column := VBoxContainer.new()
	add_child(column)
	column.add_theme_constant_override("separation",7)
	var head := Astral.heading_row(column,Company.HEROES[id].job,cancelled.emit)
	head.get_child(0).add_theme_font_size_override("font_size",24)
	for i in 4:
		choices.append(row(column,id,i,selected.emit.bind(i),522,true,focus))
	choices[0].grab_focus()
	Astral.reveal(self)
