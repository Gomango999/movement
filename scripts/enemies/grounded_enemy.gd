extends CharacterBody2D

enum State { NORMAL, STUNNED }
var current_state: State = State.NORMAL

@export var stun_speed_threshold: float = 500.0

@export var gravity := 120.0
@export var ground_friction := 0.15

@export var knockback_vertical_speed := 1980.0
@export var knockback_horizontal_add := 1430.0
@export var max_knockback_horizontal_speed := 2860.0

@export var teleport_distance := 160.0

var default_texture := preload("res://graphics/red.png")
var white_texture := preload("res://graphics/white.png")
var _flash_tween: Tween

func _physics_process(_delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity
	else:
		velocity.x = lerp(velocity.x, 0.0, ground_friction)
		if abs(velocity.x) < 5.0 and current_state == State.NORMAL:
			velocity.x = 0.0

	var pre_move_velocity_x := velocity.x
	move_and_slide()

	if current_state == State.STUNNED:
		if is_on_wall():
			velocity.x = -pre_move_velocity_x
			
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

func take_knockback(player: CharacterBody2D, multiplier: float = 1.0) -> void:
	var player_velocity := player.velocity
	
	teleport_in_front_of_player(player)

	velocity.y = - knockback_vertical_speed * multiplier
	
	var knockback_dir := signf(player_velocity.x)
	if knockback_dir == 0.0:
		knockback_dir = 1.0
		
	if is_on_wall():
		var wall_normal := get_wall_normal()
		if signf(wall_normal.x) == -knockback_dir:
			knockback_dir *= -1.0
		
	velocity.x = knockback_dir * (max(abs(player_velocity.x), max_knockback_horizontal_speed) + knockback_horizontal_add) * multiplier
	current_state = State.STUNNED

	flash_white(0.15)
	print("Got hit! STUNNED. Velocity: ", velocity)
