extends CanvasLayer

@onready var pause_menu = $PauseMenu
@onready var blurrer = $blurrer
@onready var homebut = $homebuttonnode

func _ready():
	# Make sure the menu is hidden when the game starts
	pause_menu.visible = false
	blurrer.visible = false


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		print("esc pressed")
		if get_tree().paused:
			_on_resume_pressed()
		else:
			_on_home_button_pressed()
			


# Connect this to the HomeButton's "pressed" signal
func _on_home_button_pressed():
	print("home button pressed")
	blurrer.visible = true
	pause_menu.visible = true
	homebut.visible = false
	get_tree().paused = true # Freezes the game





func _on_resume_pressed() -> void:
	print("resume pressed")
	blurrer.visible = false
	pause_menu.visible = false
	homebut.visible = true
	get_tree().paused = false # Unfreezes the game
	
	
func _on_restart_pressed() -> void:
	print("restart pressed")
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_quit_pressed() -> void:
	print("quite pressed")
	get_tree().quit()
