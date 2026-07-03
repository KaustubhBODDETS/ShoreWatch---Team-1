@tool
extends Camera3D

@onready var ray = $RayCast3D
@onready var flashlight: SpotLight3D = $SpotLight3D

@export var post_processing := true:
	set(p):
		if p:
			$Postprocess.show()
			post_processing = p
			var a = Vector3(-1, 1, 0).normalized()
			var b = Vector3(1, 0, 0).normalized()
			print("dot: ", a.dot(b))
		else:
			$Postprocess.hide()
			post_processing = p

func _process(delta):
	if ray.is_colliding() and Input.is_action_just_pressed("interact"):
		var collider = ray.get_collider()
		
		# Check by name or by group
		if collider.name == "RadarMonitor":
			get_tree().change_scene_to_file("res://scenes/RadarView.tscn")
		elif collider.name == "EyepieceMonitor":
			get_tree().change_scene_to_file("res://Scenes/lightview.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("flashlight_toggle"):
		flashlight.visible = !flashlight.visible
