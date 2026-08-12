extends Node3D

@export var ship_scenes: Array[PackedScene]
@export var spawn_points: Array[Marker3D] # Drag your Marker3D nodes into this array in the Inspector
@export var min_spawn_distance: float = 30.0 # How far away ships need to be from each other
@export var boat_count: int = 3
@export var spawn_interval: float = 5.0 

func _ready() -> void:
	randomize()
	var timer = Timer.new()
	add_child(timer)
	timer.wait_time = spawn_interval
	timer.autostart = true
	timer.timeout.connect(_spawn_single_boat)
	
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
		push_error("No ship scenes assigned!")
		return
	if spawn_points.is_empty():
		push_error("No spawn points assigned! Add Marker3D nodes to the array.")
		return
		
	# 1. Find all spawn points that are currently empty
	var safe_spawns = []
	for point in spawn_points:
		if is_spawn_safe(point.global_position):
			safe_spawns.append(point)
			
	# 2. If all points are blocked by ships, wait for the next timer tick
	if safe_spawns.is_empty():
		print("All spawns blocked! Waiting...")
		return
		
	# 3. Pick a random SAFE spawn point
	var chosen_spawn = safe_spawns.pick_random()
	
	var random_ship_scene = ship_scenes.pick_random()
	var boat = random_ship_scene.instantiate()
	add_child(boat)
	
	# Put the boat exactly at the safe marker's position
	boat.global_position = chosen_spawn.global_position
	boat.look_at(Vector3.ZERO, Vector3.UP)
	
	# Add the actual ship root to the ship group
	boat.add_to_group("ship")

	var body = boat.find_child("StaticBody3D", true, false)

	if body == null:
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
		
