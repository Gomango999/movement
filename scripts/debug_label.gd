extends Label

@onready var player = get_tree().root.get_node("Level/Player") 

func _ready() -> void:
	pass


func _process(_delta: float) -> void:
	text = "| X Speed: %d\n" % [player.velocity.x]
	text += "| Y Speed: %d\n" % [player.velocity.y]
	text += "| State: %s\n" % [player.current_state.name]
	var can_attach = not player.get_node("StateMachine/Airborne/CanAttachTimer").is_stopped()
	if can_attach: 
		text += "| Can Attach" 
