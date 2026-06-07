extends StateBase

@onready var player = get_owner()

@export var slide_speed := 2600 
@export var max_slide_duration := 0.3 # time we maintain max speed of the slide, before deaccelerating 
@export var slide_drag := 0.1 # deacceleration once max_slide runs out.
@export var slide_boost := 0.3 # percentage of slide speed to add as a boost when jumping out of a slide. 

@export var detach_threshold := 200 # automatically detach if we are below this speed.

var surface_normal: Vector2 # vector of the surface we are sliding on.
var slide_vector: Vector2 # normalised vector representing the direction of the slide. 
var boost_multiplier: float 
var hit_enemies: Array[Node2D] = []

func enter(_previous_state: StateBase, data: Dictionary) -> void:
	assert(data.has("normal"), "Sliding state requires 'normal' in data")
	assert(data.has("dash_direction"), "Sliding state requires 'dash_direction' in data")
	assert(data.has("boost_multiplier"), "Sliding state requires 'boost_multiplier' in data")

	if data.has("hit_enemies"):
		hit_enemies = data["hit_enemies"].duplicate()
	else:
		hit_enemies.clear()

	# Get the direction to slide in
	surface_normal = data["normal"].normalized() 
	slide_vector = data["dash_direction"].slide(surface_normal).normalized()
	boost_multiplier = data["boost_multiplier"]

	$MaxSlideTimer.wait_time = max_slide_duration
	$MaxSlideTimer.start()

	get_parent().get_node("Airborne/CanAttachTimer").stop() 

	if boost_multiplier == 1.0:
		player.get_node("PlayerImage").texture = load("res://graphics/purple.png")
	else:
		player.get_node("PlayerImage").texture = load("res://graphics/red.png")

func exit() -> void:
	$MaxSlideTimer.stop()

func physics_process(_delta: float) -> void:

	if not $MaxSlideTimer.is_stopped():
		player.velocity = slide_vector * slide_speed * boost_multiplier
	else:
		player.velocity = player.velocity.lerp(Vector2.ZERO, slide_drag)

	player.move_and_slide()

	var top_speed_percent = player.velocity.length() / slide_speed
	player.get_node("Camera2D").apply_shake(8 * top_speed_percent)

	var hitbox = player.get_node("Hitbox")
	for body in hitbox.get_overlapping_bodies():
		if body.has_method("take_knockback") and not body in hit_enemies:
			body.take_knockback(player)
			hit_enemies.append(body)

	var surface_disappeared = not player.test_move(player.global_transform, -surface_normal)
	var is_on_wall = surface_normal.y == 0 # player.is_on_wall doesn't work here for some reason
	var is_on_ceiling = surface_normal == Vector2.DOWN # player.is_on_ceiling doesn't work here for some reason

	if Input.is_action_just_pressed("jump"):
		var data = {"boost": slide_vector * slide_speed * slide_boost}
		if player.is_on_floor():
			data["just_jumped_from_floor"] = true
		elif is_on_wall:
			data["just_jumped_from_wall"] = true
			data["wall_normal"] = surface_normal
		transitioned.emit("airborne", data)
	elif is_on_ceiling and $MaxSlideTimer.is_stopped(): 
		# Drop off early when max slide duration runs out.
		transitioned.emit("airborne", {}) 
	elif surface_disappeared:
		transitioned.emit("airborne", {})
	elif player.velocity == Vector2.ZERO: # Hit a wall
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
