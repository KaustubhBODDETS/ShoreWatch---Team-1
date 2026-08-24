extends Node3D


signal route_completed(ship: Node3D)

# --- MANUAL DATA ---
@export var hull_type: String = "Sailboat" 
@export var stripe_color: String
@export var numerical_mark: String
@export var flag_type: String

@export var speed: float = 5.0

var visited_locations: Array[String] = []

# Route given by the radar
var path_points: Array[Vector3] = []

# True while the ship is following a radar route
var following_route: bool = false

# True when the ship has been selected on the radar
var radar_selected: bool = false

func _physics_process(delta: float) -> void:

	# =====================================================
	# FOLLOWING A RADAR ROUTE
	# =====================================================

	if following_route:

		if path_points.size() > 0:

			var target = path_points[0]

			var look_pos = Vector3(
				target.x,
				global_position.y,
				target.z
			)

			look_at(
				look_pos,
				Vector3.UP
			)

			global_position = global_position.move_toward(
				target,
				speed * delta
			)

			if global_position.distance_to(target) < 0.5:

				path_points.pop_front()


		else:

			# Route is completely finished.
			following_route = false

			# Tell the radar that this ship finished.
			route_completed.emit(self)

			# Resume normal movement.
			resume_normal_movement()

		return


	# =====================================================
	# SHIP IS SELECTED BUT HAS NO ROUTE YET
	# =====================================================

	if radar_selected:

		# Completely stop normal movement.
		return


	# =====================================================
	# NORMAL SHIP MOVEMENT
	# =====================================================

	global_transform.origin += (
		- global_transform.basis.z
		* speed
		* delta
	)


func set_radar_selected(value: bool) -> void:

	radar_selected = value

	print(
		name,
		" radar selected = ",
		radar_selected
	)
	
	
func start_route(points: Array[Vector3]) -> void:

	path_points.clear()

	for point in points:

		path_points.append(point)

	if path_points.is_empty():

		following_route = false

		return

	following_route = true
	radar_selected = false

	print(
		"Starting route for ",
		name,
		": ",
		path_points
	)
	
func resume_normal_movement() -> void:

	following_route = false
	radar_selected = false

	print(
		name,
		" finished route and resumed normal movement."
	)
