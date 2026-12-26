extends PanelContainer
const Astral = preload("res://scripts/astral_ui.gd")
const HeroView = preload("res://scripts/hero_view.gd")
const Loadout = preload("res://scripts/loadout.gd")
const Art = preload("res://scripts/relic_art.gd")
const Gear = preload("res://scripts/armory.gd")
const Progress = preload("res://scripts/progress.gd")
const Company = preload("res://scripts/company.gd")
const Stage = preload("res://scripts/wardrobe_stage.gd")
const PAGE := 4
signal closed
signal changed
var data: Progress
var hero := ""
var slot := ""
var item := ""
var page := 0
var choices: Array = []
var sheet := Control.new()
var view := HeroView.new()
var slots := {}
var candidates := []
var selector := {}
var counter: Label
var stats: Label
var page_title: Label
var detail: Label
var effect: Label
var comparison: Label
var label: Label
var previous: Button
var next: Button
var optimize: Button
var equip: Button
var sockets: Button
var buy: Button
var modal: Control
var socket_index := 0
var gem_options := {}
var suspended: Array[Button] = []
var preview := {}

func text(parent: Control, value: String, x: int, y: int, width: int, font := 19, color := Color("#e5e6ec")) -> Label:
	var line := Astral.label(value,font,color)
	parent.add_child(line)
	line.position = Vector2(x,y)
	line.size.x = width
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return line

func button(parent: Control, value: String, callback: Callable, x: int, y: int, w: int, h: int, color := Astral.MINT) -> Button:
	var b := Astral.action(parent,value,callback,w,h)
	b.add_theme_font_size_override("font_size",19)
	b.position = Vector2(x,y)
	Astral.accent(b,color)
	if w<150:
		for state in ["normal","hover","pressed","focus","disabled"]:
			var style := b.get_theme_stylebox(state).duplicate() as StyleBoxFlat
			style.content_margin_left = 8
			style.content_margin_right = 8
			b.add_theme_stylebox_override(state,style)
		b.size = Vector2(w,h)
	return b

func cell(parent: Control, callback: Callable, x: int, y: int, width: int, height: int) -> Button:
	var b := button(parent,"",callback,x,y,width,height)
	var art := TextureRect.new()
	art.position = Vector2(10,5)
	art.size = Vector2(height-10,height-10)
	art.mouse_filter = MOUSE_FILTER_IGNORE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b.add_child(art)
	text(b,"",height+9,7,width-height-17,18)
	text(b,"",height+9,32,width-height-17,16)
	return b

