extends CharacterBody2D

signal shoot(
	pos: Vector2,
	dir: Vector2,
	shooter: Node2D,
	projectile_config: ProjectileData
)
signal spawn_sphere(
	pos: Vector2,
	dir: Vector2,
	shooter: Node2D,
	sphere_config: SphereData
)


const WEAPON_LIBRARY_NAME: StringName = &"Weapon"
const GALE_EDGE_ID: int = 1
const DRAGON_TOOTH_ID: int = 2
const MAX_MOVE_SPEED := 90.0
const ACCELERATION := 70.0
const HURT_IMMUNITY := 0.60
const BASIC_STATES: Array[StringName] = [
	&"Basic_Att_FP", &"Basic_Att_SP", &"Basic_Att_TP",
	&"Basic_Att_FoP", &"Basic_Att_FiP",
]

enum Actions { NULL, DASH, ATTACK, HURT, HEALING, DEAD }

@export var weapon_lib: WeaponLibrary
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var move_state_machine: AnimationNodeStateMachinePlayback = (
	animation_tree.get("parameters/MoveStateMachine/playback")
)
@onready var action_state_machine: AnimationNodeStateMachinePlayback = (
	animation_tree.get("parameters/ActionStateMachine/playback")
)
@onready var hitbox: Area2D = $Hitbox
@onready var hitbox_cp: CollisionPolygon2D = $Hitbox/CollisionPolygon2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var hurtbox_cs: CollisionShape2D = $Hurtbox/CollisionShape2D
var knockback := Knockback.new()

var active_weapon_id: int = GALE_EDGE_ID
var active_weapon_data: WeaponData
var active_attack: WeaponData.Attacks = WeaponData.Attacks.NULL
var active_boxes: AttackBoxesData
var current_hitbox: PolygonData
var current_hurtbox: BoxData
var enemies_that_were_hit: Array[CharacterBody2D] = []
var timer_loop := -1
var hitbox_active := false

var action: Actions = Actions.NULL
var direction := Vector2.ZERO
var aim_direction := Vector2.DOWN
var attack_direction := Vector2.DOWN
var last_move_direction := Vector2.DOWN
var can_change_direction := true
var attack_speed_tween: Tween
var current_move_speed := 0.0
var current_hp := 10110.0
var immunity_left := 0.0
var dash_tween: Tween
var current_facing: Vector2 = Vector2.ZERO

var combo_index := -1
var combo_window_open := false
var basic_queued := false

var weight: float = KnockBackData.ENTITY_WEIGHTS[KnockBackData.Types.MODERATE]


func _ready() -> void:
	hitbox.monitoring = false
	animation_tree.active = false
	if weapon_lib != null:
		active_weapon_data = weapon_lib.weapons.get(active_weapon_id) as WeaponData
	if active_weapon_data == null:
		push_error("Missing WeaponLibrary or starting weapon ID %d." % active_weapon_id)
		set_physics_process(false)
		queue_free()
		return
	
	try_take_weapon(2)
	
	var collision_polygon := $Hitbox/CollisionPolygon2D
	collision_polygon.position = Vector2(-23, -23)
	collision_polygon.scale = Vector2(10.5, 8.388)
	reset_hurtbox()


func _physics_process(delta: float) -> void:
	if action == Actions.DEAD:
		return
	immunity_left = maxf(immunity_left - delta, 0.0)
	read_movement_input()
	update_action_completion()
	var previous_weapon := active_weapon_data
	handle_action_input()
	if previous_weapon != active_weapon_data:
		reset_hurtbox()
	update_velocity(delta)
	move_and_slide()
	update_movement_animation()


func read_movement_input() -> void:
	var mouse_offset := get_global_mouse_position() - global_position
	if mouse_offset.length_squared() > 0.001:
		aim_direction = mouse_offset.normalized()
	if can_change_direction:
		direction = Input.get_vector("left", "right", "up", "down")
		if not direction.is_zero_approx():
			last_move_direction = direction.normalized()


