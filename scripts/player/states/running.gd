extends StateGrounded 

func enter(previous_state: StateBase, data: Dictionary = {}) -> void:
	super.enter(previous_state, data)

func physics_process(delta: float) -> void:
	super.physics_process(delta)
