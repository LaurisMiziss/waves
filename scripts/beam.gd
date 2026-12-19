extends Area2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var warning_zone: AnimatedSprite2D = $WarningZone

var config: BeamData
var caster: Node2D
var entities_that_were_hit: Array[Node2D] = []
var knockback_power: float

func _ready() -> void:
	set_physics_process(false)


func setup(
	pos: Vector2,
	caster_scene: Node2D,
	beam_config: BeamData
) -> void:
	if not is_node_ready():
		await ready
	if config != null or is_queued_for_deletion():
		return
	if beam_config == null or not caster_scene:
		push_error("Beam needs a caster and config.")
		queue_free()
		return
		
	config = beam_config
	global_position = pos
	caster = caster_scene
	knockback_power = KnockBackData.KNOCKBACK_POWERS[config.knockback_power]
	
	if config.behaviour != config.BeamBehaviours.OFFSET:
		sprite.hide()
		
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
	if config.warning_zone != null:
		Helpers.apply_transform(warning_zone, config.warning_zone.transform)
		warning_zone.sprite_frames = config.warning_zone.sprite_frames
		warning_zone.show()
	if not animation_player.has_animation(&"Beam"):
		push_error("Beam needs the animation.")
		queue_free()
		return
	set_physics_process(true)
	animation_player.play(&"Beam")
	disable_monitoring()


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


func hide_warning_zone() -> void:
	warning_zone.hide()


func show_sprite(make_visible: bool) -> void:
	if make_visible:
		sprite.show()
	else:
		sprite.hide()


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
		or entity == caster
		or entity.is_queued_for_deletion()
		or entity in entities_that_were_hit
	):
		return
		
	entities_that_were_hit.append(entity)
	entity.take_damage(
		config.damage,
		global_position.direction_to(entity.get_node("Hurtbox/CollisionShape2D").global_position),
		knockback_power
	)


func _finish_beam() -> void:
	if config == null or is_queued_for_deletion():
		return
		
	queue_free()
