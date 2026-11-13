extends Node2D

@onready var projectile_scene: PackedScene = preload("res://scenes/projectile.tscn")
@onready var explosion_scene: PackedScene = preload("res://scenes/explosion.tscn")
@onready var elipse_scene: PackedScene = preload("res://scenes/elipse.tscn")

@onready var projectiles_and_effects: Node2D = $WorldObjects/Projectiles_Effects
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$WorldObjects/Enemies/Enemy2.shoot.connect(instantiate_projectile)
	$WorldObjects/Enemies/Enemy.shoot.connect(instantiate_projectile)
	$WorldObjects/Enemies/Enemy3.shoot.connect(instantiate_projectile)
	$WorldObjects/Enemies/Enemy4.shoot.connect(instantiate_projectile)
	$WorldObjects/Enemies/Enemy5.shoot.connect(instantiate_projectile)




# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass


func instantiate_projectile(
		pos: Vector2,
		dir: Vector2,
		shooter: Node2D,
		projectile_config: ProjectileData,
		damage
	) -> void:
	var projectile: Area2D = projectile_scene.instantiate() as Area2D
	projectiles_and_effects.add_child(projectile)
	projectile.explode.connect(instantiate_explosion, CONNECT_DEFERRED)
	projectile.projectile_has_elipse.connect(instantiate_elipse)
	projectile.setup(pos, dir, shooter, projectile_config, damage)


func instantiate_explosion(
	explosion_position: Vector2,
	explosion_data: ExplosionData
) -> void:
	var explosion: Area2D = explosion_scene.instantiate() as Area2D
	projectiles_and_effects.add_child(explosion)
	explosion.setup(explosion_position, explosion_data)
	

func instantiate_elipse(pos, rot, frames, config, anim_lib) -> void:
	var elipse: Node2D = elipse_scene.instantiate() as Node2D
	projectiles_and_effects.add_child(elipse)
	elipse.setup(pos, rot, frames, config, anim_lib)
