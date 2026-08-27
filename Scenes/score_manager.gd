extends Node

var score: int = 0

func _ready() -> void:
	if not is_in_group("score_manager"):
		add_to_group("score_manager")

func add_points(points: int) -> void:
	score += points
	print("================================")
	print("POINTS ADDED: ", points)
	print("TOTAL SCORE: ", score)
	print("================================")
