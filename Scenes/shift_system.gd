extends Control

# ============================================================
# SHIFT SETTINGS
# ============================================================
const MAX_SHIFTS := 3
const REAL_SECONDS_PER_GAME_MINUTE := 0.1
# Time spent showing the brief "DAY XX" banner
const DAY_START_DELAY := 2.5

# Time spent showing the score/stats summary at shift end
const SHIFT_END_DELAY := 6.0

# ============================================================
# SHIFT DIFFICULTY
# ============================================================
const SHIP_SPEED_MULTIPLIERS := [1.0, 1.5, 2.0]
const SPAWN_INTERVALS := [60.0, 45.0, 30.0]

# ============================================================
# STATE TRACKING
# ============================================================
var day: int = 1
var hour: int = 0
var minute: int = 0
var shift_running: bool = false
var clock_timer: float = 0.0

var is_main_menu: bool = true
var game_paused: bool = false
var all_shifts_finished: bool = false

# ============================================================
# SIGNALS
# ============================================================
signal shift_started(day: int)
signal shift_ended(day: int)
signal shift_changed(day: int)
signal ship_speed_changed(multiplier: float)
signal spawn_speed_changed(interval: float)

# ============================================================
# UI REFERENCES
# ============================================================
@onready var clock_label: Label = $ClockLabel

# Day Start & Shift End Overlays
@onready var day_start_screen: TextureRect = $DayStart
@onready var day_start_label: Label = $DayStart/DayStartLabel
@onready var shift_end_screen: TextureRect = $ShiftEnd
@onready var shift_end_label: RichTextLabel = $ShiftEnd/ShiftEndLabel

# Menu Elements
@onready var pause_menu: TextureRect = $PauseMenu
@onready var menu_center: CenterContainer = $PauseMenu/MenuCenter
@onready var menu_title: Label = $PauseMenu/MenuCenter/MenuBox/MenuTitle
@onready var resume_button: Button = $PauseMenu/MenuCenter/MenuBox/Resume
@onready var restart_button: Button = $PauseMenu/MenuCenter/MenuBox/Restart
@onready var controls_button: Button = $PauseMenu/MenuCenter/MenuBox/Controls
@onready var exit_button: Button = $PauseMenu/MenuCenter/MenuBox/Exit

# Controls Panel
@onready var controls_panel: TextureRect = $PauseMenu/ControlsPanel
@onready var controls_label: Label = $PauseMenu/ControlsPanel/ControlsLabel


# ============================================================
# READY (Boots into Title Screen)
# ============================================================
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ship_speed_changed.connect(_on_ship_speed_changed)
	spawn_speed_changed.connect(_on_spawn_speed_changed)

	# Text alignment
	shift_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shift_end_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	day_start_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	day_start_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	# Hide gameplay overlays
	day_start_screen.visible = false
	shift_end_screen.visible = false
	clock_label.visible = false
	controls_panel.visible = false

	# Connect button signals
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	controls_button.pressed.connect(_on_controls_pressed)
	exit_button.pressed.connect(_on_exit_pressed)

	# Lock the simulation and display the main start screen
	_show_main_menu()


# ============================================================
# MENU STATES
# ============================================================
func _show_main_menu() -> void:
	is_main_menu = true
	game_paused = true
	get_tree().paused = true

	# Reset game loop progression back to Day 1
	day = 1
	all_shifts_finished = false

	menu_title.text = " "
	resume_button.text = "-PLAY-"
	restart_button.visible = false # Cleanly hidden via VBoxContainer

	pause_menu.visible = true
	menu_center.visible = true
	controls_panel.visible = false
	pause_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func pause_game() -> void:
	if is_main_menu:
		return

	var radar_node = get_tree().get_first_node_in_group("radar_ui")
	if radar_node:
		radar_node.visible = false

	game_paused = true
	menu_title.text = " "
	resume_button.text = "-RESUME-"
	restart_button.visible = true

	pause_menu.visible = true
	menu_center.visible = true
	controls_panel.visible = false
	pause_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = true


