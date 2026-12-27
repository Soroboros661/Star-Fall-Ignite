extends RefCounted
## Cross-class interactions must work with real battle turns and Auto.
const Battle = preload("res://scripts/battle.gd")
const Company = Battle.Company
const Astral = Battle.Astral
const Tactics = Battle.Tactics
const Techniques = Battle.Techniques
var suite: SceneTree

func check(ok: bool, what: String) -> void:
	suite.check(ok,what)

func create(ids: Array) -> Battle:
	var units: Array[Dictionary] = []
	for id in ids: units.append(Company.member(id,1))
	var enemies: Array[Dictionary] = [{"name":"Hunter","hp":120,"max_hp":120,"attack":5}]
	var fight := Battle.new()
	suite.root.add_child(fight)
	fight.begin(units,enemies)
	return fight

func run(tree: SceneTree) -> void:
	suite = tree
	var reduced := Astral.reduced_motion
	Astral.reduced_motion = true
	var duo := create(["luma","kesh","pip"])
	var foe := duo.enemies[0]
	var runner := duo.party[1]
	runner.hp -= 12
	runner.focus = 2
	check(Tactics.choose(duo)==["Skill",0],"Auto opens a single target with Call sign")
	duo.take_turn("Skill")
	check("Echo 3" in Techniques.condition(foe),"Echo amount appears on the target")
	check(Tactics.choose(duo)==["Skill",3],"Auto sees an Echo before the leap")
	duo.take_turn("Skill",3)
	check(foe.hp==75 and foe.echo==2 and runner.hp==runner.max_hp-7,"Allied marks amplify Death leap and heal Kesh")
	foe.bleed = 2
	Techniques.afflictions(duo,foe)
	check(foe.hp==70 and foe.echo==2 and foe.bleed==1,"Bleed cannot trigger Echo")
	Techniques.afflictions(duo,foe)
	Techniques.afflictions(duo,foe)
	check(foe.hp==65 and foe.bleed==0 and "Bleed" not in Techniques.condition(foe),"Bleed expires after two enemy turns")
	duo.free()

	var solo := create(["kesh"])
	check(Tactics.choose(solo)==["Skill",0],"Kesh primes a solo target")
	solo.take_turn("Skill")
	check(solo.enemies[0].bleed==1 and solo.enemies[0].hp==100,"Rake delivers the first wound before retaliation")
	solo.party[0].focus = 2
	solo.take_turn("Skill",3)
	check(solo.enemies[0].hp==62,"Leap exploits Kesh’s own wound before the second tick")
	solo.free()

	var flurry := create(["luma","nysera","traveler"])
	flurry.party[1].hp -= 20
	flurry.party[1].focus = 2
	flurry.take_turn("Skill")
	flurry.take_turn("Skill",3)
	check(flurry.party[1].hp==40 and flurry.enemies[0].echo==0,"Each successful hit in a flurry spends one Echo")
	check(not Techniques.marked(flurry.enemies[0]),"No bonus after all Echoes are spent")
	flurry.party[2].hp -= 10
	flurry.take_turn("Attack")
	check(flurry.party[2].hp==45,"Spent Echoes never heal again")
	flurry.free()
	Astral.reduced_motion = reduced
	await suite.process_frame
