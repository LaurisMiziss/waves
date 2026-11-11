extends Area2D

#signal projectile_impacted(
	#pos: Vector2,
#)
signal projectile_has_elipse(
	position: Vector2,
	rotation_radians: float,
	elipse_sprite_frames: SpriteFrames,
	sprite_data: SpriteData,
	elipse_animation_library: AnimationLibrary
)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var stage_probe: ShapeCast2D = $StageProbe
@onready var damage_timer: Timer = $DamageTimer

var player: Node2D = null
var current_index: int = -1
var max_stage: int = -1
var flying: bool = false
var impacted: bool = false
var damage_active: bool = false
var direction: Vector2 = Vector2.ZERO
var speed: float = 0.0
var damage: float = 0.0
var shooter: Node2D
var projectile_config: ProjectileData
var hitboxes: Array[BoxData] = []
var sprite_configs: Array[SpriteData] = []

func _ready() -> void:
	disable_monitoring()


func _physics_process(delta: float) -> void:
	if not flying or impacted:
		return
		
	match projectile_config.behavior:
		ProjectileData.Behaviors.TRAVELING:
			global_position += direction * speed * delta
		ProjectileData.Behaviors.BEAM:
			update_beam_growth()


func update_beam_growth() -> void:
	var progress := clampf(
		animation_player.current_animation_position / projectile_config.growth_duration,
		0.0,
		1.0
	)
	
	var requested_stage := int(progress * (hitboxes.size() + 1)) - 1
	var stage := mini(requested_stage, max_stage)
	
	if stage == current_index:
		return
	
	current_index = stage
	apply_projectile_hitbox(stage)
	apply_sprite_config(stage)


func setup(
		new_pos: Vector2,
		new_dir: Vector2,
		new_shooter: Node2D,
		new_projectile_config: ProjectileData,
		new_damage: float
	) -> void:
	if new_projectile_config == null:
		push_error("Missing projectile configuration.")
		queue_free()
		return
		
	if (
		new_projectile_config.default_hitbox == null
		or new_projectile_config.default_hitbox.shape == null
		or new_projectile_config.default_sprite_config == null
		or new_projectile_config.projectile_sprite_frames == null
		or new_projectile_config.animation_library == null
	):
		push_error("Projectile configuration is incomplete.")
		queue_free()
		return
		
	if not apply_box(collision_shape, new_projectile_config.default_hitbox):
		queue_free()
		return
		
	global_position = new_pos
	direction = new_dir
	global_rotation = direction.angle()
	projectile_config = new_projectile_config
	
	speed = projectile_config.speed
	damage = new_damage
	shooter = new_shooter
	
	hitboxes = projectile_config.hitboxes
	sprite_configs = projectile_config.sprite_configs
	
	var sprite_config: SpriteData = projectile_config.default_sprite_config
	apply_sprite(sprite, sprite_config)
		
	if animation_player.has_animation_library(&""):
		animation_player.remove_animation_library(&"")
	animation_player.add_animation_library(
		&"",
		projectile_config.animation_library
	)
	
	if (
		not projectile_config.projectile_sprite_frames.has_animation(&"Projectile")
		or not animation_player.has_animation(&"Fly")
	):
		push_error("Missing animation configuration.")
		call_deferred(&"queue_free")
		return
		
	if projectile_config.behavior == ProjectileData.Behaviors.BEAM:
		if not calculate_stages():
			queue_free()
			return
			
	if projectile_config.elipse_sprite_frames != null:
		projectile_has_elipse.emit(
			global_position,
			global_rotation,
			projectile_config.elipse_sprite_frames,
			projectile_config.default_elipse_sprite_config,
			projectile_config.elipse_animation_library
		)
		
	sprite.sprite_frames = projectile_config.projectile_sprite_frames
	flying = true
	if projectile_config.behavior != ProjectileData.Behaviors.GROUND_HAZARD:
		enable_monitoring()
	animation_player.play(&"Fly")


