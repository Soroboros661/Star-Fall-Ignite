extends Control
## UI and markers share the field's projection, even when the camera hits an edge.
const Astral = preload("res://scripts/astral_ui.gd")
const Map = preload("res://scripts/field_map.gd")
const CENTER := Vector2(124,588)
const RADIUS := 78.0
const TAGS := {
	"engine":"Wreck", "beacon":"Beacon", "stranger":"Survivor", "courier":"Courier",
	"gate":"Relay", "market":"Mira", "cottage":"Home", "companion":"Nysera",
	"garden":"Garden", "bed":"Rest", "hearth":"Cook", "door":"Exit"
}
const HEIGHTS := {
	"stranger":135, "courier":135, "market":135, "gate":192, "companion":135,
	"beacon":103, "cottage":78, "bed":24, "hearth":48, "garden":56
}
signal tapped(where: Vector2)
signal requested
signal guide
signal descent
var dungeon: Button
signal bag
signal camp
signal dress
signal options
var beacon := Astral.supply("beacon")
var field: Map
var status := Label.new()
var area := Astral.heading("")
var objective := Label.new()
var use := Button.new()
var compass := Button.new()
var stick := Vector2.ZERO
var pointer := -1
var travel_to := Vector2.ZERO
var player := Vector2.ZERO
var active_points: Array[String] = []
var goal := ""
var elapsed := 0.0
var day := 1
var motes: Array[Vector3] = []

func _ready() -> void:
	size = Map.VIEW
	mouse_filter = MOUSE_FILTER_STOP
	var rng := RandomNumberGenerator.new()
	rng.seed = 9202
	for i in range(64):
		motes.append(Vector3(rng.randf_range(0,1600),rng.randf_range(80,965),rng.randf_range(0.0,TAU)))
	compass.focus_mode = FOCUS_NONE
	compass.position = Vector2(24,22)
	compass.size = Vector2(476,92)
	compass.add_theme_stylebox_override("normal",Astral.frame(Astral.INK,Astral.LINE))
	compass.pressed.connect(func(): guide.emit())
	compass.tooltip_text = "Follow the current objective"
	add_child(compass)
	area.position = Vector2(88,11)
	area.mouse_filter = MOUSE_FILTER_IGNORE
	area.add_theme_font_size_override("font_size",25)
	compass.add_child(area)
	objective.position = Vector2(88,50)
	objective.mouse_filter = MOUSE_FILTER_IGNORE
	objective.add_theme_font_size_override("font_size",20)
	compass.add_child(objective)
	var rose := Control.new()
	compass.add_child(rose)
	rose.mouse_filter = MOUSE_FILTER_IGNORE
	rose.draw.connect(func(): draw_rose(rose))
	var menu := HBoxContainer.new()
	menu.position = Vector2(702,24)
	menu.size = Vector2(554,64)
	menu.alignment = BoxContainer.ALIGNMENT_END
	add_child(menu)
	for pair in [["Camp",camp],["Pack",bag],["Wardrobe",dress],["Journal",options]]:
		var b := Button.new()
		b.text = pair[0]
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size = Vector2(118,64)
		b.add_theme_stylebox_override("normal",Astral.frame(Astral.INK,Astral.LINE))
		b.pressed.connect(pair[1].emit)
		menu.add_child(b)
		Astral.wire_button(b)
	Astral.stagger(menu)
	dungeon = Astral.action(self,"Hollow Choir",descent.emit,234,57)
	dungeon.position = Vector2(1024,98)
	dungeon.focus_mode = FOCUS_NONE
	Astral.accent(dungeon,Astral.GOLD)
	dungeon.hide()
	use.focus_mode = FOCUS_NONE
	use.position = Vector2(1008,593)
	use.size = Vector2(242,90)
	use.add_theme_font_size_override("font_size",24)
	Astral.accent(use,Astral.GOLD)
	use.pressed.connect(func(): requested.emit())
	Astral.wire_button(use)
	add_child(use)
	var text_box := PanelContainer.new()
	text_box.position = Vector2(254,572)
	text_box.size = Vector2(722,112)
	text_box.mouse_filter = MOUSE_FILTER_IGNORE
	text_box.add_theme_stylebox_override("panel",Astral.frame(Color("#091326e8"),Color("#9e845e")))
	add_child(text_box)
	status.mouse_filter = MOUSE_FILTER_IGNORE
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size",22)
	status.add_theme_constant_override("line_spacing",3)
	text_box.add_child(status)
	visibility_changed.connect(release_stick)

func draw_rose(node: Control) -> void:
	var center := Vector2(46,46)
	node.draw_arc(center,29,0,TAU,64,Astral.LINE,1.5,true)
	node.draw_arc(center,24,0,TAU,64,Color("#769293"),1.0,true)
	var shape := PackedVector2Array()
	for i in range(16):
		var radius := 34 if i%4 == 0 else (17 if i%2 == 0 else 7)
		shape.append(center+Vector2.from_angle(PI*i/8.0)*radius)
	node.draw_colored_polygon(shape,Astral.GOLD)
	node.draw_circle(center,6,Astral.INK)
	node.draw_circle(center,3,Astral.MINT)

func release_stick() -> void:
	pointer = -1
	stick = Vector2.ZERO

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: release_stick()

