class_name Enemy
extends CharacterBody2D

signal health_changed(current_hp: float, max_hp: float)
signal died(enemy: Enemy)
signal shoot(
	pos: Vector2,
	direction: Vector2,
	hitbox: BoxData,
	hitboxes: Array[BoxData],
	speed: float,
	sprite: SpriteFrames,
	scale: Vector2,
	anim_lib: AnimationLibrary,
	damage: float,
	shooter: Node2D
)

enum States { IDLE, CHASE, ATTACK, HURT, DEAD }
enum Attacks { NULL, FIRST_ATT, SECOND_ATT, THIRD_ATT, FOURTH_ATT }

@export var data: EnemyData
@export var walls: TileMapLayer
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var danger_zone_sprite: AnimatedSprite2D = $Visuals/DangerZoneSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var path_timer: Timer = $PathTimer
@onready var vision_ray: RayCast2D = $RayCast2D
@onready var hitbox: Area2D = $Hitbox
@onready var hitbox_cs: CollisionShape2D = $Hitbox/CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var hurtbox_cs: CollisionShape2D = $Hurtbox/CollisionShape2D

var player: CharacterBody2D

var direction: Vector2
var approach_side: float = -1.0
var offset: Vector2

var state: States = States.IDLE
var current_hp: float
var current_stamina: float
var current_mana: float

@export var att_direction : Vector2 = Vector2.ZERO
@export var att_speed : float = 0.0
var attack_set: Dictionary = {}
var attack_cooldown_left: float = 0.0
var last_basic_attack: int = Attacks.NULL
var active_attack: Attacks = Attacks.NULL
var hit_player_this_attack: bool = false
var hitbox_active: bool = false

var current_hitbox: BoxData
var current_hurtbox: BoxData

func _ready() -> void:
	if data == null:
		push_error("Enemy needs an EnemyData resource.")
		set_physics_process(false)
		return
		
	# Setup sprites and boxes.
	hitbox.monitoring = false
	sprite.position = data.sprite_position
	sprite.scale = data.sprite_scale
	apply_box(collision_shape, data.body_collision, false)
	apply_box(hurtbox_cs, data.default_hurtbox, sprite.flip_h)
	current_hurtbox = data.default_hurtbox
	danger_zone_sprite.stop()
	danger_zone_sprite.hide()
	
	# Stats.
	current_hp = data.max_hp
	current_stamina = data.max_stam
	current_mana = data.max_mana
	if player == null:
		player = get_tree().get_first_node_in_group("Player")
	
	# Visuals.
	sprite.sprite_frames = data.sprite_frames
	if animation_player.has_animation_library(&""):
		animation_player.remove_animation_library(&"")
	animation_player.add_animation_library(
		&"",
		data.animation_library
	)
	
	# Attack set.
	# First basic attack.
	attack_set[Attacks.FIRST_ATT] = {
		"damage": data.first_attack_damage,
		"range": data.first_attack_range,
		"cooldown": data.first_attack_cooldown,
		"animation": &"Attack_1",
		"requires_alignment": data.first_attack_requires_vertical_alignment,
		"y_tolerance": data.first_attack_y_tolerance,
		"hitboxes": data.first_attack_hitboxes,
		"hurtboxes": data.first_attack_hurtboxes
	}
	
	# Second basic attack.
	if data.has_second_attack:
		attack_set[Attacks.SECOND_ATT] = {
			"damage": data.second_attack_damage,
			"range": data.second_attack_range,
			"cooldown": data.second_attack_cooldown,
			"animation": &"Attack_2",
			"requires_alignment": data.second_attack_requires_vertical_alignment,
			"y_tolerance": data.second_attack_y_tolerance,
			"hitboxes": data.second_attack_hitboxes,
			"hurtboxes": data.second_attack_hurtboxes
		}
	
	# Dash attack.
	if data.has_third_attack:
		var config := data.dash_danger_zone_config
		
		if config == null or config.sprite == null:
			hide_danger_zone()
			push_error("Missing danger zone configuration.")
			return
			
		var frames: SpriteFrames = config.sprite
		
		if not frames.has_animation(&"Dash_Danger_Zone"):
			push_error("Missing danger zone configuration frames.")
			
		else:
			merge_sprite_frames(frames)
				
		attack_set[Attacks.THIRD_ATT] = {
			"damage": data.third_attack_damage,
			"range": data.third_attack_range,
			"cooldown": data.third_attack_cooldown,
			"animation": &"Attack_3",
			"requires_alignment": data.third_attack_requires_vertical_alignment,
			"y_tolerance": data.third_attack_y_tolerance,
			"hitboxes": data.third_attack_hitboxes,
			"hurtboxes": data.third_attack_hurtboxes
		}
	
	# AoE.
	if data.has_fourth_attack:
		var config := data.aoe_danger_zone_config
		
		if config == null or config.sprite == null:
			push_error("Missing danger zone configuration.")
			
		var frames: SpriteFrames = config.sprite
		
		if not frames.has_animation(&"AoE_Danger_Zone"):
			push_error("Missing danger zone configuration frames.")
			
		else:
			merge_sprite_frames(frames)
			
		attack_set[Attacks.FOURTH_ATT] = {
			"damage": data.fourth_attack_damage,
			"range": data.fourth_attack_range,
			"cooldown": data.fourth_attack_cooldown,
			"animation": &"Attack_4",
			"requires_alignment": data.fourth_attack_requires_vertical_alignment,
			"y_tolerance": data.fourth_attack_y_tolerance,
			"hitboxes": data.fourth_attack_hitboxes,
			"hurtboxes": data.fourth_attack_hurtboxes,
		}


