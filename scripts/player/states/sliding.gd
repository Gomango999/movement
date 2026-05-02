extends StateBase

@onready var player = get_owner()

@export var slide_speed := 3200 
@export var max_slide_duration := 0.3 # time we maintain max speed of the slide, before deaccelerating 
@export var slide_drag := 0.1 # deacceleration once max_slide runs out.

@export var detach_threshold := 200 # automatically detach if we are below this speed.

var surface_normal: Vector2 # vector of the surface we are sliding on.
var slide_vector: Vector2 # normalised vector representing the direction of the slide. 

func enter(_previous_state: StateBase, data: Dictionary) -> void:
	assert(data.has("normal"), "Sliding state requires 'normal' in data")
	assert(data.has("last_dash_direction"), "Sliding state requires 'last_dash_direction' in data")

	# Get the direction to slide in
	slide_vector = data["last_dash_direction"].slide(data["normal"].normalized()).normalized()

	$MaxSlideTimer.wait_time = max_slide_duration
	$MaxSlideTimer.start()

	get_parent().get_node("Airborne/CanAttachTimer").stop() 

	player.get_node("PlayerImage").texture = load("res://graphics/purple.png")

func exit() -> void:
	$MaxSlideTimer.stop()

func physics_process(_delta: float) -> void:

	if not $MaxSlideTimer.is_stopped():
		player.velocity = slide_vector * slide_speed
	else:
		player.velocity = player.velocity.lerp(Vector2.ZERO, slide_drag)

	player.move_and_slide()

	if Input.is_action_just_pressed("jump"):
		if player.is_on_floor():
			transitioned.emit("airborne", {"just_jumped_from_floor": true})
		elif player.is_on_wall():
			transitioned.emit("airborne", {"just_jumped_from_wall": true, "wall_normal":player.get_wall_normal()})
		elif player.is_on_ceiling():
			transitioned.emit("airborne", {})
	if player.velocity == Vector2.ZERO: # Hit a wall
		if player.is_on_floor():
			transitioned.emit("idle", {})
		else: 
			transitioned.emit("airborne", {})
		# TODO: Make a little kickback out of the corner, so we can redirect.
	elif player.velocity.length() < detach_threshold:
		if player.is_on_floor():
			transitioned.emit("idle", {})
		else: 
			transitioned.emit("airborne", {})


func _on_max_slide_timer_timeout() -> void:
	player.get_node("PlayerImage").texture = load("res://graphics/brown.png")
