extends GameModeManager
# CASUAL: free exploration. No infection, no timer, no winner.

func get_mode_id() -> String:
	return Constants.MODE_CASUAL

func is_team_mode() -> bool:
	return false

func on_round_start(ids: Array) -> void:
	running = true
	infected.clear()

func get_status() -> Dictionary:
	return {
		"mode": "Casual",
		"team_mode": false,
		"survivors": game.get_player_count(),
		"infected": 0,
		"time_left": -1.0,
	}

func check_round_end() -> Dictionary:
	return {}
