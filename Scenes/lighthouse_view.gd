extends Node3D

@onready var camera: Camera3D = $LighthouseCamera
@onready var spotlight: SpotLight3D = $LighthouseCamera/LighthouseSpotlight

@export var sensitivity: float = 0.003
@export var pitch_limit: float = 60.0  # degrees

var yaw: float = 0.0
var pitch: float = 0.0
var active: bool = false

func activate() -> void:
	active = true
	camera.current = true
	spotlight.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func deactivate() -> void:
	active = false
	spotlight.visible = false
	ViewManager.return_to_player()

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return

	if event is InputEventMouseMotion:
		yaw -= event.relative.x * sensitivity
		pitch -= event.relative.y * sensitivity
		pitch = clamp(pitch, deg_to_rad(-pitch_limit), deg_to_rad(pitch_limit))
		rotation.y = yaw       # yaw rotates the pivot
		camera.rotation.x = pitch  # pitch rotates the camera itself, avoids roll

	if event.is_action_pressed("ui_cancel"):  # Escape by default
		deactivate()