func begin(p: Progress, id := "") -> void:
	data = p
	position = Vector2(18,13)
	sheet.custom_minimum_size = Vector2(1208,670)
	add_child(sheet)
	var title := Astral.heading("Armory")
	title.position = Vector2(0,1)
	title.add_theme_font_size_override("font_size",31)
	sheet.add_child(title)
	var step := mini(143,758/data.state.party.size())
	for i in range(data.state.party.size()):
		var key: String = data.state.party[i]
		selector[key] = button(sheet,Company.HEROES[key].name,select_hero.bind(key),140+i*step,0,step-5,51)
		if step<120: selector[key].add_theme_font_size_override("font_size",16)
		var tab: Button = selector[key]
		tab.clip_text = true
		# Reset the minimum inherited from the full-size default theme before
		# the tab is laid out. Leave touch gaps between adjacent names.
		tab.size = Vector2(step-5,51)
		if step<90:
			tab.text = ""
			tab.icon = Astral.region(HeroView.ART[key],HeroView.FACES[key])
			tab.expand_icon = true
			tab.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tab.tooltip_text = Company.HEROES[key].name
	button(sheet,"Supplies",show_supplies,903,0,149,51)
	button(sheet,"Return",closed.emit,1061,0,146,51,Astral.GOLD)
	var stage := Stage.new()
	sheet.add_child(stage)
	stage.position = Vector2(0,69)
	stage.custom_minimum_size = Vector2(395,533)
	stage.size = stage.custom_minimum_size
	stage.add_child(view)
	view.size = Vector2(395,513)
	label = text(sheet,"",0,609,395,20,Astral.GOLD)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats = text(sheet,"",0,638,395,18,Astral.MINT)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in range(Gear.SLOTS.size()):
		var key: String = Gear.SLOTS[i]
		slots[key] = cell(sheet,select_slot.bind(key),409,69+76*i,284,69)
		slots[key].get_child(1).text = Gear.LABELS[i]
		slots[key].get_child(2).add_theme_font_size_override("font_size",17)
	button(sheet,"Stats & sets",show_stats,409,609,139,55)
	optimize = button(sheet,"Auto-equip",auto_equip,553,609,140,55,Astral.GOLD)
	optimize.add_theme_font_size_override("font_size",18)
	page_title = text(sheet,"",713,81,246,21,Astral.GOLD)
	previous = button(sheet,"‹",flip.bind(-1),963,68,67,49)
	next = button(sheet,"›",flip.bind(1),1139,68,67,49)
	counter = text(sheet,"",1031,81,109,19)
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in PAGE:
		candidates.append(cell(sheet,choose.bind(i),711,127+65*i,496,60))
	detail = text(sheet,"",713,397,495,21,Astral.GOLD)
	effect = text(sheet,"",713,435,492,18)
	effect.add_theme_constant_override("line_spacing",2)
	comparison = text(sheet,"",713,538,493,17,Astral.MINT)
	equip = button(sheet,"Equip",wear,711,603,245,58,Astral.GOLD)
	sockets = button(sheet,"Gems",open_sockets.bind(0),964,603,243,58)
	buy = button(sheet,"",purchase,711,603,496,58,Astral.GOLD)
	select_hero(id if id in data.state.party else Company.active(data.state)[0])
	selector[hero].grab_focus()

func select_hero(id: String) -> void:
	hero = id
	for key in selector:
		var tab: Button = selector[key]
		Astral.accent(tab,Astral.GOLD if key == hero else Company.tint(key))
		if tab.icon:
			for mode in ["normal","hover","focus","pressed"]:
				var style := tab.get_theme_stylebox(mode) as StyleBoxFlat
				style.set_content_margin_all(3)
				if key==hero: style.bg_color = Color("#644b31")
	select_slot("main_hand" if slot=="" else slot)

func select_slot(key: String) -> void:
	slot = key
	var equipped := Gear.loadout(data.state,hero)
	item = equipped.get(slot,"")
	choices.clear()
	for candidate in Gear.library():
		if Gear.catalog[candidate].slot!=slot: continue
		if Gear.has(data.state,candidate) or slot=="cosmetic": choices.append(candidate)
	choices.sort_custom(func(a,b): return Gear.catalog[a].tier>Gear.catalog[b].tier)
	if item=="" and not choices.is_empty(): item = choices[0]
	page = maxi(0,choices.find(item))/PAGE
	refresh()

func flip(step: int) -> void:
	page = clampi(page+step,0,maxi(0,(choices.size()-1)/PAGE))
	if not choices.is_empty(): item = choices[page*PAGE]
	refresh()
	if step > 0 and next.disabled or step < 0 and previous.disabled: candidates[0].grab_focus()

func choose(row: int) -> void:
	var index := row+page*PAGE
	if index >= choices.size(): return
	item = choices[index]
	refresh()

