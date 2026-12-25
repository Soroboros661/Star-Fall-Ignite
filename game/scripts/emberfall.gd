extends PanelContainer
signal patrol_requested
const Astral = preload("res://scripts/astral_ui.gd")
var progress
var details: Label
var plot_buttons: Array[Button] = []
var purchase: Button
var rest_button: Button
var notice: Label
var selected_crop := "sungrain"
var affection: ProgressBar
func begin(data) -> void:
	progress = data
	var layout := VBoxContainer.new()
	add_child(layout)
	layout.add_child(Astral.heading("EMBERFALL  /  HOMESTEAD"))
	details = Label.new()
	layout.add_child(details)
	purchase = action(layout,"Purchase farmhouse • 20 credits",buy_home)
	var choice := OptionButton.new()
	choice.add_item("Sungrain")
	choice.add_item("Moonroot")
	choice.item_selected.connect(func(i): selected_crop = "sungrain" if i == 0 else "moonroot"; refresh("Seed selection changed."))
	layout.add_child(choice)
	var plots := GridContainer.new()
	plots.columns = 2
	layout.add_child(plots)
	for i in range(4):
		var b := action(plots,"Plot",tend.bind(i))
		b.custom_minimum_size = Vector2(260,55)
		plot_buttons.append(b)
	rest_button = action(layout,"Rest until tomorrow",rest_day)
	layout.add_child(Astral.heading("MERCHANT  /  MIRA"))
	var trade_row := HBoxContainer.new()
	layout.add_child(trade_row)
	action(trade_row,"Buy selected seed",trade.bind(true))
	action(trade_row,"Sell selected crop",trade.bind(false))
	var gifts := HBoxContainer.new()
	layout.add_child(gifts)
	action(gifts,"Gift Nysera",gift)
	action(gifts,"Patrol • Lv %d" % progress.party_level(),start_patrol)
	affection = ProgressBar.new()
	affection.max_value = 100
	affection.custom_minimum_size = Vector2(180,24)
	gifts.add_child(affection)
	notice = Label.new()
	layout.add_child(notice)
	var close := action(layout,"Return to village",queue_free)
	close.grab_focus()
	refresh("Welcome to Emberfall.")
func action(parent: Control, title: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = title
	parent.add_child(b)
	b.pressed.connect(callback)
	Astral.wire_button(b)
	return b
func refresh(message: String) -> void:
	var s: Dictionary = progress.state
	var spec: Dictionary = progress.CROPS[selected_crop]
	details.text = "Day %d | Credits %d | Seeds %d | Crops %d\nBuy %d / Sell %d | Nysera affinity %d" % [s["day"],s["credits"],s["inventory"].get(spec["seed"],0),s["inventory"].get(selected_crop,0),spec["buy"],spec["sell"],s["affection"]]
	if Astral.reduced_motion: affection.value = s["affection"]
	else: affection.create_tween().tween_property(affection,"value",float(s["affection"]),0.25)
	purchase.disabled = s["farm_owned"]
	if s["farm_owned"]: purchase.text = "Farmhouse owned"
	rest_button.disabled = not s["farm_owned"]
	for i in range(plot_buttons.size()):
		var p: Dictionary = s["plots"][i]
		var label := "Plant seed"
		if not p.is_empty():
			var days: int = progress.CROPS[p.get("crop","sungrain")]["days"]
			label = "Harvest" if int(p["growth"]) >= days else ("Watered" if p["watered"] else "Water") + " • %d/%d" % [p["growth"],days]
		plot_buttons[i].text = "%02d  /  %s" % [i+1,label]
		plot_buttons[i].disabled = not s["farm_owned"]
	notice.text = message
func buy_home() -> void:
	refresh("Farmhouse and four seeds acquired." if progress.buy_farm() else "Not enough credits.")
func tend(index: int) -> void:
	refresh(progress.tend_plot(index,selected_crop))
func rest_day() -> void:
	progress.rest()
	refresh("A new day begins. Watered crops have grown.")
func trade(buy: bool) -> void:
	refresh("Transaction complete." if progress.trade(buy,selected_crop) else "Insufficient credits or stock.")

func gift() -> void:
	refresh(progress.gift_nysera(selected_crop))

func start_patrol() -> void:
	queue_free()
	patrol_requested.emit()
