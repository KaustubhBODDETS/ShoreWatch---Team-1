extends Node3D
class_name LighthousePivot

@export var player_camera : Camera3D
@export var follow_speed := 5.0
@export var min_look_down_angle := 2.0  # degrees, prevents ray going parallel/upward

func _process(delta: float) -> void:
	var camera_vector := -player_camera.global_basis.z

	# Clamp the vertical component so the ray always points at least
	# slightly downward and will actually hit the sea plane (y = 0).
	var min_y := sin(deg_to_rad(-min_look_down_angle))
	if camera_vector.y > min_y:
		camera_vector.y = min_y
		camera_vector = camera_vector.normalized()

	var sea_plane := Plane(Vector3.UP, 0.0)
	var point_on_plane = sea_plane.intersects_ray(player_camera.global_position, camera_vector)
	if point_on_plane == null:
		return

	var target_dir : Vector3 = (point_on_plane - global_position)
	if target_dir.length_squared() < 0.001:
		return

	var target_basis := Basis.looking_at(target_dir, Vector3.UP)
	global_basis = global_basis.slerp(target_basis, 1.0 - exp(-follow_speed * delta))
