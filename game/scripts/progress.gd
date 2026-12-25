extends RefCounted
const PATH := "user://progress.json"
const ITEMS := {"grain_seed":{"name":"Sungrain Seed","attack":0},"sungrain":{"name":"Sungrain","attack":0},"survival_blade":{"name":"Survival Blade","attack":3},"field_coat":{"name":"Field Coat","attack":0},"hunter_blade":{"name":"Hunter Blade","attack":6}}
var state: Dictionary = {"version":1,"beacon":false,"rescued":false,"party":["traveler"],"inventory":{"survival_blade":1,"field_coat":1},"weapon":"survival_blade","credits":0,"village":false,"farm_owned":false,"day":1,"plots":[{}, {}, {}, {}]}
func load_game() -> bool:
	if not FileAccess.file_exists(PATH): return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not data is Dictionary: return false
	if data.get("version",0) != 1: return false
	for key in state.keys():
		if data.has(key) and typeof(state[key]) == TYPE_INT and typeof(data[key]) in [TYPE_INT,TYPE_FLOAT]:
			state[key] = int(data[key])
		elif data.has(key) and typeof(data[key]) == typeof(state[key]):
			state[key] = data[key]
	return true
func save_game() -> bool:
	var file := FileAccess.open(PATH,FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(state))
	file.close()
	return true
func recruit_nysera() -> void:
	if state["rescued"]: return
	state["rescued"] = true
	if not state["party"].has("nysera"): state["party"].append("nysera")
	state["inventory"]["hunter_blade"] = 1
	state["credits"] += 40
	save_game()
func equip_weapon(id: String) -> bool:
	if not ITEMS.has(id) or int(state["inventory"].get(id,0)) < 1: return false
	if int(ITEMS[id]["attack"]) <= 0: return false
	state["weapon"] = id
	save_game()
	return true
func attack_bonus() -> int:
	return int(ITEMS.get(state["weapon"],{}).get("attack",0))
func summary() -> String:
	var lines := PackedStringArray(["Inventory | Credits: %d" % state["credits"],"Party: " + ", ".join(PackedStringArray(state["party"]))])
	for id in state["inventory"]:
		lines.append("%s x%d" % [ITEMS.get(id,{}).get("name",id),state["inventory"][id]])
	lines.append("Equipped: " + str(ITEMS.get(state["weapon"],{}).get("name","None")))
	return "\n".join(lines)

func buy_farm() -> bool:
	if state["farm_owned"] or not state["village"] or state["credits"] < 20: return false
	state["credits"] -= 20
	state["farm_owned"] = true
	state["inventory"]["grain_seed"] = int(state["inventory"].get("grain_seed",0)) + 4
	save_game()
	return true
func trade(buy: bool) -> bool:
	var bag: Dictionary = state["inventory"]
	if buy:
		if state["credits"] < 3: return false
		state["credits"] -= 3
		bag["grain_seed"] = int(bag.get("grain_seed",0)) + 1
	else:
		if int(bag.get("sungrain",0)) < 1: return false
		bag["sungrain"] -= 1
		state["credits"] += 8
	save_game()
	return true
func tend_plot(index: int) -> String:
	if not state["farm_owned"] or index < 0 or index >= state["plots"].size(): return "Plot unavailable."
	var plot: Dictionary = state["plots"][index]
	var bag: Dictionary = state["inventory"]
	var message := ""
	if plot.is_empty():
		if int(bag.get("grain_seed",0)) < 1: return "Buy seeds from the merchant."
		bag["grain_seed"] -= 1
		state["plots"][index] = {"growth":0,"watered":false}
		message = "Sungrain planted."
	elif int(plot["growth"]) >= 2:
		bag["sungrain"] = int(bag.get("sungrain",0)) + 2
		state["plots"][index] = {}
		message = "Harvested two Sungrain."
	elif not plot["watered"]:
		plot["watered"] = true
		message = "Crop watered."
	else: return "Already watered today."
	save_game()
	return message
func rest() -> void:
	if not state["farm_owned"]: return
	state["day"] += 1
	for plot in state["plots"]:
		if not plot.is_empty() and plot["watered"]:
			plot["growth"] = mini(2,int(plot["growth"])+1)
			plot["watered"] = false
	save_game()
