extends MenuController
# PLAY: choose map and mode for an offline match.

var _map_opt: OptionButton
var _mode_opt: OptionButton

func build() -> void:
	var v := make_panel(520, 12)
	add_title(v, "OFFLINE PLAY", 36)
	var maps := [Constants.MAP_FOREST, Constants.MAP_CAVES, Constants.MAP_CITY]
	var map_names := []
	for m in maps:
		map_names.append(Constants.MAP_NAMES[m])
	_map_opt = UIKit.option_button(map_names, maps.find(Constants.last_map), 260)
	v.add_child(UIKit.row("Map", _map_opt))
	var modes := [Constants.MODE_CASUAL, Constants.MODE_INFECTION, Constants.MODE_TAG]
	var mode_names := []
	for m in modes:
		mode_names.append(Constants.MODE_NAMES[m])
	_mode_opt = UIKit.option_button(mode_names, modes.find(Constants.last_mode), 260)
	v.add_child(UIKit.row("Mode", _mode_opt))
	v.add_child(UIKit.spacer(8))
	add_button(v, "START", self, "_on_start", true)
	add_button(v, "BACK", self, "_on_back")

func _on_start() -> void:
	var maps := [Constants.MAP_FOREST, Constants.MAP_CAVES, Constants.MAP_CITY]
	var modes := [Constants.MODE_CASUAL, Constants.MODE_INFECTION, Constants.MODE_TAG]
	var map_id: String = maps[clamp(_map_opt.selected, 0, maps.size() - 1)]
	var mode_id: String = modes[clamp(_mode_opt.selected, 0, modes.size() - 1)]
	Constants.last_map = map_id
	Constants.last_mode = mode_id
	SaveManager.save_settings()
	emit_signal("start_game", {"map": map_id, "mode": mode_id, "multiplayer": false})

func _on_back() -> void:
	go("main")
