extends MapBuilder
# MAP 1 - FOREST. 100 x 100 m outdoor map: 12 climbable trees, 20 loose
# branches, 8 elevated platforms, 15 rocks, 3 tunnels, 2 bridges, a central
# clearing and a hidden grove. Beginner routes stay low, hard routes go high.

const SIZE := 100.0
const TRUNK_COLOR := Color(0.34, 0.23, 0.15)
const BRANCH_COLOR := Color(0.40, 0.28, 0.18)
const LEAF_COLOR := Color(0.22, 0.44, 0.20)
const ROCK_COLOR := Color(0.44, 0.45, 0.46)
const WOOD_COLOR := Color(0.52, 0.37, 0.22)
const GRASS_COLOR := Color(0.24, 0.42, 0.20)

func _ready() -> void:
	map_id = "forest"
	kill_height = -18.0
	begin(20261214)
	setup_environment(Color(0.55, 0.72, 0.86), Color(0.62, 0.70, 0.72), 1.05, true, Color(0.62, 0.72, 0.80), 150.0)
	ground_plane(Vector2(SIZE, SIZE), GRASS_COLOR, "grass")
	boundary_walls(SIZE * 0.5, 14.0, Color(0.30, 0.34, 0.26))
	_build_trees()
	_build_branches()
	_build_platforms()
	_build_rocks()
	_build_tunnels()
	_build_bridges()
	_build_hidden_area()
	_build_decor()
	_build_lighting()
	_build_spawns()
	finish()

func _build_trees() -> void:
	for i in range(12):
		var angle := TAU * float(i) / 12.0 + rng.randf_range(-0.18, 0.18)
		var radius := rng.randf_range(16.0, 44.0)
		var pos := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		_make_tree(pos, rng.randf_range(0.85, 1.35))

func _make_tree(pos: Vector3, scale_factor: float) -> void:
	var trunk_height := 9.0 * scale_factor
	solid_cylinder(0.55 * scale_factor, trunk_height, pos + Vector3(0, trunk_height * 0.5, 0), TRUNK_COLOR, "wood", 8)
	# Climbable branches spiralling up the trunk: the hard route.
	var branch_count := 5
	for b in range(branch_count):
		var h := 1.8 + b * (trunk_height - 2.6) / float(branch_count)
		var a := rng.randf_range(0, TAU)
		var dir := Vector3(cos(a), 0, sin(a))
		var length := rng.randf_range(2.2, 3.6) * scale_factor
		var offset := dir * (0.5 * scale_factor + length * 0.5)
		solid_box(Vector3(0.30, 0.26, length), pos + offset + Vector3(0, h, 0), BRANCH_COLOR, "wood", Vector3(0, rad2deg(-a), rng.randf_range(-9, 9)))
	# Leaf canopy (visual only, keeps physics light).
	for c in range(3):
		var ca := rng.randf_range(0, TAU)
		deco_sphere(2.1 * scale_factor, pos + Vector3(cos(ca) * 1.1, trunk_height + rng.randf_range(-0.6, 1.2), sin(ca) * 1.1), LEAF_COLOR, 6)
	deco_sphere(1.5 * scale_factor, pos + Vector3(0, trunk_height + 1.4, 0), LEAF_COLOR.darkened(0.1), 6)

func _build_branches() -> void:
	# 20 loose climbable branches and fallen logs across the map.
	for i in range(20):
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(8.0, 42.0)
		var pos := Vector3(cos(a) * r, 0.0, sin(a) * r)
		var yaw := rng.randf_range(0, 360)
		if i < 8:
			# Raised branch: a stepping stone between trees.
			solid_box(Vector3(0.36, 0.30, 4.2), pos + Vector3(0, rng.randf_range(2.0, 5.0), 0), BRANCH_COLOR, "wood", Vector3(0, yaw, rng.randf_range(-4, 4)))
		else:
			solid_box(Vector3(0.42, 0.42, rng.randf_range(3.0, 5.5)), pos + Vector3(0, 0.25, 0), BRANCH_COLOR, "wood", Vector3(0, yaw, 0))

func _build_platforms() -> void:
	var heights := [3.2, 4.0, 5.5, 6.4, 7.2, 4.8, 8.0, 6.0]
	for i in range(8):
		var a := TAU * float(i) / 8.0 + 0.3
		var r := rng.randf_range(12.0, 30.0)
		var pos := Vector3(cos(a) * r, heights[i], sin(a) * r)
		var size := Vector3(rng.randf_range(3.5, 5.5), 0.4, rng.randf_range(3.5, 5.5))
		solid_box(size, pos, WOOD_COLOR, "wood")
		# Support posts keep the silhouette readable and give another route.
		for corner in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
			var off := Vector3(corner.x * (size.x * 0.5 - 0.3), 0, corner.z * (size.z * 0.5 - 0.3))
			solid_box(Vector3(0.24, pos.y, 0.24), Vector3(pos.x + off.x, pos.y * 0.5, pos.z + off.z), WOOD_COLOR.darkened(0.15), "wood")
		# A ladder-like ledge on one side: beginner-friendly climbing aid.
		solid_box(Vector3(1.2, 0.18, 0.5), Vector3(pos.x, pos.y - 0.9, pos.z + size.z * 0.5 + 0.3), WOOD_COLOR, "wood")

