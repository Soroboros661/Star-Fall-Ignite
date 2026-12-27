extends Node2D
## Short-lived drawn effects. Local (0,0) is the point of contact.
enum Kind { CUT, UPPERCUT, JAB, BARRIER, HEAL, PULSE, BOLT, SEAL, THRUST }
var variation := ""
var kind := Kind.CUT
var hue := Color.WHITE
var time := 0.0
var endpoint := Vector2.ZERO
var duration := 0.36
var strong := false
var playback := 1.0

func start(style: Kind, at: Vector2, color: Color, power := false) -> void:
	position = at
	kind = style
	hue = color
	strong = power
	z_index = 2
	duration = 0.52 if kind == Kind.HEAL else (0.27 if kind == Kind.JAB else 0.38)

func _process(delta: float) -> void:
	time += delta*playback/duration
	if time >= 1.0:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var ease := 1.0-pow(1.0-time,3)
	var alpha := 1.0-smoothstep(0.12,1.0,time)
	var accent := Color(hue,alpha)
	var hot := Color(hue.lerp(Color.WHITE,0.74),alpha)
	if kind == Kind.SEAL:
		draw_set_transform(Vector2.ZERO,0,Vector2(1.0,0.20))
		var radius := 58.0+ease*49.0
		var points := 4 if variation in ["aegis","fortify","bluff","dome","intercept","howl"] else (5 if variation in ["mend","spring","leaves"] else 7)
		draw_circle(Vector2.ZERO,radius,Color(hue,alpha*0.19))
		draw_arc(Vector2.ZERO,radius,0,TAU,64,hot,4,true)
		draw_arc(Vector2.ZERO,radius-14,0,TAU,64,accent,7,true)
		for i in points:
			var dir := Vector2.from_angle(time*2.46+TAU*i/points)
			draw_line(dir*radius,dir.rotated(TAU*2/points)*radius,accent,3,true)
			draw_circle(dir*radius,8.0,hot)
		draw_set_transform(Vector2.ZERO)
		for i in points*2:
			var base := Vector2.from_angle(i*PI/points)*Vector2(radius,0.22*radius)
			var tip := base-Vector2(0,(0.41+0.2*cos(6.9*i))*ease*289.0)
			draw_line(base,tip,Color(hue,0.38*alpha),2.5,true)
			draw_circle(tip,2,hot)
		return
	if kind == Kind.THRUST:
		var point := Vector2(89*ease,-18*ease)
		draw_line(point-Vector2(244,0),point,Color(hue,0.17*alpha),21,true)
		draw_line(point-Vector2(211,0),point,accent,7,true)
		draw_line(point-Vector2(180,0),point,hot,3,true)
		for s in [-1,1]: draw_line(point-Vector2(56,19*s),point,hot,3,true)
	if kind == Kind.BOLT:
		var end := endpoint*minf(1,time*3.2)
		var tail := endpoint*maxf(0,time*3.2-0.57)
		if time > 0.49: return
		if variation in ["ping","band","broadcast"]:
			# A packet of light follows the staff. Two halves beat around the core.
			var k := 1.6 if variation=="broadcast" else 1.
			var width := (18.+13.*cos(time*41.))*k
			var up := Vector2.UP.rotated(endpoint.angle())
			draw_line(tail,end,Color(hue,0.35*alpha),9,true)
			for d in [-1,1]:
				var wing: Vector2 = up*d*width
				var spine := endpoint.normalized()*k
				var coral := Color("#ffc091",alpha)
				var tip := end+wing+spine*9
				var body := PackedVector2Array([end+spine*9,tip,end+wing*0.67-spine*16,end-spine*12])
				draw_colored_polygon(body,Color(hue,alpha*0.82))
				draw_polyline(body,hot,2.2,true)
				draw_circle(end+wing*0.61,4*k,coral)
			for j in 3:
				var phase := fposmod(time*5.+j/3.,1.)
				draw_arc(end,(10.+42.*phase)*k,0,TAU,44,Color(hue,(1.-phase)*alpha),3,true)
		elif variation=="gale":
			for j in 5:
				var p := clampf(time*3.2-0.067*j,0.,1.)
				var angle := 47.*time+1.3*j
				var center := endpoint*p+Vector2(0,-22.+11.*j)
				draw_set_transform(center,0.20,Vector2(1.,0.4))
				draw_arc(Vector2.ZERO,50.-j*7.,angle,angle+PI*1.6,32,accent,5,true)
				draw_circle(Vector2.from_angle(angle)*(50.-j*7.),5,hot)
			draw_set_transform(Vector2.ZERO)
		elif variation in ["feedback","encore"]:
			# Compress the ripples along the path so they read as sound waves.
			for j in 4:
				var wave := clampf(time*3.2-j*0.09,0.,1.)
				var origin := endpoint*wave
				draw_set_transform(origin,endpoint.angle(),Vector2(0.38,1.0))
				draw_arc(Vector2.ZERO,22.0+wave*51.0,-2.,2.,30,accent,4.0,true)
				draw_arc(Vector2.ZERO,27.0+wave*51.0,-1.7,1.7,30,hot,1.8,true)
			draw_set_transform(Vector2.ZERO)
			if variation=="encore":
				for j in 7:
					var u := minf(1.,time*3.2)
					var pos := endpoint*u+Vector2(-4*j,sin(PI*u)*(j-3)*36.0)
					draw_circle(pos,5,hot)
					for sign_ in [-1,1]:
						var wing := Vector2(21*sign_,sin(time*46.+j)*18.)
						draw_colored_polygon(PackedVector2Array([pos, pos+wing, pos+wing*0.55+Vector2(0,8)]),accent)
		elif variation in ["rivet","jam","scrap"]:
			var r := 26.0 if variation=="scrap" else 16.0
			var angle := time*23.
			draw_line(tail,end,Color(hue,0.3),10,true)
			draw_set_transform(end,angle)
			draw_circle(Vector2.ZERO,r,Color("#994d21"))
			draw_arc(Vector2.ZERO,r*0.87,0,TAU,32,accent,4,true)
			draw_arc(Vector2.ZERO,r*0.4,0,TAU,20,hot,3,true)
			for i in 8:
				var dir := Vector2.from_angle(i*PI/4)
				draw_line(dir*r*0.97,dir*r*1.38,accent,r*0.38,true)
				if time>0.31: draw_line(dir*r*1.48,dir*(r*1.48+(time-0.31)*410),hot,3,true)
			draw_set_transform(Vector2.ZERO)
		elif variation=="kiln":
			var progress := minf(1.,time*3.2)
			for j in 6:
				var s := endpoint*progress+Vector2(0,sin(progress*PI)*45.0*(j-2.5))
				var heat := Color("#ff6124").lerp(hot,0.15*j)
				draw_circle(s,17,Color(heat,alpha*0.6))
				draw_line(s-Vector2(39,0),s,heat,5,true)
			if time>0.31:
				for i in 11:
					var rise := Vector2((i-5)*13,115)
					draw_line(end+rise,end+rise-Vector2(0,(time-0.31)*1070*(0.6+0.4*cos(i*4.5))),accent,7,true)
		elif variation in ["coins","foxfire","nova","orbit","orbit_return"]:
			# The paired comets follow opposing arcs and meet their target on the damage frame.
			var progress := minf(1.,time*3.2)
			var span := 5 if variation=="coins" else (7 if variation=="foxfire" else 1)
			for j in span:
				var arc := 70.0 if variation=="orbit_return" else -70.0
				if span>1: arc = (j-float(span-1)*0.5)*32.0
				var color := Color("#ffd365") if variation=="coins" else hue
				var previous := Vector2.ZERO
				for i in 10:
					var u := clampf(progress-(9-i)*0.036,0.,1.)
					var pt := endpoint*u+Vector2(0,sin(PI*u)*arc)
					if i>0: draw_line(previous,pt,Color(color,0.067*i),i*1.33,true)
					previous = pt
				var radius := 29.0 if variation=="nova" else (8.0 if variation=="coins" else 14.)
				draw_circle(previous,radius,Color(color,alpha))
				draw_circle(previous,radius*0.61,hot)
				draw_arc(previous,radius*1.38,0,TAU,30,Color(color,alpha),2.3,true)
				if variation=="nova":
					for i in 8:
						var v := Vector2.from_angle(TAU*i/8+time*4.)
						draw_line(previous+v*10,previous+v*(106 if i%2==0 else 64),hot,3.,true)
		elif variation in ["chain","void"]:
			for j in range(2):
				var last := tail
				for i in range(1,11):
					var next := tail.lerp(end,i*0.1)+Vector2(0,sin(i*3.7+time*7+j*2)*14)
					draw_line(last,next,accent,3,true)
					last = next
		else:
			draw_line(tail,end,Color(hue,0.4),16.0,true)
			draw_line(tail,end,hot,3.0,true)
			if variation in ["Liora","venom","leaves"]:
				var normal := endpoint.normalized()
				for side in [-1,1]: draw_line(end,end-normal*27+normal.orthogonal()*side*8,hot,4,true)
			else:
				draw_circle(end,18,accent)
				draw_circle(end,11,hot)
				draw_arc(end,28,0,TAU,32,hue,2,true)
		return
	if kind == Kind.PULSE:
		var finish := endpoint*minf(1.0,time*4)
		var brightness := sin(time*PI)
		draw_line(Vector2.ZERO,finish,Color(hue,0.24*alpha),24*brightness,true)
		draw_line(Vector2.ZERO,finish,accent,11*brightness,true)
		draw_line(Vector2.ZERO,finish,hot,4*brightness,true)
		draw_circle(finish,23*brightness,Color(hot,alpha*0.42))
		return
	if kind == Kind.BARRIER or kind == Kind.HEAL:
		for i in range(2):
			var radius := 36+ease*63-i*10
			draw_arc(Vector2.ZERO,radius,time,TAU+time,64,accent,4.0-i*2.0,true)
		for i in range(6):
			var pt := Vector2.from_angle(time+TAU*i/6.0)*(36+ease*63)
			draw_circle(pt,6,hot)
		if kind == Kind.HEAL:
			draw_line(Vector2(-29,0),Vector2(29,0),hot,12,true)
			draw_line(Vector2(0,-29),Vector2(0,29),hot,12,true)
		return
	if variation in ["rake","pounce"]:
		# Three staggered claw marks follow the direction of the swipe.
		for i in 3:
			var u := clampf((ease-0.12*i)*1.4,0.,1.)
			var start := Vector2(-79+17*i,74+9*i)
			var finish := start+Vector2(118,-145 if variation=="rake" else -112)*u
			draw_line(start,finish,Color("#ff4c29",alpha),8,true)
			draw_line(start,finish,hot,2,true)
	elif kind == Kind.CUT or kind == Kind.UPPERCUT:
		var points := PackedVector2Array()
		var radius := 205.0 if strong else 152.0
		for i in range(40):
			var angle := lerpf(-1.15+0.57*ease,0.52+0.67*ease,i/39.0)
			if kind == Kind.UPPERCUT: angle = -angle
			var point := Vector2(-radius,0)+Vector2.from_angle(angle)*radius
			points.append(point.rotated(-0.65 if kind == Kind.CUT else 0.53))
		draw_polyline(points,Color(hue,alpha*0.22),20 if strong else 13,true)
		draw_polyline(points,accent,9 if strong else 5,true)
		draw_polyline(points,hot,2.2,true)
	draw_circle(Vector2.ZERO,33*(1-time),Color(hot,alpha*0.45))
	for i in range(16 if strong else 10):
		var direction := Vector2.from_angle(i*2.399)
		var distance := 24.0+ease*(93.0 if strong else 66.0)*(1.0+0.32*cos(6.4*i))
		var tip := direction*distance+Vector2(0,time*time*36)
		var tail := tip-direction*(1.0-time)*(57 if i%2 else 34)
		draw_line(tail,tip,accent if i%2 else hot,3.0 if strong else 2.0,true)
