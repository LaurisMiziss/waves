extends Area2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var flying: bool = false
var impacted: bool = false

var direction: Vector2 = Vector2.ZERO
var speed: float = 0.0
var damage: float = 0.0
var shooter: Node2D
var hitboxes: Array[BoxData] = []


func _physics_process(delta: float) -> void:
	if flying:
		global_position += direction * speed * delta

# will calc one more time direction to knight's body
func setup(
		new_pos: Vector2,
		new_dir: Vector2,
		new_hitbox: BoxData,
		new_hitboxes: Array[BoxData],
		new_speed: float,
		new_sprite: SpriteFrames,
		new_scale: Vector2,
		new_anim_lib: AnimationLibrary,
		new_damage: float,
		new_shooter: Node2D
	) -> void:
	global_position = new_pos
	direction = new_dir
	
	if not apply_box(new_hitbox):
		return
	hitboxes = new_hitboxes
	global_rotation = direction.angle()
	speed = new_speed
	
	if not new_sprite:
		return
	sprite.sprite_frames = new_sprite
	sprite.scale = new_scale
	damage = new_damage
	shooter = new_shooter
	
	if animation_player.has_animation_library(&""):
		animation_player.remove_animation_library(&"")
		
	if not new_anim_lib:
		return
	animation_player.add_animation_library(
		&"",
		new_anim_lib
	)
	
	if sprite.sprite_frames.has_animation(&"Projectile") and animation_player.has_animation(&"Fly"):
		flying = true
		animation_player.play(&"Fly")
		
	else:
		push_error("Missing animation configuration.")
		call_deferred(&"queue_free")
		return


func apply_projectile_hitbox(index: int) -> void:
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
		push_error("Missing box configuration.")
		queue_free()
		return false
		
	collision_shape.set_deferred("shape", config.shape)
	collision_shape.set_deferred("position", config.position)
	collision_shape.set_deferred(
		"rotation",
		deg_to_rad(config.rotation_degrees)
	)
	return true


func _on_animation_player_animation_finished(_anim_name: StringName) -> void:
	call_deferred(&"queue_free")


func _on_body_entered(_body: Node2D) -> void:
	if impacted:
		return
		
	impact()


func _on_area_entered(area: Area2D) -> void:
	if impacted:
		return
		
	var target := area.get_parent()
	if target == null or not target.is_in_group("Player"):
		return
		
	impact()
	target.take_damage(damage)


func impact() -> void:
	if impacted:
		return
		
	impacted = true
	flying = false
	set_deferred("monitoring", false)
	
	queue_free()
