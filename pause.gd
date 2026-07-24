extends Control

func _on_resume_button_pause_pressed() -> void: #unpause game
	if get_parent().has_method("toggle_pause"):
		get_parent().toggle_pause()
	else:
		get_tree().paused = false
		self.hide()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_quit_button_pause_pressed() -> void: #exit game
	get_tree().quit()

func _on_settings_button_pause_pressed(): #open settings
	hide()
	get_parent().get_node("settings_ingame").show()

func _on_restart_button_pause_pressed() -> void: #restart game
	get_tree().paused = false
	get_tree().reload_current_scene()
