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
		var radar = get_tree().get_first_node_in_group("radar_ui")
		if not radar:
			return
			
		# LEFT CLICK: Go to the viewport/telescope
		if event.button_index == MOUSE_BUTTON_LEFT:
			print("Left click: Viewing ship!")
			if radar.has_method("view_ship"):
				radar.view_ship(my_ship)
				
		# RIGHT CLICK: Enter routing/drawing mode
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			print("Right click: Routing ship!")
			if radar.has_method("route_ship"):
				radar.route_ship(my_ship)