func _physics_process(delta: float) -> void:
	if state == States.DEAD:
		return
		
	attack_cooldown_left = maxf(
		attack_cooldown_left - delta,
		0.0
	)
	
	update_behaviour()
	update_velocity()
	move_and_slide()
	update_animation()


func update_behaviour() -> void:
	if state in [
		States.ATTACK,
		States.HURT,
		States.DEAD
	]:
		return
		
	if not is_instance_valid(player):
		state = States.IDLE
		return
		
	offset = player.global_position - global_position
	
	if attack_cooldown_left > 0.0:
		state = States.IDLE
		direction = offset.normalized()
		return
		
	
	var attack := choose_attack(offset.length())
	
	if attack != Attacks.NULL and has_line_of_sight():
		path_timer.stop()
		att_direction = offset.normalized()
		state = States.ATTACK
	
		if data.alternate_with_first_attack and is_basic_attack(attack):
			last_basic_attack = attack
	
		perform_attack(attack)
		return
		
	if state != States.CHASE or path_timer.is_stopped():
		approach_side = -1.0 if offset.x >= 0.0 else 1.0
		update_chase_target()
		path_timer.start()
	
	state = States.CHASE
	calc_nav()


func choose_attack(distance: float) -> int:
	var best_attack: int = Attacks.NULL
	var best_range: float = INF

	for attack_id: int in attack_set:
		var entry: Dictionary = attack_set[attack_id]
		var attack_range: float = entry["range"]
		
		if distance > attack_range or not validate_anim(attack_id):
			continue
			
		if entry["requires_alignment"] and absf(offset.y) > entry["y_tolerance"]:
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


func validate_anim(attack: Attacks) -> bool:
	return animation_player.has_animation(attack_set[attack]["animation"])


func is_basic_attack(attack_id: int) -> bool:
	return attack_id == Attacks.FIRST_ATT or attack_id == Attacks.SECOND_ATT


func perform_attack(attack: Attacks) -> void:
	if not is_zero_approx(att_direction.x):
		sprite.flip_h = att_direction.x < 0.0
	
	current_hitbox = null
	current_hurtbox = data.default_hurtbox
	apply_box(hurtbox_cs, current_hurtbox, sprite.flip_h)
	
	hit_player_this_attack = false
	active_attack = attack
	
	var entry: Dictionary = attack_set[attack]
	
	attack_cooldown_left = entry["cooldown"]
	
	animation_player.stop()
	animation_player.play(entry["animation"])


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
	apply_box(hitbox_cs, current_hitbox, sprite.flip_h)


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
		apply_box(hurtbox_cs, current_hurtbox, sprite.flip_h)
		push_error("Missing hurtbox configuration or shape.")
		return
		
	current_hurtbox = hurtboxes[index]
	apply_box(hurtbox_cs, current_hurtbox, sprite.flip_h)


