@tool
extends Camera3D
@onready var ray = $RayCast3D
@onready var spotlight: SpotLight3D = $"../../../LighthouseViewPivot/LighthouseCamera/LighthouseSpotlight"
@export var post_processing := true:
	set(p):
		if p:
			$Postprocess.show()
			post_processing = p
			var a = Vector3(-1, 1, 0).normalized()
			var b = Vector3(1, 0, 0).normalized()
			print("dot: ", a.dot(b))
		else:
			$Postprocess.hide()
			post_processing = p
			
func _ready() -> void:
	if not Engine.is_editor_hint():
		ViewManager.register_player_camera(self)

func _process(_delta):
	if ray.is_colliding() and Input.is_action_just_pressed("interact"):
		var collider = ray.get_collider()

		# Check by name or by group
		if collider.name == "RadarMonitor":
			get_tree().change_scene_to_file("res://scenes/RadarView.tscn")
		elif collider.name == "EyepieceMonitor":
			var lighthouse_view = get_tree().get_first_node_in_group("lighthouse_view")
			if lighthouse_view:
				lighthouse_view.activate()

#this should come up
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("spotlight_toggle"):
		spotlight.visible = !spotlight.visible
