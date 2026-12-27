extends Control
## A private conversation or the camp council. The roster is hidden while
## this screen owns focus. A completed scene can be reread without resaving.
const Astral = preload("res://scripts/astral_ui.gd")
const Company = preload("res://scripts/company.gd")
const Progress = preload("res://scripts/progress.gd")
const Tales = preload("res://scripts/camp_tales.gd")
const Portrait = preload("res://scripts/hero_view.gd")
const Balcony = preload("res://scripts/balcony.gd")
const TERRACE = preload("res://art/company/balcony.png")
const CAMP = preload("res://art/company/camp.png")
const COUNCIL = preload("res://art/company/watchfire.png")
const ROSE := Color("#ffb6bf")
const GIFTS := {
	"luma":"Ooh. I can get three stations off a stalk of this. Four if you hold the other end. And then we eat it!",
	"kesh":"You realise you’ve just fed a stray. I’m going to follow you home now.",
	"rue":"Garlic? Relax. That’s my dad’s side. My mum’s side gets the runs from cheese.",
	"pip":"Is this lunch? Hang on. I wrote EAT SOMETHING on my glove and then I ate the glove. Kidding. Mostly.",
	"branna":"My aunt used to roast these on the tip of a horn. A bloody stupid idea. Here, hold this.",
	"veyra":"I can hear you trying not to laugh. Yes, my tail wags. No, you can’t tell the captain.",
	"oriel":"I saw two futures. I ate it in both. Thank you.",
	"nysera":"Taren used to steal these before supper. I’ll put one aside for him.",
	"kaia":"I’ll trade you my secret recipe. Take the food off the fire before it turns black.",
	"selene":"A thing I love about roots. They know which way is down. Half the academy doesn’t.",
	"liora":"I was going to pretend I’d share, but you know me better than that."
}
signal closed
var data: Progress
var hero := ""
var episode := 0
var turns := []
var page := 0
var mode := ""
var replay := false
var sky := TextureRect.new()
var embers := Node2D.new()
var portraits: Array[Portrait] = []
var notebook := Control.new()
var dialogue := Control.new()
var title: Label
var affinity: Label
var bar := ProgressBar.new()
var note: Label
var menu: Array[Button] = []
var gifts: Array[Button] = []
var visit: Button
var bond: Button
var to_camp: Button
var heading: Label
var speaker: Label
var line: Label
var prompt: Label
var meter: Label
var forward: Button
var answers: Array[Button] = []
var glow: Tween
var reveal: Tween
var age := 0.0
var motes: Array[Vector3] = []

func plate(owner_: Control, rect: Rect2) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.add_theme_stylebox_override("panel",Astral.frame(Color("#071222f2"),Astral.LINE,2))
	owner_.add_child(panel)
	return panel

func text(owner_: Control, at: Vector2, width: int, points: int, color := Color("#fff1dc"), display := false) -> Label:
	var label := Astral.label("",points,color)
	if display: label.add_theme_font_override("font",Astral.DISPLAY)
	label.position = at
	label.size.x = width
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = MOUSE_FILTER_IGNORE
	owner_.add_child(label)
	return label

func button(owner_: Control, caption: String, at: Vector2, width: int, height: int, callback: Callable, color := Astral.MINT) -> Button:
	var b := Astral.action(owner_,caption,callback,width,height)
	b.position = at
	b.add_theme_font_size_override("font_size",21)
	Astral.accent(b,color)
	return b

func begin(progress: Progress, id: String) -> void:
	data = progress
	hero = id
	size = Vector2(1280,720)
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.size = size
	add_child(sky)
	embers.draw.connect(draw_embers)
	add_child(embers)
	var rng := RandomNumberGenerator.new()
	rng.seed = 661
	for i in 52: motes.append(Vector3(rng.randf_range(0,1280),rng.randf_range(0,650),rng.randf_range(0,TAU)))
	for i in 2:
		var view := Portrait.new()
		add_child(view)
		portraits.append(view)
	build_notebook()
	build_dialogue()
	overview()

