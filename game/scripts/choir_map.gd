extends Control
## A 3D traveler on hand-painted isometric platforms. Buttons are transparent
## hit targets over the room surfaces. Only an explicit action spends a turn.
const Astral = preload("res://scripts/astral_ui.gd")
const Depths = preload("res://scripts/depths.gd")
const Progress = preload("res://scripts/progress.gd")
const Visual = preload("res://scripts/character_visual.gd")
const Map = preload("res://scripts/field_map.gd")
const Atlas = preload("res://scripts/battle_actor.gd")
const HeroView = preload("res://scripts/hero_view.gd")
const TILES = preload("res://art/company/tiles.png")
const PROPS = preload("res://art/company/crypt_props.png")
const BACK = preload("res://art/company/abyss.png")
const DIAMOND := Vector2(117,65)
const BASE := Vector2(449,162)
const COLOR := Color("#75dcd8")
const CREAM := Color("#fff0cf")
signal closed
signal arrange
signal pack_requested
signal encounter(cell: int)
var data: Progress
var board := Control.new()
var header: Label
var sub: Label
var line: Label
var details: Label
var prompt: Label
var goal: Label
var headline: Label
var notice: Label
var bless: Label
var floor_label: Label
var action: Button
var second: Button
var camp: Button
var pack: Button
var back: Button
var retire: Button
var status := Control.new()
var controls := {}
var travel := SubViewportContainer.new()
var body := Visual.new()
var viewport := SubViewport.new()
var world := Node2D.new()
var layout := []
var known := []
var hero_at := Vector2.ZERO
var selected := -1
var walking := false
var elapsed := 0.0
var track := []
var mode := ""
var next_oath := ""
var destination := -1
var lanterns: Array[Vector3] = []

func label(parent: Control, value: String, x: float, y: float, width: float, font_size := 21, color := CREAM) -> Label:
	var t := Astral.label(value,font_size,color)
	t.position = Vector2(x,y)
	t.size.x = width
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

func button(parent: Control, caption: String, callback: Callable, x: int, y: int, width: int, height: int) -> Button:
	var b := Astral.action(parent,caption,callback,width,height)
	b.position = Vector2(x,y)
	b.add_theme_font_size_override("font_size",20)
	Astral.accent(b,COLOR)
	return b

func plate(at: Vector2, extent: Vector2) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel",Astral.frame(Color("#061528eb"),Color("#b6a06b"),2))
	panel.position = at
	panel.size = extent
	add_child(panel)
	return panel

func begin(p: Progress) -> void:
	data = p
	size = Vector2(1280,720)
	var sky := TextureRect.new()
	sky.texture = BACK
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.size = size
	add_child(sky)
	add_child(board)
	board.size = Vector2(893,614)
	board.add_child(world)
	world.draw.connect(paint)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1489
	for i in range(100): lanterns.append(Vector3(rng.randf_range(0,899),rng.randf_range(0,704),rng.randf_range(0,TAU)))
	build_traveler()
	var top := plate(Vector2(22,18),Vector2(857,77))
	header = Astral.heading("Hollow Choir")
	header.position = Vector2(21,10)
	header.add_theme_font_size_override("font_size",26)
	top.add_child(header)
	sub = label(top,"",23,46,490,17,COLOR)
	floor_label = label(top,"",434,15,399,21,Astral.GOLD)
	floor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	goal = label(top,"",368,44,463,17,CREAM)
	goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var side := plate(Vector2(896,18),Vector2(362,683))
	camp = button(side,"Party",ask_party,16,15,106,53)
	pack = button(side,"Gear",ask_pack,127,15,98,53)
	back = button(side,"Leave",leave,231,15,114,53)
	side.add_child(status)
	status.position = Vector2(15,88)
	status.size = Vector2(332,172)
	status.mouse_filter = MOUSE_FILTER_IGNORE
	bless = label(side,"",19,268,330,18,COLOR)
	headline = label(side,"",17,306,332,26,Astral.GOLD)
	headline.add_theme_font_override("font",Astral.DISPLAY)
	details = label(side,"",18,356,325,20)
	details.add_theme_constant_override("line_spacing",2)
	prompt = label(side,"",18,483,327,17,COLOR)
	action = button(side,"Begin",act,16,535,329,64)
	Astral.accent(action,Astral.GOLD)
	second = button(side,"",alternate,16,609,329,54)
	retire = button(side,"End run",confirm_abandon,16,609,329,54)
	var bottom := plate(Vector2(22,612),Vector2(857,89))
	notice = label(bottom,"",21,10,818,20,Astral.GOLD)
	line = label(bottom,"",21,40,819,18)
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.size.y = 43
	var run: Dictionary = data.state.depths.run
	if run.is_empty():
		lobby()
	else:
		rebuild()
		message("Floor restored. Pick a connected room.","Leave at any time to return to town. Your party’s wounds stay with this run.")

