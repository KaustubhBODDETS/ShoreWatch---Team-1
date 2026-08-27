extends Node3D


# =====================================================
# SPAWNER SETTINGS
# =====================================================

@export var ship_scenes: Array[PackedScene]
@export var spawn_points: Array[Marker3D] # Leave empty for Test Mode

@export var spawn_radius: float = 300.0
@export var min_spawn_distance: float = 50.0
@export var boat_count: int = 1
@export var spawn_interval: float = 150.0

# Flag textures must be in this order:
# White, Petrol, Cargo
@export var flag_textures: Array[Texture2D] = []

var current_speed_multiplier: float = 1.0
@export var minimum_ships_on_radar: int = 1
@export var empty_radar_check_interval: float = 2.0
var spawn_timer: Timer
var radar_check_timer: Timer



# =====================================================
# READY
# =====================================================

func _ready() -> void:

	randomize()

	add_to_group("ship_spawner")

	spawn_timer = Timer.new()
	spawn_timer.wait_time = spawn_interval
	spawn_timer.autostart = false
	spawn_timer.timeout.connect(_spawn_single_boat)
	add_child(spawn_timer)
	
		# =================================================
	# CHECK THAT RADAR NEVER STAYS EMPTY
	# =================================================
	radar_check_timer = Timer.new()
	radar_check_timer.wait_time = empty_radar_check_interval
	radar_check_timer.autostart = true
	radar_check_timer.timeout.connect(_check_for_empty_radar)
	add_child(radar_check_timer)

	add_child(spawn_timer)


# =====================================================
# CHECK IF SPAWN LOCATION IS SAFE
# =====================================================

func is_spawn_safe(check_pos: Vector3) -> bool:

	var check_2d := Vector2(
		check_pos.x,
		check_pos.z
	)


	# -------------------------------------------------
	# 1. CHECK AGAINST OTHER SHIPS
	# -------------------------------------------------

	var all_ships = get_tree().get_nodes_in_group("ship")

	for ship in all_ships:

		var pos_2d := Vector2(
			ship.global_position.x,
			ship.global_position.z
		)

		if pos_2d.distance_to(check_2d) < min_spawn_distance:
			return false


	# -------------------------------------------------
	# 2. CHECK AGAINST DANGER ZONES
	# -------------------------------------------------

	var danger_zones = get_tree().get_nodes_in_group(
		"world_danger_zone"
	)

	for zone in danger_zones:

		var zone_pos_2d := Vector2(
			zone.global_position.x,
			zone.global_position.z
		)

		var safe_radius: float = (
			zone.scale.x + 20.0
		)

		if zone_pos_2d.distance_to(check_2d) < safe_radius:
			return false


	# -------------------------------------------------
	# 3. CHECK AGAINST FINAL DESTINATIONS
	# -------------------------------------------------

	var final_destinations = get_tree().get_nodes_in_group(
		"final_destination"
	)

	for dest in final_destinations:

		var dest_pos_2d := Vector2(
			dest.global_position.x,
			dest.global_position.z
		)

		var safe_radius: float = (
			dest.scale.x + 20.0
		)

		if dest_pos_2d.distance_to(check_2d) < safe_radius:
			return false


	return true


# =====================================================
# SPAWN SINGLE SHIP
# =====================================================

