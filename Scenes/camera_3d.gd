@tool
extends Camera3D

@onready var ray = $RayCast3D
@onready var spotlight: SpotLight3D = $"../../../LighthouseViewPivot/LighthouseCamera/LighthouseSpotlight"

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
			
func _ready() -> void:
	if not Engine.is_editor_hint():
		ViewManager.register_player_camera(self)

func _process(_delta):
	# SAFETY LOCK 1: If the UI is open and the player isn't in control, completely ignore interactions.
	if not ViewManager.player_in_control:
		return
		
	# SAFETY LOCK 2: If the mouse is NOT captured yet, ignore interactions.
	# This stops your "click to unfreeze" from accidentally clicking the monitor again!
	var player = get_parent().get_parent()
	if player and "mouse_captured" in player:
		if not player.mouse_captured:
			return

	# If both locks pass, THEN we allow the raycast to check for the monitor.
	if ray.is_colliding() and Input.is_action_just_pressed("interact"):
		var collider = ray.get_collider()

		# Check by name or by group
		if collider.name == "RadarMonitor":
			get_tree().change_scene_to_file("res://scenes/RadarView.tscn")
		elif collider.name == "EyepieceMonitor":
			var radar = get_tree().get_first_node_in_group("radar_ui")
			if radar:
				radar.visible = true
				radar.move_to_front()
				
				var ui_parent = radar.get_parent()
				if ui_parent and "visible" in ui_parent:
					ui_parent.visible = true
				
				ViewManager.player_in_control = false
				
				if player.has_method("release_mouse"):
					player.release_mouse()
				else:
					Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

#this should come up
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("spotlight_toggle"):
		spotlight.visible = !spotlight.visible
