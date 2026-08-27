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

# Route currently being drawn
var current_route_points: Array[Vector2] = []

# Routes currently being executed by ships
var active_routes: Dictionary = {}

const MAX_ROUTE_POINTS := 3


# =====================================================
# READY
# =====================================================
func _ready() -> void:
	# Allow ships to find the radar
	if not is_in_group("radar_ui"):
		add_to_group("radar_ui")

	# Radius of the circular radar
	radar_radius = min(size.x, size.y) * radar_radius_ratio

	# Put lighthouse marker exactly at radar center
	radar_center.position = (
		size / 2.0
		- radar_center.size / 2.0
	)


# =====================================================
# CREATE SHIP MARKER
# =====================================================
func create_marker_for_ship(ship: Node3D) -> Control:
	var marker = marker_scene.instantiate()

	ship_markers.add_child(marker)
	ship_markers_map[ship] = marker

	# Give the marker a reference to the actual ship
	if marker.has_method("setup"):
		marker.setup(ship)

	# Listen for this ship finishing its route
	if ship.has_signal("route_completed"):
		if not ship.route_completed.is_connected(ship_route_completed):
			ship.route_completed.connect(ship_route_completed)

	return marker


# =====================================================
# PROCESS
# =====================================================
func _process(_delta: float) -> void:

	# Clean up deleted ships
	for tracked_ship in ship_markers_map.keys():
		if not is_instance_valid(tracked_ship):

			if is_instance_valid(ship_markers_map[tracked_ship]):
				ship_markers_map[tracked_ship].queue_free()

			ship_markers_map.erase(tracked_ship)
			active_routes.erase(tracked_ship)

			if selected_ship == tracked_ship:
				selected_ship = null


	var ships = get_tree().get_nodes_in_group("ship")

	for ship in ships:
		if not is_instance_valid(ship):
			continue

		if not ship_markers_map.has(ship):
			create_marker_for_ship(ship)

		update_ship_marker(ship)

		# Check mid destinations
		check_ship_zones(ship)

		# Check final destinations
		check_final_destinations(ship)


# =====================================================
# UPDATE SHIP MARKER
# =====================================================
func update_ship_marker(ship: Node3D) -> void:
	var marker = ship_markers_map[ship]

	# Ship position in world
	var relative_position = ship.global_position

	var radar_vector = Vector2(
		relative_position.x,
		-relative_position.z
	)

	var distance = radar_vector.length()

	# Outside radar range
	if distance > radar_range:
		marker.visible = false
		return
	else:
		marker.visible = true

	# Position inside radar
	var normalized_distance = distance / radar_range

	var radar_position = (
		radar_vector.normalized()
		* normalized_distance
		* radar_radius
	)

	# Final marker position
	var radar_center_pos = get_radar_center()

	marker.position = (
		radar_center_pos
		+ radar_position
		- marker.size / 2.0
	)

	# Ship direction
	var forward_3d = -ship.global_transform.basis.z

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
func ship_marker_clicked(ship: Node3D) -> void:
	print("SHIP MARKER CLICKED FOR: ", ship.name)

	# Click selected ship again
	if selected_ship == ship:
		deselect_ship()
		return

	# Ship already has a route
	if active_routes.has(ship):
		print("Ship already has a route.")

	# Deselect previous ship
	if selected_ship != null:
		deselect_ship()

	# Select new ship
	selected_ship = ship

	var marker = ship_markers_map[ship]

	if marker.has_method("set_selected"):
		marker.set_selected(true)

	# Stop actual 3D ship
	if ship.has_method("set_radar_selected"):
		ship.set_radar_selected(true)

	print("SELECTED SHIP: ", ship.name)

	update_route_visual()

	# Close radar
	self.visible = false

	# Lock mouse
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# Telescope view
	var lighthouse = get_tree().get_first_node_in_group("lighthouse_view")

	if lighthouse and lighthouse.has_method("aim_at_ship"):
		lighthouse.aim_at_ship(ship)
	else:
		push_warning("lighthouse_view group node not found -- returning control to player instead of freezing.")

		ViewManager.return_to_player()

		var player = get_tree().get_root().find_child("player", true, false)

		if player and player.has_method("capture_mouse"):
			player.capture_mouse()


# =====================================================
# LEFT CLICK: LOOK THROUGH TELESCOPE
# =====================================================
func view_ship(ship: Node3D) -> void:
	print("Radar caught Left Click: Switching to Telescope for ", ship.name)

	self.visible = false

	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	var lighthouse = get_tree().get_first_node_in_group("lighthouse_view")

	if lighthouse and lighthouse.has_method("aim_at_ship"):
		lighthouse.aim_at_ship(ship)
	else:
		push_warning("lighthouse_view group node not found -- returning control to player.")

		ViewManager.return_to_player()

		var player = get_tree().get_root().find_child("player", true, false)

		if player and player.has_method("capture_mouse"):
			player.capture_mouse()


