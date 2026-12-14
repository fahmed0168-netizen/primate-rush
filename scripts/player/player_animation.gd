extends Spatial
class_name PlayerAnimation
# Procedural animation for first-person and remote characters.
# Arms are two tapered segments (upper arm, forearm) with a real elbow bend, and
# each hand is a palm with four fingers and a thumb. No skeletons, no bones.

var player: Node
var left_hand: HandController
var right_hand: HandController
var head: Spatial
export var first_person := true
export var arms_height := 1.4
var body_color := Color(0.35, 0.62, 0.95)
var infected := false

const FUR_DARK := Color(0.36, 0.29, 0.23)
const SKIN := Color(0.45, 0.36, 0.28)
const SKIN_DARK := Color(0.68, 0.53, 0.38)

var _arm_mesh: ArrayMesh
var _upper := {}
var _fore := {}
var _hands := {}
var _body: MeshInstance
var _head_mesh: MeshInstance
var _eyes: Array = []
var _time := 0.0
var _ready_done := false

func _ready() -> void:
	_build()

func setup(owner_player: Node, left: HandController, right: HandController, head_node: Spatial) -> void:
	player = owner_player
	left_hand = left
	right_hand = right
	head = head_node
	if not _ready_done:
		_build()
	_ensure_hands()
	if first_person:
		_hide_first_person_head()

func _build() -> void:
	if _ready_done:
		return
	_ready_done = true
	_arm_mesh = _build_arm_mesh()
	_upper["left"] = _make_arm_instance()
	_upper["right"] = _make_arm_instance()
	add_child(_upper["left"])
	add_child(_upper["right"])
	if not first_person:
		_build_body()
	_apply_materials()

func _ensure_hands() -> void:
	if not _hands.has("left") and left_hand != null:
		_hands["left"] = _build_hand(left_hand, -1.0)
	if not _hands.has("right") and right_hand != null:
		_hands["right"] = _build_hand(right_hand, 1.0)
	_apply_materials()

func _make_arm_instance() -> MeshInstance:
	var mi := MeshInstance.new()
	mi.mesh = _arm_mesh
	return mi

# One continuous tube swept along a bent centreline: shoulder -> elbow -> wrist.
# Built once, shared by both arms, then rigidly placed and stretched to reach.
func _build_arm_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 9
	var sides := 10
	var a := Vector3(0, 0, 0)
	var c := Vector3(0, -0.55, 0.16)
	var b := Vector3(0, -1.0, 0)
	var verts := []
	var norms := []
	for i in range(rings):
		var t := float(i) / float(rings - 1)
		var p := a * ((1.0 - t) * (1.0 - t)) + c * (2.0 * (1.0 - t) * t) + b * (t * t)
		var tangent := (c - a) * (2.0 * (1.0 - t)) + (b - c) * (2.0 * t)
		tangent = tangent.normalized()
		var r: float = 0.078 * (1.0 - t) + 0.044 * t + 0.016 * sin(PI * t)
		var up_ref := Vector3.BACK
		var x_axis := tangent.cross(up_ref).normalized()
		var z_axis := x_axis.cross(tangent).normalized()
		var ring := []
		var ring_n := []
		for k in range(sides):
			var ang := TAU * float(k) / float(sides)
			var dir := x_axis * cos(ang) + z_axis * sin(ang)
			ring.append(p + dir * r)
			ring_n.append(dir)
		verts.append(ring)
		norms.append(ring_n)
	for i in range(rings - 1):
		for k in range(sides):
			var k2 := (k + 1) % sides
			var v00: Vector3 = verts[i][k]
			var v01: Vector3 = verts[i][k2]
			var v10: Vector3 = verts[i + 1][k]
			var v11: Vector3 = verts[i + 1][k2]
			var n00: Vector3 = norms[i][k]
			var n01: Vector3 = norms[i][k2]
			var n10: Vector3 = norms[i + 1][k]
			var n11: Vector3 = norms[i + 1][k2]
			_add_tri(st, v00, n00, v10, n10, v11, n11)
			_add_tri(st, v00, n00, v11, n11, v01, n01)
	return st.commit()

func _add_tri(st: SurfaceTool, p1: Vector3, n1: Vector3, p2: Vector3, n2: Vector3, p3: Vector3, n3: Vector3) -> void:
	st.add_normal(n1)
	st.add_vertex(p1)
	st.add_normal(n2)
	st.add_vertex(p2)
	st.add_normal(n3)
	st.add_vertex(p3)

