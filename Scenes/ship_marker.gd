extends Control

var my_ship: Node3D

func setup(ship: Node3D) -> void:
	my_ship = ship

func _on_button_pressed() -> void:
	print("--- SUCCESS: SHIP BUTTON WAS CLICKED! ---")
	
	var radar = get_tree().get_first_node_in_group("radar_ui")
	if radar and radar.has_method("ship_marker_clicked"):
		radar.ship_marker_clicked(my_ship)
	else:
		print("ERROR: Radar UI group or method not found!")
