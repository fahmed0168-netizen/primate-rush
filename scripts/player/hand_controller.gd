extends Spatial
class_name HandController
# One independently controlled hand. Owns its target, its state machine, its
# grip, its surface contact and the pull/push it contributes to the body.

enum State { FREE, REACHING, CONTACT, PLANTED, RELEASING }

signal state_changed(new_state)
signal hand_contact(surface, world_pos, strength)

const REST_OFFSET := {
	"left": Vector3(-0.04, 0.30, -0.52),
	"right": Vector3(0.04, 0.30, -0.52),
}

var side := "left"
var is_local := true
var active := true
var shoulder: Spatial
var head: Spatial
var body: Node

var state: int = State.FREE
var grip_held := false
var offset := Vector3()
var target_world := Vector3()
var hand_world := Vector3()
var anchor := Vector3()
var anchor_normal := Vector3.UP
var anchor_surface := "stone"
var pull_velocity := Vector3()
var push_velocity := Vector3()
var move_dir := Vector3()
var replant_cooldown := 0.0
var release_timer := 0.0
var floor_contact := false
var last_contact_strength := 0.0
var visual: Spatial

var _actions := {}
var _prev_grip := false
var _probe_mask := 1
var _init_done := false

func setup(hand_side: String, shoulder_node: Spatial, head_node: Spatial, body_node: Node) -> void:
	side = hand_side
	shoulder = shoulder_node
	head = head_node
	body = body_node
	_actions = {
		"forward": "hand_l_forward" if side == "left" else "hand_r_forward",
		"back": "hand_l_back" if side == "left" else "hand_r_back",
		"left": "hand_l_left" if side == "left" else "hand_r_left",
		"right": "hand_l_right" if side == "left" else "hand_r_right",
		"up": "hand_l_up" if side == "left" else "hand_r_up",
		"down": "hand_l_down" if side == "left" else "hand_r_down",
		"grip": "hand_l_grip" if side == "left" else "hand_r_grip",
	}
	offset = REST_OFFSET.get(side, Vector3(0, -0.3, -0.55))
	_init_done = true
	reset_to_rest()

func reset_to_rest() -> void:
	offset = REST_OFFSET.get(side, Vector3(0, -0.3, -0.55))
	state = State.FREE
	grip_held = false
	floor_contact = false
	pull_velocity = Vector3()
	push_velocity = Vector3()
	if shoulder != null:
		hand_world = shoulder.global_transform.origin + offset
		target_world = hand_world
		if is_inside_tree():
			global_transform.origin = hand_world
	if visual != null:
		visual.visible = true

func _space() -> PhysicsDirectSpaceState:
	if body == null or not body.is_inside_tree():
		return null
	return body.get_world().direct_space_state

func _exclude() -> Array:
	if body != null and body.has_method("get_rid"):
		return [body.get_rid()]
	return []

func tick(delta: float, yaw_delta: float) -> void:
	if not _init_done or not active:
		return
	if shoulder == null:
		return
	replant_cooldown = max(0.0, replant_cooldown - delta)
	if abs(yaw_delta) > 0.00001:
		offset = offset.rotated(Vector3.UP, yaw_delta)
	if is_local:
		_read_input(delta)
	else:
		move_dir = Vector3.ZERO
	target_world = shoulder.global_transform.origin + offset
	if is_local:
		_update_grip(delta)
	_update_visual(delta)

func _read_input(delta: float) -> void:
	var ix: float = Input.get_action_strength(_actions["right"]) - Input.get_action_strength(_actions["left"])
	var iy: float = Input.get_action_strength(_actions["up"]) - Input.get_action_strength(_actions["down"])
	var iz: float = Input.get_action_strength(_actions["forward"]) - Input.get_action_strength(_actions["back"])
	var basis := head.global_transform.basis
	var fwd := -basis.z
	fwd.y = 0.0
	var right := basis.x
	right.y = 0.0
	if fwd.length() < 0.001:
		fwd = Vector3.FORWARD
	if right.length() < 0.001:
		right = Vector3.RIGHT
	move_dir = (fwd.normalized() * iz + right.normalized() * ix + Vector3.UP * iy)
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()
	offset += move_dir * Constants.HAND_MOVE_SPEED * delta
	var l := offset.length()
	if l > Constants.ARM_MAX_REACH:
		offset = offset.normalized() * Constants.ARM_MAX_REACH
	elif l < Constants.ARM_MIN_REACH:
		if l < 0.001:
			offset = REST_OFFSET.get(side, Vector3(0, -0.3, -0.55))
		else:
			offset = offset.normalized() * Constants.ARM_MIN_REACH

func _update_grip(delta: float) -> void:
	grip_held = Input.is_action_pressed(_actions["grip"])
	var just_pressed := grip_held and not _prev_grip
	_prev_grip = grip_held
	pull_velocity = Vector3.ZERO
	push_velocity = Vector3.ZERO
	floor_contact = false

	if grip_held:
		if state != State.PLANTED:
			_try_plant(just_pressed)
		if state == State.PLANTED:
			_apply_planted_physics()
			_check_reach_limit()
	else:
		if state == State.PLANTED:
			_release()
			return
		if state == State.CONTACT:
			# Touching without gripping is not a grip: drop the contact and let
			# the hand follow its target again. Do not rewrite the offset here.
			_set_state(State.FREE)
		# Free hand: light air steering and surface contact detection.
		var hit := HandPhysics.probe_surface(_space(), shoulder.global_transform.origin, target_world, Constants.HAND_RADIUS, _probe_mask, _exclude())
		if hit.size() > 0:
			_set_state(State.CONTACT)
			anchor_normal = hit["normal"]
			anchor_surface = hit["surface"]
			hand_world = hit["position"] + hit["normal"] * Constants.HAND_RADIUS
			floor_contact = hit["normal"].dot(Vector3.UP) > 0.5 and hand_world.y < body.global_transform.origin.y + 0.6
		else:
			if state != State.RELEASING:
				_set_state(State.REACHING if move_dir.length() > 0.05 else State.FREE)
			hand_world = target_world
		pull_velocity = move_dir * Constants.HAND_MOVE_SPEED * Constants.AIR_STEERING

