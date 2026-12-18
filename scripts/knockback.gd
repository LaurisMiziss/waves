class_name Knockback
extends RefCounted
#was 0.12
const DURATION := 0.2

var _offset := Vector2.ZERO
var _time_left := 0.0


func is_active() -> bool:
	return _time_left > 0.0


## A new push replaces the previous one. Damage-only hits leave it alone.
func start(push_dir: Vector2, base_px: float, weight: float) -> void:
	if base_px <= 0.0 or push_dir.is_zero_approx():
		return
	if weight <= 0.0:
		push_error("Knockback weight must be positive.")
		return
		
	_offset = push_dir.normalized() * (base_px / sqrt(weight))
	_time_left = DURATION


## Call once per physics tick. Assign the result to CharacterBody2D.velocity
## and use the character's existing move_and_slide() call.
func next_velocity(delta: float) -> Vector2:
	if not is_active() or delta <= 0.0:
		return Vector2.ZERO

	# The distance left is proportional to the square of the time left.
	# Subtract the two distances so even a partial final tick lands correctly.
	var before := _time_left / DURATION
	_time_left = maxf(_time_left - delta, 0.0)
	var after := _time_left / DURATION
	var frame_offset := _offset * (before * before - after * after)
	return frame_offset / delta


func clear() -> void:
	_time_left = 0.0
	_offset = Vector2.ZERO
