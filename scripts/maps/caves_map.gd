extends MapBuilder
# MAP 2 - CAVES. 80 x 80 m underground map: interconnected tunnels, 6 large
# climbing walls, 10 rock platforms, 5 narrow passages, 3 elevated areas,
# 2 hidden rooms, stalactites and stalagmites. Dark but never unreadable.

const SIZE := 80.0
const ROCK := Color(0.34, 0.33, 0.36)
const ROCK_LIGHT := Color(0.44, 0.43, 0.47)
const MOSS := Color(0.24, 0.32, 0.24)

func _ready() -> void:
	map_id = "caves"
	kill_height = -18.0
	begin(777001)
	setup_environment(Color(0.10, 0.11, 0.14), Color(0.55, 0.60, 0.72), 1.15, true, Color(0.10, 0.11, 0.14), 80.0)
	ground_plane(Vector2(SIZE, SIZE), ROCK, "stone")
	boundary_walls(SIZE * 0.5, 16.0, ROCK)
	solid_box(Vector3(SIZE, 1.0, SIZE), Vector3(0, 15.0, 0), ROCK.darkened(0.3), "stone")
	_build_tunnels()
	_build_climbing_walls()
	_build_platforms()
	_build_hidden_rooms()
	_build_stalactites()
	_build_decor()
	_build_lighting()
	_build_spawns()
	finish()

func _build_tunnels() -> void:
	# Wall segments laid out as corridors, leaving 5 narrow passages between them.
	var corridors := [
		[Vector3(-30, 0, -20), Vector3(28, 6, 1.5)],
		[Vector3(-30, 0, 6), Vector3(22, 6, 1.5)],
		[Vector3(-14, 0, -34), Vector3(1.5, 6, 26)],
		[Vector3(10, 0, -30), Vector3(1.5, 6, 22)],
		[Vector3(-4, 0, 16), Vector3(30, 6, 1.5)],
		[Vector3(26, 0, -8), Vector3(1.5, 6, 28)],
	]
	for c in corridors:
		solid_box(c[1], c[0] + Vector3(0, 3.0, 0), ROCK_LIGHT, "stone")
	# Narrow passages: gaps between paired wall blocks, 1.1 m wide.
	var passages := [Vector3(-8, 0, -8), Vector3(4, 0, 2), Vector3(-18, 0, 12), Vector3(16, 0, 10), Vector3(-2, 0, -24)]
	for p in passages:
		solid_box(Vector3(3.0, 7.0, 1.2), p + Vector3(-2.2, 3.5, 0), ROCK_LIGHT, "stone")
		solid_box(Vector3(3.0, 7.0, 1.2), p + Vector3(2.2, 3.5, 0), ROCK_LIGHT, "stone")
		solid_box(Vector3(7.4, 1.2, 1.2), p + Vector3(0, 7.0, 0), ROCK_LIGHT.darkened(0.15), "stone")

func _build_climbing_walls() -> void:
	var spots := [Vector3(-34, 0, 0), Vector3(34, 0, 4), Vector3(0, 0, -36), Vector3(0, 0, 36), Vector3(-24, 0, 28), Vector3(24, 0, -28)]
	for i in range(spots.size()):
		var p: Vector3 = spots[i]
		var height := 12.0
		solid_box(Vector3(9.0, height, 1.6), p + Vector3(0, height * 0.5, 0), ROCK_LIGHT, "stone")
		# Ledges make the wall climbable in stages and read as hand holds.
		for h in range(4):
			var y := 2.0 + h * 2.6
			solid_box(Vector3(9.2, 0.28, 0.9), p + Vector3(rng.randf_range(-1.0, 1.0), y, 1.1), MOSS, "stone")
		solid_box(Vector3(4.0, 0.4, 3.0), p + Vector3(0, height + 0.2, 1.6), ROCK_LIGHT.darkened(0.1), "stone")