func build_traveler() -> void:
	board.add_child(travel)
	travel.size = Vector2(128,128)
	travel.mouse_filter = MOUSE_FILTER_IGNORE
	travel.stretch = true
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	viewport.msaa_3d = Viewport.MSAA_2X
	travel.add_child(viewport)
	viewport.add_child(body)
	var camera := Camera3D.new()
	viewport.add_child(camera)
	camera.position = Vector3(2.2,2.64,2.2)
	camera.look_at(Vector3(0,0.92,0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.99
	camera.current = true
	travel.z_index = 2

func message(title: String, text: String) -> void:
	notice.text = title
	line.text = text

func lobby(result := "", victory := false) -> void:
	mode = "lobby"
	layout = Depths.generate(671,0)
	known.clear()
	for i in layout.size(): known.append(i)
	track.clear()
	travel.hide()
	rebuild_tiles()
	for b in controls.values(): b.disabled = true
	show_party()
	header.text = "Hollow Choir"
	sub.text = "CHAPTER I     /     Example route"
	floor_label.text = "Three floors"
	goal.text = "Best floor  %d     ·     Clears  %d" % [data.state.depths.best,data.state.depths.clears]
	headline.text = ("Bell silenced" if victory else "Regroup") if result!="" else "The descent"
	details.text = "A bell under Emberfall is calling the missing passengers by name. Trace the signal and silence the Keeper."
	prompt.text = "Wounds persist between rooms. Find wells or a campfire to heal."
	if Progress.Tales.verdict(data.state)==0: prompt.text = "The village sends a healing flask to every stair."
	if Progress.Tales.verdict(data.state)==1: prompt.text = "Families hide 4 extra credits in each reliquary."
	bless.text = "Practice    ·    Nothing is saved" if data.temporary else "Party level %d     /     %d credits" % [data.party_level(),data.state.credits]
	action.text = "New expedition" if data.state.depths.runs>0 else "Descend"
	action.disabled = false
	second.hide()
	retire.hide()
	action.grab_focus()
	if result!="":
		message(result,"Nysera   “That’s Taren. He’s alive. And he’s knocking from the other side of the sky.”" if victory else "You keep all previously secured equipment and gems. A new descent reshapes the ruins.")
	else:
		message("The bell tolls once for every seat on your flight.","Nysera   “Seat 14 was empty. It’s been ringing for an hour.”")
	world.queue_redraw()

func rebuild() -> void:
	mode = "map"
	var run: Dictionary = data.state.depths.run
	layout = Depths.rooms(run)
	header.text = Depths.FLOOR_NAMES[run.floor]
	floor_label.text = "Floor %d  /  3     ·     Rank %d" % [run.floor+1,1+mini(5,data.state.depths.clears)]
	sub.text = "HOLLOW CHOIR     /     Route %08d" % run.seed
	goal.text = "Seal broken    ·    Reach the "+("bell" if run.floor==2 else "stairs") if Depths.unlocked(layout,run) else "Defeat one enemy group to break the seal"
	known.clear()
	for i in run.cleared:
		if i not in known: known.append(i)
		for n in Depths.around(i):
			if layout[n]!="" and n not in known: known.append(n)
	if Depths.EXIT not in known: known.append(Depths.EXIT)
	hero_at = point(run.at)
	travel.show()
	move_to(hero_at)
	show_party()
	rebuild_tiles()
	var preferred := -1
	for i in known:
		if i in run.cleared or Depths.path(layout,run,i).is_empty(): continue
		if preferred<0 or (layout[i] in Depths.BATTLES and not Depths.unlocked(layout,run)) or (i==0 and Depths.unlocked(layout,run)):
			preferred = i
	select(preferred if preferred>=0 else run.at)
	action.grab_focus()
	world.queue_redraw()

func show_party() -> void:
	for node in status.get_children():
		status.remove_child(node)
		node.queue_free()
	var run: Dictionary = data.state.depths.run
	var members := data.team() if run.is_empty() else Depths.team(data)
	for i in members.size():
		var member: Dictionary = members[i]
		var compact := members.size()>3
		var y := i*(35 if compact else 58)
		var art := TextureRect.new()
		art.position = Vector2(0,y)
		art.texture = Astral.region(HeroView.ART[member.id],HeroView.FACES[member.id])
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.size = Vector2(32,32) if compact else Vector2(50,50)
		art.mouse_filter = MOUSE_FILTER_IGNORE
		status.add_child(art)
		label(status,member.name,63,y,144,20,CREAM)
		var life := label(status,"%d / %d HP" % [member.hp,member.max_hp],191,y+1,136,18,COLOR if member.hp>0 else Color("#fa8e8a"))
		life.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var bar := ProgressBar.new()
		bar.position = Vector2(63,y+(25 if compact else 31))
		bar.show_percentage = false
		bar.max_value = member.max_hp
		bar.value = member.hp
		for state in ["background","fill"]:
			var bg := Color("#192948") if state=="background" else Color("#339e96")
			var style := Astral.frame(bg,Color("#8eb3ad"))
			style.set_content_margin_all(0)
			style.shadow_size = 0
			bar.add_theme_stylebox_override(state,style)
		status.add_child(bar)
		bar.size = Vector2(263,6 if compact else 11)
	body.equipment(Progress.Armory.loadout(data.state,"traveler"),data.state.wardrobe,data.state.dyes,Progress.DYES)
	if not run.is_empty():
		bless.text = "%d flasks    ·    +%d ATK    ·    +%d barrier" % [data.state.inventory.get("flask",0),run.oaths.count("fang")*3,run.oaths.count("ward")*9]

func point(i: int) -> Vector2:
	var a := i%4
	var b := i/4
	return BASE+Vector2((a-b)*DIAMOND.x,(a+b)*DIAMOND.y)

func rebuild_tiles() -> void:
	for item in controls.values():
		board.remove_child(item)
		item.queue_free()
	controls.clear()
	var on_map := mode=="map"
	for i in layout.size():
		if layout[i]=="": continue
		var b := Button.new()
		b.flat = true
		b.size = Vector2(127,71)
		b.position = point(i)-Vector2(63,42)
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		b.focus_mode = FOCUS_ALL
		for key in ["normal","pressed","hover","disabled","focus"]: b.add_theme_stylebox_override(key,StyleBoxEmpty.new())
		board.add_child(b)
		b.disabled = not on_map or i not in known or Depths.path(layout,data.state.depths.run,i).is_empty()
		b.pressed.connect(select.bind(i))
		b.focus_entered.connect(select.bind(i))
		controls[i] = b

func select(cell: int) -> void:
	if walking or mode!="map" or cell not in known: return
	var run: Dictionary = data.state.depths.run
	selected = cell
	track = Depths.path(layout,run,cell)
	var kind: String = layout[cell]
	var spec: Array = Depths.KINDS[kind]
	var cleared: bool = cell in run.cleared
	var locked: bool = cell==0 and not Depths.unlocked(layout,run)
	headline.text = "Cleared" if cleared else spec[0]
	details.text = "Move along the lit bridges. Cleared rooms give their rewards once." if cleared else spec[1]
	action.text = "Walk here" if cleared else spec[2]
	action.disabled = track.is_empty() or locked
	second.visible = kind=="shrine" and not cleared
	retire.visible = not second.visible
	if second.visible:
		action.text = "Fang   ·   +3 party attack"
		second.text = "Ward   ·   +9 barrier"
	prompt.text = "Path sealed. Win a fight first." if locked else "%d bridge%s    /    %d room%s cleared" % [track.size(),"" if track.size()==1 else "s",run.cleared.size()-1,"" if run.cleared.size()==2 else "s"]
	if kind=="gate" and not locked: prompt.text = "Current floor closes after descent."
	if kind in Depths.BATTLES and not cleared:
		var ready := Depths.team(data).any(func(member): return member.hp>0)
		if not ready:
			action.disabled = true
			prompt.text = "Deploy a living fighter at Party."
		elif not locked:
			var names := PackedStringArray()
			for enemy in Depths.enemies(data,cell): names.append("%s  %d HP" % [enemy.name,enemy.hp])
			prompt.text = "   ·   ".join(names)
	world.queue_redraw()

func pause_inputs(locked: bool) -> void:
	for b in [camp,pack,back,retire,action,second]: b.disabled = locked
	for i in controls:
		controls[i].disabled = locked or mode!="map" or i not in known or Depths.path(layout,data.state.depths.run,i).is_empty()

func act() -> void:
	if walking or action.disabled: return
	match mode:
		"lobby":
			if not Depths.begin(data,randi_range(1,100000000)):
				message("Unable to start a run.","Check storage and the courier’s commission.")
				return
			Astral.Score.fx("bell",0.89)
			rebuild()
			message("Your rope holds. Choose a lit room, then confirm on the right.","Clear one fight per floor. Take side paths for better equipment and blessings.")
		"abandon":
			rebuild()
		"map": depart("fang")

func alternate() -> void:
	if walking: return
	if mode=="abandon":
		if Depths.abandon(data): lobby("Expedition ended.")
		else: message("Could not end this run.","Free some storage and try again.")
	elif mode=="map" and selected>=0 and layout[selected]=="shrine": depart("ward")

func depart(oath: String) -> void:
	var run: Dictionary = data.state.depths.run
	if not Depths.valid_destination(run,selected): return
	destination = selected
	next_oath = oath
	walking = true
	pause_inputs(true)
	if Astral.reduced_motion:
		move_to(point(selected))
		arrive()
		return
	var walk := create_tween()
	var previous := hero_at
	for cell in track:
		walk.tween_method(move_to,previous,point(cell),0.33)
		previous = point(cell)
	walk.tween_callback(arrive)

func move_to(to: Vector2) -> void:
	travel.position = to-Vector2(64,97)
	var delta := to-hero_at
	if delta.length_squared()>0.0001:
		var dir := (Map.RIGHT*delta.x+Map.FORWARD*delta.y/0.55).normalized()
		body.animate_motion(dir*4.1,delta.length()/404.)
	hero_at = to

func arrive() -> void:
	walking = false
	body.animate_motion(Vector3.ZERO,0.016)
	pause_inputs(false)
	var run: Dictionary = data.state.depths.run
	var kind: String = layout[destination]
	if kind in Depths.BATTLES and destination not in run.cleared:
		mode = "fight"
		encounter.emit(destination)
		return
	var result := Depths.visit(data,destination,next_oath)
	resolve(result)

func resolve(result: Dictionary) -> void:
	if result.is_empty():
		rebuild()
		message("Room could not be saved.","The last checkpoint is intact. Check storage before continuing.")
		return
	var kind: String = result.get("kind","")
	if result.get("done",false):
		if kind=="bell":
			Astral.Score.fx("bell",1.11)
			lobby("The bell cracks. "+str(result.message),true)
		else: lobby(result.message)
		return
	rebuild()
	var reaction := "You have already cleared this room."
	if Depths.LINES.has(kind):
		reaction = Depths.reaction(data.state,kind,destination)
		Astral.Score.fx("bell" if kind=="gate" else "award")
	message(result.message,reaction)

func confirm_abandon() -> void:
	if walking or mode!="map": return
	mode = "abandon"
	for b in controls.values(): b.disabled = true
	headline.text = "End this run?"
	details.text = "Leave keeps this route for later. Ending the run discards this layout, wounds and blessings. You keep the loot."
	prompt.text = "You can start a new route afterward."
	retire.hide()
	second.show()
	action.text = "Keep exploring"
	action.disabled = false
	second.text = "End this run"
	action.grab_focus()

func ask_party() -> void:
	if not walking: arrange.emit()

func ask_pack() -> void:
	if not walking: pack_requested.emit()

func returned() -> void:
	show()
	if data.state.depths.run.is_empty(): lobby()
	else: rebuild()

func leave() -> void:
	if walking: return
	if mode=="abandon":
		rebuild()
		return
	closed.emit()

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	if not walking: body.animate_motion(Vector3.ZERO,delta)
	if Astral.reduced_motion: return
	elapsed += delta
	world.queue_redraw()

func paint() -> void:
	if layout.is_empty(): return
	for mote in lanterns:
		var p := Vector2(mote.x+sin(mote.z+elapsed*0.4)*16,fposmod(mote.y-elapsed*11,720))
		world.draw_circle(p,1.9,Color(COLOR,0.44+0.35*sin(mote.z+elapsed*1.6)))
	var route := [data.state.depths.run.get("at",-1)]+track
	for cell in range(layout.size()):
		if layout[cell]=="": continue
		for other in [cell+4,cell+1]:
			if other>=layout.size() or layout[other]=="" or (other==cell+1 and cell%4==3): continue
			var lit: bool = (cell in known and other in known)
			var aa := point(cell)
			var bb := point(other)
			var tint := Color("#3d5964") if lit else Color("#192736")
			world.draw_line(aa+Vector2(0,5),bb+Vector2(0,5),Color("#000515"),25)
			world.draw_line(aa,bb,tint,22)
			for k in range(6,15):
				var plank := aa.lerp(bb,k/20.)
				var normal := (bb-aa).normalized().orthogonal()
				world.draw_line(plank-normal*10,plank+normal*10,tint.lightened(0.19 if lit else 0.02),4,true)
			if cell in route and other in route and absi(route.find(cell)-route.find(other))==1:
				world.draw_line(aa,bb,Astral.GOLD,3,true)
				world.draw_circle(aa.lerp(bb,0.5),4,Astral.GOLD)
	for diagonal in range(7):
		for cell in layout.size():
			if cell%4+cell/4==diagonal and layout[cell]!="": draw_room(cell)

func draw_room(cell: int) -> void:
	var pos := point(cell)
	var lit := cell in known
	var kind: String = layout[cell]
	var cleared: bool = cell in data.state.depths.run.get("cleared",[])
	var chosen := mode=="map" and cell==selected
	var tile := 0
	if not cleared and lit:
		if kind in Depths.BATTLES: tile=1
		elif kind in ["gate","shrine","bell"]: tile=3
		elif kind in ["cache","well","fire"]: tile=2
	if chosen:
		var alpha := 0.42+sin(elapsed*3)*0.12
		world.draw_circle(pos,59,Color(Astral.GOLD,alpha*0.43))
		var points := PackedVector2Array()
		for p in [Vector2(0,-46),Vector2(89,0),Vector2(0,47),Vector2(-89,0),Vector2(0,-46)]: points.append(pos+p)
		world.draw_polyline(points,Astral.GOLD,3.0,true)
	var color := Color.WHITE if lit else Color("#344557b2")
	world.draw_texture_rect_region(TILES,Rect2(pos-Vector2(80,44),Vector2(160,107)),Rect2(768*(tile%2),512*(tile/2),768,512),color)
	if not lit:
		write("?",pos+Vector2(0,5),Color("#8d9bad"))
		return
	if cleared or kind=="entry":
		if cell!=data.state.depths.run.get("at",15): write("•",pos+Vector2(0,6),COLOR)
		return
	var sprite := {"cache":0,"well":1,"gate":2,"fire":3,"shrine":4,"bell":5}
	if sprite.has(kind):
		var idx: int = sprite[kind]
		var edge := 66 if kind in ["bell","gate"] else 55
		world.draw_texture_rect_region(PROPS,Rect2(pos-Vector2(edge/2.0,edge-8),Vector2.ONE*edge),Rect2(idx%3*512,idx/3*512,512,512))
	else:
		var hound := kind in ["pack","watch"]
		var source := Rect2(6,387,526,432) if hound else Rect2(558,129,412,715)
		var extent := Vector2(72,59) if hound else Vector2(41,69)
		world.draw_texture_rect_region(Atlas.CHOIR,Rect2(pos-Vector2(extent.x*0.5,extent.y-9),extent),source)
	var label_ := str(Depths.KINDS[kind][0])
	if cell==0 and mode=="map" and not Depths.unlocked(layout,data.state.depths.run): label_ = "Sealed"
	write(label_,pos+Vector2(0,29),Astral.GOLD if chosen else CREAM)

func write(value: String, at: Vector2, tint: Color) -> void:
	var length := Astral.BODY.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	var origin := at-Vector2(length*0.5,0)
	world.draw_rect(Rect2(origin-Vector2(5,15),Vector2(length+10,20)),Color("#06101bdc"))
	world.draw_string(Astral.BODY,origin,value,HORIZONTAL_ALIGNMENT_LEFT,-1,16,tint)
