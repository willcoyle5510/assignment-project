extends Control

@export var main_game_scene: String = "res://world.tcsn" #buttons take user to different scenes

func _on_play_button_pressed() -> void:
	get_tree().change_scene_to_file("res://tutorial_request.tscn")

func _on_quit_button_pressed() -> void:
	get_tree().quit()


func _on_settings_button_start_pressed() -> void:
	get_tree().change_scene_to_file("res://settings.tscn")
