extends Control
const Astral = preload("res://scripts/astral_ui.gd")
const Skills = preload("res://scripts/skill_panel.gd")
const Company = preload("res://scripts/company.gd")
const Progress = preload("res://scripts/progress.gd")
const HeroView = preload("res://scripts/hero_view.gd")
const Lineup = preload("res://scripts/lineup.gd")
const CAMP = preload("res://art/company/camp.png")
signal art_changed
var art_button: Button
var moves_button: Button
var rehearsal := preload("res://scripts/rehearsal.gd").new()
signal gear_requested(hero: String)
signal talk_requested(hero: String)
signal passage
signal descent
signal spar
signal closed
var data: Progress
var selected := ""
var faces := {}
var portrait := HeroView.new()
var card := Control.new()
var head := Astral.heading("")
var role := Astral.label("",21)
var story := Astral.label("",20)
var join: Button
var lead: Button
var ferry_button: Button
var back: Button
var talk: Button
var skills := VBoxContainer.new()
var squad: Button
var lineup: Lineup
var hint := Astral.label("",20,Astral.MINT)
var sparks := Node2D.new()
var elapsed := 0.0
var motes: Array[Vector3] = []

func button(parent: Control, text: String, callback: Callable, where: Vector2, width: int, height: int, tint := Astral.MINT) -> Button:
	var b := Astral.action(parent,text,callback,width,height)
	b.add_theme_font_size_override("font_size",20)
	b.position = where
	Astral.accent(b,tint)
	return b

func begin(progress: Progress, first := "", expedition := false) -> void:
	size = Vector2(1280,720)
	data = progress
	var sky := TextureRect.new()
	sky.texture = CAMP
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.size = size
	sky.modulate = Color(0.8,0.80,0.87)
	add_child(sky)
	add_child(sparks)
	sparks.draw.connect(embers)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8622
	for i in 64: motes.append(Vector3(rng.randf_range(72,686),rng.randf_range(0,463),rng.randf_range(0,TAU)))
	add_child(portrait)
	portrait.shared_stage = true
	portrait.position = Vector2(217,73)
	portrait.size = Vector2(452,577)
	add_child(rehearsal)
	visibility_changed.connect(func():
		if not visible: close_moves())
	var column := GridContainer.new()
	column.columns = 2
	add_child(column)
	column.position = Vector2(25,23)
	column.add_theme_constant_override("h_separation",6)
	column.add_theme_constant_override("v_separation",7)
	for id in Company.ORDER:
		var choice := button(column,"",select.bind(id),Vector2.ZERO,92,95)
		choice.clip_contents = true
		var face := TextureRect.new()
		choice.add_child(face)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.texture = HeroView.thumbnail(id)
		face.size = Vector2(88,88)
		face.position = Vector2(2,1)
		face.mouse_filter = MOUSE_FILTER_IGNORE
		var name_tag := Astral.label("",15)
		name_tag.size = Vector2(89,26)
		name_tag.position = Vector2(2,68)
		name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_tag.mouse_filter = MOUSE_FILTER_IGNORE
		name_tag.add_theme_constant_override("outline_size",6)
		name_tag.add_theme_color_override("font_outline_color",Color("#0a1025"))
		choice.add_child(name_tag)
		faces[id] = choice
	Astral.stagger(column)
	var ink := Panel.new()
	ink.add_theme_stylebox_override("panel",Astral.frame(Color("#081424f4"),Astral.LINE,2))
	ink.size = Vector2(581,675)
	ink.position = Vector2(676,22)
	add_child(ink)
	ink.add_child(card)
	card.size = ink.size
	head.position = Vector2(24,18)
	head.add_theme_font_size_override("font_size",31)
	card.add_child(head)
	role.position = Vector2(25,70)
	role.add_theme_font_size_override("font_size",19)
	card.add_child(role)
	talk = button(card,"Talk",func(): talk_requested.emit(selected),Vector2(195,14),114,51,Color("#ffbbbf"))
	button(card,"Gear",func(): gear_requested.emit(selected),Vector2(319,14),103,51)
	back = button(card,"Title" if data.temporary and not expedition else "Return",closed.emit,Vector2(433,14),125,51,Astral.GOLD)
	story.position = Vector2(25,103)
	story.size = Vector2(528,82)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(story)
	skills.position = Vector2(23,188)
	skills.add_theme_constant_override("separation",6)
	card.add_child(skills)
	hint.position = Vector2(23,551)
	hint.size = Vector2(535,45)
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(hint)
	join = button(card,"",change.bind(false),Vector2(22,599),265,56,Astral.GOLD)
	lead = button(card,"Move to front",change.bind(true),Vector2(296,599),263,56)
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel",Astral.frame(Astral.INK,Astral.LINE))
	bar.position = Vector2(24,646)
	bar.size = Vector2(636,52)
	add_child(bar)
	squad = button(bar,"Lineup",review,Vector2.ZERO,365 if data.temporary else 472,52,Astral.GOLD)
	squad.clip_text = true
	if not expedition:
		ferry_button = button(self,"",passage.emit,Vector2(226,22),149,54,Astral.GOLD)
		ferry_button.add_theme_font_size_override("font_size",16)
	if data.temporary and not expedition:
		button(bar,"Spar",spar.emit,Vector2(512,0),124,52)
	if data.state.commission and not expedition:
		button(bar,"Dungeon",descent.emit,Vector2(374 if data.temporary else 479,0),133 if data.temporary else 156,52,Astral.GOLD)
	moves_button = button(self,"Moves",toggle_moves,Vector2(383,22),132,54)
	art_button = button(self,"Art · "+HeroView.Art.title(),change_art,Vector2(523,22),141,54)
	select(first if Company.HEROES.has(first) else Company.active(data.state)[0])
	faces[selected].grab_focus()

