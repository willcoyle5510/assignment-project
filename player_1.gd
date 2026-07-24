extends CharacterBody3D

#game physics
const MAX_SPEED = 30.0
const BOOST_SPEED = 80.0
const ACCELERATION = 30.0
const DRAG = 20.0
const TURN_SPEED = 3.0
const MIN_TURN_SPEED = 0.2
const JUMP_HEIGHT = 5.0
const JUMP_DISTANCE = 35.0

#track and jump
const TRACK_FORWARD = Vector3(1, 0, 0)
const MAX_JUMP_ANGLE = 15.0

#engine
const MIN_ENGINE_PITCH = 1.0
const MAX_ENGINE_PITCH = 2.5
const BOOST_ENGINE_PITCH = 3.0

#variables
var jumping = false
var current_max_speed = MAX_SPEED
var inside_boost_zone = false
var inside_jump_zone = false
var jump_velocity_buffer = Vector3.ZERO

#wheel and lap data
var wheel_radius = 0.4
var wheel_roll = 0.0
var current_steering = 0.0
var laps_completed = 0

#Node references
@onready var wheel_fl = $"race/wheel-front-left"
@onready var wheel_fr = $"race/wheel-front-right"
@onready var wheel_rl = $"race/wheel-back-left"
@onready var wheel_rr = $"race/wheel-back-right"
@onready var car_visuals = $"race"
@onready var ground_ray = $RayCast3D

@onready var engine_sound = $engine_sound
@onready var countdown_sound = $countdown
@onready var wall_collision = $wall_collision

func _ready() -> void:
	engine_sound.play() #start engine noise on spawn

func play_countdown() -> void:
	countdown_sound.play() #triggered by world countdown

func _physics_process(delta: float) -> void:
	# Handle Air Physics
	if not is_on_floor():
		velocity += get_gravity() * delta #apply gravity
		if jumping:
			velocity.x = jump_velocity_buffer.x #maintain jump momentum
			velocity.z = jump_velocity_buffer.z
	else:
		if jumping and velocity.y <= 0:
			jumping = false #reset jump state when landing
			jump_velocity_buffer = Vector3.ZERO

	if Input.is_action_just_pressed("Action"):
		if inside_boost_zone:
			current_max_speed = BOOST_SPEED #apply speed boost
			var forward_dir = -transform.basis.z
			velocity.x = forward_dir.x * BOOST_SPEED
			velocity.z = forward_dir.z * BOOST_SPEED
		if inside_jump_zone:
			perform_calculated_jump() #trigger the scripted jump

	#movement input logic
	var forward_dir = -transform.basis.z
	var move_input = Input.get_action_strength("Forward") - Input.get_action_strength("Backward")
	var turn_input = Input.get_action_strength("Right") - Input.get_action_strength("Left")

	if not jumping:
		var horizontal_velocity = Vector3(velocity.x, 0, velocity.z)
		var forward_speed = horizontal_velocity.dot(forward_dir)

		#acceleration and drag
		if move_input != 0:
			var target_speed = move_input * current_max_speed
			forward_speed = move_toward(forward_speed, target_speed, ACCELERATION * delta)
		else:
			forward_speed = move_toward(forward_speed, 0, DRAG * delta)

		#steering logic
		var speed = abs(forward_speed)
		if speed > MIN_TURN_SPEED:
			var direction = sign(forward_speed)
			var speed_factor = 1.0 - clamp(speed / current_max_speed, 0, 1) * 0.3
			rotation.y -= turn_input * TURN_SPEED * direction * speed_factor * delta
		
		#apply velocity
		velocity.x = forward_dir.x * forward_speed
		velocity.z = forward_dir.z * forward_speed
		
		if is_on_floor() and velocity.y >= 0:
			velocity.y = -0.1 #keep car snapped to floor
	
	#move the car and check for wall hits
	var collided = move_and_slide()
	if collided and is_on_wall() and velocity.length() > 5.0:
		if not wall_collision.playing:
			wall_collision.play() #play crash sound

	#update visuals and audio
	update_engine_sound()
	animate_wheels(turn_input, delta)
	tilt_with_terrain(delta)