# =====================================================
# RIGHT CLICK: START DRAWING ROUTE
# =====================================================
func route_ship(ship: Node3D) -> void:
	print("Radar caught Right Click: Routing mode for ", ship.name)

	if selected_ship == ship:
		return

	if active_routes.has(ship):
		print("Ship already has a route.")
		return

	if selected_ship != null:
		deselect_ship()

	selected_ship = ship

	var marker = ship_markers_map[ship]

	if marker.has_method("set_selected"):
		marker.set_selected(true)

	# Set marker color to YELLOW while drawing route
	if marker.has_method("set_marker_color"):
		marker.set_marker_color(Color(1.0, 0.95, 0.2))

	if ship.has_method("set_radar_selected"):
		ship.set_radar_selected(true)

	print("SELECTED FOR ROUTING: ", ship.name)

	update_route_visual()


# =====================================================
# DESELECT SHIP
# =====================================================
func deselect_ship() -> void:
	if selected_ship != null:

		if ship_markers_map.has(selected_ship):
			var marker = ship_markers_map[selected_ship]

			if marker.has_method("set_selected"):
				marker.set_selected(false)

			# Reset marker color back to BLUE
			if marker.has_method("set_marker_color"):
				marker.set_marker_color(Color(0.0, 0.4, 1.0))

		# Resume normal movement if ship has no active route
		if not active_routes.has(selected_ship):
			if selected_ship.has_method("resume_normal_movement"):
				selected_ship.resume_normal_movement()

	selected_ship = null

	# Clear unfinished route
	current_route_points.clear()

	update_route_visual()


# =====================================================
# UPDATE ROUTE VISUAL
# =====================================================
func update_route_visual() -> void:
	var routes_to_draw: Array = []

	# Draw all active routes
	for ship in active_routes:
		if not is_instance_valid(ship):
			continue

		var route = active_routes[ship]
		routes_to_draw.append(route)

	# Draw route currently being created
	if selected_ship != null:
		if not active_routes.has(selected_ship):
			if not current_route_points.is_empty():

				if ship_markers_map.has(selected_ship):
					var marker = ship_markers_map[selected_ship]

					var marker_global_center = (
						marker.get_global_transform_with_canvas()
						* (marker.size / 2.0)
					)

					var ship_center = (
						route_drawer.get_global_transform_with_canvas().affine_inverse()
						* marker_global_center
					)

					var drawer_points: Array[Vector2] = []

					for point in current_route_points:

						var global_point = (
							get_global_transform_with_canvas()
							* point
						)

						var drawer_point = (
							route_drawer.get_global_transform_with_canvas().affine_inverse()
							* global_point
						)

						drawer_points.append(drawer_point)

					routes_to_draw.append({
						"start": ship_center,
						"points": drawer_points
					})

	route_drawer.set_routes(routes_to_draw)


# =====================================================
# MAP INPUT
# =====================================================
func _input(event: InputEvent) -> void:
	if selected_ship == null:
		return

	if active_routes.has(selected_ship):
		return

	if event is InputEventMouseButton:

		if event.button_index != MOUSE_BUTTON_LEFT:
			return

		if not event.pressed:
			return

		var click_position = event.position

		print("MAP CLICKED SUCCESSFULLY AT: ", click_position)

		# Double click = finish route
		if event.double_click:

			if current_route_points.is_empty():
				current_route_points.append(click_position)

			elif current_route_points[-1].distance_to(click_position) > 10.0:
				current_route_points.append(click_position)

			finish_route()

			get_viewport().set_input_as_handled()
			return

		# Normal click
		if current_route_points.size() >= MAX_ROUTE_POINTS:
			return

		current_route_points.append(click_position)

		update_route_visual()

		get_viewport().set_input_as_handled()


# =====================================================
# CHECK IF POINT IS INSIDE RADAR
# =====================================================
func is_inside_radar(point: Vector2) -> bool:
	var center = get_radar_center()

	return point.distance_to(center) <= radar_radius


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

	var marker = ship_markers_map[selected_ship]

	var marker_global_center = (
		marker.get_global_transform_with_canvas()
		* (marker.size / 2.0)
	)

	var ship_center = (
		route_drawer.get_global_transform_with_canvas().affine_inverse()
		* marker_global_center
	)

	var final_points: Array[Vector2] = []

	for point in current_route_points:
		final_points.append(point)

	active_routes[selected_ship] = {
		"start": ship_center,
		"points": final_points
	}

	print("ROUTE FIXED FOR: ", selected_ship.name)

	var ship_to_start = selected_ship

	# Reset marker color back to BLUE when route is finalized
	if marker.has_method("set_marker_color"):
		marker.set_marker_color(Color(0.0, 0.4, 1.0))

	deselect_ship()

	start_ship_route(ship_to_start)

	update_route_visual()


# =====================================================
# SHIP ROUTE COMPLETED
# =====================================================
func ship_route_completed(ship: Node3D) -> void:
	if not active_routes.has(ship):
		return

	print("ROUTE COMPLETED: ", ship.name)

	active_routes.erase(ship)

	if selected_ship == ship:

		var marker = ship_markers_map[ship]

		if marker.has_method("set_selected"):
			marker.set_selected(false)

		if marker.has_method("set_marker_color"):
			marker.set_marker_color(Color(0.0, 0.4, 1.0))

		if ship.has_method("resume_normal_movement"):
			ship.resume_normal_movement()

		selected_ship = null

	update_route_visual()


