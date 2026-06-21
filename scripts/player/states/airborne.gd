extends StateBase

@onready var player = get_owner()

@export var gravity := 120

# Drag describes the percentage we deaccelerate to max speed per frame, when above the max speed.
@export var max_air_speed := 2500 
@export var air_drag := 0.0

@export var jump_speed := 1500
@export var wall_kick_x_speed := 2000
var is_jump_boosting := false
@export var jump_boost := 0.5 # Multiplier on the gravity when holding "jump". Lower means a higher jump.

@export var dash_speed := 3200
@export var can_attach_duration := 0.12
@export var max_boost_window := 0.04
@export var perfect_boost_multiplier := 1.5
var last_dash_direction = Vector2.ZERO
var hit_enemies: Array[Node2D] = []

func enter(_previous_state: StateBase, data: Dictionary) -> void:
	player.get_node("PlayerImage").texture = load("res://graphics/icon.svg")

	hit_enemies.clear()
	is_jump_boosting=false
	if data.has("just_jumped_from_floor"):
		is_jump_boosting = true
		player.velocity.y = -jump_speed
	elif data.has("just_jumped_from_wall"):
		assert(data.has("wall_normal"), "Airborne state requires 'wall_normal' in data when 'just_jumped_from_wall' is true")
		is_jump_boosting = true
		player.velocity.x = wall_kick_x_speed * sign(data["wall_normal"].x)

	if data.has("boost"):
		print("Applying boost: ", data["boost"])
		player.velocity += data["boost"]

func start_slide(dash_direction: Vector2, boosted: bool) -> void:
	var boost_multiplier = perfect_boost_multiplier if boosted else 1.0
	var normal = Vector2.ZERO
	if player.is_on_floor():
		normal = Vector2.UP 
	elif player.is_on_wall():
		normal = player.get_wall_normal()
	elif player.is_on_ceiling():
		normal = Vector2.DOWN 
	assert(normal != Vector2.ZERO)
	transitioned.emit(
		"sliding", 
		{
			"normal": normal, 
			"dash_direction": dash_direction,
			"boost_multiplier": boost_multiplier,
			"hit_enemies": hit_enemies,
		}
	)

func physics_process(_delta: float) -> void:
	var x_direction = Input.get_axis("left", "right")	
	var desired_x_velocity = x_direction * max_air_speed

	var is_top_speed = abs(player.velocity.length()) >= max_air_speed
	var acceleration_rate = air_drag if is_top_speed else player.acceleration
	var acceleration = lerp(player.velocity.x, desired_x_velocity, acceleration_rate) - player.velocity.x
	acceleration = clamp(acceleration, -player.max_acceleration, player.max_acceleration)  

	player.velocity.x += acceleration 

	# Handle gravity
	player.velocity.y += gravity
	if is_jump_boosting:
		player.velocity.y -= gravity * (1-jump_boost) 

	# Handle jump boost
	var releasedJumpBoost = Input.is_action_just_released("jump")
	var isFalling = player.velocity.y > 0
	if is_jump_boosting and (releasedJumpBoost or isFalling):
		is_jump_boosting = false

	# Handle dash
	if Input.is_action_just_pressed("dash") and player.num_dashes > 0:
		var dash_direction = Input.get_vector("left", "right", "up", "down")
		var dash_velocity = dash_direction.normalized() * dash_speed
		player.velocity = dash_velocity

		last_dash_direction = dash_direction.normalized()
		$CanAttachTimer.wait_time = can_attach_duration
		$CanAttachTimer.start()
		hit_enemies.clear()

		is_jump_boosting = false
		player.num_dashes -= 1

	# Handle attack
	if Input.is_action_just_pressed("attack"):
		transitioned.emit("aerialattack", {})

	player.move_and_slide()

	# Handle enemy collision during dash
	if not $CanAttachTimer.is_stopped():
		var hitbox = player.get_node("Hitbox")
		for body in hitbox.get_overlapping_bodies():
			if body.has_method("take_knockback") and not body in hit_enemies:
				body.take_knockback(player)
				hit_enemies.append(body)
				var top_speed_percent = player.velocity.length() / dash_speed
				player.get_node("Camera2D").apply_shake(8 * top_speed_percent)

	# State transitions
	var has_hit_surface = player.is_on_floor() or player.is_on_wall() or player.is_on_ceiling()
	var can_attach = not $CanAttachTimer.is_stopped()
	var can_max_boost = $CanAttachTimer.wait_time - $CanAttachTimer.time_left <= max_boost_window
	var is_last_dash_diagonal = abs(last_dash_direction.x) > 0.0 and abs(last_dash_direction.y) > 0.0
	if is_last_dash_diagonal and has_hit_surface and can_attach:
		start_slide(last_dash_direction, can_max_boost)		
	elif player.is_on_floor():
		if x_direction != 0:
			transitioned.emit("running", {})
		else:
			transitioned.emit("idle", {})
