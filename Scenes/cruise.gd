extends Node3D


signal route_completed(ship: Node3D)


const BASE_POINTS: int = 100
const LIGHTHOUSE_MATERIAL_PATH := "res://Materials_Lighthouse/Glowy pt2.tres"


# =====================================================
# MANUAL DATA
# =====================================================

@export var hull_type: String = "Cruise"
@export var stripe_color: String
@export var numerical_mark: String
@export var flag_type: String

@export var speed: float = 2.0
var base_speed: float = 2.0
@export var route_speed_boost: float = 15 # Adjust boost factor as desired
var current_shift_multiplier: float = 1.0


# =====================================================
# SPEED SETTINGS
# =====================================================

@export var route_speed_boost: float = 5.0
var current_shift_multiplier: float = 1.0


# =====================================================
# CAMERA / ORBIT SETTINGS
# =====================================================

@export var orbit_inner_radius: float = 10.0
@export var orbit_outer_radius: float = 60.0
@export var orbit_zoom_start_radius: float = 40.0
@export var orbit_height_offset: float = 20.0


# =====================================================
# LIGHTHOUSE FEEDBACK
# =====================================================

@export var success_emission_color: Color = Color(
	0.102,
	1.0,
	0.337,
	1.0
)

@export var failure_emission_color: Color = Color(
	1.0,
	0.0,
	0.0,
	1.0
)

@export var feedback_emission_energy: float = 2.0


var lighthouse_material: StandardMaterial3D = null
var original_emission_color: Color


# =====================================================
# VALIDATION
# =====================================================

var target_final_destination: String = ""

var mandatory_waypoints: Array[String] = []
var valid_flag_options: Array[String] = []

var visited_locations: Array[String] = []

var has_finished_voyage: bool = false
var has_been_scored: bool = false


# =====================================================
# DANGER / COLLISION
# =====================================================

var active_danger_zones: Dictionary = {}

@export var crash_radius: float = 12.0

var crashed_ships: Array[Node3D] = []
var has_crashed: bool = false


# =====================================================
# RADAR
# =====================================================

var path_points: Array[Vector3] = []

var following_route: bool = false
var radar_selected: bool = false


# =====================================================
# READY
# =====================================================

func _ready() -> void:

	base_speed = speed

	print("CRUISE READY: ", name)

	load_lighthouse_material()

	_update_actual_speed()


# =====================================================
# LOAD LIGHTHOUSE MATERIAL
# =====================================================

func load_lighthouse_material() -> bool:

	if lighthouse_material != null:
		return true


	print("Loading lighthouse material...")


	var material = load(
		LIGHTHOUSE_MATERIAL_PATH
	)


	if material == null:

		print("ERROR: FAILED TO LOAD LIGHTHOUSE MATERIAL!")

		return false


	if material is StandardMaterial3D:

		lighthouse_material = material

		original_emission_color = (
			lighthouse_material.emission
		)


		print("================================")
		print("SUCCESS: Lighthouse material loaded!")
		print(
			"Material path: ",
			lighthouse_material.resource_path
		)
		print(
			"Original emission: ",
			original_emission_color
		)
		print("================================")


		return true


	print(
		"ERROR: MATERIAL IS NOT StandardMaterial3D!"
	)

	return false


# =====================================================
# LIGHTHOUSE / WORLD / SCREEN FEEDBACK
# =====================================================

