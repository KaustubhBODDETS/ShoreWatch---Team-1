extends Control


@export var radar_range: float = 50.0
@export var marker_scene: PackedScene
@export var radar_radius_ratio: float = 0.385


@onready var ship_markers: Control = $ShipMarkers
@onready var radar_center: ColorRect = $RadarCenter
@onready var route_drawer: Control = $RouteDrawer


var radar_radius: float

var ship_markers_map: Dictionary = {}
var selected_ship: Node3D = null

var ships_reached_final_destination: int = 0
var ships_despawned: int = 0


# Route currently being drawn
var current_route_points: Array[Vector2] = []


# Routes currently being executed by ships
var active_routes: Dictionary = {}


const MAX_ROUTE_POINTS := 5


# =====================================================
# READY
# =====================================================

func _ready() -> void:

	if not is_in_group("radar_ui"):
		add_to_group("radar_ui")


	radar_radius = (
		min(size.x, size.y)
		* radar_radius_ratio
	)


	radar_center.position = (
		size / 2.0
		- radar_center.size / 2.0
	)


# =====================================================
# CREATE SHIP MARKER
# =====================================================

func create_marker_for_ship(
	ship: Node3D
) -> Control:

	var marker = marker_scene.instantiate()

	ship_markers.add_child(marker)

	ship_markers_map[ship] = marker


	if marker.has_method("setup"):
		marker.setup(ship)


	if ship.has_signal("route_completed"):

		if not ship.route_completed.is_connected(
			ship_route_completed
		):

			ship.route_completed.connect(
				ship_route_completed
			)


	return marker


# =====================================================
# PROCESS
# =====================================================

func _process(
	_delta: float
) -> void:

	# -------------------------------------------------
	# CLEAN UP DELETED SHIPS
	# -------------------------------------------------

	for tracked_ship in ship_markers_map.keys():

		if not is_instance_valid(tracked_ship):

			if is_instance_valid(
				ship_markers_map[tracked_ship]
			):

				ship_markers_map[
					tracked_ship
				].queue_free()


			ship_markers_map.erase(
				tracked_ship
			)


			active_routes.erase(
				tracked_ship
			)


			if selected_ship == tracked_ship:
				selected_ship = null


	# -------------------------------------------------
	# GET ALL SHIPS
	# -------------------------------------------------

	var ships = get_tree().get_nodes_in_group(
		"ship"
	)


	for ship in ships:

		if not is_instance_valid(ship):
			continue


		if not ship_markers_map.has(ship):

			create_marker_for_ship(ship)


		update_ship_marker(ship)


		# 1. Mid destinations
		check_ship_zones(ship)


		# 2. Danger zones
		check_danger_zones(ship)


		# 3. Final destinations
		check_final_destinations(ship)


		# 4. Lighthouse collision
		check_lighthouse_collision(ship)


# =====================================================
# UPDATE SHIP MARKER
# =====================================================

func update_ship_marker(
	ship: Node3D
) -> void:

	var marker = ship_markers_map[ship]


	var relative_position = (
		ship.global_position
	)


	var radar_vector = Vector2(
		relative_position.x,
		-relative_position.z
	)


	var distance = (
		radar_vector.length()
	)


	if distance > radar_range:

		marker.visible = false

		return

	else:

		marker.visible = true


	var normalized_distance = (
		distance / radar_range
	)


	var radar_position = (
		radar_vector.normalized()
		* normalized_distance
		* radar_radius
	)


	var radar_center_pos = (
		get_radar_center()
	)


	marker.position = (
		radar_center_pos
		+ radar_position
		- marker.size / 2.0
	)


	var forward_3d = (
		-ship.global_transform.basis.z
	)


	var forward_2d = Vector2(
		forward_3d.x,
		-forward_3d.z
	)


	if forward_2d.length() > 0.001:

		marker.rotation = (
			forward_2d.angle()
			+ PI / 2.0
		)


# =====================================================
# SHIP MARKER CLICKED
# =====================================================

