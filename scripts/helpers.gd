class_name Helpers
extends RefCounted


static func apply_transform(
	target: Node2D,
	config: SpriteData
) -> bool:
	if not is_instance_valid(target) or not config:
		push_error("Invalid target or missing transform configuration.")
		return false
		
	target.position = config.position
	target.scale = config.scale
	target.rotation_degrees = config.rotation_degrees
	target.skew = deg_to_rad(config.skew_degrees)
	
	return true
