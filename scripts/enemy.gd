class_name Enemy
extends CharacterBody2D

signal died(enemy: Enemy)
signal shoot(
	pos: Vector2,
	dir: Vector2,
	shooter: Node2D,
	projectile_config: ProjectileData,
	damage: float
)
signal beam(
	pos: Vector2,
	caster: Node2D,
	beam_config: BeamData
)

enum States { IDLE, CHASE, ATTACK, RETREAT, HURT, DEAD }
enum Attacks { NULL, FIRST_ATT, SECOND_ATT, THIRD_ATT, FOURTH_ATT }

@export var data: EnemyData
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var path_timer: Timer = $PathTimer
@onready var vision_ray: RayCast2D = $RayCast2D
@onready var hitbox: Area2D = $Hitbox
@onready var hitbox_cs: CollisionShape2D = $Hitbox/CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var hurtbox_cs: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var wz_dash_base_sprite: AnimatedSprite2D = $EnemyHUD/LowerHUD/DashBase
@onready var wz_dash_rotation: Node2D = $EnemyHUD/LowerHUD/DashBase/DashRotation
@onready var wz_dash_arrow_sprite: AnimatedSprite2D = $EnemyHUD/LowerHUD/DashBase/DashRotation/DashArrow
@onready var wz_aoe_sprite: AnimatedSprite2D = $EnemyHUD/LowerHUD/AOE
@onready var upper_bar_anchor: Marker2D = $EnemyHUD/UpperBarAnchor
@onready var health_bar: Control = $EnemyHUD/UpperBarAnchor/HealthBar
@onready var damage_text_anchor: Marker2D = $EnemyHUD/DamageTextAnchor
@onready var wz_shot: AnimatedSprite2D = $EnemyHUD/UpperBarAnchor/ShotWarning
@onready var shadow_sprite: AnimatedSprite2D = $EnemyHUD/LowerHUD/Shadows
@onready var damage_text_scene: PackedScene = preload("res://scenes/damage_text.tscn")
@onready var combat_slots: Node2D
var knockback := Knockback.new()

var walls: TileMapLayer
var player: CharacterBody2D

var assigned_slot: Combat_Slots.Slots = Combat_Slots.Slots.NULL
var direction: Vector2
var last_approach_side: float = -1.0
var approach_side: float = -1.0
var offset: Vector2
var can_change_direction := true
var attack_speed_tween: Tween
var current_move_speed: float
var attack_avoidance := false

var recovering_resources := false
var retreat_requested := false
var retreat_time_left := 0.0

var retreat_distance := 80.0
var retreat_duration := 2.0

var state: States = States.IDLE
var current_hp: float
var current_energy: float

var attack_set: Dictionary = {}
var attack_set_cooldowns: Dictionary = {}
var last_basic_attack: int = Attacks.NULL
var active_attack: Attacks = Attacks.NULL
var hit_player_this_attack := false

var hitbox_active := false
var current_hitbox: BoxData
var current_hurtbox: BoxData

var weight: float

var current_shadow: TransformData


func _ready() -> void:
	if data == null:
		push_error("Enemy needs an EnemyData resource.")
		set_physics_process(false)
		queue_free()
		return
		
	hitbox.monitoring = false
	hide_warning_zone()
	Helpers.apply_transform(sprite, data.transform)
	current_shadow = data.shadow_transform
	Helpers.apply_transform(shadow_sprite, current_shadow)
	Helpers.apply_box(collision_shape, data.body_collision, false)
	current_hurtbox = data.default_hurtbox
	Helpers.apply_box(hurtbox_cs, current_hurtbox, sprite.flip_h)
	
	current_hp = data.max_hp
	current_energy = data.max_energy
	weight = KnockBackData.ENTITY_WEIGHTS[data.weight]
	
	sprite.sprite_frames = data.sprite_frames
	shadow_sprite.sprite_frames = data.shadow_sprite_frames
	if animation_player.has_animation_library(&""):
		animation_player.remove_animation_library(&"")
	animation_player.add_animation_library(
		&"",
		data.animation_library
	)
	
	attack_set[Attacks.FIRST_ATT] = data.first_attack
	attack_set_cooldowns[Attacks.FIRST_ATT] = 0.0
	
	if data.second_attack:
		attack_set[Attacks.SECOND_ATT] = data.second_attack
		attack_set_cooldowns[Attacks.SECOND_ATT] = 0.0
		
	if data.third_attack:
		attack_set[Attacks.THIRD_ATT] = data.third_attack
		attack_set_cooldowns[Attacks.THIRD_ATT] = 0.0
		if data.dash_base_data:
			Helpers.apply_danger_zone_config(
				wz_dash_base_sprite,
				data.dash_base_data
			)
			Helpers.apply_transform(
				wz_dash_rotation,
				data.dash_rotation_data
			)
			Helpers.apply_danger_zone_config(
				wz_dash_arrow_sprite,
				data.dash_arrow_data
			)
		
	if data.fourth_attack:
		attack_set[Attacks.FOURTH_ATT] = data.fourth_attack
		attack_set_cooldowns[Attacks.FOURTH_ATT] = 0.0
		if data.aoe_data:
			Helpers.apply_danger_zone_config(wz_aoe_sprite, data.aoe_data)
		
	nav_agent.radius = data.avoidance_radius
	nav_agent.neighbor_distance = data.avoidance_neighbor_distance
	nav_agent.time_horizon_agents = data.avoidance_time_horizon_agents
	nav_agent.avoidance_priority = data.avoidance_priority
	nav_agent.max_speed = data.move_speed
	nav_agent.velocity_computed.connect(_on_velocity_computed)
	
	setup_upper_bar()
	
	walls = get_tree().get_first_node_in_group(&"Walls")
	player = get_tree().get_first_node_in_group(&"Player")
	combat_slots = player.get_child(-1)


