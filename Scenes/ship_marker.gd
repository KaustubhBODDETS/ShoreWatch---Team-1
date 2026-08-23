extends Control
@onready var polygon: Polygon2D = $Polygon2D
var ship: Node3D = null
var selected: bool = false


func setup(target_ship: Node3D) -> void:
	ship = target_ship


func set_selected(value: bool) -> void:
	selected = value

	if selected:
		scale = Vector2(1.5, 1.5)
		polygon.color = Color.YELLOW
	else:
		scale = Vector2.ONE
		polygon.color = Color.BLUE


func _gui_input(event: InputEvent) -> void:

	if event is InputEventMouseButton:

		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:

			if ship != null:
				get_parent().get_parent().ship_marker_clicked(ship)

				accept_event()
