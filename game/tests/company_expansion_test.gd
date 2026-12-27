extends RefCounted
const Progress = preload("res://scripts/progress.gd")
const Gear = Progress.Armory
const Company = Progress.Company
const Tales = Progress.Tales
const Balcony = preload("res://scripts/balcony.gd")
const Artist = preload("res://scripts/hero_view.gd")
const Actor = preload("res://scripts/armed_actor.gd")
const Skills = preload("res://scripts/skill_panel.gd")
const Motion = preload("res://scripts/combat_motion.gd")
const World = preload("res://main.gd")
const Astral = preload("res://scripts/astral_ui.gd")
var suite: SceneTree

func check(ok: bool, what: String) -> void:
	suite.check(ok,what)

func run(tree: SceneTree) -> void:
	suite = tree
	contracts()
	portraits()
	await encounters()
	await scenes()

func contracts() -> void:
	var p := Progress.new()
	p.temporary = true
	var s := p.state
	s.beacon = true
	p.recruit_nysera()
	s.village = true
	check(p.enlist("kesh") and not p.enlist("luma"),"Kesh joins at the village, Luma waits for the commission")
	s.party.erase("kesh")
	check(not p.enlist("veyra") and not p.enlist("oriel"),"No early contracts")
	check(p.enlist("pip") and not p.enlist("rue"),"Pip arrives with the village")
	s.commission = true
	check(p.enlist("luma") and not p.enlist("luma"),"Luma joins once on commission")
	s.party.erase("luma")
	check(p.enlist("rue") and not p.enlist("branna"),"The Choir gate holds until the Keeper falls")
	var locked := s.duplicate(true)
	locked.party.append("branna")
	check(Progress.normalize(locked,true).is_empty(),"Block forged Bell Keeper unlocks")
	s.party.erase("pip")
	s.party.erase("rue")
	check(Company.available(s,"veyra") and not Company.available(s,"oriel"),"Courier unlocks foxkin")
	s.recorder = true
	s.depths = {"clears":1,"best":3,"runs":1,"run":{}}
	for id in ["liora","kaia","selene"]: p.enlist(id)
	check(Tales.decision(s,"traveler",0,1),"Original council still works with five members")
	check(Progress.read_code(p.transfer_code())==s,"Can restore the original five-person council")
	s.case_closed = true
	check(p.enlist("veyra") and p.enlist("oriel") and p.enlist("branna") and not p.enlist("veyra"),"New contracts without duplicate recruitment")
	check(Progress.read_code(p.transfer_code())==s,"Enlisting more heroes preserves a past council")
	check(p.switch("veyra",true) and p.switch("oriel") and p.team()[0].id=="veyra","Promote and deploy from reserve")
	var wrong := s.duplicate(true)
	wrong.party.erase("kaia")
	check(Progress.normalize(wrong,true).is_empty(),"Extra contracts do not replace the required witnesses")
	var icons := {}
	for id in Company.ORDER:
		check(id in Artist.ART and id in Artist.FACES and id in Company.TEMPO,"Complete portrait data for "+id)
		check(Company.SPELLS[id].size()==4,"Four spells per class")
		for i in 4:
			var tex := Skills.icon(id,i)
			check(Rect2(Vector2.ZERO,tex.atlas.get_size()).encloses(tex.region),"Spell icon fully inside atlas")
			icons[[tex.atlas.resource_path,tex.region]] = true
	check(icons.size()==4*Company.ORDER.size(),"Unique spell art per move")

func portraits() -> void:
	var view := Artist.new()
	view.shared_stage = true
	view.size = Vector2(647,1044)
	suite.root.add_child(view)
	var heights := {}
	for id in Company.ORDER:
		for costume in ["","moon_hare","solar_guard","harlequin"]:
			var items := {"main_hand":"f6","off_hand":"o03"}
			if costume!="": items.cosmetic = costume
			view.show_hero(id,items)
			var size_ := view.figure.region_rect.size if view.look>=0 else view.figure.texture.get_size()
			var sole: int = Artist.SOLES[id][view.look+1]
			var y: float = view.ground.y+(sole-size_.y)*view.factor
			check(is_equal_approx(y,view.shadow.position.y),"Soles and portrait shadows coincide")
			check(view.ground.y-size_.y*view.factor>=0,"Hair and crowns fit inside dialogue")
			if costume=="": heights[id] = view.factor*sole
			check(view.right.scale.x<view.right.scale.y and view.right.position.y<0,"Heirloom spear is proportionate and held")
	check(heights.luma<heights.veyra*1.04 and heights.kesh>heights.oriel,"Wings and ears retain individual proportions")
	check(heights.veyra<heights.nysera and heights.kaia>heights.nysera and heights.oriel>heights.kaia,"Relative heights survive shared staging")
	view.free()
	var veyra := Actor.new()
	suite.root.add_child(veyra)
	veyra.setup({"id":"veyra","weapon":"dagger","worn":{"main_hand":"f2","off_hand":"o03"}})
	check(veyra.pose==0,"Keep the shield off the corsair’s face at rest")
	veyra.set_pose(2)
	check(veyra.side.offset.y>0.39*veyra.side.texture.get_height(),"Shield rides below the crossed forearm")
	veyra.free()

