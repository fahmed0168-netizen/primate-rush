extends Spatial
class_name CameraController
# First person look. Mouse X turns the body, mouse Y pitches the head.
# Vertical rotation is clamped to +/- 85 degrees and never touches physics.

var player: KinematicBody
var camera: Camera
var yaw_delta := 0.0
var enabled := true
var sensitivity := Constants.MOUSE_SENSITIVITY
var smooth := false
var _target_pitch := 0.0
var _target_yaw := 0.0
var _captured := false

func setup(body: KinematicBody, cam: Camera) -> void:
	player = body
	camera = cam
	sensitivity = Constants.mouse_sensitivity
	smooth = Constants.smooth_camera

func capture_mouse(capture: bool) -> void:
	_captured = capture
	if capture:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _input(event: InputEvent) -> void:
	if not enabled or player == null:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var mx: float = event.relative.x
		var my: float = event.relative.y
		var yaw_change := -mx * sensitivity
		yaw_delta += yaw_change
		_target_yaw += yaw_change
		_target_pitch -= my * sensitivity
		var limit := deg2rad(Constants.PITCH_LIMIT_DEG)
		_target_pitch = clamp(_target_pitch, -limit, limit)
		if not smooth:
			_apply(yaw_change, _target_pitch)

func _apply(yaw_change: float, pitch: float) -> void:
	player.rotate_y(yaw_change)
	rotation.x = pitch

func _process(delta: float) -> void:
	if not enabled or player == null:
		return
	if smooth:
		var current_pitch := rotation.x
		var new_pitch: float = lerp(current_pitch, _target_pitch, clamp(Constants.CAMERA_SMOOTHING * delta, 0.0, 1.0))
		rotation.x = new_pitch
		var yaw_error := _target_yaw
		if abs(yaw_error) > 0.0001:
			player.rotate_y(yaw_error)
			yaw_delta += yaw_error
			_target_yaw = 0.0

func set_pitch(radians: float) -> void:
	var limit := deg2rad(Constants.PITCH_LIMIT_DEG)
	_target_pitch = clamp(radians, -limit, limit)
	rotation.x = _target_pitch

func get_pitch() -> float:
	return rotation.x

func take_yaw_delta() -> float:
	var d := yaw_delta
	yaw_delta = 0.0
	return d
