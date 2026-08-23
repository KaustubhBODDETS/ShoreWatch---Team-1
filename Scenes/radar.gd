extends Control

@export var radar_range: float = 200.0
@export var marker_scene: PackedScene
@export var radar_radius_ratio: float = 0.385

@onready var ship_markers: Control = $ShipMarkers
@onready var radar_center: ColorRect = $RadarCenter
@onready var route_drawer: Control = $RouteDrawer

var radar_radius: float
var ship_markers_map: Dictionary = {}

var selected_ship: Node3D = null

# Route currently being drawn.
var current_route_points: Array[Vector2] = []

# Routes currently being executed by ships.
var active_routes: Dictionary = {}

const MAX_ROUTE_POINTS := 3


func _ready() -> void:

	# Radius of the circular radar
	radar_radius = min(size.x, size.y) * radar_radius_ratio

	# Put lighthouse marker exactly at radar center
	radar_center.position = (
		size / 2.0
		- radar_center.size / 2.0
	)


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

			ship.route_completed.connect(
				ship_route_completed
			)

	return marker


func _process(_delta: float) -> void:

	var ships = get_tree().get_nodes_in_group("ship")

	for ship in ships:

		if not is_instance_valid(ship):
			continue

		if not ship_markers_map.has(ship):
			create_marker_for_ship(ship)

		update_ship_marker(ship)


func update_ship_marker(ship: Node3D) -> void:

	var marker = ship_markers_map[ship]

	# =========================================
	# SHIP POSITION IN WORLD
	# =========================================

	var relative_position = ship.global_position

	var radar_vector = Vector2(
		relative_position.x,
		-relative_position.z
	)

	var distance = radar_vector.length()


	# =========================================
	# SHIP OUTSIDE RADAR RANGE
	# =========================================

	if distance > radar_range:

		marker.visible = false

		return

	else:

		marker.visible = true


	# =========================================
	# POSITION INSIDE RADAR
	# =========================================

	var normalized_distance = distance / radar_range

	var radar_position = (
		radar_vector.normalized()
		* normalized_distance
		* radar_radius
	)


	# =========================================
	# FINAL MARKER POSITION
	# =========================================

	var radar_center = get_radar_center()

	marker.position = (
		radar_center
		+ radar_position
		- marker.size / 2.0
	)


	# =========================================
	# SHIP DIRECTION
	# =========================================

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
		
func ship_marker_clicked(ship: Node3D) -> void:
	print("SHIP MARKER CLICKED FOR: ", ship.name)

	# [ ... KEEP YOUR EXISTING SELECTION CODE HERE ... ]
	# (The stuff handling selected_ship = ship and update_route_visual())

	# =========================================
	# JUMP TO 3D SHIP VIEW
	# =========================================
	
	# 1. Close the radar UI screen
	self.visible = false
	
	# 2. Lock the mouse cursor back to the game window 
	# (Assuming your orbit camera lets you move the mouse to look around)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	
	# 3. Find the Orbit Pivot we just grouped and activate it
	var orbit = get_tree().get_first_node_in_group("boat_orbit")
	if orbit and orbit.has_method("activate"):
		# We pass the exact 'ship' you clicked straight to the camera!
		orbit.activate(ship)
	
func deselect_ship() -> void:

	if selected_ship != null:

		if ship_markers_map.has(selected_ship):

			var marker = ship_markers_map[selected_ship]

			marker.set_selected(false)


		# Resume normal movement if the ship
		# does not already have an active route.
		if not active_routes.has(selected_ship):

			if selected_ship.has_method("resume_normal_movement"):

				selected_ship.resume_normal_movement()


	selected_ship = null

	# Clear ONLY the unfinished route.
	current_route_points.clear()

	update_route_visual()


func update_route_visual() -> void:

	var routes_to_draw: Array = []


	# =====================================================
	# 1. DRAW ALL ACTIVE ROUTES
	# =====================================================

	for ship in active_routes:

		if not is_instance_valid(ship):
			continue

		var route = active_routes[ship]

		routes_to_draw.append(route)


	# =====================================================
	# 2. DRAW THE ROUTE CURRENTLY BEING CREATED
	# =====================================================

	if selected_ship != null:

		if not active_routes.has(selected_ship):

			if not current_route_points.is_empty():

				if ship_markers_map.has(selected_ship):

					var marker = ship_markers_map[selected_ship]

					# Actual center of marker in global canvas coordinates.
					var marker_global_center = (
						marker.get_global_transform_with_canvas()
						* (marker.size / 2.0)
					)

					# Convert to RouteDrawer coordinates.
					var ship_center = (
						route_drawer.get_global_transform_with_canvas().affine_inverse()
						* marker_global_center
					)

					# Convert temporary route points from Radar coordinates
					# to RouteDrawer coordinates.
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


	# =====================================================
	# 3. GIVE EVERYTHING TO ROUTE DRAWER
	# =====================================================

	route_drawer.set_routes(routes_to_draw)


