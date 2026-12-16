class_name HealthBar
extends Control

@onready var hp_bar: TextureProgressBar = $CurrentHPBar
@onready var damage_bar: TextureProgressBar = $DamageBar
@onready var hide_hp_bar_timer: Timer = $HideHPBarTimer

@export_group("Damage visualization")
@export_range(0.0, 2.0) var delay: float = 0.35
@export_range(0.0, 2.0) var fade_duration: float = 0.45
@export_range(0.1, 10.0) var timer_duration: float = 1.4

var damage_tween: Tween


func _ready() -> void:
	hide_hp_bar_timer.one_shot = true
	hide()


func setup(max_hp: float) -> void:
	stop_damage_tween()
	hide_hp_bar_timer.stop()
	hide()
	
	hp_bar.max_value = max_hp
	damage_bar.max_value = max_hp
	
	hp_bar.value = max_hp
	damage_bar.value = max_hp


func update_health(current_hp: float) -> void:
	var previous_hp := hp_bar.value
	hp_bar.value = current_hp
	
	if hp_bar.value >= previous_hp:
		damage_bar.value = maxf(damage_bar.value, hp_bar.value)
		return
		
	stop_damage_tween()
	
	show()
	hide_hp_bar_timer.start(timer_duration)
	
	damage_bar.value = maxf(damage_bar.value, previous_hp)
	
	damage_tween = create_tween()
	damage_tween.tween_interval(delay)
	
	damage_tween.tween_method(
		_update_damage_bar,
		damage_bar.value,
		hp_bar.value,
		fade_duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _update_damage_bar(value: float) -> void:
	damage_bar.value = maxf(value, hp_bar.value)


func stop_damage_tween() -> void:
	if damage_tween and damage_tween.is_valid():
		damage_tween.kill()
		
	damage_tween = null


func _on_hide_hp_bar_timer_timeout() -> void:
	hide()
