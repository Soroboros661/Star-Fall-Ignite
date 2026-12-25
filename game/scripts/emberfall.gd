extends PanelContainer
const Astral = preload("res://scripts/astral_ui.gd")
var progress
var details: Label
var plot_buttons: Array[Button] = []
var purchase: Button
var rest_button: Button
var notice: Label
func begin(data) -> void:
	progress = data
	var layout := VBoxContainer.new()
	add_child(layout)
	layout.add_child(Astral.heading("EMBERFALL  /  HOMESTEAD"))
	details = Label.new()
	layout.add_child(details)
	purchase = action(layout,"Purchase farmhouse • 20 credits",buy_home)
	var plots := GridContainer.new()
	plots.columns = 2
	layout.add_child(plots)
	for i in range(4):
		var b := action(plots,"Plot",tend.bind(i))
		b.custom_minimum_size = Vector2(260,55)
		plot_buttons.append(b)
	rest_button = action(layout,"Rest until tomorrow",rest_day)
	layout.add_child(Astral.heading("MERCHANT  /  SUNGRAIN"))
	var trade_row := HBoxContainer.new()
	layout.add_child(trade_row)
	action(trade_row,"Buy seed • 3",trade.bind(true))
	action(trade_row,"Sell grain • 8",trade.bind(false))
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
	details.text = "Day %d  |  Credits %d  |  Seeds %d  |  Grain %d" % [s["day"],s["credits"],s["inventory"].get("grain_seed",0),s["inventory"].get("sungrain",0)]
	purchase.disabled = s["farm_owned"]
	if s["farm_owned"]: purchase.text = "Farmhouse owned"
	rest_button.disabled = not s["farm_owned"]
	for i in range(plot_buttons.size()):
		var p: Dictionary = s["plots"][i]
		var label := "Plant seed"
		if not p.is_empty():
			label = "Harvest" if int(p["growth"]) >= 2 else ("Watered" if p["watered"] else "Water") + " • %d/2" % p["growth"]
		plot_buttons[i].text = "%02d  /  %s" % [i+1,label]
		plot_buttons[i].disabled = not s["farm_owned"]
	notice.text = message
func buy_home() -> void:
	refresh("Farmhouse and four seeds acquired." if progress.buy_farm() else "Not enough credits.")
func tend(index: int) -> void:
	refresh(progress.tend_plot(index))
func rest_day() -> void:
	progress.rest()
	refresh("A new day begins. Watered crops have grown.")
func trade(buy: bool) -> void:
	refresh("Transaction complete." if progress.trade(buy) else "Insufficient credits or stock.")
