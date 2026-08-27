extends Control

var my_ship: Node3D
@onready var button: Button = $Button

# Standard colors (adjust RGB values if you want custom shades)
const COLOR_BLUE := Color(0.0, 0.4, 1.0)
const COLOR_YELLOW := Color(1.0, 0.95, 0.2)

func _ready() -> void:
	# Set base blue color on spawn
	set_marker_color(COLOR_BLUE)

	if button:
		if not button.gui_input.is_connected(_on_button_gui_input):
			button.gui_input.connect(_on_button_gui_input)

func setup(ship: Node3D) -> void:
	my_ship = ship

func set_marker_color(color: Color) -> void:
	modulate = color

# This function detects Left vs Right clicks
func _on_button_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var radar = get_tree().get_first_node_in_group("radar_ui")
		if not radar:
			print("ERROR: Radar not found in group 'radar_ui'!")
			return
			
		# LEFT CLICK: Telescope view
		if event.button_index == MOUSE_BUTTON_LEFT:
			if radar.has_method("view_ship"):
				radar.view_ship(my_ship)
				
		# RIGHT CLICK: Drawing / Routing mode
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			print("Right click fired on marker for: ", my_ship.name)
			if radar.has_method("route_ship"):
				radar.route_ship(my_ship)
			else:
				print("ERROR: Radar missing route_ship() method!")
