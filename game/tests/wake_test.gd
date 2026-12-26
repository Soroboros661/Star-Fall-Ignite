extends RefCounted
const Progress = preload("res://scripts/progress.gd")
const Wake = Progress.Wake
const Gear = Progress.Armory
const Company = Progress.Company
const Loadout = preload("res://scripts/loadout.gd")
const World = preload("res://main.gd")
const Battle = preload("res://scripts/battle.gd")
const Astral = preload("res://scripts/astral_ui.gd")
var suite: SceneTree

func check(ok: bool, description: String) -> void:
	suite.check(ok,description)

func run(tree: SceneTree) -> void:
	suite = tree
	verify_old_saves()
	verify_forge()
	verify_routes()
	verify_ending()
	await exercise_menus()
	await campaigns()
	await enemy_rules()

func campaign() -> Progress:
	var p := Progress.new()
	p.temporary = true
	p.state.reduced_motion = true
	p.recruit_nysera()
	p.state.beacon = true
	p.state.village = true
	p.state.commission = true
	p.state.recorder = true
	p.state.case_closed = true
	p.state.xp = 75
	p.state.inventory.flask = 4
	for id in ["kaia","selene","liora"]: p.enlist(id)
	p.state.lineup = ["kaia","nysera","traveler","selene","liora"]
	return p

func verify_old_saves() -> void:
	var p := campaign()
	var s := p.state
	var prior := s.duplicate(true)
	prior.erase("wake")
	var legacy := Progress.parse_save(JSON.stringify(prior),true)
	check(not legacy.is_empty() and legacy.wake==Wake.EMPTY,"Load saves from before character levels")
	check(legacy.party==s.party and legacy.gear==s.gear and legacy.case_closed,"Ferry migration retains Chapter I")
	var q := Progress.new()
	check(not Wake.start(q.state,1,"crossing",1),"Finish Chapter I before sailing")
	check(not Wake.claim(q.state,"first") and not Wake.choose(s,0),"Unmet rewards are locked")
	check(Wake.claim(s,"rescued") and not Wake.claim(s,"rescued") and s.wake.shards==2,"Claim an achievement exactly once")
	for pair in [["vow",null],["vow",0],["vow",2],["xp",{"nobody":5}],["xp",{"liora":-1}],
		["xp",{"kaia":4.5}],["xp",{"kaia":Wake.threshold(100)+1}],["wins",1],["best",101],["runs",-1],
		["claimed",["crew"]],["claimed",["case","case"]],["claimed",["fake"]],["claimed",[{}]],
		["forge",{"f0":1}],["forge",{"w20":21}],["forge",{"w20":0}],["forge",{"w20":1.5}],
		["feats",{"duet":1}],["passengers",["Fox"]],["shards",-3],["voyage",{"rank":1}]]:
		var bad := s.duplicate(true)
		bad.wake[pair[0]] = pair[1]
		check(Progress.normalize(bad,true).is_empty(),"Reject forged progress "+str(pair))
	check(Progress.read_code(p.transfer_code())==s,"Progress round trip")
	var no_disk := campaign()
	no_disk.temporary = false
	no_disk.save_path = "user://missing_folder_%d/slot.json" % Time.get_ticks_usec()
	var before := no_disk.state.duplicate(true)
	check(not no_disk.commit_change(Wake.claim,["rescued"]) and before==no_disk.state,"Failed saves roll back shards and claim")
	check(not no_disk.commit_change(Wake.start,[1,"crossing",7]) and before==no_disk.state,"Failed saves roll back departure")

