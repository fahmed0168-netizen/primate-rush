extends Control
class_name MenuController
# Base class for every menu screen: dark backdrop, centered panel, title, and a
# signal the Main scene uses to switch screens.

signal navigate(screen, args)
signal start_game(config)

var screen_name := "menu"

func _ready() -> void:
	UIKit.full_rect(self)
	_build_backdrop()
	build()

func build() -> void:
	pass

func _build_backdrop() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.07, 1.0)
	UIKit.full_rect(bg)
	add_child(bg)
	# Subtle diagonal stripes keep the background from looking flat.
	for i in range(14):
		var stripe := ColorRect.new()
		stripe.color = Color(0.09, 0.11, 0.14, 0.35 if i % 2 == 0 else 0.18)
		stripe.rect_position = Vector2(-200 + i * 140, 0)
		stripe.rect_size = Vector2(60, 2000)
		stripe.rect_rotation = 18
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(stripe)

func make_panel(width := 560.0, spacing := 12) -> VBoxContainer:
	var center := UIKit.center_container()
	add_child(center)
	var panel := UIKit.panel()
	panel.rect_min_size = Vector2(width, 0)
	center.add_child(panel)
	var v := UIKit.vbox(spacing)
	panel.add_child(v)
	return v

func add_title(v: VBoxContainer, text: String, size := 44) -> void:
	var t := UIKit.title(text, size)
	v.add_child(t)

func add_button(v: VBoxContainer, text: String, callback: Object, method: String, accent := false, width := 360.0) -> Button:
	var b := UIKit.button(text, Vector2(width, 46), accent)
	b.connect("pressed", callback, method)
	v.add_child(b)
	return b

func go(screen: String, args := {}) -> void:
	emit_signal("navigate", screen, args)
