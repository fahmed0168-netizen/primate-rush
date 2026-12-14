extends Node
# End-to-end infection propagation across ENet.
# Run one process with `host` and one with `client`.

var main: Node
var role := "host"

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a == "client":
			role = "client"
	main = load("res://scenes/main/Main.tscn").instance()
	add_child(main)
	if role == "host":
		yield(_run_host(), "completed")
	else:
		yield(_run_client(), "completed")
	get_tree().quit()

func _wait(seconds: float) -> void:
	yield(get_tree().create_timer(seconds), "timeout")

func _run_host() -> void:
	var ok: bool = NetworkManager.host_game(7798, {"name": "INFECT TEST", "map": "forest", "mode": "infection", "max_players": 4, "private": false, "port": 7798})
	print("HOST started=", ok)
	for i in range(20):
		if NetworkManager.players.size() >= 2:
			break
		yield(_wait(0.5), "completed")
	print("HOST players=", NetworkManager.players.size())
	var cfg := {"map": "forest", "mode": "infection", "multiplayer": true}
	NetworkManager.broadcast_event("start_match", cfg)
	main.start_match(cfg)
	yield(_wait(5.0), "completed")
	var client_id := 0
	for id in NetworkManager.players.keys():
		if int(id) != 1:
			client_id = int(id)
	if client_id == 0:
		print("HOST ERROR no client")
		return
	print("HOST injecting infection to ", client_id)
	main.game.report_infection(client_id, 1)
	yield(_wait(2.5), "completed")
	var np = main.game.players.get(client_id)
	var seen = np.infected if np != null else "missing"
	print("HOST sees client infected=", seen)
	yield(_wait(6.0), "completed")

func _run_client() -> void:
	NetworkManager.join_game("127.0.0.1", 7798)
	print("CLIENT joining")
	yield(_wait(11.0), "completed")
	if main.game == null:
		print("CLIENT ERROR no game started")
		return
	var lp = main.game.local_player
	print("CLIENT local player infected=", lp.is_infected if lp != null else "no player")
	var remote_ids := []
	for id in main.game.players.keys():
		remote_ids.append(int(id))
	print("CLIENT players in match=", remote_ids)