func _build_rocks() -> void:
	for i in range(15):
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(6.0, 44.0)
		var radius := rng.randf_range(0.9, 2.6)
		var pos := Vector3(cos(a) * r, radius * 0.55, sin(a) * r)
		solid_sphere(radius, pos, ROCK_COLOR.darkened(rng.randf_range(0.0, 0.2)), "stone")
		if i % 3 == 0:
			solid_box(Vector3(radius * 1.2, 0.5, radius * 1.2), pos + Vector3(radius * 0.7, radius * 0.3, 0), ROCK_COLOR, "stone", Vector3(0, rng.randf_range(0, 60), 0))

func _build_tunnels() -> void:
	var tunnels := [Vector3(-26, 0, 8), Vector3(22, 0, -24), Vector3(4, 0, 34)]
	for t in tunnels:
		var length := 9.0
		var width := 2.4
		var height := 2.8
		var yaw := rng.randf_range(0, 360)
		var dir := Vector3(sin(deg2rad(yaw)), 0, cos(deg2rad(yaw)))
		var side := Vector3(dir.z, 0, -dir.x)
		var base: Vector3 = t
		solid_box(Vector3(1.0, height, length), base + side * (width * 0.5 + 0.5) + Vector3(0, height * 0.5, 0), Color(0.38, 0.36, 0.32), "stone", Vector3(0, yaw, 0))
		solid_box(Vector3(1.0, height, length), base - side * (width * 0.5 + 0.5) + Vector3(0, height * 0.5, 0), Color(0.38, 0.36, 0.32), "stone", Vector3(0, yaw, 0))
		solid_box(Vector3(width + 2.0, 0.5, length), base + Vector3(0, height, 0), Color(0.34, 0.33, 0.30), "stone", Vector3(0, yaw, 0))
		# Mossy boulders on the tunnel roof, climbable from above.
		solid_sphere(1.2, base + Vector3(0, height + 1.0, length * 0.25), ROCK_COLOR, "stone")

func _build_bridges() -> void:
	var pairs := [[Vector3(-14, 4.0, -10), Vector3(-4, 4.0, -26)], [Vector3(18, 5.5, 16), Vector3(30, 5.5, 24)]]
	for pair in pairs:
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		var mid := (a + b) * 0.5
		var length := a.distance_to(b)
		var yaw := rad2deg(atan2(b.x - a.x, b.z - a.z))
		solid_box(Vector3(2.0, 0.28, length), mid, WOOD_COLOR.lightened(0.05), "wood", Vector3(0, yaw, 0))
		# Hand rails: climbable and stop accidental falls.
		var side := Vector3(cos(deg2rad(yaw)), 0, -sin(deg2rad(yaw)))
		solid_box(Vector3(0.16, 1.0, length), mid + side * 1.0 + Vector3(0, 0.6, 0), WOOD_COLOR.darkened(0.2), "wood", Vector3(0, yaw, 0))
		solid_box(Vector3(0.16, 1.0, length), mid - side * 1.0 + Vector3(0, 0.6, 0), WOOD_COLOR.darkened(0.2), "wood", Vector3(0, yaw, 0))

func _build_hidden_area() -> void:
	# Hidden grove behind a rock wall at the north-west corner.
	var base := Vector3(-40, 0, -40)
	for i in range(6):
		var a := TAU * float(i) / 6.0
		solid_sphere(2.2, base + Vector3(cos(a) * 6.0, 1.2, sin(a) * 6.0), ROCK_COLOR.darkened(0.1), "stone")
	solid_box(Vector3(4.0, 0.4, 4.0), base + Vector3(0, 2.6, 0), WOOD_COLOR, "wood")
	solid_box(Vector3(0.3, 2.6, 0.3), base + Vector3(-1.6, 1.3, -1.6), WOOD_COLOR.darkened(0.2), "wood")
	solid_box(Vector3(0.3, 2.6, 0.3), base + Vector3(1.6, 1.3, 1.6), WOOD_COLOR.darkened(0.2), "wood")
	deco_cylinder(1.4, 3.2, base + Vector3(0, 4.4, 0), Color(0.90, 0.85, 0.55), Vector3(0, 0, 0))
	add_omni(base + Vector3(0, 4.0, 0), Color(1.0, 0.86, 0.55), 1.1, 14.0)

func _build_decor() -> void:
	for i in range(140):
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(2.0, 48.0)
		var pos := Vector3(cos(a) * r, 0.12, sin(a) * r)
		deco_box(Vector3(0.10, rng.randf_range(0.25, 0.6), 0.10), pos, GRASS_COLOR.lightened(rng.randf_range(0.0, 0.2)), Vector3(0, rng.randf_range(0, 360), 0))
	for i in range(24):
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(5.0, 45.0)
		deco_cylinder(rng.randf_range(0.4, 0.9), rng.randf_range(0.8, 1.6), Vector3(cos(a) * r, 0.3, sin(a) * r), Color(0.30, 0.34, 0.22), Vector3(0, 0, 0))

func _build_lighting() -> void:
	add_sun(Vector3(-52, -38, 0), Color(1.0, 0.95, 0.84), 1.15)

func _build_spawns() -> void:
	for i in range(10):
		var a := TAU * float(i) / 10.0
		add_spawn(Vector3(cos(a) * 7.0, 1.2, sin(a) * 7.0))
	add_spawn(Vector3(0, 1.4, 0))