func _try_plant(from_press: bool) -> void:
	var hit := HandPhysics.probe_surface(_space(), shoulder.global_transform.origin, target_world, Constants.HAND_RADIUS, _probe_mask, _exclude())
	if hit.size() == 0:
		_set_state(State.REACHING)
		return
	anchor = hit["position"] + hit["normal"] * Constants.HAND_RADIUS
	anchor_normal = hit["normal"]
	anchor_surface = hit["surface"]
	hand_world = anchor
	_set_state(State.PLANTED)
	last_contact_strength = 0.5 if from_press else 0.35
	emit_signal("hand_contact", anchor_surface, anchor, last_contact_strength)

func _apply_planted_physics() -> void:
	var n := anchor_normal
	var into := move_dir.dot(n)
	var tangent := move_dir - n * into
	# Body moves opposite to the hand's tangential stroke: this is the pull.
	pull_velocity = -tangent * Constants.HAND_MOVE_SPEED
	# Pushing into a surface pushes the body away from it; pulling the hand off
	# the surface drags the body toward it.
	if into < -0.05:
		push_velocity = n * (-into) * Constants.HAND_MOVE_SPEED * Constants.WALL_PUSH_GAIN
		last_contact_strength = clamp(-into, 0.0, 1.0)
	elif into > 0.05:
		pull_velocity += -n * into * Constants.HAND_MOVE_SPEED

func _check_reach_limit() -> void:
	var shoulder_pos := shoulder.global_transform.origin
	var dist := shoulder_pos.distance_to(anchor)
	if dist <= Constants.ARM_MAX_REACH:
		return
	# Arm fully extended: slip off, or take a fresh hold so keyboard climbing
	# keeps flowing instead of needing a release-and-grip every stroke.
	if grip_held and replant_cooldown <= 0.0:
		_replant(shoulder_pos)
	else:
		_release()

func _replant(shoulder_pos: Vector3) -> void:
	var dir := (anchor - shoulder_pos).normalized()
	if dir.length() < 0.01:
		dir = -head.global_transform.basis.z
	var probe_to := shoulder_pos + dir * Constants.ARM_MAX_REACH * 0.92
	var hit := HandPhysics.probe_surface(_space(), shoulder_pos, probe_to, Constants.HAND_RADIUS, _probe_mask, _exclude())
	replant_cooldown = Constants.GRIP_REPLANT_COOLDOWN
	if hit.size() == 0:
		_release()
		return
	anchor = hit["position"] + hit["normal"] * Constants.HAND_RADIUS
	anchor_normal = hit["normal"]
	anchor_surface = hit["surface"]
	hand_world = anchor
	offset = (anchor - shoulder_pos)
	if offset.length() > Constants.ARM_MAX_REACH:
		offset = offset.normalized() * Constants.ARM_MAX_REACH
	emit_signal("hand_contact", anchor_surface, anchor, 0.3)

func _release() -> void:
	if state == State.PLANTED or state == State.CONTACT:
		AudioManager.play_limited("hand_release", 0.09, -12.0, rand_range(0.95, 1.05))
	_set_state(State.RELEASING)
	release_timer = 0.09
	pull_velocity = Vector3.ZERO
	push_velocity = Vector3.ZERO
	# The hand keeps its world position and lerps back to the target on its own;
	# the offset (the input-controlled hand position) is left untouched.

func _update_visual(delta: float) -> void:
	if state == State.RELEASING:
		release_timer -= delta
		if release_timer <= 0.0:
			_set_state(State.FREE)
	if state == State.PLANTED:
		hand_world = hand_world.linear_interpolate(anchor, clamp(delta * 24.0, 0.0, 1.0))
	else:
		hand_world = hand_world.linear_interpolate(target_world, clamp(delta * Constants.HAND_SMOOTHING, 0.0, 1.0))
	if is_inside_tree():
		global_transform.origin = hand_world

func _set_state(s: int) -> void:
	if state == s:
		return
	state = s
	emit_signal("state_changed", s)

func is_planted() -> bool:
	return state == State.PLANTED

func get_state_name() -> String:
	match state:
		State.PLANTED:
			return "planted"
		State.CONTACT:
			return "contact"
		State.REACHING:
			return "reaching"
		State.RELEASING:
			return "releasing"
		_:
			return "free"

func get_hand_world_position() -> Vector3:
	return hand_world

func get_pull() -> Vector3:
	return pull_velocity

func get_push() -> Vector3:
	return push_velocity

func has_jump_contact() -> bool:
	return state == State.PLANTED or state == State.CONTACT or floor_contact

func force_release() -> void:
	grip_held = false
	_prev_grip = false
	state = State.FREE
	reset_to_rest()

# Used by remote players: drive the hand from the network without input or physics.
func set_remote_target(world_pos: Vector3, new_state: String) -> void:
	if is_local:
		return
	hand_world = world_pos
	target_world = world_pos
	if is_inside_tree():
		global_transform.origin = world_pos
	match new_state:
		"planted":
			state = State.PLANTED
		"contact":
			state = State.CONTACT
		"reaching":
			state = State.REACHING
		_:
			state = State.FREE
