extends Panel
# Attach directly to the ManualWindow Panel node.

@export var pages: Array[Texture2D] = []
@export_multiline var page_texts: Array[String] = []
@export var tab_buttons: Array[Button] = []

@onready var page_display: TextureRect = $PageDisplay
@onready var page_text: RichTextLabel = $ScrollContainer/RichTextLabel

var current_page: int = 0
var dragging: bool = false
var drag_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	for i in tab_buttons.size():
		tab_buttons[i].pressed.connect(_go_to_page.bind(i))

	_update_page()


func _go_to_page(index: int) -> void:
	current_page = clamp(index, 0, max(pages.size() - 1, 0))
	_update_page()


func _update_page() -> void:
	if pages.is_empty():
		return

	# Update image
	page_display.texture = pages[current_page]

	# Update text
	if current_page < page_texts.size():
		page_text.text = page_texts[current_page]
	else:
		page_text.text = ""

	# Reset scrolling to the top
	$ScrollContainer.scroll_vertical = 0

	# Disable the currently selected tab
	for i in tab_buttons.size():
		tab_buttons[i].disabled = (i == current_page)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = true
			drag_offset = get_global_mouse_position() - global_position
		else:
			dragging = false

	if event is InputEventMouseMotion and dragging:
		global_position = get_global_mouse_position() - drag_offset
