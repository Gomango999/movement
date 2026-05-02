extends StateBase

@onready var player = get_owner()

func physics_process(_delta: float) -> void:
	var x_direction = Input.get_axis("left", "right")	
	var desired_x_velocity = x_direction * player.max_air_speed

	var is_top_speed = abs(player.velocity.length()) >= player.max_air_speed
	var acceleration_rate = player.air_drag if is_top_speed else player.acceleration
	var acceleration = lerp(player.velocity.x, desired_x_velocity, acceleration_rate) - player.velocity.x
	acceleration = clamp(acceleration, -player.max_acceleration, player.max_acceleration)  

	player.velocity.x += acceleration 

	# Handle gravity
	player.velocity.y += player.gravity
	if player.is_jump_boosting:
		player.velocity.y -= player.gravity * (1-player.jump_boost) 

	# Handle jump boost
	var releasedJumpBoost = Input.is_action_just_released("jump")
	var isFalling = player.velocity.y > 0
	if player.is_jump_boosting and (releasedJumpBoost or isFalling):
		player.is_jump_boosting = false

	# Handle dash
	if Input.is_action_just_pressed("dash") and player.num_dashes > 0:
		var dash_direction = Input.get_vector("left", "right", "up", "down")
		transitioned.emit("dashing", {"dash_direction": dash_direction})

	player.move_and_slide()

	# State transitions
	if player.is_on_floor():
		if x_direction != 0:
			transitioned.emit("running", {})
		else:
			transitioned.emit("idle", {})
