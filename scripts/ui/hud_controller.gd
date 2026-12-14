extends Control
# In-game HUD: mode, timer, team counts, connection, crosshair, notifications,
# player list (Tab), performance panel (F1) and the pause overlay.

var game = null
var _status_label: Label
var _timer_label: Label
var _team_label: Label
var _players_label: Label
var _conn_label: Label
var _notice_label: Label
var _result_label: Label
var _perf_label: Label
var _player_list: PanelContainer
var _player_list_box: VBoxContainer
var _pause_overlay: Control
var _settings_overlay: Control
var _notice_timer := 0.0
var _result_timer := 0.0
var _perf_visible := false
var _fps_accum := 0.0
var _fps_frames := 0
var _fps_value := 0.0
var _frame_ms := 0.0

func _ready() -> void:
	pause_mode = PAUSE_MODE_PROCESS
	UIKit.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()

func _build() -> void:
	var top_left := UIKit.panel()
	top_left.rect_position = Vector2(16, 16)
	top_left.rect_min_size = Vector2(250, 0)
	add_child(top_left)
	var tl := UIKit.vbox(4)
	top_left.add_child(tl)
	_status_label = UIKit.label("Casual", 22, UIKit.TEXT)
	_timer_label = UIKit.label("", 26, UIKit.ACCENT)
	_team_label = UIKit.label("", 18, UIKit.MUTED)
	tl.add_child(_status_label)
	tl.add_child(_timer_label)
	tl.add_child(_team_label)

	var top_right := UIKit.panel()
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.anchor_top = 0.0
	top_right.anchor_bottom = 0.0
	top_right.margin_left = -306
	top_right.margin_right = -16
	top_right.margin_top = 16
	top_right.rect_min_size = Vector2(290, 0)
	add_child(top_right)
	var tr := UIKit.vbox(4)
	top_right.add_child(tr)
	_players_label = UIKit.label("1 player", 20, UIKit.TEXT)
	_conn_label = UIKit.label("Offline", 15, UIKit.MUTED)
	tr.add_child(_players_label)
	tr.add_child(_conn_label)

	var cross := Control.new()
	cross.anchor_left = 0.5
	cross.anchor_top = 0.5
	cross.anchor_right = 0.5
	cross.anchor_bottom = 0.5
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cross)
	var h := ColorRect.new()
	h.color = Color(1, 1, 1, 0.55)
	h.rect_size = Vector2(14, 2)
	h.rect_position = Vector2(-7, -1)
	cross.add_child(h)
	var v := ColorRect.new()
	v.color = Color(1, 1, 1, 0.55)
	v.rect_size = Vector2(2, 14)
	v.rect_position = Vector2(-1, -7)
	cross.add_child(v)

	_notice_label = UIKit.label("", 18, UIKit.TEXT)
	_notice_label.anchor_top = 1.0
	_notice_label.anchor_bottom = 1.0
	_notice_label.anchor_left = 0.5
	_notice_label.anchor_right = 0.5
	_notice_label.rect_position = Vector2(-300, -110)
	_notice_label.rect_min_size = Vector2(600, 0)
	_notice_label.align = Label.ALIGN_CENTER
	add_child(_notice_label)

	_result_label = UIKit.label("", 40, UIKit.ACCENT)
	UIKit.full_rect(_result_label)
	_result_label.align = Label.ALIGN_CENTER
	_result_label.valign = Label.VALIGN_CENTER
	_result_label.visible = false
	add_child(_result_label)

	_perf_label = UIKit.label("", 15, Color(0.75, 1.0, 0.75))
	_perf_label.anchor_top = 1.0
	_perf_label.anchor_bottom = 1.0
	_perf_label.rect_position = Vector2(16, -150)
	_perf_label.visible = false
	add_child(_perf_label)

	_build_player_list()
	_build_pause_overlay()

func _build_player_list() -> void:
	_player_list = UIKit.panel()
	_player_list.anchor_left = 0.5
	_player_list.anchor_right = 0.5
	_player_list.anchor_top = 0.5
	_player_list.anchor_bottom = 0.5
	_player_list.rect_position = Vector2(-160, -140)
	_player_list.rect_min_size = Vector2(320, 0)
	_player_list.visible = false
	add_child(_player_list)
	var v := UIKit.vbox(4)
	_player_list.add_child(v)
	v.add_child(UIKit.label("PLAYERS", 20, UIKit.ACCENT))
	_player_list_box = UIKit.vbox(2)
	v.add_child(_player_list_box)

