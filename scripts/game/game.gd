extends Node
class_name GameSession
# One running match: loads the map, spawns the local player, mirrors remote
# players from network snapshots, owns the round manager and the HUD.

signal exited(return_to_lobby)

const PLAYER_SCENE := preload("res://scenes/player/Player.tscn")
const REMOTE_SCENE := preload("res://scenes/player/RemotePlayer.tscn")
const HUD_SCENE := preload("res://scenes/ui/HUD.tscn")

var config := {}
var map_node: Spatial
var map_builder
var spawn_manager: SpawnManager
var players := {}
var local_player: PlayerController
var local_id := 1
var round_manager: RoundManager
var hud = null
var network_sync: NetworkSync
var paused := false

var _rng := RandomNumberGenerator.new()

func start(cfg: Dictionary) -> void:
	config = cfg
	_rng.randomize()
	local_id = NetworkManager.my_id if NetworkManager.in_session() else 1
	_load_map()
	_spawn_local()
	round_manager = get_node("RoundManager")
	round_manager.setup(self, String(config.get("mode", Constants.MODE_CASUAL)))
	round_manager.connect("round_ended", self, "_on_round_ended")
	hud = HUD_SCENE.instance()
	get_node("UILayer").add_child(hud)
	hud.setup(self)
	network_sync = NetworkSync.new()
	network_sync.name = "NetworkSync"
	add_child(network_sync)
	network_sync.setup(local_player)
	_connect_network()
	if NetworkManager.in_session():
		for id in NetworkManager.players.keys():
			if int(id) != local_id:
				_spawn_remote(int(id), NetworkManager.players[id])
	round_manager.start_match()
	if local_player.camera_controller != null:
		local_player.camera_controller.capture_mouse(true)
	if local_player.camera != null:
		match Constants.view_distance:
			"Near":
				local_player.camera.far = 90.0
			"Far":
				local_player.camera.far = 260.0
			_:
				local_player.camera.far = 170.0
	AudioManager.play_ambience(String(config.get("map", "forest")))

func _load_map() -> void:
	var map_id := String(config.get("map", Constants.MAP_FOREST))
	var path: String = Constants.MAP_SCENES.get(map_id, Constants.MAP_SCENES[Constants.MAP_FOREST])
	var packed: PackedScene = load(path)
	map_node = packed.instance()
	map_node.name = "Map"
	get_node("MapRoot").add_child(map_node)
	map_builder = map_node
	spawn_manager = SpawnManager.new()
	spawn_manager.name = "SpawnManager"
	add_child(spawn_manager)
	spawn_manager.setup(map_builder.get_spawn_points(), map_builder.get_kill_height())

func _spawn_local() -> void:
	var player: PlayerController = PLAYER_SCENE.instance()
	player.name = "LocalPlayer"
	player.player_id = local_id
	player.player_name = Constants.player_name
	player.color_index = Constants.player_color
	player.is_local = true
	player.spawn_points = map_builder.get_spawn_points()
	get_node("PlayersRoot").add_child(player)
	player.global_transform.origin = spawn_manager.point_for(local_id)
	player.force_update_transform()
	player.snap_hands()
	local_player = player
	players[local_id] = player
	player.connect("respawned", self, "_on_local_respawned")
	# First person: the head is the camera and the arms are in view, so the local
	# character does not draw cosmetics on itself. Others see them.

func _spawn_remote(id: int, profile: Dictionary) -> void:
	if players.has(id):
		return
	var node: NetworkPlayer = REMOTE_SCENE.instance()
	node.name = "Remote_" + str(id)
	get_node("PlayersRoot").add_child(node)
	node.global_transform.origin = spawn_manager.point_for(id)
	players[id] = node
	node.setup(id, profile)

func _remove_player(id: int) -> void:
	if players.has(id):
		var node = players[id]
		if node != null and is_instance_valid(node):
			node.queue_free()
		players.erase(id)

func _connect_network() -> void:
	if not NetworkManager.is_connected("player_joined", self, "_on_player_joined"):
		NetworkManager.connect("player_joined", self, "_on_player_joined")
		NetworkManager.connect("player_left", self, "_on_player_left")
		NetworkManager.connect("snapshot", self, "_on_snapshot")
		NetworkManager.connect("game_event", self, "_on_game_event")
		NetworkManager.connect("server_disconnected", self, "_on_disconnected")

func _exit_tree() -> void:
	if NetworkManager.is_connected("player_joined", self, "_on_player_joined"):
		NetworkManager.disconnect("player_joined", self, "_on_player_joined")
		NetworkManager.disconnect("player_left", self, "_on_player_left")
		NetworkManager.disconnect("snapshot", self, "_on_snapshot")
		NetworkManager.disconnect("game_event", self, "_on_game_event")
		NetworkManager.disconnect("server_disconnected", self, "_on_disconnected")

# --- network callbacks --------------------------------------------------------
func _on_player_joined(id: int) -> void:
	if int(id) == local_id:
		return
	if NetworkManager.players.has(id):
		_spawn_remote(int(id), NetworkManager.players[id])
	if round_manager != null and round_manager.mode != null:
		round_manager.mode.on_player_joined(int(id))
	if hud != null:
		hud.notify("%s joined" % NetworkManager.player_name_of(int(id)))
	AudioManager.play("player_join", -10.0)

