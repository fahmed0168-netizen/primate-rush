extends MenuController
# CREDITS: what the game is built from.

func build() -> void:
	var v := make_panel(620, 8)
	add_title(v, "CREDITS", 36)
	var lines := [
		"PRIMATE RUSH - an original desktop climbing and tag game.",
		"",
		"Engine: Godot 3.5 (GLES2 renderer), GDScript 3.",
		"Design, code, maps, characters and cosmetics: original work made for this project.",
		"Models: built from primitives in code. No third-party models.",
		"Audio: generated for this project. No sampled or licensed recordings.",
		"",
		"PRIMATE RUSH is not affiliated with, endorsed by, or derived from Gorilla Tag.",
		"No Gorilla Tag assets, maps, branding or code are used anywhere in this project.",
		"",
		"Thank you for climbing.",
	]
	for line in lines:
		var l := UIKit.label(line, 16, UIKit.TEXT if line != "" else UIKit.MUTED)
		l.align = Label.ALIGN_CENTER
		v.add_child(l)
	v.add_child(UIKit.spacer(10))
	add_button(v, "BACK", self, "_on_back")

func _on_back() -> void:
	go("main")
