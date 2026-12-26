extends RefCounted
const Progress = preload("res://scripts/progress.gd")
const Depths = preload("res://scripts/depths.gd")
const Astral = preload("res://scripts/astral_ui.gd")
const World = preload("res://main.gd")
const Battle = preload("res://scripts/battle.gd")
var suite: SceneTree

func check(passed: bool, description: String) -> void:
	suite.check(passed,description)

func run(tree: SceneTree) -> void:
	suite = tree
	test_layouts()
	test_migration()
	await expedition()
	await setbacks()

func test_layouts() -> void:
	var patterns := {}
	for route_seed in range(1,301):
		for floor_index in Depths.FLOORS:
			var layout := Depths.generate(route_seed,floor_index)
			patterns[str(layout)] = true
			check(layout==Depths.generate(route_seed,floor_index),"Route is reproducible")
			check(layout.size()==16 and layout.count("") in range(1,5),"12–15 rooms per floor")
			check(layout[15]=="entry" and layout[0]==("bell" if floor_index==2 else "gate"),"Correct endpoints")
			check((layout[11] in Depths.BATTLES)!=(layout[14] in Depths.BATTLES),"Safe and hostile first steps")
			for kind in ["well","fire","shrine","watch","pack","singer","cache"]:
				check(layout.has(kind),"Guaranteed "+kind)
			# Walk the graph independently. The exit closes behind the party.
			var reached := [Depths.ENTRY]
			var j := 0
			while j < reached.size():
				var current: int = reached[j]
				j += 1
				if current==Depths.EXIT: continue
				for cell in Depths.around(current):
					check(abs(cell%4-current%4)+abs(cell/4-current/4)==1,"Bridge cannot wrap around")
					if cell not in reached and layout[cell]!="": reached.append(cell)
			check(reached.size()==16-layout.count(""),"Every room reachable without passing through the stairs")
	check(patterns.size()>880,"Changing a seed or floor reshuffles the map")

func campaign() -> Progress:
	var p := Progress.new()
	p.temporary = true
	p.state.reduced_motion = true
	p.state.beacon = true
	p.recruit_nysera()
	p.state.village = true
	p.state.commission = true
	p.enlist("kaia")
	p.enlist("liora")
	p.state.lineup = ["kaia","nysera","liora"]
	return p

func test_migration() -> void:
	var p := Progress.new()
	p.temporary = true
	check(not Depths.begin(p,155),"The courier unlocks the dungeon")
	p = campaign()
	var old: Dictionary = p.state.duplicate(true)
	old.erase("depths")
	check(Progress.normalize(old,true)==p.state,"Accept saves from before the dungeon")
	check(not Depths.begin(p,-1) and Depths.begin(p,15736) and not Depths.begin(p,5),"Only one active route")
	var active: Dictionary = p.state.depths.run
	var layout := Depths.rooms(active)
	var enemy := 11 if layout[11] in Depths.BATTLES else 14
	check(Depths.visit(p,enemy).is_empty(),"A walk cannot bypass combat")
	check(Depths.visit(p,0).is_empty() and Depths.finish(p,0,true,p.team()).is_empty(),"No jumping to exit")
	check(Depths.path(layout,active,-1).is_empty() and Depths.path(layout,active,16).is_empty(),"Ignore out of bounds")
	check(Progress.read_code(p.transfer_code())==p.state,"Restore fresh expedition via code")
	for data in [["seed",0],["seed",1.1],["at",1],["floor",3],["cleared",[15,enemy,enemy]],["cleared",[15,0]],["cleared",[15,6]],["cleared",[15,-1]],["oaths",["fang"]],["hp",{"kaia":-1}],["hp",{"selene":5}]]:
		var bad: Dictionary = p.state.duplicate(true)
		bad.depths.run[data[0]] = data[1]
		check(Progress.normalize(bad,true).is_empty(),"Reject damaged expedition "+str(data))
	# Fail the save before an item is committed.
	var snapshot: Dictionary = p.state.duplicate(true)
	p.temporary = false
	p.save_path = "user://missing_%d/not_a_save" % Time.get_ticks_usec()
	check(Depths.visit(p,25-enemy,"ward").is_empty() and snapshot==p.state,"Room rolls back on IO failure")
	check(not Depths.abandon(p) and p.state==snapshot,"Failed abandon leaves the checkpoint intact")

func enter_room(w: World, cell: int, ward := false) -> void:
	var d := w.dungeon
	check(not d.controls[cell].disabled,"Map target enabled for room %d" % cell)
	d.controls[cell].pressed.emit()
	check(not d.action.disabled and d.selected==cell,"Player can select and confirm this room")
	if ward:
		check(d.second.visible and not d.second.disabled,"Oath offers Ward")
		d.second.pressed.emit()
	else:
		d.action.pressed.emit()

func resolve_battle(w: World) -> void:
	var fight: Battle = w.battle
	check(is_instance_valid(fight) and fight.active,"Encounter begins")
	if not is_instance_valid(fight): return
	for turn in 66:
		if not fight.active: break
		var actor: Dictionary = fight.party[fight.cursor]
		var hurt := fight.party.any(func(m): return m.hp<=m.max_hp-15)
		if fight.pulse_due():
			check(fight.banner.text.contains("DEATH KNELL"),"Keeper telegraphs the party hit")
			fight.actions.get_child(2).pressed.emit()
		elif actor.id=="liora" and hurt and actor.focus:
			fight.open_book()
			fight.book.choices[3 if actor.focus==2 else 2].pressed.emit()
		elif actor.focus>0:
			fight.open_book()
			var index := 3 if actor.focus==2 else (1 if fight.living(fight.enemies)==0 and fight.enemies.size()==2 else 0)
			fight.book.choices[index].pressed.emit()
		else:
			fight.actions.get_child(0).pressed.emit()
	check(not fight.active and fight.living(fight.enemies)==-1,"Defeat "+str(fight.enemies[0].name)+" with class actions")
	if not fight.active: w.dismiss()
	await suite.process_frame

