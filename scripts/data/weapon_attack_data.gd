class_name WeaponAttackData
extends Resource

@export var right: AttackBoxesData
@export var left: AttackBoxesData
@export var up: AttackBoxesData
@export var down: AttackBoxesData

@export var projectile: ProjectileData
@export var sphere: SphereData

@export_group("Knockback")
@export_range(0.0, 100.0) var knockback_power: float = 0.0
