extends PanelContainer
signal finished(victory: bool)
const MAX_PARTY := 5
var party: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var log_label: Label
var actions: HBoxContainer
var cursor := 0
var active := false
func begin(members: Array[Dictionary], opponents: Array[Dictionary]) -> void:
	party = members.slice(0, MAX_PARTY).duplicate(true)
	enemies = opponents.duplicate(true)
	cursor = 0
	active = true
	var layout := VBoxContainer.new()
	add_child(layout)
	log_label = Label.new()
	log_label.custom_minimum_size = Vector2(560,180)
	layout.add_child(log_label)
	actions = HBoxContainer.new()
	layout.add_child(actions)
	for action in ["Attack","Skill","Guard"]:
		var b := Button.new()
		b.text = action
		b.custom_minimum_size = Vector2(140,65)
		actions.add_child(b)
		b.pressed.connect(take_turn.bind(action))
	actions.get_child(0).grab_focus()
	refresh("The hunters block your escape.")
func living(group: Array[Dictionary]) -> int:
	for i in range(group.size()):
		if int(group[i]["hp"]) > 0:
			return i
	return -1
func refresh(message: String) -> void:
	var lines := PackedStringArray([message,""])
	for unit in party:
		lines.append("%s  HP %d/%d" % [unit["name"],unit["hp"],unit["max_hp"]])
	for unit in enemies:
		lines.append("%s  HP %d/%d" % [unit["name"],unit["hp"],unit["max_hp"]])
	if active:
		lines.append("Turn: " + str(party[cursor]["name"]))
	log_label.text = "\n".join(lines)
func take_turn(action: String) -> void:
	if not active: return
	var target := living(enemies)
	if target < 0: return
	var actor := party[cursor]
	var message := str(actor["name"]) + " uses " + action
	if action == "Guard":
		actor["guard"] = true
	else:
		var damage := int(actor["attack"]) + (5 if action == "Skill" else 0)
		enemies[target]["hp"] = maxi(0,int(enemies[target]["hp"])-damage)
	if living(enemies) < 0:
		end_battle(true)
		return
	cursor += 1
	while cursor < party.size() and int(party[cursor]["hp"]) <= 0:
		cursor += 1
	if cursor >= party.size():
		for enemy in enemies:
			if int(enemy["hp"]) <= 0: continue
			var victim := living(party)
			if victim < 0: break
			var damage := int(enemy["attack"])
			if party[victim].get("guard",false): damage = maxi(1,damage/2)
			party[victim]["hp"] = maxi(0,int(party[victim]["hp"])-damage)
		for unit in party: unit["guard"] = false
		cursor = living(party)
		if cursor < 0:
			end_battle(false)
			return
		message += " | Hunters retaliate."
	refresh(message)
func end_battle(victory: bool) -> void:
	active = false
	refresh("Victory!" if victory else "Defeat. You can retry.")
	for b in actions.get_children(): b.disabled = true
	var close := Button.new()
	close.text = "Continue"
	actions.add_child(close)
	close.pressed.connect(func(): finished.emit(victory); queue_free())
	close.grab_focus()