func ship_marker_clicked(
	ship: Node3D
) -> void:

	if selected_ship == ship:

		deselect_ship()

		return


	if active_routes.has(ship):

		print(
			"Ship already has a route."
		)


	if selected_ship != null:

		deselect_ship()


	selected_ship = ship


	var marker = (
		ship_markers_map[ship]
	)


	if marker.has_method(
		"set_selected"
	):

		marker.set_selected(true)


	if ship.has_method(
		"set_radar_selected"
	):

		ship.set_radar_selected(true)


	update_route_visual()


	self.visible = false


	Input.set_mouse_mode(
		Input.MOUSE_MODE_CAPTURED
	)


	var lighthouse = (
		get_tree().get_first_node_in_group(
			"lighthouse_view"
		)
	)


	if lighthouse and lighthouse.has_method(
		"aim_at_ship"
	):

		lighthouse.aim_at_ship(ship)

	else:

		ViewManager.return_to_player()


		var player = (
			get_tree()
			.get_root()
			.find_child(
				"player",
				true,
				false
			)
		)


		if player and player.has_method(
			"capture_mouse"
		):

			player.capture_mouse()


# =====================================================
# VIEW SHIP
# =====================================================

func view_ship(
	ship: Node3D
) -> void:

	self.visible = false


	Input.set_mouse_mode(
		Input.MOUSE_MODE_CAPTURED
	)


	var lighthouse = (
		get_tree().get_first_node_in_group(
			"lighthouse_view"
		)
	)


	if lighthouse and lighthouse.has_method(
		"aim_at_ship"
	):

		lighthouse.aim_at_ship(ship)

	else:

		ViewManager.return_to_player()


		var player = (
			get_tree()
			.get_root()
			.find_child(
				"player",
				true,
				false
			)
		)


		if player and player.has_method(
			"capture_mouse"
		):

			player.capture_mouse()


# =====================================================
# START DRAWING ROUTE
# =====================================================

func route_ship(
	ship: Node3D
) -> void:

	if selected_ship == ship:
		return


	if active_routes.has(ship):
		return


	if selected_ship != null:

		deselect_ship()


	selected_ship = ship


	var marker = (
		ship_markers_map[ship]
	)


	if marker.has_method(
		"set_selected"
	):

		marker.set_selected(true)


	if marker.has_method(
		"set_marker_color"
	):

		marker.set_marker_color(
			Color(
				1.0,
				0.95,
				0.2
			)
		)


	if ship.has_method(
		"set_radar_selected"
	):

		ship.set_radar_selected(true)


	update_route_visual()


# =====================================================
# DESELECT SHIP
# =====================================================

func deselect_ship() -> void:

	if selected_ship != null:

		if ship_markers_map.has(
			selected_ship
		):

			var marker = (
				ship_markers_map[
					selected_ship
				]
			)


			if marker.has_method(
				"set_selected"
			):

				marker.set_selected(false)


			if marker.has_method(
				"set_marker_color"
			):

				marker.set_marker_color(
					Color(
						0.0,
						0.4,
						1.0
					)
				)


		if not active_routes.has(
			selected_ship
		):

			if selected_ship.has_method(
				"resume_normal_movement"
			):

				selected_ship.resume_normal_movement()


	selected_ship = null


	current_route_points.clear()


	update_route_visual()


# =====================================================
# UPDATE ROUTE VISUAL
# =====================================================

func update_route_visual() -> void:

	var routes_to_draw: Array = []


	# Existing routes
	for ship in active_routes:

		if not is_instance_valid(ship):
			continue


		routes_to_draw.append(
			active_routes[ship]
		)


	# Route currently being drawn
	if selected_ship != null:

		if not active_routes.has(
			selected_ship
		):

			if not current_route_points.is_empty():

				if ship_markers_map.has(
					selected_ship
				):

					var marker = (
						ship_markers_map[
							selected_ship
						]
					)


					var marker_global_center = (
						marker
						.get_global_transform_with_canvas()
						* (
							marker.size / 2.0
						)
					)


					var ship_center = (
						route_drawer
						.get_global_transform_with_canvas()
						.affine_inverse()
						* marker_global_center
					)


					var drawer_points: Array[Vector2] = []


					for point in current_route_points:

						var global_point = (
							get_global_transform_with_canvas()
							* point
						)


						var drawer_point = (
							route_drawer
							.get_global_transform_with_canvas()
							.affine_inverse()
							* global_point
						)


						drawer_points.append(
							drawer_point
						)


					routes_to_draw.append({

						"start":
							ship_center,

						"points":
							drawer_points

					})


	route_drawer.set_routes(
		routes_to_draw
	)


# =====================================================
# MAP INPUT
# =====================================================