func refresh() -> void:
	var s := data.state
	var equipped := Gear.loadout(s,hero)
	preview = equipped.duplicate()
	if item!="": preview[slot] = item
	var shown := Gear.bonuses(s,preview)
	var base := Gear.bonuses(s,equipped)
	Progress.Tales.bonus(s,hero,shown)
	Progress.Tales.bonus(s,hero,base)
	Progress.Wake.bonus(s,hero,shown)
	Progress.Wake.bonus(s,hero,base)
	var unit := Company.member(hero,data.party_level(),shown)
	view.show_hero(hero,preview)
	label.text = "%s    ·    %s" % [unit.name,Company.HEROES[hero].job]
	if preview != equipped: label.text += "    /    Preview"
	stats.text = "Lv %d    ·    %d HP    ·    %d ATK    ·    %d%% armor" % [Progress.Wake.level(s,hero),unit.hp,unit.attack,mini(60,shown.get("armor",0))]
	for key in Gear.SLOTS:
		var worn: String = equipped.get(key,"")
		var row: Button = slots[key]
		row.get_child(0).texture = Art.glyph(key,worn)
		row.get_child(0).modulate.a = 0.4 if worn=="" else 1.0
		row.get_child(2).text = Gear.display(s,worn) if worn!="" else ("Class default" if key=="main_hand" else "Empty")
		row.get_child(2).modulate = Color(Gear.COLORS[Gear.catalog[worn].tier]) if worn!="" else Color("#94a3b7")
		Astral.accent(row,Astral.GOLD if key == slot else Color("#697e93"))
	page_title.text = "%s    /    %d" % [Gear.LABELS[Gear.SLOTS.find(slot)],choices.size()]
	counter.text = "%d of %d" % [page+1,maxi(1,ceili(choices.size()/float(PAGE)))]
	previous.disabled = page <= 0
	next.disabled = (page+1)*PAGE >= choices.size()
	for i in range(PAGE):
		var row: Button = candidates[i]
		var index := page*PAGE+i
		row.visible = index < choices.size()
		if not row.visible: continue
		var id: String = choices[index]
		var spec: Dictionary = Gear.catalog[id]
		var tint := Color(Gear.COLORS[spec.tier])
		row.get_child(0).texture = Art.glyph(slot,id)
		row.get_child(0).modulate = Color.WHITE.lerp(Art.shade(id),0.26)
		row.get_child(1).text = ("◆   " if item==id else "")+Gear.display(s,id)
		row.get_child(1).modulate = tint
		var owner := Gear.holder(s,id)
		var tag := "  ·  "+str(Company.HEROES[owner].name) if owner!="" else ""
		if spec.type in Loadout.FAVOR[hero]: tag += "   ◆ Fit"
		if not Gear.has(s,id): tag = "  ·  Tailor"
		row.get_child(2).text = Gear.RARITY[spec.tier]+"  ·  "+spec.type.capitalize()+tag
		if spec.holes>0: row.get_child(2).text += "  ·  "+"◇".repeat(spec.holes)
		Astral.accent(row,Astral.GOLD if item==id else Color("#536c86"))
	equip.visible = item!="" and Gear.has(s,item)
	sockets.visible = equip.visible
	buy.visible = item!="" and not equip.visible
	if item == "":
		detail.text = "No gear in this slot"
		effect.text = "Patrol with Nysera in Emberfall to find equipment and gems."
		comparison.text = ""
		return
	var info: Dictionary = Gear.catalog[item]
	var color := Color(Gear.COLORS[info.tier])
	detail.text = Gear.display(s,item)+"    /    "+Gear.RARITY[info.tier]
	detail.modulate = color
	var extra := Gear.affixes(s,item)
	var lines := PackedStringArray([Gear.summary(Gear.base_stats(s,item))])
	if not extra.is_empty(): lines.append("Roll    "+Gear.summary(extra))
	if slot in ["main_hand","off_hand"]: lines.append(Loadout.best_for(info.type))
	if info.set!="":
		var set_spec: Array = Gear.SETS[info.set]
		var count := Gear.pieces(preview,info.set)
		lines.append("%s   %d/4    ·    +%d %s%s" % [set_spec[0],count,set_spec[3],Gear.STATS[set_spec[2]],"   ACTIVE" if count==4 else ""])
	if info.holes>0:
		var gems := PackedStringArray()
		for stone in Gear.stones(s,item): gems.append(stone.capitalize() if stone!="" else "Open")
		lines.append("Sockets    "+"    /    ".join(gems))
	if slot=="cosmetic": lines.append("Covers the armor without removing its stats.")
	effect.text = "\n".join(lines)
	effect.add_theme_font_size_override("font_size",16 if Array(lines).any(func(part: String): return part.length()>53) else 18)
	var delta := {}
	for key in Gear.STATS: delta[key] = shown.get(key,0)-base.get(key,0)
	var owner := Gear.holder(s,item)
	comparison.text = "Equipped  ·  "+Gear.summary(Gear.attributes(s,item)) if owner==hero else "Change    "+Gear.summary(delta,true)
	equip.text = "Remove" if owner==hero else ("Take from "+Company.HEROES[owner].name if owner!="" else "Equip")
	sockets.disabled = info.holes == 0
	sockets.text = "Gems    /    %d" % info.holes if info.holes>0 else "No sockets"
	if buy.visible:
		buy.text = "Tailor    ·    %d credits   /   %d owned" % [price(),s.credits]
		buy.disabled = s.credits<price()
		comparison.text = "Earn credits by clearing patrols or selling crops."

