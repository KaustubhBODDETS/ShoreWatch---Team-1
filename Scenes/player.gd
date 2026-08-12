extends CharacterBody3D

# This is your mouse sensitivity! 
# I increased it to 0.005. Make it higher for a faster mouse, or lower for slower.
@export var look_speed : float = 0.005
@export var move_speed : float = 7.0
@export var jump_velocity : float = 4.5

var mouse_captured : bool = false
var look_rotation : Vector2

@onready var camera: Camera3D = $MeshInstance3D/Camera3D

func _ready() -> void:
	look_rotation.y = rotation.y
	look_rotation.x = camera.rotation.x

func _unhandled_input(event: InputEvent) -> void:
	if not ViewManager.player_in_control:
		return

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		capture_mouse()
	if Input.is_key_pressed(KEY_ESCAPE):
		release_mouse()
	
	if mouse_captured and event is InputEventMouseMotion:
		rotate_look(event.relative)

func _physics_process(delta: float) -> void:
	# Gravity
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	# Jump
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = jump_velocity
	
	# Movement
	var input_dir := Input.get_vector("left", "right", "front", "back")
	var move_dir := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if move_dir:
		velocity.x = move_dir.x * move_speed
		velocity.z = move_dir.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)
		velocity.z = move_toward(velocity.z, 0, move_speed)
	
	move_and_slide()

func rotate_look(rot_input : Vector2):
	# look_speed acts as the multiplier here to determine how fast the camera turns
	look_rotation.x -= rot_input.y * look_speed
	look_rotation.x = clamp(look_rotation.x, deg_to_rad(-85), deg_to_rad(85))
	look_rotation.y -= rot_input.x * look_speed
	transform.basis = Basis()
	rotate_y(look_rotation.y)
	camera.transform.basis = Basis()
	camera.rotate_x(look_rotation.x)

func capture_mouse():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	mouse_captured = true

func release_mouse():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	mouse_captured = false
