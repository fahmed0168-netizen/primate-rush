extends KinematicBody
class_name PlayerController
# Local player: two hand controllers drive a physical body. No ordinary FPS
# movement: the body is pulled and pushed by planted hands.

signal respawned
signal infected_changed(is_infected)
signal jump_performed

var player_id := 0
var player_name := "Player"
var color_index := 0
var is_local := true
var is_infected := false
var velocity := Vector3.ZERO
var crouching := false
var spawn_points: Array = []
var camera_controller: CameraController
var animation_controller: Spatial
var left_hand: HandController
var right_hand: HandController
var head: Spatial
var camera: Camera
var capsule: CollisionShape
var performance_stats := {}

var _jump_lock := 0.0
var _respawn_lock := 0.0
var _standing_height := Constants.PLAYER_HEIGHT
var _current_height := Constants.PLAYER_HEIGHT
var _space_state: PhysicsDirectSpaceState
var _gravity_enabled := true
var _input_enabled := true

func _ready() -> void:
	add_to_group("players")
	capsule = get_node_or_null("CollisionShape")
	head = get_node_or_null("Head")
	animation_controller = get_node_or_null("Arms")
	if head != null:
		camera = head.get_node_or_null("Camera")
		camera_controller = head as CameraController
		if camera_controller != null:
			camera_controller.setup(self, camera)
	left_hand = get_node_or_null("Arms/LeftHand")
	right_hand = get_node_or_null("Arms/RightHand")
	if left_hand != null:
		left_hand.setup("left", get_node("Arms/LeftShoulder"), head, self)
		left_hand.is_local = is_local
		left_hand.connect("hand_contact", self, "_on_hand_contact")
	if right_hand != null:
		right_hand.setup("right", get_node("Arms/RightShoulder"), head, self)
		right_hand.is_local = is_local
		right_hand.connect("hand_contact", self, "_on_hand_contact")
	if animation_controller != null and animation_controller.has_method("setup"):
		animation_controller.setup(self, left_hand, right_hand, head)
	apply_color()

func _on_hand_contact(surface: String, pos: Vector3, strength: float) -> void:
	if is_local:
		AudioManager.play_hand_contact(surface, pos, strength)

func _unhandled_input(event: InputEvent) -> void:
	if not is_local or not _input_enabled:
		return
	if event.is_action_pressed("respawn"):
		respawn()

func _physics_process(delta: float) -> void:
	if not is_local:
		return
	_jump_lock = max(0.0, _jump_lock - delta)
	_respawn_lock = max(0.0, _respawn_lock - delta)
	var yaw := 0.0
	if camera_controller != null:
		yaw = camera_controller.take_yaw_delta()
	if left_hand != null:
		left_hand.tick(delta, yaw)
	if right_hand != null:
		right_hand.tick(delta, yaw)
	_update_crouch(delta)
	_update_movement(delta)
	_check_bounds()

func _update_movement(delta: float) -> void:
	var planted := false
	var pull := Vector3.ZERO
	var push := Vector3.ZERO
	if left_hand != null:
		planted = planted or left_hand.is_planted()
		pull += left_hand.get_pull()
		push += left_hand.get_push()
	if right_hand != null:
		planted = planted or right_hand.is_planted()
		pull += right_hand.get_pull()
		push += right_hand.get_push()

	if _gravity_enabled:
		var gravity_scale := 0.35 if planted else 1.0
		velocity.y -= Constants.GRAVITY * gravity_scale * delta

	if planted:
		velocity.x = lerp(velocity.x, pull.x, Constants.HAND_PULL_INFLUENCE)
		velocity.z = lerp(velocity.z, pull.z, Constants.HAND_PULL_INFLUENCE)
		velocity.y = lerp(velocity.y, pull.y, Constants.HAND_PULL_INFLUENCE * 0.9)
		velocity += push * delta * 9.0
	else:
		velocity.x = lerp(velocity.x, pull.x, 0.12)
		velocity.z = lerp(velocity.z, pull.z, 0.12)
		if is_on_floor():
			var damp := clamp(Constants.MOVEMENT_DAMPING * delta * 6.0, 0.0, 1.0)
			velocity.x = lerp(velocity.x, 0.0, damp)
			velocity.z = lerp(velocity.z, 0.0, damp)

	if _input_enabled and Input.is_action_just_pressed("jump"):
		_try_jump()

	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	if horizontal.length() > Constants.MAX_SPEED:
		horizontal = horizontal.normalized() * Constants.MAX_SPEED
		velocity.x = horizontal.x
		velocity.z = horizontal.z
	velocity.y = clamp(velocity.y, -Constants.MAX_SPEED * 2.5, Constants.MAX_UPWARD_SPEED)

	var snap := Vector3.DOWN * 0.35 if (is_on_floor() and not planted) else Vector3.ZERO
	velocity = move_and_slide_with_snap(velocity, snap, Vector3.UP, true, 4, deg2rad(50), false)

