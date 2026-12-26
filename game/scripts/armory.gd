extends RefCounted
## One physical copy of each named relic. Found items keep a roll seed, so a
## save never has to trust imported damage numbers, gem effects or set bonuses.
const Company = preload("res://scripts/company.gd")
const SLOTS := ["main_hand","off_hand","chest","leggings","feet","accessory","cosmetic"]
const LABELS := ["Main hand","Off hand","Chest","Leggings","Feet","Accessory","Cosmetic"]
const WEAPONS := ["sword","greatsword","dagger","axe","staff","bow","spear","fists"]
const SIDE := ["shield","tome","quiver","orb"]
const RARITY := ["Common","Uncommon","Rare","Epic","Legendary"]
const COLORS := ["#d3d9e6","#9de59e","#8acbff","#ceadff","#ffb15a"]
const STATS := {
	"attack":"ATK","hp":"HP","armor":"Armor %","spell":"Spell dmg","mend":"Healing",
	"ward":"Barrier","leech":"Drain","thorns":"Thorns","focus":"Focus","crit":"Crit %","regen":"Regen"
}
const GEMS := {
	"ruby":["attack",2,"#ff8274",12],"emerald":["hp",10,"#73e394",13],
	"diamond":["armor",6,"#e8eef9",14],"amethyst":["spell",3,"#d9a1ff",15],
	"jade":["mend",5,"#7ffdd5",13],"sapphire":["ward",8,"#66abff",14],
	"garnet":["leech",2,"#ff7aa6",12],"onyx":["thorns",3,"#a4b0cd",15],
	"sunstone":["focus",1,"#ffcb77",12],"opal":["crit",12,"#ffa4d3",14],
	"peridot":["regen",2,"#cfec7b",13]
}
const DESCRIBE := {
	"attack":"Increases the power of physical strikes and spells.",
	"hp":"More maximum HP at the start of each fight.",
	"armor":"Reduces incoming damage by a percentage, up to 60%.",
	"spell":"Adds damage to each offensive spell hit.",
	"mend":"Improves healing spells and flasks used by this hero.",
	"ward":"Start combat with a barrier that absorbs damage.",
	"leech":"Restore HP once per damaging action.",
	"thorns":"Deal damage back to an attacker after taking a hit.",
	"focus":"Start with extra Focus, up to two in total.",
	"crit":"Chance for a 50% stronger hit, up to 75%.",
	"regen":"Recover HP at the end of each round."
}
const SETS := {
	"dawn":["Dawnwatch","#f2c26c","ward",15,"Sentinel","Gilt","Daybreak","Sundial"],
	"brine":["Drowned Court","#5ad8d0","mend",10,"Tidal","Fathom","Pearl","Tideglass"],
	"thorn":["Thorn Choir","#77bc7f","thorns",7,"Briar","Bramble","Warden","Juniper"],
	"pyre":["Cinder Oath","#ef6045","attack",6,"Ember","Flint","Coal","Firebrand"],
	"night":["Midnight Rite","#9d7bde","spell",8,"Oracle","Eclipse","Vesper","Moonstone"],
	"frost":["White March","#9dcff9","armor",18,"Glacier","Rime","Frost","Snowdrop"],
	"blood":["Scarlet Rose","#df4269","leech",6,"Crimson","Garnet","Scarlet","Heartblood"],
	"veil":["Witchlight","#e5aaec","crit",32,"Veiled","Silk","Dusk","Ghostlight"]
}
const LEGACY := ["survival_blade","hunter_blade","starblade","field_coat"]
const COSTUMES := ["moon_hare","harlequin","solar_guard"]
const WEAPON_NAMES := [
	["Corsair Sabre","Blackthorn","Witchglass","Saint’s Reprieve"],
	["Iron Cleaver","Red Verdict","Warmonger","Sundered Sun"],
	["Hide Knife","Glass Fang","Throat Tax","Widow’s Wink"],
	["Split Oak","Executioner","Headsman","Kingbreaker"],
	["Tide Rod","Void Spindle","Astral Key","Last Meridian"],
	["Yew Bow","Owlflight","Quietus","Orchard’s End"],
	["Gate Pike","Jade Lance","Undertow","Sky Piercer"],
	["Iron Wraps","Storm Grips","Aether Knell","Godhand"]
]
# One recoverable heirloom per weapon family. The admiral cannot drop
# duplicates until all eight have been found.
const HEIRLOOMS := {
	"f0":["Siren’s Oath",{"attack":11,"hp":20}],
	"f1":["Tidebreaker",{"attack":15,"armor":7}],
	"f2":["Kingfisher",{"attack":11,"crit":19}],
	"f3":["Witching Hour",{"attack":13,"thorns":7}],
	"f4":["Day of Judgment",{"attack":11,"spell":7}],
	"f5":["Saltwind",{"attack":11,"mend":9}],
	"f6":["Dead Reckoning",{"attack":11,"ward":14}],
	"f7":["Last Rites",{"attack":11,"leech":5}]
}
const TEMPER := {"main_hand":["attack",1],"off_hand":["spell",1],"chest":["hp",3],
	"leggings":["hp",3],"feet":["ward",2],"accessory":["spell",1]}
