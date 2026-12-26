extends Control
## Full-height portrait with the feet fixed at the bottom of the stage. The
## original Nysera illustration is sampled intact, at its native aspect ratio.
const Astral = preload("res://scripts/astral_ui.gd")
const Stance = preload("res://scripts/stance.gd")
const Company = preload("res://scripts/company.gd")
const Relic = preload("res://scripts/relic_art.gd")
var right := Sprite2D.new()
var left := Sprite2D.new()
var look := -1
var gear := {}
const ART := {
	"nysera":preload("res://art/nysera/0_neutral_full.png"),
	"traveler":preload("res://art/company/traveler.png"),
	"kaia":preload("res://art/company/kaia.png"),
	"liora":preload("res://art/company/liora.png"),
	"selene":preload("res://art/company/selene.png")
}
const FACES := {
	"traveler":Rect2(375,6,293,293),"nysera":Rect2(345,16,315,315),
	"kaia":Rect2(360,0,300,300),"selene":Rect2(347,6,310,310),"liora":Rect2(356,4,306,306)
}
const CENTERS := {"kaia":Vector2(0.57,0.247),"nysera":Vector2(0.52,0.236),"liora":Vector2(0.51,0.243),"selene":Vector2(0.50,0.228)}
var id := ""
var figure := Sprite2D.new()
var shadow := Node2D.new()
var elapsed := 0.0
var motion := Vector3.ONE
var impulse := 0.0
var bounce := 0.0
var entry: Tween
var ground := Vector2.ZERO
var factor := 1.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shadow)
	shadow.draw.connect(func():
		shadow.draw_set_transform(Vector2.ZERO,0,Vector2(1.0,0.165))
		for i in range(6): shadow.draw_circle(Vector2.ZERO,125-i*11,Color("#04071326")))
	add_child(figure)
	figure.add_child(right)
	figure.add_child(left)
	figure.centered = false
	figure.material = ShaderMaterial.new()
	figure.material.shader = preload("res://art/company/breath.gdshader")
	var cfg := ConfigFile.new()
	if cfg.load("user://nysera_motion.cfg") == OK:
		motion = Vector3(Stance.intensity(cfg,"hair"),Stance.intensity(cfg,"torso"),Stance.intensity(cfg,"cloth"))
	resized.connect(place)

func show_hero(hero: String, worn := {}) -> void:
	id = hero
	gear = worn.duplicate()
	look = Relic.look(worn)
	figure.texture = ART[id] if look < 0 else Relic.LOOKS[id]
	figure.region_enabled = look >= 0
	var bounds := Vector4(0,0,1,1)
	var center: Vector2 = CENTERS.get(id,Vector2(0.52,0.27))
	if look >= 0:
		var cuts := [0,512,1024,1536]
		figure.region_rect = Rect2(cuts[look],0,cuts[look+1]-cuts[look],1024)
		bounds = Vector4(cuts[look]/1536.,0,cuts[look+1]/1536.,1)
		center = Vector2(0.534,0.264)
	figure.material.set_shader_parameter("bounds",bounds)
	figure.material.set_shader_parameter("center",center)
	Relic.surface(figure.material,worn,true)
	place()
	if entry: entry.kill()
	figure.modulate.a = 1.0
	if not Astral.reduced_motion:
		impulse = 0.16
		entry = create_tween()
		entry.tween_property(figure,"modulate:a",1.0,0.24).from(0.12)
		entry.parallel().tween_property(figure,"position:x",ground.x,0.31).from(ground.x-19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func place() -> void:
	if id == "": return
	var source := figure.region_rect.size if figure.region_enabled else figure.texture.get_size()
	factor = minf(size.x/source.x,(size.y-10)/source.y)
	ground = Vector2(size.x/2.0,size.y-4.0)
	shadow.position = ground-Vector2(0,9)
	shadow.scale = Vector2.ONE*(size.y/570.0)
	figure.position = ground
	figure.offset = -source*Vector2(0.5,1.0)
	figure.scale = Vector2.ONE*factor
	Relic.position_hand(right,gear.get("main_hand",""),id,source,look,true)
	Relic.position_hand(left,gear.get("off_hand",""),id,source,look,false)

func _process(delta: float) -> void:
	if id == "" or not is_visible_in_tree(): return
	if Astral.reduced_motion:
		elapsed = 0.0
		bounce = 0.0
		impulse = 0.0
	else:
		elapsed += delta*[1.08,1.0,1.18,0.84,1.04][Company.ORDER.find(id)]
		var remain := minf(delta,0.1)
		while remain > 0.000001:
			var dt := minf(remain,1./120.)
			impulse -= (320.0*bounce+9.0*impulse)*dt
			bounce = clampf(bounce+impulse*dt,-0.017,0.017)
			remain -= dt
	var mat := figure.material as ShaderMaterial
	mat.set_shader_parameter("lift",0.0038*sin(2.35*elapsed))
	mat.set_shader_parameter("bounce",0.0 if id=="traveler" else motion.y*(bounce+0.0018*sin(3.7*elapsed)))
	mat.set_shader_parameter("sway",0.0055*motion.x*sin(2.1*elapsed))
	mat.set_shader_parameter("drift",motion.z*(0.006*sin(1.55*elapsed)+0.003*sin(2.7*elapsed)))