func verify_forge() -> void:
	var p := campaign()
	var s := p.state
	s.wake.xp.clear()
	var initial := p.combatant("traveler")
	Wake.gain(s,59,["traveler"])
	check(Wake.level(s,"traveler")==1 and Wake.level(s,"kaia")==1,"Do not level reserves")
	var note := Wake.gain(s,1,["traveler"])
	var grown := p.combatant("traveler")
	check("Lv 2" in note and grown.max_hp==initial.max_hp+3 and grown.attack==initial.attack+1,"Character XP affects actual combat stats")
	Wake.gain(s,200000,["traveler"])
	check(Wake.level(s,"traveler")==100 and s.wake.xp.traveler==Wake.threshold(100),"Max level caps XP")
	check(not Wake.temper(s,"survival_blade"),"Forge requires currency")
	s.wake.shards = 1000
	Gear.practice(s)
	check(not Wake.temper(s,"moon_hare") and not Wake.temper(s,"missing"),"No upgrades to costumes or invalid items")
	check(p.wear("traveler","main_hand","f0") and p.socket("f0",0,"ruby"),"Socket the ferry weapon")
	var before := Gear.attributes(s,"f0")
	var roll := Gear.affixes(s,"f0")
	for n in 20:
		var fee := Wake.cost(s,"f0")
		var shards: int = s.wake.shards
		check(p.commit_change(Wake.temper,["f0"]) and s.wake.shards==shards-fee,"Forge charges exact amount")
	check(not Wake.temper(s,"f0") and Gear.rank(s,"f0")==20 and Gear.display(s,"f0").ends_with("+20"),"Temper cap and display")
	check(Gear.attributes(s,"f0").attack==before.attack+20 and Gear.stones(s,"f0")[0]=="ruby" and Gear.affixes(s,"f0")==roll,"Forge preserves sockets and rolls")
	check(Loadout.best(s,"traveler").main_hand=="f0" and Loadout.best(s,"nysera").main_hand!="f0","Auto-equip considers upgrades and ownership")
	check(Wake.earned(s,"smith") and Wake.earned(s,"veteran"),"Progress grants achievements")
	check(Progress.read_code(p.transfer_code())==s,"Max levels, owned gems and gear transfer")

func verify_routes() -> void:
	var p := campaign()
	var s := p.state
	var seen := {}
	for seed_value in range(1,121):
		var chart := Wake.chart(seed_value)
		seen[str(chart)] = true
		var ports: Array = chart[0]+chart[1]+chart[2]+chart[3]
		check(chart==Wake.chart(seed_value) and chart[3]==["throne"],"Seeded ferry with final boss")
		for key in Wake.PORTS: check(ports.count(key)==1,"Exactly one opportunity to visit "+key)
	check(seen.size()>=16,"Rearrange the ports between voyages")
	check(not Wake.start(s,0,"crossing",2) and not Wake.start(s,2,"crossing",2) and not Wake.start(s,1,"hacked",2),"No skipping ranks or invented rules")
	check(not Wake.start(s,1,"duet",2),"Two-ticket limit at boarding")
	s.lineup = ["kaia","nysera"]
	check(Wake.start(s,1,"duet",12) and not Wake.start(s,1,"squall",4),"Do not overwrite active voyage")
	s.lineup.append("liora")
	check(Wake.team(p).is_empty(),"Recheck party size after a Camp change")
	s.lineup.pop_back()
	var port: String = Wake.destinations(s)[0]
	check(Wake.enemy(s,"throne").is_empty() and not Wake.resolve(s,"throne",true,p.team(),{}),"No skipping decks")
	check(not Wake.resolve(s,port,true,[],{}),"No empty winning team")
	var members := p.team()
	members[1].hp = -10
	check(not Wake.resolve(s,port,true,members,{}),"Reject invalid HP")
	members[1].hp = 0
	members[0].hp = 0
	check(not Wake.resolve(s,port,true,members,{}),"Cannot win after a wipe")
	members[0].hp = 4
	check(Wake.resolve(s,port,true,members,{}),"Resolve once")
	var after := s.duplicate(true)
	check(not Wake.resolve(s,port,true,members,{}) and s==after,"Never pay a landing twice")
	check(Progress.read_code(p.transfer_code())==s,"Transfer wounds")
	for field in [["rank",2],["rule","mirror"],["path",["throne"]],["path",[]],["seed",0],["hp",{"nysera":-1}],["hp",{"unknown":4}],["hp",{"nysera":1001}]]:
		var bad := s.duplicate(true)
		bad.wake.voyage[field[0]] = field[1]
		check(Progress.normalize(bad,true).is_empty(),"Reject invalid route "+str(field))
	var count: int = s.gear.drops
	check(Wake.resolve(s,Wake.destinations(s)[0],false,members,{}) and s.gear.drops==count and s.wake.voyage.is_empty(),"Losing keeps cleared loot and ends the run")
	check(not Wake.abandon(s) and Wake.start(s,1,"crossing",23) and Wake.abandon(s),"Retreat without a reward")