const OFF_NAMES := [
	["Watch Shield","Reef Guard","Iron Bulwark","Sanctuary"],
	["Pocket Hexes","Star Atlas","Hush Grimoire","Book of Teeth"],
	["Pine Quiver","Barbed Flight","Dusk Feathers","Endless Hunt"],
	["Glass Bead","Dream Pearl","Seer’s Eye","Captured Night"]
]
const START := ["w20","w40","w50","w60","o00","o10","o30","dawn_leggings","dawn_feet","dawn_accessory"]
const AFFIXES := [["hp",6],["crit",6],["ward",5],["armor",4],["mend",3],["attack",1],["spell",2],["regen",1],["leech",1],["thorns",2]]
static var catalog := {}

static func add(key: String, title: String, slot: String, type: String, tier: int, stats: Dictionary, group := "", holes := -1) -> void:
	if holes < 0: holes = 2 if tier >= 3 else (1 if tier > 0 else 0)
	catalog[key] = {"id":key,"name":title,"slot":slot,"type":type,"tier":tier,"base":stats,"set":group,"holes":holes}

static func library() -> Dictionary:
	if not catalog.is_empty(): return catalog
	add("survival_blade","Survival Blade","main_hand","sword",0,{"attack":3},"",1)
	add("hunter_blade","Hunter Blade","main_hand","sword",2,{"attack":6})
	add("starblade","Royal Starblade","main_hand","sword",4,{"attack":9})
	add("field_coat","Field Coat","chest","coat",0,{"hp":5})
	for w in range(WEAPONS.size()):
		for level in 4:
			var spec := {"attack":[2,4,6,8][level]}
			var mod: Array = [["hp",4],["attack",1],["crit",9],["thorns",2],["spell",2],["mend",3],["ward",5],["leech",1]][w]
			spec[mod[0]] = spec.get(mod[0],0)+mod[1]
			add("w%d%d" % [w,level],WEAPON_NAMES[w][level],"main_hand",WEAPONS[w],level+1,spec)
	for id in HEIRLOOMS:
		var relic: Array = HEIRLOOMS[id]
		add(id,relic[0],"main_hand",WEAPONS[HEIRLOOMS.keys().find(id)],4,relic[1])
	for side in range(SIDE.size()):
		for level in 4:
			var bonus: Dictionary = [{"armor":7+level*3},{"spell":level+2},{"crit":7+level*4},{"ward":6+level*3}][side]
			add("o%d%d" % [side,level],OFF_NAMES[side][level],"off_hand",SIDE[side],level+1,bonus)
	for k in range(SETS.size()):
		var key: String = SETS.keys()[k]
		var set_info: Array = SETS[key]
		for slot in 4:
			var piece: String = SLOTS[slot+2]
			var suffix: String = [" Plate"," Legguards"," Striders"," Charm"][slot]
			var tier := 1+(k+slot)%4
			var primary: Dictionary = [{"armor":6+tier*2},{"hp":5+tier*3},{"ward":4+tier},{"spell":tier}][slot]
			add(key+"_"+piece,set_info[4+slot]+suffix,piece,piece,tier,primary,key)
	add("moon_hare","Moon Hare","cosmetic","costume",3,{},"",0)
	add("harlequin","Court Jester","cosmetic","costume",3,{},"",0)
	add("solar_guard","Sun Guard","cosmetic","costume",4,{},"",0)
	return catalog

