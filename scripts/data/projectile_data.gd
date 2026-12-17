class_name ProjectileData
extends Resource

enum Behaviors { TRAVELING, BEAM, GROUND_HAZARD, THROUGH }
enum SwordResponses { SHATTER, REFLECT, RECOIL_PLAYER }

@export var speed: float = 0.0
@export var damage: float = 5.0
@export var behavior: Behaviors = Behaviors.TRAVELING
@export var explosion_data: ExplosionData
@export var damage_interval: float = 0.2
@export var growth_duration: float = 1.0
@export var projectile_sprite_frames: SpriteFrames
@export var elipse_sprite_frames: SpriteFrames
@export var default_hitbox: BoxData
@export var hitboxes: Array[BoxData] = []
@export var default_sprite_config: TransformData
@export var sprite_configs: Array[TransformData] = []
@export var default_elipse_sprite_config: TransformData
@export var default_frame_association_with_hitbox: int = 0
@export var frames_associations_with_hitboxes: Array[int] = []
@export var animation_library: AnimationLibrary
@export var elipse_animation_library: AnimationLibrary

@export_group("Ground hazard warning")
@export var warning_zone_sprite_frames: SpriteFrames
@export var warning_zone_transform: TransformData
@export var cluster_eruption_frames: Array[int] = []
@export var first_crack_px: Vector2 = Vector2.ZERO
@export var cluster_spacing_px: float = 0.0

@export_group("Knockback")
@export var knockback_power: KnockBackData.Types = KnockBackData.Types.MODERATE
