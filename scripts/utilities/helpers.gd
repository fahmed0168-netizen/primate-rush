extends Node
# Small shared utilities: materials, geometry, formatting, math.

var _material_cache := {}
var _font_cache := {}

func get_font(size: int) -> DynamicFont:
	if _font_cache.has(size):
		return _font_cache[size]
	var f := DynamicFont.new()
	var data := DynamicFontData.new()
	data.font_path = "res://assets/fonts/Roboto-Regular.ttf"
	f.font_data = data
	f.size = size
	f.use_filter = true
	_font_cache[size] = f
	return f

func get_bold_font(size: int) -> DynamicFont:
	var f := get_font(size)
	return f

func material(color: Color, roughness := 0.9, metallic := 0.0) -> SpatialMaterial:
	var key = "%s|%.2f|%.2f" % [color.to_html(), roughness, metallic]
	if _material_cache.has(key):
		return _material_cache[key]
	var m := SpatialMaterial.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.2 if metallic <= 0.0 else 0.6
	_material_cache[key] = m
	return m

func emissive(color: Color, energy := 1.0) -> SpatialMaterial:
	var m := SpatialMaterial.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy = energy
	return m

func box(size: Vector3, color: Color) -> MeshInstance:
	var mi := MeshInstance.new()
	var mesh := CubeMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material(color)
	return mi

func cylinder(radius: float, height: float, color: Color, sides := 8) -> MeshInstance:
	var mi := MeshInstance.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	mi.mesh = mesh
	mi.material_override = material(color)
	return mi

func sphere(radius: float, color: Color, segments := 8) -> MeshInstance:
	var mi := MeshInstance.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = max(2, segments / 2)
	mi.mesh = mesh
	mi.material_override = material(color)
	return mi

func clamp_length(v: Vector3, max_len: float) -> Vector3:
	var l := v.length()
	if l > max_len and l > 0.0001:
		return v * (max_len / l)
	return v

func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)

func smooth_toward(current: Vector3, target: Vector3, speed: float, delta: float) -> Vector3:
	return current.linear_interpolate(target, clamp(speed * delta, 0.0, 1.0))

func format_time(seconds: float) -> String:
	var s := int(max(0.0, seconds))
	return "%d:%02d" % [s / 60, s % 60]

func sanitize_name(raw: String) -> String:
	var cleaned := raw.strip_edges()
	cleaned = cleaned.replace("\n", " ").replace("\t", " ")
	if cleaned.length() == 0:
		cleaned = "Player"
	if cleaned.length() > Constants.MAX_PLAYER_NAME:
		cleaned = cleaned.substr(0, Constants.MAX_PLAYER_NAME)
	return cleaned

func random_spawn(rng: RandomNumberGenerator, points: Array) -> Vector3:
	if points.size() == 0:
		return Vector3(0, 2, 0)
	return points[rng.randi() % points.size()]
