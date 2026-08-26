extends Node3D
# Place this directly in your MAIN scene (not a separate scene file).
# Structure:
# OrbitPivot (this script)
# └── Camera3D
#     └── CursorLight (SpotLight3D)
#
# Add this node to the group "boat_orbit".

@onready var camera: Camera3D = $Camera3D
@onready var cursor_light: SpotLight3D = $Camera3D/CursorLight

# Default fallback values (used if a boat doesn't specify its own)
@export var inner_radius: float = 10.0
@export var outer_radius: float = 40.0
@export var zoom_start_radius: float = 20.0
@export var zoom_duration: float = 0.8
@export var zoom_step: float = 1.0
@export var sensitivity: float = 0.01
@export var pitch_max: float = 80.0  # degrees, how far you can look down from above
@export var height_offset: float = 10.0  # how far above the boat's origin the orbit center sits
@export var light_aim_distance: float = 50.0

var yaw: float = 0.0
var pitch: float = 0.0  # 0 = level with the boat; clamped to never go negative (below water)
var current_radius: float = 10.0
var active: bool = false
var dragging: bool = false
var target: Node3D = null


func _get_center() -> Vector3:
	return target.global_position + Vector3(0, height_offset, 0)


func _min_pitch() -> float:
	var ratio = clamp(height_offset / max(current_radius, 0.001), -1.0, 1.0)
	return -asin(ratio)


func activate(boat: Node3D) -> void:
	target = boat

	# --- OVERRIDE WITH BOAT-SPECIFIC CAMERA VALUES IF THEY EXIST ---
	if "orbit_inner_radius" in boat:
		inner_radius = boat.orbit_inner_radius
	if "orbit_outer_radius" in boat:
		outer_radius = boat.orbit_outer_radius
	if "orbit_zoom_start_radius" in boat:
		zoom_start_radius = boat.orbit_zoom_start_radius
	if "orbit_height_offset" in boat:
		height_offset = boat.orbit_height_offset

	active = true
	yaw = 0.0
	pitch = deg_to_rad(20.0)  # start slightly above the horizon
	current_radius = clamp((inner_radius + outer_radius) * 0.5, inner_radius, outer_radius)
	global_position = _get_center()

	if camera:
		camera.current = true
	if cursor_light:
		cursor_light.visible = true

	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	ViewManager.player_in_control = false

	# =====================================================
	# AUDIO: FADE UP BGM / AMBIENCE
	# =====================================================
	if Engine.has_singleton("BgmManager") or get_node_or_null("/root/BgmManager"):
		BgmManager.set_loud(1.0)

	var ui = get_tree().get_first_node_in_group("boat_ui")
	if ui:
		ui.show_info(boat)

	_update_camera_transform()

	var start_radius = zoom_start_radius
	var end_radius = current_radius
	var tween = create_tween()
	tween.tween_method(_set_radius, start_radius, end_radius, zoom_duration) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func deactivate() -> void:
	active = false
	target = null

	if cursor_light:
		cursor_light.visible = false

	# =====================================================
	# AUDIO: FADE DOWN BGM / AMBIENCE
	# =====================================================
	if Engine.has_singleton("BgmManager") or get_node_or_null("/root/BgmManager"):
		BgmManager.set_quiet(1.0)

	var ui = get_tree().get_first_node_in_group("boat_ui")
	if ui:
		ui.hide_info()

	# --- ROUTE BACK TO TELESCOPE INSTEAD OF PLAYER ---
	var lighthouse = get_tree().get_first_node_in_group("lighthouse_view")
	if lighthouse and lighthouse.has_method("activate"):
		lighthouse.activate()
	else:
		ViewManager.return_to_player()


func _set_radius(r: float) -> void:
	current_radius = r
	_update_camera_transform()


func _process(_delta: float) -> void:
	if not active or not target:
		return
	global_position = _get_center()  # keep centered above the boat if it drifts
	_update_camera_transform()
	_update_cursor_light()


func _update_camera_transform() -> void:
	var pos = Vector3(
		current_radius * cos(pitch) * sin(yaw),
		current_radius * sin(pitch),
		current_radius * cos(pitch) * cos(yaw)
	)
	if camera:
		camera.position = pos
		camera.look_at(global_position, Vector3.UP)


func _update_cursor_light() -> void:
	if not cursor_light or not camera:
		return
	var mouse_pos = get_viewport().get_mouse_position()
	var dir = camera.project_ray_normal(mouse_pos)
	var look_target = cursor_light.global_position + dir * light_aim_distance
	cursor_light.look_at(look_target, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			current_radius = clamp(current_radius - zoom_step, inner_radius, outer_radius)
			pitch = clamp(pitch, _min_pitch(), deg_to_rad(pitch_max))
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			current_radius = clamp(current_radius + zoom_step, inner_radius, outer_radius)
			pitch = clamp(pitch, _min_pitch(), deg_to_rad(pitch_max))
	if event is InputEventMouseMotion and dragging:
		yaw -= event.relative.x * sensitivity
		pitch = clamp(pitch + event.relative.y * sensitivity, _min_pitch(), deg_to_rad(pitch_max))
	# --- PREVENT ESCAPE KEY FROM CASCADING ---
	if event.is_action_pressed("ui_cancel"):
		deactivate()
		get_viewport().set_input_as_handled()
