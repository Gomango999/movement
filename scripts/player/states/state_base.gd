class_name StateBase extends Node

@warning_ignore("unused_signal")
signal transitioned(state: String, data: Dictionary)

func enter(_previous_state: StateBase, _data: Dictionary = {}) -> void:
	pass

func exit() -> void:
	pass

func handle_input(_event: InputEvent) -> void:
	pass

func process(_delta: float) -> void:
	pass

func physics_process(_delta: float) -> void:
	pass