func _set_hull_feedback_color(
	color: Color,
	duration: float = 3.0
) -> void:


	print("")
	print("================================")
	print("LIGHTHOUSE FEEDBACK CALLED")
	print("Ship: ", name)
	print("Requested color: ", color)
	print("================================")


	# ==========================================
	# 1. WORLD OMNI LIGHT FEEDBACK
	# ==========================================

	var feedback_light = (
		get_tree().get_first_node_in_group(
			"feedback_light"
		)
	)


	if feedback_light:

		print(
			"FLASHING WORLD LIGHT: ",
			color
		)


		var original_light_color = (
			feedback_light.light_color
		)


		var original_energy = (
			feedback_light.light_energy
		)


		feedback_light.light_color = color

		feedback_light.light_energy = 5.0


		get_tree().create_timer(
			duration
		).timeout.connect(
			func():

				if is_instance_valid(
					feedback_light
				):

					feedback_light.light_color = (
						original_light_color
					)

					feedback_light.light_energy = (
						original_energy
					)

					print(
						"WORLD LIGHT RESTORED"
					)
		)


	else:

		print(
			"WARNING: FeedbackLight not found!"
		)


	# ==========================================
	# 2. SCREEN FEEDBACK
	# ==========================================

	var screen_feedback = (
		get_tree().get_first_node_in_group(
			"screen_feedback"
		)
	)


	if (
		screen_feedback
		and screen_feedback.has_method("flash")
	):

		print(
			"TRIGGERING SCREEN FLASH"
		)

		screen_feedback.flash(
			color,
			duration
		)


	else:

		print(
			"WARNING: ScreenFeedback not found!"
		)


	# ==========================================
	# 3. DIRECT LIGHTHOUSE MATERIAL FEEDBACK
	# ==========================================

	if load_lighthouse_material():

		print(
			"Material found successfully."
		)


		print(
			"CHANGING EMISSION TO: ",
			color
		)


		lighthouse_material.emission_enabled = true

		lighthouse_material.emission = color

		lighthouse_material.emission_energy_multiplier = (
			feedback_emission_energy
		)


		get_tree().create_timer(
			duration
		).timeout.connect(
			func():

				if is_instance_valid(
					lighthouse_material
				):

					lighthouse_material.emission = (
						original_emission_color
					)

					print(
						"LIGHTHOUSE MATERIAL RESTORED."
					)
		)


	else:

		print(
			"WARNING: Could not load lighthouse material."
		)


	# ==========================================
	# 4. LIGHTHOUSE STRUCTURE MATERIAL SEARCH
	# ==========================================

	var lighthouse = (
		get_tree().get_first_node_in_group(
			"lighthouse_structure"
		)
	)


	if not lighthouse:

		print(
			"WARNING: lighthouse_structure group node not found."
		)

		return


	var found = false


	for mesh in lighthouse.find_children(
		"*",
		"MeshInstance3D"
	):


		if mesh.mesh == null:
			continue


		for surface in range(
			mesh.mesh.get_surface_count()
		):


			var material = (
				mesh.get_active_material(
					surface
				)
			)


			if material == null:
				continue


			if not material.resource_path.ends_with(
				"Glowy pt2.tres"
			):
				continue


			found = true


			# --------------------------------------
			# STANDARD MATERIAL
			# --------------------------------------

			if material is StandardMaterial3D:


				var mat = material.duplicate()


				mat.emission_enabled = true

				mat.emission = color

				mat.emission_energy_multiplier = (
					feedback_emission_energy
				)


				mesh.set_surface_override_material(
					surface,
					mat
				)


			# --------------------------------------
			# SHADER MATERIAL
			# --------------------------------------

			elif material is ShaderMaterial:


				var mat = material.duplicate()


				mat.set_shader_parameter(
					"emission_color",
					color
				)


				mesh.set_surface_override_material(
					surface,
					mat
				)


			var mesh_ref = mesh

			var surface_ref = surface


			get_tree().create_timer(
				duration
			).timeout.connect(
				func():

					if is_instance_valid(
						mesh_ref
					):

						mesh_ref.set_surface_override_material(
							surface_ref,
							null
						)
			)


	if not found:

		print(
			"WARNING: Glowy pt2.tres was not found on the lighthouse."
		)


# =====================================================
# ROUTE REQUIREMENTS
# =====================================================

func calculate_route_requirements() -> void:


	# ------------------------------------------
	# FINAL DESTINATION
	# ------------------------------------------

	if (
		hull_type == "Sailboat"
		and stripe_color == "X"
	):

		target_final_destination = (
			"The Trading Port"
		)


	elif (
		hull_type == "Cruise"
		and stripe_color == "Y"
	):

		target_final_destination = (
			"The Trading Port"
		)


	elif (
		hull_type == "Cruise"
		and stripe_color == "Z"
	):

		target_final_destination = (
			"Military Outpost"
		)


	elif (
		hull_type == "Rowboat"
		and stripe_color == "X"
	):

		target_final_destination = (
			"Military Outpost"
		)


	elif (
		hull_type == "Rowboat"
		and (
			stripe_color == "Y"
			or stripe_color == "Z"
		)
	):

		target_final_destination = (
			"The Fishing Ground"
		)


	elif (
		hull_type == "Sailboat"
		and (
			stripe_color == "Y"
			or stripe_color == "Z"
		)
	):

		target_final_destination = (
			"Bay Harbour"
		)


	elif (
		hull_type == "Cruise"
		and stripe_color == "X"
	):

		target_final_destination = (
			"Bay Harbour"
		)


	# ------------------------------------------
	# NUMBER PLATE RULES
	# ------------------------------------------

	match numerical_mark:


		"911":

			mandatory_waypoints = [
				"Sea Gates"
			]


		"108":

			mandatory_waypoints = [
				"Refuelling Dock"
			]


		"+91":

			mandatory_waypoints = [
				"Short Islands",
				"Refuelling Dock"
			]


		"18":

			mandatory_waypoints = [
				"Short Islands"
			]


		"420":

			mandatory_waypoints = [
				"Short Islands",
				"Sea Gates"
			]


	# ------------------------------------------
	# FLAG RULES
	# ------------------------------------------

	var flag_opts: Array[String] = []


	match flag_type:


		"White":

			flag_opts = [
				"Short Islands"
			]


		"Petrol":

			flag_opts = [
				"Sea Gates",
				"Refuelling Dock"
			]


		"Cargo":

			flag_opts = [
				"Sea Gates"
			]


	valid_flag_options.clear()


	for opt in flag_opts:

		if not mandatory_waypoints.has(
			opt
		):

			valid_flag_options.append(
				opt
			)


