extends RefCounted
const Wake = preload("res://scripts/wake.gd")
const Tales = preload("res://scripts/camp_tales.gd")
const Depths = preload("res://scripts/depths.gd")
const Company = preload("res://scripts/company.gd")
const Armory = preload("res://scripts/armory.gd")
const LIMIT := 65536
const PATH := "user://progress.json"
var save_path := PATH
var temporary := false
const DYES := ["#394963","#883d56","#397d78","#c4a66b","#ded8e9"]
const SLOTS := ["torso","legs","boots","gloves","cloak","weapon"]
const CROPS := {"sungrain":{"seed":"grain_seed","days":2,"buy":3,"sell":8},"moonroot":{"seed":"moon_seed","days":3,"buy":5,"sell":12}}
const ITEMS := {"flask":{"name":"Healing Flask","attack":0},"starblade":{"name":"Royal Starblade","attack":9},"moon_seed":{"name":"Moonroot Seed","attack":0},"moonroot":{"name":"Moonroot","attack":0},"grain_seed":{"name":"Sungrain Seed","attack":0},"sungrain":{"name":"Sungrain","attack":0},"survival_blade":{"name":"Survival Blade","attack":3},"field_coat":{"name":"Field Coat","attack":0},"hunter_blade":{"name":"Hunter Blade","attack":6}}
const DEFAULTS := {"salvaged":false,"reduced_motion":false,"commission":false,"recorder":false,"case_closed":false,"xp":0,"version":1,"beacon":false,"rescued":false,"party":["traveler"],"lineup":[],"gear":{},"depths":Depths.EMPTY,"wake":Wake.EMPTY,"inventory":{"survival_blade":1,"field_coat":1},"weapon":"survival_blade","credits":0,"village":false,"farm_owned":false,"day":1,"plots":[{}, {}, {}, {}],"affection":0,"gift_day":0,"wardrobe":{},"dyes":{},"romance":false,"bonds":{},"gifts":{},"relationships":{}}
var state: Dictionary = DEFAULTS.duplicate(true)

var last_loot := ""

func _init() -> void:
	state.gear = Armory.start()

static func whole(value: Variant, maximum := 1000000000) -> bool:
	if not (value is int or value is float): return false
	return is_finite(value) and value >= 0 and value <= maximum and value == floor(value)

static func normalize(data: Variant, strict := false) -> Dictionary:
	# Godot parses JSON numbers as floats. Validate the complete object before
	# replacing the running state, especially the nested plot and dye values.
	if not data is Dictionary or data.get("version",0) != 1: return {}
	var clean: Dictionary = DEFAULTS.duplicate(true)
	for key in DEFAULTS:
		if not data.has(key):
			if strict and key not in ["lineup","gear","depths","wake","bonds","gifts","relationships"]: return {}
			continue
		var value: Variant = data[key]
		if DEFAULTS[key] is int:
			if not whole(value): return {}
			clean[key] = int(value)
		elif typeof(value) == typeof(DEFAULTS[key]):
			clean[key] = value
		else:
			return {}
	for pair in [["dyes",DYES.size()-1],["wardrobe",1],["inventory",1000000000]]:
		var table: Dictionary = clean[pair[0]]
		for key in table:
			if not (ITEMS.has(key) if pair[0] == "inventory" else SLOTS.has(key)): return {}
			if not whole(table[key],pair[1]): return {}
			table[key] = int(table[key])
	if not ITEMS.has(clean.weapon) or ITEMS[clean.weapon].attack <= 0 or clean.inventory.get(clean.weapon,0) < 1: return {}
	if clean.day < 1 or clean.gift_day > clean.day or clean.affection > 100: return {}
	if not Company.valid(clean.party,clean.lineup): return {}
	if clean.plots.size() != 4: return {}
	for plot in clean.plots:
		if not plot is Dictionary: return {}
		if plot.is_empty(): continue
		var crop: Variant = plot.get("crop","sungrain")
		if not crop is String or not CROPS.has(crop): return {}
		if not whole(plot.get("growth",-1),CROPS[crop].days): return {}
		if not plot.get("watered") is bool: return {}
		plot.growth = int(plot.growth)
		plot.crop = crop
	# Early save files can predate Chapter I's quest flags.
	if clean.case_closed: clean.recorder = true
	if clean.recorder: clean.commission = true
	if clean.commission or clean.farm_owned: clean.village = true
	if clean.village: clean.rescued = true
	if clean.rescued:
		clean.beacon = true
		if not clean.party.has("nysera"): clean.party.insert(1,"nysera")
	for hero in clean.party:
		if hero != "traveler" and not clean[Company.HEROES[hero].gate]: return {}
	if not data.has("gear"): clean.gear = Armory.start(clean.weapon)
	if not Armory.valid(clean) or not Depths.normalize(clean) or not Tales.valid(clean) or not Wake.normalize(clean): return {}
	return clean

static func parse_save(text: String, strict := false) -> Dictionary:
	var decoder := JSON.new()
	if decoder.parse(text) != OK: return {}
	return normalize(decoder.data,strict)

func load_game() -> bool:
	if temporary or not FileAccess.file_exists(save_path): return false
	var clean := parse_save(FileAccess.get_file_as_string(save_path))
	if clean.is_empty(): return false
	state = clean
	return true

