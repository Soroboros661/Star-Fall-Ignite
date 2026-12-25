extends Node3D
## Damped spring for a secondary pivot; drive from parent motion.
@export var stiffness: float = 90.0
@export var damping: float = 16.0
@export var max_angle: float = 0.22
var displacement := 0.0
var speed := 0.0
var target := 0.0
func drive(value: float) -> void:
	target = clampf(value, -max_angle, max_angle)
func _physics_process(delta: float) -> void:
	var remaining := minf(delta, 0.1)
	while remaining > 0.00001:
		var dt := minf(remaining, 1.0 / 120.0)
		speed += (stiffness * (target - displacement) - damping * speed) * dt
		displacement = clampf(displacement + speed * dt, -max_angle, max_angle)
		remaining -= dt
	rotation.z = displacement
func reset_motion() -> void:
	displacement = 0.0
	speed = 0.0
	target = 0.0
	rotation.z = 0.0
