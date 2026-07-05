extends CharacterBody2D

enum State {NORMAL, STUNNED}
var current_state: State = State.NORMAL

# State tracking for downward dash bounce
var was_hit_by_downward_dash: bool = false
var pending_downward_bounce_y: float = 0.0
@export var stun_speed_threshold: float = 500.0
@export var wall_bounce_up_speed: float = 4000.0
@export var wall_bounce_away_speed: float = 400.0

@export var gravity := 120.0
@export var ground_friction := 0.15

@export_group("Directional Knockback")
@export var knockback_up_velocity_y := -4000.0

@export var knockback_down_grounded_velocity_y := -2000.0
@export var knockback_down_airborne_velocity_y := 2000.0

@export var knockback_diagonal_up_velocity_x_mult := 0.95
@export var knockback_diagonal_up_velocity_y_mult := -1.5

@export var knockback_horizontal_velocity_x_add := 1430.0
@export var knockback_horizontal_velocity_x_max := 2860.0
@export var knockback_horizontal_velocity_y := -1980.0
@export var teleport_distance := 160.0

var default_texture := preload("res://graphics/red.png")
var white_texture := preload("res://graphics/white.png")
var _flash_tween: Tween

func _physics_process(_delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity
	else:
		# Apply ground friction
		velocity.x = lerp(velocity.x, 0.0, ground_friction)
		if abs(velocity.x) < 5.0 and current_state == State.NORMAL:
			velocity.x = 0.0

	move_and_slide()

	# Apply pending bounce if we were knocked down while airborne
	if is_on_floor() and was_hit_by_downward_dash:
		velocity.y = pending_downward_bounce_y
		was_hit_by_downward_dash = false

	if current_state == State.STUNNED:
		if is_on_wall():
			var wall_normal := get_wall_normal()
			velocity.x = wall_normal.x * wall_bounce_away_speed
			velocity.y = - wall_bounce_up_speed
			
		if abs(velocity.x) < stun_speed_threshold:
			current_state = State.NORMAL

func teleport_in_front_of_player(player: CharacterBody2D) -> void:
	# Determine teleportation direction
	var direction := player.velocity.normalized()
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT
		
	# Move temporarily to player's global position
	global_position = player.global_position
	
	# Sweep move to check for wall collisions
	var motion := direction * teleport_distance
	var collision := move_and_collide(motion, true)
	if collision:
		global_position = player.global_position + collision.get_travel()
	else:
		global_position = player.global_position + motion

func flash_white(duration: float = 0.15) -> void:
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
		
	$EnemyImage.texture = white_texture
	_flash_tween = create_tween()
	_flash_tween.tween_callback(func():
		if is_instance_valid(self) and $EnemyImage:
			$EnemyImage.texture = default_texture
	).set_delay(duration)

func _calculate_knockback_velocity(player_velocity: Vector2, multiplier: float) -> Vector2:
	var impact_dir := player_velocity.normalized().round()
	var result_vel := velocity
	
	var base_x_dir := signf(player_velocity.x)
	if base_x_dir == 0.0:
		base_x_dir = 1.0
		
	# Downward dash handling – remember for bounce on landing
	if impact_dir == Vector2.DOWN:
		# Store the bounce velocity (grounded value) to apply when we land
		pending_downward_bounce_y = knockback_down_grounded_velocity_y * multiplier
		was_hit_by_downward_dash = true
		# Apply airborne downward knockback now
		result_vel.y = knockback_down_airborne_velocity_y * multiplier
	elif impact_dir == Vector2.UP:
		# Prevent upward dash while grounded
		if not is_on_floor():
			result_vel.y = knockback_up_velocity_y * multiplier
		else:
			# Treat as normal horizontal knockback
			result_vel.x = base_x_dir * (max(abs(player_velocity.x), knockback_horizontal_velocity_x_max) + knockback_horizontal_velocity_x_add) * multiplier
			result_vel.y = knockback_horizontal_velocity_y * multiplier
	elif impact_dir.y < 0 and impact_dir.x != 0:
		# Diagonal upward dash – also blocked when grounded
		if not is_on_floor():
			result_vel.x = player_velocity.x * knockback_diagonal_up_velocity_x_mult * multiplier
			result_vel.y = abs(player_velocity.x) * knockback_diagonal_up_velocity_y_mult * multiplier
		else:
			# Treat as normal horizontal knockback
			result_vel.x = base_x_dir * (max(abs(player_velocity.x), knockback_horizontal_velocity_x_max) + knockback_horizontal_velocity_x_add) * multiplier
			result_vel.y = knockback_horizontal_velocity_y * multiplier
	else:
		# Standard horizontal knockback
		result_vel.x = base_x_dir * (max(abs(player_velocity.x), knockback_horizontal_velocity_x_max) + knockback_horizontal_velocity_x_add) * multiplier
		result_vel.y = knockback_horizontal_velocity_y * multiplier
		
	if is_on_wall() and signf(get_wall_normal().x) == -signf(result_vel.x):
		result_vel.x *= -1.0

	return result_vel

func take_knockback(player: CharacterBody2D, multiplier: float = 1.0) -> void:
	teleport_in_front_of_player(player)

	velocity = _calculate_knockback_velocity(player.velocity, multiplier)
	current_state = State.STUNNED

	flash_white(0.15)
	print("Got hit! STUNNED. Velocity: ", velocity)