func verify_ending() -> void:
	var p := campaign()
	var s := p.state
	s.lineup = ["kaia","nysera"]
	for n in range(1,101):
		var type: String = Wake.CHARTERS.keys()[n%4]
		check(Wake.start(s,n,type,n+8),"Unlock next rank after a victory")
		for i in 4:
			var port: String = Wake.destinations(s)[0]
			var report := {}
			check(Wake.resolve(s,port,true,Wake.team(p),report) and not report.message.is_empty(),"Pay at rank %d"%n)
		check(s.wake.best==n and s.wake.passengers.size()==mini(n,13),"One passenger per victory")
		if n==8:
			for key in Gear.HEIRLOOMS: check(Gear.has(s,key),"Recover every heirloom once in eight wins")
		if n==13:
			for choice in 2:
				var copy := s.duplicate(true)
				check(Wake.choose(copy,choice) and not Wake.choose(copy,1-choice),"Both endings available and permanent")
				check(not Progress.parse_save(JSON.stringify(copy),true).is_empty(),"Story resolution survives restart")
		if n==30:
			for badge in ["first","squall","thirst","duet","crew","deep","master"]:
				check(Wake.claim(s,badge),"Claim milestone "+badge)
	check(not Wake.start(s,101,"crossing",1),"Rank cap")
	check(Progress.read_code(p.transfer_code())==s and p.transfer_code().length()<Progress.LIMIT,"100 ranks fit in a save transfer")
	for ending in 2:
		var after := campaign()
		after.state = s.duplicate(true)
		var copy := after.state
		Wake.choose(copy,ending)
		Wake.start(copy,1,"crossing",4)
		var barrier: int = Wake.team(after)[0].bonuses.get("ward",0)
		check(barrier==[12,0][ending],"Homecoming rewards barrier only on voyages")
		for i in 3: Wake.resolve(copy,Wake.destinations(copy)[0],true,Wake.team(after),{})
		var before: int = copy.wake.shards
		Wake.resolve(copy,"throne",true,Wake.team(after),{})
		check(copy.wake.shards==before+[5,10][ending],"Captain rewards five more shards")

func exercise_menus() -> void:
	var w := World.new()
	var p := campaign()
	w.progress = p
	p.state.case_closed = false
	p.temporary = false
	p.save_path = "user://ferry_gate_%d.json"%Time.get_ticks_usec()
	suite.root.add_child(w)
	w.open_camp("traveler")
	w.camp.ferry_button.pressed.emit()
	var f := w.ferry
	check(f.tab==2 and w.controller_scope()==f and not w.camp.visible,"Achievements accessible before Chapter I ends")
	f.controls.rescued.pressed.emit()
	check(p.state.wake.shards==2 and f.controls.rescued.disabled,"Claim from menu")
	w.controller_action("guide")
	f.controls.temper.pressed.emit()
	check(f.tab==3 and Gear.rank(p.state,"survival_blade")==1 and f.controls.temper.disabled,"Forge from menu")
	f.show_tab(2)
	f.controls.next.pressed.emit()
	check(f.controls.has("crew") and f.page==1,"Second page of achievements")
	f.show_tab(0)
	check(f.controls.start.disabled,"Cannot sail before the recorder is returned")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.save_path))
	p.temporary = true
	f.rebuild()
	f.controls.squall.pressed.emit()
	f.controls.start.pressed.emit()
	check(p.state.wake.voyage.rule=="squall","Practice permits boarding")
	f.controls.abandon.pressed.emit()
	check(not p.state.wake.voyage.is_empty(),"Retreat asks twice")
	f.controls.abandon.pressed.emit()
	w.dismiss()
	check(p.state.wake.voyage.is_empty() and not is_instance_valid(w.ferry) and w.camp.visible,"Retreat and back restore Camp")
	w.queue_free()
	await suite.process_frame

