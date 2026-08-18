extends Node3D

@export var ship_scenes: Array[PackedScene]
@export var spawn_points: Array[Marker3D] # Leave this at Size: 0 in the Inspector for Test Mode!
@export var spawn_radius: float = 175.0 # Used for testing mode to spawn in a circle
@export var min_spawn_distance: float = 30.0 # How far away ships need to be from each other
@export var boat_count: int = 3
@export var spawn_interval: float = 5.0 

func _ready() -> void:
	randomize()
	var timer = Timer.new()
	
	# SET UP THE TIMER FIRST
	timer.wait_time = spawn_interval
	timer.autostart = true
	timer.timeout.connect(_spawn_single_boat)
	
	# THEN ADD IT TO THE TREE AND FORCE IT TO START
	add_child(timer)
	timer.start() 
	
	for i in boat_count:
		_spawn_single_boat()

# This helper function checks if a spot is safe
func is_spawn_safe(check_pos: Vector3) -> bool:
	var all_ships = get_tree().get_nodes_in_group("ship")
	for ship in all_ships:
		# If any existing ship is too close to this spot, it's not safe!
		if ship.global_position.distance_to(check_pos) < min_spawn_distance:
			return false 
	return true 

func _spawn_single_boat() -> void:
	if ship_scenes.is_empty():
		push_error("No ship scenes assigned in the Inspector!")
		return
		
	var final_spawn_pos = Vector3.ZERO
	var found_safe_spot = false
	
	# --- TEST MODE vs FINAL MODE ---
	if spawn_points.is_empty():
		# TEST MODE: Map isn't ready. Pick random safe points on a circle based on spawn_radius.
		for attempt in 10: # Try 10 random angles to find an empty spot
			var angle = randf_range(0, TAU)
			var test_pos = Vector3(cos(angle) * spawn_radius, 0, sin(angle) * spawn_radius)
			if is_spawn_safe(test_pos):
				final_spawn_pos = test_pos
				found_safe_spot = true
				break
	else:
		# FINAL MODE: Map is ready. Use the Marker3Ds.
		var safe_spawns = []
		for point in spawn_points:
			if is_spawn_safe(point.global_position):
				safe_spawns.append(point)
		
		if not safe_spawns.is_empty():
			final_spawn_pos = safe_spawns.pick_random().global_position
			found_safe_spot = true
			
	# If no safe spot was found anywhere, wait for the next timer tick
	if not found_safe_spot:
		print("All spawns blocked or too crowded! Waiting...")
		return
		
	# --- SPAWN THE BOAT ---
	var random_ship_scene = ship_scenes.pick_random()
	var boat = random_ship_scene.instantiate()
	add_child(boat)
	
	# Put the boat exactly at the safe marker's position
	boat.global_position = final_spawn_pos
	boat.look_at(Vector3.ZERO, Vector3.UP)
	
	# Add the StaticBody3D (not the root) to the ship group, since that's
	# what the raycast actually returns on collision. Stash a reference back
	# to the boat root so click handlers can find the whole boat from it.
	var body = boat.find_child("StaticBody3D", true, false)
	if body:
		body.add_to_group("ship")
		body.set_meta("boat_root", boat)
	else:
		push_warning("No StaticBody3D found on spawned ship!")	
		
	# --- AUTO-DETECT HULL TYPE ---
	# We look at the actual file path of the scene to figure out what hull this is!
	var scene_path = random_ship_scene.resource_path.to_lower()
	var detected_hull = "Sailboat" # Default fallback
	if "cruise" in scene_path:
		detected_hull = "Cruise"
	elif "rowboat" in scene_path:
		detected_hull = "Rowboat"
	
	# --- RULE-BASED ASSIGNMENTS ---
	var valid_marks = ["911", "108", "+91", "18", "420"]
	var valid_stripes = ["X", "Y", "Z"] 
	var valid_flags = ["White", "Petrol", "Cargo"]
	
	var chosen_mark = valid_marks.pick_random()
	var chosen_stripe = valid_stripes.pick_random()
	var chosen_flag = valid_flags.pick_random()
	
	# Assign ALL 4 vital features directly to the ship's script
	if "stripe_color" in boat:
		boat.hull_type = detected_hull
		boat.stripe_color = chosen_stripe
		boat.numerical_mark = chosen_mark
		boat.flag_type = chosen_flag
	
	var stripe_color_value = Color.WHITE
	if chosen_stripe == "X":
		stripe_color_value = Color.DARK_RED
	elif chosen_stripe == "Y":
		stripe_color_value = Color.DARK_BLUE
	elif chosen_stripe == "Z":
		stripe_color_value = Color.DARK_GREEN

	for mesh in boat.find_children("*", "MeshInstance3D"):
		var mat = mesh.get_active_material(0)
		if mat:
			var duped = mat.duplicate()
			duped.albedo_color = stripe_color_value
			mesh.set_surface_override_material(0, duped)
	
	var label = boat.find_child("ShipNumber", true, false)
	if label:
		label.text = chosen_mark