func _spawn_single_boat() -> void:

	if ship_scenes.is_empty():

		push_error(
			"No ship scenes assigned in the Inspector!"
		)

		return


	# =================================================
	# FIND SAFE SPAWN POSITION
	# =================================================

	var final_spawn_pos := Vector3.ZERO
	var found_safe_spot := false


	# -------------------------------------------------
	# TEST MODE
	# -------------------------------------------------

	if spawn_points.is_empty():

		for attempt in 20:

			var angle := randf_range(
				0.0,
				TAU
			)

			var test_pos := Vector3(
				cos(angle) * spawn_radius,
				0.0,
				sin(angle) * spawn_radius
			)

			if is_spawn_safe(test_pos):

				final_spawn_pos = test_pos
				found_safe_spot = true

				break


	# -------------------------------------------------
	# FINAL MODE
	# -------------------------------------------------

	else:

		var safe_spawns: Array[Marker3D] = []

		for point in spawn_points:

			if is_spawn_safe(point.global_position):

				safe_spawns.append(point)


		if not safe_spawns.is_empty():

			var chosen_spawn: Marker3D = (
				safe_spawns.pick_random()
			)

			final_spawn_pos = chosen_spawn.global_position
			found_safe_spot = true


	# =================================================
	# NO SAFE SPAWN
	# =================================================

	if not found_safe_spot:

		print(
			"All spawns blocked or too crowded! Waiting..."
		)

		return


	# =================================================
	# SELECT RANDOM SHIP
	# =================================================

	var random_ship_scene: PackedScene = (
		ship_scenes.pick_random()
	)

	var boat = random_ship_scene.instantiate()


	# =================================================
	# DETECT HULL TYPE
	# =================================================

	var scene_path := (
		random_ship_scene.resource_path.to_lower()
	)

	var detected_hull := "Sailboat"

	if "cruise" in scene_path:

		detected_hull = "Cruise"

	elif "rowboat" in scene_path:

		detected_hull = "Rowboat"


	# =================================================
	# SHIP HEIGHT OFFSET
	# =================================================

	var specific_height_offset: float = 0.0

	match detected_hull:

		"Rowboat":
			specific_height_offset = 4.0

		"Sailboat":
			specific_height_offset = 4.0

		"Cruise":
			specific_height_offset = 0.5


	final_spawn_pos.y += specific_height_offset


	# =================================================
	# ADD SHIP TO WORLD
	# =================================================

	add_child(boat)

	boat.global_position = final_spawn_pos


	# =================================================
	# ROTATE SHIP TOWARD CENTER
	# =================================================

	var look_target := Vector3(
		0.0,
		final_spawn_pos.y,
		0.0
	)

	boat.look_at(
		look_target,
		Vector3.UP
	)


	# =================================================
	# ADD SHIP GROUP
	# =================================================

	boat.add_to_group("ship")


	# =================================================
	# APPLY GLOBAL SPEED MULTIPLIER
	# =================================================

	if boat.has_method("set_speed_multiplier"):

		boat.set_speed_multiplier(
			current_speed_multiplier
		)


	# =================================================
	# FIND SHIP COLLISION BODY
	# =================================================

	var body = boat.find_child(
		"StaticBody3D",
		true,
		false
	)

	if body:

		body.add_to_group("ship_body")
		body.set_meta(
			"boat_root",
			boat
		)

	else:

		push_warning(
			"No StaticBody3D found on spawned ship!"
		)


	# =================================================
	# RANDOM SHIP DATA
	# =================================================

	var valid_marks := [
		"911",
		"108",
		"+91",
		"18",
		"420"
	]

	var valid_stripes := [
		"X",
		"Y",
		"Z"
	]

	var valid_flags := [
		"White",
		"Petrol",
		"Cargo"
	]


	var chosen_mark: String = (
		valid_marks.pick_random()
	)

	var chosen_stripe: String = (
		valid_stripes.pick_random()
	)

	var chosen_flag: String = (
		valid_flags.pick_random()
	)


	# =================================================
	# STORE DATA ON SHIP
	# =================================================

	boat.set(
		"hull_type",
		detected_hull
	)

	boat.set(
		"stripe_color",
		chosen_stripe
	)

	boat.set(
		"numerical_mark",
		chosen_mark
	)

	boat.set(
		"flag_type",
		chosen_flag
	)


	# =================================================
	# CALCULATE ROUTE REQUIREMENTS
	# =================================================

	if boat.has_method(
		"calculate_route_requirements"
	):

		boat.calculate_route_requirements()


	# =================================================
	# DETERMINE STRIPE COLOR
	# =================================================

	var stripe_color_value: Color

	match chosen_stripe:

		"X":
			stripe_color_value = Color.RED

		"Y":
			stripe_color_value = Color.YELLOW

		"Z":
			stripe_color_value = Color.DARK_GREEN


	# =================================================
	# CHANGE STRIPE MATERIAL
	# =================================================

	var stripe_found := false

	for mesh in boat.find_children(
		"*",
		"MeshInstance3D"
	):

		if mesh.mesh == null:
			continue


		for surface in range(
			mesh.mesh.get_surface_count()
		):

			var material = (
				mesh.get_active_material(surface)
			)

			if material == null:
				continue


			if material.resource_path.ends_with(
				"Ship_Stripe_1.tres"
			):

				stripe_found = true

				var stripe_material = (
					material.duplicate()
				)

				stripe_material.albedo_color = (
					stripe_color_value
				)

				mesh.set_surface_override_material(
					surface,
					stripe_material
				)

				break


	if not stripe_found:

		push_warning(
			"Ship_Stripe_1.tres was not found on "
			+ boat.name
		)


	# =================================================
	# SET FLAG TEXTURE
	# =================================================

	var flag_sprite = boat.find_child(
		"FlagSprite",
		true,
		false
	)

	if flag_sprite and flag_sprite is Sprite3D:

		var flag_index := (
			valid_flags.find(chosen_flag)
		)

		if (
			flag_index >= 0
			and flag_index < flag_textures.size()
			and flag_textures[flag_index] != null
		):

			flag_sprite.texture = (
				flag_textures[flag_index]
			)

			flag_sprite.visible = true

		else:

			flag_sprite.texture = null
			flag_sprite.visible = false

	else:

		push_warning(
			"No FlagSprite (Sprite3D) found on "
			+ boat.name
		)


	# =================================================
	# SET NUMBER PLATE
	# =================================================

	var label = boat.find_child(
		"ShipNumber",
		true,
		false
	)

	var label_spawns = boat.find_child(
		"LabelSpawns",
		true,
		false
	)


	if label:

		label.text = chosen_mark


		if (
			label_spawns
			and label_spawns.get_child_count() > 0
		):

			var random_marker = (
				label_spawns.get_children().pick_random()
			)

			label.position = (
				random_marker.position
			)

			label.rotation = (
				random_marker.rotation
			)


