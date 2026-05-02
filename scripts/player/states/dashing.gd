extends StateBase

@onready var player = get_owner()

var dash_velocity: Vector2

func enter(_previous_state: StateBase, data: Dictionary = {}) -> void:
	assert("dash_direction" in data, "Dashing state requires 'dash_direction' in data")
	var dash_direction = data["dash_direction"]

	dash_velocity = dash_direction.normalized() * player.dash_speed

	$DashTimer.wait_time = player.dash_duration
	$DashTimer.start()

	player.is_jump_boosting = false
	player.num_dashes -= 1

func physics_process(_delta: float) -> void:
	player.velocity = dash_velocity

	player.move_and_slide()

func _on_dash_timer_timeout() -> void:
	transitioned.emit("airborne", {})
