class_name ProjectileWarnings
extends Control

@onready var player_target: Node2D
@onready var warning_icon: AnimatedSprite2D = $WarningIcon

@export_range(1.0, 100.0, 1.0) var warning_radius: float = 20.0
@export_range(1, 5, 1) var icon_scale: int = 1

var tracked: Dictionary[VisibleOnScreenNotifier2D, Vector2] = {}

var warning_icons: Dictionary[VisibleOnScreenNotifier2D, AnimatedSprite2D] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(&"ProjectileWarnings")
	set_process(false)
	
	warning_icon.hide()
	warning_icon.stop()
	
	var player := get_tree().get_first_node_in_group(&"Player") as Node2D
	
	if player:
		player_target = player.get_node("AnimatedSprite2D")


func track(notifier: VisibleOnScreenNotifier2D, direction: Vector2) -> void:
	if not is_instance_valid(notifier):
		return

	if not warning_icons.has(notifier):
		var icon := warning_icon.duplicate() as AnimatedSprite2D
		
		add_child(icon)
		
		icon.hide()
		icon.scale = Vector2.ONE * float(icon_scale)
		
		warning_icons[notifier] = icon
		
		var on_exit := untrack.bind(notifier)
		
		if not notifier.tree_exiting.is_connected(on_exit):
			notifier.tree_exiting.connect(on_exit, CONNECT_ONE_SHOT)
			
		tracked[notifier] = direction.normalized()
		
		set_process(true)


func untrack(notifier: VisibleOnScreenNotifier2D) -> void:
	tracked.erase(notifier)
	
	if warning_icons.has(notifier):
		warning_icons[notifier].queue_free()
		warning_icons.erase(notifier)
		
	if tracked.is_empty():
		set_process(false)


func _process(_delta: float) -> void:
	if not is_instance_valid(player_target):
		for icon: AnimatedSprite2D in warning_icons.values():
			_hide_icon(icon)
		return
		
	var screen := Rect2(Vector2.ZERO, size)
	
	var margin := Vector2(8, 12) * icon_scale + Vector2(2, 2)
	
	var viewport_to_hud := get_global_transform_with_canvas().affine_inverse()
	
	for notifier: VisibleOnScreenNotifier2D in tracked:
		var icon := warning_icons[notifier]
		
		if not is_instance_valid(notifier):
			_hide_icon(icon)
			continue
			
		if notifier.is_on_screen() or not notifier.is_visible_in_tree():
			_hide_icon(icon)
			continue
			
		var direction := tracked[notifier]
		
		var to_player := player_target.global_position - notifier.global_position
		
		var ahead := to_player.dot(direction)
		
		if ahead <= 0.0:
			_hide_icon(icon)
			continue
			
		var closest := notifier.global_position + direction * ahead
		
		if closest.distance_to(player_target.global_position) > warning_radius:
			_hide_icon(icon)
			continue
			
		var world_to_hud := viewport_to_hud * notifier.get_canvas_transform()
		
		var start := world_to_hud * notifier.global_position
		
		if screen.has_point(start):
			_hide_icon(icon)
			continue
			
		var path_end := closest + direction * warning_radius
		
		var entry := _first_edge_hit(
			start,
			world_to_hud * path_end
		)
		
		if entry != Vector2.INF:
			var warning_position := entry.clamp(
				margin,
				size - margin
			).round()
			
			_show_icon(icon, warning_position)
		else:
			_hide_icon(icon)


func _show_icon(icon: AnimatedSprite2D, warning_position: Vector2) -> void:
	icon.position = warning_position
	
	if not icon.visible:
		icon.stop()
		icon.show()
		icon.play(&"Warning")


func _hide_icon(icon: AnimatedSprite2D) -> void:
	if icon.visible:
		icon.stop()
		icon.hide()


func _first_edge_hit(start: Vector2, end: Vector2) -> Vector2:
	var corners := [
		Vector2.ZERO,
		Vector2(size.x, 0),
		size,
		Vector2(0, size.y)
	]
	
	var nearest := Vector2.INF
	
	for i in range(4):
		var hit: Variant = Geometry2D.segment_intersects_segment(
			start,
			end,
			corners[i],
			corners[(i + 1) % 4]
		)
		
		if hit != null and start.distance_squared_to(hit) < start.distance_squared_to(nearest):
			nearest = hit
			
	return nearest
