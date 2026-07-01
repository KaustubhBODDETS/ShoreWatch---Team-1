extends Node3D

@export var fade_speed: float = 4.0

var target_opacity := 1.0

func reveal_fog():
	target_opacity = 0.1

func restore_fog():
	target_opacity = 1.0


func _process(delta):

	for child in get_children():

		if child is MeshInstance3D:

			var mat = child.get_active_material(0)

			if mat is ShaderMaterial:

				var current = mat.get_shader_parameter("opacity")

				current = lerp(
					current,
					target_opacity,
					fade_speed * delta
				)

				mat.set_shader_parameter(
					"opacity",
					current
				)
