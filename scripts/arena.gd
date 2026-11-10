extends Node2D

@onready var projectile_scene: PackedScene = preload("res://scenes/projectile.tscn")
@onready var effect_scene: PackedScene = preload("res://scenes/effect.tscn")
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$WorldObjects/Enemies/Enemy2.shoot.connect(instantiate_projectile)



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
	$WorldObjects/Projectiles_Effects.add_child(projectile)
	projectile.projectile_impacted.connect(instantiate_effect)
	projectile.setup(pos, dir, shooter, projectile_config, damage)


func instantiate_effect(pos: Vector2) -> void:
	var effect: Area2D = effect_scene.instantiate() as Area2D
	$WorldObjects/Projectiles_Effects.add_child.call_deferred(effect)
	effect.setup(pos)
