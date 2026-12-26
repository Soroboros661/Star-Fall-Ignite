extends RefCounted
## The Hollow Choir. Store only a seed and progress, never a serialized room
## graph. Reachability and encounter types are reconstructed on load.
const Wake = preload("res://scripts/wake.gd")
const Tales = preload("res://scripts/camp_tales.gd")
const Company = preload("res://scripts/company.gd")
const Gear = preload("res://scripts/armory.gd")
const FLOOR_NAMES := ["The Undercroft","Saltwater Nave","The Belfry"]
const ENTRY := 15
const EXIT := 0
const FLOORS := 3
const BATTLES := ["pack","singer","watch","bell"]
const KINDS := {
	"entry":["Landing","Your rope back to Emberfall.","Return"],
	"pack":["Bone hound","A fast bite aimed at the front fighter. Win a relic and a gem.","Hunt"],
	"singer":["Cantor","Her song hunts your most wounded ally. Guard to blunt the note.","Silence"],
	"watch":["Choir guard","A hound protects a Cantor. Defeat both for a better find.","Challenge"],
	"bell":["Bell Keeper","Guard the whole party when the bell glows red. Defeat the Keeper to free the voices.","Break the bell"],
	"cache":["Reliquary","A sealed chest. Find a piece of gear and a loose gem.","Open chest"],
	"well":["Tidewell","Restore 18 HP to each fighter, including fallen allies. One use.","Drink"],
	"fire":["Rest stop","Brew a healing flask and recover 9 HP apiece. One use.","Make camp"],
	"shrine":["Oath ledger","Bind a blessing for the rest of this run. Choose strength or protection.","Read oath"],
	"gate":["Choir stair","Descend with your current HP and blessings. The path seals behind you.","Descend"]
}
const EMPTY := {"runs":0,"clears":0,"best":0,"run":{}}
const LINES := {
	"pack":["Veyra   “I can hear the poor sod dreaming. It’s chasing something with a pension.”","Kaia   “No collar. I checked. With my arse.”","Nysera   “He’s still wagging his tail. I hate this place.”"],
	"singer":["Rue   “I remember that voice. Our first drummer. He never could count to four.”","Oriel   “In the other verse it was my voice. Keep walking.”","Selene   “That was the Queen’s anthem. In a key reserved for dental work.”","Liora   “She sang that at my sister’s wedding. She died the week before it.”"],
	"watch":["Oriel   “I saw the ambush twice. I still hate the teeth.”","Kaia   “Fuck. Even the ghosts have a buddy system.”","Nysera   “That’s my brother’s unit badge on its collar.”"],
	"cache":["Pip   “Oooh. A pressure plate! Oh shit. A pressure plate.”","Liora   “Go on. If it bites you, I’ve got a jar for the finger.”","Selene   “A royal seal on a pauper’s grave. Charming.”"],
	"fire":["Branna   “I could light it with my horns. Pass me the bloody matches.”","Kaia   “I can cook or I can be sober. Pick one.”","Liora   “He asked me to save his face. I kept it in a sketchbook.”"],
	"well":["Nysera   “He used to dare me to jump in. Always jumped first.”","Selene   “Tastes of copper. And, somehow, regret.”"],
	"shrine":["Veyra   “My mother sealed that page. Try warming it in your hands.”","Selene   “They signed for a flight. Someone added the word ‘forever’.”","Liora   “This ink is blood. I know whose.”"],
	"gate":["Pip   “Someone filed the serial numbers off the gears. I put mine on the inside.”","Nysera   “Hold on, Taren. I know that knock.”","Kaia   “Down another floor. If there’s a pub, I’m moving in.”"],
	"bell":["Rue   “I am going to detune this bastard with a brick.”","Branna   “Different bell. Same bastard. Watch for the downbeat.”","Nysera   “That’s Taren’s voice in the bell. Please. Make it stop.”"]
}

