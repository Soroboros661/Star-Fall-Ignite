extends RefCounted
## Equipment affinity is advice, never a restriction. Compare actual stats
## including affix rolls, gems and the complete set bonus. We score each
## stat linearly, so the optimum is either each slot's best or a whole set.
const Gear = preload("res://scripts/armory.gd")
const Company = preload("res://scripts/company.gd")
const FAVOR := {
	"luma":["staff","tome","orb"],
	"kesh":["fists","spear","dagger"],
	"traveler":["sword","spear","shield"],
	"nysera":["fists","dagger","orb"],
	"kaia":["greatsword","axe","shield"],
	"selene":["staff","orb","tome"],
	"liora":["bow","dagger","quiver"],
	"veyra":["dagger","sword","quiver"],
	"oriel":["spear","tome","orb"],
	"branna":["axe","fists","shield"],
	"pip":["bow","axe","quiver"],
	"rue":["staff","dagger","tome"]
}
const BASE := {"attack":11,"hp":1,"armor":2,"spell":6,"crit":2,"mend":1,"ward":1,"leech":6,"thorns":3,"focus":28,"regen":4}
const WEIGHTS := {
	"luma":{"spell":10,"mend":11,"focus":47,"ward":4},
	"kesh":{"attack":14,"crit":5,"armor":3,"leech":8},
	"traveler":{"ward":2,"hp":2,"armor":3,"thorns":6},
	"kaia":{"attack":12,"armor":3,"leech":8,"thorns":5},
	"nysera":{"attack":12,"crit":4,"spell":10,"focus":40},
	"selene":{"spell":13,"focus":44,"ward":2},
	"liora":{"mend":11,"focus":42,"regen":8},
	"veyra":{"attack":12,"crit":5,"leech":9,"focus":38},
	"oriel":{"ward":5,"spell":9,"focus":35,"mend":6},
	"branna":{"hp":2,"crit":4,"thorns":7,"armor":4,"attack":12},
	"pip":{"attack":13,"focus":47,"spell":11,"crit":4},
	"rue":{"leech":9,"mend":8,"spell":11,"crit":6}
}

static func best_for(kind: String) -> String:
	var jobs := PackedStringArray()
	for id in FAVOR:
		if kind in FAVOR[id]: jobs.append(Company.HEROES[id].job)
	return "Best for  " + "  /  ".join(jobs)

static func stat_value(id: String, stats: Dictionary) -> int:
	var score := 0
	for key in stats: score += int(WEIGHTS[id].get(key,BASE.get(key,0)))*int(stats[key])
	return score

static func value(state: Dictionary, id: String, key: String) -> int:
	var spec: Dictionary = Gear.library()[key]
	var fit := 0
	if spec.type in FAVOR[id]:
		fit = 54 if spec.type==Company.HEROES[id].weapon else 39
	return stat_value(id,Gear.attributes(state,key))+fit

static func score(state: Dictionary, id: String, worn: Dictionary) -> int:
	var points := stat_value(id,Gear.bonuses(state,worn))
	for slot in ["main_hand","off_hand"]:
		if not worn.has(slot): continue
		var kind: String = Gear.library()[worn[slot]].type
		if kind in FAVOR[id]: points += 54 if kind==Company.HEROES[id].weapon else 39
	return points

static func best(state: Dictionary, id: String) -> Dictionary:
	if id not in state.party or not FAVOR.has(id): return {}
	var current := Gear.loadout(state,id)
	var chosen := current.duplicate()
	var sets := {}
	var weights := {}
	for key in Gear.library():
		var spec: Dictionary = Gear.catalog[key]
		if spec.slot=="cosmetic" or not Gear.has(state,key): continue
		var owner := Gear.holder(state,key)
		if owner!="" and owner!=id: continue
		if spec.set!="":
			if not sets.has(spec.set): sets[spec.set] = {}
			sets[spec.set][spec.slot] = key
		var points := value(state,id,key)
		if points>weights.get(spec.slot,-1) or (points==weights.get(spec.slot) and current.get(spec.slot)==key):
			chosen[spec.slot] = key
			weights[spec.slot] = points
	var high := score(state,id,chosen)
	for group in sets.values():
		if group.size()!=4: continue
		var candidate := chosen.duplicate()
		candidate.merge(group,true)
		var total := score(state,id,candidate)
		if total>high:
			chosen = candidate
			high = total
	if score(state,id,current)>=high: return current.duplicate()
	return chosen

static func equip_best(state: Dictionary, id: String) -> bool:
	if id not in state.party or not FAVOR.has(id): return false
	var chosen := best(state,id)
	for slot in chosen:
		if not Gear.equip(state,id,slot,chosen[slot],false): return false
	return true
