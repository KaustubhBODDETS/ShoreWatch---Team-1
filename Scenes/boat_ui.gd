extends CanvasLayer
@onready var body_label: Label = $Control/ManualWindow/MarginContainer/VBoxContainer/BodyLabel

func _ready() -> void:
	hide_info()

func show_info(boat: Node3D) -> void:
	print("show_info called, boat=", boat)
	var label = boat.find_child("ShipNumber", true, false)
	if label:
		body_label.text = "SHIP #" + label.text
	else:
		body_label.text = "SHIP #??"
	visible = true
	print("BoatUI visible is now: ", visible)

func hide_info() -> void:
	visible = false
