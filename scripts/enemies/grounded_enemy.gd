extends CharacterBody2D

@export var gravity := 120.0
@export var ground_friction := 0.15

@export var knockback_vertical_speed := 1800.0
@export var knockback_horizontal_add := 1300.0
@export var max_knockback_horizontal_speed := 2600.0

@export var teleport_distance := 160.0

var default_texture := preload("res://graphics/red.png")
var white_texture := preload("res://graphics/white.png")
var _flash_tween: Tween

func _physics_process(_delta: float) -> void:
	print(velocity)
	if not is_on_floor():
		velocity.y += gravity
	else:
		velocity.x = lerp(velocity.x, 0.0, ground_friction)
		if abs(velocity.x) < 5.0:
			velocity.x = 0.0

	move_and_slide()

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

func take_knockback(player: CharacterBody2D) -> void:
	var player_velocity := player.velocity
	
	teleport_in_front_of_player(player)

	velocity.y = - knockback_vertical_speed
	
	var knockback_dir := signf(player_velocity.x)
	if knockback_dir == 0.0:
		knockback_dir = 1.0
		
	velocity.x = knockback_dir * (max(abs(player_velocity.x), max_knockback_horizontal_speed) + knockback_horizontal_add)

	flash_white(0.15)
	print("Got hit!", velocity)
