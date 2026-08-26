extends Control

@export var radar_range: float = 50.0
@export var marker_scene: PackedScene
@export var radar_radius_ratio: float = 0.385

@onready var ship_markers: Control = $ShipMarkers
@onready var radar_center: ColorRect = $RadarCenter
@onready var route_drawer: Control = $RouteDrawer

# ==========================================
# WORLD ZONES (3D Coordinates)
# ==========================================
# Replace these Vector3 coordinates with the actual 3D locations in your ocean scene.


var radar_radius: float
var ship_markers_map: Dictionary = {}

var selected_ship: Node3D = null

# Route currently being drawn.
var current_route_points: Array[Vector2] = []

# Routes currently being executed by ships.
var active_routes: Dictionary = {}

const MAX_ROUTE_POINTS := 3


func _ready() -> void:
	# --- ADD THESE TWO LINES SO THE TELESCOPE CAN FIND IT ---
	if not is_in_group("radar_ui"):
		add_to_group("radar_ui")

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
			ship.route_completed.connect(ship_route_completed)

	return marker


func _process(_delta: float) -> void:
	var ships = get_tree().get_nodes_in_group("ship")

	for ship in ships:
		if not is_instance_valid(ship):
			continue

		if not ship_markers_map.has(ship):
			create_marker_for_ship(ship)

		update_ship_marker(ship)
		
		# --- EXISTING DANGER CHECK ---
		check_ship_zones(ship)
		
		# --- NEW DESTINATION CHECK ---
		check_final_destinations(ship)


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
	var radar_center_pos = get_radar_center()
	marker.position = (
		radar_center_pos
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

	# -----------------------------------------
	# CLICK SELECTED SHIP AGAIN
	# -----------------------------------------
	if selected_ship == ship:
		deselect_ship()
		return

	# -----------------------------------------
	# SHIP ALREADY HAS A FIXED ROUTE
	# -----------------------------------------
	if active_routes.has(ship):
		print("Ship already has a route.")

	# -----------------------------------------
	# DESELECT PREVIOUS SHIP
	# -----------------------------------------
	if selected_ship != null:
		deselect_ship()

	# -----------------------------------------
	# SELECT NEW SHIP
	# -----------------------------------------
	selected_ship = ship
	var marker = ship_markers_map[ship]
	
	if marker.has_method("set_selected"):
		marker.set_selected(true)

	# STOP ACTUAL 3D SHIP
	if ship.has_method("set_radar_selected"):
		ship.set_radar_selected(true)

	print("SELECTED SHIP: ", ship.name)
	update_route_visual()

	# =========================================
	# JUMP TO LIGHTHOUSE TELESCOPE VIEW
	# =========================================
	
	# 1. Close the radar UI screen
	self.visible = false
	
	# 2. Lock the mouse cursor back to the game window 
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	
	# 3. Find the Lighthouse Telescope and aim it radially
	var lighthouse = get_tree().get_first_node_in_group("lighthouse_view")
	if lighthouse and lighthouse.has_method("aim_at_ship"):
		lighthouse.aim_at_ship(ship)
	else:
		push_warning("lighthouse_view group node not found -- returning control to player instead of freezing.")
		ViewManager.return_to_player()
		var player = get_tree().get_root().find_child("player", true, false)
		if player and player.has_method("capture_mouse"):
			player.capture_mouse()


# ==========================================
# LEFT CLICK: LOOK THROUGH TELESCOPE
# ==========================================
# ==========================================
# LEFT CLICK: LOOK THROUGH TELESCOPE
# ==========================================
func view_ship(ship: Node3D) -> void:
	print("Radar caught Left Click: Switching to Telescope for ", ship.name)

	# 1. Close the radar UI screen
	self.visible = false
	
	# 2. Lock the mouse cursor back to the game window 
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	
	# 3. Find the Lighthouse Telescope and aim it radially
	var lighthouse = get_tree().get_first_node_in_group("lighthouse_view")
	if lighthouse and lighthouse.has_method("aim_at_ship"):
		lighthouse.aim_at_ship(ship)
	else:
		push_warning("lighthouse_view group node not found -- returning control to player.")
		ViewManager.return_to_player()
		var player = get_tree().get_root().find_child("player", true, false)
		if player and player.has_method("capture_mouse"):
			player.capture_mouse()

# ==========================================
# RIGHT CLICK: START DRAWING ROUTE
# ==========================================
func route_ship(ship: Node3D) -> void:
	print("Radar caught Right Click: Routing mode for ", ship.name)
	if selected_ship == ship:
		return

	if active_routes.has(ship):
		print("Ship already has a route.")

	if selected_ship != null:
		deselect_ship()

	selected_ship = ship
	var marker = ship_markers_map[ship]

	if marker.has_method("set_selected"):
		marker.set_selected(true)

	if ship.has_method("set_radar_selected"):
		ship.set_radar_selected(true)

	print("SELECTED FOR ROUTING: ", ship.name)
	update_route_visual()
	
func deselect_ship() -> void:
	if selected_ship != null:
		if ship_markers_map.has(selected_ship):
			var marker = ship_markers_map[selected_ship]
			if marker.has_method("set_selected"):
				marker.set_selected(false)

		# Resume normal movement if the ship does not already have an active route.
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


# Global input listener to handle map waypoint clicking smoothly
func _input(event: InputEvent) -> void:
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



		print("MAP CLICKED SUCCESSFULLY AT: ", click_position)

		# -------------------------------
		# DOUBLE CLICK = FINISH ROUTE
		# -------------------------------
		if event.double_click:
			if current_route_points.is_empty():
				current_route_points.append(click_position)
			elif current_route_points[-1].distance_to(click_position) > 10.0:
				current_route_points.append(click_position)

			finish_route()
			get_viewport().set_input_as_handled()
			return

		# -------------------------------
		# NORMAL CLICK
		# -------------------------------
		if current_route_points.size() >= MAX_ROUTE_POINTS:
			return

		current_route_points.append(click_position)
		update_route_visual()
		get_viewport().set_input_as_handled()
		
		
func is_inside_radar(point: Vector2) -> bool:
	var center = get_radar_center()
	return point.distance_to(center) <= radar_radius
	
	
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
	current_route_points.clear()
	start_ship_route(selected_ship)
	update_route_visual()
	
	
func ship_route_completed(ship: Node3D) -> void:
	if not active_routes.has(ship):
		return

	print("ROUTE COMPLETED: ", ship.name)
	active_routes.erase(ship)

	if selected_ship == ship:
		var marker = ship_markers_map[ship]
		if marker.has_method("set_selected"):
			marker.set_selected(false)
		
		if ship.has_method("resume_normal_movement"):
			ship.resume_normal_movement()

		selected_ship = null

	update_route_visual()
	
	
func start_ship_route(ship: Node3D) -> void:
	if not active_routes.has(ship):
		return

	var route = active_routes[ship]
	var radar_points: Array = route["points"]
	var world_points: Array[Vector3] = []

	for radar_point in radar_points:
		var world_point = radar_to_world(radar_point)
		world_points.append(world_point)
		print("Radar point: ", radar_point, " → World point: ", world_point)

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
	
	
func update_ship_route_progress(ship: Node3D, remaining_points_count: int) -> void:
	if not active_routes.has(ship):
		return
		
	var route = active_routes[ship]
	var points_array: Array = route["points"]
	
	if not points_array.is_empty():
		points_array.pop_front()
		
		# Update start position anchor to ship's live marker position to prevent snapping bugs
		if ship_markers_map.has(ship):
			var marker = ship_markers_map[ship]
			var marker_global_center = marker.get_global_transform_with_canvas() * (marker.size / 2.0)
			var ship_center = route_drawer.get_global_transform_with_canvas().affine_inverse() * marker_global_center
			route["start"] = ship_center
			
		update_route_visual()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		visible = false
		ViewManager.return_to_player()
		
		# Automatically force the player script to recapture the mouse
		var player = get_tree().get_root().find_child("player", true, false)
		if player and player.has_method("capture_mouse"):
			player.capture_mouse()
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			
		get_viewport().set_input_as_handled()
		
# =====================================================
# ZONE DETECTION (Dynamic Scale Reading)
# =====================================================
func check_ship_zones(ship: Node3D) -> void:
	if not "visited_locations" in ship:
		return

	# Grab all the 3D meshes you added to the group
	var danger_nodes = get_tree().get_nodes_in_group("world_danger_zone")

	for zone_node in danger_nodes:
		var zone_name = zone_node.name
		var zone_center = zone_node.global_position
		
		# --- THE SCALE MATH ---
		# Godot's default cylinder/sphere meshes have a base radius of 0.5.
		# If you set scale.x to 100, the actual world radius is 50.
		# If your mesh is custom, you might just need `zone_node.scale.x`.
		var zone_radius = zone_node.scale.x / 2.0 
		
		var ship_pos_2d = Vector2(ship.global_position.x, ship.global_position.z)
		var zone_pos_2d = Vector2(zone_center.x, zone_center.z)
		
		var distance = ship_pos_2d.distance_to(zone_pos_2d)
		
		# If the ship is inside the scaled radius
		if distance <= zone_radius:
			if not ship.visited_locations.has(zone_name):
				ship.visited_locations.append(zone_name)
				
				print("================================")
				print("DANGER DETECTED!")
				print("SHIP: ", ship.name)
				print("ZONE: ", zone_name)
				print("================================")
				
# =====================================================
# FINAL DESTINATION DETECTION (Dynamic Scale Reading)
# =====================================================
func check_final_destinations(ship: Node3D) -> void:
	if not "visited_locations" in ship:
		return

	# Grab all the 3D meshes you added to the NEW group
	var destination_nodes = get_tree().get_nodes_in_group("final_destination")

	for dest_node in destination_nodes:
		var dest_name = dest_node.name
		var dest_center = dest_node.global_position
		
		# Math to read the scale from the Godot editor
		var dest_radius = dest_node.scale.x / 2.0 
		
		var ship_pos_2d = Vector2(ship.global_position.x, ship.global_position.z)
		var dest_pos_2d = Vector2(dest_center.x, dest_center.z)
		
		var distance = ship_pos_2d.distance_to(dest_pos_2d)
		
		# If the ship is inside the destination radius
		if distance <= dest_radius:
			if not ship.visited_locations.has(dest_name):
				ship.visited_locations.append(dest_name)
				
				print("********************************")
				print("SUCCESS!")
				print("SHIP: ", ship.name)
				print("REACHED DESTINATION: ", dest_name)
				print("********************************")
				
				if ship.has_method("grade_voyage"):
					ship.grade_voyage(dest_name)
				
				# --- OPTIONAL ---
				# If you want the ship to automatically stop moving 
				# when it hits the final destination, you can trigger 
				# your active_routes erase logic or a stop method here!
				

func get_radar_center() -> Vector2:
	return radar_center.position + radar_center.size / 2.0