static func start(weapon := "survival_blade") -> Dictionary:
	var found := {}
	for i in range(START.size()): found[START[i]] = 461+i
	var gems := {}
	for stone in GEMS: gems[stone] = 1
	return {"found":found,"worn":{"traveler":{"main_hand":weapon}},"gems":gems,"sockets":{},"drops":0}

static func has(state: Dictionary, key: String) -> bool:
	if key in LEGACY: return state.inventory.get(key,0) > 0
	return state.gear.found.has(key)

static func loadout(state: Dictionary, hero: String) -> Dictionary:
	return state.gear.worn.get(hero,{})

static func holder(state: Dictionary, key: String) -> String:
	if key.is_empty(): return ""
	for hero in state.gear.worn:
		if state.gear.worn[hero].values().has(key): return hero
	return ""

static func equip(state: Dictionary, hero: String, slot: String, key: String, transfer := false) -> bool:
	if not hero in state.party or slot not in SLOTS: return false
	var current := loadout(state,hero)
	if key.is_empty():
		if not current.has(slot): return false
		current.erase(slot)
		return true
	if not library().has(key) or not has(state,key) or catalog[key].slot != slot: return false
	var owner := holder(state,key)
	if owner != "" and owner != hero:
		if not transfer: return false
		state.gear.worn[owner].erase(slot)
	current[slot] = key
	state.gear.worn[hero] = current
	if hero == "traveler" and slot == "main_hand" and key in LEGACY: state.weapon = key
	return true

static func stones(state: Dictionary, key: String) -> Array:
	var slots: Array = state.gear.sockets.get(key,[]).duplicate()
	while slots.size() < library()[key].holes: slots.append("")
	return slots

static func inlay(state: Dictionary, key: String, at: int, gem: String) -> bool:
	if not library().has(key) or not has(state,key): return false
	var sockets := stones(state,key)
	if at < 0 or at >= sockets.size() or sockets[at] == gem: return false
	var pouch: Dictionary = state.gear.gems
	if gem != "":
		if not GEMS.has(gem) or pouch.get(gem,0) < 1: return false
		pouch[gem] -= 1
	var previous: String = sockets[at]
	if previous != "": pouch[previous] = pouch.get(previous,0)+1
	sockets[at] = gem
	state.gear.sockets[key] = sockets
	return true

static func affixes(state: Dictionary, key: String) -> Dictionary:
	var result := {}
	if key in LEGACY or key in COSTUMES: return result
	var roll := RandomNumberGenerator.new()
	roll.seed = state.gear.found.get(key,1)
	var tier := int(library()[key].tier)
	var options := AFFIXES.duplicate()
	for i in range(1 if tier < 3 else 2):
		var stat: Array = options.pop_at(roll.randi_range(0,options.size()-1))
		result[stat[0]] = stat[1]+roll.randi_range(0,tier/2)
	return result

static func accumulate(stats: Dictionary, mod: Dictionary) -> void:
	for key in mod: stats[key] = int(stats.get(key,0))+int(mod[key])

static func rank(state: Dictionary, key: String) -> int:
	return state.get("wake",{}).get("forge",{}).get(key,0)

static func display(state: Dictionary, key: String) -> String:
	var n := rank(state,key)
	return library()[key].name+(" +%d" % n if n>0 else "")

static func temper_bonus(key: String, steps: int) -> Dictionary:
	var slot: String = library()[key].slot
	if steps<=0 or slot not in TEMPER: return {}
	var mod: Array = TEMPER[slot]
	return {mod[0]:steps*mod[1]}

static func base_stats(state: Dictionary, key: String) -> Dictionary:
	var result: Dictionary = library()[key].base.duplicate()
	accumulate(result,temper_bonus(key,rank(state,key)))
	return result

