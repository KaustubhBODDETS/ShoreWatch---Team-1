extends CanvasLayer
# Attach to the BoatUI CanvasLayer. Add this node to group "boat_ui".
 
func _ready() -> void:
	hide_info()
 
func show_info(_boat: Node3D) -> void:
	visible = true
 
func hide_info() -> void:
	visible = false
