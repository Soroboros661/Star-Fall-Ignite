extends RefCounted
const Title = preload("res://scripts/title.gd")
const View = preload("res://scripts/hero_view.gd")
const Art = View.Art
const Company = View.Company
const Astral = View.Astral
const CONFIG := "user://ci_styles.cfg"
var suite: SceneTree

func check(ok: bool, description: String) -> void:
	suite.check(ok,description)

func run(tree: SceneTree) -> void:
	suite = tree
	var previous := Astral.reduced_motion
	var prior_style := Art.cel
	Astral.reduced_motion = false
	var view := View.new()
	view.size = Vector2(451,620)
	view.shared_stage = true
	tree.root.add_child(view)
	for alt in [false,true]:
		Art.cel = alt
		for id in Company.ORDER:
			check(View.thumbnail(id).atlas.resource_path.contains("/cel/")==alt,"Face badge "+id)
			for costume in ["","moon_hare","solar_guard","harlequin"]:
				var gear := {"main_hand":"f7"}
				if costume!="": gear.cosmetic = costume
				view.show_hero(id,gear)
				var tex := view.figure.texture
				var bounds := Rect2(Vector2.ZERO,tex.get_size()) if view.look<0 else view.figure.region_rect
				check(tex.resource_path.contains("/cel/")==alt,"Active style applies to every costume and signature")
				check(Rect2(Vector2.ZERO,tex.get_size()).encloses(bounds),"No adjacent costume in crop")
				var landmarks := Art.landmarks(id,view.look)
				for i in [0,2,4]:
					check(bounds.has_point(Vector2(landmarks[i],landmarks[i+1])),"Face inside selected atlas cell")
				for palm in [view.right,view.glove]:
					var center: Vector2 = palm.position-view.figure.offset
					check(palm.visible and Rect2(Vector2.ZERO,bounds.size).has_point(center),"Gauntlet attached inside body art")
				if alt:
					var sole: int = Art.SIGNATURE[id][0] if view.look<0 else Art.COSTUMES[id][view.look][0]
					check(is_equal_approx(view.ground.y-(bounds.size.y-sole)*view.factor,view.shadow.position.y),"Alternate shoes meet shadow")
					check(view.ground.y-bounds.size.y*view.factor>=0,"No clipped hair or ears in shared stage")
		for id in ["mira","courier"]:
			view.show_hero(id)
			check(view.figure.texture.resource_path.contains("/cel/")==alt,"Residents use style")
			check(view.figure.region_rect.has_point(Vector2(Art.landmarks(id)[4],Art.landmarks(id)[5])),"Resident lips within crop")
	var track := view.performance
	track.age = track.period-track.offset
	track.advance(0.08)
	check(track.blink>0.9,"Eyes close briefly")
	track.advance(0.17)
	check(track.blink==0.0,"Eyes reopen")
	view.speak("A. B!")
	track.advance(1./(19.5*track.rate))
	check(track.talk>0.8,"Open vowel")
	track.advance(1./(19.5*track.rate))
	check(track.talk<0.01,"Punctuation pause")
	track.advance(4.)
	check(track.talk==0.0 and track.voice.is_empty(),"No loop on finished lines")
	view.speak("Again")
	Astral.reduced_motion = true
	track.advance(0.07)
	check(track.blink==0.0 and track.talk==0.0 and track.voice.is_empty(),"Reduced motion stops expressions")
	view.free()
	Astral.reduced_motion = false
	await preference()
	Art.cel = prior_style
	Astral.reduced_motion = previous

func boot() -> Title:
	var title := Title.new()
	title.paths.assign(["user://ci_style1","user://ci_style2","user://ci_style3"])
	title.preferences = CONFIG
	title.score.path = "user://ci_style_audio.cfg"
	suite.root.add_child(title)
	return title

func preference() -> void:
	var settings := ConfigFile.new()
	settings.set_value("title","slot",1)
	settings.save(CONFIG)
	var title := boot()
	check(not Art.cel,"Old config opens painted art")
	title.show_settings()
	var toggle := title.panel.find_child("CelArt",true,false) as CheckButton
	toggle.button_pressed = true
	title.close_panel()
	check(Art.cel and title.slot==1,"Enable ink on title without changing slot")
	title.practice()
	var w := title.world
	var camp := w.camp
	camp.select("pip")
	var prior := w.progress.state.duplicate(true)
	camp.art_button.pressed.emit()
	check(not Art.cel and camp.portrait.figure.texture==View.ART.pip and camp.selected=="pip","Switch in place")
	check(w.field.nysera.texture==View.ART.nysera,"Change field art in place")
	camp.art_button.pressed.emit()
	check(Art.cel and w.progress.state==prior and w.field.nysera.texture.resource_path.contains("/cel/"),"Art toggle leaves party and progress intact")
	camp.talk.pressed.emit()
	var scene := w.story
	scene.read(0)
	scene.turns = scene.turns.duplicate(true)
	for row in [["pip","Hello!"],["traveler","Hey."],["","A pause."]]:
		scene.turns[0] = row
		scene.paint_line()
		for character in scene.portraits:
			check(character.performance.voice.is_empty()==(character.id!=row[0]),"Only active speaker animates")
		scene.line.visible_ratio = 0.25
		scene.advance()
		for character in scene.portraits: check(character.performance.voice.is_empty(),"Skip interrupts speaking")
	title.queue_free()
	await suite.process_frame
	Art.cel = false
	title = boot()
	check(Art.cel and title.slot==1,"Camp preference survives restart")
	title.queue_free()
	await suite.process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CONFIG))
