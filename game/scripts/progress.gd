extends RefCounted
const PATH := "user://progress.json"
var save_path := PATH
const DYES := ["#394963","#883d56","#397d78","#c4a66b","#ded8e9"]
const SLOTS := ["torso","legs","boots","gloves","cloak","weapon"]
const CROPS := {"sungrain":{"seed":"grain_seed","days":2,"buy":3,"sell":8},"moonroot":{"seed":"moon_seed","days":3,"buy":5,"sell":12}}
const ITEMS := {"flask":{"name":"Healing Flask","attack":0},"starblade":{"name":"Royal Starblade","attack":9},"moon_seed":{"name":"Moonroot Seed","attack":0},"moonroot":{"name":"Moonroot","attack":0},"grain_seed":{"name":"Sungrain Seed","attack":0},"sungrain":{"name":"Sungrain","attack":0},"survival_blade":{"name":"Survival Blade","attack":3},"field_coat":{"name":"Field Coat","attack":0},"hunter_blade":{"name":"Hunter Blade","attack":6}}
var state: Dictionary = {"salvaged":false,"reduced_motion":false,"commission":false,"recorder":false,"case_closed":false,"xp":0,"version":1,"beacon":false,"rescued":false,"party":["traveler"],"inventory":{"survival_blade":1,"field_coat":1},"weapon":"survival_blade","credits":0,"village":false,"farm_owned":false,"day":1,"plots":[{}, {}, {}, {}],"affection":0,"gift_day":0,"wardrobe":{},"dyes":{},"romance":false}
func load_game() -> bool:
	if not FileAccess.file_exists(save_path): return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not data is Dictionary: return false
	if data.get("version",0) != 1: return false
	for key in state.keys():
		if data.has(key) and typeof(state[key]) == TYPE_INT and typeof(data[key]) in [TYPE_INT,TYPE_FLOAT]:
			state[key] = int(data[key])
		elif data.has(key) and typeof(data[key]) == typeof(state[key]):
			state[key] = data[key]
	return true
func save_game() -> bool:
	var file := FileAccess.open(save_path,FileAccess.WRITE)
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
	state["xp"] += 25
	save_game()
func equip_weapon(id: String) -> bool:
	if not ITEMS.has(id) or int(state["inventory"].get(id,0)) < 1: return false
	if int(ITEMS[id]["attack"]) <= 0: return false
	state["weapon"] = id
	save_game()
	return true
func attack_bonus() -> int:
	return int(ITEMS.get(state["weapon"],{}).get("attack",0))
func party_level() -> int:
	return clampi(1 + int(state["xp"])/50,1,10)

func patrol_reward() -> void:
	state["xp"] += 25
	state["credits"] += 5
	save_game()

func summary() -> String:
	var lines := PackedStringArray(["Inventory | Credits: %d" % state["credits"],"Party: " + ", ".join(PackedStringArray(state["party"]))])
	lines.append("Party Lv %d • %d XP • +%d attack" % [party_level(),state["xp"],party_level()-1])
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
func trade(buy: bool, crop: String = "sungrain") -> bool:
	if not CROPS.has(crop): return false
	var spec: Dictionary = CROPS[crop]
	var bag: Dictionary = state["inventory"]
	if buy:
		if state["credits"] < spec["buy"]: return false
		state["credits"] -= spec["buy"]
		bag[spec["seed"]] = int(bag.get(spec["seed"],0)) + 1
	else:
		if int(bag.get(crop,0)) < 1: return false
		bag[crop] -= 1
		state["credits"] += spec["sell"]
	save_game()
	return true
func tend_plot(index: int, crop: String = "sungrain") -> String:
	if not CROPS.has(crop): return "Unknown crop."
	if not state["farm_owned"] or index < 0 or index >= state["plots"].size(): return "Plot unavailable."
	var plot: Dictionary = state["plots"][index]
	var bag: Dictionary = state["inventory"]
	var message := ""
	var planted: String = plot.get("crop",crop if plot.is_empty() else "sungrain")
	var spec: Dictionary = CROPS[planted]
	if plot.is_empty():
		if int(bag.get(spec["seed"],0)) < 1: return "Buy seeds from the merchant."
		bag[spec["seed"]] -= 1
		state["plots"][index] = {"growth":0,"watered":false,"crop":planted}
		message = str(ITEMS[planted]["name"]) + " planted."
	elif int(plot["growth"]) >= int(spec["days"]):
		bag[planted] = int(bag.get(planted,0)) + 2
		state["plots"][index] = {}
		message = "Harvested two " + str(ITEMS[planted]["name"]) + "."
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
			plot["growth"] = mini(int(CROPS[plot.get("crop","sungrain")]["days"]),int(plot["growth"])+1)
			plot["watered"] = false
	save_game()

func gift_nysera(crop: String) -> String:
	if not state["rescued"]: return "Nysera has not joined."
	if state["gift_day"] == state["day"]: return "You have already given Nysera a gift today."
	if not CROPS.has(crop) or int(state["inventory"].get(crop,0)) < 1: return "You do not own this gift."
	state["inventory"][crop] -= 1
	state["affection"] = mini(100,int(state["affection"])+(8 if crop == "moonroot" else 4))
	state["gift_day"] = state["day"]
	save_game()
	return "Nysera: Thank you. I will remember this."

func set_cosmetic(slot: String, variant: int) -> bool:
	if not SLOTS.has(slot) or variant < 0 or variant > 1: return false
	state["wardrobe"][slot] = variant
	save_game()
	return true
func set_dye(slot: String, index: int) -> bool:
	if not SLOTS.has(slot) or index < 0 or index >= DYES.size(): return false
	state["dyes"][slot] = index
	save_game()
	return true
func relationship_stage() -> String:
	if not state["rescued"]: return "Stranger"
	var a := int(state["affection"])
	if state["romance"]: return "Romantic interest"
	if a >= 60: return "Close companion"
	if a >= 25: return "Friend"
	return "Acquaintance"

func salvage() -> bool:
	if state.salvaged: return false
	state.salvaged = true
	state.inventory.flask = int(state.inventory.get("flask",0))+2
	save_game()
	return true

func cook() -> String:
	if not state.farm_owned or int(state.inventory.get("sungrain",0)) < 2:
		return "The recipe needs two Sungrain. Plant and water seeds at your garden."
	state.inventory.sungrain -= 2
	state.inventory.flask = int(state.inventory.get("flask",0))+1
	save_game()
	return "Brewed a healing flask. Use it in combat to recover 20 HP."

func spend_flask() -> bool:
	var count := int(state.inventory.get("flask",0))
	if count <= 0: return false
	state.inventory.flask = count-1
	if save_game(): return true
	state.inventory.flask = count
	return false
