@tool
extends Node3D

@export var generate := false:
	set(value):
		if value:
			create_ocean()

@export var width := 20
@export var length := 20
@export var tile_size := 2.0

var water_tile = preload("res://Scenes/water_tile.tscn")

func create_ocean():
	for child in get_children():
		child.free()

	for x in range(width):
		for z in range(length):
			var tile = water_tile.instantiate()

			tile.position = Vector3(
				(x - width / 2.0) * tile_size,
				0,
				(z - length / 2.0) * tile_size
			)

			add_child(tile)

			if get_tree().edited_scene_root:
				tile.owner = get_tree().edited_scene_root
