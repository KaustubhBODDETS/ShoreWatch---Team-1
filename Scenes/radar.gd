extends Control

@export var radar_range: float = 200.0
@export var marker_scene: PackedScene

@onready var ship_markers: Control = $ShipMarkers
@onready var radar_center: ColorRect = $RadarCenter

var radar_radius: float
var ship_markers_map: Dictionary = {}


func _ready() -> void:

	# Radius of the circular radar
	radar_radius = min(size.x, size.y) / 2.0

	# Put lighthouse marker exactly at radar center
	radar_center.position = (
		size / 2.0
		- radar_center.size / 2.0
	)


func create_marker_for_ship(ship: Node3D) -> Control:

	var marker = marker_scene.instantiate()

	ship_markers.add_child(marker)

	ship_markers_map[ship] = marker

	return marker


func _process(_delta: float) -> void:

	var ships = get_tree().get_nodes_in_group("ship")

	for ship in ships:

		if not is_instance_valid(ship):
			continue

		if not ship_markers_map.has(ship):
			create_marker_for_ship(ship)

		update_ship_marker(ship)


func update_ship_marker(ship: Node3D) -> void:

	var marker = ship_markers_map[ship]

	# =========================================
	# SHIP POSITION
	# =========================================

	var relative_position = ship.global_position

	# Convert 3D world coordinates to 2D radar coordinates
	var radar_vector = Vector2(
		relative_position.x,
		-relative_position.z
	)

	var distance = radar_vector.length()

	if distance == 0.0:
		return


	# =========================================
	# DISTANCE FROM LIGHTHOUSE
	# =========================================

	var normalized_distance = min(
		distance / radar_range,
		1.0
	)


	# =========================================
	# POSITION ON CIRCULAR RADAR
	# =========================================

	var radar_position = (
		radar_vector.normalized()
		* normalized_distance
		* radar_radius
	)

	# Radar center + ship offset
	marker.position = size / 2.0 + radar_position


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
