extends Control

var my_ship: Node3D
@onready var button: Button = $Button

func _ready() -> void:
	if button:
		if not button.gui_input.is_connected(_on_button_gui_input):
			button.gui_input.connect(_on_button_gui_input)

func setup(ship: Node3D) -> void:
	my_ship = ship

# This function detects Left vs Right clicks
func _on_button_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		print("1. Button heard the click!") # <--- Check 1
		
		var radar = get_tree().get_first_node_in_group("radar_ui")
		if not radar:
			push_error("2. ERROR: Could not find any node in the 'radar_ui' group!")
			return
			
		print("2. Found the radar!") # <--- Check 2
		
		if event.button_index == MOUSE_BUTTON_LEFT:
			print("3. Left click detected!")
			if radar.has_method("view_ship"):
				radar.view_ship(my_ship)
			else:
				push_error("4. ERROR: Radar does not have a 'view_ship' function!")
