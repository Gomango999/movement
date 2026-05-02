extends CharacterBody2D

# Acceleration describes the percentage we approach max speed per frame, when below the max speed.
@export var acceleration := 0.07 
# Drag describes the percentage we deaccelerate to max speed per frame, when above the max speed.
@export var ground_drag := 0.15
@export var air_drag := 0.5
@export var max_ground_speed := 2500 # In pixels per second
@export var max_air_speed := 3000 # In pixels per second
@export var max_acceleration := 150 # Should be less than max_speed * acceleration to do anything.

@export var reverse_boost_multiplier := 1.7

@export var gravity := 120
@export var jump_speed := 1500

@export var dash_speed := 3200
@export var dash_duration = 0.1

var is_jump_boosting := false
var jump_boost := 0.5 # Multiplier on the gravity when holding "jump". Lower means a higher jump.

@export var max_num_dashes := 100
var num_dashes = max_num_dashes

@export var initial_state: StateBase
var current_state: StateBase
var states: Dictionary = {}

func _ready() -> void:
	# Initialize the dictionary and connect signals
	for child in $StateMachine.get_children():
		if child is StateBase:
			states[child.name.to_lower()] = child
			child.transitioned.connect(self._on_state_transition)
	
	if initial_state:
		current_state = initial_state
		current_state.enter(initial_state)

func _process(delta: float) -> void:
	if current_state:
		current_state.process(delta)

func _physics_process(delta: float) -> void:
	if current_state:
		current_state.physics_process(delta)

func _on_state_transition(new_state_name: String, data: Dictionary) -> void:
	var new_state = states.get(new_state_name.to_lower())
	if !new_state or new_state == current_state:
		return
		
	current_state.exit()
	new_state.enter(current_state, data) 
	current_state = new_state
