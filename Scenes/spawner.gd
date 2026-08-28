extends Node3D

@export var ship_scenes: Array[PackedScene]
@export var spawn_points: Array[Marker3D] 
@export var spawn_radius: float = 300.0
@export var min_spawn_distance: float = 50.0
@export var boat_count: int = 1
@export var spawn_interval: float = 5
@export var flag_textures: Array[Texture2D] = [] 
var current_speed_multiplier: float = 1.0
var spawn_timer: Timer
var quick_spawn_timer: Timer

func _ready() -> void:
	randomize()
	add_to_group("ship_spawner")

	# Regular interval spawn timer
	spawn_timer = Timer.new()
	spawn_timer.wait_time = spawn_interval
	spawn_timer.autostart = false 
	spawn_timer.timeout.connect(_spawn_single_boat)
	add_child(spawn_timer)

	# Quick respawn timer (2 seconds when radar is completely empty)
	quick_spawn_timer = Timer.new()
	quick_spawn_timer.wait_time = 2.0
	quick_spawn_timer.one_shot = true
	quick_spawn_timer.timeout.connect(_spawn_single_boat)
	add_child(quick_spawn_timer)

func _process(_delta: float) -> void:
	var current_ships = get_tree().get_nodes_in_group("ship").size()
	
	# Only start the 2-second quick respawn if the radar is completely empty
	if current_ships == 0 and quick_spawn_timer.is_stopped() and spawn_timer.time_left > 2.0:
		quick_spawn_timer.start()

# =====================================================
# CHECK IF SPAWN LOCATION IS SAFE
# =====================================================
func is_spawn_safe(check_pos: Vector3) -> bool:
	var check_2d = Vector2(check_pos.x, check_pos.z)

	# 1. ONLY CHECK AGAINST OTHER SHIPS
	# We omit the port/danger checks so the script perfectly trusts your manual Marker3D points.
	var all_ships = get_tree().get_nodes_in_group("ship")
	for ship in all_ships:
		var pos_2d = Vector2(ship.global_position.x, ship.global_position.z)
		if pos_2d.distance_to(check_2d) < min_spawn_distance:
			return false

	return true

# =====================================================
# SPAWN SINGLE SHIP
# =====================================================
func _spawn_single_boat() -> void:
	if ship_scenes.is_empty():
		push_error("No ship scenes assigned in the Inspector!")
		return

	var final_spawn_pos = Vector3.ZERO
	var found_safe_spot = false

	if spawn_points.is_empty():
		for attempt in 20:
			var angle = randf_range(0, TAU)
			var test_pos = Vector3(
				cos(angle) * spawn_radius,
				0.0, 
				sin(angle) * spawn_radius
			)

			if is_spawn_safe(test_pos):
				final_spawn_pos = test_pos
				found_safe_spot = true
				break
	else:
		var safe_spawns = []
		for point in spawn_points:
			if is_spawn_safe(point.global_position):
				safe_spawns.append(point)

		if not safe_spawns.is_empty():
			final_spawn_pos = safe_spawns.pick_random().global_position
			found_safe_spot = true

	if not found_safe_spot:
		print("All spawns blocked by other ships! Waiting...")
		quick_spawn_timer.start(3.0)
		return

	var random_ship_scene = ship_scenes.pick_random()
	var boat = random_ship_scene.instantiate()

	var scene_path = random_ship_scene.resource_path.to_lower()
	var detected_hull = "Sailboat"

	if "cruise" in scene_path:
		detected_hull = "Cruise"
	elif "rowboat" in scene_path:
		detected_hull = "Rowboat"

	var specific_height_offset: float = 0.0
	match detected_hull:
		"Rowboat": specific_height_offset = 3.0  
		"Sailboat": specific_height_offset = 4.0  
		"Cruise": specific_height_offset = 0.5  

	final_spawn_pos.y += specific_height_offset

	add_child(boat)
	boat.global_position = final_spawn_pos

# =====================================================
# MAKE SHIP FACE A FIXED POINT
# =====================================================
	var look_target = Vector3(
		0.0,
		final_spawn_pos.y,
		0.0
	)

	boat.look_at(look_target, Vector3.UP)

	boat.add_to_group("ship")

	if boat.has_method("set_speed_multiplier"):
		boat.set_speed_multiplier(current_speed_multiplier)

	var body = boat.find_child("StaticBody3D", true, false)
	if body:
		body.add_to_group("ship_body")
		body.set_meta("boat_root", boat)
	else:
		push_warning("No StaticBody3D found on spawned ship!")

	var valid_marks = ["911", "108", "+91", "18", "420"]
	var valid_stripes = ["X", "Y", "Z"]
	var valid_flags = ["White", "Petrol", "Cargo"]

	var chosen_mark = valid_marks.pick_random()
	var chosen_stripe = valid_stripes.pick_random()
	var chosen_flag = valid_flags.pick_random()

	boat.set("hull_type", detected_hull)
	boat.set("stripe_color", chosen_stripe)
	boat.set("numerical_mark", chosen_mark)
	boat.set("flag_type", chosen_flag)

	if boat.has_method("calculate_route_requirements"):
		boat.calculate_route_requirements()

	var stripe_color_value: Color
	match chosen_stripe:
		"X": stripe_color_value = Color.RED
		"Y": stripe_color_value = Color.YELLOW
		"Z": stripe_color_value = Color.DARK_GREEN

	var stripe_found = false
	for mesh in boat.find_children("*", "MeshInstance3D"):
		if mesh.mesh == null:
			continue

		for surface in range(mesh.mesh.get_surface_count()):
			var material = mesh.get_active_material(surface)
			if material == null:
				continue

			if material.resource_path.ends_with("Ship_Stripe_1.tres"):
				stripe_found = true
				var stripe_material = material.duplicate()
				stripe_material.albedo_color = stripe_color_value
				mesh.set_surface_override_material(surface, stripe_material)
				break

	if not stripe_found:
		push_warning("Ship_Stripe_1.tres was not found on " + boat.name)

	var flag_sprite = boat.find_child("FlagSprite", true, false)
	if flag_sprite and flag_sprite is Sprite3D:
		var flag_index = valid_flags.find(chosen_flag)

		if flag_index >= 0 and flag_index < flag_textures.size() and flag_textures[flag_index] != null:
			flag_sprite.texture = flag_textures[flag_index]
			flag_sprite.visible = true
		else:
			flag_sprite.texture = null
			flag_sprite.visible = false
	else:
		push_warning("No FlagSprite (Sprite3D) found on " + boat.name)

	var label = boat.find_child("ShipNumber", true, false)
	var label_spawns = boat.find_child("LabelSpawns", true, false)

	if label:
		label.text = chosen_mark
		if label_spawns and label_spawns.get_child_count() > 0:
			var random_marker = label_spawns.get_children().pick_random()
			label.position = random_marker.position
			label.rotation = random_marker.rotation

func set_ship_speed_multiplier(multiplier: float) -> void:
	current_speed_multiplier = multiplier
	for ship in get_tree().get_nodes_in_group("ship"):
		if ship.has_method("set_speed_multiplier"):
			ship.set_speed_multiplier(multiplier)

func set_spawn_interval(new_interval: float) -> void:
	spawn_interval = new_interval
	if spawn_timer:
		spawn_timer.wait_time = new_interval
		spawn_timer.start()

func clear_and_respawn_boats() -> void:
	for ship in get_tree().get_nodes_in_group("ship"):
		ship.queue_free()

	if spawn_timer:
		spawn_timer.start()
	if quick_spawn_timer:
		quick_spawn_timer.stop()

	for i in boat_count:
		_spawn_single_boat()
