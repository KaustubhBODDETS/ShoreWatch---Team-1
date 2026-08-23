extends StaticBody3D

func _input_event(camera, event, position, normal, shape_idx):
	# Check if the player left-clicked directly on this 3D object
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var radar = get_tree().get_first_node_in_group("radar_ui")
		
		if radar and not radar.visible:
			radar.visible = true
			
			# Free the mouse cursor so you can click the 2D UI boats
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			
			# NOTE: If your player script also listens for left clicks, 
			# you might need to add a line here telling the player script to pause!
