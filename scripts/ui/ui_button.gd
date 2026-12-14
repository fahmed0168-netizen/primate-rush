extends Button
# Menu button with hover / press animation. Scales gently and plays UI sounds.

var _hover_scale := 1.035
var _press_scale := 0.975
var _tween: SceneTreeTween

func _ready() -> void:
	rect_pivot_offset = rect_size * 0.5
	connect("mouse_entered", self, "_on_enter")
	connect("mouse_exited", self, "_on_exit")
	connect("button_down", self, "_on_down")
	connect("button_up", self, "_on_up")
	connect("resized", self, "_on_resized")

func _on_resized() -> void:
	rect_pivot_offset = rect_size * 0.5

func _on_enter() -> void:
	AudioManager.play("ui_hover", -16.0)
	_scale_to(Vector2(_hover_scale, _hover_scale), 0.08)

func _on_exit() -> void:
	_scale_to(Vector2.ONE, 0.10)

func _on_down() -> void:
	_scale_to(Vector2(_press_scale, _press_scale), 0.05)

func _on_up() -> void:
	AudioManager.play("ui_click", -8.0)
	_scale_to(Vector2(_hover_scale, _hover_scale), 0.06)

func _scale_to(target: Vector2, duration: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "rect_scale", target, duration)
