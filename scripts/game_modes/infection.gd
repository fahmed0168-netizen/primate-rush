extends GameModeManager
# INFECTION and INFECTION TAG. One (or more, on a full lobby) random player starts
# infected; touching a survivor infects them. The server decides every infection.

export var tag_mode := false

var _tick_accum := 0.0
var _rng := RandomNumberGenerator.new()

func get_mode_id() -> String:
	return Constants.MODE_TAG if tag_mode else Constants.MODE_INFECTION

func is_team_mode() -> bool:
	return true

func on_round_start(ids: Array) -> void:
	infected.clear()
	running = true
	_rng.randomize()
	time_left = Constants.ROUND_TIME_TAG if tag_mode else -1.0
	var pool := ids.duplicate()
	if pool.size() == 0:
		return
	# Shuffle for an unbiased starting infected.
	for i in range(pool.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var count := 1
	if tag_mode and pool.size() >= 6:
		count = 2
	elif not tag_mode and pool.size() >= 8:
		count = 2
	count = min(count, pool.size() - 1) if pool.size() > 1 else 1
	for i in range(count):
		infected[pool[i]] = true
	if game != null and game.is_authority():
		game.sync_teams(infected.keys())

func on_player_joined(id: int) -> void:
	# Late joiners start as survivors.
	pass

func tick(delta: float) -> void:
	if game == null or not game.is_authority():
		return
	if tag_mode:
		time_left = max(0.0, time_left - delta)
	_tick_accum += delta
	if _tick_accum < Constants.INFECTION_TICK:
		return
	_tick_accum = 0.0
	var ids: Array = game.get_player_ids()
	var infected_ids: Array = infected.keys()
	if infected_ids.size() == 0:
		return
	for iid in infected_ids:
		var ipos: Vector3 = game.get_player_position(iid)
		for sid in ids:
			if infected.has(sid):
				continue
			var spos: Vector3 = game.get_player_position(sid)
			if ipos.distance_to(spos) <= Constants.INFECTION_TOUCH_RANGE:
				infected[sid] = true
				game.report_infection(sid, iid)

func get_status() -> Dictionary:
	var total: int = game.get_player_count() if game != null else 0
	return {
		"mode": "Infection Tag" if tag_mode else "Infection",
		"team_mode": true,
		"survivors": max(0, total - infected.size()),
		"infected": infected.size(),
		"time_left": time_left,
	}

func check_round_end() -> Dictionary:
	if not running:
		return {}
	var total: int = game.get_player_count() if game != null else 0
	if total > 0 and infected.size() >= total:
		return {"ended": true, "winner": "infected", "reason": "Every survivor was infected."}
	if tag_mode and time_left <= 0.0:
		return {"ended": true, "winner": "survivors", "reason": "Time ran out with survivors alive."}
	return {}