func _physics_process(delta: float) -> void:
	if state == States.DEAD:
		return
		
	if state == States.RETREAT:
		retreat_time_left = maxf(retreat_time_left - delta, 0.0)
		
	if active_attack == Attacks.THIRD_ATT:
		if wz_dash_arrow_sprite.visible:
			wz_dash_rotation.rotation = direction.angle()
			
	update_cooldowns_and_points(delta)
	update_behaviour()
	update_velocity(delta)
	move_enemy()
	update_animation()


# MAIN
func update_cooldowns_and_points(delta) -> void:
	current_energy = clampf(
		current_energy + data.energy_rps * delta, 
		0.0,
		data.max_energy
	)
	
	for attack in attack_set_cooldowns:
		attack_set_cooldowns[attack] = maxf(
			attack_set_cooldowns[attack] - delta,
			0.0
		)


func update_behaviour() -> void:
	if not is_instance_valid(player):
		cleanup()
		path_timer.stop()
		state = States.IDLE
		direction = Vector2.ZERO
		current_move_speed = 0.0
		return
		
	offset = player.global_position - global_position
	
	if state == States.RETREAT:
		if retreat_time_left <= 0.0:
			state = States.IDLE
			direction = Vector2.ZERO
			current_move_speed = 0.0
		else:
			calc_nav()
			
			if nav_agent.is_navigation_finished():
				state = States.IDLE
				direction = Vector2.ZERO
				current_move_speed = 0.0
				
		return
		
	if can_change_direction:
		direction = offset.normalized()
		
	if state in [
		States.ATTACK,
		States.HURT,
		States.DEAD
	]:
		return
		
	var attack := choose_attack(offset.length())
	
	if attack != Attacks.NULL:
		path_timer.stop()
		current_energy -= attack_set[attack].energy_cost
		state = States.ATTACK
		
		if data.alternate_with_first_attack and is_basic_attack(attack):
			last_basic_attack = attack
			
		perform_attack(attack)
		return
		
	if handle_resource_recovery(offset.length()):
		return
		
	if state != States.CHASE or path_timer.is_stopped():
		last_approach_side = approach_side
		approach_side = -1.0 if offset.x >= 0.0 else 1.0
		update_chase_target()
		path_timer.start()
		
	state = States.CHASE
	calc_nav()


func update_velocity(delta: float) -> void:
	match state:
		States.DEAD, States.IDLE:
			current_move_speed = 0.0
			velocity = Vector2.ZERO
		States.HURT:
			velocity = knockback.next_velocity(delta)
		States.ATTACK:
			velocity = direction * current_move_speed
		States.CHASE, States.RETREAT:
			if direction.is_zero_approx():
				current_move_speed = 0.0
				velocity = Vector2.ZERO
				return
				
			current_move_speed = move_toward(
				current_move_speed,
				data.move_speed,
				data.acceleration * delta
			)
			velocity = direction * current_move_speed


