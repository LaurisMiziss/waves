extends Area2D

signal explode(
	position: Vector2,
	explosion_data: ExplosionData
)
signal projectile_has_elipse(
	position: Vector2,
	rotation_radians: float,
	elipse_sprite_frames: SpriteFrames,
	sprite_data: TransformData,
	elipse_animation_library: AnimationLibrary,
	projectile: Area2D
)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var stage_probe: ShapeCast2D = $StageProbe
@onready var damage_timer: Timer = $DamageTimer
@onready var warning_zone: AnimatedSprite2D = $WarningZone
@onready var player: Node2D
@onready var screen_notifier: VisibleOnScreenNotifier2D = $VisibleOnScreenNotifier2D


const ROT_SPEED := 0.8
var damaged_entities: Array = []
var current_index: int = -1
var max_stage: int = -1
var max_frame: int = -1
var allowed_cluster_count: int = 0
var hazard_frame_size: Vector2 = Vector2.ZERO
var warning_frame_count: int = 0
var total_frames: int = 0
var flying: bool = false
var impacted: bool = false
var damage_active: bool = false
var direction: Vector2 = Vector2.ZERO
var speed: float = 0.0
var damage: float = 0.0
var shooter: Node2D
var projectile_config: ProjectileData
var hitboxes: Array[BoxData] = []
var sprite_configs: Array[TransformData] = []
var frames_associations: Array[int] = []


func _ready() -> void:
	disable_monitoring()
	warning_zone.hide()


func _physics_process(delta: float) -> void:
	if not flying or impacted:
		return
	match projectile_config.behavior:
		ProjectileData.Behaviors.BEAM:
			update_beam_growth()
			rotate_beam(delta)
			try_beam_damage()
		ProjectileData.Behaviors.GROUND_HAZARD:
				update_hazard_growth()
		_:
			global_position += direction * speed * delta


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


func update_hazard_growth() -> void:
	var progress := clampf(
		animation_player.current_animation_position / projectile_config.growth_duration,
		0.0,
		1.0
	)
	
	var frame := mini(
		int(total_frames * progress),
		max_frame
	)
	
	if frame == current_index:
		return
		
	var previous_frame := current_index
	current_index = frame
	
	var first_eruption := projectile_config.cluster_eruption_frames[0]
	sprite.visible = frame >= first_eruption
	apply_frame(frame)
	update_hazard_warning(frame)
	
	for i in range(frames_associations.size()):
		var start_frame := frames_associations[i]
		if previous_frame < start_frame and start_frame <= frame:
			apply_projectile_hitbox(i)
		
	var default_start := projectile_config.default_frame_association_with_hitbox
	if previous_frame < default_start and default_start <= frame:
		enable_monitoring()


func rotate_beam(delta) -> void:
	if not shooter.is_in_group(&"Enemy") or not is_instance_valid(player):
		return
		
	direction = global_position.direction_to(player.get_node("Hurtbox/CollisionShape2D").global_position)
	global_rotation = rotate_toward(
		global_rotation,
		direction.angle(), 
		ROT_SPEED * delta
	)