func auto_equip() -> void:
	if is_instance_valid(modal): return
	var before := Gear.loadout(data.state,hero).duplicate()
	if not data.commit_change(Loadout.equip_best,[hero]):
		comparison.text = "Could not save this loadout."
		return
	var worn := Gear.loadout(data.state,hero)
	var changes := 0
	for key in worn:
		if worn[key]!=before.get(key): changes += 1
	changed.emit()
	select_slot("main_hand")
	if item!="" and not worn.has("main_hand"):
		item = ""
		refresh()
	comparison.text = "Best available gear for this class is already equipped." if changes==0 else "%s   /   Updated %d slot%s. Other heroes kept their gear." % [Company.HEROES[hero].job,changes,"" if changes==1 else "s"]
	if changes>0: Astral.Score.fx("shield")
	optimize.grab_focus()

func price() -> int:
	return [15,25,35][Gear.COSTUMES.find(item)]

func purchase() -> void:
	if not item in Gear.COSTUMES or Gear.has(data.state,item) or data.state.credits < price(): return
	data.state.credits -= price()
	data.state.gear.found[item] = 1
	if not data.save_game():
		data.state.credits += price()
		data.state.gear.found.erase(item)
		comparison.text = "Unable to save the purchase."
		return
	Astral.Score.fx("award")
	refresh()
	equip.grab_focus()

func wear() -> void:
	if item=="" or not Gear.has(data.state,item): return
	var remove := Gear.holder(data.state,item)==hero
	if not data.wear(hero,slot,"" if remove else item,true):
		comparison.text = "Unable to save this change."
		return
	changed.emit()
	if remove:
		item = ""
		refresh()
		slots[slot].grab_focus()
		detail.text = "Slot cleared"
		effect.text = "Select an item above to try it on."
	else:
		refresh()
		Astral.Score.fx("shield",1.21)
		view.impulse = 0.25

func close_overlay() -> void:
	for b in suspended:
		if is_instance_valid(b): b.focus_mode = FOCUS_ALL
	suspended.clear()
	if is_instance_valid(modal):
		modal.hide()
		modal.queue_free()
		modal = null
	slots[slot].grab_focus()

func overlay(title: String) -> Control:
	close_overlay()
	for b in sheet.get_children():
		if b is Button and b.focus_mode!=FOCUS_NONE:
			suspended.append(b)
			b.focus_mode = FOCUS_NONE
	modal = ColorRect.new()
	modal.color = Color("#02081bbe")
	modal.position = Vector2(-36,-25)
	modal.size = Vector2(1280,720)
	sheet.add_child(modal)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel",Astral.frame(Color("#0c192c"),Astral.LINE,2))
	panel.position = Vector2(190,47)
	panel.size = Vector2(900,627)
	modal.add_child(panel)
	var header := Astral.heading(title)
	header.position = Vector2(31,24)
	panel.add_child(header)
	var close := button(panel,"Done",close_overlay,735,17,136,52,Astral.GOLD)
	close.grab_focus()
	Astral.reveal(panel)
	return panel

