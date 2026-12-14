extends Node
# Two-process ENet test. Run one instance with `host` and one with `client` on the
# command line; each prints what it sees so the handshake can be verified.

func _ready() -> void:
	var role := "host"
	for a in OS.get_cmdline_args():
		if a == "client":
			role = "client"
	if role == "host":
		var ok: bool = NetworkManager.host_game(7799, {"name": "TEST ROOM", "map": "forest", "mode": "casual", "max_players": 4, "private": false, "port": 7799})
		print("HOST started=", ok)
		yield(get_tree().create_timer(8.0), "timeout")
		print("HOST players=", NetworkManager.players.size(), " names=", NetworkManager.players)
	else:
		var ok: bool = NetworkManager.join_game("127.0.0.1", 7799)
		print("CLIENT connecting=", ok)
		yield(get_tree().create_timer(7.0), "timeout")
		print("CLIENT players=", NetworkManager.players.size(), " state=", NetworkManager.state, " room=", NetworkManager.room.get("name", "?"))
	get_tree().quit()
