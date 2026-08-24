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


func _ready() -> void:
	if not is_in_group("lighthouse_view"):
		add_to_group("lighthouse_view")

	if camera:
		camera.current = false
	if spotlight:
		spotlight.visible = false


func activate() -> void:
	active = true
	print("activate() called on: ", self, " | camera: ", camera, " | spotlight: ", spotlight)
	
	if camera:
		camera.current = true
		camera.fov = max_fov 
	if spotlight:
		spotlight.visible = true

	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	ViewManager.player_in_control = false


func deactivate() -> void:
	active = false
	if camera:
		camera.current = false
	if spotlight:
		spotlight.visible = false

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

	var direction = target_ship.global_position - global_position
	yaw = atan2(direction.x, direction.z)
	rotation.y = yaw

	pitch = 0.0
	if camera:
		camera.rotation.x = pitch


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return

	# --- MOUSE LOOK LOGIC ---
	if event is InputEventMouseMotion:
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
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and ship_ray:
		print("left click, ship_ray colliding: ", ship_ray.is_colliding())
		if ship_ray.is_colliding():
			var target = ship_ray.get_collider()
			print("hit: ", target.name, " in ship group: ", target.is_in_group("ship"))
			if target and target.is_in_group("ship"):
				var boat_root = target.get_meta("boat_root", null)
				print("boat_root: ", boat_root)
				if boat_root:
					var orbit = get_tree().get_first_node_in_group("boat_orbit")
					print("orbit node: ", orbit)
					if orbit:
						deactivate()
						orbit.activate(boat_root)

	# --- EXIT TELESCOPE VIEW (ESCAPE) ---
	if event.is_action_pressed("ui_cancel"):
		deactivate()
		get_viewport().set_input_as_handled()
