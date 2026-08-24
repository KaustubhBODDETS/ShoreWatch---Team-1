extends Node3D

# --- MANUAL DATA ---
@export var hull_type: String = "Rowboat" 
@export var stripe_color: String
@export var numerical_mark: String
@export var flag_type: String

# --- VALIDATION VARIABLES ---
var target_final_destination: String = ""
var mandatory_waypoints: Array[String] = []
var valid_flag_options: Array[String] = []
var visited_locations: Array[String] = [] # The 2D radar marker will fill this!
var has_finished_voyage: bool = false

# --- MOVEMENT VARIABLES ---
@export var speed: float = 5.0 
var path_points: Array[Vector3] = [] 


# 1. THE BRAIN: Called by the Spawner right after traits are assigned
func calculate_route_requirements() -> void:
	# Calculate Final Destination[cite: 1]
	if hull_type == "Sailboat" and stripe_color == "X": target_final_destination = "Trading Port"
	elif hull_type == "Cruise" and stripe_color == "Y": target_final_destination = "Trading Port"
	elif hull_type == "Cruise" and stripe_color == "Z": target_final_destination = "Military Outpost"
	elif hull_type == "Rowboat" and stripe_color == "X": target_final_destination = "Military Outpost"
	elif hull_type == "Rowboat" and (stripe_color == "Y" or stripe_color == "Z"): target_final_destination = "Fishing Grounds"
	elif hull_type == "Sailboat" and (stripe_color == "Y" or stripe_color == "Z"): target_final_destination = "Bay Harbour"
	elif hull_type == "Cruise" and stripe_color == "X": target_final_destination = "Bay Harbour"

	# Calculate Plate Mandates[cite: 1]
	match numerical_mark:
		"911": mandatory_waypoints = ["Pirate Area", "Sea Gates"]
		"108": mandatory_waypoints = ["Storm", "Refuelling Dock"]
		"+91": mandatory_waypoints = ["Short Islands", "Refuelling Dock"]
		"18": mandatory_waypoints = ["Short Islands", "Storm"]
		"420": mandatory_waypoints = ["Short Islands", "Sea Gates"]

	# Calculate Flag Mandates[cite: 1]
	var flag_opts: Array[String] = []
	match flag_type:
		"White": flag_opts = ["Pirate Area", "Short Islands"]
		"Petrol": flag_opts = ["Sea Gates", "Refuelling Dock"]
		"Cargo": flag_opts = ["Sea Gates", "Storm"]

	for opt in flag_opts:
		if not mandatory_waypoints.has(opt):
			valid_flag_options.append(opt)


# 2. THE MUSCLE: Driving the ship
func _physics_process(delta: float) -> void:
	if path_points.size() > 0:
		var target = path_points[0]
		var look_pos = Vector3(target.x, global_position.y, target.z)
		
		# Added a safety check: Godot throws an error if you look_at your exact current position
		if not global_position.is_equal_approx(look_pos):
			look_at(look_pos, Vector3.UP)
			
		global_position = global_position.move_toward(target, speed * delta)
		
		# If we reached the dot, remove it
		if global_position.distance_to(target) < 0.5:
			path_points.pop_front()
			
			# Check if that was the VERY LAST dot on the radar
			if path_points.is_empty() and not has_finished_voyage:
				has_finished_voyage = true
				
				# For testing, we will just pretend the last dot was the correct port
				# Later, you can check what physical Area3D port the ship is actually parked in!
				grade_voyage(target_final_destination) 
	else:
		# Keep your original drifting logic if no points exist
		global_transform.origin += -global_transform.basis.z * speed * delta


# 3. THE JUDGE: Grading the final result
func grade_voyage(port_arrived_at: String) -> bool:
	print("\n--- GRADING VOYAGE FOR ", hull_type.to_upper(), " [", numerical_mark, "] ---")
	
	if port_arrived_at != target_final_destination:
		push_error("FAILED: Arrived at " + port_arrived_at + " but needed " + target_final_destination)
		return false
		
	if visited_locations.size() != 3:
		push_error("FAILED: Visited " + str(visited_locations.size()) + " zones. Must be exactly 3.")
		return false
		
	for req in mandatory_waypoints:
		if not visited_locations.has(req):
			push_error("FAILED: Missed mandatory plate zone: " + req)
			return false
			
	var met_flag = false
	for opt in valid_flag_options:
		if visited_locations.has(opt):
			met_flag = true
			break
			
	if not met_flag and valid_flag_options.size() > 0:
		push_error("FAILED: Did not visit a valid flag zone.")
		return false
		
	print("SUCCESS: Route was perfect!")
	return true


# 4. THE CONSEQUENCE: Ready for when you want to add crashing
func sink_ship(reason: String) -> void:
	print("DISASTER: ", reason)
	set_physics_process(false)