func _input(
	event: InputEvent
) -> void:

	if selected_ship == null:
		return


	if active_routes.has(
		selected_ship
	):

		return


	if event is InputEventMouseButton:

		if (
			event.button_index
			== MOUSE_BUTTON_LEFT
			and event.pressed
		):

			var click_position = (
				event.position
			)


			# Double click finishes route
			if event.double_click:

				if current_route_points.is_empty():

					current_route_points.append(
						click_position
					)

				elif current_route_points[
					-1
				].distance_to(
					click_position
				) > 10.0:

					current_route_points.append(
						click_position
					)


				finish_route()


				get_viewport().set_input_as_handled()

				return


			# Maximum points
			if current_route_points.size() >= MAX_ROUTE_POINTS:
				return


			current_route_points.append(
				click_position
			)


			update_route_visual()


			get_viewport().set_input_as_handled()


# =====================================================
# FINISH ROUTE
# =====================================================

func finish_route() -> void:

	if selected_ship == null:
		return


	if current_route_points.is_empty():
		return


	if active_routes.has(selected_ship):
		return


	var marker = (
		ship_markers_map[
			selected_ship
		]
	)


	var marker_global_center = (
		marker
		.get_global_transform_with_canvas()
		* (
			marker.size / 2.0
		)
	)


	var ship_center = (
		route_drawer
		.get_global_transform_with_canvas()
		.affine_inverse()
		* marker_global_center
	)


	var final_points: Array[Vector2] = []


	for point in current_route_points:

		final_points.append(point)


	active_routes[selected_ship] = {

		"start":
			ship_center,

		"points":
			final_points

	}


	var ship_to_start = (
		selected_ship
	)


	if marker.has_method(
		"set_marker_color"
	):

		marker.set_marker_color(
			Color(
				0.0,
				0.4,
				1.0
			)
		)


	deselect_ship()


	start_ship_route(
		ship_to_start
	)


	update_route_visual()


# =====================================================
# SHIP ROUTE COMPLETED
# =====================================================

func ship_route_completed(
	ship: Node3D
) -> void:

	if not active_routes.has(ship):
		return


	active_routes.erase(ship)


	if selected_ship == ship:

		var marker = (
			ship_markers_map[ship]
		)


		if marker.has_method(
			"set_selected"
		):

			marker.set_selected(false)


		if marker.has_method(
			"set_marker_color"
		):

			marker.set_marker_color(
				Color(
					0.0,
					0.4,
					1.0
				)
			)


		if ship.has_method(
			"resume_normal_movement"
		):

			ship.resume_normal_movement()


		selected_ship = null


	update_route_visual()


# =====================================================
# START SHIP ROUTE
# =====================================================

func start_ship_route(
	ship: Node3D
) -> void:

	if not active_routes.has(ship):
		return


	var route = (
		active_routes[ship]
	)


	var radar_points: Array = (
		route["points"]
	)


	var world_points: Array[Vector3] = []


	# =================================================
	# IMPORTANT HEIGHT FIX
	# =================================================
	#
	# Store the ship's current Y position BEFORE
	# converting radar points to world positions.
	#
	# The spawner has already placed the ship at its
	# correct height, e.g.:
	#
	# Rowboat  = Y + 10.0
	# Sailboat = Y + 10.0
	# Cruise   = Y + 10.5
	#
	# We preserve that height for every route point.
	# =================================================

	var ship_height: float = ship.global_position.y


	for radar_point in radar_points:

		world_points.append(
			radar_to_world(
				radar_point,
				ship_height
			)
		)


	if ship.has_method(
		"start_route"
	):

		ship.start_route(
			world_points
		)


# =====================================================
# RADAR POSITION -> WORLD POSITION
# =====================================================

func radar_to_world(
	radar_position: Vector2,
	height: float
) -> Vector3:

	var center = (
		get_radar_center()
	)


	var offset = (
		radar_position
		- center
	)


	var normalized_offset = (
		offset
		/ radar_radius
	)


	return Vector3(

		normalized_offset.x
		* radar_range,

		# IMPORTANT:
		# Previously this was 0.0.
		# Now it preserves the ship's height.
		height,

		-normalized_offset.y
		* radar_range

	)


# =====================================================
# UPDATE ROUTE PROGRESS
# =====================================================