func handle_action_input() -> void:
	if Input.is_action_just_pressed("dash"):
		try_dash()
	elif Input.is_action_just_pressed("basic_attack"):
		try_attack(WeaponData.Attacks.BASIC_ATT)
	elif Input.is_action_just_pressed("f_sp_att"):
		try_attack(WeaponData.Attacks.FIRST_SP_ATT)
	elif Input.is_action_just_pressed("s_sp_att"):
		try_attack(WeaponData.Attacks.SECOND_SP_ATT)
	elif Input.is_action_just_pressed("ult_att"):
		try_attack(WeaponData.Attacks.ULT_ATT)
	elif Input.is_action_just_pressed("take_first_weapon"):
		try_take_weapon(1)
	elif Input.is_action_just_pressed("take_second_weapon"):
		try_take_weapon(2)
	elif Input.is_action_just_pressed("take_third_weapon"):
		try_take_weapon(3)


func update_velocity(delta: float) -> void:
	match action:
		Actions.DASH:
			# DASH SPEED SHOULD ALSO BE MULTIPLIED BY WWEAPON WEIGHT, 
			# FOR EXAMPLE, LIGHT IS 1.0, HEAVY IS 0.6
			velocity = last_move_direction * current_move_speed
		Actions.ATTACK:
			velocity = attack_direction * current_move_speed
		Actions.DEAD:
			current_move_speed = 0.0
			velocity = Vector2.ZERO
		Actions.HURT:
			velocity = knockback.next_velocity(delta)
		_:
			if direction.is_zero_approx():
				current_move_speed = 0.0
			else:
				current_move_speed = move_toward(
					current_move_speed,
					MAX_MOVE_SPEED,
					ACCELERATION * delta
				)
			velocity = direction * current_move_speed


func update_movement_animation() -> void:
	if action != Actions.NULL:
		return
	var moving := not direction.is_zero_approx()
	var next_state: StringName = &"Run" if moving else &"Idle"
	animation_tree.set("parameters/MoveStateMachine/Idle/blend_position", last_move_direction)
	if moving:
		animation_tree.set("parameters/MoveStateMachine/Run/blend_position", last_move_direction)
	if move_state_machine.get_current_node() != next_state:
		move_state_machine.travel(next_state)


func can_make_action() -> bool:
	return action == Actions.NULL


func try_attack(attack: WeaponData.Attacks) -> void:
	if action == Actions.ATTACK:
		if (
			combo_window_open
			and attack == WeaponData.Attacks.BASIC_ATT
			and active_attack == attack
		):
			basic_queued = true
		return
	if can_make_action():
		start_attack(attack, 0)


func start_attack(attack: WeaponData.Attacks, part: int) -> void:
	var move: WeaponAttackData
	var state_name: StringName
	match attack:
		WeaponData.Attacks.BASIC_ATT:
			if part < 0 or part >= active_weapon_data.basic_attacks.size() or part >= BASIC_STATES.size():
				push_error("Missing basic attack part or animation mapping: %d" % part)
				return
			move = active_weapon_data.basic_attacks[part]
			state_name = BASIC_STATES[part]
		WeaponData.Attacks.FIRST_SP_ATT:
			state_name = &"F_Sp_Att"
		WeaponData.Attacks.SECOND_SP_ATT:
			state_name = &"S_Sp_Att"
		WeaponData.Attacks.ULT_ATT:
			state_name = &"Ult_Att"
		_:
			return
			
	if attack != WeaponData.Attacks.BASIC_ATT:
		move = active_weapon_data.special_attacks.get(attack) as WeaponAttackData
	if move == null:
		push_warning("Weapon has no attack configured for %s." % state_name)
		return
		
	# Use the same cardinal direction for the visual pose and its collision data.
	current_facing = cardinal_direction(aim_direction)
	match current_facing:
		Vector2.RIGHT: active_boxes = move.right
		Vector2.LEFT: active_boxes = move.left
		Vector2.UP: active_boxes = move.up
		Vector2.DOWN: active_boxes = move.down
	if active_boxes == null:
		push_error("Missing directional attack data for %s facing %s." % [state_name, current_facing])
		return
		
	attack_direction = aim_direction.normalized()
	action = Actions.ATTACK
	active_attack = attack
	combo_index = part if attack == WeaponData.Attacks.BASIC_ATT else -1
	combo_window_open = false
	basic_queued = false
	current_hitbox = null
	reset_enemies_that_were_hit()
	play_action_animation(state_name)


