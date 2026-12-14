extends MapBuilder
# MAP 3 - CITY. 100 x 100 m abandoned urban map: 10 buildings, 12 rooftop
# platforms, 10 connecting platforms, 15 climbable walls, 5 alleys, 2 sky
# bridges, 3 elevated routes and a central plaza.

const SIZE := 100.0
const ASPHALT := Color(0.20, 0.21, 0.23)
const CONCRETE := Color(0.44, 0.45, 0.47)
const CONCRETE_DARK := Color(0.33, 0.34, 0.36)
const METAL := Color(0.42, 0.45, 0.48)
const ACCENT := Color(0.55, 0.30, 0.24)

func _ready() -> void:
	map_id = "city"
	kill_height = -18.0
	begin(424242)
	setup_environment(Color(0.42, 0.47, 0.56), Color(0.55, 0.57, 0.62), 0.9, true, Color(0.55, 0.58, 0.64), 160.0)
	ground_plane(Vector2(SIZE, SIZE), ASPHALT, "stone")
	boundary_walls(SIZE * 0.5, 20.0, CONCRETE_DARK)
	_build_buildings()
	_build_rooftops()
	_build_connecting_platforms()
	_build_climbable_walls()
	_build_plaza()
	_build_bridges()
	_build_decor()
	_build_lighting()
	_build_spawns()
	finish()

func _build_buildings() -> void:
	# 10 buildings, five per side of the plaza, leaving 5 alleys between them.
	var layout := [
		[Vector3(-30, 0, -30), Vector3(16, 12, 14)],
		[Vector3(-30, 0, -6), Vector3(14, 18, 12)],
		[Vector3(-32, 0, 20), Vector3(18, 9, 16)],
		[Vector3(-8, 0, -34), Vector3(12, 15, 14)],
		[Vector3(12, 0, -32), Vector3(14, 21, 12)],
		[Vector3(30, 0, -26), Vector3(16, 11, 16)],
		[Vector3(32, 0, 2), Vector3(14, 17, 14)],
		[Vector3(28, 0, 26), Vector3(18, 13, 14)],
		[Vector3(2, 0, 30), Vector3(14, 19, 16)],
		[Vector3(-22, 0, 32), Vector3(16, 10, 14)],
	]
	for b in layout:
		var pos: Vector3 = b[0]
		var size: Vector3 = b[1]
		solid_box(size, pos + Vector3(0, size.y * 0.5, 0), CONCRETE, "stone")
		# Window bands: visual only, they break up the flat facades.
		var floors := int(size.y / 3.0)
		for f in range(floors):
			var y := 2.0 + f * 3.0
			deco_box(Vector3(size.x * 0.86, 0.8, 0.1), pos + Vector3(0, y, size.z * 0.5 + 0.06), Color(0.16, 0.18, 0.22))
			deco_box(Vector3(size.x * 0.86, 0.8, 0.1), pos + Vector3(0, y, -size.z * 0.5 - 0.06), Color(0.16, 0.18, 0.22))
			deco_box(Vector3(0.1, 0.8, size.z * 0.86), pos + Vector3(size.x * 0.5 + 0.06, y, 0), Color(0.16, 0.18, 0.22))
			deco_box(Vector3(0.1, 0.8, size.z * 0.86), pos + Vector3(-size.x * 0.5 - 0.06, y, 0), Color(0.16, 0.18, 0.22))

func _build_rooftops() -> void:
	# 12 rooftop platforms: AC units, water tanks and helipads that reward climbing.
	var roofs := [Vector3(-30, 12, -30), Vector3(-30, 18, -6), Vector3(-32, 9, 20), Vector3(-8, 15, -34), Vector3(12, 21, -32), Vector3(30, 11, -26)]
	for r in roofs:
		solid_box(Vector3(3.0, 1.2, 3.0), r + Vector3(2.0, 0.6, 2.0), METAL, "metal")
		solid_cylinder(1.2, 2.4, r + Vector3(-3.0, 1.2, 2.5), METAL.darkened(0.1), "metal", 8)
	for i in range(6):
		var a := TAU * float(i) / 6.0
		var pos := Vector3(cos(a) * 12.0, rng.randf_range(8.0, 16.0), sin(a) * 12.0)
		solid_box(Vector3(5.0, 0.4, 5.0), pos, CONCRETE_DARK, "stone")
		solid_box(Vector3(0.9, 0.9, 0.9), pos + Vector3(1.4, 0.65, 0), METAL, "metal")

func _build_connecting_platforms() -> void:
	for i in range(10):
		var a := TAU * float(i) / 10.0
		var r := rng.randf_range(10.0, 26.0)
		var y := rng.randf_range(4.0, 14.0)
		var pos := Vector3(cos(a) * r, y, sin(a) * r)
		solid_box(Vector3(4.0, 0.4, 4.0), pos, METAL, "metal", Vector3(0, rng.randf_range(0, 90), 0))
		solid_box(Vector3(0.18, 1.0, 4.0), pos + Vector3(1.9, 0.6, 0), METAL.darkened(0.2), "metal", Vector3(0, rng.randf_range(0, 90), 0))

