extends CharacterBody3D

@onready var camera: Camera3D = $MeshInstance3D/Camera3D
@onready var footstep_audio: AudioStreamPlayer = $FootstepAudio

# =====================================================
# MOVEMENT SETTINGS
# =====================================================

@export var look_speed: float = 0.005
@export var move_speed: float = 7.0
@export var jump_velocity: float = 4.5

# Free-fly settings
@export var freefly_speed: float = 25.0
@export var freefly_fast_speed: float = 50.0

# =====================================================
# PLAYER STATE
# =====================================================

var mouse_captured: bool = false
var look_rotation: Vector2
var freefly_mode: bool = false


func _ready() -> void:
	look_rotation.y = rotation.y
	look_rotation.x = camera.rotation.x


# =====================================================
# INPUT
# =====================================================

func _unhandled_input(event: InputEvent) -> void:

	# -------------------------------------------------
	# FREE-FLY TOGGLE
	# -------------------------------------------------

	if event is InputEventKey:
		if event.pressed and event.keycode == KEY_F:

			freefly_mode = !freefly_mode

			# Stop existing CharacterBody velocity
			velocity = Vector3.ZERO

			if freefly_mode:
				capture_mouse()
			else:
				release_mouse()

			print("Freefly mode: ", freefly_mode)
			return

	# -------------------------------------------------
	# MOUSE / CAMERA CONTROL
	# -------------------------------------------------

	if not ViewManager.player_in_control:
		return

	# Left click captures mouse
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			capture_mouse()

	# Escape releases mouse
	if event is InputEventKey:
		if event.pressed and event.keycode == KEY_ESCAPE:
			release_mouse()

	# Mouse movement controls camera
	if mouse_captured and event is InputEventMouseMotion:
		rotate_look(event.relative)


# =====================================================
# PHYSICS
# =====================================================

func _physics_process(delta: float) -> void:

	# =================================================
	# FREE-FLY MODE
	# =================================================

	if freefly_mode:
		if footstep_audio and footstep_audio.playing:
			footstep_audio.stop()
		freefly_movement(delta)
		return

	# =================================================
	# NORMAL PLAYER MOVEMENT
	# =================================================

	# Gravity
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Jump
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = jump_velocity

	# Movement
	var input_dir := Input.get_vector(
		"left",
		"right",
		"front",
		"back"
	)

	var move_dir := (
		transform.basis *
		Vector3(input_dir.x, 0, input_dir.y)
	).normalized()

	if move_dir:
		velocity.x = move_dir.x * move_speed
		velocity.z = move_dir.z * move_speed
	else:
		velocity.x = move_toward(
			velocity.x,
			0,
			move_speed
		)

		velocity.z = move_toward(
			velocity.z,
			0,
			move_speed
		)

	move_and_slide()
	
	_handle_footstep_audio()


func _handle_footstep_audio() -> void:
	if not footstep_audio:
		return

	# 1. Check if movement keys are being pressed
	var input_dir := Input.get_vector("left", "right", "front", "back")
	var is_trying_to_move: bool = input_dir != Vector2.ZERO

	# 2. Check actual horizontal physical movement AFTER move_and_slide() resolved collisions
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var is_physically_moving: bool = horizontal_speed > 0.5

	# 3. Play audio ONLY if grounded, holding keys, AND physically moving
	if is_on_floor() and is_trying_to_move and is_physically_moving:
		if not footstep_audio.playing:
			footstep_audio.play()
	else:
		if footstep_audio.playing:
			footstep_audio.stop()


# =====================================================
# FREE-FLY MOVEMENT
# =====================================================

func freefly_movement(delta: float) -> void:

	var current_speed := freefly_speed

	# Hold SHIFT for faster movement
	if Input.is_key_pressed(KEY_SHIFT):
		current_speed = freefly_fast_speed

	var direction := Vector3.ZERO

	# -----------------------------------------------
	# Forward / Backward
	# -----------------------------------------------

	if Input.is_key_pressed(KEY_W):
		direction -= transform.basis.z

	if Input.is_key_pressed(KEY_S):
		direction += transform.basis.z

	# -----------------------------------------------
	# Left / Right
	# -----------------------------------------------

	if Input.is_key_pressed(KEY_A):
		direction -= transform.basis.x

	if Input.is_key_pressed(KEY_D):
		direction += transform.basis.x

	# -----------------------------------------------
	# Up / Down
	# -----------------------------------------------

	if Input.is_key_pressed(KEY_SPACE):
		direction += Vector3.UP

	if Input.is_key_pressed(KEY_CTRL):
		direction -= Vector3.UP

	# Normalize so diagonal movement isn't faster
	if direction != Vector3.ZERO:
		direction = direction.normalized()
		global_position += direction * current_speed * delta


# =====================================================
# CAMERA LOOK
# =====================================================

func rotate_look(rot_input: Vector2) -> void:

	# Vertical camera rotation
	look_rotation.x -= rot_input.y * look_speed

	look_rotation.x = clamp(
		look_rotation.x,
		deg_to_rad(-85),
		deg_to_rad(85)
	)

	# Horizontal player rotation
	look_rotation.y -= rot_input.x * look_speed

	# Reset player basis and rotate horizontally
	transform.basis = Basis()
	rotate_y(look_rotation.y)

	# Reset camera basis and rotate vertically
	camera.transform.basis = Basis()
	camera.rotate_x(look_rotation.x)


# =====================================================
# MOUSE CONTROL
# =====================================================

func capture_mouse() -> void:

	Input.set_mouse_mode(
		Input.MOUSE_MODE_CAPTURED
	)

	mouse_captured = true


func release_mouse() -> void:

	Input.set_mouse_mode(
		Input.MOUSE_MODE_VISIBLE
	)

	mouse_captured = false
