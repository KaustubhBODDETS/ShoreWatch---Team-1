extends Control

func _draw() -> void:
	var center = size / 2.0
	var radius = 2.0
	var color = Color.WHITE

	draw_circle(center, radius, color)
