extends Node3D

@export var fog_scene: PackedScene

@export var grid_size_x: int = 10
@export var grid_size_z: int = 10

@export var spacing: float = 55.0

func _ready():

	randomize()

	var offset_x = (grid_size_x - 1) * spacing * 0.5
	var offset_z = (grid_size_z - 1) * spacing * 0.5

	for x in range(grid_size_x):
		for z in range(grid_size_z):

			var fog = fog_scene.instantiate()

			fog.position = Vector3(
				x * spacing - offset_x,
				randf_range(-0.3, 0.3),
				z * spacing - offset_z
			)

			fog.rotation.y = randf_range(0.0, TAU)

			var s = randf_range(0.85, 1.2)
			fog.scale = Vector3.ONE * s

			add_child(fog)

			# Give every fog plane a different animation offset
			for child in fog.get_children():

				if child is MeshInstance3D:

					var material = child.get_active_material(0)

					if material and material is ShaderMaterial:

						material = material.duplicate()
						child.set_surface_override_material(0, material)

						material.set_shader_parameter(
							"uv_offset",
							randf()
						)
