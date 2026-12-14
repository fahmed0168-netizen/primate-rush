extends Control
# Pause overlay. In multiplayer it pauses only the local player: the server and
# the other players keep running.

signal resume_pressed
signal settings_pressed
signal lobby_pressed
signal disconnect_pressed
signal quit_pressed

var _settings: Control

func _ready() -> void:
	pause_mode = PAUSE_MODE_PROCESS
	UIKit.full_rect(self)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.04, 0.78)
	UIKit.full_rect(dim)
	add_child(dim)
	var center := UIKit.center_container()
	add_child(center)
	var panel := UIKit.panel()
	center.add_child(panel)
	var v := UIKit.vbox(10)
	panel.add_child(v)
	v.add_child(UIKit.title("PAUSED", 36))
	var b1 := UIKit.button("RESUME", Vector2(320, 46), true)
	b1.connect("pressed", self, "_emit", ["resume_pressed"])
	v.add_child(b1)
	var b2 := UIKit.button("SETTINGS", Vector2(320, 46))
	b2.connect("pressed", self, "_emit", ["settings_pressed"])
	v.add_child(b2)
	var b3 := UIKit.button("RETURN TO LOBBY", Vector2(320, 46))
	b3.connect("pressed", self, "_emit", ["lobby_pressed"])
	v.add_child(b3)
	var b4 := UIKit.button("DISCONNECT", Vector2(320, 46))
	b4.connect("pressed", self, "_emit", ["disconnect_pressed"])
	v.add_child(b4)
	var b5 := UIKit.button("QUIT TO DESKTOP", Vector2(320, 46))
	b5.connect("pressed", self, "_emit", ["quit_pressed"])
	v.add_child(b5)
	var hint := UIKit.label("Esc resumes", 14, UIKit.MUTED)
	hint.align = Label.ALIGN_CENTER
	v.add_child(hint)
	_settings = load("res://scenes/ui/Settings.tscn").instance()
	_settings.visible = false
	add_child(_settings)
	_settings.connect("back_pressed", self, "_close_settings")

func _emit(signal_name: String) -> void:
	emit_signal(signal_name)

func _close_settings() -> void:
	if _settings != null:
		_settings.visible = false

func _on_settings_requested() -> void:
	if _settings != null:
		_settings.visible = true
