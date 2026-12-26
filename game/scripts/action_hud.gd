extends Control
const Astral = preload("res://scripts/astral_ui.gd")
const Sim = preload("res://scripts/skirmish.gd")
const SKILLS = preload("res://art/skills.png")
const STICK := Vector2(128,580)
const CONTROLS := {
	"strike":[Vector2(1155,581),72.0,"Strike","J"],
	"nova":[Vector2(1008,502),52.0,"Nova","K"],
	"dash":[Vector2(994,638),52.0,"Dodge","Space"],
	"flask":[Vector2(1197,416),46.0,"Flask","F"]
}
const COLORS := [Color("#a4ebef"),Color("#dbadff"),Color("#ffdd8d"),Color("#ffa297")]
var sim: Sim
var stick := Vector2.ZERO
var stick_id := -1
var attack_id := -1
var keyboard := false
var hover := ""
var selected := ""
var message := ""
var message_until := 0.0
var move_keys := Vector2.ZERO

func _ready() -> void:
	size = Vector2(1280,720)
	mouse_filter = MOUSE_FILTER_STOP
	focus_mode = FOCUS_NONE

func reset() -> void:
	stick_id = -1
	attack_id = -1
	stick = Vector2.ZERO
	move_keys = Vector2.ZERO

func input_dir() -> Vector2:
	var dir := stick+move_keys
	if dir.length() < 0.16: return Vector2.ZERO
	dir.y /= Sim.DEPTH
	return dir.limit_length()

func button_at(pos: Vector2) -> String:
	for key in CONTROLS:
		var info: Array = CONTROLS[key]
		if pos.distance_to(info[0])<info[1]+12: return key
	return ""

func trigger(button: String) -> void:
	if sim.command(button,input_dir()): return
	if button == "flask" and sim.cooldown.flask <= 0:
		announce("Health is full" if sim.hp == sim.max_hp else "No flasks left")

func announce(text: String) -> void:
	message = text
	message_until = sim.age+1.45

func _gui_input(event: InputEvent) -> void:
	if sim == null or sim.over or event.device == InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT: return
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		keyboard = event is InputEventMouseButton
		var id: int = event.index if event is InputEventScreenTouch else 900
		if event.pressed:
			if event.position.distance_to(STICK) < 119:
				stick_id = id
				stick = ((event.position-STICK)/76.0).limit_length()
			else:
				var action := button_at(event.position)
				if action == "strike": attack_id = id
				if action != "": trigger(action)
				else: aim(event.position)
		else:
			if id == stick_id:
				stick_id = -1
				stick = Vector2.ZERO
			if id == attack_id: attack_id = -1
		accept_event()
	elif event is InputEventMouseMotion or event is InputEventScreenDrag:
		var id: int = event.index if event is InputEventScreenDrag else 900
		if id == stick_id:
			stick = ((event.position-STICK)/76.0).limit_length()
			accept_event()

func aim(point: Vector2) -> void:
	for i in sim.foes.size():
		if not sim.alive(i): continue
		var feet := Sim.project(sim.foes[i].pos)
		var top := feet-Vector2(0,144 if sim.boss else 102)
		if point.distance_to(Geometry2D.get_closest_point_to_segment(point,top,feet)) < 55:
			sim.focus(i)
			return
	sim.move_to(Sim.ground(point))

