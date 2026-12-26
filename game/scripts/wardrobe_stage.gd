extends Control
## Animated brass dial behind the character preview. Artwork always sits on top.
const Astral = preload("res://scripts/astral_ui.gd")
var phase := 0.0
var jewels: Array[Vector3] = []

func _ready() -> void:
	custom_minimum_size = Vector2(436,510)
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 1886
	for i in range(67):
		jewels.append(Vector3(rng.randf_range(9,425),rng.randf_range(12,500),rng.randf_range(0.6,2.3)))

func _process(delta: float) -> void:
	if Astral.reduced_motion: return
	phase = fmod(phase+delta*0.04,TAU)
	queue_redraw()

func _draw() -> void:
	var center := size*Vector2(0.5,0.47)
	var ink := Color("#0d1c32")
	var edge := Color("#a48856")
	draw_rect(Rect2(Vector2.ZERO,size),ink)
	for i in range(36):
		draw_circle(center,310-i*7,ink.lerp(Color("#33616e"),float(i)/38))
	for star in jewels:
		var flicker := 0.55+0.35*cos(star.y+phase*60)
		draw_circle(Vector2(star.x,star.y),star.z,Color(Astral.GOLD,flicker))
	for radius in [159,177,182,211]:
		draw_arc(center,radius,0,TAU,150,Color(edge,0.68),1.3,true)
	for i in range(32):
		var v := Vector2.from_angle(TAU*i/32+phase)
		draw_line(center+v*163,center+v*174,Color(Astral.GOLD,0.55),1.2,true)
		if i%4 == 0:
			var tip := center+v*209
			draw_line(tip,center+v*181+v.orthogonal()*11,edge,1.5,true)
			draw_line(tip,center+v*181-v.orthogonal()*11,edge,1.5,true)
			draw_circle(tip,3,Astral.GOLD)
	var base := Vector2(center.x,size.y-43)
	draw_set_transform(base,0,Vector2(1,0.17))
	draw_circle(Vector2.ZERO,163,Color("#071529d9"))
	for radius in [120,145,160]:
		draw_arc(Vector2.ZERO,radius,0,TAU,128,edge,3.0,true)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ONE,size-Vector2.ONE*2),Color("#676852"),false,1.0)
	for x in [1.0,size.x-1.0]:
		for y in [1.0,size.y-1.0]:
			var p := Vector2(x,y)
			var corner := Vector2(signf(center.x-x),signf(center.y-y))
			draw_line(p+Vector2(0,32)*corner,p+Vector2(32,0)*corner,edge,1.5,true)
			draw_circle(p+corner*10,2.5,Astral.GOLD)
