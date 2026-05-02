extends Label

@onready var player = get_tree().root.get_node("Level/Player") 

func _ready() -> void:
	pass


func _process(_delta: float) -> void:
	text = "| Speed: %d\n" % [player.velocity.x]
	text += "| State: %s\n" % [player.current_state.name]
