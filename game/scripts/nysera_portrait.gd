extends Control
const Astral = preload("res://scripts/astral_ui.gd")
const LAYERS = [preload("res://art/nysera_back_hair.svg"),preload("res://art/nysera_body.svg"),preload("res://art/nysera_outfit.svg"),preload("res://art/nysera_front_hair.svg")]
var parts: Array[TextureRect] = []
var elapsed := 0.0
var swing := 0.0
var speed := 0.0
func _ready() -> void:
	custom_minimum_size = Vector2(300,360)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for texture in LAYERS:
		var layer := TextureRect.new()
		layer.texture = texture
		layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		layer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		parts.append(layer)
func set_outfit(index: int) -> void:
	if parts.size() < 4: return
	parts[2].self_modulate = Color("#c9a7ef") if index == 1 else Color.WHITE
func _process(delta: float) -> void:
	if parts.size() < 4: return
	if Astral.reduced_motion:
		for part in parts: part.rotation = 0.0; part.scale = Vector2.ONE
		return
	elapsed += delta
	var step := minf(delta,0.033)
	speed += (sin(elapsed*1.6)*0.025-swing)*65.0*step
	speed *= exp(-12.0*step)
	swing += speed*step
	for part in parts:
		part.pivot_offset = part.size*Vector2(0.5,0.25)
		part.scale = Vector2(1.0,1.0+sin(elapsed*1.8)*0.004)
	parts[0].rotation = swing
	parts[3].rotation = swing*0.4
