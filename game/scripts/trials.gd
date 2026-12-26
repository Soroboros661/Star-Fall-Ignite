extends Control
## Both demos run against fresh, in-memory party data. No slot is opened here.
const Astral = preload("res://scripts/astral_ui.gd")
const Progress = preload("res://scripts/progress.gd")
const Action = preload("res://scripts/action_battle.gd")
const Turns = preload("res://scripts/battle.gd")
signal closed
var boss := false
var realtime := true
var fight: Control
var data: Progress
var panel: PanelContainer
var shade := ColorRect.new()
var tools := HBoxContainer.new()
var screen := ""
var mode_buttons: Array[Button] = []
var tracks: Array[Button] = []
var switch_button: Button
var previous_results := {}

func _ready() -> void:
	size = Vector2(1280,720)
	theme = Astral.make_theme()
	shade.z_index = 20
	shade.size = size
	shade.color = Color("#010818cf")
	add_child(shade)
	tools.z_index = 19
	add_child(tools)
	picker()

func popup(width: int,height: int) -> VBoxContainer:
	if is_instance_valid(panel):
		panel.hide()
		panel.queue_free()
	panel = PanelContainer.new()
	panel.z_index = 21
	panel.position = (size-Vector2(width,height))*0.5
	panel.custom_minimum_size = Vector2(width,height)
	add_child(panel)
	shade.show()
	tools.hide()
	var body := VBoxContainer.new()
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(body)
	Astral.reveal(panel)
	return body

func picker() -> void:
	clear_fight()
	Astral.Score.combat(false)
	screen = "picker"
	var body := popup(984,530)
	Astral.heading_row(body,"Combat demos",leave)
	body.add_child(Astral.label("Same heroes, two flasks, separate attempts. Your story saves stay untouched.",22))
	var row := HBoxContainer.new()
	body.add_child(row)
	tracks.clear()
	for i in 2:
		tracks.append(Astral.action(row,["01    /    Hunter & Scout","02    /    Relay Guardian"][i],select.bind(i==1),462,69))
	select(boss)
	var cards := HBoxContainer.new()
	body.add_child(cards)
	mode_buttons.clear()
	for i in 2:
		var page := PanelContainer.new()
		page.custom_minimum_size = Vector2(462,234)
		cards.add_child(page)
		var box := VBoxContainer.new()
		page.add_child(box)
		box.add_child(Astral.heading(["Real time","Turn based"][i]))
		var description := Astral.label([
			"Steer or tap to move. Hold Strike to close in. Dodge the red zones and use Nova on nearby foes.",
			"Choose a target. Attack to build Focus, spend it on a Skill, or Guard to blunt the next hit."][i],21)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.custom_minimum_size = Vector2(402,91)
		box.add_child(description)
		var button := Astral.action(box,["Play real time","Play turn based"][i],launch.bind(i==0),410,66)
		Astral.accent(button,Astral.GOLD if i==0 else Astral.MINT)
		mode_buttons.append(button)
	body.add_child(Astral.label("Keyboard    /    WASD move     J strike     K Nova     Space dodge     F flask     Esc menu",19,Astral.MINT))
	mode_buttons[0 if realtime else 1].grab_focus()
	Astral.stagger(cards)

func select(use_guardian: bool) -> void:
	boss = use_guardian
	for i in tracks.size():
		Astral.accent(tracks[i],Astral.GOLD if (i==1)==boss else Astral.MINT)

func clear_fight() -> void:
	if is_instance_valid(fight):
		fight.hide()
		fight.process_mode = PROCESS_MODE_DISABLED
		fight.queue_free()
		fight = null
	for child in tools.get_children():
		tools.remove_child(child)
		child.queue_free()