func _gui_input(event: InputEvent) -> void:
	# Prefer native touches; accept the mouse independently on desktop.
	if event.device == InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT: return
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		var finger: int = event.index if event is InputEventScreenTouch else 100
		if event.pressed:
			if event.position.distance_to(CENTER) <= RADIUS+38.0:
				pointer = finger
				stick = ((event.position-CENTER)/RADIUS).limit_length()
			elif pointer < 0:
				tapped.emit(event.position)
		elif pointer == finger: release_stick()
		accept_event()
	elif event is InputEventScreenDrag or event is InputEventMouseMotion:
		var finger: int = event.index if event is InputEventScreenDrag else 100
		if pointer == finger:
			stick = ((event.position-CENTER)/RADIUS).limit_length()
			accept_event()

func pin_at(id: String) -> Vector2:
	var feet := field.screen(Map.POINTS[id])
	var at := feet-Vector2(0,HEIGHTS.get(id,47)*field.ratio)
	if id == goal:
		if not Rect2(40,170,1200,390).has_point(at):
			at = at.clamp(Vector2(64,174),Vector2(1216,532))
		at.y += 4*sin(elapsed*3)
	return at

func target_at(pos: Vector2) -> String:
	var best := ""
	var score := INF
	for id in active_points:
		var feet := field.screen(Map.POINTS[id])
		var top := feet-Vector2(0,HEIGHTS.get(id,47)*field.ratio)
		var nearest := Geometry2D.get_closest_point_to_segment(pos,feet,top)
		var distance := pos.distance_to(nearest)
		# A clamped objective sits at the screen edge, away from its world point.
		if id == goal or Rect2(40,170,1200,390).has_point(top):
			var pin := pin_at(id)
			distance = minf(distance,pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,pin,pin-Vector2(0,35))))
		if distance < 55 and distance < score:
			best = id
			score = distance
	return best

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	elapsed = 0.0 if Astral.reduced_motion else elapsed + delta
	queue_redraw()

func _draw() -> void:
	if not field: return
	for pt in motes:
		var wave := sin(elapsed*1.4+pt.z)
		var pos := field.screen(Vector2(pt.x+wave*14,pt.y+cos(elapsed*0.7+pt.z)*22))
		if Rect2(Vector2.ZERO,size).has_point(pos):
			var color := Color(1,0.84,0.43,0.48+0.4*wave)
			draw_circle(pos,4,Color(color,0.15*color.a))
			draw_circle(pos,1.45,color)
	if travel_to != Vector2.ZERO:
		var dot := field.screen(travel_to)
		draw_dashed_line(field.screen(player),dot,Color("#b4f4e198"),2,9)
		draw_arc(dot,13+sin(elapsed*6)*3,0,TAU,36,Astral.MINT,2,true)
		draw_circle(dot,4,Astral.MINT)
	for id in active_points:
		draw_pin(id)
	draw_circle(CENTER,RADIUS+16,Color("#081424a8"))
	draw_arc(CENTER,RADIUS+14,0,TAU,72,Color("#cba765d8"),1.5,true)
	draw_arc(CENTER,RADIUS-7,0,TAU,72,Color("#87bcbea0"),1.0,true)
	for i in range(4):
		var axis := Vector2.from_angle(i*PI/2)
		var pt := CENTER+axis*RADIUS
		draw_polyline(PackedVector2Array([pt+axis.orthogonal()*9,pt+axis*9,pt-axis.orthogonal()*9]),Astral.GOLD,2.0,true)
	var thumb := CENTER+stick*RADIUS*0.83
	draw_circle(thumb,34,Color("#1a3447f0"))
	draw_arc(thumb,34,0,TAU,50,Astral.GOLD,2.0,true)
	draw_arc(thumb,28,0,TAU,50,Astral.LINE,1.0,true)
	draw_circle(thumb,7,Astral.MINT)

func draw_pin(id: String) -> void:
	var feet := field.screen(Map.POINTS[id])
	var raw := feet-Vector2(0,HEIGHTS.get(id,47)*field.ratio)
	var main := id == goal
	var at := pin_at(id)
	if not Rect2(40,170,1200,390).has_point(raw):
		if not main: return
		var dir := (raw-Map.VIEW*0.5).normalized()
		var tip := at+dir*24
		draw_colored_polygon(PackedVector2Array([tip+dir*10,tip+dir.orthogonal()*8,tip-dir.orthogonal()*8]),Astral.GOLD)
	if id == "beacon":
		draw_circle(feet,32,Color("#5acdee46"))
		draw_line(feet,at,Color("#80e9ff80"),9)
		draw_line(feet,at,Color("#d3fbff"),2)
		draw_texture_rect(beacon,Rect2(feet+Vector2(-51,-98),Vector2(102,102)),false)
	var color := Astral.GOLD if main else Astral.MINT
	var text: String = TAGS[id]
	var length := Astral.BODY.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	var rect := Rect2(at-Vector2(length*0.5+13,48),Vector2(length+26,30))
	draw_rect(rect,Color("#081421e7"))
	draw_line(rect.end-Vector2(rect.size.x,0),rect.end,color,1.5)
	draw_string(Astral.BODY,rect.position+Vector2(13,21),text,HORIZONTAL_ALIGNMENT_LEFT,-1,18,color)
	var diamond := PackedVector2Array([at+Vector2.UP*13,at+Vector2.RIGHT*9,at+Vector2.DOWN*13,at+Vector2.LEFT*9,at+Vector2.UP*13])
	draw_colored_polygon(diamond,Astral.INK)
	draw_polyline(diamond,color,2.0,true)
	if main: draw_circle(at,4,color)
