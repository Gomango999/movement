extends StateBase

@onready var player = get_owner()
var hit_enemies: Array[Node2D] = []

@export var attack_knockback_multiplier := 0.8
var current_knockback_multiplier := 0.8

func enter(_previous_state: StateBase, data: Dictionary) -> void:
	current_knockback_multiplier = data.get("knockback_multiplier", attack_knockback_multiplier)
	player.velocity.y = 0
	
	player.get_node("AttackHitbox").get_node("CollisionShape2D").disabled = false
	player.get_node("AttackVisual").visible = true
	
	$AttackTimer.wait_time = 0.2
	$AttackTimer.start()
	hit_enemies.clear()

func exit() -> void:
	$AttackTimer.stop()
	player.get_node("AttackHitbox").get_node("CollisionShape2D").disabled = true
	player.get_node("AttackVisual").visible = false
	hit_enemies.clear()

func physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("dash") and player.num_dashes > 0:
		transitioned.emit("airborne", {})
		return
		
	player.velocity.y = 0
	
	player.move_and_slide()
	
	var hitbox = player.get_node("AttackHitbox")
	for body in hitbox.get_overlapping_bodies():
		if body.has_method("take_knockback") and not body in hit_enemies:
			body.take_knockback(player, current_knockback_multiplier)
			hit_enemies.append(body)

func _on_attack_timer_timeout() -> void:
	if player.is_on_floor():
		if Input.get_axis("left", "right") != 0:
			transitioned.emit("running", {})
		else:
			transitioned.emit("idle", {})
	else:
		transitioned.emit("airborne", {})
