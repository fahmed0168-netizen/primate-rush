extends MenuController
# LOBBY: live room state from the network, host can start the match.

var _room_label: Label
var _map_label: Label
var _mode_label: Label
var _conn_label: Label
var _list: VBoxContainer
var _start_button: Button
var _status: Label

func build() -> void:
	var v := make_panel(620, 10)
	add_title(v, "LOBBY", 36)
	_room_label = UIKit.label("Room", 22, UIKit.TEXT)
	_map_label = UIKit.label("Map", 17, UIKit.MUTED)
	_mode_label = UIKit.label("Mode", 17, UIKit.MUTED)
	_conn_label = UIKit.label("", 16, UIKit.MUTED)
	v.add_child(_room_label)
	v.add_child(_map_label)
	v.add_child(_mode_label)
	v.add_child(_conn_label)
	v.add_child(UIKit.spacer(6))
	v.add_child(UIKit.label("PLAYERS", 18, UIKit.ACCENT))
	_list = UIKit.vbox(3)
	v.add_child(_list)
	v.add_child(UIKit.spacer(6))
	_status = UIKit.label("", 16, UIKit.MUTED)
	v.add_child(_status)
	_start_button = add_button(v, "START MATCH", self, "_on_start", true)
	add_button(v, "LEAVE", self, "_on_leave")
	_refresh()

func _ready() -> void:
	._ready()
	NetworkManager.connect("lobby_updated", self, "_refresh")
	NetworkManager.connect("room_updated", self, "_refresh")
	NetworkManager.connect("player_left", self, "_refresh")

func _exit_tree() -> void:
	for sig in ["lobby_updated", "room_updated"]:
		if NetworkManager.is_connected(sig, self, "_refresh"):
			NetworkManager.disconnect(sig, self, "_refresh")
	if NetworkManager.is_connected("player_left", self, "_refresh"):
		NetworkManager.disconnect("player_left", self, "_refresh")

func _refresh() -> void:
	if _room_label == null:
		return
	var room := NetworkManager.room
	_room_label.text = String(room.get("name", "Room"))
	_map_label.text = "Map: " + String(Constants.MAP_NAMES.get(room.get("map", "forest"), "Forest"))
	_mode_label.text = "Mode: " + String(Constants.MODE_NAMES.get(room.get("mode", "casual"), "Casual"))
	_conn_label.text = NetworkManager.describe_connection()
	for c in _list.get_children():
		c.queue_free()
	for id in NetworkManager.players.keys():
		var entry: Dictionary = NetworkManager.players[id]
		var suffix := " (host)" if int(id) == 1 else ""
		if int(id) == NetworkManager.my_id:
			suffix += " (you)"
		var color: Color = Constants.COLORS[clamp(int(entry.get("color", 0)), 0, Constants.COLORS.size() - 1)]
		_list.add_child(UIKit.label("%s%s" % [String(entry.get("name", "Player")), suffix], 18, color))
	if _start_button != null:
		_start_button.visible = NetworkManager.is_host()
		_start_button.disabled = NetworkManager.players.size() < 1
	if _status != null:
		if NetworkManager.is_host():
			_status.text = "Waiting for players. Press START MATCH when ready."
		else:
			_status.text = "Waiting for the host to start the match."

func _on_start() -> void:
	if not NetworkManager.is_host():
		return
	var room := NetworkManager.room
	emit_signal("start_game", {
		"map": room.get("map", "forest"),
		"mode": room.get("mode", "casual"),
		"multiplayer": true,
	})

func _on_leave() -> void:
	NetworkManager.disconnect_all()
	go("main")
