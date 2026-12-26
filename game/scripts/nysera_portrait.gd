extends Control
const Art = preload("res://scripts/illustration.gd")
var performance := preload("res://scripts/expression.gd").new()
const Combo = preload("res://scripts/nysera_combo.gd")
var combo_offset := Vector2.ZERO
var combo_acceleration := 0.0
const Astral = preload("res://scripts/astral_ui.gd")
const LAYERS = [preload("res://art/nysera_back_hair.svg"),preload("res://art/nysera_body.svg"),preload("res://art/nysera_outfit.svg"),preload("res://art/nysera_front_hair.svg")]
const SegmentRig = preload("res://scripts/nysera_segment_rig.gd")
var segment_rig: SegmentRig
var rig_outfit := -1
var parts: Array[TextureRect] = []
var elapsed := 0.0
var expression := "neutral"
var body_offset := 0.0
var body_velocity := 0.0
var movement_acceleration := 0.0
var locomotion_blend := 0.0
var walk_phase := 0.0
var attack_progress := 1.0
var attack_strength := 1.0
var reaction_progress := 1.0
var reaction_kind := ""
var reaction_queue: Array[String] = []

func clear_combat_motion() -> void:
	reaction_queue.clear()
	reaction_progress = 1.0
	attack_progress = 1.0
	reaction_kind = ""
	position -= combo_offset
	combo_offset = Vector2.ZERO
	combo_acceleration = 0.0
	rotation = 0.0
	modulate = Color.WHITE

