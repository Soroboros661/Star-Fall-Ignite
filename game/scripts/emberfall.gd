extends PanelContainer
signal patrol_requested
const Astral = preload("res://scripts/astral_ui.gd")
const Progress = preload("res://scripts/progress.gd")
const HeroView = preload("res://scripts/hero_view.gd")
var speaker := HeroView.new()
const TITLES := ["Garden","Market","Nysera"]
enum Page { GARDEN, MARKET, COMPANION }
var progress: Progress
var page := Page.GARDEN
var details := Astral.label("")
var plot_buttons: Array[Button] = []
var tabs: Array[Button] = []
var pages: Array[VBoxContainer] = []
var purchase: Button
var rest_button: Button
var sale: Button
var buy: Button
var gift_button: Button
var notice := Astral.label("",21,Astral.GOLD)
var selected_crop := "sungrain"
var affection := ProgressBar.new()
var affinity := Astral.label("")
var picture: TextureRect
var crop_choices: Array[Button] = []
var status := Astral.label("",22,Astral.MINT)

func begin(data: Progress, initial := Page.GARDEN) -> void:
	progress = data
	position = Vector2(84,48)
	custom_minimum_size = Vector2(1112,624)
	var layout := VBoxContainer.new()
	add_child(layout)
	var header := Astral.heading_row(layout,"Emberfall",queue_free)
	for i in range(TITLES.size()):
		var tab := Astral.action(header,TITLES[i],switch.bind(i),166,58)
		header.move_child(tab,-2)
		tabs.append(tab)
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(details)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",28)
	layout.add_child(columns)
	picture = Astral.image_panel(columns,Vector2(298,408))
	picture.add_child(speaker)
	speaker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.clip_contents = true
	var controls := VBoxContainer.new()
	columns.add_child(controls)
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var choices := HBoxContainer.new()
	controls.add_child(choices)
	for id in ["sungrain","moonroot"]:
		var choice := Astral.action(choices,data.ITEMS[id].name,select_crop.bind(id),357,67)
		choice.icon = Astral.supply(id)
		choice.expand_icon = true
		choice.add_theme_constant_override("icon_max_width",45)
		crop_choices.append(choice)
	controls.add_child(status)
	for i in range(TITLES.size()):
		var section := VBoxContainer.new()
		pages.append(section)
		controls.add_child(section)
	build_garden(pages[Page.GARDEN])
	build_market(pages[Page.MARKET])
	build_companion(pages[Page.COMPANION])
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.custom_minimum_size.y = 56
	layout.add_child(notice)
	switch(initial)
	tabs[page].grab_focus()

func build_garden(parent: VBoxContainer) -> void:
	purchase = Astral.action(parent,"Buy Hearth Cottage and four seeds   •   20 credits",buy_home)
	var plots := GridContainer.new()
	plots.columns = 2
	plots.add_theme_constant_override("h_separation",8)
	plots.add_theme_constant_override("v_separation",8)
	parent.add_child(plots)
	for i in range(4):
		var b := Astral.action(plots,"",tend.bind(i),357,68)
		b.add_theme_font_size_override("font_size",19)
		plot_buttons.append(b)
	rest_button = Astral.action(parent,"Rest until tomorrow",rest_day)

func build_market(parent: VBoxContainer) -> void:
	parent.add_child(Astral.heading("Mira’s provisions"))
	buy = Astral.action(parent,"",trade.bind(true),200,64)
	sale = Astral.action(parent,"",trade.bind(false),200,64)
	parent.add_child(Astral.label("Two Sungrain make one healing flask at the cottage hearth.",20))

func build_companion(parent: VBoxContainer) -> void:
	parent.add_child(affinity)
	affection.max_value = 100
	affection.show_percentage = false
	affection.custom_minimum_size.y = 17
	affection.add_theme_stylebox_override("fill",Astral.frame(Color("#31a9a1"),Astral.MINT))
	parent.add_child(affection)
	gift_button = Astral.action(parent,"",gift,200,64)
	var patrol := Astral.action(parent,"Patrol   •   Level %d     /     +25 XP   +5 credits" % progress.party_level(),start_patrol,200,72)
	Astral.accent(patrol,Astral.GOLD)

func select_crop(id: String) -> void:
	selected_crop = id
	refresh("Selected "+str(progress.ITEMS[id].name)+".")