func label(at: Vector2, text: String, color: Color, font_size := 19, center := true) -> void:
	var w := Astral.BODY.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	if center: at.x -= w*0.5
	at = at.round()
	draw_string_outline(Astral.BODY,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,5,Color("#061324ed"))
	draw_string(Astral.BODY,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func bar(at: Vector2, width: float, fraction: float, color: Color, height := 9.0) -> void:
	draw_rect(Rect2(at-Vector2(2,2),Vector2(width+4,height+4)),Color("#090e1e"))
	draw_rect(Rect2(at,Vector2(width,height)),Color("#371f31"))
	draw_rect(Rect2(at,Vector2(width*clampf(fraction,0,1),height)),color)
	draw_rect(Rect2(at,Vector2(width,height)),Color("#ffdfadbd"),false,1.0)

func _draw() -> void:
	if not sim: return
	var health := Color("#76e0be")
	var hero := Sim.project(sim.hero)
	var ally := Sim.project(sim.friend)
	draw_rect(Rect2(24,17,327,86),Color("#09172ae3"))
	draw_rect(Rect2(24,17,327,86),Astral.LINE,false,1.0)
	label(Vector2(41,42),"TRAVELER   ·   %d / %d" % [sim.hp,sim.max_hp],Color.WHITE,20,false)
	bar(Vector2(43,53),287,float(sim.hp)/sim.max_hp,health,12)
	label(Vector2(43,91),"Nysera",Astral.MINT,18,false)
	bar(Vector2(121,80),145,sim.hp_friend/45.0,Color("#c395f1"),8)
	label(Vector2(306,91),str(sim.hp_friend),Color.WHITE,18)
	bar(hero+Vector2(-31,10),62,float(sim.hp)/sim.max_hp,health,6)
	if sim.hp_friend>0:
		bar(ally+Vector2(-27,9),54,sim.hp_friend/45.0,Color("#ba9bd7"),5)
	for i in sim.foes.size():
		var foe: Dictionary = sim.foes[i]
		if foe.hp<=0: continue
		var pos := Sim.project(foe.pos)-Vector2(0,174 if sim.boss else 133)
		pos.y = maxf(pos.y,112 if pos.x<386 else 85)
		var w := 149.0 if sim.boss else 94.0
		label(pos,foe.id+"  "+str(foe.hp),Astral.GOLD if sim.target==i else Color.WHITE,18)
		bar(pos+Vector2(-w*0.5,7),w,float(foe.hp)/foe.max_hp,Color("#f4655a"),7)
	if not sim.playing:
		label(Vector2(640,581),"Tap an enemy to pursue it, or move and hold Strike.",Astral.GOLD,22)
		label(Vector2(640,611),"Dodge out of the red zones.",Color.WHITE,20)
	elif sim.age < message_until:
		label(Vector2(640,620),message,Astral.GOLD,22)
	elif sim.chain>0 and sim.age-sim.last_swing<1:
		for i in range(3):
			var diamond := Vector2(608+i*32,598)
			draw_circle(diamond,9,Color("#0a1127"))
			draw_circle(diamond,6,Astral.GOLD if i<sim.chain else Color("#46485c"))
		label(Vector2(640,636),"Finisher" if sim.chain == 3 else "Blade chain",Astral.GOLD)
	draw_stick()
	var index := 0
	for key in CONTROLS:
		draw_ability(key,index)
		index += 1

func draw_stick() -> void:
	draw_circle(STICK,92,Color("#091224aa"))
	draw_arc(STICK,91,0,TAU,64,Astral.LINE,2,true)
	draw_arc(STICK,72,0,TAU,64,Color("#9dcbd490"),1.5,true)
	for i in 4:
		var dir := Vector2.from_angle(i*TAU/4)
		var tip := STICK+dir*86
		draw_polyline(PackedVector2Array([tip-dir*8+dir.orthogonal()*8,tip,tip-dir*8-dir.orthogonal()*8]),Astral.GOLD,2.0,true)
	var center := STICK+(stick+move_keys).limit_length()*63
	draw_circle(center,38,Color("#263c54ef"))
	draw_arc(center,36,0,TAU,48,Astral.GOLD,2.0,true)
	draw_circle(center,7,Astral.MINT)
	if keyboard: label(STICK+Vector2(0,7),"WASD",Color.WHITE,18)

func draw_ability(key: String, index: int) -> void:
	var data: Array = CONTROLS[key]
	var center: Vector2 = data[0]
	var radius: float = data[1]
	var tint: Color = COLORS[index]
	var remaining: float = sim.cooldown[key]
	var empty: bool = key=="flask" and sim.supplies.state.inventory.get("flask",0)==0
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	draw_circle(center,radius+6,Color("#061225e9"))
	var uv_center := Vector2(index%2,index/2)*0.5+Vector2.ONE*0.25
	for j in 48:
		var dir := Vector2.from_angle(TAU*j/48.0)
		points.append(center+dir*radius)
		uvs.append(uv_center+dir*0.246)
	draw_polygon(points,PackedColorArray([Color.WHITE]),uvs,SKILLS)
	if remaining > 0 or empty:
		draw_circle(center,radius,Color("#101530b2"))
		if key != "strike" and not empty: label(center+Vector2(0,8),"%.1f"%remaining,Color.WHITE,26)
	var fill: float = remaining/Sim.COOLDOWNS[key]
	draw_arc(center,radius+2,-PI*0.5,TAU*(1.0-fill)-PI*0.5,60,tint,3.0,true)
	draw_arc(center,radius+5,0,TAU,60,Astral.LINE,1.5,true)
	var title: String = data[2]
	if keyboard: title += "  "+str(data[3])
	if key == "flask": title += " ×%d" % sim.supplies.state.inventory.get("flask",0)
	label(center+Vector2(0,radius-2),title,Color.WHITE,20)