func launch(action: bool) -> void:
	clear_fight()
	if is_instance_valid(panel):
		panel.hide()
		panel.queue_free()
		panel = null
	shade.hide()
	screen = "combat"
	realtime = action
	Astral.Score.combat(true)
	data = Progress.new()
	data.temporary = true
	data.state.inventory.flask = 2
	data.state.party.append("nysera")
	fight = Action.new() if action else Turns.new()
	add_child(fight)
	move_child(fight,0)
	if action:
		fight.pause_requested.connect(pause)
		fight.finished.connect(result,CONNECT_ONE_SHOT)
		fight.begin(data,boss)
	else:
		var allies: Array[Dictionary] = [{"name":"Traveler","hp":55,"max_hp":55,"attack":9},{"name":"Nysera","hp":45,"max_hp":45,"attack":12}]
		var enemies: Array[Dictionary] = [{"name":"Hunter","hp":38,"max_hp":38,"attack":8},{"name":"Scout","hp":26,"max_hp":26,"attack":6}]
		if boss: enemies = [{"name":"Relay Guardian","hp":124,"max_hp":124,"attack":9,"guardian":true}]
		fight.finished.connect(result,CONNECT_ONE_SHOT)
		fight.begin(allies,enemies,data)
	tools.show()
	tools.position = Vector2(893,22) if action else Vector2(540,21)
	if boss and not action: tools.position.x = 879
	switch_button = Astral.action(tools,"Turn based" if action else "Real time",launch.bind(not realtime),169,62)
	Astral.accent(switch_button,Astral.MINT)
	var menu_button := Astral.action(tools,"Demo menu",pause,153,62)
	for button in [switch_button,menu_button]:
		button.focus_mode = Control.FOCUS_NONE
	tools.reset_size()

func result(victory: bool) -> void:
	if screen != "combat": return
	screen = "result"
	var title := "Real time" if realtime else "Turn based"
	var extras := "Victory" if victory else "Defeat"
	if realtime:
		extras += "   ·   %.1f s   ·   %d dodged   ·   %d shards" % [fight.sim.age,fight.sim.evaded,fight.sim.collected]
	else:
		extras += "   ·   Round %d   ·   %d HP left" % [fight.round_number,fight.party[0].hp]
	previous_results[result_key(realtime)] = extras
	var body := popup(810,372)
	body.add_child(Astral.heading(title+"    /    "+("Victory" if victory else "Defeat")))
	body.add_child(Astral.label("Relay Guardian" if boss else "Hunter & Scout",23,Astral.MINT))
	for action in [true,false]:
		var label := "Real time" if action else "Turn based"
		var detail: String = previous_results.get(result_key(action),"Not tried yet")
		body.add_child(Astral.label(label+"     /     "+detail,21))
	var buttons := HBoxContainer.new()
	body.add_child(buttons)
	var other := Astral.action(buttons,"Try turn based" if realtime else "Try real time",launch.bind(not realtime),273,74)
	Astral.accent(other,Astral.GOLD)
	Astral.action(buttons,"Retry",launch.bind(realtime),181,74)
	Astral.action(buttons,"Other fights",picker,236,74)
	other.grab_focus()

func result_key(action: bool) -> int:
	return int(boss)*2+int(action)

func pause() -> void:
	if screen != "combat" or not is_instance_valid(fight): return
	screen = "paused"
	if realtime: fight.suspend(true)
	fight.process_mode = PROCESS_MODE_DISABLED
	var body := popup(702,390)
	body.add_child(Astral.heading("Combat demos"))
	var row := HBoxContainer.new()
	body.add_child(row)
	var resume_button := Astral.action(row,"Resume",resume,320,72)
	Astral.accent(resume_button,Astral.GOLD)
	Astral.action(row,"Restart",launch.bind(realtime),320,72)
	Astral.action(body,"Choose another encounter",picker,640,70)
	Astral.action(body,"Return to title",leave,640,70)
	resume_button.grab_focus()

func resume() -> void:
	if screen != "paused": return
	screen = "combat"
	panel.queue_free()
	panel = null
	shade.hide()
	tools.show()
	fight.process_mode = PROCESS_MODE_INHERIT
	if realtime: fight.suspend(false)
	else:
		if fight.active: fight.actions.get_child(0).grab_focus()
		else: fight.actions.get_child(-1).grab_focus()

func back() -> void:
	match screen:
		"combat": pause()
		"paused": resume()
		"result": picker()
		"picker": leave()

func leave() -> void:
	clear_fight()
	Astral.Score.combat(false)
	closed.emit()
	queue_free()
