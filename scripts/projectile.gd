extends Area2D


@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
var direction: Vector2 = Vector2.ZERO
var speed: float = 0.0
var disappear: bool


func _ready() -> void:
	sprite.play(&"Projectile")


func _process(delta: float) -> void:
	position += direction * speed * delta


func setup(
		pos: Vector2,
		new_dir: Vector2,
		new_speed: float,
		new_dis: bool,
		new_sprite: SpriteFrames
	) -> void:
	global_position = pos
	direction = new_dir
	speed = new_speed
	disappear = new_dis
	$AnimatedSprite2D.sprite_frames = new_sprite


func _on_animated_sprite_2d_animation_finished() -> void:
	if disappear:
		call_deferred(&"queue_free")
