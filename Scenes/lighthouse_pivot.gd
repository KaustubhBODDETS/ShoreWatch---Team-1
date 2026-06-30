extends Node3D

@export var sensitivity := 0.003
@export var follow_speed := 5.0

@export var min_tilt := -20.0
@export var max_tilt := 20.0

var target_yaw := 0.0
var target_tilt := 0.0

func _unhandled_input(event):
	if event is InputEventMouseMotion:

		# Update targets from mouse movement
		target_yaw -= event.relative.x * sensitivity
		target_tilt += event.relative.y * sensitivity

		target_tilt = clamp(
			target_tilt,
			deg_to_rad(min_tilt),
			deg_to_rad(max_tilt)
		)

func _process(delta):

	# Smoothly rotate horizontally
	rotation.y = lerp_angle(
		rotation.y,
		target_yaw,
		follow_speed * delta
	)

	# Smoothly rotate vertically
	rotation.z = lerp_angle(
		rotation.z,
		target_tilt,
		follow_speed * delta
	)
