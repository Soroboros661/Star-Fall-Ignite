extends Node2D
## Real transparent layer textures are supplied by the production asset pipeline.
const HIERARCHY := {"pelvis":"","torso":"pelvis","head":"torso","upper_arm_l":"torso","forearm_l":"upper_arm_l","hand_l":"forearm_l","upper_arm_r":"torso","forearm_r":"upper_arm_r","hand_r":"forearm_r","thigh_l":"pelvis","shin_l":"thigh_l","foot_l":"shin_l","thigh_r":"pelvis","shin_r":"thigh_r","foot_r":"shin_r","hair":"head","cloak":"torso"}
var rest_pelvis := Vector2.ZERO
var joints: Dictionary = {}
var head_variants: Dictionary = {}

func set_head_variants(variants: Dictionary) -> void:
	head_variants = variants.duplicate()

func set_head_expression(mood: String) -> bool:
	if not joints.has("head") or not head_variants.has(mood): return false
	var texture: Texture2D = head_variants[mood] as Texture2D
	if texture == null: return false
	var sprite := joints["head"].get_child(0) as Sprite2D
	if sprite == null: return false
	sprite.texture = texture
	return true

func configure(pivots: Dictionary, textures: Dictionary, offsets: Dictionary, depths: Dictionary = {}) -> bool:
	for key in HIERARCHY:
		if not pivots.has(key) or not textures.has(key): return false
		if not textures[key] is Texture2D or not pivots[key] is Vector2: return false
		if not pivots[key].is_finite(): return false
		var offset: Variant = offsets.get(key,Vector2.ZERO)
		if not offset is Vector2 or not offset.is_finite(): return false
		if depths.has(key) and (not depths[key] is int or absi(depths[key]) > 100): return false
	if joints.has("pelvis") and is_instance_valid(joints["pelvis"]):
		var old_root: Node2D = joints["pelvis"]
		remove_child(old_root)
		old_root.queue_free()
	joints.clear()
	rest_pelvis = pivots["pelvis"]
	for key in HIERARCHY:
		var joint := Node2D.new()
		joint.name = key
		var parent_key: String = HIERARCHY[key]
		var parent_node: Node2D = self if parent_key.is_empty() else joints[parent_key]
		parent_node.add_child(joint)
		joint.position = pivots[key] if parent_key.is_empty() else pivots[key]-pivots[parent_key]
		var sprite := Sprite2D.new()
		sprite.texture = textures[key]
		sprite.centered = false
		sprite.z_as_relative = false
		sprite.z_index = int(depths.get(key,0))
		sprite.position = offsets.get(key,Vector2.ZERO)-pivots[key]
		joint.add_child(sprite)
		joints[key] = joint
	return true

func pose_joint(key: String, angle: float) -> void:
	if joints.has(key) and is_finite(angle):
		joints[key].rotation = clampf(angle,-PI,PI)

func reset_pose() -> void:
	if joints.has("pelvis"): joints.pelvis.position = rest_pelvis
	for joint in joints.values(): joint.rotation = 0.0

## Apply independently simulated motion from the portrait controller.
func apply_secondary_motion(hair: float, torso: float, cloth: float, reduced: bool = false) -> void:
	pose_joint("hair",0.0 if reduced else hair)
	pose_joint("torso",0.0 if reduced else torso)
	pose_joint("cloak",0.0 if reduced else cloth)

## Normalized locomotion blend; phase is in radians.
func apply_walk_pose(phase: float, blend: float) -> void:
	if not is_finite(phase) or not is_finite(blend): return
	var weight := clampf(blend,0.0,1.0)
	var stride := sin(phase)*weight
	pose_legs(stride,0.0,0.0)
	pose_joint("upper_arm_l",-stride*0.18)
	pose_joint("upper_arm_r",stride*0.18)
	pose_joint("forearm_l",absf(stride)*0.10)
	pose_joint("forearm_r",absf(stride)*0.10)

## Signed attack envelope: anticipation, strike, recovery.
static func attack_arc(progress: float) -> float:
	var p := clampf(progress,0.0,1.0)
	if p < 0.25: return -0.25*sin(p/0.25*PI)
	if p < 0.45: return smoothstep(0.25,0.45,p)
	return 1.0-smoothstep(0.45,1.0,p)

## One-shot attack pose, returning to neutral at both endpoints.
func apply_attack_pose(progress: float, strength: float = 1.0) -> void:
	if not is_finite(progress) or not is_finite(strength): return
	var arc := attack_arc(progress)*clampf(strength,0.0,1.0)
	pose_joint("upper_arm_r",-arc*0.85)
	pose_joint("forearm_r",arc*0.55)
	pose_joint("torso",-arc*0.12)

## Target is relative to the hip in pelvis space. Never translate or scale bones.
func solve_leg(side: String, target: Vector2) -> void:
	if not joints.has("thigh_"+side) or not target.is_finite(): return
	var thigh: Node2D = joints["thigh_"+side]
	var shin: Node2D = joints["shin_"+side]
	var foot: Node2D = joints["foot_"+side]
	var a := shin.position.length()
	var b := foot.position.length()
	if minf(a,b) < 0.001: return
	var distance := clampf(target.length(),absf(a-b),a+b)
	var rest_angle := shin.position.angle_to(foot.position)
	var bend := signf(rest_angle) if absf(rest_angle) > 0.0001 else (1.0 if side == "l" else -1.0)
	var knee := bend*acos(clampf((distance*distance-a*a-b*b)/(2.0*a*b),-1.0,1.0))
	var direction := target.angle() if target != Vector2.ZERO else Vector2.DOWN.angle()
	var offset := atan2(b*sin(knee),a+b*cos(knee)) if distance > 0.0001 else bend*PI/2.0
	thigh.rotation = wrapf(direction-offset-shin.position.angle(),-PI,PI)
	shin.rotation = wrapf(knee-rest_angle,-PI,PI)
	foot.rotation = -thigh.rotation-shin.rotation

## In-place portrait gait. Only the swinging ankle leaves its rest anchor.
func pose_legs(stride: float, air: float, compression: float) -> void:
	if not joints.has("pelvis"): return
	var drop := Vector2.DOWN*(8.0*stride*stride+24.0*compression)
	joints.pelvis.position = rest_pelvis+drop
	for side in ["l","r"]:
		var shin: Node2D = joints["shin_"+side]
		var foot: Node2D = joints["foot_"+side]
		var sign_x := 1.0 if side == "l" else -1.0
		var lift := maxf(0.0,sign_x*stride)
		var swing := Vector2(24.0*stride,-44.0)*lift
		var tuck := Vector2(42.0*sign_x,-54.0)*air
		solve_leg(side,shin.position+foot.position-drop+swing+tuck)
