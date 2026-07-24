extends Control

@onready var end_time_label = %end_time

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	if Global.final_time != "":
		end_time_label.text = "Final Time: " + Global.final_time
	else:
		end_time_label.text = "Final Time: 00:00:00"

func _on_restart_end_pressed() -> void: #restart game
	await get_tree().create_timer(0.1).timeout
	get_tree().change_scene_to_file("res://world.tscn")

func _on_menu_end_pressed() -> void: #go to start screen
	await get_tree().create_timer(0.1).timeout
	get_tree().change_scene_to_file("res://start.tscn")
