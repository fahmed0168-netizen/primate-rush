extends Node
class_name RoundManager
# Central round loop: preparation countdown, team assignment, live play, winner,
# restart. The authority runs it; clients mirror the phase from server events.

signal phase_changed(phase, info)
signal round_ended(result)

enum Phase { IDLE, PREP, PLAYING, ENDED }

const MODE_SCENES := {
	"casual": "res://scenes/game_modes/Casual.tscn",
	"infection": "res://scenes/game_modes/Infection.tscn",
	"infection_tag": "res://scenes/game_modes/InfectionTag.tscn",
}
const END_DELAY := 6.0

var game = null
var mode: GameModeManager
var phase: int = Phase.IDLE
var prep_time_left := 0.0
var end_time_left := 0.0
var last_result := {}
var round_number := 0
var mode_id := "casual"

func setup(game_session, requested_mode: String) -> void:
	game = game_session
	mode_id = requested_mode if MODE_SCENES.has(requested_mode) else "casual"
	var packed: PackedScene = load(MODE_SCENES[mode_id])
	mode = packed.instance()
	mode.name = "GameMode"
	add_child(mode)
	mode.setup(game)

func start_match() -> void:
	if not game.is_authority():
		return
	round_number += 1
	_begin_prep()

func _begin_prep() -> void:
	if mode_id == "casual":
		# Casual has no rounds and no countdown: play starts immediately.
		phase = Phase.PLAYING
		var ids: Array = game.get_player_ids()
		mode.on_round_start(ids)
		game.broadcast_event("round_start", {"duration": -1.0, "infected": [], "round": round_number})
		emit_signal("phase_changed", phase, {"time": -1.0})
		return
	phase = Phase.PREP
	prep_time_left = Constants.ROUND_PREP_TIME
	last_result = {}
	game.broadcast_event("round_prep", {"duration": Constants.ROUND_PREP_TIME, "round": round_number, "mode": mode_id})
	emit_signal("phase_changed", phase, {"time": prep_time_left})

func _start_playing() -> void:
	phase = Phase.PLAYING
	var ids: Array = game.get_player_ids()
	mode.on_round_start(ids)
	game.broadcast_event("round_start", {
		"duration": Constants.ROUND_TIME_TAG if mode_id != "casual" else -1.0,
		"infected": mode.infected.keys(),
		"round": round_number,
	})
	emit_signal("phase_changed", phase, {"time": mode.time_left})

func _process(delta: float) -> void:
	match phase:
		Phase.PREP:
			if game.is_authority():
				prep_time_left = max(0.0, prep_time_left - delta)
				if prep_time_left <= 0.0:
					_start_playing()
			else:
				prep_time_left = max(0.0, prep_time_left - delta)
		Phase.PLAYING:
			mode.tick(delta)
			if game.is_authority():
				var result: Dictionary = mode.check_round_end()
				if result.get("ended", false):
					_end_round(result)
		Phase.ENDED:
			end_time_left = max(0.0, end_time_left - delta)
			if game.is_authority() and end_time_left <= 0.0:
				_begin_prep()

func _end_round(result: Dictionary) -> void:
	phase = Phase.ENDED
	end_time_left = END_DELAY
	last_result = result
	mode.on_round_end()
	game.broadcast_event("round_end", result)
	emit_signal("round_ended", result)
	emit_signal("phase_changed", phase, result)

# Called on clients (and locally for offline play) when the server announces a phase.
func handle_event(kind: String, payload: Dictionary) -> void:
	match kind:
		"round_prep":
			phase = Phase.PREP
			prep_time_left = float(payload.get("duration", Constants.ROUND_PREP_TIME))
			round_number = int(payload.get("round", round_number))
			emit_signal("phase_changed", phase, {"time": prep_time_left})
		"round_start":
			phase = Phase.PLAYING
			mode.time_left = float(payload.get("duration", -1.0))
			var infected_ids: Array = payload.get("infected", [])
			mode.infected.clear()
			for id in infected_ids:
				mode.infected[int(id)] = true
			emit_signal("phase_changed", phase, payload)
		"round_end":
			phase = Phase.ENDED
			end_time_left = END_DELAY
			last_result = payload
			emit_signal("round_ended", payload)
			emit_signal("phase_changed", phase, payload)

func get_phase_name() -> String:
	match phase:
		Phase.PREP:
			return "Starting in %d" % int(ceil(prep_time_left))
		Phase.PLAYING:
			return "Playing"
		Phase.ENDED:
			return "Round over"
		_:
			return "Waiting"

func get_status() -> Dictionary:
	var status: Dictionary = mode.get_status() if mode != null else {}
	status["phase"] = phase
	status["phase_name"] = get_phase_name()
	status["prep_time"] = prep_time_left
	status["round"] = round_number
	status["result"] = last_result
	return status