func change_art() -> void:
	HeroView.Art.cel = not HeroView.Art.cel
	art_button.text = "Art · "+HeroView.Art.title()
	for id in faces: faces[id].get_child(0).texture = HeroView.thumbnail(id)
	portrait.show_hero(selected,portrait.gear)
	if rehearsal.visible: rehearsal.start(data.combatant(selected),true)
	art_changed.emit()

func toggle_moves() -> void:
	if rehearsal.visible:
		close_moves()
	else:
		show_moves()
		rehearsal.options[0].grab_focus()

func show_moves() -> void:
	if rehearsal.visible: return
	moves_button.text = "Portrait"
	portrait.hide()
	rehearsal.start(data.combatant(selected))
	hint.text = "Try an attack, guard or spell. No Focus spent."

func close_moves() -> void:
	if not rehearsal.visible: return
	rehearsal.stop()
	moves_button.text = "Moves"
	portrait.show()
	update_team()
	if is_visible_in_tree(): moves_button.grab_focus()

func select(id: String) -> void:
	if id == selected: return
	selected = id
	portrait.show_hero(id,Progress.Armory.loadout(data.state,id))
	for child in skills.get_children():
		skills.remove_child(child)
		child.queue_free()
	for i in range(4):
		Skills.row(skills,id,i,demonstrate.bind(i),534,true)
	Astral.stagger(skills)
	update_team()
	if rehearsal.visible: rehearsal.start(data.combatant(selected))

func demonstrate(index: int) -> void:
	show_moves()
	rehearsal.play(index)
	hint.text = "%s   ·   Costs %d Focus in combat." % [Company.SPELLS[selected][index][0],Company.SPELLS[selected][index][1]]
	portrait.impulse = -0.24
	Astral.Score.fx("pulse",1.25+index*0.12)

func change(front: bool) -> void:
	if selected in data.state.party:
		data.switch(selected,front)
	elif data.enlist(selected):
		Astral.Score.fx("award")
	update_team()
	faces[selected].grab_focus()

