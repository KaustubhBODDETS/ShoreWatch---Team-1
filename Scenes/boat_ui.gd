extends CanvasLayer

@onready var info_container: Control = $Control

func _ready() -> void:
	if not is_in_group("boat_ui"):
		add_to_group("boat_ui")
	# Ensure the CanvasLayer stays active so Radar is never globally hidden
	visible = true
	hide_info()

func show_info(_boat: Node3D) -> void:
	if info_container:
		info_container.visible = true

func hide_info() -> void:
	if info_container:
		info_container.visible = false
