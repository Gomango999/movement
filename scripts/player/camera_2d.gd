extends Camera2D

var shake_strength: float = 0.0 
var shake_decay: float = 10.0 
var rng = RandomNumberGenerator.new()

func _ready():
    rng.randomize()

# 100 is a very powerful shake
# 10 is a tremor
func apply_shake(strength: float):
    shake_strength = strength

func _process(delta):
    if shake_strength > 0:
        shake_strength = lerp(shake_strength, 0.0, shake_decay * delta)
        
        offset = Vector2(
            rng.randf_range(-shake_strength, shake_strength),
            rng.randf_range(-shake_strength, shake_strength)
        )
    else:
        # Ensure camera returns to center when shake is done
        offset = Vector2.ZERO