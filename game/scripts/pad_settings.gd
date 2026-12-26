extends PanelContainer
const Astral = preload("res://scripts/astral_ui.gd")
const Pad = preload("res://scripts/controller.gd")
signal closed
signal changed
var controller: Pad
var listening := ""
var rows := {}
var latest := Astral.label("",21,Astral.MINT)
var help := Astral.label("",20,Astral.GOLD)

func begin(pad: Pad) -> void:
	controller = pad
	position = Vector2(116,68)
	custom_minimum_size = Vector2(1048,578)
	var body := VBoxContainer.new()
	add_child(body)
	body.add_theme_constant_override("separation",12)
	var heading := Astral.heading_row(body,"Controller",leave)
	body.add_child(latest)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",15)
	grid.add_theme_constant_override("v_separation",10)
	body.add_child(grid)
	for id in Pad.NAMES:
		var b := Astral.action(grid,"",listen.bind(id),496,69)
		b.add_theme_font_size_override("font_size",21)
		rows[id] = b
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.custom_minimum_size.y = 61
	body.add_child(help)
	var footer := HBoxContainer.new()
	body.add_child(footer)
	Astral.action(footer,"Swap A and B",swap,292,58)
	Astral.action(footer,"Reset defaults",reset,286,58)
	Astral.action(footer,"Cancel binding",listen.bind(""),311,58)
	refresh()
	latest.text = "Move with the D-pad or left stick. Press a button to test it here."
	heading.get_child(-1).grab_focus()

func leave() -> void:
	if listening!="": listen("")
	else: closed.emit()

func refresh() -> void:
	for id in rows:
		var key := Pad.label(controller.mapping[id])
		rows[id].text = "%s     /     %s" % [Pad.NAMES[id],"Press a button…" if id==listening else key]
		Astral.accent(rows[id],Astral.GOLD if id==listening else Astral.MINT)
	help.text = "Select a command, then press a button to bind it. An existing binding swaps places. Changes apply across all saves."
	if listening!="": help.text = "Waiting for a button or key. D-pad navigation stays fixed. Tap Cancel binding or press Escape to stop."

func listen(id: String) -> void:
	listening = id
	refresh()

func swap() -> void:
	controller.bind("accept",controller.mapping.back)
	listen("")
	changed.emit()

func reset() -> void:
	controller.mapping = Pad.DEFAULT.duplicate()
	listen("")
	changed.emit()

func capture(event: InputEvent, code: String) -> bool:
	if not event.is_pressed() or event.is_echo() or code=="": return false
	var report := "Button %d    ·    Device %d" % [event.button_index,event.device] if event is InputEventJoypadButton else "Key   "+Pad.label(code)
	latest.text = "%s     /     %s" % [report,Pad.NAMES.get(controller.action(code),"Unassigned")]
	if listening=="": return false
	if code=="k%d"%KEY_ESCAPE:
		listen("")
		return true
	var id := listening
	if controller.bind(id,code):
		changed.emit()
		latest.text = report+"    /    Bound to "+str(Pad.NAMES[id])
	listen("")
	rows[id].grab_focus()
	return true