func apply_box(
	target: CollisionShape2D,
	config: BoxData,
	mirror: bool
) -> void:
	if config == null or config.shape == null:
		push_error("Missing box configuration or shape.")
		return
	var facing_sign := -1.0 if mirror else 1.0
	
	target.set_deferred("shape", config.shape)
	target.set_deferred(
		"position",
		Vector2(config.position.x * facing_sign, config.position.y)
	)
	target.set_deferred(
		"rotation",
		deg_to_rad(config.rotation_degrees * facing_sign)
	)


func take_damage(amount: float) -> void:
	if state == States.DEAD or amount <= 0.0:
		return
	
	cleanup()
	
	current_hp = maxf(current_hp - amount, 0.0)
	
	if current_hp > 0.0:
		state = States.HURT
		velocity = Vector2.ZERO
		animation_player.play(&"Hurt")

	health_changed.emit(current_hp, data.max_hp)

	if current_hp <= 0.0:
		die()


func die() -> void:
	if state == States.DEAD:
		return
	
	cleanup()
	hurtbox.set_deferred("monitorable", false)
	path_timer.stop()
	state = States.DEAD
	velocity = Vector2.ZERO
	collision_layer = 0
	set_collision_layer_value(10, true)
	animation_player.play(&"Death")
	died.emit(self)
	

func delete_corpse(time: float = 10.0) -> void:
	await get_tree().create_timer(time).timeout
	call_deferred("queue_free")


func update_att_direction() -> void:
	if not is_instance_valid(player):
		return
	
	offset = player.global_position - global_position
	att_direction = offset.normalized()
	
	if is_zero_approx(att_direction.x):
		return
	
	var new_flip := att_direction.x < 0.0
	if sprite.flip_h == new_flip:
		return
	
	sprite.flip_h = new_flip
	apply_box(hurtbox_cs, current_hurtbox, new_flip)
	
	if current_hitbox != null:
		apply_box(hitbox_cs, current_hitbox, new_flip)


func update_velocity() -> void:
	match state:
		States.DEAD, States.HURT, States.IDLE:
			velocity = Vector2.ZERO
		States.ATTACK:
			velocity = att_direction * att_speed
		States.CHASE:
			velocity = direction * data.move_speed


func update_animation() -> void:
	var attacking := state == States.ATTACK
	var facing := att_direction if attacking else direction
	
	var previous_flip := sprite.flip_h
	
	if not is_zero_approx(facing.x):
		sprite.flip_h = facing.x < 0.0
		
	if sprite.flip_h != previous_flip:
		apply_box(hurtbox_cs, current_hurtbox, sprite.flip_h)
		
		if attacking and current_hitbox != null:
			apply_box(hitbox_cs, current_hitbox, sprite.flip_h)
	
	if attacking:
		return
	
	match state:
		States.CHASE:
			if direction.is_zero_approx():
				animation_player.play(&"Idle")
				
			else:
				animation_player.play(&"Run")
				
		States.IDLE:
			animation_player.play(&"Idle")


func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	match anim_name:
		&"Attack_1", &"Attack_2", &"Attack_3", &"Attack_4":
			cleanup()
		&"Hurt":
			if state == States.HURT:
				state = States.IDLE
		&"Death":
			if state == States.DEAD:
				delete_corpse(3.0)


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


func _on_hitbox_body_entered(entered_body: Node2D) -> void:
	if not is_instance_valid(player) or entered_body != player:
		return
		
	if state != States.ATTACK or not hitbox_active:
		return
		
	if active_attack == Attacks.NULL or hit_player_this_attack:
		return
		
	hit_player_this_attack = true
	player.take_damage(attack_set[active_attack]["damage"])


func cleanup() -> void:
	if state == States.ATTACK:
		disable_monitoring()
		hide_danger_zone()
		current_hitbox = null
		animation_player.stop()
		active_attack = Attacks.NULL
		current_hurtbox = data.default_hurtbox
		apply_box(hurtbox_cs, data.default_hurtbox, sprite.flip_h)
		hit_player_this_attack = false
		att_speed = 0.0
		att_direction = Vector2.ZERO
		state = States.IDLE


