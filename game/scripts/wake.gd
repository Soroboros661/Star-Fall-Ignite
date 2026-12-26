extends RefCounted
## Persistent progression. Numbers used for combat are reconstructed from
## character XP, owned gear, and achievement IDs instead of reading saved stats.
const Company = preload("res://scripts/company.gd")
const Gear = preload("res://scripts/armory.gd")
const Tales = preload("res://scripts/camp_tales.gd")
const EMPTY := {"xp":{},"forge":{},"claimed":[],"shards":0,"wins":0,"best":0,
	"runs":0,"feats":{},"voyage":{},"passengers":[],"vow":-1}
const MAX_LEVEL := 100
const MAX_RANK := 100
const MAX_FORGE := 20
const CHARTERS := {
	"crossing":["Passage","No extra conditions.",0],
	"thirst":["Dry hold","No flasks. Enemies strike 25% harder.",3],
	"squall":["Red squall","Stronger pulses. Foes have 30% more HP.",4],
	"duet":["Two tickets","At most two heroes. No third seat.",6]
}
const BADGES := {
	"rescued":["Out of the fire","Save Nysera in Starfall Pass.",2],
	"case":["The missing manifest","Return the flight recorder to the courier.",4],
	"choir":["Break the silence","Defeat the Bell Keeper.",4],
	"home":["Keys under the mat","Own Hearth Cottage.",2],
	"bond":["Somebody to come home to","Reach 100 affinity with a companion.",4],
	"council":["A matter of record","Decide the fate of the recorder at Camp.",5],
	"collector":["A full rack","Find 40 pieces of equipment.",5],
	"smith":["Trial by fire","Temper one item to +5.",6],
	"veteran":["Watch officer","Reach character level 10.",5],
	"first":["All aboard","Beat the admiral on the Night Ferry.",5],
	"thirst":["Sober as a judge","Win under Dry hold rules.",6],
	"squall":["Riding the storm","Win in a Red squall.",7],
	"duet":["Two can play","Win with Two tickets.",8],
	"crew":["Leave no one behind","Bring the thirteen passengers home.",10],
	"deep":["Beyond the chart","Clear rank 10.",15],
	"master":["Sea of stars","Clear rank 30.",25]
}
# Rows carry a persistent id, captain, effect, label and optional risk.
const PORTS := {
	"wake":["Deck of names","Lamplighter","Heal every fighter for 18 HP after victory.","rest"],
	"toll":["The toll bridge","Lamplighter","Gain 4 extra shards. The tollman hits harder.","toll"],
	"keel":["The iron keel","Diver","Gain +5 ATK on later decks.","edge"],
	"vault":["Flooded vault","Diver","Gain 12 barrier on all later decks.","hull"],
	"market":["Last market","Lamplighter","A second relic and gem. He has extra HP.","loot"],
	"well":["Siren’s well","Diver","Recover 22 HP, including fallen heroes.","well"],
	"throne":["Bridge of hours","Admiral","Defeat the admiral to claim a relic and raise your rank.","finish"]
}
const PASSENGERS := ["Bess","Min","Greta","Hugh","Wren","Ash","Den","Tala","Orin","Yve","Fox","Quin","Sia"]
const LOG := [
	"The courier brings you a wet ticket. Yesterday’s date. Tomorrow’s tide. In your handwriting, one line. BRING THEM BACK AWAKE.",
	"Bess steps onto the pier. ‘My boy was six when I left.’ A man with her eyes is waiting there. He’s holding a six-year-old’s coat.",
	"Min wakes with a fistful of teeth. ‘You told me the ride was free.’ The courier quietly takes the fare sign down.",
	"Greta brings a tin of biscuits and a crew register. Your signature is on every page. You’ve flown this route before.",
	"Hugh asks you for the time. When you tell him, he swears until the first bell. Then he kisses the ground.",
	"Wren gives you a brass wing. ‘I promised I’d take you home, too.’ You remember a cockpit full of water.",
	"Ash has spent seven years teaching the admiral to play cards. ‘She’s a cheating bitch. I’m going to miss her.’",
	"Den remembers a young man pulling the brake. He had a fighter’s nose and a laugh like Nysera’s.",
	"Tala pulls an old warrant from her sleeve. The palace paid the admiral to bury witnesses to the first crossing.",
	"Orin was the ship’s doctor. ‘Your passenger in fourteen never slept. He stayed awake so you could forget.’",
	"Yve refuses to leave until you carry a second trunk. ‘It’s filled with letters. You’re a pilot. Deliver the bloody mail.’",
	"Fox has a tattoo of the stars. Selene traces the route in reverse. The last point is underneath Emberfall.",
	"Quin brought a recording. Taren, singing to the passengers. At the end he whispers, ‘One more. Please.’",
	"Sia steps ashore. All thirteen names go dark. Taren’s stays lit. ‘I’m the anchor, sis. Cut the line and this whole damn ship goes with me.’"
]

