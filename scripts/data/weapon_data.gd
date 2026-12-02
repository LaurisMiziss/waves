class_name WeaponData
extends Resource

@export_group("Weapon description")
@export var display_name: String = "Sword"

@export_group("Collision")
@export var body_collision: BoxData
@export var default_hurtbox: BoxData

@export_group("Attack set")
@export var basic_attacks: Array[WeaponAttackData] = []
@export var first_special_attack: WeaponAttackData
@export var second_special_attack: WeaponAttackData
@export var ultimate_attack: WeaponAttackData