func expedition() -> void:
	var old: bool = Astral.reduced_motion
	var w := World.new()
	var p := campaign()
	p.save_path = "user://choir_%d.json" % Time.get_ticks_usec()
	p.temporary = false
	w.progress = p
	check(Depths.begin(p,15736),"Start saved expedition")
	suite.root.add_child(w)
	w.hud.descent.emit()
	var d := w.dungeon
	var layout := d.layout.duplicate()
	var fight_at := 11 if layout[11] in Depths.BATTLES else 14
	d.select(0)
	check(d.action.disabled and d.prompt.text.contains("sealed"),"Visible but sealed exit")
	d.camp.pressed.emit()
	check(is_instance_valid(w.camp) and not d.visible,"Manage formation on the map")
	w.dismiss()
	d.pack.pressed.emit()
	check(is_instance_valid(w.inventory_panel) and not d.visible,"Manage equipment between rooms")
	w.dismiss()
	check(d.visible and d.mode=="map","Return to route")
	enter_room(w,25-fight_at)
	var first: Dictionary = p.state.duplicate(true)
	w.dismiss()
	await suite.process_frame
	check(not is_instance_valid(w.dungeon) and w.hud.dungeon.text=="Resume dungeon","Leave preserves route")
	check(p.load_game() and p.state==first,"Load exact loot and position from disk")
	w.hud.descent.emit()
	d = w.dungeon
	check(d.layout==layout and d.hero_at==d.point(25-fight_at),"Recreate the same route and traveler position")
	enter_room(w,15)
	enter_room(w,25-fight_at)
	check(p.state==first,"Backtracking cannot collect a reward twice")
	var visited := {}
	for floor_index in Depths.FLOORS:
		if p.state.depths.run.is_empty(): break
		check(p.state.depths.run.floor==floor_index,"Arrival on the correct floor")
		layout = d.layout.duplicate()
		# Sweep side rooms first. No forced wins, debug equipment or healing.
		for step in 16:
			var route: Dictionary = p.state.depths.run
			if route.is_empty(): break
			var next := -1
			for kind in ["shrine","cache","pack","singer","watch","fire","well"]:
				for i in range(1,15):
					if layout[i]==kind and i not in route.cleared and Depths.valid_destination(route,i):
						next = i
						break
				if next>=0: break
			if next<0: break
			var key: String = layout[next]
			visited[key] = true
			var ward: bool = key=="shrine" and "ward" not in route.oaths
			var drops: int = p.state.gear.drops
			enter_room(w,next,ward)
			if key in Depths.BATTLES: await resolve_battle(w)
			if key in Depths.BATTLES or key=="cache":
				check(p.state.gear.drops==drops+1,"One drop per victory or cache")
			check(Progress.read_code(p.transfer_code())==p.state,"Saved floor %d %s" % [floor_index+1,key])
			if next not in route.cleared: break
		if p.state.depths.run.is_empty(): break
		var current: Dictionary = p.state.depths.run
		check(current.cleared.size()==15-layout.count(""),"All optional rooms can be reached")
		var stats := Depths.team(p)[0]
		check(stats.attack==p.team()[0].attack+current.oaths.count("fang")*3 and stats.bonuses.ward==9,"Both oath effects carry over")
		enter_room(w,0)
		if floor_index==2: await resolve_battle(w)
	check(visited.size()==7 and p.state.depths.clears==1 and d.mode=="lobby","Clear all room kinds and defeat the Keeper")
	check(p.load_game() and p.state.depths.run.is_empty() and p.state.depths.best==3 and p.state.depths.clears==1,"Victory saved")
	check(p.state.xp>100 and p.state.credits>75 and p.state.inventory.flask>=3,"Keep battle and campfire rewards")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.save_path))
	w.queue_free()
	await suite.process_frame
	Astral.reduced_motion = old

func setbacks() -> void:
	var old: bool = Astral.reduced_motion
	var w := World.new()
	var p := campaign()
	w.progress = p
	suite.root.add_child(w)
	w.open_dungeon()
	var d := w.dungeon
	d.action.pressed.emit()
	var active: Dictionary = p.state.depths.run
	check(d.mode=="map" and active.seed>0,"Lobby starts a fresh random route")
	d.confirm_abandon()
	w.dismiss()
	check(d.mode=="map" and p.state.depths.run==active,"Back cancels abandonment")
	d.retire.pressed.emit()
	d.second.pressed.emit()
	check(d.mode=="lobby" and p.state.depths.run.is_empty(),"Confirmation ends the expedition")
	d.action.pressed.emit()
	p.state.depths.run.hp = {"kaia":0,"nysera":1,"liora":0}
	var enemy := 11 if d.layout[11] in Depths.BATTLES else 14
	var gear: Dictionary = p.state.gear.duplicate(true)
	enter_room(w,enemy)
	var fight: Battle = w.battle
	check(fight.cursor==1,"Fallen leader skips turn on entry")
	fight.actions.get_child(0).pressed.emit()
	check(not fight.active and fight.living(fight.party)==-1,"Party can lose with persistent wounds")
	w.dismiss()
	check(d.mode=="lobby" and p.state.depths.run.is_empty() and p.state.gear==gear and p.state.depths.clears==0,"Wipe ends only this run, keeps gear")
	w.queue_free()
	await suite.process_frame
	Astral.reduced_motion = old
