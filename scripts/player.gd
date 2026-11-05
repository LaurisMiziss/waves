extends CharacterBody2D

@onready var animation_tree : AnimationTree = $AnimationTree
@onready var move_state_machine: AnimationNodeStateMachinePlayback = $AnimationTree.get("parameters/MoveStateMachine/playback")
@onready var action_state_machine: AnimationNodeStateMachinePlayback = $AnimationTree.get("parameters/ActionStateMachine/playback")

const cs_data : Dictionary = {
	Vector2.DOWN: {
			"pos": Vector2(0.0, 19.5),
			"size": Vector2(42.0, 23.0)
		},
	Vector2.RIGHT: {
			"pos": Vector2(30.5, 0.0),
			"size": Vector2(37.0, 32.0)
		},
	Vector2.LEFT: {
		"pos": Vector2(-30.5, 0.0),
		"size": Vector2(37.0, 32.0)
	},
	Vector2.UP: {
		"pos": Vector2(6, -6.0),
		"size": Vector2(58.0, 32.0)
	},
	Vector2(1.0, 1.0): {
		"pos": Vector2(30.5, 0.0),
		"size": Vector2(37.0, 32.0)
	},
	Vector2(1.0, -1.0): {
		"pos": Vector2(30.5, 0.0),
		"size": Vector2(37.0, 32.0)
	},
	Vector2(-1.0, 1.0): {
		"pos": Vector2(-30.5, 0.0),
		"size": Vector2(37.0, 32.0)
	},
	Vector2(-1.0, -1.0): {
		"pos": Vector2(-30.5, 0.0),
		"size": Vector2(37.0, 32.0)
	}
}
@onready var hitbox : Area2D = $Hitbox
@onready var cs : CollisionShape2D = $Hitbox/CollisionShape2D

enum Action { NONE, ATTACK, DASH, HURT, DEAD }

var action: Action = Action.NONE
var direction := Vector2.ZERO
var aim_direction := Vector2.DOWN
var last_move_direction := Vector2.DOWN
var action_direction := Vector2.DOWN
@export var dash_direction := Vector2.ZERO

const SPEED = 60.0


func _ready() -> void:
	hitbox.monitoring = false
	cs.shape = cs.shape.duplicate()


func _physics_process(_delta: float) -> void:
	read_movement_input()
	handle_action_input()
	update_velocity()
	move_and_slide()
	update_movement_animation()


func read_movement_input() -> void:
	direction = Input.get_vector("left", "right", "up", "down")
	
	if direction != Vector2.ZERO:
		last_move_direction = direction
	
	var mouse_offset := get_global_mouse_position() - global_position
	if mouse_offset.length_squared() > 0.001:
		aim_direction = mouse_offset.normalized()


func handle_action_input() -> void:
	if Input.is_action_just_pressed("dash"):
		try_dash()
	elif Input.is_action_just_pressed("primary_attack"):
		try_attack()


func can_attack() -> bool:
	return action == Action.NONE


func can_dash() -> bool:
	return action == Action.NONE


func try_attack() -> void:
	if not can_attack():
		return
	
	action = Action.ATTACK
	action_direction = aim_direction

	var animation_name: StringName = &"Attack_Idle"
	if direction != Vector2.ZERO:
		animation_name = &"Attack_Run"
	
	update_hitbox(get_attack_facing())
	play_action_animation(animation_name, action_direction)


func get_attack_facing() -> Vector2:
	if aim_direction.is_zero_approx():
		return Vector2.DOWN
	else:
		return Vector2(
			round(aim_direction.x),
			round(aim_direction.y)
		)


func update_hitbox(attack_facing: Vector2) -> void:
	var subdata: Dictionary = cs_data[attack_facing]
	var rectangle := cs.shape as RectangleShape2D

	rectangle.size = subdata["size"]
	cs.position = subdata["pos"]


func try_dash() -> void:
	if not can_dash():
		return

	action = Action.DASH

	action_direction = last_move_direction
	play_action_animation(&"Dash", action_direction)


func update_velocity() -> void:
	match action:
		Action.DEAD, Action.HURT:
			velocity = Vector2.ZERO
		Action.DASH:
			velocity = dash_direction * SPEED * 1.6
		Action.ATTACK:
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


func finish_action() -> void:
	if action == Action.ATTACK or action == Action.DASH:
		action = Action.NONE


func enable_monitoring() -> void:
	hitbox.monitoring = true


# if player gets hurt in the middle then this will not be called
func disable_monitoring() -> void:
	hitbox.monitoring = false


func _on_hitbox_body_entered(body: CharacterBody2D) -> void:
	if body.has_method("take_damage"):
		body.take_damage(25.0)
