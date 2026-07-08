extends Node3D
# Place this directly in your MAIN scene (not a separate scene file).
# Structure:
# OrbitPivot (this script)
# └── PitchPivot (Node3D)
#     └── Camera3D
#
# Add this node to the group "boat_orbit".

@onready var pitch_pivot: Node3D = $PitchPivot
@onready var camera: Camera3D = $PitchPivot/Camera3D

@export var orbit_radius: float = 20.0
@export var zoom_start_radius: float = 20.0
@export var zoom_duration: float = 0.8
@export var sensitivity: float = 0.005
@export var pitch_limit: float = 80.0

var yaw: float = 0.0
var pitch: float = 0.0
var active: bool = false
var target: Node3D = null

func activate(boat: Node3D) -> void:
	target = boat
	active = true
	global_position = target.global_position
	camera.position = Vector3(0, 0, zoom_start_radius)
	camera.current = true
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	var tween = create_tween()
	tween.tween_property(camera, "position", Vector3(0, 0, orbit_radius), zoom_duration) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func deactivate() -> void:
	active = false
	target = null
	ViewManager.return_to_player()

func _process(_delta: float) -> void:
	# Keep the pivot centered on the boat in case it drifts/moves.
	if active and target:
		global_position = target.global_position

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return

	if event is InputEventMouseMotion:
		yaw -= event.relative.x * sensitivity
		pitch = clamp(pitch - event.relative.y * sensitivity, deg_to_rad(-pitch_limit), deg_to_rad(pitch_limit))
		rotation.y = yaw
		pitch_pivot.rotation.x = pitch

	if event.is_action_pressed("ui_cancel"):
		deactivate()