func _box(size: Vector3, pos: Vector3) -> MeshInstance:
	var mi := MeshInstance.new()
	var mesh := CubeMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.translation = pos
	return mi

func _build_hand(hand: HandController, side_sign: float) -> Dictionary:
	var parts := {}
	var palm := _box(Vector3(0.112, 0.062, 0.150), Vector3(0, 0, -0.065))
	palm.name = "Palm"
	hand.add_child(palm)
	parts["palm"] = palm
	var band := _box(Vector3(0.100, 0.070, 0.050), Vector3(0, 0, 0.018))
	band.name = "WristBand"
	hand.add_child(band)
	parts["band"] = band
	var lengths := [0.115, 0.155, 0.145, 0.120]
	var xs := [-0.042, -0.014, 0.014, 0.042]
	var fingers: Array = []
	for i in range(4):
		var flen: float = lengths[i]
		var f := _box(Vector3(0.025, 0.042, flen), Vector3(xs[i], 0.0, -0.140 - flen * 0.5))
		f.name = "Finger%d" % i
		hand.add_child(f)
		fingers.append(f)
	parts["fingers"] = fingers
	var thumb := _box(Vector3(0.034, 0.042, 0.115), Vector3(side_sign * 0.070, -0.008, -0.070))
	thumb.rotation_degrees = Vector3(0, side_sign * -40.0, side_sign * -12.0)
	thumb.name = "Thumb"
	hand.add_child(thumb)
	parts["thumb"] = thumb
	return parts

func _build_body() -> void:
	_body = MeshInstance.new()
	var mesh := CubeMesh.new()
	mesh.size = Vector3(0.62, 0.85, 0.42)
	_body.mesh = mesh
	_body.translation = Vector3(0, 0.72 - arms_height, 0)
	add_child(_body)
	_head_mesh = MeshInstance.new()
	var hm := CubeMesh.new()
	hm.size = Vector3(0.44, 0.40, 0.42)
	_head_mesh.mesh = hm
	_head_mesh.translation = Vector3(0, 1.34 - arms_height, 0)
	add_child(_head_mesh)
	for i in range(2):
		var eye := MeshInstance.new()
		var em := CubeMesh.new()
		em.size = Vector3(0.09, 0.09, 0.04)
		eye.mesh = em
		eye.translation = Vector3(-0.10 + i * 0.20, 1.40 - arms_height, -0.22)
		add_child(eye)
		_eyes.append(eye)

func _hide_first_person_head() -> void:
	if _head_mesh != null:
		_head_mesh.visible = false
	for e in _eyes:
		e.visible = false

func _fur_color() -> Color:
	var c := body_color.linear_interpolate(FUR_DARK, 0.85)
	if infected:
		c = c.linear_interpolate(Constants.INFECTED_COLOR, 0.65)
	return c

func _skin_color() -> Color:
	var c := body_color.linear_interpolate(SKIN, 0.88)
	if infected:
		c = c.linear_interpolate(Constants.INFECTED_COLOR, 0.6)
	return c

func _apply_materials() -> void:
	var fur := _fur_color()
	var skin := _skin_color()
	for key in _upper.keys():
		_upper[key].material_override = Helpers.material(fur)
	for side in _hands.keys():
		var parts: Dictionary = _hands[side]
		parts["palm"].material_override = Helpers.material(skin)
		parts["thumb"].material_override = Helpers.material(skin.darkened(0.15))
		parts["band"].material_override = Helpers.material(skin.darkened(0.3))
		for f in parts["fingers"]:
			f.material_override = Helpers.material(skin.darkened(0.08))
	if _body != null:
		_body.material_override = Helpers.material(body_color)
	if _head_mesh != null:
		var head_color := body_color if not infected else body_color.linear_interpolate(Constants.INFECTED_COLOR, 0.8)
		_head_mesh.material_override = Helpers.material(head_color)
	for e in _eyes:
		e.material_override = Helpers.emissive(Color(1.0, 0.25, 0.15) if infected else Color(0.95, 0.95, 0.95), 0.6)

func set_body_color(color: Color, is_infected: bool) -> void:
	body_color = color
	infected = is_infected
	_apply_materials()

func set_infected(value: bool) -> void:
	infected = value
	_apply_materials()