func save_game() -> bool:
	if temporary: return true
	# Write and flush beside the destination. A failed write leaves the previous
	# playable checkpoint untouched, even if the app is suspended mid-save.
	var temp := save_path+".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(state))
	file.flush()
	var written := file.get_error() == OK
	file.close()
	var src := ProjectSettings.globalize_path(temp)
	if written and DirAccess.rename_absolute(src,ProjectSettings.globalize_path(save_path)) == OK:
		return true
	DirAccess.remove_absolute(src)
	return false

func transfer_code() -> String:
	var encoded := Marshalls.utf8_to_base64(JSON.stringify(state))
	# A transcription check for truncated or mistyped copies. This is plain
	# offline game data, never a secret or a proof of authorship.
	return "SFI1."+encoded+"."+encoded.sha256_text().left(12)

static func read_code(raw: String) -> Dictionary:
	if raw.length() > LIMIT: return {}
	var code := raw.strip_edges().replace("\n","").replace("\r","")
	var chunks := code.split(".")
	if chunks.size() != 3 or chunks[0] != "SFI1": return {}
	if chunks[1].sha256_text().left(12) != chunks[2]: return {}
	var bag := Marshalls.base64_to_utf8(chunks[1])
	return parse_save(bag,true)

func import_empty(raw: String) -> bool:
	if FileAccess.file_exists(save_path): return false
	var candidate := read_code(raw)
	if candidate.is_empty(): return false
	var before := state
	state = candidate
	if save_game(): return true
	state = before
	return false

func recruit_nysera() -> void:
	if state["rescued"]: return
	state["rescued"] = true
	if not state["party"].has("nysera"): state["party"].append("nysera")
	state["inventory"]["hunter_blade"] = 1
	state["credits"] += 40
	state["xp"] += 25
	Wake.gain(state,25,Company.active(state))
	save_game()
func team(first_rescue := false) -> Array[Dictionary]:
	var members: Array[Dictionary] = []
	for id in (["traveler","nysera"] if first_rescue else Company.active(state)):
		members.append(combatant(id))
	return members

func combatant(id: String) -> Dictionary:
	var worn := Armory.loadout(state,id)
	var stats := Armory.bonuses(state,worn)
	Tales.bonus(state,id,stats)
	Wake.bonus(state,id,stats)
	var member := Company.member(id,party_level(),stats)
	member.level = Wake.level(state,id)
	member.weapon = Armory.weapon(worn,id)
	member.worn = worn.duplicate()
	return member

func commit_change(method: Callable, args: Array) -> bool:
	var before := state.duplicate(true)
	if method.callv([state]+args) and save_game(): return true
	if state!=before: state = before
	return false

func wear(hero: String, slot: String, item: String, transfer := false) -> bool:
	return commit_change(Armory.equip,[hero,slot,item,transfer])

func socket(item: String, at: int, stone: String) -> bool:
	return commit_change(Armory.inlay,[item,at,stone])

func enlist(id: String) -> bool:
	var before := state.duplicate(true)
	if not Company.enlist(state,id): return false
	if save_game(): return true
	state = before
	return false

func switch(id: String, lead := false) -> bool:
	var before: Array = state.lineup
	if not Company.switch(state,id,lead): return false
	if save_game(): return true
	state.lineup = before
	return false

func equip_weapon(id: String) -> bool:
	if not ITEMS.has(id) or int(state["inventory"].get(id,0)) < 1: return false
	if int(ITEMS[id]["attack"]) <= 0: return false
	return wear("traveler","main_hand",id)
func attack_bonus() -> int:
	return int(Armory.bonuses(state,Armory.loadout(state,"traveler")).get("attack",0))
func party_level() -> int:
	return clampi(1 + int(state["xp"])/50,1,10)

func patrol_reward() -> void:
	state["xp"] += 25
	Wake.gain(state,25,Company.active(state))
	state["credits"] += 5
	last_loot = Armory.reward_text(Armory.award(state,randi(),1))
	save_game()

func summary() -> String:
	var lines := PackedStringArray(["Inventory | Credits: %d" % state["credits"],"Party: " + ", ".join(PackedStringArray(state["party"]))])
	lines.append("Party Lv %d • %d XP • +%d attack" % [party_level(),state["xp"],party_level()-1])
	for id in state["inventory"]:
		lines.append("%s x%d" % [ITEMS.get(id,{}).get("name",id),state["inventory"][id]])
	lines.append("Traveler’s weapon: " + str(primary("traveler").name))
	return "\n".join(lines)

func primary(id: String) -> Dictionary:
	var worn := Armory.loadout(state,id)
	if not worn.has("main_hand"): return {"name":Company.HEROES[id].weapon.capitalize(),"attack":0}
	var item: Dictionary = Armory.library()[worn.main_hand]
	return {"name":Armory.display(state,item.id),"attack":Armory.attributes(state,item.id).get("attack",0)}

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

func answer(id: String, episode: int, reply: int) -> bool:
	return commit_change(Tales.decision,[id,episode,reply,temporary])

func relationship(id: String, date: bool) -> bool:
	return commit_change(Tales.change_bond,[id,date])

func gift(id: String, crop: String) -> bool:
	return commit_change(Tales.gift,[id,crop])

func gift_nysera(crop: String) -> String:
	if not state["rescued"]: return "Nysera has not joined."
	if state["gift_day"] == state["day"]: return "You have already given Nysera a gift today."
	if not CROPS.has(crop) or int(state["inventory"].get(crop,0)) < 1: return "You do not own this gift."
	if state.affection>=100: return "Nysera’s affinity is full."
	if not gift("nysera",crop): return "Could not save this gift."
	return "Nysera   “Thank you. I’ll remember this.”"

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
	return Tales.stage(state,"nysera")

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