# =====================================================
# START SHIP ROUTE
# =====================================================
func start_ship_route(ship: Node3D) -> void:
	if not active_routes.has(ship):
		return

	var route = active_routes[ship]

	var radar_points: Array = route["points"]
	var world_points: Array[Vector3] = []

	for radar_point in radar_points:

		var world_point = radar_to_world(radar_point)

		world_points.append(world_point)

		print(
			"Radar point: ",
			radar_point,
			" → World point: ",
			world_point
		)

	if ship.has_method("start_route"):
		ship.start_route(world_points)


# =====================================================
# RADAR POSITION -> WORLD POSITION
# =====================================================
func radar_to_world(radar_position: Vector2) -> Vector3:
	var center = get_radar_center()

	var offset = radar_position - center

	var normalized_offset = offset / radar_radius

	var world_x = normalized_offset.x * radar_range
	var world_z = -normalized_offset.y * radar_range

	return Vector3(
		world_x,
		0.0,
		world_z
	)


# =====================================================
# UPDATE ROUTE PROGRESS
# =====================================================
func update_ship_route_progress(
	ship: Node3D,
	remaining_points_count: int
) -> void:

	if not active_routes.has(ship):
		return

	var route = active_routes[ship]

	var points_array: Array = route["points"]

	if not points_array.is_empty():

		points_array.pop_front()

		# Update start position to ship's live marker position
		if ship_markers_map.has(ship):

			var marker = ship_markers_map[ship]

			var marker_global_center = (
				marker.get_global_transform_with_canvas()
				* (marker.size / 2.0)
			)

			var ship_center = (
				route_drawer.get_global_transform_with_canvas().affine_inverse()
				* marker_global_center
			)

			route["start"] = ship_center

		update_route_visual()


# =====================================================
# ESCAPE INPUT
# =====================================================
func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):

		visible = false

		ViewManager.return_to_player()

		var player = get_tree().get_root().find_child(
			"player",
			true,
			false
		)

		if player and player.has_method("capture_mouse"):
			player.capture_mouse()
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

		get_viewport().set_input_as_handled()


# =====================================================
# MID DESTINATION DETECTION
# Sea Gates + Refuelling Dock
# NOTE: They are in the "world_danger_zone" group,
# but they are NOT treated as danger here.
# =====================================================
func check_ship_zones(ship: Node3D) -> void:
	if not "visited_locations" in ship:
		return

	var zone_nodes = get_tree().get_nodes_in_group(
		"world_danger_zone"
	)

	for zone_node in zone_nodes:

		var zone_name = zone_node.name
		var zone_center = zone_node.global_position

		# Read radius from editor scale
		var zone_radius = zone_node.scale.x

		var ship_pos_2d = Vector2(
			ship.global_position.x,
			ship.global_position.z
		)

		var zone_pos_2d = Vector2(
			zone_center.x,
			zone_center.z
		)

		var distance = ship_pos_2d.distance_to(zone_pos_2d)

		# Ship entered mid destination
		if distance <= zone_radius:

			if not ship.visited_locations.has(zone_name):

				ship.visited_locations.append(zone_name)

				print("================================")
				print("MID DESTINATION REACHED!")
				print("SHIP: ", ship.name)
				print("DESTINATION: ", zone_name)
				print("VISITED: ", ship.visited_locations)
				print("================================")


# =====================================================
# FINAL DESTINATION DETECTION
# =====================================================
func check_final_destinations(ship: Node3D) -> void:
	if not "visited_locations" in ship:
		return

	var destination_nodes = get_tree().get_nodes_in_group(
		"final_destination"
	)

	for dest_node in destination_nodes:

		var dest_name = dest_node.name
		var dest_center = dest_node.global_position

		# Read radius from editor scale
		var dest_radius = dest_node.scale.x / 2.0

		var ship_pos_2d = Vector2(
			ship.global_position.x,
			ship.global_position.z
		)

		var dest_pos_2d = Vector2(
			dest_center.x,
			dest_center.z
		)

		var distance = ship_pos_2d.distance_to(dest_pos_2d)

		# Ship entered final destination
		if distance <= dest_radius:

			if not ship.visited_locations.has(dest_name):

				ship.visited_locations.append(dest_name)

				print("************")
				print("FINAL DESTINATION REACHED!")
				print("SHIP: ", ship.name)
				print("DESTINATION: ", dest_name)
				print("VISITED: ", ship.visited_locations)
				print("************")

				# Grade the ship and potentially award points
				if ship.has_method("grade_voyage"):
					ship.grade_voyage(dest_name)


# =====================================================
# RADAR CENTER
# =====================================================
func get_radar_center() -> Vector2:
	return radar_center.position + radar_center.size / 2.0


# =====================================================
# CLOSE RADAR
# =====================================================
func close_radar() -> void:
	if not visible:
		return

	visible = false

	deselect_ship()

	ViewManager.return_to_player()

	var player = get_tree().get_root().find_child(
		"player",
		true,
		false
	)

	if player and player.has_method("capture_mouse"):
		player.capture_mouse()
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