func update_ship_route_progress(
	ship: Node3D,
	_remaining_points_count: int
) -> void:

	if not active_routes.has(ship):
		return


	var route = (
		active_routes[ship]
	)


	var points_array: Array = (
		route["points"]
	)


	if not points_array.is_empty():

		points_array.pop_front()


		if ship_markers_map.has(ship):

			var marker = (
				ship_markers_map[ship]
			)


			var marker_global_center = (
				marker
				.get_global_transform_with_canvas()
				* (
					marker.size / 2.0
				)
			)


			route["start"] = (

				route_drawer
				.get_global_transform_with_canvas()
				.affine_inverse()
				* marker_global_center

			)


		update_route_visual()


# =====================================================
# MID DESTINATION DETECTION
# =====================================================

func check_ship_zones(
	ship: Node3D
) -> void:

	if not "visited_locations" in ship:
		return


	if "has_crashed" in ship:

		if ship.has_crashed:
			return


	var zone_nodes = (
		get_tree().get_nodes_in_group(
			"world_danger_zone"
		)
	)


	for zone_node in zone_nodes:

		var zone_name = (
			zone_node.name
		)


		var zone_radius = (
			zone_node.scale.x
		)


		var ship_pos_2d = Vector2(
			ship.global_position.x,
			ship.global_position.z
		)


		var zone_pos_2d = Vector2(
			zone_node.global_position.x,
			zone_node.global_position.z
		)


		if ship_pos_2d.distance_to(
			zone_pos_2d
		) <= zone_radius:

			if not ship.visited_locations.has(
				zone_name
			):

				var is_required = (
					ship.mandatory_waypoints.has(
						zone_name
					)
				)


				var is_flag_option = (
					ship.valid_flag_options.has(
						zone_name
					)
				)


				# ---------------------------------
				# CORRECT MID DESTINATION
				# ---------------------------------

				if (
					is_required
					or is_flag_option
				):

					ship.visited_locations.append(
						zone_name
					)


					print(
						"CORRECT MID-POINT: ",
						ship.name,
						" reached ",
						zone_name
					)


				# ---------------------------------
				# WRONG MID DESTINATION
				# SHIP CONTINUES MOVING
				# ---------------------------------

				else:

					print(
						"WRONG MID-POINT: ",
						ship.name,
						" entered ",
						zone_name,
						" - continuing route."
					)


					ship.visited_locations.append(
						zone_name
					)


# =====================================================
# FINAL DESTINATION DETECTION
# =====================================================

func check_final_destinations(
	ship: Node3D
) -> void:

	if not "visited_locations" in ship:
		return


	if "has_crashed" in ship:

		if ship.has_crashed:
			return


	var destination_nodes = (
		get_tree().get_nodes_in_group(
			"final_destination"
		)
	)


	for dest_node in destination_nodes:

		var dest_name = (
			dest_node.name
		)


		var dest_radius = (
			dest_node.scale.x / 2.0
		)


		var ship_pos_2d = Vector2(
			ship.global_position.x,
			ship.global_position.z
		)


		var dest_pos_2d = Vector2(
			dest_node.global_position.x,
			dest_node.global_position.z
		)


		if ship_pos_2d.distance_to(
			dest_pos_2d
		) <= dest_radius:

			if not ship.visited_locations.has(
				dest_name
			):

				ship.visited_locations.append(
					dest_name
				)


				# ---------------------------------
				# CORRECT PORT
				# ---------------------------------

				if (
					dest_name
					== ship.target_final_destination
				):

					var passed_grading = (
						ship.grade_voyage(
							dest_name
						)
					)


					if passed_grading:

						print(
							"SUCCESS: ",
							ship.name,
							" completed voyage perfectly!"
						)


						ships_reached_final_destination += 1


						destroy_ship_and_marker(
							ship,
							Color.GREEN
						)


					else:

						print(
							"FAILED: ",
							ship.name,
							" reached correct port "
							+ "but missed requirements!"
						)


						if ship.has_method(
							"trigger_failure_feedback"
						):

							ship.trigger_failure_feedback()


						destroy_ship_and_marker(
							ship,
							Color.RED
						)


				# ---------------------------------
				# WRONG PORT
				# ---------------------------------

				else:

					print(
						"WRONG PORT: ",
						ship.name,
						" arrived at ",
						dest_name,
						" but needed ",
						ship.target_final_destination
					)


					if ship.has_method(
						"trigger_failure_feedback"
					):

						ship.trigger_failure_feedback()


					destroy_ship_and_marker(
						ship,
						Color.RED
					)


				return


