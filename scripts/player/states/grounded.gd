extends StateBase 
class_name StateGrounded

@onready var player = get_owner()
@onready var jump_speed = get_parent().get_node("Airborne").jump_speed
@onready var dash_speed = get_parent().get_node("Airborne").dash_speed

@export var max_ground_speed := 2000 # In pixels per second
# Drag describes the percentage we deaccelerate to max speed per frame, when above the max speed.
@export var ground_drag := 0.15

var just_landed: bool
var slide_initiate_window := 0.04 # Duration after landing that we can still initiate a slide
var can_attach_timer: Timer

func enter(previous_state: StateBase, _data: Dictionary) -> void:
	player.num_dashes = player.max_num_dashes

	just_landed = previous_state.name.to_lower() == "airborne"

	can_attach_timer = Timer.new()
	can_attach_timer.autostart = false
	can_attach_timer.wait_time = slide_initiate_window 
	can_attach_timer.one_shot = true
	add_child(can_attach_timer)
	if just_landed:
		can_attach_timer.start()

	player.get_node("PlayerImage").texture = load("res://graphics/icon.svg")

func physics_process(_delta: float) -> void:
	var x_direction = Input.get_axis("left", "right")	
	var desired_x_velocity = x_direction * max_ground_speed 

	var is_top_speed = abs(player.velocity.x) >= max_ground_speed
	var acceleration_rate = ground_drag if is_top_speed else player.acceleration
	var acceleration = lerp(player.velocity.x, desired_x_velocity, acceleration_rate) - player.velocity.x

	# Give stronger boost if travelling in the opposite direction
	var max_acceleration = player.max_acceleration
	if sign(desired_x_velocity) != sign(player.velocity.x):
		max_acceleration *= player.reverse_boost_multiplier
	acceleration = clamp(acceleration, -max_acceleration, max_acceleration)  

	player.velocity.x += acceleration 

	player.move_and_slide()

	# State transitions
	if Input.is_action_just_pressed("attack"):
		transitioned.emit("aerialattack", {"knockback_multiplier": 0.5})
	elif Input.is_action_just_pressed("dash"):
		# Player can still input a dash (slide) for a short period after landing
		var dash_direction = Input.get_vector("left", "right", "up", "down")
		var is_dash_diagonal_down = abs(dash_direction.x) > 0.0 and dash_direction.y > 0.0

		var can_attach = not can_attach_timer.is_stopped()
		if is_dash_diagonal_down and can_attach:
			$"../Airborne".start_slide(dash_direction, true)
		else:
			# Ground dash: apply dash velocity directly
			if dash_direction != Vector2.ZERO and player.num_dashes > 0:
				player.velocity = dash_direction.normalized() * dash_speed
				player.num_dashes -= 1	
	elif Input.is_action_just_pressed("jump") and player.is_on_floor():
		transitioned.emit("airborne", {"just_jumped_from_floor": true})
	elif not player.is_on_floor():
		transitioned.emit("airborne", {})
	else: 
		if x_direction != 0:
			transitioned.emit("running", {})
		else:
			transitioned.emit("idle", {})
