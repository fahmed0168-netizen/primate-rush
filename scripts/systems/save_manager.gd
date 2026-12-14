extends Node
# Local configuration in user://settings.cfg. Created on first launch, saved on
# change, and recovered from corruption without deleting the user's file.

const CONFIG_PATH := "user://settings.cfg"
const BACKUP_PATH := "user://settings.corrupt.cfg"

var _config := ConfigFile.new()
var _loaded := false

func _ready() -> void:
	load_settings()

func load_settings() -> void:
	var err := _config.load(CONFIG_PATH)
	if err != OK:
		if err == ERR_FILE_CORRUPT or err == ERR_PARSE_ERROR:
			_quarantine_corrupt_file()
		_config = ConfigFile.new()
		apply_defaults()
		save_settings()
		_loaded = true
		return
	read_into_constants()
	_loaded = true

func _quarantine_corrupt_file() -> void:
	var f := File.new()
	if f.file_exists(CONFIG_PATH):
		var copy := File.new()
		if copy.open(BACKUP_PATH, File.WRITE) == OK:
			if f.open(CONFIG_PATH, File.READ) == OK:
				copy.store_string(f.get_as_text())
				f.close()
			copy.close()
		push_warning("PRIMATE RUSH: settings.cfg was corrupt; a copy was kept at " + BACKUP_PATH)

func apply_defaults() -> void:
	_config.set_value("player", "name", "Player")
	_config.set_value("player", "color", Constants.DEFAULT_PLAYER_COLOR)
	_config.set_value("player", "cosmetics", {})
	_config.set_value("settings", "mouse_sensitivity", Constants.MOUSE_SENSITIVITY)
	_config.set_value("settings", "smooth_camera", false)
	_config.set_value("settings", "graphics_quality", "Low")
	_config.set_value("settings", "shadow_level", "Low")
	_config.set_value("settings", "view_distance", "Medium")
	_config.set_value("settings", "resolution_index", 2)
	_config.set_value("settings", "display_mode", "Windowed")
	_config.set_value("settings", "vsync", true)
	_config.set_value("settings", "fps_limit", 60)
	_config.set_value("audio", "master", 0.9)
	_config.set_value("audio", "music", 0.6)
	_config.set_value("audio", "sfx", 0.9)
	_config.set_value("audio", "environment", 0.7)
	_config.set_value("game", "last_map", Constants.MAP_FOREST)
	_config.set_value("game", "last_mode", Constants.MODE_CASUAL)
	read_into_constants()

func read_into_constants() -> void:
	Constants.player_name = String(_config.get_value("player", "name", "Player"))
	Constants.player_color = int(_config.get_value("player", "color", 0))
	Constants.mouse_sensitivity = float(_config.get_value("settings", "mouse_sensitivity", Constants.MOUSE_SENSITIVITY))
	Constants.smooth_camera = bool(_config.get_value("settings", "smooth_camera", false))
	Constants.graphics_quality = String(_config.get_value("settings", "graphics_quality", "Low"))
	Constants.shadow_level = String(_config.get_value("settings", "shadow_level", "Low"))
	Constants.view_distance = String(_config.get_value("settings", "view_distance", "Medium"))
	Constants.resolution_index = int(_config.get_value("settings", "resolution_index", 2))
	Constants.display_mode = String(_config.get_value("settings", "display_mode", "Windowed"))
	Constants.vsync = bool(_config.get_value("settings", "vsync", true))
	Constants.fps_limit = int(_config.get_value("settings", "fps_limit", 60))
	Constants.audio_volume = {
		"Master": float(_config.get_value("audio", "master", 0.9)),
		"Music": float(_config.get_value("audio", "music", 0.6)),
		"SFX": float(_config.get_value("audio", "sfx", 0.9)),
		"Environment": float(_config.get_value("audio", "environment", 0.7)),
	}
	Constants.last_map = String(_config.get_value("game", "last_map", Constants.MAP_FOREST))
	Constants.last_mode = String(_config.get_value("game", "last_mode", Constants.MODE_CASUAL))
	if Constants.player_color < 0 or Constants.player_color >= Constants.COLORS.size():
		Constants.player_color = 0
	if Constants.resolution_index < 0 or Constants.resolution_index >= Constants.RESOLUTIONS.size():
		Constants.resolution_index = 2

func save_settings() -> void:
	_config.set_value("player", "name", Constants.player_name)
	_config.set_value("player", "color", Constants.player_color)
	_config.set_value("settings", "mouse_sensitivity", Constants.mouse_sensitivity)
	_config.set_value("settings", "smooth_camera", Constants.smooth_camera)
	_config.set_value("settings", "graphics_quality", Constants.graphics_quality)
	_config.set_value("settings", "shadow_level", Constants.shadow_level)
	_config.set_value("settings", "view_distance", Constants.view_distance)
	_config.set_value("settings", "resolution_index", Constants.resolution_index)
	_config.set_value("settings", "display_mode", Constants.display_mode)
	_config.set_value("settings", "vsync", Constants.vsync)
	_config.set_value("settings", "fps_limit", Constants.fps_limit)
	_config.set_value("audio", "master", Constants.audio_volume["Master"])
	_config.set_value("audio", "music", Constants.audio_volume["Music"])
	_config.set_value("audio", "sfx", Constants.audio_volume["SFX"])
	_config.set_value("audio", "environment", Constants.audio_volume["Environment"])
	_config.set_value("game", "last_map", Constants.last_map)
	_config.set_value("game", "last_mode", Constants.last_mode)
	var err := _config.save(CONFIG_PATH)
	if err != OK:
		push_warning("PRIMATE RUSH: could not save settings (" + str(err) + ")")

func get_cosmetics() -> Dictionary:
	return _config.get_value("player", "cosmetics", {})

func set_cosmetics(data: Dictionary) -> void:
	_config.set_value("player", "cosmetics", data)
	save_settings()

func apply_video_settings() -> void:
	var res: Vector2 = Constants.RESOLUTIONS[Constants.resolution_index]
	OS.set_use_vsync(Constants.vsync)
	match Constants.display_mode:
		"Borderless":
			OS.window_borderless = true
			OS.window_fullscreen = false
			OS.window_size = res
		"Fullscreen":
			OS.window_borderless = false
			OS.window_fullscreen = true
		_:
			OS.window_borderless = false
			OS.window_fullscreen = false
			OS.window_size = res
	if Constants.fps_limit > 0:
		Engine.target_fps = Constants.fps_limit
	else:
		Engine.target_fps = 0
