extends Node3D

# --- MANUAL DATA ---
@export var hull_type: String = "Sailboat" 
@export var stripe_color: String
@export var numerical_mark: String
@export var flag_type: String

# --- MOVEMENT VARIABLES ---
@export var speed: float = 5.0 
var visited_locations: Array[String] = []
var path_points: Array[Vector3] = [] 

func _physics_process(delta: float) -> void:
	if path_points.size() > 0:
		var target = path_points[0]
		var look_pos = Vector3(target.x, global_position.y, target.z)
		look_at(look_pos, Vector3.UP)
		global_position = global_position.move_toward(target, speed * delta)
		
		if global_position.distance_to(target) < 0.5:
			path_points.pop_front()
	else:
		global_transform.origin += -global_transform.basis.z * speed * delta
