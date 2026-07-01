extends Node3D

@export var player: CharacterBody3D
@export var camera: Camera3D
@export var beam_holder: Node3D

@export var follow_speed := 5.0

@export var min_tilt := -20.0
@export var max_tilt := 20.0

func _process(delta):

	if player == null or camera == null or beam_holder == null:
		return

	# Follow player's horizontal rotation
	rotation.y = lerp_angle(
		rotation.y,
		player.rotation.y - deg_to_rad(90),
		follow_speed * delta
	)

	# Follow camera's vertical rotation
	var target_pitch = clamp(
		camera.rotation.x,
		deg_to_rad(min_tilt),
		deg_to_rad(max_tilt)
	)

	beam_holder.rotation.z = lerp_angle(
		beam_holder.rotation.z,
		-target_pitch,
		follow_speed * delta
	)
