extends StateBase 
class_name StateGrounded

@onready var player = get_owner()

func enter(_previous_state: StateBase, _data: Dictionary = {}) -> void:
	player.num_dashes = player.max_num_dashes

func physics_process(_delta: float) -> void:
	var x_direction = Input.get_axis("left", "right")	
	var desired_x_velocity = x_direction * player.max_ground_speed 

	var is_top_speed = abs(player.velocity.x) >= player.max_ground_speed
	var acceleration_rate = player.ground_drag if is_top_speed else player.acceleration
	var acceleration = lerp(player.velocity.x, desired_x_velocity, acceleration_rate) - player.velocity.x

	# Give stronger boost if travelling in the opposite direction
	var max_acceleration = player.max_acceleration
	if sign(desired_x_velocity) != sign(player.velocity.x):
		max_acceleration *= player.reverse_boost_multiplier
	acceleration = clamp(acceleration, -max_acceleration, max_acceleration)  

	player.velocity.x += acceleration 

	player.move_and_slide()

	# State transitions
	if Input.is_action_just_pressed("jump") and player.is_on_floor():
		player.velocity.y = -player.jump_speed
		player.is_jump_boosting = true
		transitioned.emit("airborne", {})
	elif not player.is_on_floor():
		transitioned.emit("airborne", {})
	else: 
		if x_direction != 0:
			transitioned.emit("running", {})
		else:
			transitioned.emit("idle", {})
