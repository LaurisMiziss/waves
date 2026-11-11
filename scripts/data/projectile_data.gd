class_name ProjectileData
extends Resource

enum Behaviors { TRAVELING, BEAM, GROUND_HAZARD }
enum WallResponses { SHATTER, EXPLODE, BLOCK }
enum TargetResponses { HIT_ONCE, REPEAT_DAMAGE, EXPLODE }
enum SwordResponses { SHATTER, REFLECT, RECOIL_PLAYER }

@export var speed: float = 0.0
@export var reflectable: bool
@export var behavior: Behaviors = Behaviors.TRAVELING
@export var damage_interval: float = 0.2
@export var growth_duration: float = 1.0
@export var projectile_sprite_frames: SpriteFrames
@export var elipse_sprite_frames: SpriteFrames
@export var default_hitbox: BoxData
@export var hitboxes: Array[BoxData] = []
@export var default_sprite_config: SpriteData
@export var sprite_configs: Array[SpriteData] = []
@export var default_elipse_sprite_config: SpriteData
@export var animation_library: AnimationLibrary
@export var elipse_animation_library: AnimationLibrary
