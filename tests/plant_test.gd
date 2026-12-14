extends Node
# Isolated plant test: one known wall face, one known player distance, no prior
# hand state. Answers whether the plant query returns the wall normal.

var player: PlayerController
var wall_face_z := 0.0

func _ready() -> void:
	var world := Spatial.new()
	add_child(world)
	_add_box(Vector3(40, 1, 40), Vector3(0, -0.5, 0))
	_add_box(Vector3(20, 8, 2), Vector3(0, 4, -1.0))   # face at z = 0
	player = load("res://scenes/player/Player.tscn").instance()
	world.add_child(player)
	player.global_transform.origin = Vector3(0, 0.05, 0.45)
	player.snap_hands()
	print("T0 offset=", player.left_hand.offset, " state=", player.left_hand.get_state_name())
	for i in range(30):
		yield(get_tree(), "physics_frame")
		if i < 6:
			print("T", i, " offset=", player.left_hand.offset, " state=", player.left_hand.get_state_name(), " move_dir=", player.left_hand.move_dir)
	print("BEFORE z=", player.global_transform.origin.z, " hand=", player.left_hand.get_hand_world_position())
	var sh = player.get_node("Arms/LeftShoulder")
	print("SHOULDER global=", sh.global_transform.origin, " arms_global=", player.get_node("Arms").global_transform.origin)
	print("HAND local=", player.left_hand.transform.origin, " global=", player.left_hand.global_transform.origin, " offset=", player.left_hand.offset, " target=", player.left_hand.target_world)
	Input.action_press("hand_l_grip")
	yield(get_tree(), "physics_frame")
	var n1: Vector3 = player.left_hand.anchor_normal
	var p1: Vector3 = player.left_hand.anchor_point() if player.left_hand.has_method("anchor_point") else player.left_hand.get_hand_world_position()
	print("PLANT1 state=", player.left_hand.get_state_name(), " normal=", n1, " point=", p1)
	for i in range(10):
		yield(get_tree(), "physics_frame")
	print("PLANT2 state=", player.left_hand.get_state_name(), " normal=", player.left_hand.anchor_normal, " body_z=", player.global_transform.origin.z)
	# right hand too
	Input.action_press("hand_r_grip")
	for i in range(10):
		yield(get_tree(), "physics_frame")
	print("RIGHT state=", player.right_hand.get_state_name(), " normal=", player.right_hand.anchor_normal)
	Input.action_release("hand_l_grip")
	Input.action_release("hand_r_grip")
	print("RESULT wall_normal_ok=", n1.z > 0.9)
	get_tree().quit()

func _add_box(size: Vector3, pos: Vector3) -> void:
	var body := StaticBody.new()
	body.collision_layer = 1
	body.translation = pos
	body.set_meta("surface", "stone")
	var cs := CollisionShape.new()
	var bs := BoxShape.new()
	bs.extents = size * 0.5
	cs.shape = bs
	body.add_child(cs)
	add_child(body)
