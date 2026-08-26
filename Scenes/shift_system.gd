extends Control


# ============================================================
# SHIFT SETTINGS
# ============================================================

const MAX_SHIFTS := 3

# 1 real second = 1 in-game minute
const REAL_SECONDS_PER_GAME_MINUTE := 1.0

# Time spent showing Day Start / Shift End screens
const SCREEN_DELAY := 3.0


# ============================================================
# SHIFT DIFFICULTY
# ============================================================

const SHIP_SPEED_MULTIPLIERS := [1.0, 1.25, 1.5]

# Lower value = faster spawning
const SPAWN_INTERVALS := [5.0, 4.0, 3.0]


# ============================================================
# CURRENT SHIFT STATE
# ============================================================

var day: int = 1
var hour: int = 0
var minute: int = 0


var shift_running: bool = false
var clock_timer: float = 0.0


# ============================================================
# PAUSE STATE
# ============================================================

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


# Day Start

@onready var day_start_screen: TextureRect = $DayStart
@onready var day_start_label: Label = $DayStart/DayStartLabel


# Shift End

@onready var shift_end_screen: TextureRect = $ShiftEnd
@onready var shift_end_label: Label = $ShiftEnd/ShiftEndLabel


# Pause Menu

@onready var pause_menu: ColorRect = $PauseMenu

@onready var resume_button: Button = $PauseMenu/MenuCenter/MenuBox/Resume
@onready var restart_button: Button = $PauseMenu/MenuCenter/MenuBox/Restart
@onready var controls_button: Button = $PauseMenu/MenuCenter/MenuBox/Controls
@onready var exit_button: Button = $PauseMenu/MenuCenter/MenuBox/Exit


# Controls Panel

@onready var controls_panel: ColorRect = $PauseMenu/ControlsPanel
@onready var controls_label: Label = $PauseMenu/ControlsPanel/ControlsLabel


# ============================================================
# READY
# ============================================================

func _ready() -> void:

	# Continue processing even when the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS

	# --------------------------------------------------------
	# Initial UI state
	# --------------------------------------------------------

	day_start_screen.visible = true
	shift_end_screen.visible = false
	clock_label.visible = false

	pause_menu.visible = false
	pause_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_panel.visible = false

	# --------------------------------------------------------
	# Initial game state
	# --------------------------------------------------------

	day = 1
	hour = 0
	minute = 0
	clock_timer = 0.0

	day_start_label.text = "DAY %02d" % day

	# --------------------------------------------------------
	# Centre the Shift End text
	# --------------------------------------------------------

	shift_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shift_end_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	# Also centre Day Start text
	day_start_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	day_start_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	# --------------------------------------------------------
	# Connect buttons
	# --------------------------------------------------------

	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	controls_button.pressed.connect(_on_controls_pressed)
	exit_button.pressed.connect(_on_exit_pressed)

	# --------------------------------------------------------
	# Start Day 1
	# --------------------------------------------------------

	await get_tree().create_timer(
		SCREEN_DELAY,
		true
	).timeout

	start_shift()


# ============================================================
# START SHIFT
# ============================================================

func start_shift() -> void:

	shift_running = true

	hour = 0
	minute = 0
	clock_timer = 0.0

	day_start_screen.visible = false
	shift_end_screen.visible = false

	clock_label.visible = true

	update_clock()

	# --------------------------------------------------------
	# Apply shift difficulty
	# --------------------------------------------------------

	var index := day - 1

	ship_speed_changed.emit(
		SHIP_SPEED_MULTIPLIERS[index]
	)

	spawn_speed_changed.emit(
		SPAWN_INTERVALS[index]
	)

	shift_started.emit(day)
	shift_changed.emit(day)


# ============================================================
# CLOCK
# ============================================================

func _process(delta: float) -> void:

	if not shift_running:
		return

	if game_paused:
		return

	clock_timer += delta

	if clock_timer >= REAL_SECONDS_PER_GAME_MINUTE:

		clock_timer -= REAL_SECONDS_PER_GAME_MINUTE

		minute += 1

		if minute >= 60:
			minute = 0
			hour += 1

		update_clock()

		# Shift ends at 06:00

		if hour >= 6:
			end_shift()


# ============================================================
# UPDATE CLOCK
# ============================================================

func update_clock() -> void:

	clock_label.text = "DAY %02d - %02d:%02d" % [
		day,
		hour,
		minute
	]


# ============================================================
# END SHIFT
# ============================================================

func end_shift() -> void:

	if not shift_running:
		return

	shift_running = false

	hour = 6
	minute = 0

	update_clock()

	shift_ended.emit(day)

	# --------------------------------------------------------
	# FINAL SHIFT
	# --------------------------------------------------------

	if day >= MAX_SHIFTS:

		shift_end_label.text = "SHIFT END\nDAY %02d COMPLETE" % day

		shift_end_screen.visible = true

		# Wait before showing the pause/restart menu
		await get_tree().create_timer(
			SCREEN_DELAY,
			true
		).timeout

		# Hide the shift end screen
		shift_end_screen.visible = false

		clock_label.visible = false

		# Show pause menu
		pause_menu.visible = true

		# The game is effectively finished.
		all_shifts_finished = true
		game_paused = true
		get_tree().paused = true

		return


	# --------------------------------------------------------
	# NORMAL SHIFT END
	# --------------------------------------------------------

	shift_end_label.text = "SHIFT END\nDAY %02d COMPLETE" % day

	shift_end_screen.visible = true

	await get_tree().create_timer(
		SCREEN_DELAY,
		true
	).timeout

	# --------------------------------------------------------
	# NEXT DAY
	# --------------------------------------------------------

	day += 1

	day_start_label.text = "DAY %02d" % day

	shift_end_screen.visible = false
	day_start_screen.visible = true

	await get_tree().create_timer(
		SCREEN_DELAY,
		true
	).timeout

	start_shift()


# ============================================================
# ESC KEY / PAUSE
# ============================================================

func _unhandled_key_input(event: InputEvent) -> void:

	if event.is_action_pressed("ui_cancel"):

		# ----------------------------------------------------
		# If Controls is open:
		# ESC returns to Pause Menu
		# ----------------------------------------------------

		if controls_panel.visible:

			controls_panel.visible = false
			pause_menu.visible = true

			return

		# ----------------------------------------------------
		# If game is paused:
		# ESC resumes
		# ----------------------------------------------------

		if game_paused:

			resume_game()

		# ----------------------------------------------------
		# Otherwise pause the game
		# ----------------------------------------------------

		else:

			pause_game()


# ============================================================
# PAUSE GAME
# ============================================================

func pause_game() -> void:

	game_paused = true

	pause_menu.visible = true
	pause_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	controls_panel.visible = false

	get_tree().paused = true


# ============================================================
# RESUME GAME
# ============================================================

func resume_game() -> void:

	game_paused = false

	pause_menu.visible = false
	pause_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_panel.visible = false

	get_tree().paused = false


# ============================================================
# PAUSE MENU BUTTONS
# ============================================================

func _on_resume_pressed() -> void:

	if all_shifts_finished:
		get_tree().paused = false
		get_tree().reload_current_scene()
	else:
		resume_game()


func _on_restart_pressed() -> void:

	# Restart the game.
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_controls_pressed() -> void:

	pause_menu.visible = false
	controls_panel.visible = true


func _on_exit_pressed() -> void:

	get_tree().paused = false
	get_tree().quit()