func _on_player_left(id: int) -> void:
	_remove_player(int(id))
	if round_manager != null and round_manager.mode != null:
		round_manager.mode.on_player_left(int(id))
	if hud != null:
		hud.notify("A player left")
	AudioManager.play("player_leave", -10.0)

func _on_snapshot(id: int, data: Dictionary) -> void:
	if players.has(id) and players[id] is NetworkPlayer:
		players[id].push_state(data)

func _on_game_event(kind: String, payload: Dictionary) -> void:
	match kind:
		"round_prep", "round_start", "round_end":
			if round_manager != null:
				round_manager.handle_event(kind, payload)
			if kind == "round_end":
				AudioManager.play("round_end", -6.0)
			elif kind == "round_start":
				AudioManager.play("round_start", -6.0)
		"teams":
			_apply_teams(payload.get("infected", []))
		"infect":
			var victim := int(payload.get("id", 0))
			var source := int(payload.get("by", 0))
			_apply_infection(victim, source)
		"respawn":
			var target := int(payload.get("id", 0))
			if target == local_id and local_player != null:
				local_player.respawn()
			elif players.has(target) and players[target] is PlayerController:
				players[target].respawn()
		"return_lobby":
			leave(true)
		"request:respawn":
			if is_authority():
				var rid := int(payload.get("requester", 0))
				NetworkManager.broadcast_event("respawn", {"id": rid})
		"request:return_lobby":
			if is_authority():
				NetworkManager.broadcast_event("return_lobby", {})

func _apply_teams(infected_ids: Array) -> void:
	for id in players.keys():
		var node = players[id]
		var infected_now := infected_ids.has(id) or infected_ids.has(str(id))
		if node is PlayerController:
			node.set_infected(infected_now)
		elif node is NetworkPlayer:
			node.set_team(infected_now)

func _apply_infection(victim: int, source: int) -> void:
	if not players.has(victim):
		return
	var node = players[victim]
	if node is PlayerController:
		node.set_infected(true)
	elif node is NetworkPlayer:
		node.set_team(true)
	if victim == local_id:
		if hud != null:
			hud.notify("You are infected!")
		AudioManager.play("infect", -4.0)
	elif hud != null:
		hud.notify("%s was infected" % NetworkManager.player_name_of(victim))
		AudioManager.play("infect", -10.0)

# --- authority helpers used by game modes -------------------------------------
func is_authority() -> bool:
	return (not NetworkManager.in_session()) or NetworkManager.is_host()

func get_player_ids() -> Array:
	return players.keys()

func get_player_count() -> int:
	return players.size()

func get_player_position(id: int) -> Vector3:
	if players.has(id):
		var node = players[id]
		if node != null and is_instance_valid(node):
			return node.global_transform.origin
	if NetworkManager.last_states.has(id):
		return NetworkManager.last_states[id].get("pos", Vector3.ZERO)
	return Vector3.ZERO

func broadcast_event(kind: String, payload: Dictionary) -> void:
	NetworkManager.broadcast_event(kind, payload)

func sync_teams(infected_ids: Array) -> void:
	NetworkManager.broadcast_event("teams", {"infected": infected_ids})
	if not NetworkManager.in_session():
		_apply_teams(infected_ids)

func report_infection(victim: int, source: int) -> void:
	NetworkManager.broadcast_event("infect", {"id": victim, "by": source})
	if not NetworkManager.in_session():
		_apply_infection(victim, source)

func _on_round_ended(result: Dictionary) -> void:
	if hud != null:
		hud.show_result(result)

func _on_local_respawned() -> void:
	if NetworkManager.in_session():
		NetworkManager.request_event("respawn", {})

# --- lifecycle ----------------------------------------------------------------
func _process(delta: float) -> void:
	if hud != null and round_manager != null:
		hud.update_status(round_manager.get_status(), NetworkManager.describe_connection(), players.size())
	if local_player != null and NetworkManager.in_session():
		if local_player.global_transform.origin.y < map_builder.get_kill_height():
			local_player.respawn()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()
	elif event.is_action_pressed("toggle_perf"):
		if hud != null:
			hud.toggle_performance()
	elif event.is_action_pressed("player_list"):
		if hud != null:
			hud.set_player_list_visible(true)
	elif event.is_action_released("player_list"):
		if hud != null:
			hud.set_player_list_visible(false)

func toggle_pause() -> void:
	paused = not paused
	if local_player != null:
		local_player.set_input_enabled(not paused)
	if hud != null:
		hud.set_paused(paused)
	if not NetworkManager.in_session():
		get_tree().paused = paused

func leave(return_to_lobby: bool) -> void:
	if return_to_lobby and NetworkManager.in_session():
		# Stay connected: everyone drops back to the lobby and the host can start
		# another match without reconnecting.
		NetworkManager.request_event("return_lobby", {})
	elif NetworkManager.in_session():
		NetworkManager.disconnect_all()
	if local_player != null:
		local_player.set_input_enabled(false)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = false
	emit_signal("exited", return_to_lobby)
	queue_free()