func move_enemy() -> void:
	var use_avoidance := (
		(data.uses_avoidance and state in [States.CHASE, States.RETREAT])
		or (state == States.ATTACK and attack_avoidance)
	)
	
	if nav_agent.avoidance_enabled != use_avoidance:
		nav_agent.avoidance_enabled = use_avoidance
		
	if use_avoidance:
		nav_agent.velocity = velocity
	else:
		move_and_slide()


func update_animation() -> void:
	var attacking := state == States.ATTACK
	
	var previous_flip := sprite.flip_h
	
	if not is_zero_approx(direction.x):
		sprite.flip_h = direction.x < 0.0
		
	if sprite.flip_h != previous_flip:
		Helpers.apply_box(hurtbox_cs, current_hurtbox, sprite.flip_h)
		update_visual_positions()
		
		if attacking and current_hitbox != null:
			Helpers.apply_box(hitbox_cs, current_hitbox, sprite.flip_h)
			
	if attacking:
		return
		
	match state:
		States.CHASE, States.RETREAT:
			if direction.is_zero_approx():
				animation_player.play(&"Idle")
				
			else:
				animation_player.play(&"Run")
				
		States.IDLE:
			animation_player.play(&"Idle")


# ATTACK LOGIC
func choose_attack(distance: float) -> int:
	var best_attack: int = Attacks.NULL
	var best_range: float = INF
	
	var actual_speed := get_real_velocity().length()
	var player_is_in_sight := has_line_of_sight()
	
	for attack_id: int in attack_set:
		var entry: AttackData = attack_set[attack_id]
		var attack_range: float = entry.attack_range
		
		if (
			(distance > attack_range or distance < entry.min_attack_range)
			or not validate_attack_anim(attack_id)
		):
			continue
			
		if (
			entry.requires_vertical_alignment 
			and absf(offset.y) > entry.y_tolerance
		):
			continue
			
		if (
			attack_set_cooldowns[attack_id] > 0.0
			or entry.energy_cost > current_energy
		):
			continue
			
		if entry.requires_line_of_sight and not player_is_in_sight:
			continue
			
		if entry.minimal_speed > actual_speed:
			continue
			
		var alternate_basic := (
			data.alternate_with_first_attack
			and is_equal_approx(attack_range, best_range)
			and best_attack == last_basic_attack
			and is_basic_attack(best_attack)
			and is_basic_attack(attack_id)
		)
		
		if attack_range < best_range or alternate_basic:
			best_attack = attack_id
			best_range = attack_range
			
	return best_attack


func validate_attack_anim(attack: Attacks) -> bool:
	return animation_player.has_animation(attack_set[attack].animation)


func is_basic_attack(attack_id: int) -> bool:
	return attack_id == Attacks.FIRST_ATT or attack_id == Attacks.SECOND_ATT


func perform_attack(attack: Attacks) -> void:
	current_hitbox = null
	current_hurtbox = data.default_hurtbox
	Helpers.apply_box(hurtbox_cs, current_hurtbox, sprite.flip_h)
	
	attack_set_cooldowns[attack] = attack_set[attack].cooldown
	hit_player_this_attack = false
	active_attack = attack
	
	var entry: AttackData = attack_set[attack]
	
	
	animation_player.stop()
	animation_player.play(entry.animation)


func can_afford_any_attack() -> bool:
	for attack_id: int in attack_set:
		var entry: AttackData = attack_set[attack_id]
		
		if not validate_attack_anim(attack_id):
			continue
			
		if current_energy >= entry.energy_cost:
			return true
			
	return false


func handle_resource_recovery(distance: float) -> bool:
	if can_afford_any_attack():
		recovering_resources = false
		return false
		
	if recovering_resources:
		state = States.IDLE
		direction = Vector2.ZERO
		current_move_speed = 0.0
		return true
		
	match data.behavior:
		EnemyData.CombatBehaviors.BRAWLER:
			if distance > 24.0:
				return false
				
		EnemyData.CombatBehaviors.SKIRMISHER:
			if distance <= 60.0:
				recovering_resources = true
				retreat_distance = 60.0
				retreat_duration = 2.0
				path_timer.stop()
				begin_retreat()
				calc_nav()
				return true
				
		EnemyData.CombatBehaviors.RAIDER:
			recovering_resources = true
			retreat_distance = 80.0
			retreat_duration = 2.0
			path_timer.stop()
			begin_retreat()
			calc_nav()
			return true
			
	recovering_resources = true
	path_timer.stop()
	state = States.IDLE
	direction = Vector2.ZERO
	current_move_speed = 0.0
	return true


