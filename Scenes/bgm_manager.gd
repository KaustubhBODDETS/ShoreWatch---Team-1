extends AudioStreamPlayer

@export var quiet_db: float = -15.0  # Volume when outside the scene
@export var loud_db: float = -10.0    # Volume inside the scene

@export var initial_delay: float = 20.0
@export var min_wait_time: float = 60.0
@export var max_wait_time: float = 120.0

# Assign your 5 tracks here in the Godot Inspector
@export var track_list: Array[AudioStream] = []

@onready var timed_player: AudioStreamPlayer = $TimedPlayer

var tween: Tween

func _ready() -> void:
	volume_db = quiet_db
	
	# Start continuous audio if it isn't set to Autostart
	if not playing:
		play()
		
	_start_timed_audio_loop()

func _start_timed_audio_loop() -> void:
	if not timed_player or track_list.is_empty():
		push_warning("BgmManager: Missing TimedPlayer or track_list is empty!")
		return
		
	# 1. Wait initial delay after game start
	await get_tree().create_timer(initial_delay).timeout
	
	while true:
		# 2. Pick a random track from the array and set it to the player
		timed_player.stream = track_list.pick_random()
		
		# 3. Play periodic track on the child node
		timed_player.play()
		
		# 4. Wait until periodic track finishes completely
		await timed_player.finished
		
		# 5. Wait random delay between min_wait_time and max_wait_time
		var random_delay := randf_range(min_wait_time, max_wait_time)
		await get_tree().create_timer(random_delay).timeout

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
