class_name WeaponData
extends Resource

enum Attacks { BASIC_ATT, FIRST_SP_ATT, SECOND_SP_ATT, ULT_ATT, NULL }

@export_group("Weapon description")
@export var id: int = 0
@export var display_name: String = "Sword"

@export_group("Collision")
@export var default_hurtbox: BoxData

@export_group("Attack set")
@export var basic_attacks: Array[WeaponAttackData] = []

@export_group("Visuals")
@export var animation_library: AnimationLibrary

@export var special_attacks: Dictionary[Attacks, WeaponAttackData] = {
	Attacks.FIRST_SP_ATT: null,
	Attacks.SECOND_SP_ATT: null,
	Attacks.ULT_ATT: null,
}