# HURT & DIE
func take_damage(
	amount: float,
	push_direction: Vector2 = Vector2.ZERO,
	knockback_power: float = 0.0
) -> void:
	if state == States.DEAD or amount <= 0.0:
		return
	
	cleanup()
	current_hp = maxf(current_hp - amount, 0.0)
	health_bar.update_health(current_hp)
	instantiate_damage_scene(amount)
	knockback.start(push_direction, knockback_power, weight)
	
	if current_hp > 0.0:
		state = States.HURT
		velocity = Vector2.ZERO
		animation_player.stop()
		animation_player.play(&"Hurt")
		
	if current_hp <= 0.0:
		die()


func die() -> void:
	if state == States.DEAD:
		return
	
	cleanup()
	if assigned_slot != Combat_Slots.Slots.NULL:
		combat_slots.release_slot(assigned_slot)
	knockback.clear()
	hurtbox.set_deferred("monitorable", false)
	path_timer.stop()
	nav_agent.avoidance_enabled = false
	state = States.DEAD
	velocity = Vector2.ZERO
	collision_layer = 0
	set_collision_layer_value(10, true)
	animation_player.play(&"Death")
	died.emit(self)


func delete_corpse(time: float = 10.0) -> void:
	await get_tree().create_timer(time).timeout
	call_deferred("queue_free")


# RESETS & CLEANUPS
func cleanup() -> void:
	if state != States.ATTACK:
		return
		
	if attack_speed_tween and attack_speed_tween.is_valid():
		attack_speed_tween.kill()
		
	disable_monitoring()
	hide_warning_zone()
	allow_change_direction()
	disable_attack_avoidance()
	reset_shadow_transform()
	show_shadow()
	animation_player.stop()
	
	retreat_requested = false
	current_hitbox = null
	active_attack = Attacks.NULL
	hit_player_this_attack = false
	current_move_speed = 0.0
	velocity = Vector2.ZERO
	reset_hurtbox()
	state = States.IDLE


func reset_hurtbox() -> void:
	current_hurtbox = data.default_hurtbox
	Helpers.apply_box(hurtbox_cs, current_hurtbox, sprite.flip_h)


# SIGNALS
func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	match anim_name:
		&"Attack_1", &"Attack_2", &"Attack_3", &"Attack_4":
			var should_retreat := retreat_requested
			cleanup()
			
			if should_retreat and is_instance_valid(player):
				begin_retreat()
		&"Hurt":
			if state == States.HURT:
				knockback.clear()
				state = States.IDLE
		&"Death":
			if state == States.DEAD:
				delete_corpse(3.0)


func _on_hitbox_area_entered(area: Area2D) -> void:
	if (
		not is_instance_valid(player)
		or area.get_parent() != player
		or active_attack == Attacks.NULL
	):
		return
		
	if state != States.ATTACK or not hitbox_active:
		return
		
	if active_attack == Attacks.NULL or hit_player_this_attack:
		return
		
	hit_player_this_attack = true
	
	player.take_damage(
		attack_set[active_attack]["damage"],
		global_position.direction_to(player.global_position),
		attack_set[active_attack]["knockback_power"]
	)


# NAVIGATION
func calc_nav() -> void:
	if nav_agent.is_navigation_finished():
		direction = Vector2.ZERO
		return
	
	var next_position := nav_agent.get_next_path_position()
	
	direction = global_position.direction_to(next_position)


func _on_path_timer_timeout() -> void:
	if state != States.CHASE or not is_instance_valid(player):
		path_timer.stop()
		return

	var horizontal_offset := player.global_position.x - global_position.x

	if absf(horizontal_offset) > 8.0:
		last_approach_side = approach_side
		approach_side = -1.0 if horizontal_offset > 0.0 else 1.0

	update_chase_target()


func update_chase_target() -> void:
	if assigned_slot != Combat_Slots.Slots.NULL:
		var target: Vector2 = combat_slots.get_slot_target(assigned_slot)
		
		if not is_wall_at(target) and approach_side == last_approach_side:
			nav_agent.target_position = target
			return
			
		combat_slots.release_slot(assigned_slot)
		assigned_slot = Combat_Slots.Slots.NULL
		
	var blocked_slots: Array[Combat_Slots.Slots] = []
	for slot: Combat_Slots.Slots in combat_slots.slots:
		var slot_target: Vector2 = combat_slots.get_slot_target(slot)
		if is_wall_at(slot_target):
			blocked_slots.append(slot)
			
	assigned_slot = combat_slots.claim_slot(
		global_position, data.preferred_slots, blocked_slots
	)
	
	if assigned_slot == Combat_Slots.Slots.NULL:
		nav_agent.target_position = global_position
		return
		
	nav_agent.target_position = combat_slots.get_slot_target(assigned_slot)


