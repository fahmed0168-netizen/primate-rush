extends Reference
class_name HandPhysics
# Physics queries used by the hand system: surface probing, sphere casting and
# ground checks. All functions are static helpers over a PhysicsDirectSpaceState.

# Finds the closest valid surface between two points for a hand of the given radius.
# Returns {} when nothing is hit, otherwise {position, normal, collider, surface, distance}.
static func probe_surface(space: PhysicsDirectSpaceState, from: Vector3, to: Vector3, radius: float, mask: int, exclude: Array) -> Dictionary:
	if space == null:
		return {}
	var ray := space.intersect_ray(from, to, exclude, mask, true, false)
	if ray.size() > 0:
		return {
			"position": ray.position,
			"normal": ray.normal,
			"collider": ray.collider,
			"surface": surface_of(ray.collider),
			"distance": from.distance_to(ray.position),
		}
	# Wide contact fallback: a sphere sweep finds surfaces a thin ray can miss
	# (branches, corners) and returns the safe contact point.
	var cast := sphere_cast(space, from, to, radius, mask, exclude)
	if cast.get("hit", false):
		return cast
	return {}

# Sphere cast from -> to. Returns {hit, position, normal, collider, surface, distance}.
static func sphere_cast(space: PhysicsDirectSpaceState, from: Vector3, to: Vector3, radius: float, mask: int, exclude: Array) -> Dictionary:
	if space == null:
		return {"hit": false}
	var steps := 6
	for i in range(1, steps + 1):
		var t := float(i) / float(steps)
		var p := from.linear_interpolate(to, t)
		var shape := SphereShape.new()
		shape.radius = radius
		var params := PhysicsShapeQueryParameters.new()
		params.set_shape(shape)
		params.transform = Transform(Basis(), p)
		params.collision_mask = mask
		params.exclude = exclude
		var hits: Array = space.intersect_shape(params, 1)
		if hits.size() > 0:
			var prev := from.linear_interpolate(to, float(i - 1) / float(steps))
			var ray := space.intersect_ray(prev, p, exclude, mask, true, false)
			var normal := -(to - from).normalized()
			var pos := p
			var collider = hits[0].get("collider", null)
			if ray.size() > 0:
				normal = ray.normal
				pos = ray.position + ray.normal * radius
				collider = ray.collider
			else:
				# No clean ray hit: probe back toward the previous sample so the
				# contact normal is the real surface normal, never a guess.
				var back := space.intersect_ray(p, prev, exclude, mask, true, false)
				if back.size() > 0:
					normal = back.normal
					pos = back.position + back.normal * radius
					collider = back.collider
			return {
				"hit": true, "position": pos, "normal": normal, "collider": collider,
				"surface": surface_of(collider), "distance": from.distance_to(pos),
			}
	return {"hit": false}

# True when a walkable surface is within `distance` below origin.
static func ground_below(space: PhysicsDirectSpaceState, origin: Vector3, distance: float, mask: int, exclude: Array) -> bool:
	if space == null:
		return false
	var ray := space.intersect_ray(origin, origin + Vector3.DOWN * distance, exclude, mask, true, false)
	if ray.size() == 0:
		return false
	return ray.normal.dot(Vector3.UP) > 0.55

# Ceiling check used to keep the player from pushing their head through geometry.
static func ceiling_above(space: PhysicsDirectSpaceState, origin: Vector3, distance: float, mask: int, exclude: Array) -> bool:
	if space == null:
		return false
	var ray := space.intersect_ray(origin, origin + Vector3.UP * distance, exclude, mask, true, false)
	if ray.size() == 0:
		return false
	return ray.normal.dot(Vector3.DOWN) > 0.55

static func surface_of(collider) -> String:
	if collider != null and is_instance_valid(collider) and collider.has_meta("surface"):
		return String(collider.get_meta("surface"))
	return "stone"

# Material name for a hand contact, used for contact sounds.
static func material_at(space: PhysicsDirectSpaceState, point: Vector3, mask: int) -> String:
	if space == null:
		return "stone"
	var ray := space.intersect_ray(point + Vector3.UP * 0.3, point - Vector3.UP * 0.3, [], mask, true, false)
	if ray.size() > 0:
		return surface_of(ray.collider)
	return "stone"
