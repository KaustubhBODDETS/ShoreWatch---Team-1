extends Node3D
@export var boat_scene: PackedScene
@export var spawn_radius: float = 175.0
@export var boat_count: int = 3
@export var spawn_interval: float = 5.0  # seconds between each boat spawn
@export var min_spacing: float = 25.0    # minimum distance kept between boats
@export var max_spawn_attempts: int = 20 # how many random tries before giving up
@export var drift_speed_min: float = 0.3
@export var drift_speed_max: float = 1.0

var active_positions: Array[Vector3] = []
var drifting_boats: Array[Dictionary] = []  # {boat: Node3D, direction: Vector3, speed: float}

func _ready() -> void:
	randomize()
	# Start spawning boats repeatedly
	var timer = Timer.new()
	add_child(timer)
	timer.wait_time = spawn_interval
	timer.autostart = true
	timer.timeout.connect(_spawn_single_boat)
	
	# Spawn initial batch on load
	for i in boat_count:
		_spawn_single_boat()

func _find_valid_spawn_pos() -> Vector3:
	var best_pos = Vector3.ZERO
	var best_dist = -1.0

	for attempt in max_spawn_attempts:
		var angle = randf_range(0, TAU)
		var candidate = Vector3(
			cos(angle) * spawn_radius,
			0,
			sin(angle) * spawn_radius
		)

		var closest = INF
		for pos in active_positions:
			closest = min(closest, candidate.distance_to(pos))

		if active_positions.is_empty() or closest >= min_spacing:
			return candidate  # good spot, use it immediately

		# Otherwise remember the least-bad candidate in case every attempt fails
		if closest > best_dist:
			best_dist = closest
			best_pos = candidate

	# Fallback: nothing satisfied min_spacing after max_spawn_attempts,
	# just use whichever candidate was the most spaced-out we found.
	return best_pos

func _spawn_single_boat() -> void:
	if boat_scene == null:
		push_error("No boat scene assigned!")
		return

	var spawn_pos = _find_valid_spawn_pos()
	active_positions.append(spawn_pos)

	var boat = boat_scene.instantiate()
	add_child(boat)
	boat.global_position = spawn_pos
	boat.look_at(Vector3.ZERO, Vector3.UP)
	boat.rotation.y += PI / 2

	# Keep the position list accurate if a boat is ever removed later.
	boat.tree_exited.connect(func():
		active_positions.erase(spawn_pos)
		drifting_boats = drifting_boats.filter(func(entry): return entry["boat"] != boat)
	)

	# Give it a random, fixed drift direction and speed to move slowly across the water.
	var drift_angle = randf_range(0, TAU)
	var drift_direction = Vector3(cos(drift_angle), 0, sin(drift_angle))
	var drift_speed = randf_range(drift_speed_min, drift_speed_max)
	drifting_boats.append({"boat": boat, "direction": drift_direction, "speed": drift_speed})

	var body = boat.find_child("StaticBody3D", true, false)
	if body:
		body.add_to_group("ship")
		body.set_meta("boat_root", boat)
	else:
		push_warning("No StaticBody3D found on spawned boat!")

	# Apply random color to all meshes, using a shader that stays black
	# unless directly lit (no ambient contribution).
	var random_color = Color.from_hsv(randf(), 0.7, 0.9)
	var boat_shader = preload("res://shader/boat_dark_unless_lit.gdshader")
	for mesh in boat.find_children("*", "MeshInstance3D"):
		var shader_mat = ShaderMaterial.new()
		shader_mat.shader = boat_shader
		shader_mat.set_shader_parameter("albedo", random_color)
		mesh.set_surface_override_material(0, shader_mat)

	# Apply random 2 digit number to Label3D if it exists
	var label = boat.find_child("ShipNumber", true, false)
	if label:
		label.text = str(randi_range(10, 99))

func _process(delta: float) -> void:
	for entry in drifting_boats:
		var boat: Node3D = entry["boat"]
		if is_instance_valid(boat):
			boat.global_position += entry["direction"] * entry["speed"] * delta