static func reaction(state: Dictionary, kind: String, cell: int) -> String:
	var spoken := []
	if kind in ["well","fire"]:
		for id in Company.active(state):
			if Tales.count(state,id)==3:
				spoken.append("%s   “%s”" % [Company.HEROES[id].name,Tales.ECHOES[id][int(Tales.dating(state,id))]])
		if not spoken.is_empty(): return spoken[(state.depths.run.seed+cell)%spoken.size()]
	for line in LINES.get(kind,[]):
		if line.get_slice(" ",0).to_lower() in state.party: spoken.append(line)
	if spoken.is_empty():
		return "Traveler   “That sound again. Three short knocks, then two long ones.”"
	return spoken[(state.depths.run.seed+cell)%spoken.size()]

static func around(i: int) -> Array:
	var list := []
	if i%4>0: list.append(i-1)
	if i%4<3: list.append(i+1)
	if i>=4: list.append(i-4)
	if i<12: list.append(i+4)
	return list

static func mixed(pool: Array, rng: RandomNumberGenerator) -> Array:
	var a := pool.duplicate()
	for i in range(a.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var tmp: Variant = a[i]
		a[i] = a[j]
		a[j] = tmp
	return a

static func generate(route_seed: int, floor_index: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = route_seed*57+floor_index*1391
	# Two independent monotone routes, with distinct first exits. Grow optional
	# chambers from the connected frontier, preserving at least two forks.
	var nodes := [ENTRY]
	for side in 2:
		var pos := ENTRY
		var step := -4 if side else -1
		var moves := [-4,-4,-4,-1,-1,-1]
		moves.erase(step)
		var order := [step]+mixed(moves,rng)
		for advance in order:
			pos += advance
			if pos not in nodes: nodes.append(pos)
	var count := rng.randi_range(12,15)
	while nodes.size()<count:
		var free := []
		for cell in nodes:
			# A one-way exit must never be the only door to a side room.
			if cell==EXIT: continue
			for edge in around(cell):
				if edge not in nodes and edge not in free: free.append(edge)
		nodes.append(free[rng.randi_range(0,free.size()-1)])
	var rooms := []
	rooms.resize(16)
	rooms.fill("")
	rooms[ENTRY] = "entry"
	rooms[EXIT] = "bell" if floor_index==FLOORS-1 else "gate"
	# Always offer a nearby battle and a safe opening alternative.
	var first := 11 if rng.randi()%2 else 14
	rooms[first] = "pack" if rng.randi()%2 else "singer"
	rooms[25-first] = "cache" if rng.randi()%2 else "shrine"
	var kinds := mixed(["fire","well","cache","watch","shrine","pack","singer","watch"],rng)
	for cell in nodes:
		if rooms[cell]!="": continue
		rooms[cell] = kinds.pop_back() if not kinds.is_empty() else ["cache","pack","singer","well"][rng.randi()%4]
	return rooms

static func begin(progress, route_seed: int) -> bool:
	var s: Dictionary = progress.state
	if not s.commission or not s.depths.run.is_empty() or route_seed<1 or route_seed>100000000: return false
	var before := s.duplicate(true)
	var run := {"seed":route_seed,"floor":0,"at":ENTRY,"cleared":[ENTRY],"hp":{},"oaths":[]}
	s.depths.runs += 1
	s.depths.best = maxi(s.depths.best,1)
	s.depths.run = run
	return commit(progress,before)

static func rooms(run: Dictionary) -> Array:
	return generate(run.seed,run.floor)

static func path(layout: Array, run: Dictionary, goal: int) -> Array:
	# Travel through completed rooms only. The destination itself may be new.
	if goal<0 or goal>=16 or layout[goal]=="" or goal==run.at: return []
	var queue := [run.at]
	var parent := {int(run.at):-1}
	while not queue.is_empty():
		var here: int = queue.pop_front()
		for n in around(here):
			if layout[n]=="" or parent.has(n): continue
			parent[n] = here
			if n==goal:
				var result := []
				var step: int = n
				while step!=run.at:
					result.push_front(step)
					step = parent[step]
				return result
			if n in run.cleared: queue.append(n)
	return []

static func unlocked(layout: Array, run: Dictionary) -> bool:
	for i in run.cleared:
		if layout[i] in BATTLES: return true
	return false

static func team(progress) -> Array[Dictionary]:
	var run: Dictionary = progress.state.depths.run
	var members: Array[Dictionary] = progress.team()
	for member in members:
		member.hp = mini(member.max_hp,run.hp.get(member.id,member.max_hp))
		member.attack += run.oaths.count("fang")*3
		member.bonuses.ward = member.bonuses.get("ward",0)+run.oaths.count("ward")*9
	return members

static func enemies(progress, cell: int) -> Array[Dictionary]:
	var s: Dictionary = progress.state
	var run: Dictionary = s.depths.run
	var result: Array[Dictionary] = []
	var kind: String = rooms(run)[cell]
	if kind not in BATTLES: return result
	var floor_index := int(run.floor)
	var level: int = progress.party_level()-1
	var rank := mini(s.depths.clears,5)
	var allies := Company.active(s).size()
	var threat := 2*floor_index+rank*2+level/3
	var life := 32+floor_index*13+level*4+rank*13+maxi(0,allies-2)*15
	if kind=="bell":
		var boss_hp := 90+allies*30+level*9+rank*32
		result.append({"name":"Bell Keeper","hp":boss_hp,"max_hp":boss_hp,"attack":9+threat,"guardian":true,"choir":true,"bell":true,"pulse":19+threat})
		return result
	if kind in ["pack","watch"]:
		result.append({"name":"Bone Hound","hp":life+9,"max_hp":life+9,"attack":7+threat,"choir":true})
	if kind in ["singer","watch"]:
		result.append({"name":"Cantor","hp":life,"max_hp":life,"attack":6+threat,"choir":true,"sing":true})
	return result

static func valid_destination(run: Dictionary, cell: int) -> bool:
	if run.is_empty(): return false
	var layout := rooms(run)
	if path(layout,run,cell).is_empty(): return false
	return cell!=EXIT or unlocked(layout,run)

static func visit(progress, cell: int, oath := "") -> Dictionary:
	var s: Dictionary = progress.state
	var run: Dictionary = s.depths.run
	if not valid_destination(run,cell): return {}
	var before := s.duplicate(true)
	var kind: String = rooms(run)[cell]
	if cell in run.cleared:
		run.at = cell
		return {"message":"The path is clear."} if commit(progress,before) else {}
	if kind in BATTLES: return {}
	var message := ""
	match kind:
		"fire","well":
			var amount := 18 if kind=="well" else 9
			for member in team(progress): run.hp[member.id] = mini(member.hp+amount,member.max_hp)
			message = "Recovered up to %d HP each." % amount
			if kind=="fire":
				s.inventory.flask = s.inventory.get("flask",0)+1
				message += "  +1 flask."
		"cache":
			var reward := Gear.award(s,roll(run,cell),run.floor+1)
			message = Gear.reward_text(reward)+"."
			if Tales.verdict(s)==1:
				s.credits += 4
				message += " Family cache +4 credits."
		"shrine":
			if oath not in ["fang","ward"]: return {}
			run.oaths.append(oath)
			message = "+3 ATK for the party." if oath=="fang" else "+9 starting barrier for the party."
		"gate":
			run.floor += 1
			run.at = ENTRY
			run.cleared = [ENTRY]
			s.depths.best = maxi(s.depths.best,run.floor+1)
			message = "Reached "+str(FLOOR_NAMES[run.floor])+"."
			if Tales.verdict(s)==0:
				s.inventory.flask = s.inventory.get("flask",0)+1
				message += " Villagers left a flask."
		_: return {}
	if kind!="gate":
		run.at = cell
		run.cleared.append(cell)
	return {"message":message,"kind":kind} if commit(progress,before) else {}

static func roll(run: Dictionary, cell: int) -> int:
	return run.seed*137+run.floor*43+cell

static func finish(progress, cell: int, won: bool, members: Array[Dictionary]) -> Dictionary:
	var s: Dictionary = progress.state
	var run: Dictionary = s.depths.run
	if not valid_destination(run,cell) or cell in run.cleared: return {}
	var kind: String = rooms(run)[cell]
	if kind not in BATTLES: return {}
	var before := s.duplicate(true)
	if not won:
		s.depths.run = {}
		return {"done":true,"message":"The rope held. You kept your finds, but the path collapsed."} if commit(progress,before) else {}
	for member in members: run.hp[member.id] = member.hp
	run.at = cell
	run.cleared.append(cell)
	var extra := 1 if kind in ["bell","watch"] else 0
	var prize := Gear.award(s,roll(run,cell),mini(4,run.floor+1+extra))
	var xp := 50 if kind=="bell" else 15+10*extra
	var coins := 35 if kind=="bell" else 6+4*extra
	s.xp += xp
	s.credits += coins
	var shards := 3 if kind=="bell" else 1
	s.wake.shards += shards
	var raised := Wake.gain(s,xp,Company.active(s))
	var message := "%s. +%d XP, +%d credits, +%d shards.%s" % [Gear.reward_text(prize),xp,coins,shards,raised]
	if kind=="bell":
		if not s.depths.clears: message += " Branna is waiting in Camp."
		s.depths.clears += 1
		s.depths.run = {}
	return {"message":message,"kind":kind,"done":kind=="bell"} if commit(progress,before) else {}

static func abandon(progress) -> bool:
	var before: Dictionary = progress.state.duplicate(true)
	if progress.state.depths.run.is_empty(): return false
	progress.state.depths.run = {}
	return commit(progress,before)

static func commit(progress, before: Dictionary) -> bool:
	if progress.save_game(): return true
	progress.state = before
	return false

static func normalize(state: Dictionary) -> bool:
	var d: Dictionary = state.depths
	if d.size()!=4 or not d.get("run") is Dictionary: return false
	for k in ["runs","clears","best"]:
		if not Gear.integer(d.get(k)): return false
		d[k] = int(d[k])
	if d.best>FLOORS or d.clears>d.runs or (d.runs>0 and not state.commission): return false
	if (d.runs==0)!=(d.best==0) or (d.clears>0 and d.best!=FLOORS): return false
	var run: Dictionary = d.run
	if run.is_empty(): return true
	if run.size()!=6 or not state.commission or d.clears>=d.runs: return false
	for k in ["seed","floor","at"]:
		if not Gear.integer(run.get(k)): return false
		run[k] = int(run[k])
	if run.seed<1 or run.seed>100000000 or run.floor>=FLOORS or d.best<=run.floor: return false
	if not run.get("cleared") is Array or not run.get("oaths") is Array or not run.get("hp") is Dictionary: return false
	if run.cleared.is_empty() or run.cleared.size()>15 or run.cleared.front()!=ENTRY: return false
	if run.oaths.size()>2*(run.floor+1): return false
	var layout := rooms(run)
	var seen := []
	for i in run.cleared.size():
		var cell: Variant = run.cleared[i]
		if not Gear.integer(cell) or cell>=16 or cell==EXIT: return false
		var pos := int(cell)
		if layout[pos]=="" or pos in seen: return false
		if i>0 and not around(pos).any(func(adj): return adj in seen): return false
		run.cleared[i] = pos
		seen.append(pos)
	if run.at not in seen: return false
	var bound := 0
	for pos in seen:
		if layout[pos]=="shrine": bound += 1
	var maximum := bound
	for i in run.floor: maximum += generate(run.seed,i).count("shrine")
	if run.oaths.size()<bound or run.oaths.size()>maximum: return false
	for value in run.oaths:
		if value not in ["fang","ward"]: return false
	for hero in run.hp:
		if hero not in state.party or not Gear.integer(run.hp[hero]) or run.hp[hero]>1000: return false
		run.hp[hero] = int(run.hp[hero])
	return true
