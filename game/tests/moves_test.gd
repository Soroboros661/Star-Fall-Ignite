extends RefCounted
const Actor = preload("res://scripts/armed_actor.gd")
const Motion = Actor.Motion
const Pose = Actor.Pose
const Art = Actor.Style
const Company = Actor.Company
const Astral = Actor.Astral
const Battle = preload("res://scripts/battle.gd")
const Camp = preload("res://scripts/camp.gd")
var suite: SceneTree

func check(ok: bool, what: String) -> void:
	suite.check(ok,what)

func run(tree: SceneTree) -> void:
	suite = tree
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/company/breath.gdshader")
	Actor.Art.surface(material,{"chest":"brine_chest","leggings":"dawn_leggings","feet":"night_feet"},true)
	check(material.get_shader_parameter("chest")==Actor.Art.shade("brine_chest"),"Plate retains its set color")
	for gear in [{"chest":"field_coat","feet":"night_feet"},{"chest":"brine_chest","cosmetic":"moon_hare"},{"leggings":"dawn_leggings"}]:
		Actor.Art.surface(material,gear,true)
		for slot in ["chest","leggings","feet"]:
			check(material.get_shader_parameter(slot)==Color.TRANSPARENT,"No leftover dyes on signature or cosmetic "+slot)
	var original := Art.cel
	var reduced := Astral.reduced_motion
	Astral.reduced_motion = false
	for cel in [false,true]:
		Art.cel = cel
		for id in Company.ORDER: verify_hero(id)
		await suite.process_frame
	check(Motion.form("bow","cut","nysera")=="uppercut","Monk retains an uppercut with a bow")
	check(Motion.form("staff","cut","traveler")=="starcut","Vanguard keeps a slash with a staff")
	check(Motion.form("bow","burn","kaia")=="brand","Knight ignites her blade independently of equipment")
	check(Motion.timing("oriel","spear",false)[0]>Motion.timing("pip","spear",false)[0],"Personality changes preparation")
	check(Motion.timing("kaia","sword",true)[4]!=Motion.timing("kaia","sword",false)[4],"Backswing reverses the cut")
	await preview()
	await retarget()
	Art.cel = original
	Astral.reduced_motion = reduced

func verify_hero(id: String) -> void:
	var hero := Company.member(id,1)
	var actor := Actor.new()
	suite.root.add_child(actor)
	actor.setup(hero)
	check(actor.art.texture.resource_path.contains("/cel/")==Art.cel,"Battle art follows preference "+id)
	var key := Pose.key(id,Art.cel)
	var techniques := {}
	for move in Company.SPELLS[id]:
		check(Motion.TECHNIQUES.has(move[2]),"Spell choreography "+move[0])
		actor.act("Skill",move[2])
		techniques[str(actor.steps)] = true
		actor.sequence.custom_step(Motion.CONTACT+0.001)
		check(actor.pose==actor.steps[1],"Contact pose for "+move[0])
		if not Motion.ranged(actor.form):
			check(absf(actor.reach()-actor.contact_tip().x-12.)<2.,"Melee contact is measured at the striking limb "+move[0])
		actor.sequence.custom_step(1.1)
		check(actor.form.is_empty() and actor.airborne==0. and not actor.string.visible,"Recover from "+move[0])
	check(techniques.size()==4,"Class techniques use individual drawings "+id)
	for i in 8:
		var pose := Pose.CRANE+i
		actor.set_pose(pose)
		check(actor.art.material.get_shader_parameter("matte")>=0.48,"Action sheet rejects translucent backdrops "+key)
		var marks: Array = Pose.MARKS[key][i]
		var expected := Vector2(marks[0],marks[1])
		check(actor.art.texture.resource_path.ends_with(key+"_action.png"),"Correct action costume "+key)
		check(actor.art.offset==-expected and actor.art.texture.get_size()==Vector2(1536,1024),"Fixed sole anchor "+key)
		check(actor.grip.position.is_equal_approx((Vector2(marks[2],marks[3])-expected)*actor.art.scale),"Drawn hand and item match "+key)
		check(not Geometry2D.triangulate_polygon(actor.art.polygon).is_empty(),"No self intersections "+key)
		check(Geometry2D.is_point_in_polygon(Vector2(marks[2],marks[3]),actor.art.polygon),"Both hands stay in their own drawing "+key)
		check(Geometry2D.is_point_in_polygon(Vector2(marks[4],marks[5]),actor.art.polygon),"Supporting hand stays in its drawing "+key)
	actor.rest()
	actor.performance.age = actor.performance.period-actor.performance.offset
	actor.performance.advance(.085/actor.performance.rate)
	check(actor.performance.blink>0.9 and actor.art.material.get_shader_parameter("eye_l").z>0.,"Blink in formation "+id)
	actor.act("Attack")
	var first := actor.steps.duplicate()
	actor.sequence.custom_step(1.3)
	actor.act("Attack")
	check(actor.alternate and (actor.steps!=first or id=="nysera"),"Vary a second attack "+id)
	actor.sequence.custom_step(1.3)
	actor.free()
	for costume in Actor.Gear.COSTUMES:
		var dressed := Actor.new()
		suite.root.add_child(dressed)
		hero.worn = {"cosmetic":costume}
		dressed.setup(hero)
		var sheet := dressed.art.texture
		for index in range(Pose.CAST+1):
			dressed.set_pose(index)
			check(dressed.pose<3 and dressed.art.texture==sheet,"Keep "+costume+" for "+id)
			check(not Geometry2D.triangulate_polygon(dressed.art.polygon).is_empty(),"Valid costume bounds "+id)
		dressed.free()

