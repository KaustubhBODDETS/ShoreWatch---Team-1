extends Node3D
@export var boat_scene: PackedScene
@export var spawn_radius: float = 175.0
@export var boat_count: int = 5
@export var spawn_interval: float = 5.0  # seconds between each boat spawn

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

func _spawn_single_boat() -> void:
	if boat_scene == null:
		push_error("No boat scene assigned!")
		return
	
	var angle = randf_range(0, TAU)
	
	var spawn_pos = Vector3(
		cos(angle) * spawn_radius,
		0,
		sin(angle) * spawn_radius
	)
	
	var boat = boat_scene.instantiate()
	add_child(boat)
	boat.global_position = spawn_pos
	boat.look_at(Vector3.ZERO, Vector3.UP)
	boat.rotation.y = angle + PI / 2
	
	var body = boat.find_child("StaticBody3D", true, false)
	if body:
		body.add_to_group("ship")
		body.set_meta("boat_root", boat)
	else:
		push_warning("No StaticBody3D found on spawned boat!")
	
	# Apply random color to all meshes
	var random_color = Color.from_hsv(randf(), 0.7, 0.9)
	for mesh in boat.find_children("*", "MeshInstance3D"):
		var mat = mesh.get_active_material(0)
		if mat:
			var duped = mat.duplicate()
			duped.albedo_color = random_color
			mesh.set_surface_override_material(0, duped)
	
	# Apply random 2 digit number to Label3D if it exists
	var label = boat.find_child("ShipNumber", true, false)
	if label:
		label.text = str(randi_range(10, 99))
