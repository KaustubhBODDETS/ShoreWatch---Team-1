extends AudioStreamPlayer

@export var quiet_db: float = 0.0  # Volume when outside the scene
@export var loud_db: float = 3.0     # Volume inside the scene

var tween: Tween

func set_loud(fade_duration: float = 1.0) -> void:
	if tween:
		tween.kill() # Cancel any current fade
	
	tween = create_tween()
	tween.tween_property(self, "volume_db", loud_db, fade_duration)

func set_quiet(fade_duration: float = 1.0) -> void:
	if tween:
		tween.kill()
		
	tween = create_tween()
	tween.tween_property(self, "volume_db", quiet_db, fade_duration)
