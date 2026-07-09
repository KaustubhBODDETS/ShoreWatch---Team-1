extends Node

var player_camera: Camera3D
var player_in_control: bool = true

func register_player_camera(camera: Camera3D) -> void:
	player_camera = camera

func return_to_player() -> void:
	player_in_control = true
	if player_camera:
		player_camera.current = true
