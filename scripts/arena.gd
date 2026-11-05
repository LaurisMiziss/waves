extends Node2D

@onready var projectile_scene: PackedScene = preload("res://scenes/projectile.tscn")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$WorldObjects/Enemies/Enemy.shoot.connect(spawn_projectile)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass


func spawn_projectile(
		pos: Vector2,
		dir: Vector2,
		speed: float,
		dis: bool,
		sprite: SpriteFrames
	) -> void:
	var projectile: Area2D = projectile_scene.instantiate() as Area2D
	projectile.setup(pos, dir, speed, dis, sprite)
	$WorldObjects/Projectiles.add_child(projectile)
