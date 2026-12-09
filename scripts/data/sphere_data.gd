class_name SphereData
extends Resource

@export var transform: TransformData
@export var collision_shape: BoxData
@export var first_projectile_data: ProjectileData
@export var second_projectile_data: ProjectileData
@export var sprite: SpriteFrames
@export var animation_library: AnimationLibrary
@export var spawn_offset: Dictionary = {
	Vector2.DOWN: Vector2.DOWN,
	Vector2.UP: Vector2.UP,
	Vector2.RIGHT: Vector2.RIGHT,
	Vector2.LEFT: Vector2.LEFT
}
@export var explosion_data: ExplosionData
@export var marker_transform: TransformData
@export var warning_zone_data: WarningZoneData

@export_group("Projectile volley")
@export_range(1, 200, 1, "or_greater") var projectile_count: int = 40
@export_range(0.1, 60.0, 0.1, "or_greater") var shots_per_second: float = 12.0
