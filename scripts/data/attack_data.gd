class_name AttackData
extends Resource

@export var animation: StringName = &"Attack_1"
@export var damage: float = 10.0
@export var attack_range: float = 24.0
@export var cooldown: float = 1.2

@export_group("Alignment")
@export var requires_vertical_alignment: bool = true
@export var y_tolerance: float = 8.0

@export_group("Collision")
@export var hitboxes: Array[BoxData] = []
@export var hurtboxes: Array[BoxData] = []

@export_group("Projectile")
@export var projectile: ProjectileData
