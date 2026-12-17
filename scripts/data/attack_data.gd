class_name AttackData
extends Resource

@export var animation: StringName = &"Attack_1"
@export var damage: float = 10.0
@export var attack_range: float = 24.0
@export var cooldown: float = 1.2
@export var requires_line_of_sight: bool = true

@export_category("Requirements")
@export var minimal_speed: float = 0.0 
@export var min_attack_range: float = 0.0

@export_category("Costs")
@export_range(0.0, 1000.0, 0.1, "or_greater")
var energy_cost: float = 10.0

@export_group("Alignment")
@export var requires_vertical_alignment: bool = true
@export var y_tolerance: float = 10.0

@export_group("Collision")
@export var hitboxes: Array[BoxData] = []
@export var hurtboxes: Array[BoxData] = []

@export_group("Projectile")
@export var projectile: ProjectileData

@export_group("Beam")
@export var beam: BeamData

@export_group("Knockback")
@export var knockback_power: KnockBackData.Types = KnockBackData.Types.MODERATE

@export_group("Shadows")
@export var shadows: Array[TransformData] = []