# =====================================================
# CHANGE SPEED OF ALL SHIPS
# =====================================================

func set_ship_speed_multiplier(
	multiplier: float
) -> void:

	current_speed_multiplier = multiplier

	for ship in get_tree().get_nodes_in_group("ship"):

		if ship.has_method(
			"set_speed_multiplier"
		):

			ship.set_speed_multiplier(
				multiplier
			)


# =====================================================
# CHANGE SPAWN INTERVAL
# =====================================================

func set_spawn_interval(
	new_interval: float
) -> void:

	spawn_interval = new_interval

	if spawn_timer:

		spawn_timer.wait_time = new_interval
		spawn_timer.start()


# =====================================================
# CLEAR AND RESPAWN SHIPS
# =====================================================

func clear_and_respawn_boats() -> void:

	# -------------------------------------------------
	# DESPAWN ALL ACTIVE SHIPS
	# -------------------------------------------------

	for ship in get_tree().get_nodes_in_group("ship"):

		ship.queue_free()


	# -------------------------------------------------
	# RESET TIMER
	# -------------------------------------------------

	if spawn_timer:

		spawn_timer.start()


	# -------------------------------------------------
	# SPAWN STARTING SHIPS
	# -------------------------------------------------

	for i in boat_count:

		_spawn_single_boat()

# =====================================================
# KEEP AT LEAST ONE SHIP ACTIVE
# =====================================================
func _check_for_empty_radar() -> void:
	var active_ships = get_tree().get_nodes_in_group("ship")

	if active_ships.size() < minimum_ships_on_radar:
		print("RADAR EMPTY - SPAWNING A NEW SHIP")

		_spawn_single_boat()
