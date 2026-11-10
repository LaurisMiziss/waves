extends Area2D

signal projectile_impacted(
	pos: Vector2,
)
enum On_Contacts { NONE, PIERCE, EXPLODE }

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var flying: bool = false
var impacted: bool = false
var direction: Vector2 = Vector2.ZERO
var speed: float = 0.0
var damage: float = 0.0
var redirectable: bool = false
var on_contact: On_Contacts = On_Contacts.PIERCE
var shooter: Node2D
var projectile_config: ProjectileData
var hitboxes: Array[BoxData] = []
var sprite_configs: Array[SpriteData] = []


func _physics_process(delta: float) -> void:
	if flying:
		global_position += direction * speed * delta


func setup(
		new_pos: Vector2,
		new_dir: Vector2,
		new_shooter: Node2D,
		new_projectile_config: ProjectileData,
		new_damage: float
	) -> void:
	if not new_projectile_config:
		push_error("Missing projectile configuration.")
		return
		
	global_position = new_pos
	direction = new_dir
	global_rotation = direction.angle()
	shooter = new_shooter
	projectile_config = new_projectile_config
	redirectable = projectile_config.redirectable
	on_contact = projectile_config.on_contact as On_Contacts
	damage = new_damage
	speed = projectile_config.speed
		
	if not projectile_config.default_hitbox:
		push_error("Missing projectile's hitbox configuration.")
		return
		
	hitboxes = projectile_config.hitboxes
	apply_box(projectile_config.default_hitbox)
		
	if not projectile_config.default_sprite_config:
		push_error("Missing projectile's sprite configuration.")
		return
	
	sprite_configs = projectile_config.sprite_config
	var sprite_config: SpriteData = projectile_config.default_sprite_config
	
	sprite.position = sprite_config.position
	sprite.scale = sprite_config.scale
	sprite.rotation = deg_to_rad(sprite_config.rotation_degrees)
	sprite.skew = sprite_config.skew
		
	if animation_player.has_animation_library(&""):
		animation_player.remove_animation_library(&"")
		
	if not projectile_config.animation_library:
		return
		
	animation_player.add_animation_library(
		&"",
		projectile_config.animation_library
	)
	
	if (
		projectile_config.sprite_frames.has_animation(&"Projectile") and 
		animation_player.has_animation(&"Fly")
	):
		sprite.sprite_frames = projectile_config.sprite_frames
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
	projectile_impacted.emit(global_position)
	
	set_deferred("monitoring", false)
	queue_free()


func disable_monitoring() -> void:
	monitoring = false


func apply_sprite_config(index: int) -> void:
	if index < 0 or index >= sprite_configs.size():
		push_error("Missing sprite configuration.")
		return
		
	var config = projectile_config.sprite_config[index]
	
	sprite.position = config.position
	sprite.scale = config.scale
	sprite.rotation = deg_to_rad(config.rotation_degrees)
	sprite.skew = config.skew
