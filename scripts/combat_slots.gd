class_name Combat_Slots
extends Node2D

enum Slots { 
	EAST_SOUTH, EAST_NORTH, SOUTH_EAST, SOUTH, SOUTH_WEST, 
	WEST_SOUTH, WEST_NORTH, NORTH_WEST, NORTH, NORTH_EAST, NULL
}
var slots: Dictionary = {
	Slots.EAST_SOUTH: {
		"members": 0,
		"position": Vector2(18.0, 4.0)
	},
	Slots.EAST_NORTH: {
		"members": 0,
		"position": Vector2(18.0, -4.0)
	},
	Slots.SOUTH_EAST: {
		"members": 0,
		"position": Vector2(14.0, 12.0)
	},
	Slots.SOUTH: {
		"members": 0,
		"position": Vector2(0.0, 18.0)
	},
	Slots.SOUTH_WEST: {
		"members": 0,
		"position": Vector2(-14.0, 12.0)
	},
	Slots.WEST_SOUTH: {
		"members": 0,
		"position": Vector2(-18.0, 4.0)
	},
	Slots.WEST_NORTH: {
		"members": 0,
		"position": Vector2(-18.0, -4.0)
	},
	Slots.NORTH_WEST: {
		"members": 0,
		"position": Vector2(-14.0, -12.0)
	},
	Slots.NORTH: {
		"members": 0,
		"position": Vector2(0.0, -18.0)
	},
	Slots.NORTH_EAST: {
		"members": 0,
		"position": Vector2(14.0, -12.0)
	},
}


func take_slot(slot: Slots) -> void:
	slots[slot]["members"] += 1


func release_slot(slot: Slots) -> void:
	slots[slot]["members"] -= 1


func claim_slot(
	enemy_position: Vector2,
	preferred: Array[Slots],
	blocked_slots: Array[Slots] = []
) -> Slots:
	var approach_direction := to_local(enemy_position).normalized()
	var best_slot := Slots.NULL
	var best_members := 0
	var best_score := -INF
	
	for slot: Slots in slots:
		if slot in blocked_slots:
			continue
		var members: int = slots[slot]["members"]
		var offset: Vector2 = slots[slot]["position"]
		var score := approach_direction.dot(offset.normalized())
		
		if slot in preferred:
			score += 0.35
			
		if (
			best_slot == Slots.NULL
			or members < best_members
			or (members == best_members and score > best_score)
		):
			best_slot = slot
			best_members = members
			best_score = score
			
	if best_slot != Slots.NULL:
		take_slot(best_slot)
		
	return best_slot


func get_slot_target(slot: Slots, spacing: float) -> Vector2:
	var offset: Vector2 = slots[slot]["position"]
	return to_global(offset.normalized() * spacing)