func update_engine_sound() -> void:
	var speed = Vector3(velocity.x, 0, velocity.z).length()
	var top_pitch_limit = MAX_ENGINE_PITCH
	if current_max_speed > MAX_SPEED:
		top_pitch_limit = BOOST_ENGINE_PITCH
	
	#sync engine pitch with current speed
	var pitch_ratio = clamp(speed / current_max_speed, 0.0, 1.0)
	var target_pitch = lerp(MIN_ENGINE_PITCH, top_pitch_limit, pitch_ratio)
	engine_sound.pitch_scale = lerp(engine_sound.pitch_scale, target_pitch, 0.1)

#special ability functions
func _on_jump_pad_body_entered(body: Node3D) -> void:
	if body.name == "player_1" or body == self:
		inside_jump_zone = true

func _on_jump_pad_body_exited(body: Node3D) -> void:
	if body.name == "player_1" or body == self:
		inside_jump_zone = false

func _on_speed_boost_body_entered(body: Node3D) -> void:
	if body.name == "player_1" or body == self:
		inside_boost_zone = true

func _on_speed_boost_body_exited(body: Node3D) -> void:
	if body.name == "player_1" or body == self:
		inside_boost_zone = false

func _on_speed_boost_end_body_entered(body: Node3D) -> void:
	if body.name == "player_1" or body == self:
		current_max_speed = MAX_SPEED #return to normal speed limit

func perform_calculated_jump() -> void:
	jumping = true
	inside_jump_zone = false
	
	#calculate physics arc
	var g = get_gravity().length()
	var v_y = sqrt(2 * g * JUMP_HEIGHT) #vertical velocity needed
	var total_time = (v_y / g) * 2
	var v_x = JUMP_DISTANCE / total_time #forward velocity needed
	
	var car_forward = -transform.basis.z
	car_forward.y = 0
	car_forward = car_forward.normalized()
	
	#clamp jump direction to track limits
	var angle_to_track = TRACK_FORWARD.signed_angle_to(car_forward, Vector3.UP)
	var clamped_angle = clamp(angle_to_track, deg_to_rad(-MAX_JUMP_ANGLE), deg_to_rad(MAX_JUMP_ANGLE))
	var jump_dir = TRACK_FORWARD.rotated(Vector3.UP, clamped_angle)
	
	velocity.y = v_y
	jump_velocity_buffer = Vector3(jump_dir.x * v_x, 0, jump_dir.z * v_x)

func animate_wheels(turn_input: float, delta: float) -> void:
	#rotate wheels based on distance moved
	var horizontal_velocity = Vector3(velocity.x, 0, velocity.z)
	var move_speed = horizontal_velocity.length()
	var rolling_rot = (move_speed / wheel_radius) * delta
	
	var forward_dir = -transform.basis.z
	if horizontal_velocity.dot(forward_dir) < 0:
		rolling_rot *= -1 #reverse wheel spin if moving backward

	wheel_roll += rolling_rot
	
	#handle front wheel steering visual
	var target_steer = -turn_input * 0.5
	current_steering = lerp_angle(current_steering, target_steer, 0.15)

	wheel_rl.rotation = Vector3(wheel_roll, 0, 0)
	wheel_rr.rotation = Vector3(wheel_roll, 0, 0)
	wheel_fl.rotation = Vector3(wheel_roll, current_steering, 0)
	wheel_fr.rotation = Vector3(wheel_roll, current_steering, 0)

func tilt_with_terrain(delta: float) -> void:
	#align car body visuals with the floor normal
	if ground_ray.is_colliding() and not jumping:
		var normal = ground_ray.get_collision_normal()
		var parent_forward = -global_transform.basis.z
		var target_x = normal.cross(parent_forward).normalized()
		var target_y = normal
		var target_z = target_x.cross(normal).normalized()
		var target_basis = Basis(target_x, target_y, target_z)
		car_visuals.global_basis = car_visuals.global_basis.slerp(target_basis, 10.0 * delta)
	else:
		#reset tilt when jumping/in-air
		car_visuals.rotation.x = lerp_angle(car_visuals.rotation.x, 0, 5.0 * delta)
		car_visuals.rotation.z = lerp_angle(car_visuals.rotation.z, 0, 5.0 * delta)
		car_visuals.rotation.y = lerp_angle(car_visuals.rotation.y, PI, 5.0 * delta)

func _on_finish_line_body_entered(body: Node3D) -> void:
	if body == self:
		laps_completed += 1 #update lap score
