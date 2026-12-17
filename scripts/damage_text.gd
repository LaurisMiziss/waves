extends Label

const COLORS: Array[Color] = [
	Color(1.353, 1.11, 0.379),
	Color(1.353, 0.684, 0.205),
	Color(1.353, 0.272, 0.272),
]

@export var falling_speed: float = 18.0


func setup(damage: float) -> void:
	position = Vector2(0.0, 0.0)
	text = String.num(damage)
	self_modulate = COLORS.pick_random()
	
	global_position += Vector2(
		randf_range(-2.0, 2.0),
		randf_range(-2.0, 2.0)
	)
	
	var duration := randf_range(0.7, 1.0)
	var distance := falling_speed * duration
	
	var tween := create_tween()
	
	tween.tween_property(
		self, "position:y", distance, duration
	).as_relative()
	
	var fade := tween.parallel().tween_property(
		self, "self_modulate:a", 0.0, duration
	)
	
	fade.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	
	tween.tween_callback(queue_free)