func resume_game() -> void:
	game_paused = false
	pause_menu.visible = false
	pause_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_panel.visible = false
	get_tree().paused = false

	var orbit = get_tree().get_first_node_in_group("boat_orbit")
	var radar = get_tree().get_first_node_in_group("radar_ui")
	if (orbit and orbit.get("active")) or (radar and radar.visible):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		var player = get_tree().get_root().find_child("player", true, false)
		if player and player.has_method("capture_mouse"):
			player.capture_mouse()
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


# ============================================================
# START SHIFT / GAMEPLAY LOOP
# ============================================================
func start_shift() -> void:
	shift_running = true
	hour = 0
	minute = 0
	clock_timer = 0.0

	day_start_screen.visible = false
	shift_end_screen.visible = false

	var player = get_tree().get_root().find_child("player", true, false)
	if player and player.has_method("capture_mouse"):
		player.capture_mouse()
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	clock_label.visible = true
	update_clock()

	# Difficulty multipliers
	var index := day - 1
	ship_speed_changed.emit(SHIP_SPEED_MULTIPLIERS[index])
	spawn_speed_changed.emit(SPAWN_INTERVALS[index])

	var spawner = get_tree().get_first_node_in_group("ship_spawner")
	if spawner and spawner.has_method("clear_and_respawn_boats"):
		spawner.clear_and_respawn_boats()

	shift_started.emit(day)
	shift_changed.emit(day)


func _process(delta: float) -> void:
	if not shift_running or game_paused:
		return

	clock_timer += delta
	if clock_timer >= REAL_SECONDS_PER_GAME_MINUTE:
		clock_timer -= REAL_SECONDS_PER_GAME_MINUTE
		minute += 1

		if minute >= 60:
			minute = 0
			hour += 1

		update_clock()

		if hour >= 6:
			end_shift()


func update_clock() -> void:
	clock_label.text = "DAY %02d - %02d:%02d" % [day, hour, minute]

	# Shift progression (0.0 at midnight to 1.0 at 6:00 AM)
	var total_minutes: float = (hour * 60.0) + float(minute)
	var progress: float = clamp(total_minutes / 360.0, 0.0, 1.0)

	var env_ctrl = get_tree().get_first_node_in_group("environment_controller")
	if env_ctrl and env_ctrl.has_method("update_time_of_day"):
		env_ctrl.update_time_of_day(progress)


func end_shift() -> void:
	var radar = get_tree().get_first_node_in_group("radar_ui")
	if radar and radar.has_method("close_radar"):
		radar.close_radar()
	elif radar:
		radar.visible = false

	if not shift_running:
		return

	shift_running = false
	hour = 6
	minute = 0
	update_clock()
	shift_ended.emit(day)

	# Fetch statistics
	var current_score: int = 0
	var ships_reached: int = 0
	var ships_failed: int = 0

	var score_mgr = get_tree().get_first_node_in_group("score_manager")
	if score_mgr:
		current_score = int(score_mgr.get("score"))

	if radar:
		ships_reached = int(radar.get("ships_reached_final_destination"))
		ships_failed = int(radar.get("ships_despawned"))

	# Big header (size 120), smaller stats (size 60)
	var stats_display := "[center][font_size=120]SHIFT END\nDAY %02d COMPLETE[/font_size]\n\n[font_size=60]SCORE: %d\nSHIPS SUCCESSFULLY REACHED: %d\nSHIPS FAILED: %d[/font_size][/center]" % [
		day,
		current_score,
		ships_reached,
		ships_failed
	]

	# --------------------------------------------------------
	# FINAL SHIFT
	# --------------------------------------------------------
	if day >= MAX_SHIFTS:
		shift_end_label.text = stats_display
		shift_end_screen.visible = true

		await get_tree().create_timer(SHIFT_END_DELAY, true).timeout

		shift_end_screen.visible = false
		clock_label.visible = false
		all_shifts_finished = true
		_show_main_menu()
		return

	# --------------------------------------------------------
	# NORMAL SHIFT END
	# --------------------------------------------------------
	shift_end_label.text = stats_display
	shift_end_screen.visible = true

	await get_tree().create_timer(SHIFT_END_DELAY, true).timeout

	# Next day transition
	day += 1
	day_start_label.text = "DAY %02d" % day
	shift_end_screen.visible = false
	day_start_screen.visible = true

	await get_tree().create_timer(DAY_START_DELAY, true).timeout

	start_shift()


