extends Spatial
class_name MapBuilder
# Shared construction kit for the three maps.
# Collision is real per-object StaticBodies, but *visuals are merged*: every box,
# cylinder and sphere is baked into one surface per colour, so a whole map draws
# in roughly one call per material instead of one per object.

var rng := RandomNumberGenerator.new()
var spawn_points: Array = []
var geometry: Spatial
var lighting: Spatial
var decorations: Spatial
var physics_count := 0
var mesh_count := 0
var kill_height := -30.0
var map_id := "forest"

var _tools := {}
var _colors := {}
var _finished := false

func begin(seed_value: int) -> void:
	rng.seed = seed_value
	geometry = Spatial.new()
	geometry.name = "Geometry"
	add_child(geometry)
	decorations = Spatial.new()
	decorations.name = "Decorations"
	add_child(decorations)
	lighting = Spatial.new()
	lighting.name = "Lighting"
	add_child(lighting)

# --- merge buffer -------------------------------------------------------------
func _tool(color: Color) -> SurfaceTool:
	# Quantise so tiny per-object colour jitter does not create extra surfaces.
	var q := Color(round(color.r * 6.0) / 6.0, round(color.g * 6.0) / 6.0, round(color.b * 6.0) / 6.0, 1.0)
	color = q
	var key := color.to_html()
	if not _tools.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[key] = st
		_colors[key] = color
	return _tools[key]

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	st.add_normal(n)
	st.add_vertex(a)
	st.add_normal(n)
	st.add_vertex(b)
	st.add_normal(n)
	st.add_vertex(c)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	_tri(st, a, b, c, n)
	_tri(st, a, c, d, n)

# Bakes a box into the merge buffer. `xf` places and rotates it.
func _bake_box(size: Vector3, xf: Transform, color: Color) -> void:
	var st := _tool(color)
	var h := size * 0.5
	var p := [
		xf.xform(Vector3(-h.x, -h.y, -h.z)), xf.xform(Vector3(h.x, -h.y, -h.z)),
		xf.xform(Vector3(h.x, -h.y, h.z)), xf.xform(Vector3(-h.x, -h.y, h.z)),
		xf.xform(Vector3(-h.x, h.y, -h.z)), xf.xform(Vector3(h.x, h.y, -h.z)),
		xf.xform(Vector3(h.x, h.y, h.z)), xf.xform(Vector3(-h.x, h.y, h.z)),
	]
	var bx := xf.basis.x.normalized()
	var by := xf.basis.y.normalized()
	var bz := xf.basis.z.normalized()
	_quad(st, p[4], p[5], p[6], p[7], by)
	_quad(st, p[3], p[2], p[1], p[0], -by)
	_quad(st, p[0], p[1], p[5], p[4], -bz)
	_quad(st, p[2], p[3], p[7], p[6], bz)
	_quad(st, p[1], p[2], p[6], p[5], bx)
	_quad(st, p[3], p[0], p[4], p[7], -bx)

func _bake_cylinder(radius: float, height: float, xf: Transform, color: Color, sides := 8) -> void:
	var st := _tool(color)
	var top := height * 0.5
	var bottom := -height * 0.5
	var ring_top := []
	var ring_bottom := []
	for i in range(sides):
		var a := TAU * float(i) / float(sides)
		var d := Vector3(cos(a) * radius, 0, sin(a) * radius)
		ring_top.append(xf.xform(d + Vector3(0, top, 0)))
		ring_bottom.append(xf.xform(d + Vector3(0, bottom, 0)))
	for i in range(sides):
		var j := (i + 1) % sides
		var mid: Vector3 = (ring_top[i] + ring_top[j] + ring_bottom[i] + ring_bottom[j]) * 0.25
		var n: Vector3 = (mid - xf.origin)
		n.y = 0.0
		n = n.normalized() if n.length() > 0.001 else Vector3.UP
		_quad(st, ring_bottom[i], ring_bottom[j], ring_top[j], ring_top[i], n)
		_tri(st, ring_top[i], ring_top[j], xf.xform(Vector3(0, top, 0)), xf.basis.y.normalized())
		_tri(st, ring_bottom[j], ring_bottom[i], xf.xform(Vector3(0, bottom, 0)), -xf.basis.y.normalized())

func _bake_sphere(radius: float, center: Vector3, color: Color, segments := 7, rings := 4) -> void:
	var st := _tool(color)
	for r in range(rings):
		var v0 := PI * float(r) / float(rings)
		var v1 := PI * float(r + 1) / float(rings)
		for s in range(segments):
			var u0 := TAU * float(s) / float(segments)
			var u1 := TAU * float(s + 1) / float(segments)
			var p0 := center + Vector3(sin(v0) * cos(u0), cos(v0), sin(v0) * sin(u0)) * radius
			var p1 := center + Vector3(sin(v0) * cos(u1), cos(v0), sin(v0) * sin(u1)) * radius
			var p2 := center + Vector3(sin(v1) * cos(u1), cos(v1), sin(v1) * sin(u1)) * radius
			var p3 := center + Vector3(sin(v1) * cos(u0), cos(v1), sin(v1) * sin(u0)) * radius
			var n := ((p0 + p1 + p2 + p3) * 0.25 - center).normalized()
			_tri(st, p0, p1, p2, n)
			_tri(st, p0, p2, p3, n)

# Builds the merged meshes. Call once, after the map has placed everything.
func finish() -> void:
	if _finished:
		return
	_finished = true
	var root := Spatial.new()
	root.name = "MergedMeshes"
	geometry.add_child(root)
	for key in _tools.keys():
		var st: SurfaceTool = _tools[key]
		var mesh: ArrayMesh = st.commit()
		if mesh == null:
			continue
		var mi := MeshInstance.new()
		mi.mesh = mesh
		mi.material_override = Helpers.material(_colors[key])
		root.add_child(mi)
		mesh_count += 1
	_tools.clear()

