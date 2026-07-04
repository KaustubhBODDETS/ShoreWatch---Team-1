extends CanvasLayer

@onready var manual = $ManualPanel

func _ready():
	manual.visible = false

func _on_manual_button_pressed():
	manual.visible = true

func _on_close_button_pressed():
	manual.visible = false
