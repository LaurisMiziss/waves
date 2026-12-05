class_name Helpers
extends RefCounted


static func apply_transform(
	target: Node2D,
	config: TransformData
) -> bool:
	if not is_instance_valid(target) or not config:
		push_error("Invalid target or missing transform configuration.")
		return false
		
	target.position = config.position
	target.scale = config.scale
	target.rotation = deg_to_rad(config.rotation_degrees)
	target.skew = deg_to_rad(config.skew_degrees)
	
	return true


static func apply_box(
	target: CollisionShape2D,
	config: BoxData,
	mirror: bool
) -> void:
	if not is_instance_valid(target) or config == null or config.shape == null:
		push_error("Invalid target or missing box configuration.")
		return
		
	var facing_sign := -1.0 if mirror else 1.0
	
	target.set_deferred("shape", config.shape)
	target.set_deferred(
		"position",
		Vector2(config.position.x * facing_sign, config.position.y)
	)
	target.set_deferred(
		"rotation",
		deg_to_rad(config.rotation_degrees) * facing_sign
	)
	target.set_deferred(
		"skew",
		deg_to_rad(config.skew_degrees * facing_sign)
	)


static func apply_polygon_box(
	target: CollisionPolygon2D,
	config: PolygonData,
) -> void:
	if not is_instance_valid(target) or config == null:
		push_error("Invalid target or missing box configuration.")
		return
	
	target.set_deferred("polygon", config.points)


static func tween_move_speed(
	actor: CharacterBody2D,
	previous_tween: Tween,
	target_speed: float,
	duration: float,
	ease_type: Tween.EaseType
) -> Tween:
	if previous_tween != null and previous_tween.is_valid():
		previous_tween.kill()

	target_speed = maxf(target_speed, 0.0)

	if duration <= 0.0:
		actor.set(&"current_move_speed", target_speed)
		return null

	var tween := actor.create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(ease_type)
	tween.tween_property(actor, ^"current_move_speed", target_speed, duration)
	return tween
