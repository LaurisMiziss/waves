extends Area2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var entities_that_were_hit: Array[Node2D] = []
var damage_active: bool = false
var hitboxes: Array[BoxData] = []
var damage: float = 0.0


func _ready() -> void:
	monitoring = false


func setup(
	explosion_position: Vector2,
	explosion_data: ExplosionData
) -> void:
	if explosion_data == null:
		push_error("Missing explosion data.")
		queue_free()
		return
		
	if (
		not explosion_data.sprite_frames
		or not explosion_data.default_hitbox
		or not explosion_data.default_sprite_config
		or not explosion_data.animation_library
	):
		push_error("Missing configuration data to setup explosion.")
		queue_free()
		return
	
	if animation_player.has_animation_library(&""):
		animation_player.remove_animation_library(&"")
	animation_player.add_animation_library(
		&"",
		explosion_data.animation_library
	)
	
	if (
		not explosion_data.sprite_frames.has_animation(&"Explosion")
		or not animation_player.has_animation(&"Explosion")
	):
		push_error("Missing animation configuration.")
		queue_free()
		return
		
	if not apply_box(explosion_data.default_hitbox):
		queue_free()
		return
		
	global_position = explosion_position
	hitboxes = explosion_data.hitboxes
	damage = explosion_data.damage
	
	sprite.sprite_frames = explosion_data.sprite_frames
	
	var sprite_config: TransformData = explosion_data.default_sprite_config
	sprite.position = sprite_config.position
	sprite.scale = sprite_config.scale
	sprite.rotation = deg_to_rad(sprite_config.rotation_degrees)
	sprite.skew = deg_to_rad(sprite_config.skew_degrees)
	
	sprite.show()
	animation_player.play(&"Explosion")


func enable_monitoring() -> void:
	damage_active = true
	set_deferred("monitoring", true)


func disable_monitoring() -> void:
	damage_active = false
	set_deferred("monitoring", false)


func apply_explosion_hitbox(index: int) -> void:
	if (
		index < 0
		or index >= hitboxes.size()
		or hitboxes[index] == null
		or hitboxes[index].shape == null
	):
		push_error("Missing box configuration.")
		call_deferred(&"queue_free")
		return
		
	apply_box(hitboxes[index])


func apply_box(config: BoxData) -> bool:
	if config == null or config.shape == null:
		push_error("Missing target or box configuration.")
		queue_free()
		return false
		
	collision_shape.set_deferred("position", config.position)
	collision_shape.set_deferred(
		"rotation",
		deg_to_rad(config.rotation_degrees)
		)
	collision_shape.set_deferred("shape", config.shape)
	return true


func _on_area_entered(area: Area2D) -> void:
	if not damage_active or is_queued_for_deletion():
		return
		
	var target := area.get_parent()
	if not is_instance_valid(target):
		return
		
	if not target.has_method(&"take_damage"):
		return
		
	if entities_that_were_hit.has(target):
		return
		
	entities_that_were_hit.append(target)
	target.take_damage(damage)


func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	if anim_name == &"Explosion":
		call_deferred(&"queue_free")