# =====================================================
# MOVEMENT
# =====================================================

func _physics_process(
	delta: float
) -> void:


	if has_crashed:
		return


	check_ship_collisions()


	# ==========================================
	# FOLLOWING RADAR ROUTE
	# ==========================================

	if following_route:


		if path_points.size() > 0:


			var target = (
				path_points[0]
			)


			var look_pos = Vector3(

				target.x,

				global_position.y,

				target.z

			)


			if not global_position.is_equal_approx(
				look_pos
			):

				look_at(
					look_pos,
					Vector3.UP
				)


			global_position = (
				global_position.move_toward(
					target,
					speed * delta
				)
			)


			if (
				global_position.distance_to(
					target
				)
				< 0.5
			):


				path_points.pop_front()


				var radar_node = (
					get_tree().get_first_node_in_group(
						"radar_ui"
					)
				)


				if (
					radar_node
					and radar_node.has_method(
						"update_ship_route_progress"
					)
				):

					radar_node.update_ship_route_progress(
						self,
						path_points.size()
					)


		else:


			following_route = false


			route_completed.emit(
				self
			)


			resume_normal_movement()


		return


	# ==========================================
	# RADAR SELECTED
	# ==========================================

	if radar_selected:
		return


	# ==========================================
	# NORMAL MOVEMENT
	# ==========================================

	global_transform.origin += (

		-global_transform.basis.z

		* speed

		* delta

	)


# =====================================================
# RADAR CONTROLS
# =====================================================

func set_radar_selected(
	value: bool
) -> void:

	radar_selected = value


func start_route(
	points: Array[Vector3]
) -> void:


	path_points.clear()


	for point in points:

		path_points.append(
			point
		)


	if path_points.is_empty():


		following_route = false


		_update_actual_speed()


		return


	following_route = true


	# APPLY ROUTE SPEED BOOST

	_update_actual_speed()


	radar_selected = false


	has_finished_voyage = false


func resume_normal_movement() -> void:


	following_route = false


	radar_selected = false


	# RETURN TO NORMAL SPEED

	_update_actual_speed()


# =====================================================
# VOYAGE GRADING
# =====================================================

func grade_voyage(
	port_arrived_at: String
) -> bool:


	if has_been_scored:
		return false


	print(
		"\n--- GRADING VOYAGE FOR ",
		hull_type.to_upper(),
		" [",
		numerical_mark,
		"] ---"
	)


	# ==========================================
	# CORRECT FINAL DESTINATION
	# ==========================================

	if (
		port_arrived_at
		!= target_final_destination
	):


		print(
			"FAILED! Wrong final destination."
		)


		_set_hull_feedback_color(
			failure_emission_color
		)


		return false


	# ==========================================
	# REQUIRED MID DESTINATIONS
	# ==========================================

	for req in mandatory_waypoints:


		if not visited_locations.has(
			req
		):


			print(
				"FAILED! Missed required destination: ",
				req
			)


			_set_hull_feedback_color(
				failure_emission_color
			)


			return false


	# ==========================================
	# FLAG REQUIREMENTS
	# ==========================================

	if valid_flag_options.size() > 0:


		var met_flag_req := false


		for opt in valid_flag_options:


			if visited_locations.has(
				opt
			):


				met_flag_req = true

				break


		if not met_flag_req:


			print(
				"FAILED! Missed Icon requirement."
			)


			_set_hull_feedback_color(
				failure_emission_color
			)


			return false


	# ==========================================
	# SUCCESS
	# ==========================================

	has_been_scored = true

	has_finished_voyage = true


	_set_hull_feedback_color(
		success_emission_color
	)


	var score_manager = (
		get_tree().get_first_node_in_group(
			"score_manager"
		)
	)


	if score_manager:


		score_manager.add_points(
			BASE_POINTS
		)


	else:

		push_warning(
			"ScoreManager not found!"
		)


	print(
		"================================"
	)

	print(
		"VOYAGE SUCCESS: ",
		name
	)

	print(
		"================================"
	)


	return true


