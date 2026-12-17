class_name EnemyData
extends Resource

enum CombatBehaviors { BRAWLER, SKIRMISHER, RAIDER, DEFENDER }
enum Weights { LIGHT, MEDIUM, HEAVY }

@export_group("Enemy description")
@export var display_name: String = "Enemy"
@export var behavior: CombatBehaviors = CombatBehaviors.BRAWLER
@export var is_elite: bool = false

@export_group("Setup")
@export var transform: TransformData
@export var shadow_transform: TransformData
@export var body_collision: BoxData
@export var default_hurtbox: BoxData

@export_group("Stats")
@export var move_speed: float = 60.0
@export var acceleration: float = 30.0
@export var max_hp: float = 50.0
@export var max_energy: float = 50.0
@export var energy_rps: float = 3.0

@export_group("Attack set")
# kodifikators
@export var first_attack: AttackData
@export var second_attack: AttackData
@export var third_attack: AttackData
@export var fourth_attack: AttackData
@export var alternate_with_first_attack: bool = false

@export_group("Warnings")
@export var dash_base_data: WarningZoneData
@export var dash_rotation_data: TransformData
@export var dash_arrow_data: WarningZoneData
@export var aoe_data: WarningZoneData

@export_group("Visuals")
@export var has_left_side_sprite: bool = false
@export var sprite_frames: SpriteFrames
@export var animation_library: AnimationLibrary
@export var shadow_sprite_frames: SpriteFrames

@export_group("Navigation Avoidance")
@export var uses_avoidance: bool = true
@export var avoidance_radius: float = 10.0
@export var avoidance_neighbor_distance: float = 100.0
@export var avoidance_time_horizon_agents: float = 0.5
@export_range(0.0, 1.0, 0.05) var avoidance_priority: float = 0.5

@export_group("Combat positioning")
@export var preferred_slots: Array[Combat_Slots.Slots] = []

@export_group("Upper Bar")
@export var upper_bar_anchor_transform: TransformData
@export var health_bar_position_x: float
@export var damage_text_anchor_transform: TransformData
@export var projectile_warning_data: WarningZoneData

@export_group("Physical properties")
@export var weight: KnockBackData.Types = KnockBackData.Types.MODERATE
