extends Panel

# Your existing array for PageDisplay
@export var pages: Array[Texture2D] = []

# NEW array specifically for the TextureRect inside ScrollContainer
@export var scroll_pages: Array[Texture2D] = []

@export var tab_buttons: Array[Button] = []


@onready var page_display: TextureRect = $PageDisplay

# TextureRect INSIDE the ScrollContainer
@onready var scroll_page_display: TextureRect = $ScrollContainer/ScrollTextureRect

@onready var scroll_container: ScrollContainer = $ScrollContainer


var current_page: int = 0

var dragging: bool = false
var drag_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	for i in tab_buttons.size():
		tab_buttons[i].pressed.connect(_go_to_page.bind(i))

	_update_page()


func _go_to_page(index: int) -> void:
	current_page = clamp(index, 0, max(tab_buttons.size() - 1, 0))
	_update_page()


func _update_page() -> void:

	# -----------------------------------
	# CHANGE THE NORMAL PageDisplay IMAGE
	# -----------------------------------
	if current_page < pages.size():
		page_display.texture = pages[current_page]


	# -----------------------------------
	# CHANGE THE IMAGE INSIDE
	# THE SCROLL CONTAINER
	# -----------------------------------
	if current_page < scroll_pages.size():
		scroll_page_display.texture = scroll_pages[current_page]


	# Reset scroll position to the top
	scroll_container.scroll_vertical = 0
	scroll_container.scroll_horizontal = 0


	# Disable currently selected button
	for i in tab_buttons.size():
		tab_buttons[i].disabled = (i == current_page)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = true
			drag_offset = get_global_mouse_position() - global_position
		else:
			dragging = false

	elif event is InputEventMouseMotion and dragging:
		global_position = get_global_mouse_position() - drag_offset
