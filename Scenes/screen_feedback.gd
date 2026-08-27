extends Control

@onready var top_border: ColorRect = $TopBorder
@onready var bottom_border: ColorRect = $BottomBorder
@onready var left_border: ColorRect = $LeftBorder
@onready var right_border: ColorRect = $RightBorder

var current_tween: Tween


func _ready() -> void:
	add_to_group("screen_feedback")

	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_set_all_alpha(0.0)

	print("SCREEN FEEDBACK READY")


func flash(color: Color, duration: float = 3.0) -> void:
	print("SCREEN FLASH STARTED: ", color)

	# Stop a previous flash if one is still running
	if current_tween and current_tween.is_valid():
		current_tween.kill()

	_set_border_color(color)
	_set_all_alpha(0.0)

	current_tween = create_tween()

	var flash_count := 6
	var half_flash_time := duration / float(flash_count * 2)

	for i in range(flash_count):

		# Fade in
		current_tween.tween_property(
			top_border,
			"modulate:a",
			0.8,
			half_flash_time
		)

		current_tween.parallel().tween_property(
			bottom_border,
			"modulate:a",
			0.8,
			half_flash_time
		)

		current_tween.parallel().tween_property(
			left_border,
			"modulate:a",
			0.8,
			half_flash_time
		)

		current_tween.parallel().tween_property(
			right_border,
			"modulate:a",
			0.8,
			half_flash_time
		)


		# Fade out
		current_tween.tween_property(
			top_border,
			"modulate:a",
			0.0,
			half_flash_time
		)

		current_tween.parallel().tween_property(
			bottom_border,
			"modulate:a",
			0.0,
			half_flash_time
		)

		current_tween.parallel().tween_property(
			left_border,
			"modulate:a",
			0.0,
			half_flash_time
		)

		current_tween.parallel().tween_property(
			right_border,
			"modulate:a",
			0.0,
			half_flash_time
		)


func _set_border_color(color: Color) -> void:
	top_border.color = color
	bottom_border.color = color
	left_border.color = color
	right_border.color = color


func _set_all_alpha(value: float) -> void:
	top_border.modulate.a = value
	bottom_border.modulate.a = value
	left_border.modulate.a = value
	right_border.modulate.a = value
