extends Node2D

@onready var projectile_scene: PackedScene = preload("res://scenes/projectile.tscn")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$WorldObjects/Enemies/Enemy.shoot.connect(spawn_projectile)
	$WorldObjects/Enemies/Enemy3.shoot.connect(spawn_projectile)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass


func spawn_projectile(
		pos: Vector2,
		dir: Vector2,
		hitbox: BoxData,
		hitboxes: Array[BoxData],
		speed: float,
		sprite: SpriteFrames,
		sprite_scale: Vector2,
		anim_library: AnimationLibrary,
		damage: float,
		shooter: Node2D
	) -> void:
	var projectile: Area2D = projectile_scene.instantiate() as Area2D
	$WorldObjects/Projectiles.add_child(projectile)
	projectile.setup(
		pos, dir, hitbox, hitboxes, speed, sprite,
		sprite_scale, anim_library, damage, shooter
	)