func _build_platforms() -> void:
	for i in range(10):
		var a := TAU * float(i) / 10.0 + 0.4
		var r := rng.randf_range(8.0, 26.0)
		var y := rng.randf_range(2.5, 9.0)
		var pos := Vector3(cos(a) * r, y, sin(a) * r)
		var size := Vector3(rng.randf_range(3.0, 5.0), 0.5, rng.randf_range(3.0, 5.0))
		solid_box(size, pos, ROCK_LIGHT, "stone", Vector3(rng.randf_range(-3, 3), rng.randf_range(0, 90), rng.randf_range(-3, 3)))
		if i % 2 == 0:
			solid_cylinder(0.6, y, Vector3(pos.x, y * 0.5, pos.z), ROCK.darkened(0.1), "stone", 6)

func _build_hidden_rooms() -> void:
	var rooms := [Vector3(-30, 0, -30), Vector3(30, 0, 30)]
	for r in rooms:
		# Enclosed room with one climbable entry shaft.
		solid_box(Vector3(10.0, 0.4, 10.0), r + Vector3(0, 0.2, 0), MOSS.darkened(0.2), "stone")
		for corner in [Vector3(-5, 0, -5), Vector3(5, 0, -5), Vector3(-5, 0, 5), Vector3(5, 0, 5)]:
			solid_box(Vector3(0.8, 5.0, 0.8), r + corner + Vector3(0, 2.5, 0), ROCK_LIGHT, "stone")
		solid_box(Vector3(10.0, 0.6, 10.0), r + Vector3(0, 5.2, 0), ROCK_LIGHT.darkened(0.2), "stone")
		solid_box(Vector3(3.0, 0.4, 3.0), r + Vector3(0, 2.2, 0), ROCK_LIGHT, "stone")
		add_omni(r + Vector3(0, 3.0, 0), Color(0.5, 0.9, 1.0), 1.0, 12.0)

func _build_stalactites() -> void:
	for i in range(26):
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(3.0, 36.0)
		var pos := Vector3(cos(a) * r, 0.0, sin(a) * r)
		var h := rng.randf_range(1.2, 3.4)
		deco_cylinder(h * 0.25, h, pos + Vector3(0, h * 0.5, 0), ROCK_LIGHT.darkened(0.05), Vector3(0, 0, 0))
	for i in range(18):
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(3.0, 36.0)
		var pos := Vector3(cos(a) * r, 14.4, sin(a) * r)
		var h := rng.randf_range(1.0, 3.0)
		deco_cylinder(h * 0.22, h, pos - Vector3(0, h * 0.5, 0), ROCK_LIGHT.darkened(0.1), Vector3(180, 0, 0))
	# Stalagmite clusters are solid so they can be climbed.
	for i in range(12):
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(6.0, 32.0)
		solid_cylinder(rng.randf_range(0.5, 1.1), rng.randf_range(1.5, 3.5), Vector3(cos(a) * r, 1.0, sin(a) * r), ROCK_LIGHT, "stone", 6)

func _build_decor() -> void:
	for i in range(90):
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(2.0, 38.0)
		deco_sphere(rng.randf_range(0.2, 0.6), Vector3(cos(a) * r, rng.randf_range(0.1, 0.4), sin(a) * r), ROCK_LIGHT.darkened(0.1), 5)

func _build_lighting() -> void:
	# Crystal clusters light the cave so it is always navigable.
	var spots := [Vector3(0, 6, 0), Vector3(-20, 5, -10), Vector3(20, 6, 12), Vector3(-10, 5, 24), Vector3(12, 7, -22), Vector3(0, 4, 0)]
	for s in spots:
		add_omni(s, Color(0.45, 0.75, 1.0), 1.35, 22.0)
		deco_sphere(0.5, s - Vector3(0, 1.2, 0), Color(0.4, 0.8, 1.0), 5)
	add_sun(Vector3(-70, 20, 0), Color(0.45, 0.55, 0.75), 0.18)

func _build_spawns() -> void:
	for i in range(10):
		var a := TAU * float(i) / 10.0
		add_spawn(Vector3(cos(a) * 11.0, 1.4, sin(a) * 11.0))
	add_spawn(Vector3(0, 1.6, 0))
