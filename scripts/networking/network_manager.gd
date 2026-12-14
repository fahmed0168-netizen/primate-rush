extends Node
# ENet session manager. The server owns the room, the player list, the game
# state and the round; clients only own their own movement and ask for the rest.
# Movement snapshots are unreliable at 20 Hz, gameplay events are reliable.

signal lobby_updated
signal player_joined(id)
signal player_left(id)
signal connection_succeeded
signal connection_failed(message)
signal server_disconnected
signal snapshot(id, data)
signal game_event(kind, payload)
signal room_updated

enum State { OFFLINE, HOSTING, CLIENT, CONNECTING }

var state: int = State.OFFLINE
var room := {
	"name": "PRIMATE RUSH ROOM",
	"map": "forest",
	"mode": "casual",
	"max_players": 10,
	"private": false,
	"port": 7777,
}
var players := {}
var last_states := {}
var my_id := 1
var last_error := ""

var _snapshot_accum := 0.0
var _local_state := {}
var _local_dirty := false
var _connected_once := false

func _ready() -> void:
	pause_mode = PAUSE_MODE_PROCESS
	var tree := get_tree()
	if not tree.is_connected("network_peer_connected", self, "_on_peer_connected"):
		tree.connect("network_peer_connected", self, "_on_peer_connected")
	if not tree.is_connected("network_peer_disconnected", self, "_on_peer_disconnected"):
		tree.connect("network_peer_disconnected", self, "_on_peer_disconnected")
	if not tree.is_connected("connected_to_server", self, "_on_connected_to_server"):
		tree.connect("connected_to_server", self, "_on_connected_to_server")
	if not tree.is_connected("connection_failed", self, "_on_connection_failed"):
		tree.connect("connection_failed", self, "_on_connection_failed")
	if not tree.is_connected("server_disconnected", self, "_on_server_disconnected"):
		tree.connect("server_disconnected", self, "_on_server_disconnected")

func is_host() -> bool:
	return state == State.HOSTING

func in_session() -> bool:
	return state == State.HOSTING or state == State.CLIENT

func is_online() -> bool:
	return state != State.OFFLINE

func local_profile() -> Dictionary:
	return {
		"name": Constants.player_name,
		"color": Constants.player_color,
		"cosmetics": Cosmetics.get_equipped(),
	}

func host_game(port: int, room_config: Dictionary) -> bool:
	disconnect_all()
	var peer := NetworkedMultiplayerENet.new()
	var max_players := int(room_config.get("max_players", Constants.MAX_PLAYERS))
	var err := peer.create_server(port, max_players)
	if err != OK:
		last_error = "Could not open port %d (error %d). Try another port." % [port, err]
		emit_signal("connection_failed", last_error)
		return false
	get_tree().set_network_peer(peer)
	state = State.HOSTING
	my_id = 1
	room = room_config.duplicate()
	room["port"] = port
	players = {1: local_profile()}
	last_states = {}
	emit_signal("room_updated")
	emit_signal("lobby_updated")
	return true

func join_game(ip: String, port: int) -> bool:
	disconnect_all()
	if ip.strip_edges() == "":
		last_error = "Enter a server address."
		emit_signal("connection_failed", last_error)
		return false
	var peer := NetworkedMultiplayerENet.new()
	var err := peer.create_client(ip.strip_edges(), port)
	if err != OK:
		last_error = "Could not start a connection to %s:%d (error %d)." % [ip, port, err]
		emit_signal("connection_failed", last_error)
		return false
	get_tree().set_network_peer(peer)
	state = State.CONNECTING
	room["port"] = port
	_connected_once = false
	return true

func disconnect_all() -> void:
	var tree := get_tree()
	if tree.has_network_peer():
		tree.set_network_peer(null)
	state = State.OFFLINE
	players = {}
	last_states = {}
	_local_state = {}
	_local_dirty = false
	my_id = 1

func player_name_of(id: int) -> String:
	if players.has(id):
		return String(players[id].get("name", "Player"))
	return "Player"

func player_color_of(id: int) -> int:
	if players.has(id):
		return int(players[id].get("color", 0))
	return 0

func set_local_state(data: Dictionary) -> void:
	_local_state = data
	_local_dirty = true

func _process(delta: float) -> void:
	if not in_session():
		return
	_snapshot_accum += delta
	var interval := 1.0 / Constants.SNAPSHOT_HZ
	if _snapshot_accum < interval:
		return
	_snapshot_accum = 0.0
	if state == State.HOSTING:
		if _local_dirty:
			_local_state["id"] = 1
			last_states[1] = _local_state.duplicate()
			_local_dirty = false
		if last_states.size() > 0 and get_tree().get_network_connected_peers().size() > 0:
			rpc_unreliable("cli_states", last_states)
	elif state == State.CLIENT:
		if _local_dirty:
			_local_state["id"] = my_id
			rpc_unreliable_id(1, "srv_client_state", my_id, _local_state)
			_local_dirty = false

