extends MenuController
# HOST GAME: room name, map, mode, player limit, privacy and port.

var _name_edit: LineEdit
var _map_opt: OptionButton
var _mode_opt: OptionButton
var _max_opt: OptionButton
var _private_cb: CheckBox
var _port_edit: LineEdit
var _error: Label

func build() -> void:
	var v := make_panel(560, 10)
	add_title(v, "HOST GAME", 36)
	_name_edit = UIKit.line_edit("Room name", "%s's room" % Constants.player_name, 300)
	v.add_child(UIKit.row("Room name", _name_edit))

	var maps := [Constants.MAP_FOREST, Constants.MAP_CAVES, Constants.MAP_CITY]
	var map_names := []
	for m in maps:
		map_names.append(Constants.MAP_NAMES[m])
	_map_opt = UIKit.option_button(map_names, maps.find(Constants.last_map))
	v.add_child(UIKit.row("Map", _map_opt))

	var modes := [Constants.MODE_CASUAL, Constants.MODE_INFECTION, Constants.MODE_TAG]
	var mode_names := []
	for m in modes:
		mode_names.append(Constants.MODE_NAMES[m])
	_mode_opt = UIKit.option_button(mode_names, modes.find(Constants.last_mode))
	v.add_child(UIKit.row("Mode", _mode_opt))

	var counts := []
	for i in range(2, Constants.MAX_PLAYERS + 1):
		counts.append(str(i))
	_max_opt = UIKit.option_button(counts, 8)
	v.add_child(UIKit.row("Max players", _max_opt))

	_private_cb = UIKit.check_box("Private room (not listed on LAN browsers)", false)
	v.add_child(_private_cb)

	_port_edit = UIKit.line_edit("Port", str(Constants.DEFAULT_PORT), 160)
	v.add_child(UIKit.row("Port", _port_edit))

	_error = UIKit.label("", 15, UIKit.DANGER)
	v.add_child(_error)

	v.add_child(UIKit.spacer(6))
	add_button(v, "CREATE ROOM", self, "_on_create", true)
	add_button(v, "BACK", self, "_on_back")

func _on_create() -> void:
	var port := int(_port_edit.text)
	if port <= 1024 or port > 65535:
		_error.text = "Pick a port between 1025 and 65535."
		return
	var maps := [Constants.MAP_FOREST, Constants.MAP_CAVES, Constants.MAP_CITY]
	var modes := [Constants.MODE_CASUAL, Constants.MODE_INFECTION, Constants.MODE_TAG]
	var room := {
		"name": Helpers.sanitize_name(_name_edit.text),
		"map": maps[clamp(_map_opt.selected, 0, maps.size() - 1)],
		"mode": modes[clamp(_mode_opt.selected, 0, modes.size() - 1)],
		"max_players": int(_max_opt.selected) + 2,
		"private": _private_cb.pressed,
		"port": port,
	}
	Constants.last_map = room["map"]
	Constants.last_mode = room["mode"]
	SaveManager.save_settings()
	if NetworkManager.host_game(port, room):
		go("lobby")
	else:
		_error.text = NetworkManager.last_error

func _on_back() -> void:
	go("main")
