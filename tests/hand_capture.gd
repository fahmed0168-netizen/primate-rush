extends Node
# Captures the first-person arms in three states and reports render cost.

var player: PlayerController

func _ready() -> void:
	var world := Spatial.new()
	add_child(world)
	_add_box(Vector3(40, 1, 40), Vector3(0, -0.5, 0))
	_add_box(Vector3(20, 8, 1), Vector3(0, 4, -0.5))
	var sun := DirectionalLight.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	world.add_child(sun)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.55, 0.65)
	env.ambient_light_color = Color(0.6, 0.62, 0.68)
	env.ambient_light_energy = 0.9
	we.environment = env
	world.add_child(we)
	player = load("res://scenes/player/Player.tscn").instance()
	world.add_child(player)
	player.global_transform.origin = Vector3(0, 0.05, 1.35)
	player.snap_hands()
	player.camera_controller.set_pitch(deg2rad(-18.0))
	for i in range(30):
		yield(get_tree(), "physics_frame")
	yield(_shot("/tmp/shots/hands_rest.png"), "completed")
	print("STATS rest draw_calls=", VisualServer.get_render_info(VisualServer.INFO_DRAW_CALLS_IN_FRAME), " primitives=", VisualServer.get_render_info(VisualServer.INFO_VERTICES_IN_FRAME))
	Input.action_press("hand_l_forward")
	Input.action_press("hand_l_up")
	Input.action_press("hand_r_forward")
	for i in range(14):
		yield(get_tree(), "physics_frame")
	Input.action_release("hand_l_up")
	yield(_shot("/tmp/shots/hands_reach.png"), "completed")
	print("STATS reach draw_calls=", VisualServer.get_render_info(VisualServer.INFO_DRAW_CALLS_IN_FRAME), " primitives=", VisualServer.get_render_info(VisualServer.INFO_VERTICES_IN_FRAME))
	Input.action_release("hand_l_forward")
	Input.action_release("hand_r_forward")
	player.global_transform.origin = Vector3(0, 0.05, 0.55)
	player.velocity = Vector3.ZERO
	player.snap_hands()
	for i in range(4):
		yield(get_tree(), "physics_frame")
	Input.action_press("hand_l_grip")
	Input.action_press("hand_l_forward")
	Input.action_press("hand_r_grip")
	Input.action_press("hand_r_forward")
	for i in range(20):
		yield(get_tree(), "physics_frame")
	print("STATES left=", player.left_hand.get_state_name(), " right=", player.right_hand.get_state_name())
	yield(_shot("/tmp/shots/hands_planted.png"), "completed")
	print("STATS planted draw_calls=", VisualServer.get_render_info(VisualServer.INFO_DRAW_CALLS_IN_FRAME), " primitives=", VisualServer.get_render_info(VisualServer.INFO_VERTICES_IN_FRAME))
	Input.action_release("hand_l_grip")
	Input.action_release("hand_r_grip")
	Input.action_release("hand_l_forward")
	Input.action_release("hand_r_forward")
	# Fourth pose: the real Forest map, arms visible, facing a tree.
	var forest = load("res://scenes/maps/Forest.tscn").instance()
	add_child(forest)
	player.global_transform.origin = Vector3(0.0, 0.05, 0.0)
	player.rotation.y = -PI * 0.5
	player.velocity = Vector3.ZERO
	player.snap_hands()
	player.camera_controller.set_pitch(deg2rad(-8.0))
	for i in range(45):
		yield(get_tree(), "physics_frame")
	yield(_shot("/tmp/shots/hands_forest.png"), "completed")
	var mi_count := 0
	var sb_count := 0
	for n in forest.get_children():
		for c in n.get_children():
			if c is MeshInstance:
				mi_count += 1
			if c is StaticBody:
				sb_count += 1
	print("MAP mesh_instances_direct=", mi_count, " static_bodies=", sb_count, " merged_surfaces=", forest.mesh_count)
	var max_calls := 0
	var max_verts := 0
	for i in range(40):
		yield(get_tree(), "idle_frame")
		max_calls = max(max_calls, VisualServer.get_render_info(VisualServer.INFO_DRAW_CALLS_IN_FRAME))
		max_verts = max(max_verts, VisualServer.get_render_info(VisualServer.INFO_VERTICES_IN_FRAME))
	print("STATS forest max_draw_calls=", max_calls, " max_vertices=", max_verts)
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
	var mi := MeshInstance.new()
	var cm := CubeMesh.new()
	cm.size = size
	mi.mesh = cm
	mi.material_override = Helpers.material(Color(0.45, 0.47, 0.50))
	body.add_child(mi)
	add_child(body)

func _shot(path: String) -> void:
	yield(VisualServer, "frame_post_draw")
	var img := get_viewport().get_texture().get_data()
	img.flip_y()
	var d := Directory.new()
	if not d.dir_exists(path.get_base_dir()):
		d.make_dir_recursive(path.get_base_dir())
	img.save_png(path)
	print("SHOT ", path)