func campaigns() -> void:
	seed(324661)
	var before := Astral.reduced_motion
	var w := World.new()
	var p := campaign()
	p.temporary = false
	p.save_path = "user://ferry_%d.json"%Time.get_ticks_usec()
	p.save_game()
	w.progress = p
	suite.root.add_child(w)
	Astral.reduced_motion = true
	w.open_camp("kaia")
	w.open_ferry()
	var f := w.ferry
	var found := {}
	for rank in [1,2,3]:
		# Starting Chapter I rewards only. Win real fights and use real drops.
		for id in Company.active(p.state): p.commit_change(Loadout.equip_best,[id])
		f.show_tab(0)
		check(f.rank==rank,"Default to newly opened rank")
		f.controls.start.pressed.emit()
		for deck in 4:
			var q := Progress.new()
			q.save_path = p.save_path
			check(q.load_game() and q.state==p.state,"Resume every deck in a fresh save object")
			var choices := Wake.destinations(p.state)
			if choices.is_empty():
				check(false,"Ended run early")
				break
			var key: String = choices[0]
			for prefer in ["vault","well","wake","keel"]:
				if prefer in choices:
					key = prefer
					break
			var foe := Wake.enemy(p.state,key)
			found[foe.name] = true
			f.controls[key].pressed.emit()
			var fight: Battle = w.battle
			check(w.controller_scope()==fight and not f.visible and fight.arena.sky.texture==fight.arena.MERIDIAN,"Battle owns input and deck art")
			w.dismiss()
			check(fight.active and w.battle==fight,"Back cannot discard a live voyage")
			w.controller_action("journal")
			for turn in 180:
				if not fight.active: break
				fight.delay = 0
				fight._process(0.4)
			check(not fight.active and fight.living(fight.enemies)==-1,"Auto defeats %s rank %d" % [foe.name,rank])
			w.dismiss()
			check(not is_instance_valid(w.battle) and f.visible and w.controller_scope()==f,"Continue returns to the right voyage")
			await suite.process_frame
		check(f.tab==1 and f.entry==rank and p.state.wake.wins==rank,"Every win opens a new story")
	check("Admiral" in found and p.state.inventory.flask==4,"Auto guards without spending supplies")
	check(p.state.wake.best==3 and p.state.wake.shards>0 and p.state.gear.drops>=12,"Earn gear and shards from real fights")
	w.queue_free()
	await suite.process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.save_path))
	Astral.reduced_motion = before

func enemy_rules() -> void:
	var p := campaign()
	p.state.lineup = ["kaia","nysera"]
	var was := Astral.reduced_motion
	Astral.reduced_motion = true
	for key in ["wake","keel","throne"]:
		Wake.start(p.state,1,"thirst",5)
		while key not in Wake.destinations(p.state):
			if Wake.destinations(p.state)==["throne"]: break
			Wake.resolve(p.state,Wake.destinations(p.state)[0],true,p.team(),{})
		var foe := Wake.enemy(p.state,key)
		var fight := Battle.new()
		suite.root.add_child(fight)
		var foes: Array[Dictionary] = [foe]
		fight.begin(p.team(),foes,p)
		check(not fight.flask,"Dry hold disables flasks")
		var hp: int = foe.hp
		if key=="throne":
			fight.enemies[0].hp = hp/2
			check(fight.enraged(fight.enemies[0]),"Admiral has a second phase")
		fight.party[1].hp = 33
		fight.take_turn("Attack")
		if key=="keel": check(fight.enemies[0].hp==hp-fight.party[0].attack+foe.shell,"Armored Diver blunts ordinary strikes")
		fight.take_turn("Attack")
		check(fight.pulse_due()==(key!="wake"),"Pulse schedule for "+key)
		if key!="keel": check(fight.party[1].hp<33 and fight.party[0].hp==fight.party[0].max_hp,"The wounded are targeted")
		if key=="wake":
			fight.take_turn("Attack")
			fight.take_turn("Attack")
			check(fight.pulse_due(),"Lamplighter telegraphs every third turn")
		Wake.abandon(p.state)
		fight.queue_free()
		await suite.process_frame
	Astral.reduced_motion = was