func enable_monitoring() -> void:
	if impacted or not flying:
		return
		
	damage_active = true
	set_deferred("monitoring", true)


func disable_monitoring() -> void:
	player = null
	damage_active = false
	set_deferred("monitoring", false)


func _on_body_entered(_body: Node2D) -> void:
	if impacted or not damage_active:
		return
		
	if projectile_config.behavior == ProjectileData.Behaviors.TRAVELING:
		impact()


func _on_area_entered(area: Area2D) -> void:
	if impacted or not damage_active:
		return
		
	var target := area.get_parent()
	if target == null or not target.is_in_group("Player"):
		return
		
	player = target
	
	if projectile_config.behavior == ProjectileData.Behaviors.TRAVELING:
		impact()
		
	elif projectile_config.behavior == ProjectileData.Behaviors.BEAM:
		try_beam_damage()


func _on_area_exited(area: Area2D) -> void:
	if (
		is_instance_valid(player) and 
		is_instance_valid(area) and
		area.get_parent() == player
	):
		player = null


func impact() -> void:
	if impacted:
		return
		
	impacted = true
	flying = false
	damage_active = false
	
	if is_instance_valid(player):
		player.take_damage(damage)
		
	disable_monitoring()
	call_deferred(&"queue_free")


func try_beam_damage() -> void:
	if impacted or not damage_active:
		return
		
	if not is_instance_valid(player) or not damage_timer.is_stopped():
		return
		
	damage_timer.start(projectile_config.damage_interval)
	
	player.take_damage(damage)


func _on_damage_timer_timeout() -> void:
	try_beam_damage()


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
		
	apply_box(collision_shape, hitboxes[index])


func apply_box(target: CollisionShape2D, config: BoxData) -> bool:
	if config == null or config.shape == null or not target:
		push_error("Missing target or box configuration.")
		queue_free()
		return false
		
	target.set_deferred("shape", config.shape)
	target.set_deferred("position", config.position)
	target.set_deferred(
		"rotation",
		deg_to_rad(config.rotation_degrees)
	)
	return true


func apply_sprite_config(index: int) -> void:
	if (
		index < 0 or
		index >= sprite_configs.size() or
		sprite_configs[index] == null
	):
		push_error("Missing sprite configuration.")
		return
		
	var config = sprite_configs[index]
	apply_sprite(sprite, config)


func apply_sprite(target: AnimatedSprite2D, config: SpriteData) -> bool:
	if not target or not config:
		push_error("Missing target or empty sprite configuration.")
		return false
		
	target.position = config.position
	target.scale = config.scale
	target.rotation = deg_to_rad(config.rotation_degrees)
	target.skew = deg_to_rad(config.skew_degrees)
	return true


func stage_hits_wall(config: BoxData) -> bool:
	stage_probe.shape = config.shape
	stage_probe.position = config.position
	stage_probe.rotation = deg_to_rad(config.rotation_degrees)
	stage_probe.target_position = Vector2.ZERO
	
	stage_probe.force_shapecast_update()
	return stage_probe.is_colliding()


func calculate_stages() -> bool:
	max_stage = -1

	if hitboxes.size() != sprite_configs.size():
		push_error("Beam needs matching hitbox and sprite stage counts.")
		return false
		
	for index in range(hitboxes.size()):
		if (
			hitboxes[index] == null
			or hitboxes[index].shape == null
			or sprite_configs[index] == null
		):
			push_error("Incomplete beam stage: %d" % index)
			return false
			
	if projectile_config.damage_interval < 0.0 or projectile_config.growth_duration < 0.0:
		push_error("Interval and growth time can't be negative numbers")
		return false
		
	if stage_hits_wall(projectile_config.default_hitbox):
		return false
		
	for index in range(hitboxes.size()):
		if stage_hits_wall(hitboxes[index]):
			break
			
		max_stage = index
		
	return true


func _on_animation_player_animation_finished(_anim_name: StringName) -> void:
	call_deferred(&"queue_free")
