extends Node3D

@export var sensitivity: float = 0.003
@export var pitch_limit: float = 60.0
@export var min_fov: float = 10.0   # Max zoom-in (telescope view)
@export var max_fov: float = 75.0   # Normal wide view
@export var zoom_speed: float = 5.0 # How fast each scroll tick zooms

@onready var camera: Camera3D = $LighthouseCamera 
@onready var spotlight: SpotLight3D = $LighthouseCamera/LighthouseSpotlight
@onready var ship_ray: RayCast3D = $LighthouseCamera/ShipRay

var active: bool = false
var yaw: float = 0.0
var pitch: float = 0.0
var skip_first_mouse_motion: bool = false


func _ready() -> void:
	if not is_in_group("lighthouse_view"):
		add_to_group("lighthouse_view")

	if camera:
		camera.current = false
	if spotlight:
		spotlight.visible = false


func activate() -> void:
	active = true
	skip_first_mouse_motion = true 
	
	if camera:
		camera.current = true
		camera.fov = max_fov 
	if spotlight:
		spotlight.visible = true

	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	ViewManager.player_in_control = false


func deactivate(return_to_radar: bool = true) -> void:
	active = false
	if camera:
		camera.current = false
	if spotlight:
		spotlight.visible = false

	if return_to_radar:
		var radar = get_tree().get_first_node_in_group("radar_ui")
		if radar:
			# set_deferred delays the radar opening by 1 micro-frame. 
			# This absolutely prevents your ESC key press from double-closing it!
			radar.set_deferred("visible", true)
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			return # BOOM. We stop here. We DO NOT wake the player up!

	# Only wake the player up if we are completely exiting (Orbit mode)
	ViewManager.return_to_player()
	
	var player = get_tree().get_root().find_child("player", true, false)
	if player and player.has_method("capture_mouse"):
		player.capture_mouse()
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func aim_at_ship(target_ship: Node3D) -> void:
	activate()

	if not is_instance_valid(target_ship):
		return

	var target_pos = target_ship.global_position
	target_pos.y = global_position.y 

	look_at(target_pos, Vector3.UP)
	yaw = rotation.y

	pitch = 0.0
	if camera:
		camera.rotation.x = pitch


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return

	# --- MOUSE LOOK LOGIC ---
	if event is InputEventMouseMotion:
		if skip_first_mouse_motion:
			skip_first_mouse_motion = false
			return

		yaw -= event.relative.x * sensitivity
		pitch -= event.relative.y * sensitivity
		pitch = clamp(pitch, deg_to_rad(-pitch_limit), deg_to_rad(pitch_limit))

		rotation.y = yaw
		if camera:
			camera.rotation.x = pitch

	# --- MOUSE WHEEL ZOOM LOGIC ---
	if event is InputEventMouseButton and camera:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			camera.fov = clamp(camera.fov - zoom_speed, min_fov, max_fov)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			camera.fov = clamp(camera.fov + zoom_speed, min_fov, max_fov)
			
		# --- CLICK TO SELECT A SHIP ---
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed and ship_ray:
			if ship_ray.is_colliding():
				var target = ship_ray.get_collider()
				if target and target.is_in_group("ship_body"):
					var boat_root = target.get_meta("boat_root", null)
					if boat_root:
						var orbit = get_tree().get_first_node_in_group("boat_orbit")
						if orbit:
							deactivate(false) 
							orbit.activate(boat_root)

	# --- EXIT TELESCOPE VIEW (ESCAPE) ---
	if event.is_action_pressed("ui_cancel"):
		deactivate(true) 
		get_viewport().set_input_as_handled()