func advance_reactions(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0: return
	var remaining := delta/0.35
	while remaining > 0.0:
		if reaction_progress >= 1.0:
			if reaction_queue.is_empty(): return
			reaction_kind = reaction_queue.pop_front()
			reaction_progress = 0.0
		var step := minf(remaining,1.0-reaction_progress)
		reaction_progress = minf(1.0,reaction_progress+step)
		remaining -= step

func play_reaction(kind: String) -> void:
	if kind not in ["guard","hit"]: return
	if reaction_progress < 1.0:
		if reaction_queue.size() < 8: reaction_queue.append(kind)
		return
	reaction_kind = kind
	reaction_progress = 0.0

func reaction_weight() -> float:
	return sin(clampf(reaction_progress,0.0,1.0)*PI)*motion_strength

func play_attack(strength: float = 1.0) -> void:
	attack_strength = clampf(strength,0.0,1.0)
	attack_progress = 0.0

func set_locomotion(value: float) -> void:
	locomotion_blend = clampf(value,0.0,1.0) if is_finite(value) else 0.0
@export_range(0.5,2.0) var anatomical_mass := 1.0

func set_movement_acceleration(value: float) -> void:
	movement_acceleration = clampf(value,-1.0,1.0) if is_finite(value) else 0.0

@export_range(0.0,1.0) var body_motion := 0.35
var face: TextureRect
var raster: TextureRect
var raster_motion: ShaderMaterial
var cloth_offset := 0.0
var cloth_velocity := 0.0
@export_range(0.0,1.0) var hair_motion := 1.0
@export_range(0.0,1.0) var clothing_motion := 1.0
var blink_active := false
const RASTER_PATH := "res://art/nysera_master.png"
var outfit_index := 0
@export var dialogue_crop := false
var crop_cache: Dictionary = {}
var production_variants: Dictionary = {}
const PRODUCTION_DIR := "res://art/nysera/"
const EXPRESSIONS = {"neutral":null,"smile":preload("res://art/nysera_smile.svg"),"blink":preload("res://art/nysera_blink.svg")}
var swing := 0.0
var speed := 0.0
@export_range(0.0,1.0) var motion_strength := 0.65
@export_range(20.0,150.0) var stiffness := 65.0
@export_range(4.0,30.0) var damping := 12.0
const TRAVEL = preload("res://art/nysera_travel_outfit.svg")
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
	face = TextureRect.new()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(face)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	move_child(face,2)
	if ResourceLoader.exists(RASTER_PATH) or ResourceLoader.exists(PRODUCTION_DIR + "0_neutral_full.png"):
		var texture := production_texture(0, "neutral")
		if texture != null:
			raster = TextureRect.new()
			raster.texture = texture
			raster_motion = ShaderMaterial.new()
			raster_motion.shader = preload("res://art/nysera_motion.gdshader")
			raster.material = raster_motion
			raster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			raster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			raster.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(raster)
			raster.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parts[2].texture = TRAVEL if outfit_index == 1 else LAYERS[2]
	refresh_mode()
func set_expression(value: String) -> void:
	if EXPRESSIONS.has(value):
		expression = value
		refresh_mode()

func set_outfit(index: int) -> void:
	if index < 0 or index > 1: return
	outfit_index = index
	if parts.size() < 4: return
	parts[2].texture = TRAVEL if index == 1 else LAYERS[2]
	refresh_mode()

func refresh_mode() -> void:
	if is_instance_valid(raster): refresh_segment_rig()
	var use_raster := is_instance_valid(raster)
	if use_raster:
		var requested: Texture2D = null
		if blink_active: requested = production_texture(outfit_index, "blink")
		if requested == null: requested = production_texture(outfit_index, expression)
		if requested == null: requested = production_texture(outfit_index, "neutral")
		if requested == null: requested = production_texture(0, expression)
		if requested == null: requested = production_texture(0, "neutral")
		var points := Art.landmarks("nysera")
		if outfit_index==1:
			if Art.cel:
				if not crop_cache.has("travel"): crop_cache.travel = Astral.region(requested,Rect2(0,0,1024,860))
				requested = crop_cache.travel
			else: points = Art.TRAVEL_FACE
		if raster.texture!=framed_texture(requested) or not performance.material:
			performance.attach(raster_motion,"nysera",points)
		raster.texture = framed_texture(requested)
		raster.visible = requested != null
		use_raster = raster.visible
	if is_instance_valid(segment_rig):
		var mood := "blink" if blink_active else expression
		var has_expression := segment_rig.set_head_expression(mood)
		if not has_expression: segment_rig.set_head_expression("neutral")
		segment_rig.visible = not dialogue_crop and (has_expression or mood == "neutral")
		if segment_rig.visible:
			raster.visible = false
			use_raster = true
	for part in parts: part.visible = not use_raster
	if is_instance_valid(face): face.visible = not use_raster
func refresh_segment_rig() -> void:
	if rig_outfit == outfit_index: return
	rig_outfit = outfit_index
	if is_instance_valid(segment_rig):
		segment_rig.hide()
		segment_rig.queue_free()
		segment_rig = null
	var folder := PRODUCTION_DIR + "rig_%d/" % outfit_index
	var config := ConfigFile.new()
	if config.load(folder + "layout.cfg") != OK: return
	var pivots := {}
	var textures := {}
	var offsets := {}
	var depths := {}
	for key in SegmentRig.HIERARCHY:
		var path: String = folder + str(key) + ".png"
		if not ResourceLoader.exists(path): return
		pivots[key] = config.get_value("pivots",key,null)
		offsets[key] = config.get_value("offsets",key,Vector2.ZERO)
		if not offsets[key] is Vector2: return
		textures[key] = load(path) as Texture2D
		depths[key] = config.get_value("depths",key,0)
	var candidate := SegmentRig.new()
	if not candidate.configure(pivots,textures,offsets,depths):
		candidate.free()
		return
	var head_variants := {"neutral":textures["head"]}
	for mood in ["smile","blink"]:
		var variant_path: String = folder + "head_" + mood + ".png"
		if ResourceLoader.exists(variant_path):
			var variant := load(variant_path) as Texture2D
			if variant != null and variant.get_size() == textures["head"].get_size():
				head_variants[mood] = variant
	candidate.set_head_variants(head_variants)
	segment_rig = candidate
	add_child(segment_rig)
	fit_segment_rig()
	if not resized.is_connected(fit_segment_rig): resized.connect(fit_segment_rig)

func fit_segment_rig() -> void:
	if not is_instance_valid(segment_rig): return
	var factor := minf(size.x/1024.0,size.y/1536.0)
	segment_rig.scale = Vector2.ONE*factor
	segment_rig.position = (size-Vector2(1024,1536)*factor)*0.5

func framed_texture(source: Texture2D) -> Texture2D:
	if source == null or not dialogue_crop: return source
	if source.get_height() < source.get_width()*1.45: return source
	var key := source.get_instance_id()
	if crop_cache.has(key): return crop_cache[key] as Texture2D
	var crop := AtlasTexture.new()
	crop.atlas = source
	crop.region = Rect2(0,0,source.get_width(),source.get_height()*0.48)
	crop.filter_clip = true
	crop_cache[key] = crop
	return crop

func set_dialogue_crop(enabled: bool) -> void:
	dialogue_crop = enabled
	refresh_mode()

func production_texture(outfit: int, mood: String) -> Texture2D:
	if Art.cel: return load("res://art/cel/nysera.png") as Texture2D
	var key := "%d_%s" % [outfit, mood]
	if production_variants.has(key): return production_variants[key] as Texture2D
	var path := RASTER_PATH if key == "0_neutral" else PRODUCTION_DIR + key + ".png"
	var full_path := PRODUCTION_DIR + key + "_full.png"
	if ResourceLoader.exists(full_path): path = full_path
	var texture: Texture2D = null
	if ResourceLoader.exists(path): texture = load(path) as Texture2D
	production_variants[key] = texture
	return texture

func _process(delta: float) -> void:
	if parts.size() < 4 or not is_visible_in_tree(): return
	performance.advance(delta)
	if Astral.reduced_motion:
		clear_combat_motion()
		for part in parts: part.rotation = 0.0; part.scale = Vector2.ONE
		if blink_active:
			blink_active = false
			refresh_mode()
		face.texture = EXPRESSIONS[expression]
		swing = 0.0
		speed = 0.0
		body_offset = 0.0
		body_velocity = 0.0
		cloth_offset = 0.0
		cloth_velocity = 0.0
		if is_instance_valid(segment_rig): segment_rig.reset_pose()
		if raster_motion != null:
			for key in ["hair_motion","torso_motion","cloth_motion"]: raster_motion.set_shader_parameter(key,0.0)
		return
	elapsed += delta
	attack_progress = minf(1.0,attack_progress + delta/Combo.DURATION)
	position -= combo_offset
	var combo_time := attack_progress*Combo.DURATION
	var travel := Combo.root_motion(combo_time)
	var launch_phase := clampf((combo_time-0.15)/0.30,0.0,1.0)
	combo_acceleration = (1.0-2.0*launch_phase)*attack_strength if combo_time >= 0.15 and combo_time < 0.45 else 0.0
	if combo_time >= 0.45 and combo_time < 0.55:
		combo_acceleration = -attack_strength*(1.0-smoothstep(0.45,0.55,combo_time))
	var recovery := 1.0-smoothstep(0.85,Combo.DURATION,combo_time)
	combo_offset = travel*Vector2(size.x*0.25,size.y*0.25)*recovery*attack_strength*motion_strength
	if is_instance_valid(segment_rig) and segment_rig.visible:
		# Lift both feet for the return hop while the root travels back.
		combo_offset.y -= sin(PI*recovery)*size.y*0.035*attack_strength*motion_strength
	position += combo_offset
	advance_reactions(delta)
	var weight := reaction_weight()
	pivot_offset = size*0.5
	rotation = -0.06*weight if reaction_kind == "hit" else 0.04*weight
	modulate = Color.WHITE.lerp(Color(1.0,0.55,0.55),weight) if reaction_kind == "hit" else Color.WHITE
	var next_blink := fmod(elapsed,5.2) > 5.06
	if next_blink != blink_active:
		blink_active = next_blink
		refresh_mode()
	face.texture = EXPRESSIONS["blink"] if blink_active else EXPRESSIONS[expression]
	var remaining := clampf(delta,0.0,0.1)
	while remaining > 0.000001:
		var step := minf(remaining,1.0/120.0)
		advance_springs(step)
		remaining -= step
	if is_instance_valid(segment_rig):
		segment_rig.apply_secondary_motion(swing,body_offset,cloth_offset*motion_strength)
		var arm_sway := sin(elapsed*1.8)*0.018*motion_strength
		segment_rig.pose_joint("upper_arm_l",arm_sway)
		segment_rig.pose_joint("upper_arm_r",-arm_sway)
		segment_rig.pose_joint("forearm_l",arm_sway*0.45)
		segment_rig.pose_joint("forearm_r",-arm_sway*0.45)
		walk_phase = fposmod(walk_phase + delta*8.0*locomotion_blend,TAU)
		if segment_rig.visible: rotation = 0.0 # Reactions bend the torso above planted feet.
		if attack_progress >= 1.0:
			if locomotion_blend > 0.001:
				segment_rig.apply_walk_pose(walk_phase,locomotion_blend*motion_strength)
			else:
				segment_rig.pose_legs(0.0,0.0,0.0)
		else:
			var airborne := sin(PI*launch_phase)
			var landing := Combo.jab(combo_time,0.55)
			var leg_weight := attack_strength*motion_strength
			segment_rig.pose_legs(0.0,airborne*leg_weight,landing*leg_weight)
			var right := Combo.jab(combo_time,Combo.RIGHT_HIT)*attack_strength*motion_strength
			var left := Combo.jab(combo_time,Combo.LEFT_HIT)*attack_strength*motion_strength
			segment_rig.pose_joint("upper_arm_r",-right*0.85)
			segment_rig.pose_joint("forearm_r",right*0.55)
			segment_rig.pose_joint("upper_arm_l",left*0.85)
			segment_rig.pose_joint("forearm_l",-left*0.55)
			segment_rig.pose_joint("torso",(left-right)*0.12+body_offset)
		if reaction_progress < 1.0:
			segment_rig.pose_joint("torso",weight*0.15)
			if reaction_kind == "guard":
				segment_rig.pose_joint("forearm_l",-weight*0.9)
				segment_rig.pose_joint("forearm_r",weight*0.9)
		if segment_rig.visible: return
	if attack_progress < 1.0 and reaction_progress >= 1.0:
		rotation = (Combo.jab(combo_time,Combo.LEFT_HIT)-Combo.jab(combo_time,Combo.RIGHT_HIT))*attack_strength*motion_strength*0.08
	if raster_motion != null:
		raster_motion.set_shader_parameter("hair_motion",swing*0.18)
		raster_motion.set_shader_parameter("torso_motion",body_offset)
		raster_motion.set_shader_parameter("cloth_motion",cloth_offset*motion_strength)
	if is_instance_valid(raster) and raster.visible: return
	for part in parts:
		part.pivot_offset = part.size*Vector2(0.5,0.25)
		part.scale = Vector2(1.0,1.0+sin(elapsed*1.8)*0.004*motion_strength*body_motion)
	parts[2].scale.y += body_offset + cloth_offset*motion_strength
	parts[0].rotation = swing
	parts[3].rotation = swing*0.4

func advance_springs(step: float) -> void:
	if not is_finite(step) or step <= 0.0: return
	step = minf(step,1.0/120.0)
	var acceleration := clampf(movement_acceleration+combo_acceleration,-1.0,1.0)
	if hair_motion <= 0.0 or motion_strength <= 0.0:
		swing = 0.0
		speed = 0.0
	else:
		var hair_target := (sin(elapsed*1.6)*0.025-acceleration*0.08)*motion_strength*hair_motion
		speed += (hair_target-swing)*stiffness*step
		speed *= exp(-damping*step)
		swing = clampf(swing+speed*step,-0.12,0.12)
	if body_motion <= 0.0 or motion_strength <= 0.0:
		body_offset = 0.0
		body_velocity = 0.0
	else:
		var support := 0.45 if outfit_index == 0 else 0.8
		var mass := clampf(anatomical_mass,0.5,2.0)
		var target := (sin(elapsed*1.8)*0.004 - 0.001 + acceleration*0.006)*body_motion*support*motion_strength
		body_velocity += (target-body_offset)*90.0/mass*step
		body_velocity *= exp(-(15.0/support)*step)
		body_offset = clampf(body_offset+body_velocity*step,-0.008,0.008)
	if clothing_motion <= 0.0 or motion_strength <= 0.0:
		cloth_offset = 0.0
		cloth_velocity = 0.0
	else:
		var cloth_target := (sin(elapsed*1.3)*0.004-acceleration*0.005)*clothing_motion
		cloth_velocity += (cloth_target-cloth_offset)*45.0*step
		cloth_velocity *= exp(-9.0*step)
		cloth_offset = clampf(cloth_offset+cloth_velocity*step,-0.006,0.006)