func switch(index: int) -> void:
	page = index
	for i in range(tabs.size()):
		Astral.accent(tabs[i],Astral.GOLD if i == page else Astral.MINT)
		pages[i].visible = i == page
	Astral.stagger(pages[page])
	match page:
		Page.GARDEN: refresh("Plant a seed, water it each day, then rest to advance growth.")
		Page.MARKET: refresh("Mira: Sungrain grows in two days. Give Moonroot one more day.")
		Page.COMPANION: refresh("Nysera: We can patrol the ridge together. The pass is safer with two.")

func refresh(message: String) -> void:
	var s := progress.state
	var spec: Dictionary = Progress.CROPS[selected_crop]
	var item_name: String = Progress.ITEMS[selected_crop].name
	var stock := int(s.inventory.get(selected_crop,0))
	details.text = "Day %d      /      %d credits      /      Party level %d      /      %d healing flasks" % [s.day,s.credits,progress.party_level(),s.inventory.get("flask",0)]
	status.text = "%s     •     %d seeds     /     %d harvested" % [item_name,s.inventory.get(spec.seed,0),stock]
	for i in range(2):
		Astral.accent(crop_choices[i],Astral.GOLD if selected_crop == ["sungrain","moonroot"][i] else Color("#abc0d6"))
	speaker.visible = page!=Page.GARDEN
	picture.texture = null if speaker.visible else Astral.supply(selected_crop)
	if speaker.visible:
		var who := "nysera" if page==Page.COMPANION else "mira"
		var worn := Progress.Armory.loadout(s,who) if who=="nysera" else {}
		if who!=speaker.id or worn!=speaker.gear: speaker.show_hero(who,worn)
		speaker.speak(message)
	buy.text = "Buy one seed     •     %d credits" % spec.buy
	buy.disabled = s.credits < spec.buy
	sale.text = "Sell one %s     •     +%d credits" % [item_name,spec.sell]
	sale.disabled = stock < 1
	affinity.text = "%s     /     Affinity %d of 100" % [progress.relationship_stage(),s.affection]
	if Astral.reduced_motion: affection.value = s.affection
	else: affection.create_tween().tween_property(affection,"value",float(s.affection),0.25)
	gift_button.text = "Gift %s     •     +%d affinity" % [item_name,8 if selected_crop=="moonroot" else 4]
	if s.gift_day == s.day: gift_button.text = "Gift given today"
	if s.affection>=100: gift_button.text = "Affinity full"
	gift_button.disabled = stock < 1 or s.gift_day == s.day or s.affection>=100
	purchase.visible = not s.farm_owned
	rest_button.disabled = not s.farm_owned
	for i in range(plot_buttons.size()):
		var plot: Dictionary = s.plots[i]
		var description := "Plant "+item_name
		var ready := false
		if not plot.is_empty():
			var crop: String = plot.get("crop","sungrain")
			var days: int = Progress.CROPS[crop].days
			ready = plot.growth >= days
			var task := "Harvest" if ready else ("Watered" if plot.watered else "Water")
			description = "%s • %s %d/%d" % [Progress.ITEMS[crop].name,task,plot.growth,days]
		plot_buttons[i].text = "%02d   /   %s" % [i+1,description]
		plot_buttons[i].disabled = not s.farm_owned or (plot.get("watered",false) and not ready)
		Astral.accent(plot_buttons[i],Astral.GOLD if ready else Astral.MINT)
	notice.text = message

func buy_home() -> void:
	refresh("Hearth Cottage and four Sungrain seeds acquired." if progress.buy_farm() else "You need 20 credits. Patrol with Nysera to earn more.")
	if progress.state.farm_owned: plot_buttons[0].grab_focus()

func tend(index: int) -> void:
	refresh(progress.tend_plot(index,selected_crop))
	if plot_buttons[index].disabled: rest_button.grab_focus()

func rest_day() -> void:
	progress.rest()
	refresh("A new day begins. Watered crops have grown.")

func trade(purchasing: bool) -> void:
	var line := "Mira   “Plant it before the crows start charging rent.”" if purchasing else "Mira   “Beautiful. I’ll tell the palace it’s imported and triple the price.”"
	refresh(line if progress.trade(purchasing,selected_crop) else "Mira   “Credit? Love, the last one who asked still owes me a funeral.”")
	if sale.disabled and not purchasing: tabs[page].grab_focus()
	if buy.disabled and purchasing: tabs[page].grab_focus()

func gift() -> void:
	refresh(progress.gift_nysera(selected_crop))
	if gift_button.disabled: tabs[page].grab_focus()

func start_patrol() -> void:
	queue_free()
	patrol_requested.emit()
