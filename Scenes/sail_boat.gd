extends Node3D

signal route_completed(ship: Node3D)
const BASE_POINTS: int = 100

# --- MANUAL DATA ---
@export var hull_type: String = "Sailboat" 
@export var stripe_color: String
@export var numerical_mark: String
@export var flag_type: String
@export var speed: float = 2.0
var base_speed: float = 2.0

# --- CAMERA / ORBIT SETTINGS ---
@export var orbit_inner_radius: float = 10.0
@export var orbit_outer_radius: float = 40.0
@export var orbit_zoom_start_radius: float = 20.0
@export var orbit_height_offset: float = 10.0

# --- VALIDATION VARIABLES ---
var target_final_destination: String = ""
var mandatory_waypoints: Array[String] = []
var valid_flag_options: Array[String] = []
var visited_locations: Array[String] = []
var has_finished_voyage: bool = false
var has_been_scored: bool = false

# --- RADAR MOVEMENT VARIABLES ---
var path_points: Array[Vector3] = []
var following_route: bool = false
var radar_selected: bool = false

# =====================================================
# 1. THE BRAIN (Call this from the Spawner when created)
# =====================================================
func calculate_route_requirements() -> void:
	if hull_type == "Sailboat" and stripe_color == "X": target_final_destination = "Trading Port"
	elif hull_type == "Cruise" and stripe_color == "Y": target_final_destination = "Trading Port"
	elif hull_type == "Cruise" and stripe_color == "Z": target_final_destination = "Military Outpost"
	elif hull_type == "Rowboat" and stripe_color == "X": target_final_destination = "Military Outpost"
	elif hull_type == "Rowboat" and (stripe_color == "Y" or stripe_color == "Z"): target_final_destination = "Fishing Grounds"
	elif hull_type == "Sailboat" and (stripe_color == "Y" or stripe_color == "Z"): target_final_destination = "Bay Harbour"
	elif hull_type == "Cruise" and stripe_color == "X": target_final_destination = "Bay Harbour"

	match numerical_mark:
		"911": mandatory_waypoints = [ "Sea Gates"]
		"108": mandatory_waypoints = [ "Refuelling Dock"]
		"+91": mandatory_waypoints =  ["Refuelling Dock"]
		"18": mandatory_waypoints = []
		"420": mandatory_waypoints = ["Sea Gates"]

	var flag_opts: Array[String] = []
	match flag_type:
		"White": flag_opts = []
		"Petrol": flag_opts = ["Sea Gates", "Refuelling Dock"]
		"Cargo": flag_opts = ["Sea Gates"]

	for opt in flag_opts:
		if not mandatory_waypoints.has(opt):
			valid_flag_options.append(opt)


# =====================================================
# 2. THE MUSCLE (Physics & Driving)
# =====================================================
func _physics_process(delta: float) -> void:

	if following_route:
		if path_points.size() > 0:
			var target = path_points[0]
			var look_pos = Vector3(target.x, global_position.y, target.z)

			if not global_position.is_equal_approx(look_pos):
				look_at(look_pos, Vector3.UP)

			global_position = global_position.move_toward(target, speed * delta)

			if global_position.distance_to(target) < 0.5:
				path_points.pop_front()
				
				# --- DYNAMIC LINE ERASURE TRIGGER ---
				# Tell the radar (parent container) to slice off the reached point from the drawing
				var radar_node = get_tree().get_first_node_in_group("radar_ui")
				if radar_node and radar_node.has_method("update_ship_route_progress"):
					radar_node.update_ship_route_progress(self, path_points.size())

		else:
			# Route is completely finished.
			following_route = false
			route_completed.emit(self)
			resume_normal_movement()
		return

	# RIGHT-CLICK PAUSE: Stop moving completely while waiting for drawn route
	if radar_selected:
		return 

	# NORMAL MOVEMENT: Drift forward if no route and not selected
	global_transform.origin += -global_transform.basis.z * speed * delta


# =====================================================
# 3. RADAR CONTROLS (Called by radar.gd)
# =====================================================
func set_radar_selected(value: bool) -> void:
	radar_selected = value
	print(name, " radar selected = ", radar_selected)
	
func start_route(points: Array[Vector3]) -> void:
	path_points.clear()
	for point in points:
		path_points.append(point)

	if path_points.is_empty():
		following_route = false
		return

	following_route = true
	radar_selected = false
	has_finished_voyage = false # Reset in case they are re-routed

	print("Starting route for ", name, " with ", points.size(), " points.")
	
func resume_normal_movement() -> void:
	following_route = false
	radar_selected = false
	print(name, " finished route and resumed normal movement.")
	
	# THE TRIGGER: When the route finishes, automatically grade the voyage!
	 # Assumes they landed correctly for testing


# =====================================================
# 4. THE JUDGE (Validation)
# =====================================================
func grade_voyage(port_arrived_at: String) -> bool:

	# Prevent scoring the same ship twice
	if has_been_scored:
		return false


	print("\n--- GRADING VOYAGE FOR ", hull_type.to_upper(), " [", numerical_mark, "] ---")


	# =========================================
	# 1. CHECK CORRECT FINAL DESTINATION
	# =========================================
	if port_arrived_at != target_final_destination:

		print("FAILED!")
		print("Wrong final destination.")
		print("Arrived at: ", port_arrived_at)
		print("Needed: ", target_final_destination)

		return false


	# =========================================
	# 2. CHECK ALL REQUIRED MID DESTINATIONS
	# =========================================
	for req in mandatory_waypoints:

		if not visited_locations.has(req):

			print("FAILED!")
			print("Missed required destination: ", req)

			return false


	# =========================================
	# 3. CHECK FLAG REQUIREMENTS
	# =========================================
	for opt in valid_flag_options:

		if not visited_locations.has(opt):

			print("FAILED!")
			print("Missed required flag destination: ", opt)

			return false


	# =========================================
	# 4. SUCCESS - GIVE BASE POINTS
	# =========================================
	has_been_scored = true
	has_finished_voyage = true

	var score_manager = get_tree().get_first_node_in_group("score_manager")

	if score_manager:
		score_manager.add_points(BASE_POINTS)
	else:
		push_warning("ScoreManager not found!")


	print("================================")
	print("VOYAGE SUCCESS!")
	print("SHIP: ", name)
	print("POINTS AWARDED: ", BASE_POINTS)
	print("================================")

	return true


func _ready() -> void:
	base_speed = speed
	
func set_speed_multiplier(multiplier: float) -> void:
	speed = base_speed * multiplier