# --- collision + visual helpers ----------------------------------------------
func solid_box(size: Vector3, pos: Vector3, color: Color, surface := "stone", rot_degrees := Vector3.ZERO) -> StaticBody:
	var body := StaticBody.new()
	body.collision_layer = Constants.LAYER_WORLD
	body.collision_mask = 0
	body.translation = pos
	body.rotation_degrees = rot_degrees
	body.set_meta("surface", surface)
	var shape := CollisionShape.new()
	var box := BoxShape.new()
	box.extents = size * 0.5
	shape.shape = box
	body.add_child(shape)
	geometry.add_child(body)
	physics_count += 1
	_bake_box(size, Transform(Basis(Vector3(deg2rad(rot_degrees.x), deg2rad(rot_degrees.y), deg2rad(rot_degrees.z))), pos), color)
	return body

func solid_cylinder(radius: float, height: float, pos: Vector3, color: Color, surface := "wood", sides := 8) -> StaticBody:
	var body := StaticBody.new()
	body.collision_layer = Constants.LAYER_WORLD
	body.collision_mask = 0
	body.translation = pos
	body.set_meta("surface", surface)
	var shape := CollisionShape.new()
	var cyl := CylinderShape.new()
	cyl.radius = radius
	cyl.height = height
	shape.shape = cyl
	body.add_child(shape)
	geometry.add_child(body)
	physics_count += 1
	_bake_cylinder(radius, height, Transform(Basis(), pos), color, sides)
	return body

func solid_sphere(radius: float, pos: Vector3, color: Color, surface := "stone") -> StaticBody:
	var body := StaticBody.new()
	body.collision_layer = Constants.LAYER_WORLD
	body.collision_mask = 0
	body.translation = pos
	body.set_meta("surface", surface)
	var shape := CollisionShape.new()
	var sph := SphereShape.new()
	sph.radius = radius
	shape.shape = sph
	body.add_child(shape)
	geometry.add_child(body)
	physics_count += 1
	_bake_sphere(radius, pos, color)
	return body

func deco_box(size: Vector3, pos: Vector3, color: Color, rot_degrees := Vector3.ZERO) -> void:
	_bake_box(size, Transform(Basis(Vector3(deg2rad(rot_degrees.x), deg2rad(rot_degrees.y), deg2rad(rot_degrees.z))), pos), color)

func deco_sphere(radius: float, pos: Vector3, color: Color, segments := 6) -> void:
	_bake_sphere(radius, pos, color, segments, 3)

func deco_cylinder(radius: float, height: float, pos: Vector3, color: Color, rot_degrees := Vector3.ZERO) -> void:
	var basis := Basis(Vector3.RIGHT, deg2rad(rot_degrees.x)) * Basis(Vector3.UP, deg2rad(rot_degrees.y))
	_bake_cylinder(radius, height, Transform(basis, pos), color, 6)

func add_spawn(pos: Vector3) -> void:
	spawn_points.append(pos)

func add_omni(pos: Vector3, color: Color, energy: float, range_m: float) -> OmniLight:
	var light := OmniLight.new()
	light.translation = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = range_m
	light.shadow_enabled = Constants.shadow_level != "Off" and Constants.graphics_quality in ["Medium", "High"]
	lighting.add_child(light)
	light.add_to_group("map_light")
	return light

func add_sun(rotation_deg: Vector3, color: Color, energy: float) -> DirectionalLight:
	var sun := DirectionalLight.new()
	sun.rotation_degrees = rotation_deg
	sun.light_color = color
	sun.light_energy = energy
	sun.shadow_enabled = Constants.shadow_level != "Off"
	sun.directional_shadow_mode = DirectionalLight.SHADOW_PARALLEL_2_SPLITS if Constants.shadow_level == "Medium" else DirectionalLight.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	lighting.add_child(sun)
	sun.add_to_group("map_light")
	return sun

func ground_plane(size: Vector2, color: Color, surface: String, y := 0.0) -> StaticBody:
	return solid_box(Vector3(size.x, 1.0, size.y), Vector3(0, y - 0.5, 0), color, surface)

func boundary_walls(half: float, height: float, color: Color) -> void:
	var t := 2.0
	solid_box(Vector3(half * 2.0, height, t), Vector3(0, height * 0.5, -half), color, "stone")
	solid_box(Vector3(half * 2.0, height, t), Vector3(0, height * 0.5, half), color, "stone")
	solid_box(Vector3(t, height, half * 2.0), Vector3(-half, height * 0.5, 0), color, "stone")
	solid_box(Vector3(t, height, half * 2.0), Vector3(half, height * 0.5, 0), color, "stone")

func get_spawn_points() -> Array:
	return spawn_points

func get_kill_height() -> float:
	return kill_height

func get_map_id() -> String:
	return map_id

func get_stats() -> Dictionary:
	return {"physics_objects": physics_count, "draw_surfaces": mesh_count, "map": map_id}

func setup_environment(bg_color: Color, ambient_color: Color, ambient_energy: float, fog_enabled: bool, fog_color: Color, fog_depth: float) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg_color
	env.ambient_light_color = ambient_color
	env.ambient_light_energy = ambient_energy
	env.ambient_light_sky_contribution = 0.0
	env.fog_enabled = fog_enabled
	env.fog_color = fog_color
	env.fog_depth_begin = fog_depth * 0.25
	env.fog_depth_end = fog_depth
	env.fog_sun_amount = 0.0
	we.environment = env
	add_child(we)