func show_supplies() -> void:
	var panel := overlay("Supplies    /    Day %d"%data.state.day)
	text(panel,"%d credits    ·    %d XP    ·    %d finds" % [data.state.credits,data.state.xp,data.state.gear.drops],34,88,800,23,Astral.GOLD)
	text(panel,"Field pack",34,154,375,22,Astral.MINT)
	var y := 205
	for key in Progress.ITEMS:
		if key in Gear.LEGACY: continue
		text(panel,"%s     × %d" % [Progress.ITEMS[key].name,data.state.inventory.get(key,0)],34,y,349,21)
		y += 43
	text(panel,"Loose gems",426,154,420,22,Astral.MINT)
	y = 204
	for stone in Gear.GEMS:
		var spec: Array = Gear.GEMS[stone]
		text(panel,"%s   × %d        +%d %s" % [stone.capitalize(),data.state.gear.gems.get(stone,0),spec[1],Gear.STATS[spec[0]]],426,y,449,20,Color(spec[2]))
		y += 35

func show_stats() -> void:
	var panel := overlay("%s    /    Equipped" % Company.HEROES[hero].name)
	var unit := data.combatant(hero)
	var y := 104
	for key in Gear.STATS:
		var amount := int(unit.bonuses.get(key,0))
		if key=="hp": amount = unit.max_hp
		if key=="attack": amount = unit.attack
		text(panel,"%s     %d" % [Gear.STATS[key],amount],36,y,211,20,Astral.GOLD)
		text(panel,Gear.DESCRIBE[key],226,y,645,19)
		y += 38
	var groups := PackedStringArray()
	for key in Gear.SETS:
		var count := Gear.pieces(unit.worn,key)
		if count>0: groups.append("%s  %d/4" % [Gear.SETS[key][0],count])
	text(panel,"   ·   ".join(groups) if not groups.is_empty() else "Equip four pieces of a matching set to unlock its bonus.",36,544,820,20,Astral.MINT)

func open_sockets(index: int) -> void:
	if item=="" or not Gear.has(data.state,item) or index>=Gear.catalog[item].holes: return
	socket_index = index
	var panel := overlay("Sockets    /    "+str(Gear.catalog[item].name))
	var contents := Gear.stones(data.state,item)
	for i in contents.size():
		var name_ := str(contents[i]).capitalize() if contents[i]!="" else "Empty"
		button(panel,"%d   ·   %s" % [i+1,name_],open_sockets.bind(i),30+i*283,88,270,54,Astral.GOLD if i==index else Astral.MINT)
	var detach := button(panel,"Remove gem",set_gem.bind(""),600,88,270,54)
	detach.disabled = contents[index] == ""
	gem_options.clear()
	for i in range(Gear.GEMS.size()):
		var id: String = Gear.GEMS.keys()[i]
		var spec: Array = Gear.GEMS[id]
		var amount: int = data.state.gear.gems.get(id,0)
		var b := cell(panel,set_gem.bind(id),30+i%3*284,169+i/3*93,270,77)
		b.get_child(0).texture = Art.gem(id)
		b.get_child(0).modulate = Color.WHITE.lerp(Color(spec[2]),0.64)
		b.get_child(1).text = "%s  × %d" % [id.capitalize(),amount]
		b.get_child(2).text = "+%d %s" % [spec[1],Gear.STATS[spec[0]]]
		b.get_child(2).position.y = 42
		Astral.accent(b,Color(spec[2]))
		b.disabled = amount<=0 or contents[index]==id
		if b.disabled: b.modulate.a = 0.51
		gem_options[id] = b
	text(panel,"Select a gem to fill socket %d. Swapping returns the old gem to your pack." % [index+1],32,555,818,20,Astral.MINT)

func set_gem(id: String) -> void:
	if not data.socket(item,socket_index,id): return
	Astral.Score.fx("award",1.21)
	changed.emit()
	close_overlay()
	refresh()
	sockets.grab_focus()
