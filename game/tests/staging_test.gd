extends RefCounted
const Astral = preload("res://scripts/astral_ui.gd")
const Effect = preload("res://scripts/battle_effect.gd")
const Actor = preload("res://scripts/armed_actor.gd")
const Motion = preload("res://scripts/combat_motion.gd")
const World = preload("res://main.gd")
const Company = preload("res://scripts/company.gd")
const Gear = preload("res://scripts/armory.gd")
const Progress = preload("res://scripts/progress.gd")
var suite: SceneTree

func check(ok: bool, text: String) -> void:
	suite.check(ok,text)

func run(tree: SceneTree) -> void:
	suite = tree
	var original := bool(Astral.reduced_motion)
	var w := World.new()
	var p := w.progress
	p.temporary = true
	p.state.party = ["traveler","nysera","kaia","liora","selene"]
	p.state.recorder = true
	p.state.commission = true
	p.state.village = true
	p.state.rescued = true
	p.state.beacon = true
	Gear.practice(p.state)
	suite.root.add_child(w)
	await suite.process_frame
	check(w.progress.team().size()==3,"Existing deployments remain at three")
	check(p.switch("liora") and p.switch("selene"),"Can deploy a fourth and fifth hero")
	check(p.team().size()==5 and Progress.read_code(p.transfer_code())==p.state,"Full formation survives export")
	w.hero.position = w.field.point("courier")
	w.use_point("courier")
	check(w.courier.visible and w.courier.id=="courier","The courier appears in person")
	w.open_homestead(1)
	await suite.process_frame
	var speaker = w.village_panel.speaker
	for id in ["mira","nysera"]:
		if id=="nysera": w.village_panel.switch(2)
		var earlier: float = speaker.elapsed
		speaker._process(0.05)
		check(speaker.id==id and speaker.elapsed>earlier and speaker.figure.material.get_shader_parameter("lift")!=0.0,"Live town portrait "+id)
		Astral.reduced_motion = true
		speaker._process(0.03)
		check(speaker.bounce==0 and speaker.figure.material.get_shader_parameter("lift")==0.0,"Reduced motion freezes the portrait")
		Astral.reduced_motion = false
	w.dismiss()
	await suite.process_frame
	var model := w.visual
	var motions := {}
	for i in Gear.WEAPONS.size():
		var items := {"main_hand":"w%d3"%i,"off_hand":"o%d1"%(i%4)}
		model.equipment(items,{},{},Progress.DYES)
		var paired: bool = i==7
		for frame in 8:
			model.animate_motion(Vector3(0,0,1.2),0.04)
			check(model.weapon.global_position.is_equal_approx(model.hands[0].global_position),"Walking weapon at palm")
			check(model.other_glove.visible==paired and model.other_glove.position==Vector3.ZERO,"Walking gloves as a pair")
			check(model.support.visible and model.support.mesh==model.Model.shape(Gear.SIDE[i%4]),"Off hand uses selected mesh")
			check(model.support.get_parent()==(model.upper if paired or i%4==2 else model.hands[1]),"Stow quiver and secondary when hands are occupied")
		var actor := Actor.new()
		suite.root.add_child(actor)
		var weapon: String = Gear.WEAPONS[i]
		actor.setup({"id":"kaia","worn":items,"weapon":weapon})
		actor.act("Attack")
		motions[actor.form] = true
		actor.sequence.custom_step(Motion.CONTACT+0.002)
		check(actor.pose==1 and absf(actor.grip.rotation-Motion.FORMS[weapon][4])<0.015,"Contact frame for "+weapon)
		if not Motion.ranged(weapon):
			check(absf(actor.reach()-actor.contact_tip().x-12.0)<2,"Flash follows the cutting edge")
		actor.sequence.custom_step(Motion.RECOVER)
		check(actor.form=="" and not actor.string.visible and actor.airborne==0.0,"Complete the recovery")
		for key in ["mend","rain","flurry","execute"]:
			actor.act("Skill",key)
			check(actor.form!=weapon,"Spell and weapon moves differ")
			actor.sequence.custom_step(0.97)
			check(actor.form=="","Every move returns to the ready stance")
		actor.free()
	check(motions.size()==8,"Eight weapon animations")
	w.open_camp()
	w.spar()
	var fight = w.battle
	check(fight.party.size()==5 and fight.gauges.size()==7,"Full party and two enemies")
	for member in fight.party:
		var at: Vector2 = fight.arena.positions[member.name]
		check(at.y>=490 and at.x>90 and at.x<=640,"No overlap with the brazier")
	fight.arena.strike("Selene","Skill","Hunter","rain")
	# Advance the actual effect tween to the launch frame. A wall-clock wait
	# can skip the entire effect on a slow first texture upload.
	fight.arena.effects.Selene.custom_step(0.165)
	var bolts := 0
	for item in fight.arena.get_children():
		if item is Effect and item.variation=="rain" and item.kind==item.Kind.BOLT:
			bolts += 1
	check(bolts==2,"Both enemies receive a spell projectile")
	w.queue_free()
	await suite.process_frame
	Astral.reduced_motion = original
