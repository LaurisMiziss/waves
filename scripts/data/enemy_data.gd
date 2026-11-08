class_name EnemyData
extends Resource

enum Types { CLOSE,  RANGED }
enum Weights { LIGHT, MEDIUM, HEAVY }

@export var display_name: String = "Enemy"

@export_group("Setup")
@export var sprite_position: Vector2 = Vector2(0.0, 0.0)
@export var sprite_scale: Vector2 = Vector2(1.0, 1.0)
@export var body_collision: BoxData
@export var default_hurtbox: BoxData
@export var attack_spacing: float = 22.0

@export_group("Enemy description")
@export var is_elite: bool = false
@export var type: Types = Types.CLOSE
@export var weight: Weights = Weights.MEDIUM

@export_group("Stats")
@export var move_speed: float = 60.0
@export var max_hp: float = 50.0
@export var max_stam: float = 10.0
@export var max_mana: float = 0.0
@export var hp_rps : float = 0.0
@export var stam_rps : float = 1.0
@export var mana_rps : float = 0.5

@export_group("First attack")
@export var first_attack_damage: float = 10.0
@export var first_attack_range: float = 24.0
@export var first_attack_cooldown: float = 1.2
@export var first_attack_requires_vertical_alignment: bool = true
@export var first_attack_y_tolerance: float = 8.0
@export var first_attack_hitboxes: Array[BoxData] = []
@export var first_attack_hurtboxes: Array[BoxData] = []

@export_group("Second attack")
@export var has_second_attack: bool
@export var alternate_with_first_attack: bool = false
@export var second_attack_damage: float = 10.0
@export var second_attack_range: float = 24.0
@export var second_attack_cooldown: float = 1.2
@export var second_attack_requires_vertical_alignment: bool = true
@export var second_attack_y_tolerance: float = 8.0
@export var second_attack_hitboxes: Array[BoxData] = []
@export var second_attack_hurtboxes: Array[BoxData] = []

@export_group("Third attack")
@export var has_third_attack: bool
@export var third_attack_damage: float = 10.0
@export var third_attack_range: float = 24.0
@export var third_attack_cooldown: float = 1.2
@export var third_attack_requires_vertical_alignment: bool = true
@export var third_attack_y_tolerance: float = 8.0
@export var third_attack_hitboxes: Array[BoxData] = []
@export var third_attack_hurtboxes: Array[BoxData] = []
@export var dash_danger_zone_config: DangerZoneData

@export_group("Fourth attack")
@export var has_fourth_attack : bool
@export var fourth_attack_damage: float = 10.0
@export var fourth_attack_range: float = 24.0
@export var fourth_attack_cooldown: float = 1.2
@export var fourth_attack_requires_vertical_alignment: bool = true
@export var fourth_attack_y_tolerance: float = 8.0
@export var fourth_attack_hitboxes: Array[BoxData] = []
@export var fourth_attack_hurtboxes: Array[BoxData] = []
@export var aoe_danger_zone_config: DangerZoneData

@export_group("Projectile information")
@export var projectile_speed: float = 0.0
@export var projectile_scale: Vector2 = Vector2.ONE
@export var default_projectile_hitbox: BoxData
@export var projectile_hitboxes: Array[BoxData]
# what if make projectiles redirectable, if player hits with sword in right moment?
# what if some projectiles disappear on contact, while others explode

@export_group("Visuals")
# checks if this enemy has left side spritesheet
@export var has_left_side_sprite: bool = false
@export var sprite_frames: SpriteFrames
@export var animation_library: AnimationLibrary
@export var projectile_frames: SpriteFrames
@export var projectile_animation_library: AnimationLibrary
