extends CharacterBody2D

@export var gravity := 120.0
@export var ground_friction := 0.15

@export var knockback_vertical_speed := 1500.0
@export var knockback_horizontal_multiplier := 1.5
@export var max_knockback_horizontal_speed := 2600.0

func _physics_process(_delta: float) -> void:
	print(velocity)
	if not is_on_floor():
		velocity.y += gravity
	else:
		velocity.x = lerp(velocity.x, 0.0, ground_friction)
		if abs(velocity.x) < 5.0:
			velocity.x = 0.0

	move_and_slide()

func take_knockback(player_velocity: Vector2) -> void:
	velocity.y = - knockback_vertical_speed
	
	var knockback_dir := signf(player_velocity.x)
	if knockback_dir == 0.0:
		knockback_dir = 1.0
		
	velocity.x = knockback_dir * max(abs(player_velocity.x), max_knockback_horizontal_speed) * knockback_horizontal_multiplier

	print("Got hit!", velocity)
