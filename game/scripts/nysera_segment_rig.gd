extends Node2D
## Real transparent layer textures are supplied by the production asset pipeline.
const HIERARCHY := {"pelvis":"","torso":"pelvis","head":"torso","upper_arm_l":"torso","forearm_l":"upper_arm_l","hand_l":"forearm_l","upper_arm_r":"torso","forearm_r":"upper_arm_r","hand_r":"forearm_r","thigh_l":"pelvis","shin_l":"thigh_l","foot_l":"shin_l","thigh_r":"pelvis","shin_r":"thigh_r","foot_r":"shin_r","hair":"head","cloak":"torso"}
var joints: Dictionary = {}
func configure(pivots: Dictionary, textures: Dictionary, offsets: Dictionary) -> bool:
	for key in HIERARCHY:
		if not pivots.has(key) or not textures.has(key): return false
		if not textures[key] is Texture2D or not pivots[key] is Vector2: return false
		if not pivots[key].is_finite(): return false
		var offset: Variant = offsets.get(key,Vector2.ZERO)
		if not offset is Vector2 or not offset.is_finite(): return false
	if joints.has("pelvis") and is_instance_valid(joints["pelvis"]):
		var old_root: Node2D = joints["pelvis"]
		remove_child(old_root)
		old_root.queue_free()
	joints.clear()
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
		sprite.position = offsets.get(key,Vector2.ZERO)-pivots[key]
		joint.add_child(sprite)
		joints[key] = joint
	return true

func pose_joint(key: String, angle: float) -> void:
	if joints.has(key) and is_finite(angle):
		joints[key].rotation = clampf(angle,-PI,PI)

func reset_pose() -> void:
	for joint in joints.values(): joint.rotation = 0.0

## Apply independently simulated motion from the portrait controller.
func apply_secondary_motion(hair: float, torso: float, cloth: float, reduced: bool = false) -> void:
	pose_joint("hair",0.0 if reduced else hair)
	pose_joint("torso",0.0 if reduced else torso)
	pose_joint("cloak",0.0 if reduced else cloth)
