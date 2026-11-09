class_name ProjectileData
extends Resource

enum On_Contacts { NONE, PIERCE, EXPLODE }

@export var speed: float = 0.0
@export var redirectable: bool
@export var on_contact: On_Contacts
@export var sprite_frames: SpriteFrames	
@export var default_hitbox: BoxData
@export var hitboxes: Array[BoxData]
@export var default_sprite_config: SpriteData
@export var sprite_config: Array[SpriteData]
@export var animation_library: AnimationLibrary
