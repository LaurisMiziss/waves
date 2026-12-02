extends CharacterBody2D

@export var weapon_data: Array[WeaponData] = []
@onready var animation_tree : AnimationTree = $AnimationTree
@onready var move_state_machine: AnimationNodeStateMachinePlayback = $AnimationTree.get("parameters/MoveStateMachine/playback")
@onready var action_state_machine: AnimationNodeStateMachinePlayback = $AnimationTree.get("parameters/ActionStateMachine/playback")
@onready var hitbox : Area2D = $Hitbox
@onready var hitbox_cs: CollisionShape2D = $Hitbox/CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var hurtbox_cs: CollisionShape2D = $Hurtbox/CollisionShape2D

enum Actions { NULL, DASH, ATTACK, HURT, DEAD }
enum Weapon { FIRST, SECOND, THIRD }
enum Attacks { BASIC_ATT, FIRST_SP_ATT, SECOND_SP_ATT, ULT_ATT, NULL }
enum Basic_Attack_Part { FP, SP, TP, FoP, FiP, NULL }

var attack_set: Dictionary = {}

var action: Actions = Actions.NULL
var direction := Vector2.ZERO
var aim_direction := Vector2.DOWN
var last_move_direction := Vector2.DOWN
var action_direction := Vector2.DOWN

const SPEED = 90.0
var current_hp: float = 100.0

var current_hitbox: BoxData
var current_hurtbox: BoxData

var can_change_direction: bool = true
var window_is_open: bool = false
var active_attack: Attacks = Attacks.NULL
var active_basic_att_part: Basic_Attack_Part = Basic_Attack_Part.NULL
var active_weapon: Weapon = Weapon.FIRST
var enemies_that_were_hit: Array[CharacterBody2D] = []


func _ready() -> void:
	if weapon_data == null:
		push_error("Player needs an WeaponData resource.")
		set_physics_process(false)
		queue_free()
		return
		
	for i in weapon_data.size():
		attack_set[i] = {
			Attacks.BASIC_ATT: weapon_data[i].basic_attacks,
			Attacks.FIRST_SP_ATT: weapon_data[i].first_special_attack,
			Attacks.SECOND_SP_ATT: weapon_data[i].second_special_attack,
			Attacks.ULT_ATT: weapon_data[i].ultimate_attack
		}
		
	hitbox.monitoring = false
	hitbox_cs.shape = hitbox_cs.shape.duplicate()


func _physics_process(_delta: float) -> void:
	read_movement_input()
	handle_action_input()
	update_velocity()
	move_and_slide()
	update_movement_animation()


func read_movement_input() -> void:
	var mouse_offset := get_global_mouse_position() - global_position
	if mouse_offset.length_squared() > 0.001:
		aim_direction = mouse_offset.normalized()
		
	if can_change_direction:
		direction = Input.get_vector("left", "right", "up", "down")
		
		if direction != Vector2.ZERO:
			last_move_direction = direction


func handle_action_input() -> void:
	if Input.is_action_just_pressed("dash"):
		try_dash()
	elif Input.is_action_just_pressed("basic_attack"):
		try_attack(Attacks.BASIC_ATT)
	elif Input.is_action_just_pressed("f_sp_att"):
		try_attack(Attacks.FIRST_SP_ATT)
	elif Input.is_action_just_pressed("s_sp_att"):
		try_attack(Attacks.SECOND_SP_ATT)
	elif Input.is_action_just_pressed("ult_att"):
		try_attack(Attacks.ULT_ATT)


func can_make_action() -> bool:
	if action == Actions.ATTACK:
		return window_is_open
	return action == Actions.NULL


func try_attack(attack: Attacks) -> void:
	if not can_make_action():
		return
		
	action = Actions.ATTACK
	active_attack = attack
	
	var animation_name: StringName
	
	match attack:
		Attacks.BASIC_ATT:
			var current_anim: StringName = (
				action_state_machine.get_current_node()
			)
			match current_anim:
				&"Start", &"End":
					animation_name = &"Basic_Att_FP"
					active_basic_att_part = Basic_Attack_Part.FP
				&"Basic_Att_FP":
					animation_name = &"Basic_Att_SP"
					active_basic_att_part = Basic_Attack_Part.SP
				&"Basic_Att_SP":
					animation_name = &"Basic_Att_TP"
					active_basic_att_part = Basic_Attack_Part.TP
				&"Basic_Att_TP":
					animation_name = &"Basic_Att_FoP"
					active_basic_att_part = Basic_Attack_Part.FoP
				&"Basic_Att_FoP":
					animation_name = &"Basic_Att_FiP"
					active_basic_att_part = Basic_Attack_Part.FiP
		Attacks.FIRST_SP_ATT:
			animation_name = &"F_Sp_Att"
		Attacks.SECOND_SP_ATT:
			animation_name = &"S_Sp_Att"
		Attacks.ULT_ATT:
			animation_name = &"Ult_Att"
			
	play_action_animation(animation_name, aim_direction)


#func get_attack_facing() -> Vector2:
	#if aim_direction.is_zero_approx():
		#return Vector2.DOWN
		#
	#else:
		#return Vector2(
			#round(aim_direction.x),
			#round(aim_direction.y)
		#)


