extends RefCounted
const Progress = preload("res://scripts/progress.gd")
const Tales = preload("res://scripts/camp_tales.gd")
const World = preload("res://main.gd")
const Depths = preload("res://scripts/depths.gd")
const Astral = preload("res://scripts/astral_ui.gd")
var suite: SceneTree

func check(ok: bool, what: String) -> void:
	suite.check(ok,what)

func setup() -> Progress:
	var p := Progress.new()
	p.save_path = "user://tales_%d.json" % Time.get_ticks_usec()
	p.state.party = Progress.Company.ORDER.duplicate()
	p.state.reduced_motion = true
	p.state.beacon = true
	p.state.rescued = true
	p.state.village = true
	p.state.commission = true
	p.state.recorder = true
	p.state.case_closed = true
	p.state.depths.runs = 1
	p.state.depths.best = 3
	p.state.depths.clears = 1
	p.state.inventory.moonroot = Tales.PERKS.size()
	p.state.inventory.sungrain = 8
	return p

func run(tree: SceneTree) -> void:
	suite = tree
	unlocks()
	routes()
	consequences()
	await interface()

func unlocks() -> void:
	var p := Progress.new()
	var s := p.state
	var before: Dictionary = s.duplicate(true)
	for k in ["bonds","gifts","relationships"]: before.erase(k)
	check(Progress.normalize(before,true)==s,"Older journey codes gain an empty story log")
	check(not p.answer("nysera",0,1) and not p.relationship("nysera",true),"Cannot date before rescue")
	p.save_path = "user://tales_unlocks_%d.json" % Time.get_ticks_usec()
	s.beacon = true
	p.recruit_nysera()
	check(Tales.conversation(s,"nysera",0).size()==3,"Unmet characters cannot interject")
	check(not p.answer("unknown",0,1) and not p.answer("nysera",1,0) and not p.answer("nysera",0,2),"Reject unavailable responses")
	check(p.answer("nysera",0,1) and not s.romance and s.affection==20,"Flirting is not a dating commitment")
	check(not p.answer("nysera",0,0) and not p.answer("nysera",1,0),"No duplicate perk or premature scene")
	s.inventory.moonroot = 2
	check(p.gift("nysera","moonroot") and s.affection==28,"Gifts can unlock the second scene early")
	p.gift_nysera("moonroot")
	check(s.inventory.moonroot==1,"Camp and farm share Nysera’s gift limit")
	check(p.answer("nysera",1,1) and not p.answer("nysera",2,0),"Last choice waits for chapter or dungeon")
	check(Progress.read_code(p.transfer_code())==s,"Gift route survives export and import")
	check(not p.answer("traveler",0,0),"Council requires the whole company and both clues")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.save_path))
	p = setup()
	s = p.state
	s.depths = Depths.EMPTY.duplicate(true)
	check(not p.answer("traveler",0,0),"No group scene before a bell clear")
	s.case_closed = false
	check(p.answer("kaia",0,1) and p.answer("kaia",1,1) and not p.answer("kaia",2,1),"Recorder permits the second scene")
	s.depths = {"runs":1,"clears":1,"best":3,"run":{}}
	check(p.answer("kaia",2,0) and Tales.stage(s,"kaia")=="Close friends","Bell clear also unlocks the final invitation")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.save_path))
	p = setup()
	p.save_path = "user://tales_unavailable_%d/missing" % Time.get_ticks_usec()
	var snapshot := p.state.duplicate(true)
	check(not p.gift("liora","moonroot") and snapshot==p.state,"Save failure refunds a gift")
	check(not p.answer("liora",0,0) and snapshot==p.state,"Save failure rolls back scene progress")
	for pair in [["bonds",{"kaia":[-1]}],["bonds",{"kaia":[0.5]}],["bonds",{"nysera":[0,0,1]}],["bonds",{"traveler":[1,0]}],["gifts",{"liora":[100,3]}],["relationships",{"selene":true}],["relationships",{"nysera":0}],["bonds",{"kaia":{}}]]:
		var bad: Dictionary = snapshot.duplicate(true)
		bad[pair[0]] = pair[1]
		check(Progress.normalize(bad,true).is_empty(),"Reject malformed story data "+str(pair))