func cardinal_direction(facing: Vector2) -> Vector2:
	if absf(facing.x) > absf(facing.y):
		return Vector2.RIGHT if facing.x > 0.0 else Vector2.LEFT
	return Vector2.DOWN if facing.y >= 0.0 else Vector2.UP


func open_combo_window() -> void:
	if action != Actions.ATTACK or active_attack != WeaponData.Attacks.BASIC_ATT:
		return
		
	combo_window_open = true


func close_combo_window() -> void:
	combo_window_open = false


func try_dash() -> void:
	if not can_make_action():
		return
	action = Actions.DASH
	can_change_direction = false
	dash_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	dash_tween.tween_property(self, "current_move_speed", MAX_MOVE_SPEED * 1.6, 0.2
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	current_facing = cardinal_direction(last_move_direction)
	play_action_animation(&"Dash")


func try_take_weapon(id: int) -> void:
	if not can_make_action():
		return
		
	active_weapon_id = id
	active_weapon_data = weapon_lib.weapons[active_weapon_id]
	
	animation_tree.active = false
	
	update_weapon_animations()
	
	animation_tree.active = true


func play_action_animation(animation_name: StringName) -> void:
	animation_tree.set("parameters/ActionStateMachine/%s/blend_position" % animation_name, current_facing)
	action_state_machine.start(animation_name, true)
	animation_tree.set("parameters/OneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func update_action_completion() -> void:
	if action not in [Actions.ATTACK, Actions.DASH, Actions.HURT]:
		return
	# FIRE is pending until the tree evaluates it; inactive alone is ambiguous.
	if animation_tree.get("parameters/OneShot/request") == AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE:
		return
	if animation_tree.get("parameters/OneShot/active"):
		return
		
	if action == Actions.HURT:
		knockback.clear()
	var next_part := -1
	if action == Actions.ATTACK and basic_queued and active_attack == WeaponData.Attacks.BASIC_ATT:
		var count := active_weapon_data.basic_attacks.size()
		if count > 0:
			next_part = (combo_index + 1) % count
	var finished_dash := action == Actions.DASH
	clear_action()
	action = Actions.NULL
	if finished_dash:
		current_move_speed = MAX_MOVE_SPEED
	if next_part >= 0:
		start_attack(WeaponData.Attacks.BASIC_ATT, next_part)


func clear_action() -> void:
	disable_monitoring()
	current_hitbox = null
	active_boxes = null
	active_attack = WeaponData.Attacks.NULL
	combo_index = -1
	basic_queued = false
	current_facing = Vector2.ZERO
	close_combo_window()
	reset_enemies_that_were_hit()
	reset_hurtbox()
	if dash_tween != null:
		dash_tween.kill()
		dash_tween = null
	if attack_speed_tween != null:
		attack_speed_tween.kill()
		attack_speed_tween = null
	current_move_speed = 0.0
	velocity = Vector2.ZERO
	can_change_direction = true


func take_damage(
	amount: float,
	push_direction: Vector2,
	knockback_power: float
) -> void:
	if action == Actions.DEAD or amount <= 0.0 or immunity_left > 0.0:
		return
	current_hp = maxf(current_hp - amount, 0.0)
	clear_action()
	if current_hp <= 0.0:
		action = Actions.DEAD
		animation_tree.set("parameters/OneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)
		return
	knockback.start(push_direction, knockback_power, weight)
	immunity_left = HURT_IMMUNITY
	action = Actions.HURT
	current_facing = cardinal_direction(last_move_direction)
	apply_immunity_effect()
	play_action_animation(&"Hurt")


func _on_hitbox_area_entered(area: Area2D) -> void:
	if action != Actions.ATTACK or not hitbox_active:
		return
	var enemy := area.get_parent() as CharacterBody2D
	if enemy == null or enemy == self or enemies_that_were_hit.has(enemy):
		return
	if enemy.has_method(&"take_damage"):
		enemies_that_were_hit.append(enemy)
		enemy.call(&"take_damage", 
			10.0, 
			global_position.direction_to(enemy.global_position),
			active_weapon_data["basic_attacks"][0]["knockback_power"]
		)


func apply_attack_hitbox(index: int) -> void:
	if action != Actions.ATTACK or active_boxes == null:
		return
	var boxes := active_boxes.hitboxes
	if index < 0 or index >= boxes.size() or boxes[index] == null or boxes[index].points.size() < 3:
		current_hitbox = null
		disable_monitoring()
		push_error("Invalid attack polygon at index %d." % index)
		return
	current_hitbox = boxes[index]
	Helpers.apply_polygon_box(hitbox_cp, current_hitbox)


func apply_attack_hurtbox(index: int) -> void:
	if action != Actions.ATTACK or active_boxes == null:
		return
	var boxes := active_boxes.hurtboxes
	if index < 0 or index >= boxes.size() or boxes[index] == null or boxes[index].shape == null:
		reset_hurtbox()
		push_error("Invalid attack hurtbox at index %d." % index)
		return
	current_hurtbox = boxes[index]
	Helpers.apply_box(hurtbox_cs, current_hurtbox, false)


func reset_hurtbox() -> void:
	if active_weapon_data == null or active_weapon_data.default_hurtbox == null:
		push_error("Equipped weapon needs a default hurtbox.")
		return
	current_hurtbox = active_weapon_data.default_hurtbox
	Helpers.apply_box(hurtbox_cs, current_hurtbox, false)


func enable_monitoring() -> void:
	if action == Actions.ATTACK and current_hitbox != null:
		hitbox_active = true
		hitbox.set_deferred("monitoring", true)


func disable_monitoring() -> void:
	hitbox_active = false
	hitbox.set_deferred("monitoring", false)


func reset_enemies_that_were_hit() -> void:
	enemies_that_were_hit.clear()


func tween_attack_speed(
	target_speed: float,
	duration: float,
	ease_type: Tween.EaseType
) -> void:
	if action != Actions.ATTACK:
		return
		
	attack_speed_tween = Helpers.tween_move_speed(
		self, attack_speed_tween, target_speed, duration, ease_type
	)


func apply_immunity_effect() -> void:
	const FLASH_COUNT := 3
	var fade_duration := HURT_IMMUNITY / (2.0 * FLASH_COUNT)
	var sprite := $AnimatedSprite2D as AnimatedSprite2D

	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_loops(FLASH_COUNT)
	tween.tween_property(sprite, ^"modulate:a", 0.2, fade_duration)
	tween.tween_property(sprite, ^"modulate:a", 1.0, fade_duration)


func on_shoot() -> void:
	if action != Actions.ATTACK or active_attack == null:
		return
		
	var spawn_pos := global_position
	
	shoot.emit(
		spawn_pos,
		aim_direction,
		self,
		active_weapon_data["special_attacks"][active_attack]["projectile"]
	)


func on_spawn_projectile() -> void:
	if (
		action != Actions.ATTACK 
		or active_attack == null
		or current_facing == Vector2.ZERO
	):
		return
		
	var sphere_data: SphereData= active_weapon_data["special_attacks"][active_attack]["sphere"]
	var spawn_pos: Vector2 = global_position + sphere_data["spawn_offset"][current_facing]
	
	spawn_sphere.emit(
		spawn_pos,
		aim_direction,
		self,
		sphere_data
	)


func update_weapon_animations() -> void:
	if active_weapon_data.animation_library == null:
		push_error("Missing weapon animation library.")
		return
		
	if animation_player.has_animation_library(WEAPON_LIBRARY_NAME):
		animation_player.remove_animation_library(WEAPON_LIBRARY_NAME)
		
	animation_player.add_animation_library(
		WEAPON_LIBRARY_NAME,
		active_weapon_data.animation_library
	)
