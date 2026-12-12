extends Area2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer

var config: BeamData
var entities_that_were_hit: Array[Node2D] = []


func _ready() -> void:
	set_physics_process(false)


func setup(
	pos: Vector2,
	target_group: StringName,
	beam_config: BeamData
) -> void:
	if not is_node_ready():
		await ready
	if config != null or is_queued_for_deletion():
		return
	if beam_config == null or not target_group in [&"Player", &"Enemy"]:
		push_error("Beam needs a target group and config.")
		queue_free()
		return
		
	config = beam_config
	global_position = pos
	
	if config.transform != null:
		Helpers.apply_transform(sprite, config.transform)
	if config.default_hitbox != null:
		Helpers.apply_box(collision_shape, config.default_hitbox, false)
	if config.sprite != null:
		sprite.sprite_frames = config.sprite
	if config.animation_library != null:
		if animation_player.has_animation_library(&""):
			animation_player.remove_animation_library(&"")
		animation_player.add_animation_library(&"", config.animation_library)
		
	if not animation_player.has_animation(&"Beam"):
		push_error("Beam needs the animation.")
		queue_free()
		return
	if target_group == &"Player":
		self.set_collision_mask_value(6, 32)
	else:
		self.set_collision_mask_value(7, 64)
	animation_player.play(&"Beam")
	set_physics_process(true)


func apply_attack_hitbox(index: int) -> void:
	var hitboxes := config.hitboxes
	if index < 0 or index >= hitboxes.size() or hitboxes[index] == null:
		disable_monitoring()
		push_error("Invalid hitbox at index %d." % index)
		return
		
	Helpers.apply_box(collision_shape, hitboxes[index], false)


func enable_monitoring() -> void:
	set_deferred("monitoring", true)


func disable_monitoring() -> void:
	set_deferred("monitoring", false)


func reset_hitbox() -> void:
	Helpers.apply_box(collision_shape, config.default_hitbox, false)


func _on_area_entered(area: Area2D) -> void:
	var entity: Node2D = area.get_parent()
	
	if (
		entity == null 
		or (
			not entity.is_in_group(&"Player") 
			and not entity.is_in_group(&"Enemy")
		)
		or entity.is_queued_for_deletion()
		or entity in entities_that_were_hit
	):
		return
		
	entities_that_were_hit.append(entity)
	entity.take_damage(config.damage)


func _finish_beam() -> void:
	if config == null or is_queued_for_deletion():
		return
		
	queue_free()