func _gui_input(event: InputEvent) -> void:

	if selected_ship == null:
		return

	# Safety check.
	if active_routes.has(selected_ship):
		return

	if event is InputEventMouseButton:

		if event.button_index != MOUSE_BUTTON_LEFT:
			return

		if not event.pressed:
			return

		var click_position = event.position

		if not is_inside_radar(click_position):
			return


		# -------------------------------
		# DOUBLE CLICK = FINISH ROUTE
		# -------------------------------

		if event.double_click:

			# The first click of the double click
			# has already added this point.
			#
			# Don't add it twice.

			if current_route_points.is_empty():

				current_route_points.append(click_position)

			elif current_route_points[-1].distance_to(click_position) > 10.0:

				current_route_points.append(click_position)

			finish_route()

			return


		# -------------------------------
		# NORMAL CLICK
		# -------------------------------

		if current_route_points.size() >= MAX_ROUTE_POINTS:
			return

		current_route_points.append(click_position)

		update_route_visual()
		
		
func is_inside_radar(point: Vector2) -> bool:

	var center = get_radar_center()

	return point.distance_to(center) <= radar_radius
	
	
func finish_route() -> void:

	if selected_ship == null:
		return

	if current_route_points.is_empty():
		return

	# Ship cannot have another active route.
	if active_routes.has(selected_ship):
		return


	var marker = ship_markers_map[selected_ship]

	# Get the actual center of the marker in global canvas coordinates.
	var marker_global_center = (
		marker.get_global_transform_with_canvas()
		* (marker.size / 2.0)
	)

	# Convert that position into RouteDrawer's local coordinates.
	var ship_center = (
		route_drawer.get_global_transform_with_canvas().affine_inverse()
		* marker_global_center
	)


	# Make a COPY of the points.
	var final_points: Array[Vector2] = []

	for point in current_route_points:
		final_points.append(point)


	# =====================================================
	# STORE THE ROUTE PERMANENTLY WHILE IT IS ACTIVE
	# =====================================================

	active_routes[selected_ship] = {
		"start": ship_center,
		"points": final_points
	}


	print("ROUTE FIXED FOR: ", selected_ship.name)


	# =====================================================
	# CLEAR ONLY THE TEMPORARY DRAWING
	# =====================================================

	current_route_points.clear()


	# =====================================================
	# START THE SHIP
	# =====================================================

	start_ship_route(selected_ship)


	# =====================================================
	# REDRAW ALL ROUTES
	# =====================================================

	update_route_visual()
	
	
func ship_route_completed(ship: Node3D) -> void:

	if not active_routes.has(ship):
		return

	print("ROUTE COMPLETED: ", ship.name)


	# Remove its route from the radar.
	active_routes.erase(ship)


	# If this was the selected ship,
	# make it available again.
	if selected_ship == ship:

		var marker = ship_markers_map[ship]

		marker.set_selected(false)
		
		if ship.has_method("resume_normal_movement"):
			ship.resume_normal_movement()

		selected_ship = null


	# Redraw radar.
	update_route_visual()
	
	
func start_ship_route(ship: Node3D) -> void:

	if not active_routes.has(ship):
		return

	var route = active_routes[ship]

	var radar_points: Array = route["points"]

	var world_points: Array[Vector3] = []


	for radar_point in radar_points:

		var world_point = radar_to_world(
			radar_point
		)

		world_points.append(world_point)

		print(
			"Radar point: ",
			radar_point,
			" → World point: ",
			world_point
		)


	# Give the route to the actual ship.
	if ship.has_method("start_route"):

		ship.start_route(world_points)
		
		
		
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
	
func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		visible = false
		ViewManager.return_to_player()
		
		# Automatically force the player script to recapture the mouse!
		# No more left-clicking to unfreeze.
		var player = get_tree().get_root().find_child("player", true, false)
		if player and player.has_method("capture_mouse"):
			player.capture_mouse()
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			
		get_viewport().set_input_as_handled()


func get_radar_center() -> Vector2:
	return radar_center.position + radar_center.size / 2.0
