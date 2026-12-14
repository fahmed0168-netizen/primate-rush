extends Node
# Application root: owns the menu screens and the running match, and moves
# between them. Also relays network-wide "start match" and "return to lobby".

const SCREENS := {
	"main": "res://scenes/ui/MainMenu.tscn",
	"host": "res://scenes/ui/HostMenu.tscn",
	"join": "res://scenes/ui/JoinMenu.tscn",
	"lobby": "res://scenes/ui/Lobby.tscn",
	"settings": "res://scenes/ui/Settings.tscn",
	"cosmetics": "res://scenes/ui/Cosmetics.tscn",
	"credits": "res://scenes/ui/Credits.tscn",
	"offline": "res://scenes/ui/OfflineMenu.tscn",
}
const GAME_SCENE := preload("res://scenes/game/Game.tscn")

var current_screen: Control
var game: Node
var _previous_screen := "main"

func _ready() -> void:
	SaveManager.apply_video_settings()
	AudioManager.apply_volumes()
	AudioManager.play_music_menu()
	NetworkManager.connect("game_event", self, "_on_network_event")
	NetworkManager.connect("connection_succeeded", self, "_on_connected")
	NetworkManager.connect("connection_failed", self, "_on_connection_failed")
	NetworkManager.connect("server_disconnected", self, "_on_server_disconnected")
	show_screen("main")

func show_screen(screen_name: String) -> void:
	if not SCREENS.has(screen_name):
		screen_name = "main"
	_clear_screen()
	var packed: PackedScene = load(SCREENS[screen_name])
	var screen: Control = packed.instance()
	get_node("UI").add_child(screen)
	current_screen = screen
	_previous_screen = screen_name if screen_name != "settings" else _previous_screen
	if screen.has_signal("navigate"):
		screen.connect("navigate", self, "_on_navigate")
	if screen.has_signal("start_game"):
		screen.connect("start_game", self, "_on_start_game")
	if screen.has_signal("back_pressed"):
		screen.connect("back_pressed", self, "_on_back_pressed")
	UIKit.fade_in(screen)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _clear_screen() -> void:
	if current_screen != null and is_instance_valid(current_screen):
		current_screen.queue_free()
		current_screen = null

func _on_navigate(screen_name: String, _args: Dictionary) -> void:
	show_screen(screen_name)

func _on_back_pressed() -> void:
	show_screen(_previous_screen)

func _on_start_game(config: Dictionary) -> void:
	if NetworkManager.is_host():
		NetworkManager.broadcast_event("start_match", config)
	start_match(config)

func start_match(config: Dictionary) -> void:
	_clear_screen()
	if game != null and is_instance_valid(game):
		game.queue_free()
		game = null
	var instance = GAME_SCENE.instance()
	get_node("GameHost").add_child(instance)
	game = instance
	game.connect("exited", self, "_on_game_exited")
	game.start(config)

func _on_game_exited(return_to_lobby: bool) -> void:
	game = null
	if return_to_lobby and NetworkManager.in_session():
		show_screen("lobby")
	else:
		show_screen("main")

func _on_connected() -> void:
	if current_screen != null and current_screen.name == "JoinMenu":
		show_screen("lobby")

func _on_connection_failed(_message: String) -> void:
	pass

func _on_server_disconnected() -> void:
	if game != null and is_instance_valid(game):
		game.queue_free()
		game = null
	show_screen("main")

func _on_network_event(kind: String, payload: Dictionary) -> void:
	match kind:
		"start_match":
			start_match(payload)
		"return_lobby":
			if game != null and is_instance_valid(game):
				game.queue_free()
				game = null
				show_screen("lobby")
