extends Node
class_name GameModeManager
# Base class for every game mode. A mode decides teams, tracks its own score and
# tells the round manager when the round is over. Only the authority (offline
# host or server) runs the rules; clients just display what they are told.

var game = null
var running := false
var time_left := 0.0
var infected := {}

func setup(game_session) -> void:
	game = game_session

func get_mode_id() -> String:
	return Constants.MODE_CASUAL

func get_mode_name() -> String:
	return Constants.MODE_NAMES.get(get_mode_id(), "Casual")

func is_team_mode() -> bool:
	return false

func on_round_start(ids: Array) -> void:
	running = true
	infected.clear()

func on_round_end() -> void:
	running = false

func tick(delta: float) -> void:
	pass

func on_player_joined(id: int) -> void:
	pass

func on_player_left(id: int) -> void:
	infected.erase(id)

func player_is_infected(id: int) -> bool:
	return infected.has(id)

func get_survivor_count(total: int) -> int:
	return int(max(0, total - infected.size()))

func get_status() -> Dictionary:
	return {
		"mode": get_mode_name(),
		"team_mode": is_team_mode(),
		"survivors": 0,
		"infected": 0,
		"time_left": time_left,
	}

func check_round_end() -> Dictionary:
	return {}
