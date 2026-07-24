extends Control

@onready var volume_slider = $VBoxContainer/volume_slider
@onready var fullscreen_toggle = $VBoxContainer/fullscreen_toggle

func _ready() -> void:
	$return_button_settings.pressed.connect(_on_return_button_settings_pressed)
	
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	var is_fullscreen = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fullscreen_toggle.button_pressed = is_fullscreen
	
	var master_bus = AudioServer.get_bus_index("Master")
	var volume_db = AudioServer.get_bus_volume_db(master_bus)
	volume_slider.value = db_to_linear(volume_db)

func _on_fullscreen_toggle_toggled(toggled_on: bool) -> void: #fullscreen mode
	if toggled_on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)

func _on_volume_slider_value_changed(value: float) -> void: #change volume
	var master_bus = AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(master_bus, linear_to_db(value))

func _on_return_button_settings_pressed() -> void: #go to pause menu
	await get_tree().create_timer(0.1, true).timeout
	hide()
	var pause_node = get_parent().get_node_or_null("pause")
	if pause_node:
		pause_node.show()
