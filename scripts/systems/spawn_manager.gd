extends Node
class_name SpawnManager
# Owns spawn point assignment for the current match. Every peer derives the same
# spawn index from the player id so spawns agree without extra network traffic.

var spawn_points: Array = []
var kill_height := -25.0

func setup(points: Array, kill: float) -> void:
	spawn_points = points
	kill_height = kill

func point_for(player_id: int) -> Vector3:
	if spawn_points.size() == 0:
		return Vector3(0, 2, 0)
	var idx := int(abs(player_id)) % spawn_points.size()
	return spawn_points[idx]

func random_point(rng: RandomNumberGenerator) -> Vector3:
	if spawn_points.size() == 0:
		return Vector3(0, 2, 0)
	return spawn_points[rng.randi() % spawn_points.size()]