func _build_climbable_walls() -> void:
	# 15 ledged wall panels bolted onto building faces: the climbing routes.
	var faces := [
		[Vector3(-21.5, 6, -30), 0], [Vector3(-21.5, 9, -30), 0],
		[Vector3(-22.5, 6, -6), 0], [Vector3(-22.5, 12, -6), 0],
		[Vector3(-22.5, 4, 20), 0], [Vector3(2, 5, -26.5), 0],
		[Vector3(12, 8, -25.5), 0], [Vector3(21.5, 5, -26), 0],
		[Vector3(24.5, 7, 2), 0], [Vector3(18.5, 5, 26), 0],
		[Vector3(2, 6, 21.5), 0], [Vector3(-13.5, 5, 32), 0],
		[Vector3(-30, 3, -22.5), 90], [Vector3(-8, 4, -26.5), 90],
		[Vector3(12, 10, -25.5), 90],
	]
	for f in faces:
		var p: Vector3 = f[0]
		var yaw: float = f[1]
		solid_box(Vector3(4.0, 0.35, 0.8), p, ACCENT, "metal", Vector3(0, yaw, 0))
		solid_box(Vector3(0.6, 0.6, 0.6), p + Vector3(1.4, 1.2, 0), METAL, "metal", Vector3(0, yaw, 0))

func _build_plaza() -> void:
	solid_box(Vector3(24.0, 0.3, 24.0), Vector3(0, 0.15, 0), CONCRETE_DARK, "stone")
	solid_cylinder(3.0, 1.2, Vector3(0, 0.9, 0), CONCRETE, "stone", 12)
	solid_cylinder(0.6, 4.0, Vector3(0, 3.0, 0), Color(0.35, 0.45, 0.55), "metal", 8)
	solid_box(Vector3(1.6, 1.6, 1.6), Vector3(0, 5.6, 0), Color(0.35, 0.55, 0.7), "metal")
	for i in range(4):
		var a := TAU * float(i) / 4.0 + 0.4
		solid_box(Vector3(2.0, 0.5, 0.6), Vector3(cos(a) * 6.0, 0.5, sin(a) * 6.0), CONCRETE, "stone", Vector3(0, rad2deg(a), 0))

func _build_bridges() -> void:
	var bridges := [[Vector3(-24, 12, -30), Vector3(-14, 12, -30)], [Vector3(16, 17, 2), Vector3(16, 17, 14)]]
	for b in bridges:
		var a: Vector3 = b[0]
		var c: Vector3 = b[1]
		var mid := (a + c) * 0.5
		var length := a.distance_to(c)
		var yaw := rad2deg(atan2(c.x - a.x, c.z - a.z))
		solid_box(Vector3(2.4, 0.3, length), mid, METAL, "metal", Vector3(0, yaw, 0))
		solid_box(Vector3(0.12, 1.1, length), mid + Vector3(1.1, 0.6, 0), METAL.darkened(0.2), "metal", Vector3(0, yaw, 0))
		solid_box(Vector3(0.12, 1.1, length), mid - Vector3(1.1, 0.6, 0), METAL.darkened(0.2), "metal", Vector3(0, yaw, 0))

func _build_decor() -> void:
	for i in range(40):
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(6.0, 44.0)
		var pos := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if abs(pos.x) < 12.0 and abs(pos.z) < 12.0:
			continue
		if i % 4 == 0:
			solid_box(Vector3(1.2, 1.0, 0.7), pos + Vector3(0, 0.5, 0), Color(0.30, 0.32, 0.30), "metal", Vector3(0, rng.randf_range(0, 360), 0))
		else:
			deco_box(Vector3(rng.randf_range(0.6, 1.4), rng.randf_range(0.4, 0.9), rng.randf_range(0.6, 1.4)), pos + Vector3(0, 0.3, 0), Color(0.28, 0.29, 0.30), Vector3(0, rng.randf_range(0, 360), 0))
	for i in range(8):
		var a := TAU * float(i) / 8.0
		var p := Vector3(cos(a) * 16.0, 0.0, sin(a) * 16.0)
		solid_cylinder(0.18, 6.0, p + Vector3(0, 3.0, 0), METAL.darkened(0.1), "metal", 6)
		add_omni(p + Vector3(0, 6.0, 0), Color(1.0, 0.85, 0.6), 0.9, 16.0)

func _build_lighting() -> void:
	add_sun(Vector3(-45, -55, 0), Color(0.95, 0.93, 0.88), 1.0)

func _build_spawns() -> void:
	for i in range(10):
		var a := TAU * float(i) / 10.0
		add_spawn(Vector3(cos(a) * 8.0, 1.2, sin(a) * 8.0))
	add_spawn(Vector3(0, 1.4, 0))
