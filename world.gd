extends Node3D

@onready var pause_menu = $pause
@onready var hud_ui = $hud/hud_ui
@onready var lap_label = $hud/hud_ui/lap_label
@onready var time_label = $hud/hud_ui/time_label
@onready var countdown_label = $hud/hud_ui/countdown_label
@onready var ready_button = $hud/hud_ui/ready_button
@onready var player = $player_1

#race variables
var race_active = false
var lap_count = 0
var total_laps = 3
var passed_checkpoint = false
var start_time = 0.0
var counting_down = false
var waiting_for_ready = false

func _ready() -> void: #on start
	$player_1/start_screen_music.play()
	pause_menu.hide()
	ready_button.hide() 
	hud_ui.modulate.a = 1.0 
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	lap_label.text = "Lap: 0/" + str(total_laps)
	time_label.text = "00:00:00"
	countdown_label.text = ""

func _process(_delta):
	if Input.is_action_just_pressed("Pause"): 
		toggle_pause()
	
	if race_active:
		update_timer_display()
	
	if $player_1.inside_boost_zone or $player_1.inside_jump_zone:
		$hud/hud_ui/press_space_hud.show()
	else:
		$hud/hud_ui/press_space_hud.hide()

func update_timer_display(): #game timer
	var total_msec = Time.get_ticks_msec() - start_time
	var mins = int(total_msec / 60000)
	var secs = int(total_msec / 1000) % 60
	var msecs = int(total_msec % 1000) / 10
	time_label.text = str(mins).pad_zeros(2) + ":" + str(secs).pad_zeros(2) + ":" + str(msecs).pad_zeros(2)

func toggle_pause(): #pause
	var is_paused = !get_tree().paused
	get_tree().paused = is_paused
	pause_menu.visible = is_paused
	
	if is_paused:
		hud_ui.modulate.a = 0.3
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		if not waiting_for_ready:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		hud_ui.modulate.a = 1.0

func _on_start_finish_body_entered(body: Node3D) -> void: #lap/finish code
	if body.name == "player_1":
		if not race_active and not counting_down and not waiting_for_ready:
			show_ready_prompt()
		elif passed_checkpoint:
			complete_lap()

func show_ready_prompt(): #ready to race hud display code
	waiting_for_ready = true
	ready_button.show()
	countdown_label.text = "Ready?"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if player:
		player.process_mode = Node.PROCESS_MODE_DISABLED

func _on_ready_button_pressed() -> void:
	ready_button.hide()
	waiting_for_ready = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED 
	start_countdown()

func start_countdown():
	counting_down = true
	countdown_label.text = "3"
	await get_tree().create_timer(1.0).timeout
	countdown_label.text = "2"
	await get_tree().create_timer(1.0).timeout
	countdown_label.text = "1"
	await get_tree().create_timer(1.0).timeout
	countdown_label.text = "GO!"
	
	if player:
		player.process_mode = Node.PROCESS_MODE_INHERIT
		
	race_active = true
	start_time = Time.get_ticks_msec()
	lap_count = 1
	lap_label.text = "Lap: 1/" + str(total_laps)
	
	await get_tree().create_timer(0.5).timeout
	countdown_label.text = ""
	counting_down = false

func _on_checkpoint_body_entered(body: Node3D) -> void: #makes sure that the car does a lap before finishing
	if body.name == "player_1":
		passed_checkpoint = true

func complete_lap(): #finishing lap
	lap_count += 1
	passed_checkpoint = false 
	if lap_count > total_laps:
		finish_race()
	else:
		lap_label.text = "Lap: " + str(lap_count) + "/" + str(total_laps)

func finish_race(): #finishing race
	race_active = false
	lap_label.text = "FINISHED!"
	Global.final_time = time_label.text
	get_tree().call_deferred("change_scene_to_file", "res://end.tscn")