# ============================================================
# ESC KEY HIERARCHY
# ============================================================
func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if is_main_menu:
			if controls_panel.visible:
				controls_panel.visible = false
				menu_center.visible = true # Corrected: restores the buttons
				get_viewport().set_input_as_handled()
			return

		# 1. Boat Orbit View -> Exit to Telescope
		var orbit = get_tree().get_first_node_in_group("boat_orbit")
		if orbit and orbit.get("active") == true:
			if orbit.has_method("deactivate"):
				orbit.deactivate()
			get_viewport().set_input_as_handled()
			return

		# 2. Lighthouse Telescope View -> Exit to Radar
		var lighthouse = get_tree().get_first_node_in_group("lighthouse_view")
		if lighthouse and lighthouse.get("active") == true:
			if lighthouse.has_method("deactivate"):
				lighthouse.deactivate(true)
			get_viewport().set_input_as_handled()
			return

		# 3. Radar UI -> Exit to Player
		var radar = get_tree().get_first_node_in_group("radar_ui")
		if radar and radar.visible:
			if radar.has_method("close_radar"):
				radar.close_radar()
			else:
				radar.visible = false
			get_viewport().set_input_as_handled()
			return

		# 4. Controls Sub-Panel -> Return to Pause Menu
		if controls_panel.visible:
			controls_panel.visible = false
			menu_center.visible = true # Bring back the buttons
			get_viewport().set_input_as_handled()
			return

		# 5. Normal Gameplay -> Toggle Pause
		if game_paused:
			resume_game()
		else:
			pause_game()

		get_viewport().set_input_as_handled()


# ============================================================
# BUTTON HANDLERS
# ============================================================
func _on_resume_pressed() -> void:
	if all_shifts_finished:
		get_tree().paused = false
		get_tree().reload_current_scene()

		# Reset Radar Stats (Ships passed / failed counters)
		var radar = get_tree().get_first_node_in_group("radar_ui")
		if radar and radar.has_method("reset_radar_stats"):
			radar.reset_radar_stats()

		get_tree().paused = false
		get_tree().reload_current_scene()
		return

	if is_main_menu:
		# If normal start, just start the game normally
		is_main_menu = false
		game_paused = false
		pause_menu.visible = false
		pause_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
		get_tree().paused = false

		# Show Day 1 splash
		day_start_label.text = "DAY %02d" % day
		day_start_screen.visible = true
		await get_tree().create_timer(DAY_START_DELAY, true).timeout
		start_shift()
	else:
		resume_game()


func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_controls_pressed() -> void:
	menu_center.visible = false # Hide only the buttons
	controls_panel.visible = true # Show the controls panel


func _on_exit_pressed() -> void:
	get_tree().paused = false
	get_tree().quit()


func _on_ship_speed_changed(multiplier: float) -> void:
	var spawner = get_tree().get_first_node_in_group("ship_spawner")
	if spawner and spawner.has_method("set_ship_speed_multiplier"):
		spawner.set_ship_speed_multiplier(multiplier)


func _on_spawn_speed_changed(interval: float) -> void:
	var spawner = get_tree().get_first_node_in_group("ship_spawner")
	if spawner and spawner.has_method("set_spawn_interval"):
		spawner.set_spawn_interval(interval)