func build_notebook() -> void:
	add_child(notebook)
	notebook.size = size
	var frame := plate(notebook,Rect2(580,22,674,675))
	title = text(frame,Vector2(27,22),452,29,Astral.GOLD,true)
	to_camp = button(frame,"Camp",Vector2(507,16),140,53,back,Astral.GOLD)
	affinity = text(frame,Vector2(30,75),610,21,ROSE)
	bar.position = Vector2(30,110)
	bar.size = Vector2(611,10)
	bar.show_percentage = false
	for key in ["background","fill"]:
		var style := Astral.frame(Color("#39243b") if key=="background" else Color("#bd5f78"),ROSE)
		style.set_content_margin_all(0)
		style.shadow_size = 0
		bar.add_theme_stylebox_override(key,style)
	frame.add_child(bar)
	for i in Tales.TALES[hero].size():
		var b := button(frame,"",Vector2(27,140+i*77),620,68,read.bind(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		menu.append(b)
	note = text(frame,Vector2(29,378),612,20,Astral.GOLD)
	note.add_theme_constant_override("line_spacing",3)
	note.size.y = 84
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gifts.append(button(frame,"",Vector2(27,481),301,61,give.bind("sungrain")))
	gifts.append(button(frame,"",Vector2(343,481),304,61,give.bind("moonroot")))
	bond = button(frame,"",Vector2(27,558),301,57,ask,ROSE)
	visit = button(frame,"",Vector2(343,558),304,57,evening,Astral.GOLD)
	var bottom := text(frame,Vector2(27,631),628,17,Astral.MINT)
	bottom.text = "Practice     /     Choices last until you return to the title." if data.temporary else "Chapter I     /     Choices save when you answer."
	if hero==Tales.COUNCIL:
		var brief := text(frame,Vector2(30,237),603,22)
		brief.text = "One fire, five witnesses. Compare the names in the recorder with the token from the bell. Decide who hears the truth about your ship."
		var outcome := text(frame,Vector2(30,486),604,20,Astral.MINT)
		outcome.text = "Broadcast     /     A flask at each stair.\nIn secret     /     Four extra credits in each reliquary."
		outcome.add_theme_constant_override("line_spacing",13)

func build_dialogue() -> void:
	add_child(dialogue)
	dialogue.size = size
	var top := plate(dialogue,Rect2(24,22,510,62))
	heading = text(top,Vector2(19,14),481,24,Astral.GOLD,true)
	button(dialogue,"Scenes",Vector2(1093,22),158,59,back)
	var panel := plate(dialogue,Rect2(25,440,1230,257))
	speaker = text(panel,Vector2(27,16),670,26,Astral.GOLD,true)
	meter = text(panel,Vector2(808,21),389,18,Astral.MINT)
	meter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line = text(panel,Vector2(28,58),1169,25)
	line.add_theme_constant_override("line_spacing",3)
	prompt = text(panel,Vector2(28,152),1168,19,Astral.MINT)
	forward = button(panel,"Continue    →",Vector2(826,180),377,60,advance,Astral.GOLD)
	for i in 2:
		answers.append(button(panel,"",Vector2(26+598*i,181),577,59,answer.bind(i),ROSE if i else Astral.MINT))
	panel.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and mode=="lines":
			advance()
			panel.accept_event())

func overview(message := "") -> void:
	mode = "index"
	notebook.show()
	dialogue.hide()
	sky.texture = CAMP
	sky.modulate = Color("#dddae4")
	portraits[0].hide()
	var view := portraits[1]
	view.show()
	view.shared_stage = false
	view.size = Vector2(559,680)
	view.position = Vector2(12,17)
	view.modulate = Color.WHITE
	view.show_hero(hero,Progress.Armory.loadout(data.state,hero))
	if glow: glow.kill()
	if reveal: reveal.kill()
	notebook.position = Vector2.ZERO
	var s := data.state
	var count := Tales.count(s,hero)
	var council := hero==Tales.COUNCIL
	var points := Tales.affinity(s,hero)
	title.text = "Council at dusk" if council else Company.HEROES[hero].name+"   /   Fireside"
	affinity.text = "The flight recorder    ·    The Hollow Choir" if council else "%s    /    Affinity %d of 100" % [Tales.stage(s,hero),points]
	bar.visible = not council
	if Astral.reduced_motion: bar.value = points
	else:
		glow = create_tween()
		glow.tween_property(bar,"value",float(points),0.33)
	var focus: Button
	for i in menu.size():
		var locked := Tales.gate(s,hero,i,data.temporary)
		var tag := "Replay" if i<count else ("New" if locked=="" else "Locked")
		menu[i].text = "%02d     %s     /     %s" % [i+1,tag,Tales.TALES[hero][i].title]
		menu[i].disabled = locked!=""
		Astral.accent(menu[i],Astral.GOLD if tag=="New" else Astral.MINT)
		if locked=="" and i<=count: focus = menu[i]
	note.text = message
	if message=="":
		if count==menu.size():
			if council:
				note.text = "Your decision    /    "+str(Tales.TALES[hero][0].options[Tales.verdict(s)])
			else:
				note.text = "Bond earned    /    "+str(Tales.PERKS[hero][2])+".\nGive one gift per companion each day."
		else:
			var gate := Tales.gate(s,hero,count,data.temporary)
			note.text = gate if gate!="" else ("Hear the council before choosing." if council else "Each scene gives 20 affinity. Finish all three for "+str(Tales.PERKS[hero][2])+".")
			if not council: note.text += "\n"+("Gift given today." if Tales.gift_day(s,hero)==s.day else "Give one gift per companion each day.")
	for i in 2:
		var crop := "moonroot" if i==1 else "sungrain"
		var stock := int(s.inventory.get(crop,0))
		gifts[i].visible = not council
		gifts[i].text = "%s ×%d     /     +%d" % [crop.capitalize(),stock,8 if i else 4]
		gifts[i].disabled = stock<1 or points>=100 or Tales.gift_day(s,hero)==s.day
	bond.visible = not council and count==3
	bond.text = "Discuss friendship" if Tales.dating(s,hero) else "Ask about dating"
	visit.visible = bond.visible
	visit.disabled = not Balcony.unlocked(s,hero,data.temporary)
	visit.text = "Visit at 100 affinity" if visit.disabled else ("Private date" if Tales.dating(s,hero) else "Terrace with a friend")
	if visit.visible and not visit.disabled:
		if message=="": note.text = "Bond earned    /    "+str(Tales.PERKS[hero][2])+".\nAn evening on the terrace is available."
		focus = visit
	if focus: focus.grab_focus()
	else: to_camp.grab_focus()
	Astral.reveal(notebook)
	embers.queue_redraw()

func give(crop: String) -> void:
	if mode!="index": return
	if not data.gift(hero,crop):
		note.text = "Could not give this gift. Check supplies and storage."
		return
	Astral.Score.fx("award")
	overview("“"+str(GIFTS[hero])+"”")
	portraits[1].impulse = -0.19

func read(index: int) -> void:
	if mode!="index" or Tales.gate(data.state,hero,index,data.temporary)!="": return
	episode = index
	replay = episode<Tales.count(data.state,hero)
	turns = Tales.conversation(data.state,hero,episode)
	launch(Tales.TALES[hero][episode].title)

func evening() -> void:
	if mode!="index": return
	var scene := Balcony.read(data.state,hero,data.temporary)
	if scene.is_empty(): return
	episode = -2
	replay = false
	turns = scene.lines
	launch(scene.title)

func ask() -> void:
	if mode!="index" or Tales.count(data.state,hero)!=3: return
	episode = -1
	replay = false
	var dating := Tales.dating(data.state,hero)
	turns = [[hero,"Would you like to go back to being friends? I’ll still fight beside you, whatever you decide." if dating else "I’d love to go on a date with you. Is that what you want too?"]]
	launch("Where we stand")

func launch(caption: String) -> void:
	notebook.hide()
	dialogue.show()
	heading.text = caption
	sky.texture = COUNCIL if hero==Tales.COUNCIL else (TERRACE if episode==-2 else CAMP)
	sky.modulate = Color.WHITE if hero==Tales.COUNCIL or episode==-2 else Color("#bbb6c9")
	for i in 2:
		var view := portraits[i]
		view.visible = hero!=Tales.COUNCIL
		view.shared_stage = true
		view.position = Vector2((96+i*441) if episode==-2 else (8+i*618),6)
		view.size = Vector2(647,1044)
		view.id = ""
	page = 0
	dialogue.position = Vector2.ZERO
	Astral.reveal(dialogue)
	paint_line()

func paint_line() -> void:
	mode = "lines"
	var id: String = turns[page][0]
	var actor := 1 if id==hero else 0
	for i in 2:
		var view := portraits[i]
		if hero==Tales.COUNCIL: continue
		var name_ := hero if i==1 else (id if actor==0 and id!="" else "traveler")
		if view.id!=name_:
			var worn := Progress.Armory.loadout(data.state,name_).duplicate()
			# Keep faces clear of long weapons and the text box. A close-up
			# needs less height variation than the full lineup.
			worn.erase("main_hand")
			worn.erase("off_hand")
			view.show_hero(name_,worn)
			var height: float = 926.0*Company.STATURE.get(name_,1.0)/Company.TALLEST
			var top := clampf(78.0+(840.0-height)*0.37,66.0,142.0)
			view.position.y = top-view.shadow.position.y+height
		var tint := Color.WHITE if i==actor or id=="" else Color("#9893a6")
		if Astral.reduced_motion: view.modulate = tint
		else:
			view.create_tween().tween_property(view,"modulate",tint,0.18)
			view.performance.stop()
			if i==actor and id!="": view.speak(turns[page][1])
	speaker.text = Company.HEROES[id].name if id!="" else ("On the terrace" if episode==-2 else "By the fire")
	speaker.add_theme_color_override("font_color",Company.tint(id) if id!="" else Astral.GOLD)
	line.text = turns[page][1]
	if reveal: reveal.kill()
	line.visible_ratio = 1
	if not Astral.reduced_motion:
		reveal = create_tween()
		reveal.tween_property(line,"visible_ratio",1.,minf(1.65,line.text.length()*0.014)).from(0.)
	meter.text = ("Replay    /    " if replay else "")+"%02d   ·   %02d" % [page+1,turns.size()]
	for b in answers: b.hide()
	forward.show()
	forward.text = "Continue    →"
	prompt.text = ""
	if page==turns.size()-1:
		if turns[page].size()>2:
			prompt.text = turns[page][2]
			forward.text = "Back to scenes"
		else:
			forward.text = "Your response    →" if not replay else "Your reply    →"
	forward.grab_focus()

func advance() -> void:
	if mode!="lines": return
	for view in portraits: view.performance.stop()
	if line.visible_ratio<0.999:
		if reveal: reveal.kill()
		line.visible_ratio = 1
		return
	if page+1<turns.size():
		page += 1
		paint_line()
	elif turns[page].size()>2: overview()
	elif replay:
		var chosen: int = data.state.bonds[hero][episode]
		reply(chosen,true)
	else: options()

func options() -> void:
	mode = "options"
	forward.hide()
	for i in 2:
		answers[i].show()
		if episode<0:
			answers[i].text = "Keep things as they are" if i==0 else ("Stay friends" if Tales.dating(data.state,hero) else "Start dating")
		else: answers[i].text = Tales.TALES[hero][episode].options[i]
	answers[0].grab_focus()
	if episode<0: prompt.text = "Your bond and battle bonus stay with you."
	elif hero==Tales.COUNCIL: prompt.text = "Public warning    /    A flask at every stair.        Private warning    /    4 extra credits per chest."
	elif episode==2: prompt.text = "Your choice    /    Either path gives "+str(Tales.PERKS[hero][2])+"."
	else: prompt.text = "Choose your reply    /    +20 affinity, up to 100"

func answer(which: int) -> void:
	if mode!="options" or replay or which not in [0,1]: return
	if episode<0:
		if which==0:
			overview()
			return
		if data.relationship(hero,not Tales.dating(data.state,hero)):
			overview("You’re dating." if Tales.dating(data.state,hero) else "You’re close friends.")
			return
	elif data.answer(hero,episode,which):
		Astral.Score.fx("award")
		reply(which,false)
		return
	prompt.text = "Could not save your choice. Free some space and try again."

func reply(which: int, from_memory: bool) -> void:
	var tale: Dictionary = Tales.TALES[hero][episode]
	turns = [["traveler",tale.options[which].get_slice("   /   ",1) if tale.options[which].contains("   /   ") else tale.options[which]]]
	var result := "Memory    /    No changes" if from_memory else "Choice recorded"
	if hero==Tales.COUNCIL:
		if not from_memory: result = "Flasks at the stairs" if which==0 else "Extra credits in reliquaries"
		turns.append(["",tale.answers[which],result])
	elif episode==2:
		turns.append([hero,tale.answers[which]])
		if not from_memory: result = "%s     /     %s" % [Tales.stage(data.state,hero),Tales.PERKS[hero][2]]
		turns.append(["",Tales.AFTER[hero][which],result])
	else:
		if not from_memory: result = "Affinity    /    %d of 100" % Tales.affinity(data.state,hero)
		turns.append([hero,tale.answers[which],result])
	page = 0
	paint_line()

func back() -> void:
	if mode=="index":
		mode = "closed"
		closed.emit()
	elif mode!="closed": overview()

func _process(delta: float) -> void:
	if Astral.reduced_motion: return
	age += delta
	embers.queue_redraw()

func draw_embers() -> void:
	for mote in motes:
		var p := Vector2(mote.x+13*sin(age*0.66+mote.z),fposmod(mote.y-age*25,640)+55)
		var alpha := (0.46+0.38*sin(age*2+mote.z))*p.y/720.
		embers.draw_circle(p,2.0,Color("#ffcd6f",alpha))