func setup(
	new_pos: Vector2,
	new_dir: Vector2,
	new_shooter: Node2D,
	new_projectile_config: ProjectileData,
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
		
	projectile_config = new_projectile_config
	global_position = new_pos
	direction = new_dir
	
	if not apply_box(collision_shape, new_projectile_config.default_hitbox):
		queue_free()
		return
	
	global_rotation = direction.angle()
		
	if projectile_config.behavior == ProjectileData.Behaviors.GROUND_HAZARD:
		sprite.flip_v = direction.x < 0.0
	
	speed = projectile_config.speed
	damage = projectile_config.damage
	shooter = new_shooter
	
	hitboxes = projectile_config.hitboxes
	sprite_configs = projectile_config.sprite_configs
	frames_associations = projectile_config.frames_associations_with_hitboxes
	
	var sprite_config: TransformData = projectile_config.default_sprite_config
	apply_sprite(sprite, sprite_config)
	
	if shooter.is_in_group(&"Player"):
		self.set_collision_mask_value(7, 64)
	else:
		self.set_collision_mask_value(6, 32)
		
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
		
	sprite.sprite_frames = projectile_config.projectile_sprite_frames
	
	if projectile_config.elipse_sprite_frames != null:
		projectile_has_elipse.emit(
			global_position,
			global_rotation,
			projectile_config.elipse_sprite_frames,
			projectile_config.default_elipse_sprite_config,
			projectile_config.elipse_animation_library,
			self
		)
		
	match projectile_config.behavior:
		ProjectileData.Behaviors.BEAM:
			if not calculate_stages():
				queue_free()
				return
				
			player = get_tree().get_first_node_in_group(&"Player")
				
		ProjectileData.Behaviors.GROUND_HAZARD:
			if not calculate_frames():
				queue_free()
				return
				
			var warning_frames := projectile_config.warning_zone_sprite_frames
			if warning_frames == null or not warning_frames.has_animation(&"Warning_Zone"):
				push_error("Ground hazard needs a Warning_Zone animation.")
				queue_free()
				return
				
			warning_frame_count = warning_frames.get_frame_count(&"Warning_Zone")
			var frame_texture := sprite.sprite_frames.get_frame_texture(&"Projectile", 0)
			if warning_frame_count == 0 or frame_texture == null:
				push_error("Missing warning frames or ground hazard frame texture.")
				queue_free()
				return
				
			hazard_frame_size = frame_texture.get_size()
			sprite.stop()
			sprite.animation = &"Projectile"
			warning_zone.stop()
			Helpers.apply_transform(warning_zone, projectile_config.warning_zone_transform)
			warning_zone.sprite_frames = warning_frames
			warning_zone.animation = &"Warning_Zone"
			sprite.z_index = -1
			sprite.y_sort_enabled = true
			
	if (
		projectile_config.behavior != projectile_config.Behaviors.TRAVELING
		and projectile_config.behavior != projectile_config.Behaviors.THROUGH
	):
			shooter.got_hurt.connect(shooter_got_hurt)
		
	if shooter.is_in_group(&"Enemy") and projectile_config.behavior in [
		ProjectileData.Behaviors.TRAVELING,
		ProjectileData.Behaviors.THROUGH
	]:
		var warnings := get_tree().get_first_node_in_group(
			&"ProjectileWarnings"
		) as ProjectileWarnings
		
		if warnings:
			warnings.track(screen_notifier, direction)
			
	flying = true
	animation_player.play(&"Fly")
	
	if projectile_config.behavior == ProjectileData.Behaviors.GROUND_HAZARD:
		update_hazard_growth()
	else:
		enable_monitoring()


func enable_monitoring() -> void:
	if impacted or not flying:
		return
		
	damage_active = true
	set_deferred("monitoring", true)


func disable_monitoring() -> void:
	damaged_entities = []
	damage_active = false
	set_deferred("monitoring", false)


func _on_body_entered(_body: Node2D) -> void:
	if impacted or not damage_active:
		return
		
	if (
		projectile_config.behavior == ProjectileData.Behaviors.TRAVELING
		or projectile_config.behavior == ProjectileData.Behaviors.THROUGH
	):
		impact(null)


func _on_area_entered(area: Area2D) -> void:
	if impacted or not damage_active:
		return
		
	var target := area.get_parent()
	if (
		target == null 
		or (
			not target.is_in_group(&"Player") 
			and not target.is_in_group(&"Enemy")
		)
	):
		return
		
	match projectile_config.behavior:
		ProjectileData.Behaviors.GROUND_HAZARD:
			if target in damaged_entities:
				return
			damaged_entities.append(target)
			#should test it
			target_take_damage(target)
			
		ProjectileData.Behaviors.BEAM:
			damaged_entities.append(target)
			
		ProjectileData.Behaviors.TRAVELING:
			impact(target)
			
		ProjectileData.Behaviors.THROUGH:
			through(target)


func _on_area_exited(area: Area2D) -> void:
	var entity := area.get_parent()
	if (
			projectile_config.behavior != ProjectileData.Behaviors.THROUGH
			and is_instance_valid(entity)
			and (entity.is_in_group(&"Player") or entity.is_in_group(&"Enemy"))
		):
		damaged_entities.erase(entity)


func impact(target: Node2D) -> void:
	if impacted:
		return
		
	impacted = true
	flying = false
	damage_active = false
	
	if is_instance_valid(target):
		target_take_damage(target)
		
	if projectile_config.explosion_data:
		call_explode()
	
	disable_monitoring()
	queue_free()


func through(target: Node2D) -> void:
	if target in damaged_entities:
		return
		
	damaged_entities.append(target)
	if is_instance_valid(target):
		target_take_damage(target)


func try_beam_damage() -> void:
	if impacted or not damage_active:
		return
		
	if not damage_timer.is_stopped():
		return
		
	damage_timer.start(projectile_config.damage_interval)
	
	for entity in damaged_entities:
		target_take_damage(entity)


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
		
	var box_position := config.position
	var box_rotation := deg_to_rad(config.rotation_degrees)
	
	if projectile_config.behavior == ProjectileData.Behaviors.GROUND_HAZARD and direction.x < 0.0:
		var pivot_y := 2.0
		box_position.y = 2.0 * pivot_y - config.position.y
		box_rotation = -box_rotation
		
	target.set_deferred("position", box_position)
	target.set_deferred("rotation", box_rotation)
	target.set_deferred("shape", config.shape)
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


func apply_sprite(target: AnimatedSprite2D, config: TransformData) -> bool:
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
	if projectile_config.behavior == ProjectileData.Behaviors.GROUND_HAZARD and direction.x < 0.0:
		var pivot_y := 2.0
		stage_probe.position.y = 2.0 * pivot_y - config.position.y
		stage_probe.rotation = -stage_probe.rotation
	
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
			
	if (
		projectile_config.damage_interval <= 0.0 
		or projectile_config.growth_duration <= 0.0
	):
		push_error("Interval and growth time can't be negative numbers")
		return false
		
	if stage_hits_wall(projectile_config.default_hitbox):
		return false
		
	for index in range(hitboxes.size()):
		if stage_hits_wall(hitboxes[index]):
			break
			
		max_stage = index
		
	return true


func calculate_frames() -> bool:
	total_frames = projectile_config.projectile_sprite_frames.get_frame_count(&"Projectile")
	if total_frames <= 0 or projectile_config.growth_duration <= 0.0:
		push_error("Ground hazard needs frames and a positive growth duration.")
		return false
		
	if hitboxes.size() != frames_associations.size():
		push_error("Each ground hazard hitbox needs one start frame.")
		return false
		
	var default_start := projectile_config.default_frame_association_with_hitbox
	if default_start < 0 or default_start >= total_frames:
		push_error("Default hazard hitbox start frame is outside the animation.")
		return false
		
	var previous_start := default_start
	for i in range(hitboxes.size()):
		var start_frame := frames_associations[i]
		if hitboxes[i] == null or hitboxes[i].shape == null:
			push_error("Missing ground hazard hitbox at index %d." % i)
			return false
		if start_frame <= previous_start or start_frame >= total_frames:
			push_error("Hitbox start frames must be in bounds and strictly increasing.")
			return false
		previous_start = start_frame
		
	var eruptions := projectile_config.cluster_eruption_frames
	if eruptions.is_empty() or eruptions[0] != default_start:
		push_error("The first cluster must erupt on the default hitbox start frame.")
		return false
		
	for i in range(eruptions.size()):
		var eruption := eruptions[i]
		if eruption < 0 or eruption >= total_frames:
			push_error("Cluster eruption frame is outside the animation.")
			return false
		if i > 0 and eruption <= eruptions[i - 1]:
			push_error("Cluster eruption frames must be strictly increasing.")
			return false
			
	if stage_hits_wall(projectile_config.default_hitbox):
		return false
		
	max_frame = total_frames - 1
	for i in range(hitboxes.size()):
		if stage_hits_wall(hitboxes[i]):
			max_frame = frames_associations[i] - 1
			break
			
	allowed_cluster_count = 0
	for eruption in eruptions:
		if eruption > max_frame:
			break
		allowed_cluster_count += 1
		
	return true


func apply_frame(frame_index: int) -> void:
	sprite.frame = frame_index


func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	if anim_name == &"Fly":
		call_deferred(&"queue_free")


func warning_hits_wall(position_x: float) -> bool:
	stage_probe.position.x = position_x
	stage_probe.target_position = Vector2.ZERO
	stage_probe.force_shapecast_update()
	return stage_probe.is_colliding()


func update_hazard_warning(hazard_frame: int) -> void:
	for cluster in range(allowed_cluster_count):
		var eruption_frame := projectile_config.cluster_eruption_frames[cluster]
		var warning_start := eruption_frame - warning_frame_count
		
		if hazard_frame >= warning_start and hazard_frame < eruption_frame:
			place_warning(cluster)
			warning_zone.frame = hazard_frame - warning_start
			warning_zone.show()
			return
			
	warning_zone.hide()


func place_warning(cluster: int) -> void:
	var frame_texture := sprite.sprite_frames.get_frame_texture(&"Projectile", 0)
	var frame_size := frame_texture.get_size()
	var point := projectile_config.first_crack_px
	point.x += cluster * projectile_config.cluster_spacing_px
	
	if sprite.flip_v:
		point.y = frame_size.y - point.y
		
	if sprite.centered:
		point -= frame_size * 0.5
		
	warning_zone.position = sprite.transform * (sprite.offset + point)


func call_explode() -> void:
	explode.emit(
		sprite.global_position,
		projectile_config.explosion_data
	)


func shooter_got_hurt() -> void:
	impacted = true
	flying = false
	disable_monitoring()
	damage_timer.stop()
	animation_player.stop()
	queue_free()


func target_take_damage(target: Node2D) -> void:
	target.take_damage(
		damage,
		global_position.direction_to(target.global_position),
		KnockBackData.KNOCKBACK_POWERS[projectile_config.knockback_power]
	)
