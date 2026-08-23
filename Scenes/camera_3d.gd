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
	if ray.is_colliding() and Input.is_action_just_pressed("interact"):
		var collider = ray.get_collider()

		# Check by name or by group
		if collider.name == "RadarMonitor":
			get_tree().change_scene_to_file("res://scenes/RadarView.tscn")
		elif collider.name == "EyepieceMonitor":
			print("Monitor clicked! Looking for Radar...")
			
			var radar = get_tree().get_first_node_in_group("radar_ui")
			if radar:
				print("Radar found! Forcing it to show.")
				
				# 1. Force the radar to show and push it to the front of the UI stack
				radar.visible = true
				radar.move_to_front()
				
				# 2. BULLETPROOFING: Make sure the BoatUI (its parent) isn't hidden!
				var ui_parent = radar.get_parent()
				if ui_parent and "visible" in ui_parent:
					ui_parent.visible = true
				
				# 3. Freeze player movement
				ViewManager.player_in_control = false
				
				# 4. Un-capture the mouse cursor so you can click the UI
				var player = get_parent().get_parent() 
				if player.has_method("release_mouse"):
					player.release_mouse()
				else:
					Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			else:
				print("ERROR: I could not find the radar_ui group!")

#this should come up
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("spotlight_toggle"):
		spotlight.visible = !spotlight.visible
