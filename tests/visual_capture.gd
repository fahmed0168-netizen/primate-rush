extends Node
# Visual verification harness. Loads the real game, captures the menu and each
# map, and writes PNGs so the frames can be inspected.

var main: Node

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a == "noshadow":
			Constants.shadow_level = "Off"
		if a == "res800":
			Constants.resolution_index = 0
			Constants.display_mode = "Windowed"
			OS.window_size = Vector2(800, 600)
	main = load("res://scenes/main/Main.tscn").instance()
	add_child(main)
	yield_frames(40)
	yield(_shot("/tmp/shots/01_menu.png"), "completed")
	yield_frames(4)
	Cosmetics.equip("hat", "hat_cap")
	Cosmetics.equip("glasses", "glasses_round")
	main.show_screen("cosmetics")
	yield_frames(20)
	yield(_shot("/tmp/shots/02_cosmetics.png"), "completed")
	main.show_screen("main")
	yield_frames(4)
	main.start_match({"map": "forest", "mode": "casual", "multiplayer": false})
	yield_frames(60)
	yield(_shot("/tmp/shots/03_forest.png"), "completed")
	var mx := 0
	for i in range(30):
		yield(get_tree(), "idle_frame")
		mx = max(mx, VisualServer.get_render_info(VisualServer.INFO_DRAW_CALLS_IN_FRAME))
	print("STATS forest max_draw_calls=", mx, " viewport=", get_viewport().size)
	var lp = main.game.local_player if main.game != null else null
	if lp != null and lp.camera_controller != null:
		lp.camera_controller.set_pitch(deg2rad(-55.0))
		Input.action_press("hand_l_forward")
		Input.action_press("hand_r_up")
	yield_frames(40)
	yield(_shot("/tmp/shots/03b_hands.png"), "completed")
	Input.action_release("hand_l_forward")
	Input.action_release("hand_r_up")
	_end_match()
	main.start_match({"map": "caves", "mode": "infection", "multiplayer": false})
	yield_frames(90)
	yield(_shot("/tmp/shots/04_caves.png"), "completed")
	_end_match()
	main.start_match({"map": "city", "mode": "casual", "multiplayer": false})
	yield_frames(90)
	yield(_shot("/tmp/shots/05_city.png"), "completed")
	main.start_match({"map": "forest", "mode": "casual", "multiplayer": false})
	yield_frames(60)
	if main.game != null:
		main.game.toggle_pause()
	yield_frames(20)
	yield(_shot("/tmp/shots/06_pause.png"), "completed")
	if main.game != null and main.game.local_player != null:
		main.game.local_player.get_node("Arms").visible = false
	yield_frames(5)
	yield(_shot("/tmp/shots/07_pause_noarms.png"), "completed")
	if main.game != null and main.game.local_player != null:
		main.game.local_player.get_node("Arms").visible = true
	if main.game != null:
		main.game.toggle_pause()
	_end_match()
	print("CAPTURE_DONE")
	get_tree().quit()

func _end_match() -> void:
	var g = main.game
	if g != null and is_instance_valid(g):
		g.queue_free()
	main.game = null
	yield_frames(3)

func yield_frames(count: int) -> void:
	for i in range(count):
		yield(get_tree(), "idle_frame")

func _shot(path: String) -> void:
	yield(VisualServer, "frame_post_draw")
	var img := get_viewport().get_texture().get_data()
	img.flip_y()
	var dir := path.get_base_dir()
	var d := Directory.new()
	if not d.dir_exists(dir):
		d.make_dir_recursive(dir)
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x", img.get_height())
