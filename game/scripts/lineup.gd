extends Control
## All fighters share a single physical floor and camera. Choosing a fighter
## returns to their card without changing lineup order, gear or the save.
const Astral = preload("res://scripts/astral_ui.gd")
const Company = preload("res://scripts/company.gd")
const Gear = preload("res://scripts/armory.gd")
const HeroView = preload("res://scripts/hero_view.gd")
const BACKDROP = preload("res://art/company/camp.png")
signal picked(id: String)
var portraits := {}
var buttons := {}
var back: Button

func begin(state: Dictionary, selected: String) -> void:
	size = Vector2(1280,720)
	var sky := TextureRect.new()
	sky.texture = BACKDROP
	sky.size = size
	sky.modulate = Color(0.65,0.64,0.75)
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(sky)
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel",Astral.frame(Astral.INK,Astral.LINE))
	bar.position = Vector2(24,18)
	bar.size = Vector2(1232,74)
	add_child(bar)
	var header := Astral.heading("Battle lineup")
	header.position = Vector2(24,14)
	bar.add_child(header)
	var hint := Astral.label("The front fighter takes the first hit. Select a fighter to manage them.",20)
	hint.position = Vector2(330,24)
	bar.add_child(hint)
	back = Astral.action(bar,"Return",picked.emit.bind(""),153,54)
	back.position = Vector2(1066,10)
	Astral.accent(back,Astral.GOLD)
	var team := Company.active(state)
	var step := minf(364.0,1216.0/team.size())
	for i in team.size():
		var id: String = team[i]
		var x := 640.0+step*(i-(team.size()-1)*0.5)
		var worn := Gear.loadout(state,id).duplicate()
		# Show the outfits without long weapons covering adjacent faces.
		worn.erase("main_hand")
		worn.erase("off_hand")
		var person := HeroView.new()
		person.shared_stage = true
		person.position = Vector2(x-152,110)
		person.size = Vector2(304,503)
		add_child(person)
		person.show_hero(id,worn)
		person.elapsed = i*0.57
		portraits[id] = person
		var label := "%d    %s\n%s" % [i+1,Company.HEROES[id].name,Company.HEROES[id].job]
		var button := Astral.action(self,label,picked.emit.bind(id),step-12,79)
		button.position = Vector2(x-step*0.5+6,619)
		button.add_theme_font_size_override("font_size",19)
		Astral.accent(button,Astral.GOLD if i==0 else Company.tint(id))
		buttons[id] = button
	buttons.get(selected,buttons[team[0]]).grab_focus()
	Astral.reveal(self)
