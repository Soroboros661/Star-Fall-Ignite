extends RefCounted
const PATH := "user://progress.json"
const ITEMS := {"survival_blade":{"name":"Survival Blade","attack":3},"field_coat":{"name":"Field Coat","attack":0},"hunter_blade":{"name":"Hunter Blade","attack":6}}
var state: Dictionary = {"version":1,"beacon":false,"rescued":false,"party":["traveler"],"inventory":{"survival_blade":1,"field_coat":1},"weapon":"survival_blade","credits":0}
func load_game() -> bool:
	if not FileAccess.file_exists(PATH): return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not data is Dictionary: return false
	if data.get("version",0) != 1: return false
	for key in state.keys():
		if data.has(key) and typeof(data[key]) == typeof(state[key]):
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
