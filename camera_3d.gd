extends Camera3D

@onready var ray = $RayCast3D

func _process(delta):
	if ray.is_colliding() and Input.is_action_just_pressed("interact"):
		var collider = ray.get_collider()
		
		# Check by name or by group
		if collider.name == "RadarMonitor":
			get_tree().change_scene_to_file("res://scenes/RadarView.tscn")
		elif collider.name == "EyepieceMonitor":
			get_tree().change_scene_to_file("res://Scenes/lightview.tscn")
