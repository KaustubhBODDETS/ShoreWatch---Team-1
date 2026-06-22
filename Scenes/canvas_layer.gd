extends CanvasLayer

@onready var pause_menu = $PauseMenu

func _ready():
	# Make sure the menu is hidden when the game starts
	pause_menu.visible = false

# Connect this to the HomeButton's "pressed" signal
func _on_home_button_pressed():
	pause_menu.visible = true
	get_tree().paused = true # Freezes the game
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE # Show the mouse cursor



	


func _on_resume_pressed() -> void:
	pause_menu.visible = false
	get_tree().paused = false # Unfreezes the game
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_quit_pressed() -> void:
	get_tree().quit()
