extends Node2D

@onready var projectile_scene: PackedScene = preload("res://scenes/projectile.tscn")
@onready var explosion_scene: PackedScene = preload("res://scenes/explosion.tscn")
@onready var elipse_scene: PackedScene = preload("res://scenes/elipse.tscn")
@onready var sphere_scene: PackedScene = preload("res://scenes/sphere.tscn")
@onready var beam_scene: PackedScene = preload("res://scenes/beam.tscn")

@onready var projectiles_and_explosions: Node2D = $WorldObjects/ProjectilesAndExplosions

func _ready() -> void:
	$WorldObjects/Enemies/Enemy.shoot.connect(instantiate_projectile)
	$WorldObjects/Enemies/Enemy.beam.connect(instantiate_beam)
	#$WorldObjects/Enemies/Enemy2.shoot.connect(instantiate_projectile)
	#$WorldObjects/Enemies/Enemy2.beam.connect(instantiate_beam)
	#$WorldObjects/Enemies/Enemy3.shoot.connect(instantiate_projectile)
	#$WorldObjects/Enemies/Enemy3.beam.connect(instantiate_beam)
	#$WorldObjects/Enemies/Enemy4.shoot.connect(instantiate_projectile)
	#$WorldObjects/Enemies/Enemy4.beam.connect(instantiate_beam)
	$WorldObjects/Player.shoot.connect(instantiate_projectile)
	$WorldObjects/Player.spawn_sphere.connect(instantiate_sphere)

func instantiate_projectile(
		pos: Vector2,
		dir: Vector2,
		shooter: Node2D,
		projectile_config: ProjectileData,
	) -> void:
	var projectile: Area2D = projectile_scene.instantiate() as Area2D
	projectiles_and_explosions.add_child(projectile)
	projectile.explode.connect(instantiate_explosion, CONNECT_DEFERRED)
	projectile.projectile_has_elipse.connect(instantiate_elipse)
	projectile.setup(pos, dir, shooter, projectile_config)


func instantiate_explosion(
	explosion_position: Vector2,
	explosion_data: ExplosionData
) -> void:
	var explosion: Area2D = explosion_scene.instantiate() as Area2D
	projectiles_and_explosions.add_child(explosion)
	explosion.setup(explosion_position, explosion_data)


func instantiate_elipse(pos, rot, frames, config, anim_lib, projectile) -> void:
	var elipse: Node2D = elipse_scene.instantiate() as Node2D
	projectiles_and_explosions.add_child(elipse)
	elipse.setup(pos, rot, frames, config, anim_lib, projectile)


func instantiate_sphere(
		pos: Vector2,
		dir: Vector2,
		shooter: Node2D,
		sphere_config: SphereData
	) -> void:
	var sphere: Area2D = sphere_scene.instantiate() as Area2D
	projectiles_and_explosions.add_child(sphere)
	sphere.shoot.connect(instantiate_projectile)
	sphere.explode.connect(instantiate_explosion, CONNECT_DEFERRED)
	sphere.setup(pos, dir, shooter, sphere_config)


func instantiate_beam(
	pos: Vector2,
	caster: Node2D,
	beam_config: BeamData
) -> void:
	var beam: Area2D = beam_scene.instantiate() as Area2D
	projectiles_and_explosions.add_child(beam)
	beam.setup(pos, caster, beam_config)