# =====================================================
# DANGER ZONES
# =====================================================

func enter_danger_zone(
	zone_name: String
) -> void:


	if active_danger_zones.has(
		zone_name
	):

		return


	active_danger_zones[
		zone_name
	] = true


	print(
		"WARNING: CRUISE ENTERED DANGER ZONE: ",
		zone_name
	)


	# FAILURE FEEDBACK

	_set_hull_feedback_color(
		failure_emission_color
	)


	var score_manager = (
		get_tree().get_first_node_in_group(
			"score_manager"
		)
	)


	if score_manager:


		score_manager.add_points(
			-20
		)


		print(
			"!!! DANGER ZONE ENTERED: ",
			zone_name,
			" | PENALTY: -20 !!!"
		)


	else:

		push_warning(
			"ScoreManager not found!"
		)

	# 2. Stop the ship immediately
	has_crashed = true
	path_points.clear()
	following_route = false
	radar_selected = false

	# 3. Tell radar to despawn the ship
	var radar_node = get_tree().get_first_node_in_group("radar_ui")
	if radar_node and radar_node.has_method("destroy_ship_and_marker"):
		print("💀 SHIP DESTROYED BY DANGER ZONE: ", name, " entered ", zone_name)
		radar_node.destroy_ship_and_marker(self, Color.RED)


func exit_danger_zone(
	zone_name: String
) -> void:


	if active_danger_zones.has(
		zone_name
	):


		active_danger_zones.erase(
			zone_name
		)


		print(
			"Ship ",
			name,
			" left danger zone: ",
			zone_name
		)


# =====================================================
# SHIP COLLISIONS
# =====================================================

func check_ship_collisions() -> void:


	var all_ships = (
		get_tree().get_nodes_in_group(
			"ship"
		)
	)


	for other_ship in all_ships:


		if other_ship == self:
			continue


		var my_pos = Vector2(

			global_position.x,

			global_position.z

		)


		var other_pos = Vector2(

			other_ship.global_position.x,

			other_ship.global_position.z

		)


		if (
			my_pos.distance_to(
				other_pos
			)
			<= crash_radius
		):


			if not crashed_ships.has(
				other_ship
			):


				# ----------------------------------
				# FREEZE THIS SHIP
				# ----------------------------------

				crashed_ships.append(
					other_ship
				)


				has_crashed = true


				path_points.clear()


				following_route = false


				_set_hull_feedback_color(
					failure_emission_color
				)


				# ----------------------------------
				# FREEZE OTHER SHIP
				# ----------------------------------

				if (
					"crashed_ships"
					in other_ship
				):

					other_ship.crashed_ships.append(
						self
					)


				if (
					"has_crashed"
					in other_ship
				):

					other_ship.has_crashed = true


				if (
					"path_points"
					in other_ship
				):

					other_ship.path_points.clear()


				if (
					"following_route"
					in other_ship
				):

					other_ship.following_route = false


				print(
					"CRASH: ",
					name,
					" hit ",
					other_ship.name,
					"!"
				)


				# ----------------------------------
				# RADAR DESTROY
				# ----------------------------------

				var radar_node = (
					get_tree().get_first_node_in_group(
						"radar_ui"
					)
				)


				if (
					radar_node
					and radar_node.has_method(
						"destroy_ship_and_marker"
					)
				):


					radar_node.destroy_ship_and_marker(
						self,
						Color.RED
					)


					radar_node.destroy_ship_and_marker(
						other_ship,
						Color.RED
					)


# =====================================================
# SPEED MULTIPLIER
# =====================================================

func set_speed_multiplier(
	multiplier: float
) -> void:


	current_shift_multiplier = multiplier


	_update_actual_speed()


# =====================================================
# CALCULATE ACTUAL SPEED
# =====================================================

func _update_actual_speed() -> void:


	var active_boost = (

		route_speed_boost

		if following_route

		else 1.0

	)


	speed = (

		base_speed

		* current_shift_multiplier

		* active_boost

	)