func is_wall_at(world_position: Vector2) -> bool:
	var cell_position := walls.local_to_map(
		walls.to_local(world_position)
	)
	
	return (
		walls.get_cell_source_id(cell_position) != -1 and
		walls.get_cell_atlas_coords(cell_position) == Vector2i(21, 19)
	)


func has_line_of_sight() -> bool:
	vision_ray.target_position = vision_ray.to_local(player.global_position)
	vision_ray.force_raycast_update()
	if vision_ray.is_colliding():
		return vision_ray.get_collider() == player
		
	return false


func begin_retreat() -> void:
	state = States.RETREAT
	retreat_time_left = retreat_duration
	
	var away := player.global_position.direction_to(global_position)
	
	if away.is_zero_approx():
		away = Vector2.LEFT if sprite.flip_h else Vector2.RIGHT
		
	away = away.rotated(randf_range(-0.3, 0.3))
	
	nav_agent.target_position = global_position + away * retreat_distance


func _on_velocity_computed(safe_velocity: Vector2) -> void:
	if not nav_agent.avoidance_enabled:
		return
	if state not in [States.CHASE, States.RETREAT]:
		return
		
	velocity = safe_velocity
	move_and_slide()


# FOR ANIMATION PLAYER FUNCTIONS
func tween_attack_speed(
	target_speed: float,
	duration: float,
	ease_type: Tween.EaseType
) -> void:
	if state != States.ATTACK:
		return
		
	attack_speed_tween = Helpers.tween_move_speed(
		self, attack_speed_tween, target_speed, duration, ease_type
	)


func forbid_change_direction() -> void:
	can_change_direction = false


func allow_change_direction() -> void:
	can_change_direction = true


func on_shoot() -> void:
	if state != States.ATTACK or active_attack == Attacks.NULL:
		return
		
	if not is_instance_valid(player):
		return
		
	var spawn_pos := sprite.global_position
	var aim_pos := player.global_position + Vector2.UP * randf_range(0.0, 14.0)
	var shoot_direction := spawn_pos.direction_to(aim_pos)
	
	shoot.emit(
		spawn_pos,
		shoot_direction,
		self,
		attack_set[active_attack]["projectile"]
	)


func request_retreat(distance: float, duration: float) -> void:
	if state == States.ATTACK:
		retreat_distance = distance
		retreat_duration = duration
		retreat_requested = true


func update_warning_zone_frame(index: int, attack: Attacks = Attacks.THIRD_ATT) -> void:
	if state != States.ATTACK or attack != active_attack:
		return
		
	match attack:
		Attacks.THIRD_ATT:
			Helpers.apply_arrow_zone_config(
				wz_dash_base_sprite,
				wz_dash_rotation,
				wz_dash_arrow_sprite,
				index,
				direction
			)
		Attacks.FOURTH_ATT:
			var facing_sign := -1.0 if sprite.flip_h else 1.0
			Helpers.apply_aoe_zone_config(wz_aoe_sprite, index, facing_sign, data.aoe_data.transform.position.x)
		_:
			Helpers.apply_shot_zone_config(wz_shot, index)


func hide_warning_zone() -> void:
	wz_dash_base_sprite.hide()
	wz_dash_arrow_sprite.hide()
	wz_aoe_sprite.hide()
	wz_shot.hide()


func apply_attack_hitbox(index: int) -> void:
	if state != States.ATTACK or active_attack == Attacks.NULL:
		return
		
	var hitboxes: Array = attack_set[active_attack]["hitboxes"]
	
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
	Helpers.apply_box(hitbox_cs, current_hitbox, sprite.flip_h)


func apply_attack_hurtbox(index: int) -> void:
	if state != States.ATTACK or active_attack == Attacks.NULL:
		return
		
	var hurtboxes: Array = attack_set[active_attack]["hurtboxes"]
	
	if (
		index < 0
		or index >= hurtboxes.size()
		or hurtboxes[index] == null
		or hurtboxes[index].shape == null
	):
		current_hurtbox = data.default_hurtbox
		Helpers.apply_box(hurtbox_cs, current_hurtbox, sprite.flip_h)
		push_error("Missing hurtbox configuration or shape.")
		return
		
	current_hurtbox = hurtboxes[index]
	Helpers.apply_box(hurtbox_cs, current_hurtbox, sprite.flip_h)