func on_shoot() -> void:
	if state == States.ATTACK:
		var projectile_direction := att_direction.normalized()
		var random_skew := randf_range(0.0, 0.1)
		shoot.emit(
			global_position,
			Vector2(
				projectile_direction.x, 
				projectile_direction.y - random_skew
			).normalized(),
			data.default_projectile_hitbox,
			data.projectile_hitboxes,
			data.projectile_speed,
			data.projectile_frames,
			data.projectile_scale,
			data.projectile_animation_library,
			attack_set[active_attack]["damage"],
			self
		)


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
		approach_side = -1.0 if horizontal_offset > 0.0 else 1.0

	update_chase_target()


func update_chase_target() -> void:
	var target := player.global_position + Vector2(
		approach_side * data.attack_spacing,
		0.0
	)

	if not is_wall_at(target):
		nav_agent.target_position = target
		return

	var opposite_target := player.global_position + Vector2(
		-approach_side * data.attack_spacing,
		0.0
	)
	
	if not is_wall_at(opposite_target):
		approach_side *= -1.0
		nav_agent.target_position = opposite_target
		return
	
	# Both side positions are blocked.
	# Waits and retries on the timer timeout.
	nav_agent.target_position = global_position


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


func update_danger_zone_frame(index: int, attack: Attacks = Attacks.FOURTH_ATT) -> void:
	if state != States.ATTACK or attack != active_attack:
		return
		
	if attack != Attacks.THIRD_ATT and attack != Attacks.FOURTH_ATT:
		return
		
	var config := data.aoe_danger_zone_config if attack == Attacks.FOURTH_ATT else data.dash_danger_zone_config
	var frames: SpriteFrames = config.sprite
	
	if config == null or frames == null:
		hide_danger_zone()
		push_error("Missing danger zone configuration.")
		return
		
	var animation_name: StringName = (
		&"AoE_Danger_Zone" if attack == Attacks.FOURTH_ATT else &"Dash_Danger_Zone"
	)
	
	if not frames.has_animation(animation_name):
		hide_danger_zone()
		push_error("Missing danger zone animation.")
		return
		
	var frame_count := frames.get_frame_count(animation_name)
	
	if index < 0 or index >= frame_count:
		hide_danger_zone()
		push_error("Incorrect danger zone frame index.")
		return
		
	danger_zone_sprite.animation = animation_name
	danger_zone_sprite.frame = index
	danger_zone_sprite.scale = config.scale
	danger_zone_sprite.flip_h = false
	
	if attack == Attacks.THIRD_ATT:
		var angle := att_direction.angle()
		danger_zone_sprite.rotation = angle
		danger_zone_sprite.position = config.position.rotated(angle)
		
	else:
		var facing_sign := -1.0 if sprite.flip_h else 1.0
		danger_zone_sprite.rotation = 0.0
		danger_zone_sprite.position = Vector2(
			config.position.x * facing_sign,
			config.position.y
		)
	danger_zone_sprite.show()


func hide_danger_zone() -> void:
	danger_zone_sprite.hide()

# would need to update collision_shape, and make an await query to move enemy
# even if anmation was interrupted, but it reached that point that enemy should change position
func update_global_position(_value: Vector2) -> void:
	#collision shape should be changed in moment and return to default after
	#while enemy should be default and update position only in the end or when was scheduled
	#collision_shape.position += value
	pass
	#var facing_sign := -1.0 if sprite.flip_h else 1.0
	#global_position += value * facing_sign


func reset_hurtbox() -> void:
	current_hurtbox = data.default_hurtbox
	apply_box(hurtbox_cs, current_hurtbox, sprite.flip_h)


func merge_sprite_frames(source: SpriteFrames) -> void:
	var target := danger_zone_sprite.sprite_frames.duplicate()
	for anim_name in source.get_animation_names():
		if target.has_animation(anim_name):
			continue
			
		target.add_animation(anim_name)
		target.set_animation_speed(
			anim_name,
			source.get_animation_speed(anim_name)
		)
		target.set_animation_loop(
			anim_name,
			source.get_animation_loop(anim_name)
		)
		
		for i in range(source.get_frame_count(anim_name)):
			var texture: Texture2D = source.get_frame_texture(anim_name, i)
			var duration: float = source.get_frame_duration(anim_name, i)
			
			target.add_frame(anim_name, texture, duration)
			
	danger_zone_sprite.sprite_frames = target