static func attributes(state: Dictionary, key: String) -> Dictionary:
	var result := base_stats(state,key)
	accumulate(result,affixes(state,key))
	for stone in stones(state,key):
		if stone == "": continue
		var spec: Array = GEMS[stone]
		accumulate(result,{spec[0]:spec[1]})
	return result

static func pieces(worn: Dictionary, group: String) -> int:
	if group == "": return 0
	var count := 0
	for key in worn.values():
		if library()[key].set == group: count += 1
	return count

static func bonuses(state: Dictionary, worn: Dictionary) -> Dictionary:
	var result := {}
	for key in worn.values(): accumulate(result,attributes(state,key))
	for group in SETS:
		if pieces(worn,group)==4:
			var spec: Array = SETS[group]
			accumulate(result,{spec[2]:spec[3]})
	return result

static func weapon(worn: Dictionary, id: String) -> String:
	return library()[worn.main_hand].type if worn.has("main_hand") else Company.HEROES[id].weapon

static func summary(stats: Dictionary, delta := false) -> String:
	var words := PackedStringArray()
	for key in STATS:
		var amount := int(stats.get(key,0))
		if amount == 0: continue
		words.append("%+d %s" % [amount,STATS[key]])
	if words.is_empty(): return "No stat change" if delta else "Appearance only"
	return "   ·   ".join(words)

static func award(state: Dictionary, seed_value: int, quality := 1, ferry := false) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pool := []
	var fallback := []
	var exclusive := []
	for key in library():
		if has(state,key) or key in LEGACY or key in COSTUMES: continue
		if key in HEIRLOOMS:
			if ferry: exclusive.append(key)
			continue
		fallback.append(key)
		if catalog[key].tier >= quality: pool.append(key)
	if not exclusive.is_empty(): pool = exclusive
	if pool.is_empty(): pool = fallback
	var item := ""
	if not pool.is_empty():
		item = pool[rng.randi_range(0,pool.size()-1)]
		state.gear.found[item] = rng.randi_range(1,100000000)
	else: state.credits += 10
	var stone: String = GEMS.keys()[rng.randi_range(0,GEMS.size()-1)]
	state.gear.gems[stone] = state.gear.gems.get(stone,0)+1
	state.gear.drops += 1
	return {"item":item,"stone":stone}

static func reward_text(prize: Dictionary) -> String:
	return "%s + %s" % [library()[prize.item].name if prize.item!="" else "10 credits",prize.stone.capitalize()]

static func practice(state: Dictionary) -> void:
	for key in library():
		if key in LEGACY: state.inventory[key] = 1
		else: state.gear.found[key] = 1970+state.gear.found.size()
	for gem in GEMS: state.gear.gems[gem] = 5

static func integer(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(v) and v == floor(v) and v>=0 and v<=1000000000

static func valid(state: Dictionary) -> bool:
	var gear: Dictionary = state.gear
	if gear.size() != 5 or not integer(gear.get("drops")): return false
	gear.drops = int(gear.drops)
	for name in ["found","sockets","worn","gems"]:
		if not gear.get(name) is Dictionary: return false
	for id in gear.found:
		if not id is String or not library().has(id) or id in LEGACY or not integer(gear.found[id]): return false
		gear.found[id] = int(gear.found[id])
	for gem in gear.gems:
		if not gem is String or not GEMS.has(gem) or not integer(gear.gems[gem]): return false
		gear.gems[gem] = int(gear.gems[gem])
	var equipped := []
	for hero in gear.worn:
		if hero not in state.party or not gear.worn[hero] is Dictionary: return false
		for slot in gear.worn[hero]:
			var key: Variant = gear.worn[hero][slot]
			if not key is String or not library().has(key) or not has(state,key) or library()[key].slot!=slot or key in equipped: return false
			equipped.append(key)
	for key in gear.sockets:
		if not key is String or not library().has(key) or not has(state,key): return false
		if not gear.sockets[key] is Array or gear.sockets[key].size()!=library()[key].holes: return false
		for gem in gear.sockets[key]:
			if not gem is String or (gem != "" and not GEMS.has(gem)): return false
	return true