func enable_monitoring() -> void:
	if state != States.ATTACK or active_attack == Attacks.NULL:
		return
		
	if current_hitbox == null or current_hitbox.shape == null:
		push_error("Apply a valid hitbox before enabling monitoring.")
		return
		
	hitbox_active = true
	hitbox.set_deferred("monitoring", true)


func disable_monitoring() -> void:
	hitbox_active = false
	hitbox.set_deferred("monitoring", false)


func reset_hit_player_this_attack() -> void:
	hit_player_this_attack = false


func enable_attack_avoidance() -> void:
	attack_avoidance = true


func disable_attack_avoidance() -> void:
	attack_avoidance = false


func set_airborne(airborne: bool) -> void:
	collision_shape.set_deferred("disabled", airborne)


func call_beam() -> void:
	var config: BeamData = attack_set[active_attack]["beam"]
	var facing_sign := -1.0 if sprite.flip_h else 1.0
	match config.behaviour:
		config.BeamBehaviours.OFFSET:
			var calc_pos := Vector2(
				global_position.x + (facing_sign * config.spawn_offset.x),
				global_position.y + config.spawn_offset.y
			)
			beam.emit(calc_pos, self, config)
		config.BeamBehaviours.TARGET:
			var calc_pos := Vector2(
				player.global_position.x + (facing_sign * config.spawn_offset.x),
				player.global_position.y + config.spawn_offset.y
			)
			beam.emit(calc_pos, self, config)


func update_shadow_transform(index: int) -> void:
	if index < 0 or active_attack == Attacks.NULL:
		push_error("Index can't be a negative number and active attack can't be NULL.")
		reset_shadow_transform()
		return
		
	var shadows: Array = attack_set[active_attack]["shadows"]
	if index >= shadows.size():
		push_error("Shadows array doesn't have config with given index.")
		reset_shadow_transform()
		return
		
	current_shadow = shadows[index]
	Helpers.apply_transform(shadow_sprite, current_shadow)
	update_visual_positions()


func reset_shadow_transform() -> void:
	current_shadow = data.shadow_transform
	Helpers.apply_transform(shadow_sprite, current_shadow)
	update_visual_positions()


func show_shadow() -> void:
	shadow_sprite.show()


func hide_shadow() -> void:
	shadow_sprite.hide()


# SETUP FUNCTIONS
func add_attack_to_attack_set(attack: Attacks, attack_data: AttackData) -> void:
	attack_set[attack] = {
		"animation": attack_data.animation,
		"damage": attack_data.damage,
		"range": attack_data.attack_range,
		"cooldown": attack_data.cooldown,
		"minimal_speed": attack_data.minimal_speed,
		"min_attack_range": attack_data.min_attack_range,
		"requires_alignment": attack_data.requires_vertical_alignment,
		"y_tolerance": attack_data.y_tolerance,
		"hitboxes": attack_data.hitboxes,
		"hurtboxes": attack_data.hurtboxes,
		"projectile": attack_data.projectile,
		"beam": attack_data.beam,
		"knockback_power": KnockBackData.KNOCKBACK_POWERS[attack_data.knockback_power],
		"shadows": attack_data.shadows
	}


func setup_upper_bar() -> void:
	if data == null:
		return
	
	Helpers.apply_transform(upper_bar_anchor, data.upper_bar_anchor_transform)
	Helpers.apply_transform(damage_text_anchor, data.damage_text_anchor_transform)
	if data.projectile_warning_data:
		Helpers.apply_danger_zone_config(wz_shot, data.projectile_warning_data)
	health_bar.position.x = data.health_bar_position_x
	update_visual_positions()
	health_bar.setup(data.max_hp)


# UTILITY
func update_visual_positions() -> void:
	var facing := -1.0 if sprite.flip_h else 1.0
	upper_bar_anchor.position.x = data.upper_bar_anchor_transform.position.x * facing
	damage_text_anchor.position.x = (
		data.damage_text_anchor_transform.position.x if facing > 1.0
		else data.damage_text_anchor_transform.position.x - data.upper_bar_anchor_transform.position.x
	)
	shadow_sprite.position.x = current_shadow.position.x * facing


func instantiate_damage_scene(amount: float) -> void:
	var damage_text: Label = damage_text_scene.instantiate() as Label
	damage_text_anchor.add_child(damage_text)
	damage_text.setup(amount)
