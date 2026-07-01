extends Area3D


func _ready():

	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)


func _on_area_entered(area):

	var fog = area.get_parent()

	if fog.has_method("reveal_fog"):
		fog.reveal_fog()


func _on_area_exited(area):

	var fog = area.get_parent()

	if fog.has_method("restore_fog"):
		fog.restore_fog()
