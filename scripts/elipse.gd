extends Node2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var parent: Node2D


func _physics_process(_delta: float) -> void:
	if parent:
		global_rotation = parent.global_rotation
	else:
		if not is_queued_for_deletion():
			queue_free()


func setup(
	new_position: Vector2,
	new_rotation_radians: float,
	new_sprite_frames: SpriteFrames,
	new_config: TransformData,
	new_animation_library: AnimationLibrary,
	projectile_scene: Area2D
) -> void:
	if (
		new_sprite_frames == null
		or new_config == null
		or new_animation_library == null
	):
		push_error("Missing sprite frame, configuration or animation library.")
		queue_free()
		
	if not new_sprite_frames.has_animation(&"Elipse"):
		push_error("Missing elipse animation.")
		queue_free()
		
	global_position = new_position
	global_rotation = new_rotation_radians
	parent = projectile_scene
	
	sprite.sprite_frames = new_sprite_frames
	sprite.position = new_config.position
	sprite.scale = new_config.scale
	sprite.rotation = deg_to_rad(new_config.rotation_degrees)
	sprite.skew = deg_to_rad(new_config.skew_degrees)
	
	if animation_player.has_animation_library(&""):
		animation_player.remove_animation_library(&"")
	animation_player.add_animation_library(
		&"",
		new_animation_library
	)
	
	if not animation_player.has_animation(&"Elipse"):
		push_error("Missing elipse animation.")
		queue_free()
	
	animation_player.play(&"Elipse")


func _on_animation_player_animation_finished(_anim_name: StringName) -> void:
		queue_free()
