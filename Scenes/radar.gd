extends Control

@export var radar_range: float = 200.0
@export var marker_scene: PackedScene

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
	radar_radius = min(size.x, size.y) / 2.0

	# Put lighthouse marker exactly at radar center
	radar_center.position = (
		size / 2.0
		- radar_center.size / 2.0
	)


func create_marker_for_ship(ship: Node3D) -> Control:

	var marker = marker_scene.instantiate()

	ship_markers.add_child(marker)

	marker.setup(ship)

	ship_markers_map[ship] = marker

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
	# SHIP POSITION
	# =========================================

	var relative_position = ship.global_position

	# Convert 3D world coordinates to 2D radar coordinates
	var radar_vector = Vector2(
		relative_position.x,
		-relative_position.z
	)

	var distance = radar_vector.length()

	if distance == 0.0:
		return


	# =========================================
	# DISTANCE FROM LIGHTHOUSE
	# =========================================

	var normalized_distance = min(
		distance / radar_range,
		1.0
	)


	# =========================================
	# POSITION ON CIRCULAR RADAR
	# =========================================

	var radar_position = (
		radar_vector.normalized()
		* normalized_distance
		* radar_radius
	)

	# Radar center + ship offset
	marker.position = (size / 2.0 + radar_position - marker.size / 2.0)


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

	# Clicking the currently selected ship
	# deselects it.
	if selected_ship == ship:

		deselect_ship()

		return


	# A ship with an active route cannot be selected.
	if active_routes.has(ship):

		print("Ship already has an active route.")

		return


	# Deselect current ship.
	deselect_ship()


	# Select new ship.
	selected_ship = ship

	var marker = ship_markers_map[ship]

	marker.set_selected(true)

	print("Selected ship: ", ship.name)

	update_route_visual()

	if active_routes.has(ship):

		print("Ship already has an active route.")

		return


	# --------------------------------
	# Deselect previous ship
	# --------------------------------

	deselect_ship()


	# --------------------------------
	# Select new ship
	# --------------------------------

	selected_ship = ship

	marker.set_selected(true)

	print("Selected ship: ", ship.name)

	update_route_visual()
	
func deselect_ship() -> void:

	if selected_ship != null:

		if ship_markers_map.has(selected_ship):

			var marker = ship_markers_map[selected_ship]

			marker.set_selected(false)

	selected_ship = null

	# Clear ONLY the route currently being drawn.
	current_route_points.clear()

	# IMPORTANT:
	# Do NOT clear active_routes here.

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

					var ship_center = (
						marker.position
						+ marker.size / 2.0
					)

					routes_to_draw.append({
						"start": ship_center,
						"points": current_route_points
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

	var center = size / 2.0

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

	var ship_center = (
		marker.position
		+ marker.size / 2.0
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

		selected_ship = null


	# Redraw radar.
	update_route_visual()
	
	
func start_ship_route(ship: Node3D) -> void:

	if not active_routes.has(ship):
		return

	var route = active_routes[ship]

	var points: Array = route["points"]

	print("Starting route for: ", ship.name)

	for point in points:

		print("Radar waypoint: ", point)
