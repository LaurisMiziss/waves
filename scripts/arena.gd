extends Node2D

@onready var projectile_scene: PackedScene = preload("res://scenes/projectile.tscn")
@onready var explosion_scene: PackedScene = preload("res://scenes/explosion.tscn")
@onready var elipse_scene: PackedScene = preload("res://scenes/elipse.tscn")
@onready var sphere_scene: PackedScene = preload("res://scenes/sphere.tscn")

@onready var projectiles_and_explosions: Node2D = $WorldObjects/ProjectilesAndExplosions

func _ready() -> void:
	$WorldObjects/Enemies/Enemy5.shoot.connect(instantiate_projectile)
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


func instantiate_elipse(pos, rot, frames, config, anim_lib) -> void:
	var elipse: Node2D = elipse_scene.instantiate() as Node2D
	projectiles_and_explosions.add_child(elipse)
	elipse.setup(pos, rot, frames, config, anim_lib)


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