static func threshold(level: int) -> int:
	var n := level-1
	return 60*n+5*n*(n-1)

static func level(s: Dictionary, id: String) -> int:
	var xp := int(s.wake.xp.get(id,0))
	var lo := 1
	var hi := MAX_LEVEL
	while lo<hi:
		var mid := (lo+hi+1)/2
		if xp>=threshold(mid): lo = mid
		else: hi = mid-1
	return lo

static func progress_line(s: Dictionary, id: String) -> String:
	var current := level(s,id)
	if current==MAX_LEVEL: return "Lv %d   ·   Master" % current
	return "Lv %d    ·    %d / %d XP" % [current,s.wake.xp.get(id,0)-threshold(current),threshold(current+1)-threshold(current)]

static func bonus(s: Dictionary, id: String, stats: Dictionary) -> void:
	var n := level(s,id)-1
	if n>0: Gear.accumulate(stats,{"hp":3*n,"attack":n,"spell":n/2})

static func gain(s: Dictionary, amount: int, team: Array) -> String:
	var raised := PackedStringArray()
	for id in team:
		if id not in s.party: continue
		var before := level(s,id)
		s.wake.xp[id] = mini(threshold(MAX_LEVEL),s.wake.xp.get(id,0)+amount)
		if level(s,id)>before: raised.append("%s Lv %d" % [Company.HEROES[id].name,level(s,id)])
	return "" if raised.is_empty() else "   ↑ "+", ".join(raised)

static func cost(s: Dictionary, key: String) -> int:
	return 2+int(s.wake.forge.get(key,0))/2

static func temper(s: Dictionary, key: String) -> bool:
	if not Gear.library().has(key) or not Gear.has(s,key) or key in Gear.COSTUMES: return false
	var fee := cost(s,key)
	if s.wake.shards<fee or s.wake.forge.get(key,0)>=MAX_FORGE: return false
	s.wake.shards -= fee
	s.wake.forge[key] = s.wake.forge.get(key,0)+1
	return true

static func earned(s: Dictionary, key: String) -> bool:
	match key:
		"rescued": return s.rescued
		"case": return s.case_closed
		"choir": return s.depths.clears>0
		"home": return s.farm_owned
		"bond": return s.party.any(func(id): return Tales.affinity(s,id)>=100)
		"council": return Tales.verdict(s)>=0
		"collector": return s.gear.found.size()>=40
		"smith": return s.wake.forge.values().any(func(value): return value>=5)
		"veteran": return s.party.any(func(id): return level(s,id)>=10)
		"first": return s.wake.wins>0
		"crew": return s.wake.passengers.size()==PASSENGERS.size()
		"deep": return s.wake.best>=10
		"master": return s.wake.best>=30
	return s.wake.feats.has(key)

static func ready(s: Dictionary) -> int:
	var count := 0
	for key in BADGES:
		if key not in s.wake.claimed and earned(s,key): count += 1
	return count

static func claim(s: Dictionary, key: String) -> bool:
	if not BADGES.has(key) or key in s.wake.claimed or not earned(s,key): return false
	s.wake.claimed.append(key)
	s.wake.shards += BADGES[key][2]
	return true

