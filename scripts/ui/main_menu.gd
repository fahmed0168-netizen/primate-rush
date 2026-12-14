extends MenuController
# MAIN MENU: every button here starts something real.

func build() -> void:
	var v := make_panel(600, 10)
	add_title(v, "PRIMATE RUSH", 52)
	var sub := UIKit.label("Two hands. No floor is safe.", 18, UIKit.MUTED)
	sub.align = Label.ALIGN_CENTER
	v.add_child(sub)
	v.add_child(UIKit.spacer(10))
	add_button(v, "PLAY", self, "_on_play", true)
	add_button(v, "HOST GAME", self, "_on_host")
	add_button(v, "JOIN GAME", self, "_on_join")
	add_button(v, "PRACTICE", self, "_on_practice")
	add_button(v, "COSMETICS", self, "_on_cosmetics")
	add_button(v, "SETTINGS", self, "_on_settings")
	add_button(v, "CREDITS", self, "_on_credits")
	add_button(v, "QUIT", self, "_on_quit")
	var version := UIKit.label("v1.0  -  Godot 3.5  -  desktop only", 14, UIKit.MUTED)
	version.align = Label.ALIGN_CENTER
	v.add_child(UIKit.spacer(6))
	v.add_child(version)

func _on_play() -> void:
	go("offline")
func _on_host() -> void:
	go("host")
func _on_join() -> void:
	go("join")
func _on_practice() -> void:
	emit_signal("start_game", {"map": Constants.MAP_FOREST, "mode": Constants.MODE_CASUAL, "multiplayer": false})
func _on_cosmetics() -> void:
	go("cosmetics")
func _on_settings() -> void:
	go("settings")
func _on_credits() -> void:
	go("credits")
func _on_quit() -> void:
	NetworkManager.disconnect_all()
	get_tree().quit()
