extends RefCounted
## A character's class determines techniques. Equipment is independent of class.
const ORDER := ["traveler","nysera","kaia","selene","liora","veyra","oriel"]
const CAPACITY := 5
const DEFAULT_SIZE := 3
# Relative size when sharing the same floor. Individual armory views still fill the frame.
const STATURE := {"traveler":0.99,"nysera":0.948,"kaia":1.036,"selene":0.983,"liora":0.91,"veyra":0.866,"oriel":1.082}
const TEMPO := {"traveler":1.08,"nysera":1.0,"kaia":1.18,"selene":0.84,"liora":1.04,"veyra":1.23,"oriel":0.72,"mira":1.21,"courier":0.91}
const HEROES := {
	"traveler":{"name":"Traveler","job":"Vanguard","hp":55,"attack":6,"color":"#91e6ef","weapon":"sword",
		"bio":"A pilot without a ship. You still know how to hold a line and exactly when to break one.",
		"contract":"","gate":""},
	"nysera":{"name":"Nysera","job":"Storm Monk","hp":45,"attack":12,"color":"#d4b5ff","weapon":"fists",
		"bio":"An elven prizefighter looking for her missing brother. Quiet until someone bets against her.",
		"contract":"Defeat the hunters in Starfall Pass.","gate":"rescued"},
	"kaia":{"name":"Kaia","job":"Ember Knight","hp":62,"attack":11,"color":"#ffa27d","weapon":"greatsword",
		"bio":"Ex-captain of the watch. She got a medal for burning a bridge and fired for who was on it.",
		"contract":"Meet Kaia in Emberfall.","gate":"village"},
	"selene":{"name":"Selene","job":"Astromancer","hp":38,"attack":13,"color":"#bdafff","weapon":"staff",
		"bio":"A royal astronomer who predicted your crash six weeks early. The palace paid her to change the date.",
		"contract":"Recover the flight recorder at the relay.","gate":"recorder"},
	"liora":{"name":"Liora","job":"Briar Ranger","hp":48,"attack":10,"color":"#b9ef9f","weapon":"bow",
		"bio":"The last village apothecary still making house calls. An expert in antidotes for rather personal reasons.",
		"contract":"Accept the courier’s commission.","gate":"commission"},
	"veyra":{"name":"Veyra","job":"Corsair","hp":46,"attack":13,"color":"#64f4d7","weapon":"dagger",
		"bio":"A foxkin smuggler who can hear a lie in a heartbeat. She bought the Queen’s mail at auction and found a warrant for her own arrest.",
		"contract":"Take the courier’s commission in Emberfall.","gate":"commission"},
	"oriel":{"name":"Oriel","job":"Rift Warden","hp":52,"attack":10,"color":"#ffaff5","weapon":"spear",
		"bio":"A navigator from the rings of Ione. She sees two possible futures at once. In both of them, you owe her a drink.",
		"contract":"Return the recorder to the courier after the relay.","gate":"case_closed"}
}
const SPELLS := {
	"traveler":[
		["Starcut",1,"cut","Strike one foe for ATK + 5."],
		["Crosswind",1,"sweep","Slash every foe for ATK."],
		["Brace formation",1,"aegis","Give each ally 7 barrier."],
		["Orbital strike",2,"crash","Deal double ATK + 6 to one foe."]
	],
	"nysera":[
		["Skybreaker",1,"cut","An uppercut for ATK + 5."],
		["Chain lightning",1,"chain","Hit for ATK + 2. Arc to others for half."],
		["Open meridians",1,"charge","Grant other allies 1 Focus. Heal self for 10."],
		["Tempest dance",2,"flurry","Land 3 hits at 70% ATK. Retarget on kill."]
	],
	"kaia":[
		["Coalbrand",1,"burn","Deal ATK. Burn for 4 twice."],
		["Ashen wheel",1,"firestorm","Deal ¾ ATK to all. Burn for 3 twice."],
		["Forge heart",1,"fortify","Guard and gain 14 barrier."],
		["Funeral pyre",2,"execute","Double ATK. Add 12 if burning."]
	],
	"selene":[
		["Winter moon",1,"chill","Hit for ATK. Weaken the next attack by 6."],
		["Star shower",1,"rain","Rain down ATK + 1 on all foes."],
		["Parallax",1,"expose","Hit for ½ ATK. Next 3 hits deal +5."],
		["Event horizon",2,"void","Strike all for ATK + 9. Weaken by 4."]
	],
	"liora":[
		["Nightshade",1,"venom","Deal ATK − 1. Poison for 4 three times."],
		["Briar volley",1,"leaves","Hit all for ¾ ATK. Heal allies for 4."],
		["Field dressing",1,"mend","Heal the most wounded ally for 22."],
		["Second spring",2,"spring","Heal the party for 16. Revive fallen allies."]
	],
	"veyra":[
		["Hook and line",1,"hook","Deal ATK + 3. Expose for 2 more hits."],
		["Loose change",1,"coins","Hit all for ¾ ATK. Drain 4 HP per target."],
		["Fox’s bluff",1,"bluff","Guard. Weaken every foe by 8."],
		["Nine tails",2,"foxfire","Double ATK. +15 if exposed. Burn twice."]
	],
	"oriel":[
		["Prism lance",1,"lance","Deal ATK + 2. Gain 9 barrier."],
		["Eventide dome",1,"dome","Give 10 barrier to allies. Heal each for 5."],
		["Twin orbit",1,"orbit","Hit twice for ¾ ATK. Retarget on kill."],
		["Supernova",2,"nova","All foes take ATK + 10 plus half your barrier."]
	]
}

static func tint(id: String) -> Color:
	return Color(HEROES[id].color)

static func active(state: Dictionary) -> Array:
	if not state.lineup.is_empty(): return state.lineup
	return state.party.slice(0,DEFAULT_SIZE)

static func available(state: Dictionary, id: String) -> bool:
	return HEROES.has(id) and id not in ["traveler","nysera"] and state[HEROES[id].gate] and not state.party.has(id)

static func enlist(state: Dictionary, id: String) -> bool:
	if not available(state,id): return false
	state.party.append(id)
	if not state.lineup.is_empty() and state.lineup.size() < DEFAULT_SIZE:
		state.lineup.append(id)
	return true

static func switch(state: Dictionary, id: String, lead := false) -> bool:
	if id not in state.party: return false
	var line := active(state).duplicate()
	if lead:
		# Leading from reserve exchanges the rear fighter, preserving squad size.
		var count := line.size()
		line.erase(id)
		line.push_front(id)
		line.resize(count)
	elif id in line:
		if line.size() < 2: return false
		line.erase(id)
	else:
		if line.size() == CAPACITY: line.pop_back()
		line.append(id)
	state.lineup = line
	return true

static func valid(team: Array, lineup: Array) -> bool:
	if team.size() > ORDER.size() or lineup.size() > CAPACITY: return false
	for line in [team,lineup]:
		for member in line:
			if not member is String or not HEROES.has(member) or member not in team or line.count(member) != 1:
				return false
	return not team.is_empty() and team[0] == "traveler"

static func member(id: String, level: int, bonuses := {}) -> Dictionary:
	var hero: Dictionary = HEROES[id]
	var life := int(hero.hp)+int(bonuses.get("hp",0))
	return {"id":id,"name":hero.name,"hp":life,"max_hp":life,
		"attack":hero.attack+level-1+bonuses.get("attack",0),
		"bonuses":bonuses,"weapon":hero.weapon}
