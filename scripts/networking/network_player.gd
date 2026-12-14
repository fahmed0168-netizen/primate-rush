extends Spatial
class_name NetworkPlayer
# Remote character. Snapshots arrive at 20 Hz and are rendered 100 ms in the
# past, interpolated between the two surrounding samples so movement is smooth.

var player_id := 0
var display_name := "Player"
var color_index := 0
var infected := false

var _buffer: Array = []
var _arms: PlayerAnimation
var _left: HandController
var _right: HandController
var _head: Spatial
var _label: Label3D
var _render_pos := Vector3.ZERO
var _render_yaw := 0.0
var _initialized := false

func _ready() -> void:
	_arms = get_node_or_null("Arms")
	_head = get_node_or_null("Head")
	_label = get_node_or_null("NameLabel")
	if _arms != null:
		_left = _arms.get_node_or_null("LeftHand")
		_right = _arms.get_node_or_null("RightHand")
		if _left != null:
			_left.is_local = false
			_left.active = false
		if _right != null:
			_right.is_local = false
			_right.active = false
		_arms.setup(self, _left, _right, _head)
	if _label != null:
		_label.text = display_name

func setup(id: int, profile: Dictionary) -> void:
	player_id = id
	display_name = String(profile.get("name", "Player"))
	color_index = int(profile.get("color", 0))
	_render_pos = global_transform.origin
	if _label != null:
		_label.text = display_name
	if _arms != null:
		_arms.set_body_color(Constants.COLORS[clamp(color_index, 0, Constants.COLORS.size() - 1)], infected)
	Cosmetics.apply_to_character(_head, profile.get("cosmetics", {}))

func push_state(data: Dictionary) -> void:
	_buffer.append({"t": OS.get_ticks_msec() / 1000.0, "d": data})
	while _buffer.size() > 24:
		_buffer.pop_front()

func set_team(is_infected: bool) -> void:
	infected = is_infected
	if _arms != null:
		_arms.set_infected(is_infected)
	if _label != null:
		_label.modulate = Color(1.0, 0.45, 0.45) if is_infected else Color(1, 1, 1)

func _process(delta: float) -> void:
	if _buffer.size() == 0:
		return
	var now := OS.get_ticks_msec() / 1000.0
	var render_time := now - Constants.INTERP_BUFFER_MS / 1000.0
	var a: Dictionary = _buffer[0]
	var b: Dictionary = _buffer[_buffer.size() - 1]
	for i in range(_buffer.size() - 1):
		if _buffer[i]["t"] <= render_time and _buffer[i + 1]["t"] >= render_time:
			a = _buffer[i]
			b = _buffer[i + 1]
			break
	var span: float = max(0.0001, float(b["t"]) - float(a["t"]))
	var t: float = clamp((render_time - float(a["t"])) / span, 0.0, 1.0)
	var da: Dictionary = a["d"]
	var db: Dictionary = b["d"]
	var pos: Vector3 = da.get("pos", _render_pos)
	if db.has("pos"):
		pos = pos.linear_interpolate(db["pos"], t)
	var yaw: float = float(da.get("yaw", _render_yaw))
	if db.has("yaw"):
		yaw = lerp_angle(yaw, float(db["yaw"]), t)
	_render_pos = pos
	_render_yaw = yaw
	global_transform.origin = pos
	rotation.y = yaw
	if _left != null:
		_left.set_remote_target(da.get("l_hand", pos), String(da.get("l_state", "free")))
	if _right != null:
		_right.set_remote_target(da.get("r_hand", pos), String(da.get("r_state", "free")))
	if db.has("infected") and bool(db["infected"]) != infected:
		set_team(bool(db["infected"]))
	if not _initialized:
		_initialized = true
