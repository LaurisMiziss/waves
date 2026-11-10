extends Area2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass

func setup(new_pos: Vector2) -> void:
	global_position = new_pos
	$AnimatedSprite2D.play("Cannonball_Explosion")

func _on_animated_sprite_2d_animation_finished() -> void:
	$AnimatedSprite2D.hide()