func try_dash() -> void:
	if not can_make_action():
		return
		
	action = Actions.DASH
	can_change_direction = false
	play_action_animation(&"Dash", last_move_direction)


func update_velocity() -> void:
	match action:
		Actions.DEAD, Actions.HURT:
			velocity = Vector2.ZERO
		Actions.DASH:
			velocity = direction * SPEED * 1.6
		Actions.ATTACK:
			velocity = direction * SPEED * 0.6
		_:
			velocity = direction * SPEED


func play_action_animation(animation_name: StringName, facing: Vector2) -> void:
	var parameter_path := (
		"parameters/ActionStateMachine/%s/blend_position"
		% animation_name
	)
	animation_tree.set(parameter_path, facing)
	
	action_state_machine.start(animation_name, true)
	animation_tree.set(
		"parameters/OneShot/request",
		AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE
	)


func update_movement_animation() -> void:
	if direction != Vector2.ZERO:
		move_state_machine.travel("Run")
		animation_tree.set(
			"parameters/MoveStateMachine/Run/blend_position",
			direction
		)
		animation_tree.set(
			"parameters/MoveStateMachine/Idle/blend_position",
			direction
		)
	else:
		move_state_machine.travel("Idle")


#func finish_action() -> void:
	#if action == Actions.ATTACK or action == Actions.DASH:
		#action = Actions.NONE
#
#
func take_damage(amount: float) -> void:
	print("had:", current_hp)
	#if action == Actions.DEAD or amount <= 0.0:
		#return
	#
	#current_hp = maxf(current_hp - amount, 0.0)
	#
	#if current_hp > 0.0:
		#action = Actions.HURT
		#velocity = Vector2.ZERO
		##play_action_animation(&"Hurt", last_move_direction)
		#await get_tree().create_timer(0.0).timeout
		#action = Actions.NONE
#
	##health_changed.emit(current_hp, data.max_hp)
	#print("now:",current_hp)
	#if current_hp <= 0.0:
		##die()
		#pass
		##get_tree().quit()


func _on_hitbox_area_entered(area: Area2D) -> void:
	var enemy: = area.get_parent()
	if (
		enemy and
		not enemies_that_were_hit.has(enemy) and
		enemy.has_method(&"take_damage")
	):
		enemy.take_damage(10.0)
		enemies_that_were_hit.append(enemy)


func _on_animation_tree_animation_finished(anim_name: StringName) -> void:
	if action != Actions.ATTACK and action != Actions.DASH:
		return
		
	disable_monitoring()
	close_attack_window()
	reset_hurtbox()
	active_attack = Attacks.NULL
	action = Actions.NULL
	can_change_direction = true
	active_basic_att_part = Basic_Attack_Part.NULL
	enemies_that_were_hit = []


func get_direction_name() -> String:
	if absf(aim_direction.x) > absf(aim_direction.y):
		return "right" if aim_direction.x > 0 else "left"
	else:
		return "down" if aim_direction.y > 0 else "up"


func apply_attack_hitbox(index: int) -> void:
	if action != Actions.ATTACK or active_attack == Attacks.NULL:
		return
		
	var direction_name := get_direction_name()
	var hitboxes: Array = []
	if active_attack == Attacks.BASIC_ATT:
		hitboxes = (
			attack_set[active_weapon][active_attack]
			[active_basic_att_part][direction_name].hitboxes
		)
	else:
		hitboxes = (
			attack_set[active_weapon][active_attack]
			[direction_name].hitboxes
		)
		
	if (
		index < 0
		or index >= hitboxes.size()
		or hitboxes[index] == null
		or hitboxes[index].shape == null
	):
		current_hitbox = null
		disable_monitoring()
		push_error("Missing hitbox configuration or shape.")
		return
		
	current_hitbox = hitboxes[index]
	Helpers.apply_box(hitbox_cs, current_hitbox, false)


func apply_attack_hurtbox(index: int) -> void:
	if action != Actions.ATTACK or active_attack == Attacks.NULL:
		return
		
	var direction_name := get_direction_name()
	var hurtboxes: Array = []
	if active_attack == Attacks.BASIC_ATT:
		hurtboxes = (
			attack_set[active_weapon][active_attack]
			[active_basic_att_part][direction_name].hurtboxes
		)
	else:
		hurtboxes = (
			attack_set[active_weapon][active_attack]
			[direction_name].hurtboxes
		)
		
	if (
		index < 0
		or index >= hurtboxes.size()
		or hurtboxes[index] == null
		or hurtboxes[index].shape == null
	):
		#current_hurtbox = data.default_hurtbox
		#Helpers.apply_box(hurtbox_cs, current_hurtbox, sprite.flip_h)
		#apply default hurtbox, it should come from hero data, not weapon
		push_error("Missing hurtbox configuration or shape.")
		return
		
	current_hurtbox = hurtboxes[index]
	Helpers.apply_box(hurtbox_cs, current_hurtbox, false)


func reset_hurtbox() -> void:
	current_hurtbox = weapon_data[active_weapon].default_hurtbox
	Helpers.apply_box(hurtbox_cs, current_hurtbox, false)


func enable_monitoring() -> void:
	hitbox.monitoring = true


func disable_monitoring() -> void:
	hitbox.monitoring = false


func open_attack_window() -> void:
	window_is_open = true


func close_attack_window() -> void:
	window_is_open = false