func _process(delta: float) -> void:
	_time += delta
	if _hands.size() < 2:
		_ensure_hands()
	_update_arm("left", left_hand)
	_update_arm("right", right_hand)
	_update_hand_orientation(left_hand)
	_update_hand_orientation(right_hand)
	_update_fingers("left", left_hand)
	_update_fingers("right", right_hand)

func _segment(mi: MeshInstance, from: Vector3, to: Vector3) -> void:
	var d := to - from
	var length := d.length()
	if length < 0.02:
		mi.visible = false
		return
	mi.visible = true
	var y := d / length
	var ref := Vector3.UP if abs(y.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	var x := ref.cross(y).normalized()
	var z := x.cross(y).normalized()
	mi.global_transform = Transform(Basis(x, y, z).scaled(Vector3(1, length, 1)), (from + to) * 0.5)

func _update_arm(side: String, hand: HandController) -> void:
	if hand == null or player == null or not _upper.has(side):
		return
	var shoulder_node := player.get_node_or_null("Arms/LeftShoulder") if side == "left" else player.get_node_or_null("Arms/RightShoulder")
	if shoulder_node == null:
		return
	var from: Vector3 = shoulder_node.global_transform.origin
	var to: Vector3 = hand.get_hand_world_position()
	# Never draw a limb that sits behind the camera: it would fill the screen.
	var cam := get_viewport().get_camera() if is_inside_tree() else null
	if cam != null:
		var to_cam := to - cam.global_transform.origin
		if to_cam.dot(-cam.global_transform.basis.z) < 0.15:
			_upper[side].visible = false
			_set_hand_visible(side, false)
			return
	_set_hand_visible(side, true)
	var d := to - from
	var dist := d.length()
	if dist < 0.08:
		_upper[side].visible = false
		return
	_upper[side].visible = true
	var y := -d / dist                      # local -Y runs shoulder -> wrist
	var down := Vector3.DOWN
	if abs(y.dot(down)) > 0.97:
		down = Vector3.FORWARD
	var z := down.cross(y).normalized()     # elbow bulge faces this way
	var x := y.cross(z).normalized()
	var basis := Basis(x, y, z).scaled(Vector3(1.0, dist, 1.0))
	_upper[side].global_transform = Transform(basis, from)

func _basis_facing(forward: Vector3, up_hint: Vector3) -> Basis:
	var f := forward.normalized()
	if f.length() < 0.001:
		f = Vector3.FORWARD
	var u := up_hint
	if abs(f.dot(u)) > 0.97:
		u = Vector3.FORWARD
	var x := u.cross(f).normalized()
	var y := f.cross(x).normalized()
	return Basis(x, y, -f)

func _set_hand_visible(side: String, value: bool) -> void:
	if not _hands.has(side):
		return
	var parts: Dictionary = _hands[side]
	for key in ["palm", "band", "thumb"]:
		if parts.has(key):
			parts[key].visible = value
	for f in parts["fingers"]:
		f.visible = value

func _update_hand_orientation(hand: HandController) -> void:
	if hand == null or not hand.is_inside_tree():
		return
	var pos := hand.get_hand_world_position()
	var forward := Vector3.FORWARD
	if hand.is_planted():
		forward = -hand.anchor_normal
	elif hand.shoulder != null:
		var d := pos - hand.shoulder.global_transform.origin
		if d.length() > 0.01:
			forward = d.normalized()
	var up_hint := Vector3.UP
	if hand.is_planted():
		up_hint = Vector3.UP
	hand.global_transform = Transform(_basis_facing(forward, up_hint), pos)

func _update_fingers(side: String, hand: HandController) -> void:
	if not _hands.has(side) or hand == null:
		return
	var parts: Dictionary = _hands[side]
	var curl := 0.0
	if hand.state == HandController.State.PLANTED:
		curl = -1.05
	elif hand.state == HandController.State.CONTACT:
		curl = -0.45
	elif hand.state == HandController.State.REACHING:
		curl = -0.15
	for f in parts["fingers"]:
		f.rotation.x = lerp(f.rotation.x, curl, 0.3)
	parts["thumb"].rotation.x = lerp(parts["thumb"].rotation.x, curl * 0.6, 0.3)
	if hand.state == HandController.State.FREE:
		var sway := sin(_time * 2.2 + (0.0 if side == "left" else 1.4)) * 0.004
		parts["palm"].translation.y = sway

func get_head_anchor() -> Spatial:
	return head
