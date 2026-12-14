extends Reference
class_name UIKit
# Shared UI styling so every screen looks like the same game. Buttons get hover
# and press animation plus sound; panels and labels share one palette.

const BG := Color(0.06, 0.07, 0.09)
const PANEL := Color(0.11, 0.13, 0.16, 0.94)
const PANEL_LIGHT := Color(0.16, 0.19, 0.23, 0.96)
const ACCENT := Color(0.95, 0.62, 0.25)
const ACCENT_DIM := Color(0.62, 0.40, 0.16)
const TEXT := Color(0.93, 0.95, 0.97)
const MUTED := Color(0.62, 0.66, 0.71)
const DANGER := Color(0.90, 0.35, 0.32)

static func style_box(color: Color, radius := 6, border_width := 0, border_color := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border_width)
	sb.border_color = border_color
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

static func label(text: String, size := 18, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_color_override("font_color", color)
	l.add_font_override("font", Helpers.get_font(size))
	return l

static func title(text: String, size := 46) -> Label:
	var l := label(text, size, TEXT)
	l.add_color_override("font_color", ACCENT)
	l.align = Label.ALIGN_CENTER
	return l

static func button(text: String, min_size := Vector2(280, 46), accent := false) -> Button:
	var b := Button.new()
	b.set_script(load("res://scripts/ui/ui_button.gd"))
	b.text = text
	b.rect_min_size = min_size
	b.focus_mode = Control.FOCUS_ALL
	var base := ACCENT_DIM if accent else PANEL_LIGHT
	b.add_stylebox_override("normal", style_box(base, 6, 1, Color(1, 1, 1, 0.08)))
	b.add_stylebox_override("hover", style_box(base.lightened(0.18), 6, 2, ACCENT))
	b.add_stylebox_override("pressed", style_box(base.darkened(0.25), 6, 2, ACCENT))
	b.add_stylebox_override("focus", style_box(base.lightened(0.10), 6, 2, ACCENT))
	b.add_stylebox_override("disabled", style_box(Color(0.15, 0.16, 0.18), 6))
	b.add_color_override("font_color", TEXT)
	b.add_color_override("font_color_hover", Color(1, 1, 1))
	b.add_font_override("font", Helpers.get_font(18))
	return b

static func panel(color := PANEL) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_stylebox_override("panel", style_box(color, 8, 1, Color(1, 1, 1, 0.06)))
	return p

static func vbox(spacing := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_constant_override("separation", spacing)
	return v

static func hbox(spacing := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_constant_override("separation", spacing)
	return h

static func full_rect(c: Control) -> void:
	c.anchor_left = 0.0
	c.anchor_top = 0.0
	c.anchor_right = 1.0
	c.anchor_bottom = 1.0
	c.margin_left = 0
	c.margin_top = 0
	c.margin_right = 0
	c.margin_bottom = 0

static func center_container() -> CenterContainer:
	var c := CenterContainer.new()
	full_rect(c)
	return c

static func line_edit(placeholder: String, text := "", min_width := 280.0) -> LineEdit:
	var le := LineEdit.new()
	le.placeholder_text = placeholder
	le.text = text
	le.rect_min_size = Vector2(min_width, 38)
	le.add_stylebox_override("normal", style_box(Color(0.08, 0.09, 0.11), 4, 1, Color(1, 1, 1, 0.10)))
	le.add_stylebox_override("focus", style_box(Color(0.10, 0.12, 0.15), 4, 2, ACCENT))
	le.add_color_override("font_color", TEXT)
	le.add_font_override("font", Helpers.get_font(18))
	return le

static func option_button(items: Array, selected := 0, min_width := 220.0) -> OptionButton:
	var ob := OptionButton.new()
	for i in range(items.size()):
		ob.add_item(String(items[i]), i)
	ob.selected = clamp(selected, 0, max(0, items.size() - 1))
	ob.rect_min_size = Vector2(min_width, 38)
	ob.add_stylebox_override("normal", style_box(Color(0.08, 0.09, 0.11), 4, 1, Color(1, 1, 1, 0.10)))
	ob.add_stylebox_override("hover", style_box(Color(0.12, 0.14, 0.17), 4, 1, ACCENT))
	ob.add_stylebox_override("pressed", style_box(Color(0.10, 0.12, 0.15), 4, 1, ACCENT))
	ob.add_color_override("font_color", TEXT)
	ob.add_font_override("font", Helpers.get_font(18))
	return ob

static func slider(min_value: float, max_value: float, step: float, value: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_value
	s.max_value = max_value
	s.step = step
	s.value = value
	s.rect_min_size = Vector2(240, 26)
	return s

static func check_box(text: String, pressed := false) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.pressed = pressed
	c.add_color_override("font_color", TEXT)
	c.add_font_override("font", Helpers.get_font(18))
	return c

static func row(label_text: String, control: Control, width := 320.0) -> HBoxContainer:
	var h := hbox(12)
	var l := label(label_text, 17, MUTED)
	l.rect_min_size = Vector2(width, 0)
	h.add_child(l)
	h.add_child(control)
	return h

static func spacer(height := 12.0) -> Control:
	var c := Control.new()
	c.rect_min_size = Vector2(0, height)
	return c

static func fade_in(node: CanvasItem, duration := 0.18) -> void:
	node.modulate = Color(1, 1, 1, 0)
	var t := node.create_tween()
	t.tween_property(node, "modulate", Color(1, 1, 1, 1), duration)