func routes() -> void:
	for pick in 2:
		var p := setup()
		var s := p.state
		s.farm_owned = true
		for id in Tales.PERKS:
			var base := p.combatant(id)
			check(p.gift(id,"moonroot") and not p.gift(id,"sungrain"),"One gift per person today")
			for n in 3:
				var lines := Tales.conversation(s,id,n)
				for turn in lines:
					check(turn[0] in s.party and turn[1].length()>0,"Story speaker and dialogue")
				if n>0: check(lines[0][1]==Tales.TALES[id][n].echo[pick],"Recall the earlier response")
				check(p.answer(id,n,pick) and not p.answer(id,n,pick),"One decision per episode")
				check(Progress.read_code(p.transfer_code())==s,"Journey code preserves every story choice")
			check(Tales.dating(s,id)==bool(pick) and Tales.affinity(s,id)==68,"Romance is a choice with equal affinity")
			var perk: Array = Tales.PERKS[id]
			var stats: Dictionary = p.combatant(id).bonuses
			check(stats.get(perk[0],0)==base.bonuses.get(perk[0],0)+perk[1],"Both paths grant the advertised bonus")
			check(p.relationship(id,not bool(pick)) and not p.relationship(id,not bool(pick)),"Respect current relationship")
			check(p.combatant(id).bonuses==stats and s.bonds[id][2]==pick,"Changing a relationship preserves the perk and original memory")
			check(Progress.read_code(p.transfer_code())==s,"Persist independent relationship and replay")
			s.lineup = [id]
			check(Depths.begin(p,78),"Start a run with a bond")
			var quote := Depths.reaction(s,"fire",3)
			check(quote.contains(Tales.ECHOES[id][1-pick]),"Personalized rest stop dialogue")
			check(Depths.abandon(p),"Close the test route")
		p.rest()
		check(p.gift("kaia","sungrain") and Tales.affinity(s,"kaia")==72,"Sleeping resets gift limits")
		check(p.load_game() and p.state==s,"Every relationship survives disk reload")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p.save_path))

func consequences() -> void:
	for answer in 2:
		var p := setup()
		check(p.answer("traveler",0,answer) and not p.answer("traveler",0,1-answer),"A single council verdict")
		check(Progress.read_code(p.transfer_code())==p.state,"Both verdicts round trip")
		check(Depths.begin(p,15736),"Start a post-council route")
		var s := p.state
		var layout := Depths.rooms(s.depths.run)
		var opened := 0
		for i in 16:
			var next := -1
			for cell in range(1,15):
				if cell not in s.depths.run.cleared and Depths.valid_destination(s.depths.run,cell):
					next = cell
					break
			if next<0: break
			if layout[next] in Depths.BATTLES: Depths.finish(p,next,true,p.team())
			else:
				var coins: int = s.credits
				Depths.visit(p,next,"ward")
				if layout[next]=="cache":
					check(s.credits==coins+4*answer,"Private warning funds supply caches")
					opened += 1
		var flasks: int = s.inventory.flask
		check(opened>0 and not Depths.visit(p,0).is_empty(),"Visit a chest and take the stairs")
		check(s.inventory.flask==flasks+1-answer,"Public warning adds a flask per descent")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p.save_path))

func interface() -> void:
	var previous := Astral.reduced_motion
	var w := World.new()
	var p := setup()
	w.progress = p
	suite.root.add_child(w)
	w.open_camp("nysera")
	w.camp.talk.pressed.emit()
	var f := w.story
	check(is_instance_valid(f) and not w.camp.visible and f.mode=="index","Camp opens a dedicated story view")
	f.menu[0].pressed.emit()
	w.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(f.mode=="index" and p.state.bonds.is_empty(),"Back cancels before a choice")
	for i in 3:
		f.menu[i].pressed.emit()
		for step in 9:
			if f.mode!="lines": break
			f.forward.pressed.emit()
		check(f.mode=="options" and f.answers[0].visible and f.answers[1].visible,"Two labeled responses")
		f.answers[1].pressed.emit()
		for step in 5:
			if f.mode=="index": break
			f.forward.pressed.emit()
	check(f.bond.visible and p.state.romance and p.state.affection==60,"Finish a dating route")
	var snapshot := p.state.duplicate(true)
	f.menu[2].pressed.emit()
	for step in 10:
		if f.mode=="index": break
		f.forward.pressed.emit()
	check(f.mode=="index" and snapshot==p.state,"Replay cannot grant more affinity or change decisions")
	f.bond.pressed.emit()
	f.forward.pressed.emit()
	f.answers[1].pressed.emit()
	check(not p.state.romance and p.relationship_stage()=="Close friends","Choose friendship from a dating route")
	f.gifts[1].pressed.emit()
	check(f.gifts[0].disabled and p.state.affection==68,"Gift controls share the daily limit")
	w.dismiss()
	check(w.camp.visible and not is_instance_valid(w.story),"Back to the camp roster")
	w.camp.faces.traveler.pressed.emit()
	w.camp.talk.pressed.emit()
	f = w.story
	f.menu[0].pressed.emit()
	check(f.sky.texture==f.COUNCIL and not f.portraits[1].visible,"Full illustrated council")
	for i in 5: f.forward.pressed.emit()
	f.answers[0].pressed.emit()
	check(Tales.verdict(p.state)==0,"Choose public warning in camp")
	w.dismiss()
	w.dismiss()
	w.dismiss()
	w.open_journal()
	await suite.process_frame
	check(w.journal.get_global_rect().end.y<=720 and w.journal.get_global_rect().end.x<=1280,"Council journal fits the display")
	w.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.save_path))
	await suite.process_frame
	Astral.reduced_motion = previous
