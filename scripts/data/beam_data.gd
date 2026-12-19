class_name BeamData
extends Resource

enum BeamBehaviours { OFFSET, TARGET, AOE }

@export var transform: TransformData
@export var behaviour: BeamBehaviours
@export var default_hitbox: BoxData
@export var hitboxes: Array[BoxData] = []
@export var sprite: SpriteFrames
@export var animation_library: AnimationLibrary
@export var spawn_offset: Vector2
@export var damage: float = 10.0
@export var knockback_power: KnockBackData.Types = KnockBackData.Types.MODERATE
@export var warning_zone: WarningZoneData
