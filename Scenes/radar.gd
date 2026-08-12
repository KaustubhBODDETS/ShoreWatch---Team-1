extends Control

@export var radar_range: float = 200.0
@export var marker_scene: PackedScene

@onready var ship_markers: Control = $ShipMarkers
@onready var radar_center: ColorRect = $RadarCenter

var radar_radius: float


func _ready() -> void:
	radar_radius = 400.0

	radar_center.position = (
		size / 2.0
		- radar_center.size / 2.0
	)
