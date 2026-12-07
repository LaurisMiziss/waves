class_name SwordSphere
extends Area2D

signal shoot(pos: Vector2, dir: Vector2, shooter: Node2D, projectile: ProjectileData)
signal explode(pos: Vector2, explosion: ExplosionData)

const DIRECTION_COUNT := 8

@onready var warning_zone: AnimatedSprite2D = $WarningZone
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var config: SphereData
var caster: Node2D
var projectiles: Array[ProjectileData] = []
var directions_left: Array[int] = []
var recent_directions: Array[int] = []
var projectiles_fired := 0
var time_to_next_projectile := 0.


func _ready() -> void:
	set_physics_process(false)
	if warning_zone != null:
		warning_zone.hide()


func setup(pos: Vector2, _dir: Vector2, shooter: Node2D, sphere_config: SphereData) -> void:
	if not is_node_ready():
		await ready
	if config != null or is_queued_for_deletion():
		return
	if sphere_config == null or not is_instance_valid(shooter):
		push_error("Sphere needs a caster and SphereData.")
		queue_free()
		return

	config = sphere_config
	caster = shooter
	global_position = pos
	for projectile in [config.first_projectile_data, config.second_projectile_data]:
		if projectile != null:
			projectiles.append(projectile)
	if projectiles.is_empty() or config.projectile_count < 1 or config.shots_per_second <= 0.0:
		push_error("Sphere needs a sword projectile, a positive shot count, and a positive fire rate.")
		queue_free()
		return

	if config.transform != null:
		Helpers.apply_transform(sprite, config.transform)
	if config.collision_shape != null:
		Helpers.apply_box(collision_shape, config.collision_shape, false)
	if config.sprite != null:
		sprite.sprite_frames = config.sprite
	if config.animation_library != null:
		if animation_player.has_animation_library(&""):
			animation_player.remove_animation_library(&"")
		animation_player.add_animation_library(&"", config.animation_library)

	if animation_player.has_animation(&"Levitate"):
		animation_player.play(&"Levitate")
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(caster) or projectiles_fired >= config.projectile_count:
		return
		
	time_to_next_projectile -= delta
	while time_to_next_projectile <= 0.0:
		var projectile := projectiles[projectiles_fired % projectiles.size()]
		shoot.emit(sprite.global_position, _next_direction(), caster, projectile)
		projectiles_fired += 1
		time_to_next_projectile += 1.0 / config.shots_per_second


func _next_direction() -> Vector2:
	if directions_left.is_empty():
		directions_left.assign(range(DIRECTION_COUNT))
		directions_left.shuffle()

	# At a volley boundary, skip directions used by the last two swords.
	var index := 0
	while directions_left[index] in recent_directions:
		index += 1
	var lane: int = directions_left.pop_at(index)
	recent_directions.append(lane)
	if recent_directions.size() > 2:
		recent_directions.pop_front()
	return Vector2.from_angle(lane * TAU / DIRECTION_COUNT)


func _finish_volley() -> void:
	warning_zone.show()
	explode.emit(sprite.global_position, config.explosion_data)
