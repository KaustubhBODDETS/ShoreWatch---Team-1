extends Node3D
# Attach to LighthouseViewPivot.

@onready var camera: Camera3D = $LighthouseCamera
@onready var spotlight: SpotLight3D = $LighthouseCamera/LighthouseSpotlight
@onready var ship_ray: RayCast3D = $LighthouseCamera/ShipRay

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
	
func aim_at_ship(target_ship: Node3D) -> void:
	activate() # This takes control from the player, just like before
	
	# Calculate the radial angle (yaw) to the ship
	var direction = target_ship.global_position - global_position
	
	# Godot uses atan2(x, z) to find the Y-axis rotation angle
	yaw = atan2(direction.x, direction.z) 
	rotation.y = yaw
	
	# Reset the pitch so the telescope looks straight out at the horizon
	pitch = 0.0 
	camera.rotation.x = pitch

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

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if ship_ray.is_colliding():
			var target = ship_ray.get_collider()
			if target and target.is_in_group("ship"):
				print("boat clicked")
				var boat_root = target.get_meta("boat_root", null)
				if boat_root:
					var orbit = get_tree().get_first_node_in_group("boat_orbit")
					if orbit:
						deactivate()
						orbit.activate(boat_root)