func _try_jump() -> void:
	if _jump_lock > 0.0:
		return
	var grounded := is_on_floor()
	var contact := false
	if left_hand != null and left_hand.has_jump_contact():
		contact = true
	if right_hand != null and right_hand.has_jump_contact():
		contact = true
	if not grounded and not contact:
		return
	var keep_horizontal := Vector3(velocity.x, 0.0, velocity.z)
	velocity.y = Constants.JUMP_VELOCITY
	velocity.x = keep_horizontal.x
	velocity.z = keep_horizontal.z
	_jump_lock = Constants.JUMP_CONTACT_COOLDOWN
	AudioManager.play_limited("jump", 0.1, -6.0, rand_range(0.95, 1.05))
	emit_signal("jump_performed")

func _update_crouch(delta: float) -> void:
	if not _input_enabled:
		return
	var want_crouch := Input.is_action_pressed("crouch")
	if want_crouch and not crouching:
		crouching = true
	elif not want_crouch and crouching:
		# Only stand up when there is room above the head.
		var space := get_world().direct_space_state
		if not HandPhysics.ceiling_above(space, global_transform.origin + Vector3.UP * 0.4, Constants.PLAYER_HEIGHT - 0.4, Constants.LAYER_WORLD, [get_rid()]):
			crouching = false
	var target_height := Constants.CROUCH_HEIGHT if crouching else _standing_height
	_current_height = lerp(_current_height, target_height, clamp(delta * 12.0, 0.0, 1.0))
	if capsule != null and capsule.shape is CylinderShape:
		var shape: CylinderShape = capsule.shape
		shape.height = _current_height
		capsule.translation.y = _current_height * 0.5
	var cam_height := Constants.CROUCH_CAMERA_HEIGHT if crouching else Constants.PLAYER_CAMERA_HEIGHT
	if head != null:
		head.translation.y = lerp(head.translation.y, cam_height, clamp(delta * 12.0, 0.0, 1.0))

func _check_bounds() -> void:
	if global_transform.origin.y < Constants.FALL_RESPAWN_Y and _respawn_lock <= 0.0:
		respawn()

func respawn() -> void:
	_respawn_lock = 0.5
	velocity = Vector3.ZERO
	if left_hand != null:
		left_hand.force_release()
	if right_hand != null:
		right_hand.force_release()
	if spawn_points.size() > 0:
		var p: Vector3 = spawn_points[randi() % spawn_points.size()]
		global_transform.origin = p + Vector3.UP * 0.2
	else:
		global_transform.origin = Vector3(0, 3, 0)
	if camera_controller != null:
		camera_controller.set_pitch(0.0)
	AudioManager.play_limited("respawn", 0.2, -8.0)
	emit_signal("respawned")

func apply_color() -> void:
	if animation_controller != null and animation_controller.has_method("set_body_color"):
		animation_controller.set_body_color(Constants.COLORS[clamp(color_index, 0, Constants.COLORS.size() - 1)], is_infected)

func set_infected(value: bool) -> void:
	if is_infected == value:
		return
	is_infected = value
	apply_color()
	if animation_controller != null and animation_controller.has_method("set_infected"):
		animation_controller.set_infected(value)
	emit_signal("infected_changed", value)

func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled
	if animation_controller != null:
		animation_controller.visible = enabled
	if camera_controller != null:
		camera_controller.enabled = enabled
	if enabled and is_local:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func set_gravity_enabled(enabled: bool) -> void:
	_gravity_enabled = enabled

func snap_hands() -> void:
	if left_hand != null:
		left_hand.reset_to_rest()
	if right_hand != null:
		right_hand.reset_to_rest()

func get_camera() -> Camera:
	return camera

func get_hand_state_names() -> Dictionary:
	return {
		"left": left_hand.get_state_name() if left_hand != null else "free",
		"right": right_hand.get_state_name() if right_hand != null else "free",
	}
