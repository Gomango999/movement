extends CharacterBody2D

# Acceleration describes the percentage we approach max speed per frame, when below the max speed.
@export var acceleration := 0.07 
@export var max_acceleration := 150 # Should be less than max_speed * acceleration to do anything.

@export var reverse_boost_multiplier := 1.7

@export var max_num_dashes := 100
var num_dashes = max_num_dashes

var current_state: StateBase
var states: Dictionary = {}

func _ready() -> void:
	# Initialize the dictionary and connect signals
	for child in $StateMachine.get_children():
		if child is StateBase:
			states[child.name.to_lower()] = child
			child.transitioned.connect(self._on_state_transition)
	
	current_state = states["idle"] 
	current_state.enter(states["idle"], {})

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
