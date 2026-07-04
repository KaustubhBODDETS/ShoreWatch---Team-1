extends Node

var player_camera: Camera3D

func register_player_camera(camera: Camera3D) -> void:
	player_camera = camera

func return_to_player() -> void:
	if player_camera:
		player_camera.current = true
