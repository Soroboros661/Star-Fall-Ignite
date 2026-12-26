extends RefCounted
## Runtime facial performance. One track for the current line, with timed
## vowels and rests. This deliberately uses the displayed text, not audio.
const Art = preload("res://scripts/illustration.gd")
const Astral = preload("res://scripts/astral_ui.gd")
var material: ShaderMaterial
var age := 0.0
var period := 0.0
var offset := 0.0
var voice := PackedFloat32Array()
var cursor := 0.0
var blink := 0.0
var talk := 0.0
var rate := 1.0

func rebind(points: Array) -> void:
	Art.bind_face(material,points)
	material.set_shader_parameter("blink",blink)
	material.set_shader_parameter("talk",talk)

func attach(mat: ShaderMaterial, id: String, points: Array, speed := 1.0) -> void:
	material = mat
	rebind(points)
	period = 3.27+float(id.hash()%181)*0.01
	offset = float(id.hash()%239)*0.01
	rate = speed
	stop()

func stop() -> void:
	voice.clear()
	cursor = 0.0
	talk = 0.0
	if material: material.set_shader_parameter("talk",0.0)

func speak(text: String) -> void:
	stop()
	if Astral.reduced_motion: return
	voice.append(0.0)
	for symbol in text.to_lower():
		if symbol in "aeiouy":
			voice.append(0.93 if symbol in "ao" else 0.68)
		elif symbol in " .,!?;:—…\n":
			voice.append(0.0)
			if symbol!=" ": voice.append(0.0)
		elif symbol in "mbp":
			voice.append(0.02)
		else:
			voice.append(0.31)
	voice.append(0.0)

func advance(delta: float) -> void:
	if not material: return
	if Astral.reduced_motion:
		if blink>0.0:
			blink = 0.0
			material.set_shader_parameter("blink",blink)
		if not voice.is_empty(): stop()
		return
	age += delta*rate
	var t := fposmod(age+offset,period)
	var lid := smoothstep(0.,0.071,t)*(1.0-smoothstep(0.105,0.207,t))
	if lid!=blink:
		blink = lid
		material.set_shader_parameter("blink",blink)
	if voice.is_empty(): return
	cursor += delta*rate*19.5
	var i := int(cursor)
	if i>=voice.size()-1:
		stop()
		return
	talk = lerpf(voice[i],voice[i+1],smoothstep(0.,1.,cursor-i))
	material.set_shader_parameter("talk",talk)