# =====================================================
# DANGER ZONE DETECTION
# =====================================================

func check_danger_zones(
	ship: Node3D
) -> void:

	if not ship.has_method(
		"enter_danger_zone"
	):

		return


	var danger_zone_nodes = (
		get_tree().get_nodes_in_group(
			"danger_zone"
		)
	)


	for zone_node in danger_zone_nodes:

		var zone_name = (
			zone_node.name
		)


		var zone_radius = (
			zone_node.scale.x
		)


		var ship_pos_2d = Vector2(
			ship.global_position.x,
			ship.global_position.z
		)


		var zone_pos_2d = Vector2(
			zone_node.global_position.x,
			zone_node.global_position.z
		)


		var distance = (
			ship_pos_2d.distance_to(
				zone_pos_2d
			)
		)


		if distance <= zone_radius:

			ship.enter_danger_zone(
				zone_name
			)

		else:

			if ship.has_method(
				"exit_danger_zone"
			):

				ship.exit_danger_zone(
					zone_name
				)


# =====================================================
# LIGHTHOUSE COLLISION
# =====================================================

func check_lighthouse_collision(
	ship: Node3D
) -> void:

	if not is_instance_valid(ship):
		return


	if "has_crashed" in ship:

		if ship.has_crashed:
			return


	var lighthouse_nodes = (
		get_tree().get_nodes_in_group(
			"lighthouse"
		)
	)


	for lighthouse in lighthouse_nodes:

		if not is_instance_valid(lighthouse):
			continue


		var lighthouse_radius = (
			lighthouse.scale.x
		)


		var ship_pos_2d = Vector2(
			ship.global_position.x,
			ship.global_position.z
		)


		var lighthouse_pos_2d = Vector2(
			lighthouse.global_position.x,
			lighthouse.global_position.z
		)


		if ship_pos_2d.distance_to(
			lighthouse_pos_2d
		) <= lighthouse_radius:

			print(
				"LIGHTHOUSE HIT: ",
				ship.name
			)


			# Apply score penalty
			var score_manager = (
				get_tree()
				.get_first_node_in_group(
					"score_manager"
				)
			)


			if score_manager:

				score_manager.add_points(
					-20
				)


			# Stop ship
			if "has_crashed" in ship:

				ship.has_crashed = true


			if "path_points" in ship:

				ship.path_points.clear()


			if "following_route" in ship:

				ship.following_route = false


			if "radar_selected" in ship:

				ship.radar_selected = false


			if ship.has_method(
				"trigger_failure_feedback"
			):

				ship.trigger_failure_feedback()


			destroy_ship_and_marker(
				ship,
				Color.RED
			)


			return


# =====================================================
# CLEANUP / DESPAWN LOGIC
# =====================================================

func destroy_ship_and_marker(
	ship: Node3D,
	marker_color: Color
) -> void:
	if not is_instance_valid(ship):
		return

	# Only count as a failed/crashed despawn if the marker is RED
	if marker_color == Color.RED:
		ships_despawned += 1

	if "has_crashed" in ship:
		ship.has_crashed = true

	if active_routes.has(ship):
		active_routes.erase(ship)
		update_route_visual()

	if selected_ship == ship:
		deselect_ship()

	if ship_markers_map.has(ship):

		var marker = (
			ship_markers_map[ship]
		)


		if is_instance_valid(marker):
			marker.modulate = marker_color

	await get_tree().create_timer(1.5).timeout

	if is_instance_valid(ship):

		if ship_markers_map.has(ship):

			var m = (
				ship_markers_map[ship]
			)


			if is_instance_valid(m):
				m.queue_free()
			ship_markers_map.erase(ship)

		ship.queue_free()


		ships_despawned += 1


# =====================================================
# RADAR CENTER
# =====================================================

func get_radar_center() -> Vector2:

	return (
		radar_center.position
		+ radar_center.size / 2.0
	)


# =====================================================
# CLOSE RADAR
# =====================================================

func close_radar() -> void:

	if not visible:
		return


	visible = false


	deselect_ship()


	ViewManager.return_to_player()


	var player = (
		get_tree()
		.get_root()
		.find_child(
			"player",
			true,
			false
		)
	)


	if player and player.has_method(
		"capture_mouse"
	):

		player.capture_mouse()

	else:

		Input.set_mouse_mode(
			Input.MOUSE_MODE_CAPTURED
	)