func update_team() -> void:
	var active := Company.active(data.state)
	if ferry_button:
		var count := Progress.Wake.ready(data.state)
		ferry_button.text = ("Night Ferry" if data.state.case_closed or data.temporary else "Awards")+("   ◆ %d" % count if count>0 else "")
	var can_join := Company.available(data.state,selected)
	var recruited: bool = selected in data.state.party
	var hero: Dictionary = Company.HEROES[selected]
	var names := PackedStringArray()
	for id in Company.ORDER:
		var present := active.find(id)
		var available := Company.available(data.state,id)
		var tag := "%d  " % (present+1) if present >= 0 else ("+  " if available else "")
		faces[id].get_child(0).modulate = Color.WHITE if (id in data.state.party or available) else Color("#87899b")
		faces[id].get_child(1).text = tag+Company.HEROES[id].name
		Astral.accent(faces[id],Astral.GOLD if selected == id else (Company.tint(id) if present>=0 else Color("#69758c")))
	for id in active: names.append(Company.HEROES[id].name)
	squad.text = "Lineup  %d/%d     %s" % [active.size(),Company.CAPACITY," · ".join(names)]
	squad.add_theme_font_size_override("font_size",14 if data.temporary and active.size()>=4 else 17)
	if active.size()==Company.CAPACITY and data.temporary: squad.text = "Lineup  ·  "+", ".join(names)
	head.text = hero.name
	var member := data.combatant(selected)
	role.text = "%s   /   %d HP   ·   %d ATK   /   %s" % [hero.job,member.max_hp,member.attack,Progress.Wake.progress_line(data.state,selected)]
	role.add_theme_font_size_override("font_size",18)
	role.modulate = Company.tint(selected)
	story.text = hero.bio
	talk.disabled = not recruited
	var n := Progress.Tales.count(data.state,selected)
	var ready := Progress.Tales.gate(data.state,selected,n,data.temporary)==""
	talk.text = ("Council" if selected=="traveler" else "Talk")+("  ◆" if ready else "")
	talk.add_theme_font_size_override("font_size",17 if selected=="traveler" else 20)
	join.text = "Recruit" if can_join else "Awaiting contract"
	join.disabled = not can_join
	lead.disabled = not recruited or active[0] == selected
	hint.text = hero.contract
	if can_join: hint.text = "Ready to join you in Emberfall."
	if recruited:
		hint.text = "Front fighter takes strikes. Guard to reduce damage."
		if ready: hint.text = "New at the fire    /    "+Progress.Tales.TALES[selected][n].title
		elif n==3:
			var affinity := Progress.Tales.affinity(data.state,selected)
			hint.text = "%s    ·    %d / 100    ·    %s" % [Progress.Tales.stage(data.state,selected),affinity,Progress.Tales.PERKS[selected][2]]
			if affinity==100 or data.temporary: talk.text = "Talk   ◆"
		if selected in active:
			join.text = "Bench" if active.size() > 1 else "Last fighter"
			join.disabled = active.size() == 1
		else:
			join.text = ("Replace "+Company.HEROES[active[-1]].name) if active.size() == Company.CAPACITY else "Deploy"
			join.disabled = false

func review() -> void:
	if is_instance_valid(lineup): return
	close_moves()
	lineup = Lineup.new()
	add_child(lineup)
	lineup.picked.connect(close_review)
	lineup.begin(data.state,selected)

func close_review(id := "") -> void:
	if not is_instance_valid(lineup): return
	lineup.hide()
	lineup.queue_free()
	lineup = null
	if id!="":
		select(id)
		faces[id].grab_focus()
	else: squad.grab_focus()

func _process(delta: float) -> void:
	if not is_visible_in_tree() or Astral.reduced_motion: return
	elapsed += delta
	sparks.queue_redraw()

func embers() -> void:
	for v in motes:
		var height := fposmod(v.y+elapsed*(24+v.z*6.1),535)
		var p := Vector2(v.x+18*cos(v.z+height*0.052),641-height)
		var alpha := (0.51+sin(elapsed*3+v.z)*0.42)*sin(height*PI/535.)
		sparks.draw_circle(p,5.0,Color("#ff7517",alpha*0.33))
		sparks.draw_circle(p,1+v.z*0.3,Color("#ffd675",alpha))