func preview() -> void:
	var progress := Camp.Progress.new()
	progress.temporary = true
	progress.state.party = Company.ORDER.duplicate()
	var before := progress.state.duplicate(true)
	var camp := Camp.new()
	suite.root.add_child(camp)
	camp.begin(progress,"branna")
	var stage := camp.rehearsal
	camp.skills.get_child(3).pressed.emit()
	check(stage.visible and not camp.portrait.visible and stage.sample==3,"Skill opens the move inspector")
	var previous := stage.actor.cel
	camp.change_art()
	check(stage.actor.cel!=previous and stage.sample==3,"Compare the same move across styles")
	stage.actor.sequence.custom_step(Motion.CONTACT/stage.playback+0.001)
	check(stage.actor.pose==Pose.KICK,"Dancer finishes with a kick")
	stage.options[2].pressed.emit()
	check(stage.playback==1.0,"Preview at game speed")
	camp.select("liora")
	stage.attack()
	check(stage.actor.pose==Pose.DRAW and stage.actor.string.visible and stage.actor.bow_tips.size()==2,"Draw anchored to bow and fingers")
	stage.block()
	check(stage.actor.guarded and not stage.actor.string.visible,"Interrupt preview with Guard")
	camp.close_moves()
	check(not stage.visible and camp.portrait.visible,"Return to portrait")
	Astral.reduced_motion = true
	camp.demonstrate(0)
	check(stage.actor.sequence==null and stage.beat==null and stage.options[2].disabled and stage.actor.pose==Pose.STRIKE,"Reduced motion displays still poses")
	camp.close_moves()
	check(progress.state==before,"Preview does not spend Focus or change a save")
	camp.queue_free()
	await suite.process_frame
	Astral.reduced_motion = false

func retarget() -> void:
	var fight := Battle.new()
	suite.root.add_child(fight)
	var friends: Array[Dictionary] = [Company.member("nysera",1),Company.member("traveler",1)]
	var opponents: Array[Dictionary] = [{"name":"Hunter","hp":1,"max_hp":1,"attack":1},{"name":"Scout","hp":90,"max_hp":90,"attack":1}]
	fight.begin(friends,opponents)
	fight.party[0].focus = 2
	var hits := []
	fight.combat_event.connect(func(actor,action,target,_amount):
		if actor!="Nysera" or action!="Skill": return
		hits.append(target)
		check(fight.arena.strike_targets[actor]==target,"Flurry steps toward the remaining foe"))
	await fight.take_turn("Skill",3)
	check(hits==["Hunter","Scout","Scout"],"Three hits with retarget")
	check(fight.arena.fighters.Nysera.position.distance_to(fight.arena.positions.Nysera)<1.,"Recover on original mark")
	fight.queue_free()
	await suite.process_frame