static func chart(seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var result := []
	for pair in [["wake","toll"],["keel","vault"],["well","market"]]:
		var row: Array = pair.duplicate()
		if rng.randi()%2==0: row.reverse()
		result.append(row)
	# Swap one stop between decks, preserving six different harbors.
	var swap := rng.randi_range(0,2)
	if swap!=0:
		var tmp: String = result[0][0]
		result[0][0] = result[swap][1]
		result[swap][1] = tmp
	result.append(["throne"])
	return result

static func start(s: Dictionary, rank: int, rule: String, seed_value: int, practice := false) -> bool:
	if not s.case_closed and not practice: return false
	var w: Dictionary = s.wake
	if not w.voyage.is_empty() or rank<1 or rank>mini(MAX_RANK,w.best+1): return false
	if rule not in CHARTERS or seed_value<1 or seed_value>100000000: return false
	if rule=="duet" and Company.active(s).size()>2: return false
	w.runs += 1
	w.voyage = {"rank":rank,"rule":rule,"seed":seed_value,"path":[],"hp":{}}
	return true

static func abandon(s: Dictionary) -> bool:
	if s.wake.voyage.is_empty(): return false
	s.wake.voyage = {}
	return true

static func destinations(s: Dictionary) -> Array:
	var v: Dictionary = s.wake.voyage
	if v.is_empty(): return []
	return chart(v.seed)[v.path.size()]

static func team(progress) -> Array[Dictionary]:
	var s: Dictionary = progress.state
	var v: Dictionary = s.wake.voyage
	var members: Array[Dictionary] = progress.team()
	if v.is_empty() or v.rule=="duet" and members.size()>2: return []
	for member in members:
		member.hp = mini(member.max_hp,v.hp.get(member.id,member.max_hp))
		if "keel" in v.path: member.attack += 5
		if "vault" in v.path: Gear.accumulate(member.bonuses,{"ward":12})
		if s.wake.vow==0: Gear.accumulate(member.bonuses,{"ward":12})
	return members

static func enemy(s: Dictionary, port: String) -> Dictionary:
	if port not in destinations(s): return {}
	var v: Dictionary = s.wake.voyage
	var rank: int = v.rank
	var boss := port=="throne"
	var name: String = PORTS[port][1]
	var party := Company.active(s).size()
	var life: int = (140+rank*44 if boss else 50+rank*17)+v.path.size()*9
	life += maxi(0,party-2)*(63+rank*6 if boss else 19+rank*2)
	var harm: int = (13 if boss else 7)+v.path.size()+rank*2
	if name=="Diver": life += 19
	if port=="market": life += life/2
	if port=="toll": harm += 6
	if v.rule=="thirst": harm = ceili(harm*1.25)
	if v.rule=="squall": life = ceili(life*1.3)
	return {"name":name,"hp":life,"max_hp":life,"attack":harm,"guardian":true,"tide":true,
		"shell":maxi(2,rank/2) if name=="Diver" else 0,"sing":name=="Lamplighter","pulse":harm+12+(10 if v.rule=="squall" else 0),
		"guard_hit":3+rank/4+(3 if v.rule=="squall" else 0),"dry":v.rule=="thirst","period":3 if name=="Lamplighter" else 2}

static func resolve(s: Dictionary, port: String, won: bool, members: Array, report: Dictionary) -> bool:
	var w: Dictionary = s.wake
	var v: Dictionary = w.voyage
	if port not in destinations(s): return false
	if not won:
		w.voyage = {}
		report.message = "The ferry goes under. You kept the loot from every deck you cleared."
		return true
	var team_ids := Company.active(s)
	if members.size()!=team_ids.size() or (v.rule=="duet" and members.size()>2): return false
	var alive := false
	for i in members.size():
		var unit: Variant = members[i]
		if not unit is Dictionary or unit.get("id")!=team_ids[i]: return false
		if not Gear.integer(unit.get("hp")) or not Gear.integer(unit.get("max_hp")): return false
		if unit.hp>unit.max_hp or unit.max_hp>1000: return false
		if unit.hp>0: alive = true
	if not alive: return false
	var reward := 1+int(v.rank)/3
	var boss := port=="throne"
	if boss: reward += 4+CHARTERS[v.rule][2]+(5 if w.vow==1 else 0)
	if port=="toll": reward += 4
	var rest := 18 if port=="wake" else (22 if port=="well" else 0)
	for member in members:
		v.hp[member.id] = mini(member.max_hp,member.hp+rest) if member.hp>0 or port=="well" else 0
	var xp := (60 if boss else 24)+int(v.rank)*3
	w.shards += reward
	s.credits += reward*2
	s.xp += xp
	var text := "+%d shards   ·   +%d credits   ·   +%d XP" % [reward,reward*2,xp]
	text += gain(s,xp,team_ids)
	var value: int = int(v.seed)*41+v.path.size()*17+PORTS.keys().find(port)
	var quality := 4 if boss else mini(4,2+int(v.rank)/4)
	var loot := PackedStringArray()
	for i in (2 if port=="market" else 1):
		var prize := Gear.award(s,value+i,quality,boss)
		loot.append(Gear.reward_text(prize))
	text += "\n"+"    /    ".join(loot)
	if boss:
		w.wins += 1
		w.best = maxi(w.best,v.rank)
		w.feats[v.rule] = maxi(w.feats.get(v.rule,0),v.rank)
		if w.passengers.size()<PASSENGERS.size(): w.passengers.append(PASSENGERS[w.passengers.size()])
		w.voyage = {}
	else:
		v.path.append(port)
	report.message = text
	return true

static func choose(s: Dictionary, verdict: int) -> bool:
	if s.wake.passengers.size()!=PASSENGERS.size() or s.wake.vow!=-1 or verdict not in [0,1]: return false
	s.wake.vow = verdict
	return true

static func normalize(s: Dictionary) -> bool:
	var w: Dictionary = s.wake
	if w.size()!=EMPTY.size(): return false
	for key in EMPTY:
		if EMPTY[key] is int:
			if not Gear.integer(w.get(key)) and not (key=="vow" and (w.get(key) is int or w.get(key) is float) and w[key]==-1): return false
			w[key] = int(w[key])
		elif typeof(w.get(key))!=typeof(EMPTY[key]): return false
	for id in w.xp:
		if not id is String or id not in s.party or not Gear.integer(w.xp[id]) or w.xp[id]>threshold(MAX_LEVEL): return false
		w.xp[id] = int(w.xp[id])
	for key in w.forge:
		if not Gear.library().has(key) or key in Gear.COSTUMES or not Gear.has(s,key): return false
		var tier: Variant = w.forge[key]
		if not Gear.integer(tier) or tier<1 or tier>MAX_FORGE: return false
		w.forge[key] = int(tier)
	if w.best>MAX_RANK or w.best>w.wins or w.wins>w.runs or (w.best==0)!=(w.wins==0): return false
	if not s.case_closed and w.runs>0: return false
	if w.passengers!=PASSENGERS.slice(0,mini(w.wins,PASSENGERS.size())): return false
	if w.vow not in [-1,0,1] or w.vow!=-1 and w.passengers.size()!=PASSENGERS.size(): return false
	if w.feats.size()>w.wins: return false
	var best := 0
	for key in w.feats:
		if key not in CHARTERS or not Gear.integer(w.feats[key]) or w.feats[key]<1 or w.feats[key]>w.best: return false
		w.feats[key] = int(w.feats[key])
		best = maxi(best,w.feats[key])
	if best!=w.best: return false
	for key in w.claimed:
		if not key is String or key not in BADGES or w.claimed.count(key)!=1 or not earned(s,key): return false
	var v: Dictionary = w.voyage
	if v.is_empty(): return true
	if v.size()!=5 or w.wins>=w.runs or v.get("rule") not in CHARTERS: return false
	for key in ["seed","rank"]:
		if not Gear.integer(v.get(key)) or v[key]<1: return false
		v[key] = int(v[key])
	if v.seed>100000000 or v.rank>mini(MAX_RANK,w.best+1): return false
	if not v.get("path") is Array or not v.get("hp") is Dictionary or v.path.size()>3: return false
	var decks := chart(v.seed)
	for i in v.path.size():
		if v.path[i] not in decks[i]: return false
	if v.path.is_empty()!=v.hp.is_empty(): return false
	if not v.hp.is_empty() and not v.hp.values().any(func(hp): return Gear.integer(hp) and hp>0): return false
	for id in v.hp:
		if id not in s.party or not Gear.integer(v.hp[id]) or v.hp[id]>1000: return false
		v.hp[id] = int(v.hp[id])
	return true
