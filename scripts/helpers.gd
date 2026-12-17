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


static func apply_danger_zone_config(
	target: AnimatedSprite2D,
	config: WarningZoneData
) -> void:
	if not config or not target:
		push_error("Missing danger zone configuration or target.")
		return
		
	if not config.transform:
		push_error("Missing danger zone sprite.")
		return
		
	if config.sprite_frames == null:
		push_error("Missing warning zone sprite frames.")
		return
		
	if not config.sprite_frames.has_animation(config.animation):
		push_error("Missing danger zone animation.")
		return
		
	Helpers.apply_transform(target, config.transform)
	target.sprite_frames = config.sprite_frames
	target.animation = config.animation


static  func apply_arrow_zone_config(
	base: AnimatedSprite2D,
	rotation: Node2D,
	arrow: AnimatedSprite2D,
	index: int,
	direction: Vector2
) -> void:
		var base_frame_count := base.sprite_frames \
		.get_frame_count(&"Dash_Base")
		var arrow_frame_count := arrow.sprite_frames \
		.get_frame_count(&"Dash_Arrow")
		
		if index < 0 or (index >= base_frame_count or index >= arrow_frame_count):
			hide_warning_zone(base)
			hide_warning_zone(arrow)
			push_error("Incorrect danger zone frame index.")
			return
			
		base.frame = index
		rotation.rotation = direction.angle()
		arrow.frame = index
		
		base.show()
		arrow.show()


static func apply_aoe_zone_config(
	aoe: AnimatedSprite2D,
	index: int,
	facing_sign: float,
	x_pos_data: float
) -> void:
	var aoe_frame_count := aoe.sprite_frames \
	.get_frame_count(&"AOE")
	
	if index < 0 or index >= aoe_frame_count:
		hide_warning_zone(aoe)
		push_error("Incorrect danger zone frame index.")
		return
		
	aoe.frame = index
	aoe.position.x = x_pos_data * facing_sign
	
	aoe.show()


static func apply_shot_zone_config(
	shot: AnimatedSprite2D,
	index: int
):
	var aoe_frame_count := shot.sprite_frames \
	.get_frame_count(&"Projectile")
	
	if index < 0 or index >= aoe_frame_count:
		hide_warning_zone(shot)
		push_error("Incorrect danger zone frame index.")
		return
		
	shot.frame = index
	
	shot.show()


static func hide_warning_zone(target: Node2D) -> void:
	target.hide()
