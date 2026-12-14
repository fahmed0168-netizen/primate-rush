extends Reference
class_name CosmeticModels
# Original low-poly cosmetic meshes, built from primitives. No external models,
# no licensed assets. Every item returns an array of MeshInstance nodes already
# positioned relative to the head anchor.

static func build(item_id: String, color: Color) -> Array:
	match item_id:
		"hat_cap":
			return _hat_cap(color)
		"hat_top":
			return _hat_top(color)
		"hat_crown":
			return _hat_crown(color)
		"glasses_round":
			return _glasses_round(color)
		"glasses_square":
			return _glasses_square(color)
		"glasses_visor":
			return _glasses_visor(color)
		"head_band":
			return _head_band(color)
		"head_halo":
			return _head_halo(color)
		"extra_ears":
			return _extra_ears(color)
		"extra_leaves":
			return _extra_leaves(color)
		_:
			return []

static func _mesh(mesh: Mesh, color: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance:
	var mi := MeshInstance.new()
	mi.mesh = mesh
	mi.material_override = Helpers.material(color, 0.6)
	mi.translation = pos
	mi.rotation_degrees = rot
	return mi

static func _box(size: Vector3, color: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance:
	var m := CubeMesh.new()
	m.size = size
	return _mesh(m, color, pos, rot)

static func _cyl(r: float, h: float, color: Color, pos: Vector3, rot := Vector3.ZERO, sides := 8) -> MeshInstance:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = sides
	m.rings = 1
	return _mesh(m, color, pos, rot)

static func _sph(r: float, color: Color, pos: Vector3, seg := 6) -> MeshInstance:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = 3
	return _mesh(m, color, pos)

static func _cone(r: float, h: float, color: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 6
	m.rings = 1
	return _mesh(m, color, pos, rot)

static func _hat_cap(color: Color) -> Array:
	return [
		_cyl(0.24, 0.12, color, Vector3(0, 0.24, 0)),
		_box(Vector3(0.34, 0.04, 0.24), color.darkened(0.15), Vector3(0, 0.19, -0.14)),
	]

static func _hat_top(color: Color) -> Array:
	return [
		_cyl(0.30, 0.04, color.darkened(0.3), Vector3(0, 0.20, 0)),
		_cyl(0.16, 0.38, color.darkened(0.15), Vector3(0, 0.40, 0)),
		_cyl(0.17, 0.06, color.lightened(0.2), Vector3(0, 0.24, 0)),
	]

static func _hat_crown(color: Color) -> Array:
	var out := [_cyl(0.23, 0.14, color, Vector3(0, 0.25, 0))]
	for i in range(5):
		var a := TAU * float(i) / 5.0
		out.append(_cone(0.05, 0.14, color.lightened(0.2), Vector3(cos(a) * 0.18, 0.36, sin(a) * 0.18)))
	return out

static func _glasses_round(color: Color) -> Array:
	return [
		_cyl(0.075, 0.03, color, Vector3(-0.10, 0.02, -0.21), Vector3(90, 0, 0), 10),
		_cyl(0.075, 0.03, color, Vector3(0.10, 0.02, -0.21), Vector3(90, 0, 0), 10),
		_box(Vector3(0.07, 0.02, 0.02), color, Vector3(0, 0.02, -0.21)),
	]

static func _glasses_square(color: Color) -> Array:
	return [
		_box(Vector3(0.13, 0.09, 0.02), color, Vector3(-0.10, 0.02, -0.21)),
		_box(Vector3(0.13, 0.09, 0.02), color, Vector3(0.10, 0.02, -0.21)),
		_box(Vector3(0.06, 0.02, 0.02), color, Vector3(0, 0.02, -0.21)),
	]

static func _glasses_visor(color: Color) -> Array:
	return [
		_box(Vector3(0.44, 0.10, 0.03), color, Vector3(0, 0.04, -0.22)),
		_box(Vector3(0.06, 0.04, 0.10), color.darkened(0.2), Vector3(-0.22, 0.04, -0.14)),
		_box(Vector3(0.06, 0.04, 0.10), color.darkened(0.2), Vector3(0.22, 0.04, -0.14)),
	]

static func _head_band(color: Color) -> Array:
	return [_cyl(0.245, 0.06, color, Vector3(0, 0.13, 0), Vector3.ZERO, 10)]

static func _head_halo(color: Color) -> Array:
	var mi := _cyl(0.20, 0.03, color, Vector3(0, 0.40, 0), Vector3.ZERO, 12)
	mi.material_override = Helpers.emissive(color, 1.2)
	return [mi]

static func _extra_ears(color: Color) -> Array:
	return [
		_sph(0.10, color, Vector3(-0.25, 0.10, 0), 6),
		_sph(0.10, color, Vector3(0.25, 0.10, 0), 6),
	]

static func _extra_leaves(color: Color) -> Array:
	var out: Array = []
	for i in range(7):
		var a := TAU * float(i) / 7.0
		out.append(_cone(0.07, 0.16, color, Vector3(cos(a) * 0.20, 0.28, sin(a) * 0.20), Vector3(0, rad2deg(a), 20)))
	return out