func encounters() -> void:
	var old := Astral.reduced_motion
	var w := World.new()
	var p := w.progress
	p.temporary = true
	p.state.party = Company.ORDER.duplicate()
	p.state.lineup = ["veyra","oriel","nysera","kaia","liora"]
	Gear.practice(p.state)
	suite.root.add_child(w)
	Astral.reduced_motion = true
	w.open_camp("oriel")
	await suite.process_frame
	for id in Company.ORDER:
		var box: Rect2 = w.camp.faces[id].get_global_rect()
		check(box.end.y<=642 and box.size.y>=65,"Accessible character card "+id)
	var original: Array = p.state.lineup.duplicate()
	p.state.lineup = ["pip","branna","rue","nysera","oriel"]
	w.camp.squad.pressed.emit()
	var review = w.camp.lineup
	check(w.controller_scope()==review and review.portraits.size()==5,"Lineup receives directional focus")
	check(review.portraits.pip.figure.scale.y<review.portraits.rue.figure.scale.y and review.portraits.pip.shadow.global_position.y==review.portraits.rue.shadow.global_position.y,"Personal stature on a common floor")
	w.controller_action("pack")
	check(not is_instance_valid(w.inventory_panel),"Lineup owns hotkeys")
	review.buttons.pip.pressed.emit()
	check(w.camp.selected=="pip" and w.controller_scope()==w.camp and p.state.lineup[0]=="pip","Jump to a specific hero without rearranging")
	w.controller_action("journal")
	check(is_instance_valid(w.camp.lineup) and w.dismiss() and not is_instance_valid(w.camp.lineup),"Back exits lineup only")
	p.state.lineup = original
	w.camp.gear_requested.emit("oriel")
	var pack := w.inventory_panel
	await suite.process_frame
	var end := 0.0
	for id in p.state.party:
		var rect: Rect2 = pack.selector[id].get_global_rect()
		check(rect.position.x>=end and rect.end.x<=934,"Armory tab %s clear of adjacent targets %s after %s" % [id,rect,end])
		end = rect.end.x
	w.close_pack()
	w.spar()
	var battle = w.battle
	check(battle.arena.drawings.Veyra is Actor and battle.arena.drawings.Oriel is Actor,"New heroes use their own battle art with default weapons")
	check(Motion.form("sword","hook")=="snare" and Motion.form("axe","lance")=="prism","Weapon overrides preserve signature moves")
	battle.toggle_auto()
	for turn in 90:
		if not battle.active: break
		battle.delay = 0.0
		battle._process(0.4)
	check(not battle.active and battle.living(battle.enemies)<0,"New squads have working Auto policies")
	w.dismiss()
	w.queue_free()
	await suite.process_frame
	Astral.reduced_motion = old

func scenes() -> void:
	var old := Astral.reduced_motion
	var w := World.new()
	var p := w.progress
	p.save_path = "user://terrace_%d.json"%Time.get_ticks_usec()
	var s := p.state
	for key in ["beacon","rescued","village","commission","recorder","case_closed","farm_owned"]: s[key] = true
	s.party = Company.ORDER.duplicate()
	s.depths = {"runs":1,"best":3,"clears":1,"run":{}}
	s.inventory.moonroot = 5*Tales.PERKS.size()
	s.reduced_motion = true
	suite.root.add_child(w)
	Astral.reduced_motion = true
	w.open_camp("nysera")
	var names := {}
	for id in Tales.PERKS:
		check(Balcony.read(s,id,false).is_empty(),"Scenes require the full bond")
		for n in 3: check(p.answer(id,n,1),"Complete story for "+id)
		check(Balcony.read(s,id,false).is_empty() and not Balcony.read(s,id,true).is_empty(),"Campaign needs 100 affinity and Practice can preview")
		for day in 5:
			check(p.gift(id,"moonroot"),"Max affinity by gifting "+id)
			p.rest()
		check(Tales.affinity(s,id)==100 and not p.gift(id,"moonroot"),"Affinity stops at 100")
		w.camp.select(id)
		w.camp.talk.pressed.emit()
		var f := w.story
		for date in [true,false]:
			if not date:
				check(p.relationship(id,false),"Return to friendship")
				f.overview()
			var snapshot := s.duplicate(true)
			check(not f.visit.disabled and f.visit.visible,"Terrace can be visited")
			f.visit.pressed.emit()
			check(f.episode==-2 and f.sky.texture==f.TERRACE and f.mode=="lines","Terrace presentation")
			names[f.heading.text] = true
			var visitor: Artist = f.portraits[1]
			var center: Vector2 = Artist.CENTERS[id][0]
			var bust_y: float = visitor.position.y+visitor.ground.y-(1.0-center.y)*visitor.figure.texture.get_height()*visitor.factor
			check(bust_y<421.0,"Face and shoulders clear of dialogue for "+id)
			for line in f.turns:
				check(line[0] in ["","traveler",id] and line[1].length()<=214,"Conversation fits and uses known speakers")
				check(not f.portraits[1].right.visible and not f.portraits[0].right.visible,"Leave weapons at the door")
				f.advance()
			check(f.mode=="index" and snapshot==s,"Replay has no cost or progression effect")
		f.back()
		await suite.process_frame
	check(names.size()==Tales.PERKS.size()*2,"Two distinct visits per companion")
	check(p.load_game() and p.state==s and Progress.read_code(p.transfer_code())==s,"Maxed bonds and friendship preferences survive import")
	w.queue_free()
	await suite.process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.save_path))
	Astral.reduced_motion = old
