extends Control

@onready var volume_slider = $VBoxContainer/volume_slider
@onready var fullscreen_toggle = $VBoxContainer/fullscreen_toggle
@onready var click_sound = $click

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	var is_fullscreen = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fullscreen_toggle.button_pressed = is_fullscreen #fullscreen mode
	
	var master_bus = AudioServer.get_bus_index("Master")
	var volume_db = AudioServer.get_bus_volume_db(master_bus)
	volume_slider.value = db_to_linear(volume_db)

func _on_fullscreen_toggle_toggled(toggled_on: bool) -> void:
	if toggled_on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)

func _on_volume_slider_value_changed(value: float) -> void: #changes volume
	var master_bus = AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(master_bus, linear_to_db(value))

func _on_return_button_settings_pressed() -> void: #returns to the start screen
	await get_tree().create_timer(0.1).timeout
	get_tree().change_scene_to_file("res://start.tscn")
