class_name ExplosionData
extends Resource

@export var damage: float = 0.0
@export var knockback_power: KnockBackData.Types = KnockBackData.Types.MODERATE

@export_group("Collision")
@export var default_hitbox: BoxData
@export var hitboxes: Array[BoxData] = []

@export_group("Visuals")
@export var sprite_frames: SpriteFrames
#rename
@export var default_sprite_config: TransformData
@export var animation_library: AnimationLibrary
