class_name ExplosionData
extends Resource

@export var damage: float = 0.0

@export_group("Collision")
@export var default_hitbox: BoxData
@export var hitboxes: Array[BoxData] = []

@export_group("Visuals")
@export var sprite_frames: SpriteFrames
@export var default_sprite_config: SpriteData
@export var animation_library: AnimationLibrary
