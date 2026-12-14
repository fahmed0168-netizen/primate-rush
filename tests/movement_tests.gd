extends Node
# Automated movement tests. These run the real player scene against real physics
# and real input actions, then assert on the results. Run with:
#   godot --path . res://tests/MovementTests.tscn

var player: PlayerController
var world: Spatial
var failures := 0
var checks := 0

func _ready() -> void:
	_build_world()
	player = load("res://scenes/player/Player.tscn").instance()
	world.add_child(player)
	player.global_transform.origin = Vector3(0, 1.0, 6.0)
	player.snap_hands()
	yield(_settle(), "completed")
	print("settled at y=", player.global_transform.origin.y, " onfloor=", player.is_on_floor())
	yield(_run_all(), "completed")
	print("")
	print("MOVEMENT TESTS: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)

func _build_world() -> void:
	world = Spatial.new()
	add_child(world)
	_add_box(Vector3(60, 1, 60), Vector3(0, -0.5, 0), "grass")
	# Climbable wall in front of the spawn (player faces -Z).
	_add_box(Vector3(20, 8, 2), Vector3(0, 4, -1.0), "wood")
	# High, thin wall for the tunneling test.
	_add_box(Vector3(4, 8, 0.4), Vector3(8, 4, -6), "stone")
	var sun := DirectionalLight.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	world.add_child(sun)

func _add_box(size: Vector3, pos: Vector3, surface: String) -> void:
	var body := StaticBody.new()
	body.collision_layer = 1
	body.translation = pos
	body.set_meta("surface", surface)
	var cs := CollisionShape.new()
	var bs := BoxShape.new()
	bs.extents = size * 0.5
	cs.shape = bs
	body.add_child(cs)
	var mi := MeshInstance.new()
	var cm := CubeMesh.new()
	cm.size = size
	mi.mesh = cm
	mi.material_override = Helpers.material(Color(0.4, 0.5, 0.4))
	body.add_child(mi)
	world.add_child(body)

func _settle() -> void:
	for i in range(240):
		if player.is_on_floor():
			break
		yield(get_tree(), "physics_frame")
	for i in range(8):
		yield(get_tree(), "physics_frame")

func _yield_physics(count: int) -> void:
	for i in range(count):
		yield(get_tree(), "physics_frame")

func _check(name: String, condition: bool, detail := "") -> void:
	checks += 1
	if condition:
		print("PASS  ", name, "  ", detail)
	else:
		failures += 1
		print("FAIL  ", name, "  ", detail)

func _release_all() -> void:
	for a in ["hand_l_forward", "hand_l_back", "hand_l_left", "hand_l_right", "hand_l_up", "hand_l_down", "hand_l_grip",
			"hand_r_forward", "hand_r_back", "hand_r_left", "hand_r_right", "hand_r_up", "hand_r_down", "hand_r_grip",
			"jump", "crouch"]:
		if Input.is_action_pressed(a):
			Input.action_release(a)

func _run_all() -> void:
	# --- 1. left hand moves independently -----------------------------------
	_release_all()
	var start_left: Vector3 = player.left_hand.get_hand_world_position()
	var start_right: Vector3 = player.right_hand.get_hand_world_position()
	Input.action_press("hand_l_forward")
	yield(_yield_physics(15), "completed")
	Input.action_release("hand_l_forward")
	var moved_left: float = start_left.distance_to(player.left_hand.get_hand_world_position())
	var moved_right: float = start_right.distance_to(player.right_hand.get_hand_world_position())
	_check("left hand moves forward with W", moved_left > 0.15, "moved %.2f m" % moved_left)
	_check("right hand stays put while left moves", moved_right < 0.12, "moved %.3f m" % moved_right)

	# --- 2. right hand moves independently ----------------------------------
	start_right = player.right_hand.get_hand_world_position()
	start_left = player.left_hand.get_hand_world_position()
	Input.action_press("hand_r_up")
	yield(_yield_physics(12), "completed")
	Input.action_release("hand_r_up")
	var moved_r: float = start_right.distance_to(player.right_hand.get_hand_world_position())
	var moved_l: float = start_left.distance_to(player.left_hand.get_hand_world_position())
	_check("right hand moves up with Page Up", moved_r > 0.12, "moved %.2f m" % moved_r)
	_check("left hand unaffected", moved_l < 0.12, "moved %.3f m" % moved_l)

	# --- 3. reach limit ------------------------------------------------------
	Input.action_press("hand_l_forward")
	yield(_yield_physics(120), "completed")
	Input.action_release("hand_l_forward")
	var reach: float = player.get_node("Arms/LeftShoulder").global_transform.origin.distance_to(player.left_hand.get_hand_world_position())
	_check("hand clamped to maximum reach", reach <= Constants.ARM_MAX_REACH + 0.02, "reach %.2f m (max %.2f)" % [reach, Constants.ARM_MAX_REACH])

	# --- 4. grip a wall ------------------------------------------------------
	_release_all()
	player.global_transform.origin = Vector3(0, 0.05, 0.42)
	player.velocity = Vector3.ZERO
	player.snap_hands()
	yield(_yield_physics(5), "completed")
	Input.action_press("hand_l_grip")
	yield(_yield_physics(6), "completed")
	var first_normal: Vector3 = player.left_hand.anchor_normal
	_check("left hand plants on wall", player.left_hand.is_planted(), "state=" + player.left_hand.get_state_name())
	_check("planted hand has a wall normal", abs(first_normal.z) > 0.5, "normal=" + str(first_normal))

	# --- 5. pull the body with a planted hand -------------------------------
	var z_before: float = player.global_transform.origin.z
	Input.action_press("hand_l_back")
	yield(_yield_physics(15), "completed")
	Input.action_release("hand_l_back")
	var z_after: float = player.global_transform.origin.z
	_check("planted hand pulls the body", z_after < z_before - 0.02, "z %.2f -> %.2f" % [z_before, z_after])

	# --- 6. climb a vertical wall -------------------------------------------
	var y_before: float = player.global_transform.origin.y
	Input.action_press("hand_l_down")
	yield(_yield_physics(25), "completed")
	Input.action_release("hand_l_down")
	var y_after: float = player.global_transform.origin.y
	_check("climbing raises the player", y_after > y_before + 0.1, "y %.2f -> %.2f" % [y_before, y_after])

	# --- 7. both hands plant, release one independently ---------------------
	player.global_transform.origin = Vector3(0, 0.05, 0.42)
	player.velocity = Vector3.ZERO
	player.snap_hands()
	yield(_yield_physics(4), "completed")
	Input.action_press("hand_r_grip")
	Input.action_press("hand_r_forward")
	yield(_yield_physics(12), "completed")
	Input.action_release("hand_r_forward")
	var right_planted: bool = player.right_hand.is_planted()
	var left_still: bool = player.left_hand.is_planted()
	Input.action_release("hand_l_grip")
	yield(_yield_physics(8), "completed")
	_check("both hands can grip at once", right_planted and left_still, "right=%s left=%s" % [right_planted, left_still])
	_check("releasing one hand keeps the other planted", not player.left_hand.is_planted() and player.right_hand.is_planted(), "")
	Input.action_release("hand_r_grip")
	_release_all()
	yield(_yield_physics(5), "completed")

	# --- 8. jump from the floor ---------------------------------------------
	player.global_transform.origin = Vector3(0, 0.05, 6.0)
	player.velocity = Vector3.ZERO
	player.snap_hands()
	yield(_yield_physics(25), "completed")
	var grounded := player.is_on_floor()
	Input.action_press("jump")
	yield(_yield_physics(2), "completed")
	Input.action_release("jump")
	_check("player is grounded before jumping", grounded, "")
	_check("space jumps from the floor", player.velocity.y > 1.0, "vy %.2f" % player.velocity.y)
	yield(_yield_physics(60), "completed")

	# --- 9. high speed collision does not tunnel ----------------------------
	player.global_transform.origin = Vector3(8, 0.05, -4.0)
	player.velocity = Vector3(0, 0, -60)
	yield(_yield_physics(3), "completed")
	_check("high speed does not pass through a thin wall", player.global_transform.origin.z > -5.4, "z %.2f" % player.global_transform.origin.z)

	# --- 9b. wall push: hand drives into the wall, body is pushed away ------
	_release_all()
	player.global_transform.origin = Vector3(0, 0.05, 0.42)
	player.velocity = Vector3.ZERO
	player.snap_hands()
	yield(_yield_physics(6), "completed")
	Input.action_press("hand_l_grip")
	Input.action_press("hand_l_forward")
	yield(_yield_physics(12), "completed")
	var z_push_before: float = player.global_transform.origin.z
	yield(_yield_physics(12), "completed")
	var z_push_after: float = player.global_transform.origin.z
	_check("pushing into the wall pushes the body away", z_push_after > z_push_before + 0.02, "z %.2f -> %.2f" % [z_push_before, z_push_after])
	Input.action_release("hand_l_grip")
	Input.action_release("hand_l_forward")

	# --- 9c. floor push: gripping the floor and pressing down lifts the body -
	_release_all()
	player.global_transform.origin = Vector3(0, 0.05, 6.0)
	player.velocity = Vector3.ZERO
	player.snap_hands()
	Input.action_press("hand_l_down")
	yield(_yield_physics(30), "completed")
	Input.action_release("hand_l_down")
	Input.action_press("hand_l_grip")
	yield(_yield_physics(16), "completed")
	var planted_floor: bool = player.left_hand.is_planted()
	var vy_before: float = player.velocity.y
	Input.action_press("hand_l_down")
	yield(_yield_physics(10), "completed")
	Input.action_release("hand_l_down")
	Input.action_release("hand_l_grip")
	_check("hand grips the floor", planted_floor, "state=" + player.left_hand.get_state_name())
	_check("pushing down on the floor lifts the body", player.velocity.y > vy_before + 0.5, "vy %.2f -> %.2f" % [vy_before, player.velocity.y])
	yield(_yield_physics(20), "completed")

	# --- 9d. mouse look driven by a real motion event -----------------------
	player.camera_controller.capture_mouse(true)
	var yaw_before: float = player.rotation.y
	var pitch_before: float = player.camera_controller.get_pitch()
	var ev := InputEventMouseMotion.new()
	ev.relative = Vector2(120, 60)
	Input.parse_input_event(ev)
	yield(_yield_physics(3), "completed")
	var yaw_after: float = player.rotation.y
	var pitch_after: float = player.camera_controller.get_pitch()
	_check("mouse motion turns the body", abs(yaw_after - yaw_before) > 0.1, "yaw %.3f -> %.3f" % [yaw_before, yaw_after])
	_check("mouse motion pitches the camera", abs(pitch_after - pitch_before) > 0.05, "pitch %.3f -> %.3f" % [pitch_before, pitch_after])
	player.camera_controller.capture_mouse(false)

	# --- 9e. jump from a hand contact while airborne ------------------------
	_release_all()
	player.global_transform.origin = Vector3(0, 0.05, 0.42)
	player.velocity = Vector3.ZERO
	player.snap_hands()
	yield(_yield_physics(6), "completed")
	Input.action_press("hand_l_grip")
	Input.action_press("hand_l_forward")
	yield(_yield_physics(10), "completed")
	player.global_transform.origin.y += 1.2
	player.velocity = Vector3(0, -1, 0)
	yield(_yield_physics(2), "completed")
	Input.action_press("jump")
	yield(_yield_physics(2), "completed")
	Input.action_release("jump")
	_check("jump works from a hand contact in the air", player.velocity.y > 1.0, "vy %.2f" % player.velocity.y)
	Input.action_release("hand_l_grip")
	Input.action_release("hand_l_forward")
	yield(_yield_physics(10), "completed")

	# --- 10. respawn after falling out of the map ---------------------------
	player.global_transform.origin = Vector3(0, -60, 0)
	yield(_yield_physics(10), "completed")
	_check("falling out of the map respawns the player", player.global_transform.origin.y > -10.0, "y %.2f" % player.global_transform.origin.y)
