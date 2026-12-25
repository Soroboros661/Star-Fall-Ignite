extends SceneTree
const Progress = preload("res://scripts/progress.gd")
var failures := 0
func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("TEST FAILED: "+description)
func _initialize() -> void:
	var p = Progress.new()
	p.save_path = "user://ci_test_progress.json"
	p.recruit_nysera()
	p.recruit_nysera()
	check(p.state["credits"] == 40,"Recruitment reward only once")
	p.state["village"] = true
	check(p.buy_farm(),"Buy farmhouse")
	check(not p.buy_farm(),"Prevent repeat purchase")
	check(p.trade(true,"moonroot"),"Buy Moonroot seed")
	p.tend_plot(0,"moonroot")
	p.rest()
	check(p.state["plots"][0]["growth"] == 0,"Unwatered crop does not grow")
	for i in range(3):
		p.tend_plot(0)
		p.rest()
	p.tend_plot(0)
	check(p.state["inventory"].get("moonroot",0) == 2,"Correct crop harvest")
	p.gift_nysera("moonroot")
	p.gift_nysera("moonroot")
	check(p.state["affection"] == 8,"Daily gift limit")
	check(p.set_dye("boots",3),"Valid dye")
	check(not p.set_dye("boots",99),"Reject invalid dye")
	var q = Progress.new()
	q.save_path = p.save_path
	check(q.load_game(),"Load saved state")
	check(q.state["credits"] == p.state["credits"],"Restore numeric currency")
	check(q.state["dyes"].get("boots") == 3,"Restore dye")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.save_path))
	print("GAMEPLAY TEST FAILURES: ",failures)
	quit(1 if failures else 0)