# --- connection callbacks -----------------------------------------------------
func _on_peer_connected(id: int) -> void:
	if state != State.HOSTING:
		return
	# Player entry is created when the peer registers; this keeps names honest.
	if not players.has(id):
		players[id] = {"name": "Player", "color": 0, "cosmetics": {}}
	emit_signal("player_joined", id)
	_broadcast_lobby()

func _on_peer_disconnected(id: int) -> void:
	if state != State.HOSTING:
		return
	players.erase(id)
	last_states.erase(id)
	emit_signal("player_left", id)
	_broadcast_lobby()

func _on_connected_to_server() -> void:
	if state != State.CONNECTING and state != State.CLIENT:
		return
	state = State.CLIENT
	my_id = get_tree().get_network_unique_id()
	_connected_once = true
	rpc_id(1, "srv_register", local_profile())
	emit_signal("connection_succeeded")

func _on_connection_failed() -> void:
	last_error = "Connection failed. Check the address, the port, and that the host is running."
	disconnect_all()
	emit_signal("connection_failed", last_error)

func _on_server_disconnected() -> void:
	last_error = "The host closed the session."
	disconnect_all()
	emit_signal("server_disconnected")

# --- reliable RPCs ------------------------------------------------------------
remote func srv_register(profile: Dictionary) -> void:
	if state != State.HOSTING:
		return
	var sender := get_tree().get_rpc_sender_id()
	if sender <= 1:
		return
	var clean := {
		"name": Helpers.sanitize_name(String(profile.get("name", "Player"))),
		"color": int(clamp(int(profile.get("color", 0)), 0, Constants.COLORS.size() - 1)),
		"cosmetics": profile.get("cosmetics", {}),
	}
	players[sender] = clean
	_broadcast_lobby()
	emit_signal("player_joined", sender)

func _broadcast_lobby() -> void:
	if state != State.HOSTING:
		return
	rpc("cli_lobby", players, room)

remote func cli_lobby(list: Dictionary, room_info: Dictionary) -> void:
	var previous := players.keys()
	players = list
	room = room_info
	for id in players.keys():
		if not previous.has(id):
			emit_signal("player_joined", id)
	for id in previous:
		if not players.has(id):
			emit_signal("player_left", id)
	emit_signal("lobby_updated")
	emit_signal("room_updated")

remote func srv_client_state(id: int, data: Dictionary) -> void:
	if state != State.HOSTING:
		return
	if get_tree().get_rpc_sender_id() != id:
		return
	if not _state_is_plausible(id, data):
		return
	last_states[id] = data

func _state_is_plausible(id: int, data: Dictionary) -> bool:
	if not data.has("pos") or not (data["pos"] is Vector3):
		return false
	if bool(data.get("tp", false)):
		return true
	if last_states.has(id):
		var prev: Vector3 = last_states[id].get("pos", data["pos"])
		var max_step := Constants.MAX_CLIENT_SPEED * (1.0 / Constants.SNAPSHOT_HZ) * 3.0 + 1.0
		if prev.distance_to(data["pos"]) > max_step:
			return false
	return true

remote func cli_states(states: Dictionary) -> void:
	if state != State.CLIENT:
		return
	for id in states.keys():
		if int(id) == my_id:
			continue
		emit_signal("snapshot", int(id), states[id])

# Gameplay events. The server is the only peer that may broadcast them; clients
# may only ask for something that the server then validates.
func broadcast_event(kind: String, payload: Dictionary) -> void:
	if state == State.HOSTING:
		rpc("cli_event", kind, payload)
		emit_signal("game_event", kind, payload)
	elif state == State.OFFLINE:
		emit_signal("game_event", kind, payload)

func request_event(kind: String, payload: Dictionary) -> void:
	if state == State.HOSTING:
		emit_signal("game_event", kind, payload)
	elif state == State.CLIENT:
		rpc_id(1, "srv_request", kind, payload)

remote func srv_request(kind: String, payload: Dictionary) -> void:
	if state != State.HOSTING:
		return
	var sender := get_tree().get_rpc_sender_id()
	if not players.has(sender):
		return
	payload["requester"] = sender
	emit_signal("game_event", "request:" + kind, payload)

remote func cli_event(kind: String, payload: Dictionary) -> void:
	emit_signal("game_event", kind, payload)

func request_respawn() -> void:
	request_event("respawn", {})

func describe_connection() -> String:
	match state:
		State.HOSTING:
			return "Hosting on port %d - %d/%d players" % [int(room.get("port", 7777)), players.size(), int(room.get("max_players", 10))]
		State.CLIENT:
			return "Connected - %d players" % players.size()
		State.CONNECTING:
			return "Connecting..."
		_:
			return "Offline"