func _build_pause_overlay() -> void:
	_pause_overlay = load("res://scenes/ui/PauseMenu.tscn").instance()
	_pause_overlay.visible = false
	add_child(_pause_overlay)
	_pause_overlay.connect("resume_pressed", self, "_on_resume")
	_pause_overlay.connect("settings_pressed", self, "_on_open_settings")
	_pause_overlay.connect("lobby_pressed", self, "_on_return_lobby")
	_pause_overlay.connect("disconnect_pressed", self, "_on_disconnect")
	_pause_overlay.connect("quit_pressed", self, "_on_quit")

func setup(game_session) -> void:
	game = game_session

func update_status(status: Dictionary, connection: String, player_count: int) -> void:
	if _status_label == null:
		return
	_status_label.text = String(status.get("mode", "Casual"))
	var phase := int(status.get("phase", 0))
	if phase == 1:
		_timer_label.text = "Starts in %d" % int(ceil(float(status.get("prep_time", 0.0))))
	elif phase == 2:
		var t := float(status.get("time_left", -1.0))
		_timer_label.text = "" if t < 0.0 else _format(t)
	elif phase == 3:
		_timer_label.text = "Round over"
	else:
		_timer_label.text = ""
	if bool(status.get("team_mode", false)):
		_team_label.text = "Survivors %d   Infected %d" % [int(status.get("survivors", 0)), int(status.get("infected", 0))]
	else:
		_team_label.text = "Free climb"
	_players_label.text = "%d player%s" % [player_count, "" if player_count == 1 else "s"]
	_conn_label.text = connection

func _format(seconds: float) -> String:
	return Helpers.format_time(seconds)

func notify(text: String) -> void:
	if _notice_label == null:
		return
	_notice_label.text = text
	_notice_timer = 3.0

func show_result(result: Dictionary) -> void:
	if _result_label == null:
		return
	var winner := String(result.get("winner", ""))
	if winner == "":
		_result_label.text = "Round over"
	else:
		_result_label.text = "%s WIN" % winner.to_upper()
	_result_label.visible = true
	_result_timer = 5.0

func set_paused(value: bool) -> void:
	if _pause_overlay != null:
		_pause_overlay.visible = value
		if value and _pause_overlay != null and _pause_overlay.has_method("_close_settings"):
			_pause_overlay._close_settings()

func set_player_list_visible(value: bool) -> void:
	if _player_list == null:
		return
	_player_list.visible = value
	if value:
		_refresh_player_list()

func _refresh_player_list() -> void:
	for c in _player_list_box.get_children():
		c.queue_free()
	if not NetworkManager.in_session():
		_player_list_box.add_child(UIKit.label("%s (you)" % Constants.player_name, 17, UIKit.TEXT))
		return
	for id in NetworkManager.players.keys():
		var entry: Dictionary = NetworkManager.players[id]
		var suffix := " (host)" if int(id) == 1 else ""
		if int(id) == NetworkManager.my_id:
			suffix += " (you)"
		var color: Color = Constants.COLORS[clamp(int(entry.get("color", 0)), 0, Constants.COLORS.size() - 1)]
		var l := UIKit.label("%s%s" % [String(entry.get("name", "Player")), suffix], 17, color)
		_player_list_box.add_child(l)

func toggle_performance() -> void:
	_perf_visible = not _perf_visible
	if _perf_label != null:
		_perf_label.visible = _perf_visible

func _process(delta: float) -> void:
	_fps_accum += delta
	_fps_frames += 1
	_frame_ms = delta * 1000.0
	if _fps_accum >= 0.5:
		_fps_value = _fps_frames / _fps_accum
		_fps_accum = 0.0
		_fps_frames = 0
	if _notice_timer > 0.0:
		_notice_timer -= delta
		if _notice_timer <= 0.0 and _notice_label != null:
			_notice_label.text = ""
	if _result_timer > 0.0:
		_result_timer -= delta
		if _result_timer <= 0.0 and _result_label != null:
			_result_label.visible = false
	if _perf_visible and _perf_label != null:
		var phys := 0
		var map_name := "?"
		if game != null and game.map_builder != null:
			phys = game.map_builder.physics_count
			map_name = Constants.MAP_NAMES.get(game.map_builder.map_id, "?")
		_perf_label.text = "FPS %d\nFrame %.1f ms\nPlayers %d\nPhysics objects %d\nMap %s" % [
			int(_fps_value), _frame_ms, game.get_player_count() if game != null else 0, phys, map_name,
		]

func _on_resume() -> void:
	if game != null:
		game.toggle_pause()

func _on_open_settings() -> void:
	if _pause_overlay != null and _pause_overlay.has_method("_on_settings_requested"):
		_pause_overlay._on_settings_requested()

func _on_return_lobby() -> void:
	if game != null:
		game.leave(true)

func _on_disconnect() -> void:
	if game != null:
		game.leave(false)

func _on_quit() -> void:
	NetworkManager.disconnect_all()
	get_tree().quit()
